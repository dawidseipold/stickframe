@tool
class_name SFDirectWorkspace
extends VBoxContainer
## The Direct workspace (#35, docs/CAMERA_DIRECTOR.md, docs/EDITOR_UI.md "Modes"): a film set
## inside the 3D world. Actors play their clips, cameras are placed, piloted and keyed over the
## scene's game ticks, and cut into shots with a time track (#36).
##
## Layout: tool bar (moves into the main top bar) · Scene panel (actors, cameras) | stage |
## inspector (the selected camera's card) · transport · scene timeline · hints and messages.
## Stage: the free view (same controls as the Pose workspace) or the view through a camera.
## Piloting a camera moves it with those controls; Key (K) writes what it shows into a key on the
## playhead, Auto key does it on every move. The distance between the first two actors is shown on
## the stage. Shots (Cut) pick the camera from a tick on, with a cut, blend, whip or smash; the time
## track slows, speeds or holds the scene. Program shows the edited picture and plays it in shown
## ticks. Camera shots are a creative decision: nothing here adds keys, cameras or shots on its own.

const SCENE_DIR: String = "res://stickframe/scenes"
const PRESET_DIR: String = "res://addons/stickframe/core/model/presets"
## Render layer 19 holds the camera gizmos: the stage camera hides it while looking through a camera
## (layer 20 is the pixel look's, [member SFPixelLook.render_layer]).
const GIZMO_LAYER_BIT: int = 1 << 18

@export var background_colour: Color = Color(0.2, 0.21, 0.24)
@export var ground_colour: Color = Color(0.26, 0.27, 0.3)
@export var clay_colour: Color = Color(0.86, 0.84, 0.8)
@export var far_clay_colour: Color = Color(0.62, 0.6, 0.58)
@export var free_fov: float = 50.0
@export var orbit_speed: float = 0.006
@export var zoom_step: float = 1.12
@export var fly_speed_step: float = 1.25
## Field of view change per wheel step while piloting, degrees.
@export var pilot_fov_step: float = 2.0
## Pixels within which a click on the stage picks a camera.
@export var pick_radius: float = 22.0
@export var distance_colour: Color = Color(0.55, 0.95, 0.7)
## Length of a new scene in game ticks (180 = 3 s).
@export var default_length: int = 180
@export var pixel_look: SFPixelLook
@export var settings: SFPosingSettings

var _scene: SFScene
var _scene_path: String = ""
var _tick: int = 0
var _selected: int = -1
## Index of the camera the stage looks through, -1 = free view.
var _through: int = -1
var _piloting: bool = false
## The pilot moved the camera but it isn't keyed yet.
var _pilot_unkeyed: bool = false
var _pilot_state: SFCameraState
var _auto_key: bool = false
var _show_distance: bool = true
var _show_thirds: bool = false
var _pixels_on: bool = false
var _playing: bool = false
var _play_time: float = 0.0
## Program: the stage shows the edited picture (shots, transitions, time track).
var _program: bool = false
## Scene time shown in Program (fraction allowed: slow-mo shows between ticks).
var _program_time: float = 0.0
## Index into [member _shown] while Program plays.
var _shown_index: int = 0
var _shown := PackedFloat32Array()
var _selected_shot: int = -1
var _selected_span: int = -1
var _shot_card: SFShotCard
var _span_card: SFTimeSpanCard
var _program_button: Button
var _selected_shutter: int = -1
var _shutter_card: SFShutterCard
## The film pass over the stage (#37): the shown camera's filters and the scene's shutter.
var _film_rect: ColorRect
var _film_material: ShaderMaterial
var _renderer: SFSceneRenderer
var _render_panel: PopupPanel
var _render_button: Button
## Solved states per camera: with shakes (shown) and without (what keys are made from).
var _states: Array = []
var _base_states: Array = []
var _states_dirty: bool = true
var _undo: Array[Array] = []
var _redo: Array[Array] = []
var _characters: Array[Dictionary] = []
var _clips: Array[Dictionary] = []

var _toolbar: HBoxContainer
var _scene_label: Label
var _free_button: Button
var _pixels_button: Button
var _thirds_button: Button
var _distance_button: Button
var _actors_box: VBoxContainer
var _cameras_box: VBoxContainer
var _inspector_box: VBoxContainer
var _card: SFCameraCard
var _stage: Control
var _container: SubViewportContainer
var _fisheye_material: ShaderMaterial
var _viewport: SubViewport
## The stage's backdrop (ground plane, grid, background colour), hidden for a transparent render.
var _ground: MeshInstance3D
var _grid: Node3D
var _environment: Environment
var _camera: SFCamera
var _overlay: Control
var _pixel_back: ColorRect
var _pixel_rects: Array[TextureRect] = []
var _pixel_views: Array[SFPixelView] = []
var _posers: Array[SFActorPoser] = []
var _gizmos: Array[SFCameraGizmo] = []
var _free := SFFreeView.new()
var _pilot := SFFreeView.new()
var _flying: bool = false
var _panning: bool = false
var _held_keys: Dictionary[Key, bool] = {}
var _timeline: SFSceneTimeline
var _tick_label: Label
var _play_button: Button
var _key_button: Button
var _auto_button: Button
var _length_spin: SpinBox
var _status: Label
var _hints: HBoxContainer
var _file_dialog: FileDialog
var _saving: bool = false


func _ready() -> void:
	if pixel_look == null:
		pixel_look = SFPixelLook.new()
	if settings == null:
		settings = SFPosingSettings.new()
	_free.focus = Vector3(0, 1.0, 0)
	_free.distance = 7.0
	_free.yaw = 0.25
	_free.pitch = -0.12
	_build_layout()
	_load_characters()
	_scan_clips()
	new_scene()
	_update_hints()


# --- Layout ---------------------------------------------------------------------------------------

func _build_layout() -> void:
	add_theme_constant_override(&"separation", 0)
	if theme == null and not _has_theme():
		theme = SFUiKit.make_theme()
	_build_toolbar()
	var top := PanelContainer.new()
	top.name = "TopBar"
	top.theme_type_variation = &"SFTopBar"
	top.add_child(_toolbar)
	add_child(top)

	var middle := HBoxContainer.new()
	middle.name = "Middle"
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override(&"separation", 0)
	add_child(middle)
	middle.add_child(_build_scene_panel())
	_build_stage()
	middle.add_child(_stage)
	middle.add_child(_build_inspector())

	add_child(_build_transport())
	_timeline = SFSceneTimeline.new()
	_timeline.name = "SceneTimeline"
	_timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline.tick_changed.connect(func(t: int) -> void: set_tick(t))
	_timeline.camera_selected.connect(func(i: int) -> void: select_camera(i))
	_timeline.key_moved.connect(_on_key_moved)
	_timeline.shot_selected.connect(func(i: int) -> void: select_shot(i))
	_timeline.shot_moved.connect(move_shot)
	_timeline.span_selected.connect(func(i: int) -> void: select_span(i))
	_timeline.shutter_selected.connect(func(i: int) -> void: select_shutter(i))
	add_child(_timeline)

	var status := PanelContainer.new()
	status.theme_type_variation = &"SFStatusBar"
	add_child(status)
	var row := HBoxContainer.new()
	status.add_child(row)
	_hints = HBoxContainer.new()
	_hints.add_theme_constant_override(&"separation", SFUiKit.px(10))
	row.add_child(_hints)
	row.add_child(SFUiKit.spacer())
	_status = SFUiKit.label("", &"SFDimLabel")
	row.add_child(_status)

	_renderer = SFSceneRenderer.new()
	_renderer.name = "Renderer"
	add_child(_renderer)
	_renderer.progress.connect(func(done: int, total: int) -> void: _message("Rendering frame %d of %d…" % [done, total]))
	_build_render_panel()

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_RESOURCES
	_file_dialog.filters = PackedStringArray(["*.tres ; Stickframe scene"])
	_file_dialog.file_selected.connect(_on_file_chosen)
	add_child(_file_dialog)


func _has_theme() -> bool:
	var n: Node = get_parent()
	while n != null:
		if n is Control and (n as Control).theme != null:
			return true
		n = n.get_parent()
	return false


func _build_toolbar() -> void:
	_toolbar = HBoxContainer.new()
	_toolbar.name = "DirectToolbar"
	_toolbar.add_theme_constant_override(&"separation", SFUiKit.px(6))
	_toolbar.add_child(SFUiKit.icon_button(&"plus", "New scene.", func() -> void: new_scene()))
	_toolbar.add_child(SFUiKit.icon_button(&"open", "Open a scene.", func() -> void: _open_dialog(false)))
	_toolbar.add_child(SFUiKit.icon_button(&"save", "Save the scene (Ctrl+S).", func() -> void: save_scene()))
	_toolbar.add_child(SFUiKit.separator())
	_free_button = SFUiKit.button("Free view", &"eye", "Leave the camera and fly freely (Esc).", func() -> void: look_through(-1), &"SFToolButton")
	_toolbar.add_child(_free_button)
	_program_button = SFUiKit.button("Program", &"program", "Show the edited picture: the shots with their transitions; Play runs the time track (P).", Callable(), &"SFToolButton")
	_program_button.toggle_mode = true
	_program_button.toggled.connect(func(on: bool) -> void: set_program(on))
	_toolbar.add_child(_program_button)
	_pixels_button = SFUiKit.icon_button(&"pixel", "Pixel look through the camera, at the camera's own pixel scale (Tab).", func() -> void: set_pixels(_pixels_button.button_pressed), true)
	_toolbar.add_child(_pixels_button)
	_thirds_button = SFUiKit.icon_button(&"grid", "Rule-of-thirds lines.", func() -> void:
		_show_thirds = _thirds_button.button_pressed
		_overlay.queue_redraw(), true)
	_toolbar.add_child(_thirds_button)
	_distance_button = SFUiKit.icon_button(&"distance", "Distance between the first two actors, in metres.", func() -> void:
		_show_distance = _distance_button.button_pressed
		_overlay.queue_redraw(), true)
	_distance_button.set_pressed_no_signal(true)
	_toolbar.add_child(_distance_button)
	_toolbar.add_child(SFUiKit.separator())
	_render_button = SFUiKit.button("Render", &"bake", "Render the edited picture to frames and a cinematic the game can play (#38).", func() -> void: _open_render_panel(), &"SFToolButton")
	_toolbar.add_child(_render_button)
	_toolbar.add_child(SFUiKit.spacer())
	_scene_label = SFUiKit.label("", &"SFDimLabel")
	_toolbar.add_child(_scene_label)
	SFUiKit.center_row(_toolbar)


## Tools of this workspace; the main screen moves them into its top bar.
func get_toolbar() -> HBoxContainer:
	return _toolbar


## Hides the empty top bar after [method get_toolbar] was moved elsewhere.
func hide_top_bar() -> void:
	var top: Node = get_node_or_null(^"TopBar")
	if top != null:
		(top as Control).visible = false


func _side_panel(panel_name: String, width: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.theme_type_variation = &"SFPanel"
	panel.custom_minimum_size.x = SFUiKit.px(width)
	var scroll: ScrollContainer = SFUiKit.vscroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))
	scroll.add_child(box)
	panel.set_meta(&"box", box)
	return box


func _build_scene_panel() -> Control:
	var box: VBoxContainer = _side_panel("ScenePanel", SFUiKit.style.library_width + 40)
	var actor_actions: Array[Control] = [SFUiKit.icon_button(&"plus", "Add an actor (a fighter playing a clip).", func() -> void: add_actor())]
	_actors_box = SFUiKit.section(box, "Actors", actor_actions)
	var camera_actions: Array[Control] = [SFUiKit.icon_button(&"plus", "New camera where the view is now.", func() -> void: add_camera_from_view())]
	_cameras_box = SFUiKit.section(box, "Cameras", camera_actions)
	return _panel_of(box)


func _build_inspector() -> Control:
	var box: VBoxContainer = _side_panel("Inspector", SFUiKit.style.inspector_width)
	_inspector_box = box
	return _panel_of(box)


func _panel_of(box: Control) -> Control:
	var n: Node = box
	while n != null and not (n is PanelContainer):
		n = n.get_parent()
	return n as Control


func _build_stage() -> void:
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fisheye_material = ShaderMaterial.new()
	_fisheye_material.shader = SFCamera.FISHEYE_SHADER
	_container.material = _fisheye_material
	_stage.add_child(_container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_container.add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	_environment = env.environment
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = background_colour
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.45
	_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(35.0), 0.0)
	sun.light_energy = 0.9
	_viewport.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ground_colour
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.material_override = mat
	ground.position.y = -0.002
	_viewport.add_child(ground)
	_ground = ground
	var grid := SFStageGrid.new()
	grid.name = "Grid"
	_viewport.add_child(grid)
	_grid = grid
	_camera = SFCamera.new()
	_camera.name = "StageCamera"
	_camera.cull_mask &= ~pixel_look.layer_bit()
	_viewport.add_child(_camera)

	_pixel_back = ColorRect.new()
	_pixel_back.name = "PixelBackground"
	_pixel_back.color = background_colour
	_pixel_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pixel_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pixel_back.material = _fisheye_material
	_pixel_back.visible = false
	_stage.add_child(_pixel_back)

	_film_material = ShaderMaterial.new()
	_film_material.shader = SFFilm.SHADER
	_film_rect = ColorRect.new()
	_film_rect.name = "Film"
	_film_rect.material = _film_material
	_film_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_film_rect.visible = false
	_stage.add_child(_film_rect)

	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.focus_mode = Control.FOCUS_CLICK
	_overlay.draw.connect(_draw_overlay)
	_overlay.gui_input.connect(_on_stage_input)
	_stage.add_child(_overlay)
	_stage.resized.connect(func() -> void:
		_sync_view()
		_overlay.queue_redraw())


func _build_transport() -> Control:
	var bar := PanelContainer.new()
	bar.name = "Transport"
	bar.theme_type_variation = &"SFTopBar"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", SFUiKit.px(6))
	bar.add_child(row)
	row.add_child(SFUiKit.icon_button(&"first", "Start of the scene (Home).", func() -> void: set_tick(0)))
	row.add_child(SFUiKit.icon_button(&"prev", "One tick back (←).", func() -> void: set_tick(_tick - 1)))
	_play_button = SFUiKit.icon_button(&"play", "Play / pause (Space).", func() -> void: set_playing(not _playing))
	row.add_child(_play_button)
	row.add_child(SFUiKit.icon_button(&"next", "One tick on (→).", func() -> void: set_tick(_tick + 1)))
	row.add_child(SFUiKit.icon_button(&"last", "End of the scene (End).", func() -> void: set_tick(_scene.get_length() - 1)))
	_tick_label = SFUiKit.label("", &"SFBigLabel")
	_tick_label.custom_minimum_size.x = SFUiKit.px(150)
	row.add_child(_tick_label)
	row.add_child(SFUiKit.separator())
	_key_button = SFUiKit.button("Key", &"key", "Key the selected camera on the playhead: what it shows now (K).", func() -> void: key_camera(), &"SFAccentButton")
	row.add_child(_key_button)
	_auto_button = SFUiKit.button("Auto key", &"bolt", "Key the piloted camera on every move.", Callable(), &"SFChipButton")
	_auto_button.toggle_mode = true
	_auto_button.toggled.connect(func(on: bool) -> void: _auto_key = on)
	row.add_child(_auto_button)
	row.add_child(SFUiKit.icon_button(&"trash", "Delete the selected camera's key on the playhead (Delete).", func() -> void: delete_key()))
	row.add_child(SFUiKit.separator())
	row.add_child(SFUiKit.button("Cut", &"cut", "New shot from the playhead showing the selected camera (C).", func() -> void: add_shot(), &"SFChipButton"))
	row.add_child(SFUiKit.button("Slow-mo", &"slowmo", "Slow the scene from the playhead (half a second at a quarter speed; change it in its card).", func() -> void: add_speed_span(), &"SFChipButton"))
	row.add_child(SFUiKit.button("Hold", &"pause", "Stop the scene on the playhead for half a second.", func() -> void: add_hold(), &"SFChipButton"))
	row.add_child(SFUiKit.button("Shutter end", &"shutter", "End the scene with a shutter closing (change it in its card).", func() -> void: add_shutter_end(), &"SFChipButton"))
	row.add_child(SFUiKit.spacer())
	row.add_child(SFUiKit.label("Length", &"SFDimLabel"))
	_length_spin = SpinBox.new()
	_length_spin.min_value = 0
	_length_spin.max_value = 60 * 120
	_length_spin.step = 1
	_length_spin.suffix = "ticks"
	_length_spin.custom_minimum_size.x = SFUiKit.px(130)
	_length_spin.tooltip_text = "Scene length in game ticks (60 = 1 s). 0 = as long as the longest clip."
	_length_spin.value_changed.connect(func(v: float) -> void:
		_scene.length_ticks = int(v)
		_mark_dirty()
		_timeline.refresh())
	row.add_child(_length_spin)
	SFUiKit.center_row(row)
	return bar


# --- Characters and clips -------------------------------------------------------------------------

func _load_characters() -> void:
	_characters.clear()
	var dir := DirAccess.open(PRESET_DIR)
	if dir == null:
		push_warning("SFDirectWorkspace: no presets in %s." % PRESET_DIR)
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file in files:
		if not file.ends_with(".tres"):
			continue
		var path: String = PRESET_DIR.path_join(file)
		var character := ResourceLoader.load(path) as SFCharacter
		if character == null:
			continue
		var shown: String = character.display_name if not character.display_name.is_empty() else file.get_basename().capitalize()
		_characters.append({&"id": character.id, &"name": shown, &"colour": character.colour, &"path": path})


func _scan_clips() -> void:
	_clips.clear()
	_scan_dir(settings.library_root)
	_clips.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a[&"name"]).naturalnocasecmp_to(b[&"name"]) < 0)


func _scan_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			_scan_dir(dir_path.path_join(sub))
	for file in dir.get_files():
		if file.ends_with(".tres"):
			var path: String = dir_path.path_join(file)
			var res: Resource = ResourceLoader.load(path)
			if res is SFAnimation:
				_clips.append({&"path": path, &"name": file.get_basename(), &"character": (res as SFAnimation).character})


func _actor_infos() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _scene.actors.size():
		var a: SFActor = _scene.actors[i]
		var c: SFCharacter = a.character if a != null else null
		out.append({&"name": "%d %s" % [i + 1, c.display_name if c != null and not c.display_name.is_empty() else "Actor"], &"colour": c.colour if c != null else Color.WHITE})
	return out


# --- Scene ----------------------------------------------------------------------------------------

func get_scene() -> SFScene:
	return _scene


## A new scene with two actors facing each other 3 m apart (the usual fight distance), no camera,
## [member default_length] ticks long.
func new_scene() -> void:
	var scene := SFScene.new()
	scene.id = &"scene"
	scene.length_ticks = default_length
	for i in mini(2, _characters.size()):
		var actor := SFActor.new()
		actor.character = SFData.load_resource(_characters[i][&"path"]) as SFCharacter
		actor.transform = Transform3D(Basis() if i == 0 else Basis(Vector3.UP, PI), Vector3(-1.5 if i == 0 else 1.5, 0, 0))
		scene.actors.append(actor)
	_scene_path = ""
	set_scene(scene)


func set_scene(scene: SFScene) -> void:
	_scene = scene
	_undo.clear()
	_redo.clear()
	_selected = -1
	_through = -1
	_piloting = false
	_selected_shot = -1
	_selected_span = -1
	_selected_shutter = -1
	_tick = 0
	_length_spin.set_value_no_signal(scene.length_ticks)
	_timeline.scene = scene
	_rebuild_actors()
	_rebuild_cameras()
	select_camera(0 if not scene.scene_cameras.is_empty() else -1)
	_update_scene_label()
	set_tick(0)


func _update_scene_label() -> void:
	_scene_label.text = _scene_path.get_file() if not _scene_path.is_empty() else "Unsaved scene"


func save_scene(path: String = "") -> Error:
	if path.is_empty():
		path = _scene_path
	if path.is_empty():
		_open_dialog(true)
		return ERR_UNCONFIGURED
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = SFData.save_resource(_scene, path)
	if err == OK:
		_scene_path = path
		_message("Saved %s." % path.get_file())
	else:
		_message("Could not save %s (error %d)." % [path, err])
	_update_scene_label()
	return err


func load_scene(path: String) -> bool:
	var scene := SFData.load_resource(path) as SFScene
	if scene == null:
		_message("%s is not a Stickframe scene." % path.get_file())
		return false
	_scene_path = path
	set_scene(scene)
	_message("Opened %s." % path.get_file())
	return true


func _open_dialog(save: bool) -> void:
	_saving = save
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILE
	DirAccess.make_dir_recursive_absolute(SCENE_DIR)
	_file_dialog.current_dir = SCENE_DIR
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_chosen(path: String) -> void:
	if _saving:
		save_scene(path)
	else:
		load_scene(path)


# --- Actors ---------------------------------------------------------------------------------------

func add_actor() -> SFActor:
	var actor := SFActor.new()
	var i: int = _scene.actors.size() % maxi(_characters.size(), 1)
	if not _characters.is_empty():
		actor.character = SFData.load_resource(_characters[i][&"path"]) as SFCharacter
	actor.transform = Transform3D(Basis(), Vector3(_scene.actors.size() * 1.0 - 1.5, 0, 0))
	_scene.actors.append(actor)
	_rebuild_actors()
	_after_scene_edit()
	return actor


func remove_actor(index: int) -> void:
	if index < 0 or index >= _scene.actors.size():
		return
	_scene.actors.remove_at(index)
	_rebuild_actors()
	_after_scene_edit()


func get_posers() -> Array[SFActorPoser]:
	return _posers


func _rebuild_actors() -> void:
	for p in _posers:
		_drop(p)
	_posers.clear()
	for c in _actors_box.get_children():
		_drop(c)
	for i in _scene.actors.size():
		var actor: SFActor = _scene.actors[i]
		var poser := SFActorPoser.new(actor)
		poser.name = "Actor%d" % (i + 1)
		_viewport.add_child(poser)
		poser.set_clay(clay_colour, far_clay_colour)
		poser.get_stickman().rebuilt.connect(func() -> void: poser.set_clay(clay_colour, far_clay_colour))
		_posers.append(poser)
		var card := SFActorCard.new(actor, i, _characters, _clips)
		card.changed.connect(func() -> void:
			poser.sync_actor()
			_after_scene_edit())
		card.rebuild_requested.connect(func() -> void:
			poser.sync_actor()
			poser.set_clay(clay_colour, far_clay_colour)
			_after_scene_edit())
		card.remove_requested.connect(remove_actor.bind(i))
		_actors_box.add_child(card)
	if _scene.actors.is_empty():
		_actors_box.add_child(SFUiKit.label("No actors. + adds one.", &"SFDimLabel"))
	_rebuild_pixel_views()


## Actors changed: targets move, so every camera is solved again; cards show the new names.
func _after_scene_edit() -> void:
	_mark_dirty()
	_timeline.refresh()
	_rebuild_card()
	_show_tick()


# --- Cameras --------------------------------------------------------------------------------------

func get_selected_camera() -> SFCameraData:
	return _scene.scene_cameras[_selected] if _selected >= 0 and _selected < _scene.scene_cameras.size() else null


## A new camera where the stage view is now (free view or the camera looked through), keyed on the
## playhead, selected.
func add_camera_from_view() -> SFCameraData:
	_push_undo()
	var cam := SFCameraData.new()
	cam.id = _scene.next_camera_id()
	cam.label = "Cam %d" % (_scene.scene_cameras.size() + 1)
	var key := SFCameraKey.new()
	key.tick = _tick
	key.transform = _camera.global_transform if _camera.is_inside_tree() else _camera.transform
	key.fov = _camera.fov
	key.size = _camera.size
	cam.keys.append(key)
	_scene.scene_cameras.append(cam)
	_rebuild_cameras()
	_mark_dirty()
	select_camera(_scene.scene_cameras.size() - 1)
	_message("%s placed at the view and keyed on tick %d." % [cam.label, _tick])
	return cam


func remove_camera(index: int) -> void:
	if index < 0 or index >= _scene.scene_cameras.size():
		return
	_push_undo()
	_scene.scene_cameras.remove_at(index)
	if _through == index:
		_through = -1
		_piloting = false
	elif _through > index:
		_through -= 1
	_rebuild_cameras()
	_mark_dirty()
	select_camera(mini(index, _scene.scene_cameras.size() - 1))


func select_camera(index: int) -> void:
	_selected = index if index < _scene.scene_cameras.size() else -1
	_timeline.selected_camera = _selected
	_rebuild_card()
	_sync_camera_rows()
	_show_tick()


## Looks through camera [param index] (-1 = free view). Leaving a camera stops piloting it.
func look_through(index: int) -> void:
	if index >= _scene.scene_cameras.size():
		index = -1
	if index != _through:
		_end_pilot()
	_through = index
	if index >= 0 and index != _selected:
		select_camera(index)
	_sync_camera_rows()
	_show_tick()
	_update_hints()


## Starts or stops piloting the selected camera (looks through it).
func set_piloting(on: bool) -> void:
	if on and get_selected_camera() == null:
		return
	if on:
		look_through(_selected)
		_piloting = true
		_pilot_state = _shown_state(_selected)
		_pilot_from(_pilot_state.transform)
	else:
		_end_pilot()
	_sync_camera_rows()
	_show_tick()
	_update_hints()


func is_piloting() -> bool:
	return _piloting


func get_through() -> int:
	return _through


func _end_pilot() -> void:
	if _piloting and _pilot_unkeyed:
		_message("Pilot move not keyed: press Key (K) to keep a move.")
	_piloting = false
	_pilot_unkeyed = false
	_flying = false
	_panning = false


func _pilot_from(t: Transform3D) -> void:
	var cam: SFCameraData = get_selected_camera()
	_pilot.distance = cam.focus_distance if cam != null else 3.0
	_pilot.min_distance = 0.05
	_pilot.max_distance = 1000.0
	_pilot.snap(t.basis.z)
	_pilot.focus = t.origin - _pilot.get_back() * _pilot.distance


func _rebuild_cameras() -> void:
	for g in _gizmos:
		_drop(g)
	_gizmos.clear()
	for c in _cameras_box.get_children():
		_drop(c)
	for i in _scene.scene_cameras.size():
		var gizmo := SFCameraGizmo.new()
		gizmo.name = "Gizmo%d" % (i + 1)
		gizmo.layers = GIZMO_LAYER_BIT
		_viewport.add_child(gizmo)
		_gizmos.append(gizmo)
		_cameras_box.add_child(_camera_row(i))
	if _scene.scene_cameras.is_empty():
		var empty: Label = SFUiKit.label("No cameras. Fly the view where you want one and press +.", &"SFDimLabel")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cameras_box.add_child(empty)
	_timeline.refresh()


## One camera in the list: a row to select it, a look-through eye and a pilot switch.
func _camera_row(i: int) -> Control:
	var cam: SFCameraData = _scene.scene_cameras[i]
	var row := HBoxContainer.new()
	row.name = "CameraRow%d" % (i + 1)
	var pick := SFUiKit.button(cam.label if not cam.label.is_empty() else String(cam.id), &"camera", "Select %s." % cam.label, func() -> void: select_camera(i), &"SFRowButton")
	pick.toggle_mode = true
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.set_meta(&"role", &"pick")
	row.add_child(pick)
	var eye: Button = SFUiKit.icon_button(&"eye", "Look through this camera.", Callable(), true)
	eye.set_meta(&"role", &"eye")
	eye.toggled.connect(func(on: bool) -> void: look_through(i if on else -1))
	row.add_child(eye)
	var pilot: Button = SFUiKit.icon_button(&"pilot", "Pilot this camera: look through it and move it with the free-view controls.", Callable(), true)
	pilot.set_meta(&"role", &"pilot")
	pilot.toggled.connect(func(on: bool) -> void:
		select_camera(i)
		set_piloting(on))
	row.add_child(pilot)
	return row


func _sync_camera_rows() -> void:
	var i: int = 0
	for row in _cameras_box.get_children():
		if not row.name.begins_with("CameraRow") or row.is_queued_for_deletion():
			continue
		for b: Node in row.get_children():
			match b.get_meta(&"role", &""):
				&"pick": (b as Button).set_pressed_no_signal(i == _selected)
				&"eye": (b as Button).set_pressed_no_signal(i == _through)
				&"pilot": (b as Button).set_pressed_no_signal(i == _through and _piloting)
		i += 1
	_free_button.disabled = _through < 0


func _rebuild_card() -> void:
	_rebuild_edit_cards()
	if _card != null:
		_drop(_card)
		_card = null
	for c in _inspector_box.get_children():
		if c.name == &"NoCamera":
			_drop(c)
	var cam: SFCameraData = get_selected_camera()
	if cam == null:
		var l: Label = SFUiKit.label("Select or place a camera to set its lens, what it follows and looks at, its rail and shakes.", &"SFDimLabel")
		l.name = "NoCamera"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_inspector_box.add_child(l)
		return
	_card = SFCameraCard.new(cam, _actor_infos())
	_card.changed.connect(func() -> void:
		_mark_dirty()
		_rebuild_camera_names()
		_show_tick())
	_card.key_value_changed.connect(set_key_value)
	_card.rail_point_requested.connect(add_rail_point)
	_card.rail_cleared.connect(func() -> void:
		_push_undo()
		cam.rail = null
		_mark_dirty()
		_show_tick())
	_card.shake_requested.connect(add_shake)
	_card.filter_key_requested.connect(func(f: SFFilter, value: float) -> void:
		_push_undo()
		f.set_key(_tick, value)
		_show_tick())
	_card.remove_requested.connect(remove_camera.bind(_selected))
	_inspector_box.add_child(_card)


## The selected shot's and time span's cards, above the camera card.
func _rebuild_edit_cards() -> void:
	for card: Control in [_shot_card, _span_card, _shutter_card]:
		if card != null:
			_drop(card)
	_shot_card = null
	_span_card = null
	_shutter_card = null
	if _selected_shutter >= 0 and _selected_shutter < _scene.shutters.size():
		_shutter_card = SFShutterCard.new(_scene.shutters[_selected_shutter])
		_shutter_card.changed.connect(func() -> void:
			_timeline.queue_redraw()
			_show_tick())
		_shutter_card.remove_requested.connect(func() -> void: remove_shutter(_selected_shutter))
		_inspector_box.add_child(_shutter_card)
		_inspector_box.move_child(_shutter_card, 0)
	if _selected_shot >= 0 and _selected_shot < _scene.shots.size():
		_shot_card = SFShotCard.new(_scene.shots[_selected_shot], _scene)
		_shot_card.changed.connect(func() -> void:
			_timeline.queue_redraw()
			_show_tick())
		_shot_card.remove_requested.connect(func() -> void: remove_shot(_selected_shot))
		_inspector_box.add_child(_shot_card)
		_inspector_box.move_child(_shot_card, 0)
	if _selected_span >= 0 and _selected_span < _scene.time_spans.size():
		_span_card = SFTimeSpanCard.new(_scene.time_spans[_selected_span])
		_span_card.changed.connect(func() -> void:
			_shown_dirty()
			_timeline.queue_redraw()
			_show_tick())
		_span_card.remove_requested.connect(func() -> void: remove_span(_selected_span))
		_inspector_box.add_child(_span_card)
		_inspector_box.move_child(_span_card, 0)


func _rebuild_camera_names() -> void:
	var i: int = 0
	for row in _cameras_box.get_children():
		if not row.name.begins_with("CameraRow"):
			continue
		var cam: SFCameraData = _scene.scene_cameras[i]
		(row.get_child(0) as Button).text = cam.label if not cam.label.is_empty() else String(cam.id)
		i += 1
	_timeline.queue_redraw()


# --- Solving --------------------------------------------------------------------------------------

func _mark_dirty() -> void:
	_states_dirty = true
	_shown_dirty()


func _shown_dirty() -> void:
	_shown = PackedFloat32Array()


func _solve() -> void:
	if not _states_dirty:
		return
	_states_dirty = false
	_states.clear()
	_base_states.clear()
	var length: int = _scene.get_length()
	for cam in _scene.scene_cameras:
		_states.append(SFCameraSolver.solve(cam, length, _point_of))
		var calm: SFCameraData = cam.duplicate() as SFCameraData
		calm.shakes = []
		_base_states.append(SFCameraSolver.solve(calm, length, _point_of))


func _point_of(target: SFCameraTarget, tick: int) -> Vector3:
	if target.actor < 0 or target.actor >= _posers.size():
		return Vector3.ZERO
	return _posers[target.actor].point(target.part, tick)


## What camera [param index] shows on the playhead (the solved state; the pilot's while piloting it).
func _shown_state(index: int) -> SFCameraState:
	if _piloting and index == _through and _pilot_state != null:
		return _pilot_state
	return get_state(index, _tick)


## Scene time of every shown tick (the time track applied).
func get_shown_times() -> PackedFloat32Array:
	if _shown.is_empty():
		_shown = SFShotSolver.shown_times(_scene, _scene.get_length())
	return _shown


## The edited picture at scene [param time] ([method SFShotSolver.picture]).
func get_picture(time: float) -> Dictionary:
	_solve()
	var by_id: Dictionary = {}
	for i in _scene.scene_cameras.size():
		by_id[_scene.scene_cameras[i].id] = _states[i]
	return SFShotSolver.picture(_scene, by_id, time)


## The solved state of camera [param index] on [param tick] (shakes included).
func get_state(index: int, tick: int) -> SFCameraState:
	_solve()
	var states: Array = _states[index]
	return states[clampi(tick, 0, states.size() - 1)]


func _base_state(index: int, tick: int) -> SFCameraState:
	_solve()
	var states: Array = _base_states[index]
	return states[clampi(tick, 0, states.size() - 1)]


# --- Keys -----------------------------------------------------------------------------------------

## Keys the selected camera on the playhead with what it shows now (the pilot's view while piloting).
## With a follow target the key keeps the offset from the target.
func key_camera() -> SFCameraKey:
	var cam: SFCameraData = get_selected_camera()
	if cam == null:
		_message("Select a camera first.")
		return null
	_push_undo()
	var key: SFCameraKey = _write_key(cam, _selected)
	_pilot_unkeyed = false
	_mark_dirty()
	_timeline.queue_redraw()
	_show_tick()
	_message("%s keyed on tick %d." % [cam.label, _tick])
	return key


func _write_key(cam: SFCameraData, index: int) -> SFCameraKey:
	var shown: SFCameraState = _pilot_state if _piloting and index == _through and _pilot_state != null else _base_state(index, _tick)
	var keys_only: SFCameraState = SFCameraSolver.sample_keys(cam, _tick)
	var base: SFCameraState = _base_state(index, _tick)
	var old: SFCameraKey = cam.key_at(_tick)
	var key: SFCameraKey = old if old != null else SFCameraKey.new()
	key.tick = _tick
	if old == null:
		key.ease = SFCameraKey.Ease.SMOOTH
		key.rail_t = _rail_t_at(cam, _tick)
	# Targets and the rail add to the keyed position: take their part out again.
	var origin: Vector3 = shown.transform.origin - (base.transform.origin - keys_only.transform.origin)
	key.transform = Transform3D(shown.transform.basis.orthonormalized(), origin)
	key.fov = shown.fov
	key.size = shown.size
	key.fisheye = shown.fisheye
	key.letterbox = shown.letterbox
	if old == null:
		cam.set_key(key)
	return key


func _rail_t_at(cam: SFCameraData, tick: int) -> float:
	var before: SFCameraKey = null
	var after: SFCameraKey = null
	for k in cam.keys:
		if k.tick <= tick:
			before = k
		elif after == null:
			after = k
	if before == null:
		return after.rail_t if after != null else 0.0
	if after == null or before.ease == SFCameraKey.Ease.HOLD:
		return before.rail_t
	return lerpf(before.rail_t, after.rail_t, (tick - before.tick) / float(maxi(after.tick - before.tick, 1)))


## Sets a keyed lens value ([param field]: fov, size, fisheye, letterbox, rail_t) on the playhead,
## keying the camera there first when it has no key on it.
func set_key_value(field: StringName, value: float) -> void:
	var cam: SFCameraData = get_selected_camera()
	if cam == null:
		return
	_push_undo()
	var key: SFCameraKey = cam.key_at(_tick)
	if key == null:
		key = _write_key(cam, _selected)
	key.set(field, value)
	if _piloting and _pilot_state != null and field in [&"fov", &"size", &"fisheye", &"letterbox"]:
		_pilot_state.set(field, value)
	_mark_dirty()
	_timeline.queue_redraw()
	_show_tick()


func delete_key() -> void:
	var cam: SFCameraData = get_selected_camera()
	if cam == null or cam.key_at(_tick) == null:
		return
	_push_undo()
	cam.remove_key(_tick)
	_mark_dirty()
	_timeline.queue_redraw()
	_show_tick()


func _on_key_moved(index: int, from: int, to: int) -> void:
	if index < 0 or index >= _scene.scene_cameras.size():
		return
	_push_undo()
	if not _scene.scene_cameras[index].move_key(from, to):
		_message("Another key is already on tick %d." % to)
		_undo.pop_back()
	_mark_dirty()
	set_tick(to)


## Adds the shown position of the selected camera as the next point of its rail.
func add_rail_point() -> void:
	var cam: SFCameraData = get_selected_camera()
	if cam == null:
		return
	_push_undo()
	if cam.rail == null:
		cam.rail = Curve3D.new()
	cam.rail.add_point(_shown_state(_selected).transform.origin)
	_mark_dirty()
	_rebuild_card()
	_show_tick()


## Shakes the selected camera from the playhead.
func add_shake() -> SFCameraShake:
	var cam: SFCameraData = get_selected_camera()
	if cam == null:
		return null
	_push_undo()
	var shake := SFCameraShake.new()
	shake.tick = _tick
	shake.rng_seed = cam.shakes.size() + 1
	cam.shakes.append(shake)
	_mark_dirty()
	if _card != null:
		_card.refresh_shakes()
	_timeline.queue_redraw()
	_show_tick()
	return shake


# --- Shots and time (#36) -------------------------------------------------------------------------

## True when the stage shows the edited picture.
func _is_program_view() -> bool:
	return _program and _through < 0


## Shows the edited picture (leaves any camera looked through).
func set_program(on: bool) -> void:
	_program = on
	_program_button.set_pressed_no_signal(on)
	if on:
		look_through(-1)
	_program_time = float(_tick)
	_show_tick()


func is_program() -> bool:
	return _program


## A new shot from the playhead showing the selected camera (or the first one). On a tick that
## already starts a shot, that shot takes the camera instead.
func add_shot() -> SFShot:
	var cam: SFCameraData = get_selected_camera()
	if cam == null and not _scene.scene_cameras.is_empty():
		cam = _scene.scene_cameras[0]
	if cam == null:
		_message("Place a camera first (+ under Cameras).")
		return null
	_push_undo()
	var shot: SFShot = null
	for existing in _scene.shots:
		if existing.tick == _tick:
			shot = existing
	if shot == null:
		shot = SFShot.new()
		shot.tick = _tick
		_scene.shots.append(shot)
		_scene.sort_shots()
	shot.camera = cam.id
	select_shot(_scene.shots.find(shot))
	_message("Shot of %s from tick %d." % [cam.label, _tick])
	return shot


func remove_shot(index: int) -> void:
	if index < 0 or index >= _scene.shots.size():
		return
	_push_undo()
	_scene.shots.remove_at(index)
	select_shot(-1)


## Moves the start of shot [param index] to [param to]; refused onto another shot's start.
func move_shot(index: int, to: int) -> void:
	if index < 0 or index >= _scene.shots.size():
		return
	for i in _scene.shots.size():
		if i != index and _scene.shots[i].tick == to:
			_message("Another shot already starts on tick %d." % to)
			_timeline.queue_redraw()
			return
	_push_undo()
	var shot: SFShot = _scene.shots[index]
	shot.tick = maxi(to, 0)
	_scene.sort_shots()
	select_shot(_scene.shots.find(shot))


func select_shot(index: int) -> void:
	_selected_shot = index if index < _scene.shots.size() else -1
	_timeline.selected_shot = _selected_shot
	_rebuild_edit_cards()
	_timeline.queue_redraw()
	_show_tick()


func get_selected_shot() -> SFShot:
	return _scene.shots[_selected_shot] if _selected_shot >= 0 and _selected_shot < _scene.shots.size() else null


## Slows the scene from the playhead: half a second at a quarter speed, eased in and out.
func add_speed_span(speed: float = 0.25, length: int = 30) -> SFTimeSpan:
	_push_undo()
	var span := SFTimeSpan.new()
	span.kind = SFTimeSpan.Kind.SPEED
	span.tick = _tick
	span.end_tick = _tick + length
	span.speed = speed
	_scene.time_spans.append(span)
	_shown_dirty()
	select_span(_scene.time_spans.size() - 1)
	return span


## Stops the scene on the playhead for [param ticks] shown ticks.
func add_hold(ticks: int = 30) -> SFTimeSpan:
	_push_undo()
	var span := SFTimeSpan.new()
	span.kind = SFTimeSpan.Kind.HOLD
	span.tick = _tick
	span.hold_ticks = ticks
	_scene.time_spans.append(span)
	_shown_dirty()
	select_span(_scene.time_spans.size() - 1)
	return span


func remove_span(index: int) -> void:
	if index < 0 or index >= _scene.time_spans.size():
		return
	_push_undo()
	_scene.time_spans.remove_at(index)
	_shown_dirty()
	select_span(-1)


func select_span(index: int) -> void:
	_selected_span = index if index < _scene.time_spans.size() else -1
	_timeline.selected_span = _selected_span
	_rebuild_edit_cards()
	_timeline.queue_redraw()
	_show_tick()


# --- Undo -----------------------------------------------------------------------------------------

func _snapshot() -> Array:
	var cams: Array = []
	for cam in _scene.scene_cameras:
		cams.append(cam.duplicate(true))
	var shots: Array = []
	for shot in _scene.shots:
		shots.append(shot.duplicate(true))
	var spans: Array = []
	for span in _scene.time_spans:
		spans.append(span.duplicate(true))
	var shutters: Array = []
	for shutter in _scene.shutters:
		shutters.append(shutter.duplicate(true))
	return [cams, shots, spans, shutters]


func _push_undo() -> void:
	_undo.append(_snapshot())
	_redo.clear()
	if _undo.size() > 200:
		_undo.pop_front()


func undo() -> void:
	if _undo.is_empty():
		return
	_redo.append(_snapshot())
	_restore(_undo.pop_back())


func redo() -> void:
	if _redo.is_empty():
		return
	_undo.append(_snapshot())
	_restore(_redo.pop_back())


func _restore(snapshot: Array) -> void:
	var typed: Array[SFCameraData] = []
	for c in snapshot[0]:
		typed.append(c)
	_scene.scene_cameras = typed
	var shots: Array[SFShot] = []
	for shot in snapshot[1]:
		shots.append(shot)
	_scene.shots = shots
	var spans: Array[SFTimeSpan] = []
	for span in snapshot[2]:
		spans.append(span)
	_scene.time_spans = spans
	var shutters: Array[SFShutter] = []
	for shutter in snapshot[3]:
		shutters.append(shutter)
	_scene.shutters = shutters
	_selected_shutter = mini(_selected_shutter, shutters.size() - 1)
	_timeline.selected_shutter = _selected_shutter
	_selected_shot = mini(_selected_shot, shots.size() - 1)
	_selected_span = mini(_selected_span, spans.size() - 1)
	_timeline.selected_shot = _selected_shot
	_timeline.selected_span = _selected_span
	if _through >= typed.size():
		_through = -1
		_piloting = false
	_rebuild_cameras()
	_mark_dirty()
	select_camera(mini(_selected, typed.size() - 1))
	_timeline.queue_redraw()


# --- Time -----------------------------------------------------------------------------------------

func get_tick() -> int:
	return _tick


func set_tick(t: int) -> void:
	_tick = clampi(t, 0, maxi(_scene.get_length() - 1, 0))
	if _piloting:
		# Moving in time drops a pilot move that isn't keyed and picks the camera up where it is.
		if _pilot_unkeyed and not _auto_key:
			_message("Pilot move not keyed: dropped.")
		_pilot_unkeyed = false
		_pilot_state = get_state(_through, _tick)
		_pilot_from(_pilot_state.transform)
	_program_time = float(_tick)
	_timeline.tick = _tick
	_show_tick()


func set_playing(on: bool) -> void:
	_playing = on
	_play_time = 0.0
	if on and _program:
		# Start from the shown tick nearest the playhead.
		var times: PackedFloat32Array = get_shown_times()
		_shown_index = 0
		while _shown_index + 1 < times.size() and times[_shown_index] < _tick - 1e-4:
			_shown_index += 1
	_play_button.icon = SFUiKit.icon(&"pause" if on else &"play")


func _process(delta: float) -> void:
	_process_fly(delta)
	if not _playing:
		return
	_play_time += delta
	var step: int = floori(_play_time * SFClock.TICKS_PER_SECOND)
	if step > 0:
		_play_time -= step / float(SFClock.TICKS_PER_SECOND)
		if _program:
			step_program(step)
		else:
			var length: int = _scene.get_length()
			set_tick((_tick + step) % maxi(length, 1))


## Program playback: [param step] shown ticks on (the time track decides which scene time each
## shows; slow-mo shows times between ticks, a hold repeats one).
func step_program(step: int = 1) -> void:
	var times: PackedFloat32Array = get_shown_times()
	if times.is_empty():
		return
	_shown_index = (_shown_index + step) % times.size()
	var time: float = times[_shown_index]
	_tick = clampi(floori(time + 1e-4), 0, maxi(_scene.get_length() - 1, 0))
	_program_time = time
	_timeline.tick = _tick
	_show_tick()


func get_program_time() -> float:
	return _program_time


func _show_tick() -> void:
	if _scene == null:
		return
	for p in _posers:
		p.show_tick(_tick)
	_tick_label.text = "%d  ·  %.2f s" % [_tick, _tick / float(SFClock.TICKS_PER_SECOND)]
	var cam: SFCameraData = get_selected_camera()
	if _card != null and cam != null:
		_card.sync(_shown_state(_selected), cam.key_at(_tick) != null, _rail_t_at(cam, _tick), _tick)
	_sync_view()
	_overlay.queue_redraw()


## Puts the stage camera, the gizmos, the fisheye and the pixel views where they belong.
func _sync_view() -> void:
	if _scene == null or _camera == null:
		return
	var aspect: float = _stage.size.x / maxf(_stage.size.y, 1.0) if _stage.size.y > 0 else 16.0 / 9.0
	var smear: float = 0.0
	var flash: float = 0.0
	var picture: Dictionary = get_picture(_program_time) if _program and _through < 0 else {}
	if not picture.is_empty() and picture[&"state"] != null:
		var cam: SFCameraData = _scene.find_camera(picture[&"camera"])
		_camera.show_data(cam)
		_camera.apply_state(picture[&"state"])
		_camera.cull_mask &= ~GIZMO_LAYER_BIT
		smear = picture[&"smear"]
		flash = picture[&"flash"]
	elif _through >= 0:
		var cam: SFCameraData = _scene.scene_cameras[_through]
		_camera.show_data(cam)
		_camera.apply_state(_shown_state(_through))
		_camera.cull_mask &= ~GIZMO_LAYER_BIT
	else:
		_camera.pixels_per_metre = 0.0
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = free_fov
		_camera.near = 0.05
		_camera.far = 500.0
		_camera.fisheye = 0.0
		_camera.letterbox = 0.0
		if _camera.is_inside_tree():
			_free.apply(_camera)
		else:
			_camera.transform = _free.get_transform()
		_camera.cull_mask |= GIZMO_LAYER_BIT
	var program_cam: int = -1
	if not picture.is_empty():
		for i in _scene.scene_cameras.size():
			if _scene.scene_cameras[i].id == picture[&"camera"]:
				program_cam = i
	for i in _gizmos.size():
		_gizmos[i].visible = i != _through and i != program_cam
		if i != _through:
			_gizmos[i].show_state(get_state(i, _tick), aspect, i == _selected)
	_fisheye_material.set_shader_parameter(&"strength", _camera.fisheye)
	_fisheye_material.set_shader_parameter(&"aspect", aspect)
	_fisheye_material.set_shader_parameter(&"smear", smear)
	_fisheye_material.set_shader_parameter(&"flash", flash)
	_sync_film(picture, aspect)
	_sync_pixels()


# --- Render (#38) -----------------------------------------------------------------------------------

## The world of the stage (the renderer films it with its own camera).
func get_stage_world() -> World3D:
	return _viewport.world_3d


func get_renderer() -> SFSceneRenderer:
	return _renderer


## Shows or hides the stage's backdrop: the ground plane, the grid and the background colour (hidden =
## the world clears to transparent). The renderer hides it for a green-screen render (docs/ULTS.md).
func set_backdrop_visible(on: bool) -> void:
	if _ground != null:
		_ground.visible = on
	if _grid != null:
		_grid.visible = on
	if _environment != null:
		_environment.background_mode = Environment.BG_COLOR if on else Environment.BG_CLEAR_COLOR


## Folder a render of the scene goes to: next to the scene file, else res://stickframe/renders/<id>.
func render_folder() -> String:
	var id: String = String(_scene.id) if not String(_scene.id).is_empty() else "scene"
	if not _scene_path.is_empty():
		return _scene_path.get_base_dir().path_join("%s_render" % _scene_path.get_file().get_basename())
	return "res://stickframe/renders".path_join(id)


## Render settings as one card: size presets, frame rate (every tick or on 2s), pixel look, and the
## Render button.
func _build_render_panel() -> void:
	_render_panel = PopupPanel.new()
	_render_panel.name = "RenderPanel"
	add_child(_render_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(8))
	box.custom_minimum_size.x = SFUiKit.px(320)
	_render_panel.add_child(box)
	box.add_child(SFUiKit.label("Render the program", &"SFTitleLabel"))
	box.add_child(SFUiKit.label("Size", &"SFDimLabel"))
	var sizes: Array[Vector2i] = [Vector2i(352, 200), Vector2i(640, 360), Vector2i(1280, 720)]
	var size_strip := SFUiKit.segmented([
		[&"pixel", "352×200", "The v45 ult size."],
		[&"img", "640×360", "Half HD."],
		[&"img", "1280×720", "HD."],
	], func(i: int) -> void: _renderer.size = sizes[i])
	SFUiKit.select_segment(size_strip, 1)
	box.add_child(size_strip)
	box.add_child(SFUiKit.label("Frames", &"SFDimLabel"))
	var rate := SFUiKit.segmented([
		[&"frames", "60 / s", "A frame every shown tick."],
		[&"hold", "On 2s", "A frame every second tick (30 / s)."],
	], func(i: int) -> void: _renderer.ticks_per_frame = i + 1)
	SFUiKit.select_segment(rate, 1)
	box.add_child(rate)
	var look := CheckButton.new()
	look.text = "Pixel look"
	look.button_pressed = true
	look.tooltip_text = "Each actor in its palette at the camera's pixel scale; off = clay."
	look.toggled.connect(func(on: bool) -> void: _renderer.pixel_look = on)
	box.add_child(look)
	var clear := CheckButton.new()
	clear.text = "Transparent background"
	clear.button_pressed = _renderer.transparent_background
	clear.tooltip_text = "Green screen: only the actors and effects, no ground or background. The game draws the frames over its own map, seen through the same cameras."
	clear.toggled.connect(func(on: bool) -> void: _renderer.transparent_background = on)
	box.add_child(clear)
	box.add_child(SFUiKit.button("Render", &"bake", "Write the frames and the cinematic.", func() -> void:
		_render_panel.hide()
		render_scene(), &"SFAccentButton"))


func _open_render_panel() -> void:
	var at: Vector2 = _render_button.get_screen_position() + Vector2(0, _render_button.size.y)
	_render_panel.popup(Rect2i(Vector2i(at), Vector2i.ZERO))


## Renders the program into [param folder] (default [method render_folder]). Await it.
func render_scene(folder: String = "") -> SFCinematic:
	if _scene.shots.is_empty():
		_message("Add a shot first (Cut): the render films the program.")
		return null
	var out: String = folder if not folder.is_empty() else render_folder()
	var warnings: Array[String] = []
	for cam in _scene.scene_cameras:
		for f in cam.style_warnings():
			warnings.append("%s: %s" % [cam.label, SFFilter.NAMES[f.kind]])
	_render_button.disabled = true
	var was_pixels: bool = _pixels_on
	if _renderer.pixel_look and not was_pixels:
		set_pixels(true)
	var result: SFCinematic = await _renderer.render(self, out)
	if _renderer.pixel_look and not was_pixels:
		set_pixels(false)
	_render_button.disabled = false
	if result == null:
		_message("Render stopped.")
		return null
	var text: String = "Rendered %d frames to %s." % [result.frame_paths.size(), out]
	if not warnings.is_empty():
		text += " Flagged (breaks the style): " + ", ".join(warnings) + "."
	_message(text)
	return result


# --- Film (#37) ------------------------------------------------------------------------------------

## The camera whose picture the stage shows (Program's shot camera or the one looked through), or
## null in the free view.
func get_shown_camera() -> SFCameraData:
	if _is_program_view():
		return _scene.find_camera(get_picture(_program_time)[&"camera"])
	return _scene.scene_cameras[_through] if _through >= 0 and _through < _scene.scene_cameras.size() else null


## Film uniforms shown now ([method SFFilm.uniforms]); empty in the free view.
func get_film() -> Dictionary:
	var cam: SFCameraData = get_shown_camera()
	if cam == null and not _is_program_view():
		return {}
	return SFFilm.uniforms(cam, _scene, _program_time if _is_program_view() else float(_tick))


func _sync_film(_picture: Dictionary, aspect: float) -> void:
	if _film_rect == null:
		return
	var u: Dictionary = get_film()
	_film_rect.visible = not u.is_empty() and SFFilm.is_active(u)
	if _film_rect.visible:
		SFFilm.apply(_film_material, u)
		_film_material.set_shader_parameter(&"aspect", aspect)


## Ends the scene with a shutter closing ([member SFShutter.duration] ticks before the end).
func add_shutter_end() -> SFShutter:
	_push_undo()
	var shutter := SFShutter.new()
	shutter.closing = true
	shutter.tick = maxi(_scene.get_length() - 1 - shutter.duration, 0)
	_scene.shutters.append(shutter)
	select_shutter(_scene.shutters.size() - 1)
	_message("Shutter closes from tick %d to the end." % shutter.tick)
	return shutter


func remove_shutter(index: int) -> void:
	if index < 0 or index >= _scene.shutters.size():
		return
	_push_undo()
	_scene.shutters.remove_at(index)
	select_shutter(-1)


func select_shutter(index: int) -> void:
	_selected_shutter = index if index < _scene.shutters.size() else -1
	_timeline.selected_shutter = _selected_shutter
	_rebuild_edit_cards()
	_timeline.queue_redraw()
	_show_tick()


# --- Pixel look -----------------------------------------------------------------------------------

## Pixel look on the stage: each actor in its own palette at the shown camera's pixel scale.
func set_pixels(on: bool) -> void:
	_pixels_on = on
	_pixels_button.set_pressed_no_signal(on)
	_sync_pixels()


func get_pixel_views() -> Array[SFPixelView]:
	return _pixel_views


func _rebuild_pixel_views() -> void:
	for v in _pixel_views:
		_drop(v)
	for r in _pixel_rects:
		_drop(r)
	_pixel_views.clear()
	_pixel_rects.clear()
	for poser in _posers:
		var view := SFPixelView.new()
		view.look = pixel_look
		view.follow_camera = _camera
		view.fit_to_camera = true
		view.snap_to_pixels = false
		view.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(view)
		view.subject = poser.get_stickman()
		_pixel_views.append(view)
		var rect := TextureRect.new()
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.material = _fisheye_material
		rect.texture = view.get_texture()
		_stage.add_child(rect)
		_stage.move_child(rect, _film_rect.get_index())
		_pixel_rects.append(rect)
	_sync_pixels()


func _sync_pixels() -> void:
	if _pixel_back == null:
		return
	_pixel_back.visible = _pixels_on
	for i in _pixel_views.size():
		_pixel_views[i].process_mode = Node.PROCESS_MODE_INHERIT if _pixels_on else Node.PROCESS_MODE_DISABLED
		_pixel_rects[i].visible = _pixels_on
		if _pixels_on:
			_pixel_views[i].sync()


# --- Distance -------------------------------------------------------------------------------------

## Metres between the first two actors on the ground (their feet points), or -1 with fewer actors.
func get_distance() -> float:
	if _posers.size() < 2:
		return -1.0
	var a: Vector3 = _posers[0].point(&"root", _tick)
	var b: Vector3 = _posers[1].point(&"root", _tick)
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Overlay --------------------------------------------------------------------------------------

func _to_screen(world: Vector3) -> Vector2:
	if _camera.is_position_behind(world):
		return Vector2(-1e6, -1e6)
	var p: Vector2 = _camera.unproject_position(world)
	var vp: Vector2 = Vector2(_viewport.size)
	if vp.x <= 0 or vp.y <= 0:
		return p
	var uv: Vector2 = p / vp
	if (_through >= 0 or _is_program_view()) and _camera.fisheye > 0.0:
		# Overlays follow the bent image.
		uv = SFCamera.fisheye_screen(uv, _camera.fisheye, vp.x / vp.y)
	return uv * _stage.size


func _draw_overlay() -> void:
	var font: Font = _overlay.get_theme_default_font()
	var fs: int = _overlay.get_theme_default_font_size()
	var w: float = _overlay.size.x
	var h: float = _overlay.size.y
	if _through >= 0 or _is_program_view():
		var bar: float = SFCamera.letterbox_bar(_camera.letterbox) * h
		if bar > 0.5:
			_overlay.draw_rect(Rect2(0, 0, w, bar), Color.BLACK)
			_overlay.draw_rect(Rect2(0, h - bar, w, bar), Color.BLACK)
	if _show_thirds:
		var c := Color(1, 1, 1, 0.25)
		for k in [1.0 / 3.0, 2.0 / 3.0]:
			_overlay.draw_line(Vector2(w * k, 0), Vector2(w * k, h), c)
			_overlay.draw_line(Vector2(0, h * k), Vector2(w, h * k), c)
	if _show_distance and _posers.size() >= 2:
		var a: Vector3 = _posers[0].point(&"root", _tick)
		var b: Vector3 = _posers[1].point(&"root", _tick)
		var sa: Vector2 = _to_screen(a)
		var sb: Vector2 = _to_screen(b)
		var text: String = "%.2f m" % get_distance()
		if sa.x > -1e5 and sb.x > -1e5:
			_overlay.draw_dashed_line(sa, sb, distance_colour, 2.0, 8.0)
			_overlay.draw_circle(sa, 4.0, distance_colour)
			_overlay.draw_circle(sb, 4.0, distance_colour)
			var mid: Vector2 = (sa + sb) * 0.5 + Vector2(0, -8)
			var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_overlay.draw_rect(Rect2(mid - Vector2(tw * 0.5 + 6, fs + 2), Vector2(tw + 12, fs + 8)), Color(0, 0, 0, 0.6))
			_overlay.draw_string(font, mid - Vector2(tw * 0.5, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, distance_colour)
	# What the stage shows, top left.
	var chip: String = "Free view"
	if _is_program_view():
		var pic: Dictionary = get_picture(_program_time)
		var pcam: SFCameraData = _scene.find_camera(pic[&"camera"])
		chip = "Program" + ("  ·  " + (pcam.label if not pcam.label.is_empty() else String(pcam.id)) if pcam != null else "  ·  no shots yet (Cut)")
	elif _through >= 0:
		var cam: SFCameraData = _scene.scene_cameras[_through]
		chip = ("Piloting " if _piloting else "Through ") + (cam.label if not cam.label.is_empty() else String(cam.id))
		if _piloting and _pilot_unkeyed:
			chip += "  ·  not keyed (K)"
	var cw: float = font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_overlay.draw_rect(Rect2(10, 10, cw + 16, fs + 12), Color(0, 0, 0, 0.55))
	_overlay.draw_string(font, Vector2(18, 10 + fs + 3), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.85, 0.35) if _piloting else Color.WHITE)


# --- Input ----------------------------------------------------------------------------------------

func _on_stage_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null:
		_on_mouse_button(mb)
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		_on_mouse_motion(mm)
		return
	var key := event as InputEventKey
	if key != null:
		_on_key(key)


## The view the controls move: the pilot while piloting, else the free view (not while looking
## through a camera without piloting it).
func _nav() -> SFFreeView:
	if _piloting:
		return _pilot
	return _free if _through < 0 else null


func _on_key(key: InputEventKey) -> void:
	_held_keys[key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode] = key.pressed
	if not key.pressed or key.echo:
		return
	var handled := true
	if key.ctrl_pressed and key.keycode == KEY_Z:
		if key.shift_pressed:
			redo()
		else:
			undo()
	elif key.ctrl_pressed and key.keycode == KEY_S:
		save_scene()
	elif _flying:
		handled = false
	elif key.keycode == KEY_K:
		key_camera()
	elif key.keycode == KEY_C:
		add_shot()
	elif key.keycode == KEY_P:
		set_program(not _program)
	elif key.keycode == KEY_SPACE:
		set_playing(not _playing)
	elif key.keycode == KEY_LEFT:
		set_tick(_tick - 1)
	elif key.keycode == KEY_RIGHT:
		set_tick(_tick + 1)
	elif key.keycode == KEY_HOME:
		set_tick(0)
	elif key.keycode == KEY_END:
		set_tick(_scene.get_length() - 1)
	elif key.keycode == KEY_DELETE:
		delete_key()
	elif key.keycode == KEY_ESCAPE:
		look_through(-1)
	elif key.keycode == KEY_TAB:
		set_pixels(not _pixels_on)
	else:
		handled = false
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()


func _process_fly(delta: float) -> void:
	if not _flying:
		return
	var nav: SFFreeView = _nav()
	if nav == null:
		return
	var input := Vector3(_key_axis(KEY_D, KEY_A), _key_axis(KEY_E, KEY_Q), _key_axis(KEY_W, KEY_S))
	if input != Vector3.ZERO:
		nav.fly(input, delta, _held_keys.get(KEY_SHIFT, false))
		_nav_moved()


func _key_axis(positive: Key, negative: Key) -> float:
	return (1.0 if _held_keys.get(positive, false) else 0.0) - (1.0 if _held_keys.get(negative, false) else 0.0)


func _on_mouse_button(mb: InputEventMouseButton) -> void:
	var nav: SFFreeView = _nav()
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		if not mb.pressed or nav == null:
			return
		var closer: bool = mb.button_index == MOUSE_BUTTON_WHEEL_UP
		if _flying:
			nav.fly_speed *= fly_speed_step if closer else 1.0 / fly_speed_step
		elif _piloting:
			# The wheel zooms the lens of a piloted camera.
			if _pilot_state.projection == SFCameraData.ProjectionKind.ORTHOGRAPHIC:
				_pilot_state.size = maxf(_pilot_state.size * (1.0 / zoom_step if closer else zoom_step), 0.05)
			else:
				_pilot_state.fov = clampf(_pilot_state.fov + (-pilot_fov_step if closer else pilot_fov_step), 1.0, 170.0)
			_pilot_changed()
		else:
			nav.zoom(1.0 / zoom_step if closer else zoom_step)
			_nav_moved()
		return
	if mb.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = mb.pressed and nav != null
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		_flying = mb.pressed and nav != null
		if not mb.pressed:
			_held_keys.clear()
		return
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_overlay.grab_focus()
		var hit: int = pick_camera(mb.position)
		if hit >= 0:
			select_camera(hit)


## The camera whose gizmo is under [param pos] on the stage, or -1.
func pick_camera(pos: Vector2) -> int:
	var best: int = -1
	var best_d: float = pick_radius
	for i in _gizmos.size():
		if i == _through:
			continue
		var s: Vector2 = _to_screen(get_state(i, _tick).transform.origin)
		var d: float = s.distance_to(pos)
		if d < best_d:
			best_d = d
			best = i
	return best


func _on_mouse_motion(mm: InputEventMouseMotion) -> void:
	var nav: SFFreeView = _nav()
	if nav == null:
		return
	if _flying:
		nav.look(mm.relative * orbit_speed)
		_nav_moved()
	elif _panning:
		if mm.shift_pressed:
			nav.pan(mm.relative, 2.0 * nav.distance * tan(deg_to_rad(_camera.fov) * 0.5) / maxf(_stage.size.y, 1.0))
		else:
			nav.orbit(mm.relative * orbit_speed)
		_nav_moved()


func _nav_moved() -> void:
	if _piloting:
		_pilot_state.transform = _pilot.get_transform()
		_pilot_changed()
	else:
		_sync_view()
		_overlay.queue_redraw()


## The pilot moved the camera or its lens: show it, and key it when Auto key is on.
func _pilot_changed() -> void:
	if _auto_key:
		var cam: SFCameraData = get_selected_camera()
		if cam != null:
			_push_undo()
			_write_key(cam, _selected)
			_pilot_unkeyed = false
			_mark_dirty()
			_timeline.queue_redraw()
	else:
		_pilot_unkeyed = true
	_show_tick()


# --- Status ---------------------------------------------------------------------------------------

func _message(text: String) -> void:
	if _status != null:
		_status.text = text


func get_message() -> String:
	return _status.text if _status != null else ""


func _hint(keys: String, text: String) -> void:
	var chip := SFUiKit.label(keys, &"SFDimLabel")
	chip.add_theme_color_override(&"font_color", SFUiKit.style.text)
	_hints.add_child(chip)
	_hints.add_child(SFUiKit.label(text, &"SFDimLabel"))


func _update_hints() -> void:
	if _hints == null:
		return
	for c in _hints.get_children():
		_drop(c)
	if _piloting:
		_hint("RMB + WASD", "fly the camera")
		_hint("MMB", "orbit")
		_hint("Wheel", "lens")
		_hint("K", "key")
		_hint("Esc", "free view")
	elif _through >= 0:
		_hint("Pilot", "to move this camera")
		_hint("Esc", "free view")
	else:
		_hint("RMB + WASD", "fly")
		_hint("MMB", "orbit")
		_hint("Shift + MMB", "pan")
		_hint("Click", "pick a camera")
		_hint("C", "cut")
		_hint("P", "program")
		_hint("Space", "play")


## Takes [param node] out of the tree now and frees it later, so a rebuilt node can reuse its name.
static func _drop(node: Node) -> void:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.queue_free()
