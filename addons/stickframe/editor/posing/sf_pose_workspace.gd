@tool
class_name SFPoseWorkspace
extends VBoxContainer
## The Pose workspace (#12): a stage with the stickman, the library of clips and poses on the
## left, the inspector on the right and the timeline under them (layout: #6, docs/EDITOR_UI.md).
##
## 2D views (side, other side, front, back) are orthographic: dragging a joint turns the bone it
## ends in the view plane ([SFPoseRig]). The 3D view orbits freely; there a click on a joint shows
## three rings centred on it that turn the bone starting there (#109: the knee's bend the shin; the
## hip joints get handles of their own in 3D), in that bone's own axes (never the camera's); the
## status line says what they turn. A ring under the cursor wins over a joint behind it. A drag keeps going when the cursor leaves the stage (the stage keeps the mouse
## while a button is held).
##
## Mouse: left drag = pose, right click on a hand or foot = pin / unpin, middle drag = pan
## (2D) or orbit (3D), wheel = zoom. Ctrl while turning snaps to [member SFPosingSettings.angle_snap].
## Ctrl+Z / Ctrl+Shift+Z = undo / redo.
##
## Free view in 3D (#11, docs/CAMERA_DIRECTOR.md §1): Shift + middle drag pans, hold the right
## button to look around and fly with W A S D (Q down, E up, Shift fast, wheel = speed). F frames
## the selected joint (or the whole figure). Numpad 1 / 3 / 7 snap to front / side / top
## (Ctrl = the opposite side), numpad 5 goes back to 3D. Tab shows the pixel look ([SFPixelView]).

enum View { SIDE, OTHER_SIDE, FRONT, BACK, FREE_3D, TOP }
## How the styled pixel result shows on the stage.
enum Preview { OFF, PIXELS, OVERLAY, CORNER }
## Inspector tabs.
enum Tab { POSE, TIMING, MOTION, PHYSICS, EVENTS, CHAIN }

const VIEW_NAMES: PackedStringArray = ["Side", "Other side", "Front", "Back", "3D", "Top"]
const VIEW_TOOLTIPS: PackedStringArray = [
	"Side view (numpad 3). Drag a joint to turn the bone it ends in this plane; bone lengths and depth stay.",
	"The other side (Ctrl + numpad 3).",
	"Front view (numpad 1).",
	"Back view (Ctrl + numpad 1).",
	"3D (numpad 5): orbit with the middle mouse button, fly with the right button + W A S D, turn a joint with its rings.",
	"Top view (numpad 7).",
]
const PREVIEW_NAMES: PackedStringArray = ["Off", "Pixels only", "Overlay", "Corner"]
## Longest hold offered, in frames per drawing.
const MAX_HOLD: int = 12
## Most frames onion skin shows before or after the playhead (#13).
const MAX_ONION: int = 12
## Direction from the character to the camera for each 2D view (the fighter faces +X, right is +Z).
## The 3D view has none (free camera).
const VIEW_DIRECTIONS: Array[Vector3] = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3.ZERO, Vector3(0, 1, 0)]
## Screen-up of each 2D view. Top: +X (facing) points right, like the side view.
const VIEW_UPS: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3(0, 0, -1)]
const PRESET_DIR: String = "res://addons/stickframe/core/model/presets"
## What a handle is called in the UI: the joint, not the bone name.
const JOINT_NAMES: Dictionary[StringName, String] = {
	&"Hips": "Hips", &"Neck": "Neck (bends the spine)", &"Head": "Head (turns the neck)", &"HeadTop": "Top of the head",
	&"LeftUpperArm": "Left shoulder", &"LeftLowerArm": "Left elbow", &"LeftHand": "Left hand", &"LeftHandTip": "Left stump end",
	&"RightUpperArm": "Right shoulder", &"RightLowerArm": "Right elbow", &"RightHand": "Right hand", &"RightHandTip": "Right stump end",
	&"LeftLowerLeg": "Left knee", &"LeftFoot": "Left foot", &"LeftToes": "Left ball of the foot", &"LeftToeTip": "Left toe tip (bends the toes)",
	&"LeftUpperLeg": "Left hip", &"RightUpperLeg": "Right hip",
	&"RightLowerLeg": "Right knee", &"RightFoot": "Right foot", &"RightToes": "Right ball of the foot", &"RightToeTip": "Right toe tip (bends the toes)",
}
## What a bone is called in the UI (the status line says which bone the rings turn, #109). Left
## bones use their right twin's name with "left".
const BONE_NAMES: Dictionary[StringName, String] = {
	&"Hips": "hips", &"UpperChest": "back", &"Neck": "neck", &"Head": "head",
	&"RightShoulder": "collarbone", &"RightUpperArm": "upper arm", &"RightLowerArm": "forearm", &"RightHand": "hand",
	&"RightUpperLeg": "thigh", &"RightLowerLeg": "shin", &"RightFoot": "foot", &"RightToes": "toes",
}
const AXIS_COLOURS: Array[Color] = [Color(0.95, 0.3, 0.3), Color(0.4, 0.85, 0.35), Color(0.35, 0.55, 1.0)]

## Look of the editor stage. Not the game look: a lit clay so the volume reads while posing.
@export var clay_colour: Color = Color(0.72, 0.72, 0.72)
@export var far_clay_colour: Color = Color(0.5, 0.5, 0.52)
@export var background_colour: Color = Color(0.16, 0.17, 0.19)
@export var ground_colour: Color = Color(0.24, 0.25, 0.28)
## Handle and ring sizes, in screen pixels.
@export var handle_radius: float = 6.0
@export var pick_radius: float = 10.0
## Handles closer than this on screen count as overlapping; the one nearer the camera wins.
@export var overlap_pixels: float = 3.0
@export var ring_pixels: float = 70.0
@export var ring_pick: float = 7.0
## Camera framing.
@export var focus_height: float = 1.0
@export var ortho_size: float = 2.6
@export var camera_distance: float = 4.5
@export var orbit_speed: float = 0.008
@export var zoom_step: float = 1.1
## Free view: radius framed by F when nothing is selected, and around a selected joint.
@export var frame_figure_radius: float = 1.1
@export var frame_joint_radius: float = 0.35
## Field of view of the 3D view, degrees.
@export var free_fov: float = 40.0
## How much one wheel step changes the fly speed.
@export var fly_speed_step: float = 1.25
## Largest pixel preview, in art pixels (keeps the light pass small when zoomed far out).
@export var max_preview_height: int = 540
## Opacity of the pixel result in the Overlay preview, and its share of the stage in Corner.
@export var overlay_opacity: float = 0.65
@export var corner_share: float = 0.4
## The pixel look shown by the styled preview.
@export var pixel_look: SFPixelLook
## How far short of the weapon's far end its drag handle sits, in metres.
@export var weapon_handle_inset: float = 0.05
## Starting height of the timeline area under the stage (drag the split to change it).
@export var timeline_height: float = 250.0
@export var settings: SFPosingSettings
## Gravity, strengths and the mass table for the balance and force readouts.
@export var physics_tuning: SFPhysicsTuning
## Joints listed under Joint effort, hardest first.
@export var effort_rows: int = 4
## How far each joint turns (#93).
@export var joint_limits: SFJointLimits
## How feet that change place between keys on the ground are lifted (#102).
@export var step_settings: SFStepSettings
## Onion skin (#13): colour of the frames before and after the playhead, and the opacity of the
## nearest and the farthest one.
@export var onion_before_colour: Color = Color(1.0, 0.45, 0.4)
@export var onion_after_colour: Color = Color(0.45, 0.9, 0.5)
@export var onion_near_alpha: float = 0.6
@export var onion_far_alpha: float = 0.12
## Limit view (#110): colours of an angle inside its range, within [member limit_near_degrees] of
## its end, and at or past it; how finely the range fans are drawn and how long they are (share of
## the bone's length).
@export var limit_ok_colour: Color = Color(0.4, 0.85, 0.45)
@export var limit_near_colour: Color = Color(1.0, 0.75, 0.25)
@export var limit_over_colour: Color = Color(1.0, 0.3, 0.3)
@export var limit_side_colour: Color = Color(0.45, 0.7, 1.0)
@export var limit_near_degrees: float = 5.0
@export var limit_fan_steps: int = 24
@export var limit_fan_reach: float = 1.0
## Playback (#16): speeds offered (1 = game speed) and the compare figure's colour, how far apart
## the two figures stand side by side (metres) and from how far apart a joint counts as different.
@export var play_speeds: PackedFloat32Array = PackedFloat32Array([0.25, 0.5, 1.0])
@export var compare_colour: Color = Color(0.95, 0.5, 1.0, 0.85)
## Colour of the balance assist's suggested pose (#20), drawn as a ghost.
@export var assist_colour: Color = Color(0.35, 0.85, 0.75, 0.9)
## Where a proposed step should land (#54).
@export var step_colour: Color = Color(1.0, 0.75, 0.3, 0.95)
@export var compare_side_offset: float = 1.0
@export var compare_diff_metres: float = 0.02

var _stage: Control
var _viewport: SubViewport
var _camera: Camera3D
var _stickman: SFStickman
var _rig: SFPoseRig
var _status: Label
var _hints: HBoxContainer
var _pin_figure: SFPinFigure
var _character_list: OptionButton
var _view_buttons: Array[Button] = []
var _view_strip: PanelContainer
var _top: PanelContainer
var _toolbar: HBoxContainer
var _library: SFLibrary
var _inspector: PanelContainer
var _tab_strip: PanelContainer
var _panes: Array[VBoxContainer] = []
var _tab: Tab = Tab.POSE
var _wide: bool = false
var _forces_column: VBoxContainer
var _forces_pane: VBoxContainer
var _forces_toggle: Button
var _selection_label: Label
var _pose_balance: Control
var _feet_bar: SFBar
var _feet_bar_small: SFBar
var _balance_label: Label
var _effort_grid: GridContainer
var _body_grid: GridContainer
var _clip_stats: GridContainer
var _clip_lines: VBoxContainer
var _clip_label: Label
var _clip_path: String = ""
var _bake_button: Button
var _characters: Array[Dictionary] = []

var _view: View = View.SIDE
var _focus: Vector3 = Vector3.ZERO
var _zoom: float = 1.0

var _hover: StringName = &""
var _hover_ring: int = -1
var _selected: StringName = &""
var _physics_card: SFPhysicsCard
var _physics_pass: SFPhysicsPass
var _physics_dirty: bool = true
## The figure shows the physics layer on top of the keys (edits put the keys back first).
var _physics_shown: bool = false
## The balance assist's last suggestion (#20): {frame, keyed, suggested, result}; empty = none.
var _assist_suggestion: Dictionary = {}
var _assist_lines := PackedVector3Array()
## Marker kinds Stabilise clip uses for step proposals (#54): left foot, right foot.
const STEP_MARKERS: Array[StringName] = [&"step_left", &"step_right"]
## What the last Stabilise clip did (#54), shown on the card.
var _stabilise_note: String = ""
var _ragdoll_card: SFRagdollCard
## Simulated ragdoll poses, one per tick from the start frame (#22); rebuilt after a change.
var _ragdoll_frames: Array[SFPose] = []
var _ragdoll_dirty: bool = true
var _ragdoll_note: String = ""
var _dragging: StringName = &""
var _drag_ring: int = -1
var _drag_ring_tangent: Vector2 = Vector2.ZERO
var _drag_ring_pixels: float = 1.0
var _drag_ring_total: float = 0.0
var _drag_ring_applied: float = 0.0
var _panning: bool = false
var _free: SFFreeView = SFFreeView.new()
var _flying: bool = false
var _held_keys: Dictionary[Key, bool] = {}
var _grid: SFStageGrid
var _pixel_view: SFPixelView
var _pixel_back: ColorRect
var _pixel_rect: TextureRect
var _preview: Preview = Preview.OFF
var _preview_list: OptionButton

## Undo history: {pose, frame} entries ([method _undo_entry]).
var _undo: Array[Dictionary] = []
## Hands and feet that must not attach to a contact while the playhead is between keys (#118);
## a new key takes them over. On a key its own [member SFKey.attach_off] counts.
var _stage_attach_off: Array[StringName] = []
var _contacts_box: VBoxContainer
const CONTACT_COLOUR := Color(0.35, 0.85, 0.95, 0.85)
## Size (metres) a plane without a size is drawn at, and a line without a length.
const CONTACT_DRAW_SIZE: float = 3.0
var _redo: Array[Dictionary] = []
var _file_dialog: FileDialog
var _carried_pose: SFPose
## Pose copied with Ctrl+C, pasted with Ctrl+V (#13).
var _clipboard: SFPose
## Onion skin (#13): on/off, frames shown on each side, and the bone lines of each shown frame
## ({lines: pairs of skeleton-space points, colour}).
var _onion_on: bool = false
var _onion_before: int = 2
var _onion_after: int = 2
var _onion: Array[Dictionary] = []
var _onion_button: Button
var _onion_panel: PopupPanel
var _onion_sliders: Array[HSlider] = []
var _onion_counts: Array[Label] = []
## Limit view (#110) on/off.
var _show_limits: bool = false
## Problems list (#106, #113): every problem of the clip, the toolbar badge and its pop-up.
var _problems: Array[Dictionary] = []
var _problems_badge: Button
var _problems_panel: PopupPanel
var _problems_list: SFProblemsList
var _timeline_scroll: ScrollContainer
## Group title of each kind of problem, in the order groups are listed.
const PROBLEM_GROUPS: Dictionary[StringName, String] = {
	&"lost_key": "Keys", &"limit": "Joint limits", &"effort": "Strength",
	&"tip": "Balance and ground", &"pull": "Balance and ground", &"slip": "Balance and ground", &"air": "In the air",
}
var _limits_view_button: Button
## Playback (#16): speed, loop on/off and range, the game tick shown between frames (-1 = the
## frame itself), the clip compared against and how it is shown.
var _play_speed: float = 1.0
var _loop_on: bool = true
var _loop_button: Button
var _speed_strip: PanelContainer
var _shown_tick: int = -1
enum Compare { OFF, OVERLAY, SIDE_BY_SIDE }
var _compare_clip: SFAnimation
var _compare_name: String = ""
var _compare_mode: Compare = Compare.OVERLAY
var _compare_hidden: bool = false
var _compare_lines := PackedVector3Array()
var _compare_joints: Dictionary[StringName, Vector3] = {}
var _compare_diff: Array[Dictionary] = []
var _compare_button: Button
var _compare_panel: PopupPanel
var _compare_info: Label
var _compare_strip: PanelContainer
var _compare_dialog: FileDialog
var _grips: SFGripRig
var _statics: SFPoseStatics
var _show_forces: bool = true
## Joint limits (#93): on by default; their ranges live in [member joint_limits].
var _use_limits: bool = true
## What a drag on the hips handle does; Shift does the other one.
enum HipsMode { WHOLE_FIGURE, HIPS_ONLY }
var _hips_mode: HipsMode = HipsMode.WHOLE_FIGURE
var _shift_held: bool = false
## Inbetween modes of the key that starts the section under the playhead (#96).
var _ease_whole: OptionButton
## Spacing chart of the transition from the playhead's key (#15).
var _spacing_card: SFSpacingCard
## Exaggeration layer for the selected joint on this frame (#17).
var _exaggeration_card: SFExaggerationCard
var _travel_card: SFTravelCard
## Events of the clip (#27): add, lanes, the selected event.
var _events_panel: SFEventsPanel
## Transitions tester (#18): clips in a row, played on the stage while its tab is open.
var _transitions_panel: SFTransitionsPanel
var _transitions_active: bool = false
## Camera centre before the tester took the stage; put back when it leaves.
var _focus_before_chain: Vector3
var _parts_card: SFFoldCard
var _part_figure: SFPartFigure
var _part_strip: PanelContainer
var _part_label: Label
var _release_slider: HSlider
var _release_label: Label
var _catch_slider: HSlider
var _catch_label: Label
var _inbetween_label: Label
## Steps between keys (#102): mode strip, custom arc sliders, what the automatic step does.
var _step_strip: PanelContainer
var _step_sliders: Dictionary[StringName, HSlider] = {}
var _step_label: Label
## Steps from the key before the playhead to the next one, measured when the frame was shown.
var _step_plan: Array[Dictionary] = []
var _weapon_box: VBoxContainer
var _reference: SFPoseReference
var _reference_dialog: FileDialog
var _reference_controls: Array[Control] = []

# Timeline (#14).
var _clip: SFAnimation
var _timeline: SFTimeline
var _frame_label: Label
var _frame_info: Label
var _hold_list: OptionButton
var _key_menu: MenuButton
var _zoom_slider: HSlider
var _clip_settings: PopupPanel
var _rate_spin: SpinBox
var _stepped_box: CheckBox
var _play_button: Button
var _clip_dialog: FileDialog
var _clock := SFClock.new()
var _playing: bool = false
var _play_start_frame: int = 0
var _analysis: Dictionary = {}
var _analysis_dirty: bool = false
var _analysis_wait: float = 0.0

# Flights (#89).
var _flight_label: Label
var _flight_mode: OptionButton
var _flight_fix_button: Button
var _flight_section: Control
var _hips_strip: PanelContainer
var _flight: Dictionary = {}
var _flight_solution: Dictionary = {}
var _flight_fix: Dictionary = {}
var _flight_arc := PackedVector3Array()
var _flight_ghost := PackedVector3Array()  # pairs of points: bone lines of the landing ghost


func _ready() -> void:
	if settings == null:
		settings = SFPosingSettings.new()
	if physics_tuning == null:
		physics_tuning = SFPhysicsTuning.new()
	if joint_limits == null:
		joint_limits = SFJointLimits.make_default()
	if step_settings == null:
		step_settings = SFStepSettings.new()
	if pixel_look == null:
		pixel_look = SFPixelLook.new()
	_focus = Vector3(0, focus_height, 0)
	_free.focus = _focus
	_free.distance = camera_distance
	_build_layout()
	_load_presets()
	_set_view(View.SIDE)
	new_clip()
	_library.refresh()
	_update_wide()


# --- Building the UI ------------------------------------------------------------------------------

func _build_stage() -> void:
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true

	var container := SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(_viewport)

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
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
	plane.size = Vector2(8, 8)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = ground_colour
	ground_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.material_override = ground_mat
	_viewport.add_child(ground)
	_grid = SFStageGrid.new()
	_grid.name = "Grid"
	_viewport.add_child(_grid)

	_camera = Camera3D.new()
	# The pixel twins of the styled preview live on their own layer; the clay camera never sees it.
	_camera.cull_mask &= ~pixel_look.layer_bit()
	_viewport.add_child(_camera)
	_reference = SFPoseReference.new()
	_viewport.add_child(_reference)
	_stickman = SFStickman.new()
	_stickman.about_to_rebuild.connect(_on_stickman_about_to_rebuild)
	_stickman.rebuilt.connect(_on_stickman_rebuilt)
	_viewport.add_child(_stickman)

	_pixel_view = SFPixelView.new()
	_pixel_view.name = "PixelView"
	_pixel_view.look = pixel_look
	_pixel_view.follow_camera = _camera
	# The editor overlays the pixels on the clay view, so they must stay exactly under it.
	_pixel_view.snap_to_pixels = false
	_pixel_view.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_pixel_view)
	_pixel_view.subject = _stickman
	_pixel_back = ColorRect.new()
	_pixel_back.name = "PixelBackground"
	_pixel_back.color = background_colour
	_pixel_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pixel_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_pixel_back)
	_pixel_rect = TextureRect.new()
	_pixel_rect.name = "Pixels"
	_pixel_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pixel_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pixel_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_pixel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pixel_rect.texture = _pixel_view.get_texture()
	_stage.add_child(_pixel_rect)
	_stage.resized.connect(_sync_preview)

	var overlay := Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.focus_mode = Control.FOCUS_CLICK
	overlay.draw.connect(_draw_overlay.bind(overlay))
	overlay.gui_input.connect(_on_stage_input)
	_stage.add_child(overlay)


## Pose workspace layout (#6, docs/EDITOR_UI.md): tool bar on top, library | stage | inspector in
## the middle, the timeline under them across the full width, hints and messages at the bottom.
func _build_layout() -> void:
	add_theme_constant_override(&"separation", 0)
	if not _has_theme():
		theme = SFUiKit.make_theme()
	_top = PanelContainer.new()
	_top.name = "TopBar"
	_top.theme_type_variation = &"SFTopBar"
	_top.custom_minimum_size.y = SFUiKit.px(SFUiKit.style.top_bar_height)
	add_child(_top)
	_build_toolbar()
	_top.add_child(_toolbar)

	var split := VSplitContainer.new()
	split.name = "Main"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	var middle := HBoxContainer.new()
	middle.name = "Middle"
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override(&"separation", 0)
	split.add_child(middle)

	var library_panel := PanelContainer.new()
	library_panel.name = "LibraryPanel"
	library_panel.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(SFUiKit.style.panel, SFUiKit.style.panel_padding - 2, SIDE_RIGHT))
	middle.add_child(library_panel)
	_library = SFLibrary.new()
	_library.root = settings.library_root
	_library.clip_chosen.connect(load_clip)
	_library.pose_chosen.connect(load_pose)
	_library.new_pressed.connect(func(tab: int) -> void:
		if tab == SFLibrary.Tab.CLIPS:
			new_clip()
		else:
			_open_file_dialog(true))
	library_panel.add_child(_library)

	_build_stage()
	middle.add_child(_stage)
	_build_inspector()
	middle.add_child(_inspector)

	var bottom := PanelContainer.new()
	bottom.name = "TimelineArea"
	bottom.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(SFUiKit.style.panel, 0, SIDE_TOP))
	bottom.custom_minimum_size.y = timeline_height
	split.add_child(bottom)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	bottom.add_child(column)
	_build_timeline(column)

	var status_bar := PanelContainer.new()
	status_bar.name = "StatusBar"
	status_bar.theme_type_variation = &"SFStatusBar"
	add_child(status_bar)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override(&"separation", SFUiKit.px(16))
	status_bar.add_child(status_row)
	_hints = HBoxContainer.new()
	_hints.add_theme_constant_override(&"separation", SFUiKit.px(14))
	status_row.add_child(_hints)
	status_row.add_child(SFUiKit.spacer())
	_status = SFUiKit.label("", &"SFDimLabel")
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_row.add_child(_status)
	resized.connect(_update_wide)


func _has_theme() -> bool:
	var n: Node = self
	while n != null:
		if n is Control and (n as Control).theme != null:
			return true
		n = n.get_parent()
	return false


func _build_toolbar() -> void:
	_toolbar = HBoxContainer.new()
	_toolbar.name = "PoseToolbar"
	_toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toolbar.add_theme_constant_override(&"separation", SFUiKit.px(6))
	_toolbar.add_child(SFUiKit.icon_button(&"undo", "Undo (Ctrl+Z)", _undo_step))
	_toolbar.add_child(SFUiKit.icon_button(&"redo", "Redo (Ctrl+Shift+Z)", _redo_step))
	_toolbar.add_child(SFUiKit.separator())
	var items: Array = []
	for i in VIEW_NAMES.size():
		items.append([&"", VIEW_NAMES[i], VIEW_TOOLTIPS[i]])
	_view_strip = SFUiKit.segmented(items, func(i: int) -> void: _set_view(i))
	_view_buttons = SFUiKit.segment_buttons(_view_strip)
	_toolbar.add_child(_view_strip)
	_toolbar.add_child(SFUiKit.separator())
	_toolbar.add_child(SFUiKit.icon_button(&"frame", "Frame the selected joint, or the whole figure (F).", frame_selection))
	var grid: Button = SFUiKit.icon_button(&"grid", "Ground grid: a line every half metre; red = the facing axis (+X), blue = the right side (+Z).", Callable(), true)
	grid.button_pressed = true
	grid.toggled.connect(func(on: bool) -> void: _grid.visible = on)
	_toolbar.add_child(grid)
	_forces_toggle = SFUiKit.icon_button(&"com", "Show the centre of mass over the feet, the load on each foot and joints coloured by effort.", Callable(), true)
	_forces_toggle.button_pressed = _show_forces
	_forces_toggle.toggled.connect(func(on: bool) -> void:
		_show_forces = on
		_redraw())
	_toolbar.add_child(_forces_toggle)
	_preview_list = OptionButton.new()
	for name in PREVIEW_NAMES:
		_preview_list.add_icon_item(SFUiKit.icon(&"pixel"), "Pixel look: %s" % name)
	_preview_list.tooltip_text = "Show the character in the game's pixel look: alone, over the clay, or in a corner. Tab switches it on and off."
	_preview_list.focus_mode = Control.FOCUS_NONE
	_preview_list.item_selected.connect(func(i: int) -> void: set_preview(i))
	_toolbar.add_child(_preview_list)
	_problems_badge = SFUiKit.button("", &"warn", "Problems in this clip: click for the list, each one goes to its frame.", open_problems, &"SFChipButton")
	_problems_badge.name = "ProblemsBadge"
	_problems_badge.add_theme_color_override(&"font_color", SFUiKit.style.caution)
	_problems_badge.visible = false
	_toolbar.add_child(_problems_badge)
	_toolbar.add_child(SFUiKit.spacer())
	_clip_label = SFUiKit.label("", &"SFDimLabel")
	_toolbar.add_child(_clip_label)
	_toolbar.add_child(SFUiKit.icon_button(&"save", "Save the clip (in the library folder the first time).", save_clip))
	_toolbar.add_child(SFUiKit.icon_button(&"open", "Open a clip file from anywhere in the project.", _open_clip_dialog.bind(false)))
	_bake_button = SFUiKit.icon_button(&"bake", "Bake the clip into a sprite sheet and a game animation, both facings, into the character's bake folder (#25).", bake_clip)
	_toolbar.add_child(_bake_button)
	SFUiKit.center_row(_toolbar)


## The tool bar row; a main screen may move it into its own top bar ([method hide_top_bar]).
func get_toolbar() -> HBoxContainer:
	return _toolbar


## Hides the workspace's own top bar after its tool bar was moved elsewhere.
func hide_top_bar() -> void:
	_top.visible = false


func _scroll_column(name_text: String) -> VBoxContainer:
	var scroll: ScrollContainer = SFUiKit.vscroll()
	scroll.name = name_text
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad: int = SFUiKit.px(SFUiKit.style.panel_padding)
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, pad)
	scroll.add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))
	margin.add_child(column)
	return column


func _build_inspector() -> void:
	var st: SFUiStyle = SFUiKit.style
	_inspector = PanelContainer.new()
	_inspector.name = "Inspector"
	_inspector.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(st.panel, 0, SIDE_LEFT))
	_inspector.custom_minimum_size.x = SFUiKit.px(st.inspector_width)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	_inspector.add_child(row)
	var main: VBoxContainer = _scroll_column("MainColumn")
	row.add_child(main.get_parent().get_parent())

	var head := HBoxContainer.new()
	main.add_child(head)
	_character_list = OptionButton.new()
	_character_list.tooltip_text = "Character to pose. A clip remembers its character."
	_character_list.focus_mode = Control.FOCUS_NONE
	_character_list.item_selected.connect(_on_character_selected)
	head.add_child(_character_list)
	_selection_label = SFUiKit.label("", &"SFDimLabel")
	_selection_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selection_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_selection_label)

	_tab_strip = SFUiKit.segmented([
		[&"person", "Pose", "Pins, contacts, pose tools, joints, weapon grip, 2D stretch and the reference photo"],
		[&"key", "Timing", "Spacing of the inbetweens from this key to the next, for the whole pose and per body part"],
		[&"feet", "Motion", "Walk, run or jump to the next key, steps, flights and the second hand"],
		[&"gauge", "Physics", "Balance, joint effort, the physics layer, ragdoll and forces over the clip"],
		[&"flag", "Events", "Phases, cancel windows, sounds, effects and custom events on the timeline"],
		[&"swap", "Chain", "Transitions tester: clips one after another with repeats and transitions, saved as a recipe"],
	], func(i: int) -> void: _show_tab(i))
	main.add_child(_tab_strip)
	var panes := VBoxContainer.new()
	panes.name = "Panes"
	panes.add_theme_constant_override(&"separation", SFUiKit.px(st.section_gap))
	main.add_child(panes)
	_panes = [_build_pose_pane(), _build_timing_pane(), _build_motion_pane(), _build_forces_pane(), _build_events_pane(), _build_transitions_pane()]
	for p in _panes:
		panes.add_child(p)

	_forces_column = _scroll_column("ForcesColumn")
	var forces_scroll: Control = _forces_column.get_parent().get_parent()
	forces_scroll.visible = false
	var forces_border := PanelContainer.new()
	forces_border.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(st.panel, 0, SIDE_LEFT))
	forces_border.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forces_border.visible = false
	forces_border.name = "ForcesBorder"
	row.add_child(forces_border)
	forces_border.add_child(forces_scroll)
	var forces_head := HBoxContainer.new()
	forces_head.add_child(_icon_rect(&"gauge", st.text_dim))
	forces_head.add_child(SFUiKit.label("Forces", &"SFTitleLabel"))
	forces_head.add_child(SFUiKit.label("this pose and the whole clip", &"SFDimLabel"))
	_forces_column.add_child(forces_head)
	_show_tab(0)


func _icon_rect(icon_name: StringName, colour: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = SFIcons.get_icon(icon_name, colour, SFUiKit.px(SFUiKit.style.icon_size))
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return r


func _pane(pane_name: String) -> VBoxContainer:
	var pane := VBoxContainer.new()
	pane.name = pane_name
	pane.add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))
	return pane


func _build_pose_pane() -> VBoxContainer:
	var pane: VBoxContainer = _pane("PosePane")
	var hint: Label = SFUiKit.label("click a hand or foot", &"SFDimLabel")
	var pins: VBoxContainer = SFUiKit.section(pane, "Pins", [hint])
	var well := PanelContainer.new()
	well.theme_type_variation = &"SFWell"
	pins.add_child(well)
	_pin_figure = SFPinFigure.new()
	_pin_figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pin_figure.pin_toggled.connect(func(end: StringName, on: bool) -> void: _on_pin_toggled(on, end))
	well.add_child(_pin_figure)

	var add_contact: MenuButton = SFUiKit.menu_button("Add", &"plus", "Add something hands and feet attach to by themselves (#118).")
	for i in CONTACT_PRESETS.size():
		add_contact.get_popup().add_icon_item(SFUiKit.icon(CONTACT_PRESET_ICONS[i]), CONTACT_PRESETS[i], i)
	add_contact.get_popup().id_pressed.connect(func(id: int) -> void: add_contact_preset(id))
	_contacts_box = SFUiKit.fold(pane, "Contacts", false, [add_contact], "Walls, bars and points hands and feet attach to (#118).")

	var save: Button = SFUiKit.icon_button(&"save", "Save the pose to the library (.tres).", _open_file_dialog.bind(true))
	var load: Button = SFUiKit.icon_button(&"open", "Load a pose file.", _open_file_dialog.bind(false))
	save.custom_minimum_size = Vector2(SFUiKit.px(28), SFUiKit.px(28))
	load.custom_minimum_size = save.custom_minimum_size
	var tools: VBoxContainer = SFUiKit.fold(pane, "Pose", true, [save, load])
	var grid := GridContainer.new()
	grid.columns = 4
	tools.add_child(grid)
	grid.add_child(SFUiKit.tile("Copy", &"copy", "Copy this pose (Ctrl+C).", copy_pose))
	grid.add_child(SFUiKit.tile("Paste", &"paste", "Paste the copied pose here (Ctrl+V). On a key it updates the key.", paste_pose))
	grid.add_child(SFUiKit.tile("Mirror", &"mirror", "Swap left and right. Weapons stay in the hand that holds them (red's sword stays in the right hand).", mirror_pose))
	grid.add_child(SFUiKit.tile("Reset joint", &"joint", "Put the selected joint's bone back to its rest rotation.", _reset_selected))
	grid.add_child(SFUiKit.tile("Reset pose", &"reset", "Back to the rest pose, no pins.", _edit.bind(func() -> void: _rig.reset_all())))
	grid.add_child(SFUiKit.tile("To ground", &"ground", "Move the figure so the lowest sole touches the ground.", _edit.bind(func() -> void: _rig.put_on_ground())))
	grid.add_child(SFUiKit.tile("Feet flat", &"feet", "Put every foot near the ground flat on it and pin it there.", _edit.bind(func() -> void: _rig.put_feet_flat(settings.contact_tolerance * 3.0))))
	grid.add_child(SFUiKit.tile("Balance", &"balance", "Move the hips so the centre of mass is over the middle of the feet. Feet stay where they are.", _edit.bind(func() -> void: _statics.balance())))

	var joints: VBoxContainer = SFUiKit.fold(pane, "Joints and hips", true)
	var joint_row := HBoxContainer.new()
	joints.add_child(joint_row)
	var limits: Button = SFUiKit.button("Joint limits", &"joint", "Joints only turn as far as a body can: no knee bending forward or sideways, no foot or knee twisted round. Pinned arms and legs bend at the elbow or knee.", Callable(), &"SFChipButton")
	limits.toggle_mode = true
	limits.button_pressed = _use_limits
	limits.toggled.connect(set_use_limits)
	joint_row.add_child(limits)
	_limits_view_button = SFUiKit.button("Show limits", &"eye", "Show how far the selected joint can turn: its bend (green) and side (blue) range as fans on the figure and a gauge of bend, side and twist with the current angle. Joints outside their limits get a red ring.", Callable(), &"SFChipButton")
	_limits_view_button.toggle_mode = true
	_limits_view_button.toggled.connect(set_show_limits)
	joint_row.add_child(_limits_view_button)
	joint_row.add_child(SFUiKit.button("Fix joints", &"reset", "Bring every joint of this pose inside its limits (for poses made before the limits or with them off).", _edit.bind(func() -> void: _rig.limit_pose()), &"SFChipButton"))
	_hips_strip = SFUiKit.segmented([
		[&"person", "Whole figure", "The hips handle moves the whole figure (Shift: only the hips)."],
		[&"hips", "Only hips", "Only the hips: the pelvis and legs move, the chest and head stay (the back bends), pinned hands and feet stay. In 3D the hips' rings then tilt the pelvis without turning the chest. Shift: the whole figure."],
	], func(i: int) -> void: set_hips_mode(i as HipsMode))
	SFUiKit.select_segment(_hips_strip, _hips_mode)
	joints.add_child(_hips_strip)

	_weapon_box = SFUiKit.fold(pane, "Weapon grip", false, [], "How the weapon is held: grip point, roll, reverse, hand over, second hand, blade length.")
	_exaggeration_card = SFExaggerationCard.new()
	_exaggeration_card.name = "ExaggerationCard"
	_exaggeration_card.layer_toggled.connect(set_exaggeration_layer)
	_exaggeration_card.stretch_changed.connect(func(v: float) -> void: set_exaggeration(_exaggeration_bone(), v))
	_exaggeration_card.settle_changed.connect(set_exaggeration_settle)
	_exaggeration_card.clear_requested.connect(remove_exaggeration_mark)
	pane.add_child(_exaggeration_card)
	_build_photo_section(pane)

	var balance: VBoxContainer = SFUiKit.section(pane, "Balance")
	_pose_balance = balance.get_parent()
	_feet_bar_small = SFBar.new()
	balance.add_child(_feet_bar_small)
	return pane


func _build_forces_pane() -> VBoxContainer:
	_forces_pane = _pane("ForcesPane")
	var feet: VBoxContainer = SFUiKit.fold(_forces_pane, "This pose", true, [], "Feet load, balance, joint effort and the body's mass on the playhead's frame.")
	_feet_bar = SFBar.new()
	feet.add_child(_feet_bar)
	_balance_label = SFUiKit.label("", &"SFDimLabel")
	_balance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feet.add_child(_balance_label)
	feet.add_child(SFUiKit.label("JOINT EFFORT", &"SFSectionLabel"))
	_effort_grid = GridContainer.new()
	_effort_grid.columns = 3
	feet.add_child(_effort_grid)
	feet.add_child(SFUiKit.label("BODY", &"SFSectionLabel"))
	_body_grid = GridContainer.new()
	_body_grid.columns = 2
	feet.add_child(_body_grid)
	_physics_card = SFPhysicsCard.new()
	_physics_card.name = "PhysicsCard"
	_physics_card.blend_changed.connect(set_physics_blend)
	_physics_card.point_removed.connect(remove_physics_point)
	_physics_card.part_changed.connect(set_physics_part)
	_physics_card.assist_suggested.connect(suggest_balance)
	_physics_card.assist_applied.connect(apply_balance_assist)
	_physics_card.assist_removed.connect(remove_balance_assist)
	_physics_card.assist_amount_changed.connect(set_balance_assist_amount)
	_physics_card.weapon_pull_changed.connect(set_weapon_pull)
	_physics_card.stabilise_requested.connect(stabilise_clip)
	_physics_card.stabilise_cleared.connect(clear_stabilise)
	_physics_card.step_keyed.connect(key_step)
	_physics_card.strength_limit_toggled.connect(set_weapon_strength_limit)
	_physics_card.floor_changed.connect(set_weapon_floor)
	_physics_card.cheat_added.connect(add_strength_cheat)
	_physics_card.cheat_removed.connect(remove_strength_cheat)
	_forces_pane.add_child(_physics_card)
	_ragdoll_card = SFRagdollCard.new()
	_ragdoll_card.name = "RagdollCard"
	_ragdoll_card.toggled_on.connect(set_ragdoll)
	_ragdoll_card.changed_setting.connect(set_ragdoll_setting)
	_ragdoll_card.reseed.connect(func() -> void:
		if _clip != null and _clip.ragdoll != null:
			set_ragdoll_setting(&"seed", _clip.ragdoll.seed + 1))
	_ragdoll_card.bake_all.connect(bake_ragdoll.bind(true))
	_ragdoll_card.bake_frame.connect(bake_ragdoll.bind(false))
	_forces_pane.add_child(_ragdoll_card)
	var clip: VBoxContainer = SFUiKit.fold(_forces_pane, "Whole clip", true, [], "Forces over the whole clip: peaks, ground force, the problems found.")
	_clip_stats = GridContainer.new()
	_clip_stats.columns = 3
	clip.add_child(_clip_stats)
	_clip_lines = VBoxContainer.new()
	clip.add_child(_clip_lines)
	_set_clip_readout([], "Add two keys to see forces over time.")
	return _forces_pane


func _build_photo_section(pane: VBoxContainer) -> void:
	var photo: VBoxContainer = SFUiKit.fold(pane, "Reference photo", false, [], "A photo under the character in the 2D views, to match joints.")
	var row := HBoxContainer.new()
	photo.add_child(row)
	var load: Button = SFUiKit.button("Load photo…", &"img", "Show a photo under the character in the 2D views, to match joints and pin them.", _open_reference_dialog)
	load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(load)
	var remove: Button = SFUiKit.icon_button(&"trash", "Take the reference photo away.", func() -> void:
		_reference.clear()
		_sync_reference())
	row.add_child(remove)
	var toggles := HBoxContainer.new()
	photo.add_child(toggles)
	var front: Button = SFUiKit.button("In front", &"layers", "Draw the photo over the character instead of behind it.", Callable(), &"SFChipButton")
	front.toggle_mode = true
	front.toggled.connect(func(on: bool) -> void: _reference.in_front = on)
	toggles.add_child(front)
	var flip: Button = SFUiKit.button("Flip", &"mirror", "Mirror the photo left to right.", Callable(), &"SFChipButton")
	flip.toggle_mode = true
	flip.toggled.connect(func(on: bool) -> void: _reference.mirrored = on)
	toggles.add_child(flip)
	_reference_controls.append_array([remove, front, flip])
	var look: VBoxContainer = photo
	_reference_controls.append(SFUiKit.slider_row(look, "Opacity", 0.0, 1.0, 0.01, _reference.opacity, func(v: float) -> void: _reference.opacity = v))
	_reference_controls.append(SFUiKit.slider_row(look, "Height", 0.2, 6.0, 0.01, _reference.picture_height, func(v: float) -> void: _reference.picture_height = v, " m"))
	_reference_controls.append(SFUiKit.slider_row(look, "Offset X", -3.0, 3.0, 0.01, 0.0, func(v: float) -> void: _reference.offset_m = Vector2(v, _reference.offset_m.y), " m"))
	_reference_controls.append(SFUiKit.slider_row(look, "Offset Y", -3.0, 3.0, 0.01, 0.0, func(v: float) -> void: _reference.offset_m = Vector2(_reference.offset_m.x, v), " m"))
	_sync_reference()


func _show_tab(index: int) -> void:
	if _wide and index == Tab.PHYSICS:
		index = Tab.POSE
	_tab = index as Tab
	SFUiKit.select_segment(_tab_strip, index)
	for i in _panes.size():
		if _panes[i] != _forces_pane or not _wide:
			_panes[i].visible = i == index
	_set_transitions_active(index == Tab.CHAIN)


## Transitions tester (#18): the whole tab is an [SFTransitionsPanel]. While it is open the stage
## shows the result (clips with repeats and transitions), and posing is off so no key gets its pose.
func _build_transitions_pane() -> VBoxContainer:
	var pane: VBoxContainer = _pane("ChainPane")
	_transitions_panel = SFTransitionsPanel.new()
	_transitions_panel.name = "TransitionsPanel"
	_transitions_panel.recipes_dir = settings.library_root.path_join("recipes")
	_transitions_panel.clip_list = func() -> Array:
		var out: Array = []
		if _library != null:
			for path in _library.get_all(SFLibrary.Tab.CLIPS):
				out.append([path, path.get_file().get_basename()])
		return out
	# The clip open here, with its unsaved edits, plays as it is now.
	_transitions_panel.resolve = func(path: String) -> SFAnimation:
		if path == _clip_path and _clip != null:
			return _clip
		return SFData.load_resource(path) as SFAnimation
	_transitions_panel.sampler = func(anim: SFAnimation, frame: float, stepped: bool) -> SFPose:
		return SFClipTiming.sample(anim, frame, stepped, _rig.skeleton if _rig != null else null, _flight_point(), _gravity(), _feet_of(), step_settings)
	_transitions_panel.character = get_character_id
	_transitions_panel.frame_changed.connect(func(_f: int) -> void: _show_transition_frame())
	_transitions_panel.rebuilt.connect(func() -> void: _show_transition_frame())
	pane.add_child(_transitions_panel)
	return pane


func get_transitions_panel() -> SFTransitionsPanel:
	return _transitions_panel


## The tester takes the stage (or gives it back to the clip).
func _set_transitions_active(on: bool) -> void:
	if on == _transitions_active:
		return
	_transitions_active = on
	if on:
		stop()
		_focus_before_chain = _focus
		_selected = &""
		_dragging = &""
		_transitions_panel.refresh()
		_show_transition_frame()
	else:
		_transitions_panel.stop()
		_focus = _focus_before_chain
		_update_camera()
		_show_frame()


## True while the stage shows the transitions tester's result.
func is_showing_transitions() -> bool:
	return _transitions_active


func _show_transition_frame() -> void:
	if not _transitions_active or _rig == null:
		return
	var pose: SFPose = _transitions_panel.current_pose(_stepped_box.button_pressed)
	if pose == null:
		_redraw()
		return
	_apply(pose)
	_sync_pins()
	if _transitions_panel.follow and _view != View.FREE_3D:
		var hips: Vector3 = _to_world(_rig.get_handle_position(&"Hips"))
		_focus = Vector3(hips.x, _focus.y, hips.z)
		_update_camera()
	_redraw()


## Input on the stage while the tester shows its result: the camera works, posing does not.
## True when [param event] was used up here.
func _transition_input(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or (mb.button_index == MOUSE_BUTTON_RIGHT and not _pick_handle(mb.position).is_empty())):
		_status.text = "The stage shows the transitions tester. Open another tab to pose the clip."
		return true
	var key := event as InputEventKey
	if key == null:
		return false
	if key.pressed and not key.echo and key.keycode == KEY_SPACE:
		_transitions_panel.toggle_play()
		get_viewport().set_input_as_handled()
		return true
	if key.pressed and (key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT):
		var direction: int = 1 if key.keycode == KEY_RIGHT else -1
		if key.shift_pressed:
			_transitions_panel.jump_join(direction)
		else:
			_transitions_panel.set_frame(_transitions_panel.frame + direction)
		get_viewport().set_input_as_handled()
		return true
	# Timeline keys (set key, delete, holds...) and Ctrl shortcuts (undo, paste) would change the clip.
	return key.ctrl_pressed or key.keycode in [KEY_K, KEY_D, KEY_DELETE, KEY_BACKSPACE, KEY_HOME, KEY_END]


## Events (#27): the whole tab is an [SFEventsPanel]; the timeline shows and drags the same events.
func _build_events_pane() -> VBoxContainer:
	var pane: VBoxContainer = _pane("EventsPane")
	_events_panel = SFEventsPanel.new()
	_events_panel.name = "EventsPanel"
	_events_panel.load_types()
	_events_panel.playhead = func() -> int: return _timeline.frame if _timeline != null else 0
	_events_panel.changed.connect(_clip_changed)
	_events_panel.event_selected.connect(func(e: SFEvent) -> void:
		if _timeline != null:
			_timeline.selected_event = e)
	pane.add_child(_events_panel)
	return pane


## An event was clicked on the timeline: the Events tab shows it.
func _on_timeline_event_selected(event: SFEvent) -> void:
	_events_panel.select(event)
	if event != null:
		_show_tab(Tab.EVENTS)


## Adds an event of [param type] at the playhead (as the Events tab does). Null without a clip.
func add_event(type: StringName) -> SFEvent:
	return _events_panel.add_event(type)


## Timing (#96, #15): how the pose moves from the key at or before the playhead to the next key:
## the spacing chart and the inbetween mode for the whole pose; per body part folded away.
func _build_timing_pane() -> VBoxContainer:
	var pane: VBoxContainer = _pane("TimingPane")
	_inbetween_label = SFUiKit.label("", &"SFDimLabel")
	_inbetween_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var panel: VBoxContainer = SFUiKit.section(pane, "Inbetweens: this key to the next", [])
	panel.add_child(_inbetween_label)
	_spacing_card = SFSpacingCard.new()
	_spacing_card.name = "SpacingCard"
	_spacing_card.chart_changed.connect(set_spacing_chart)
	panel.add_child(_spacing_card)
	var whole_row := HBoxContainer.new()
	panel.add_child(whole_row)
	whole_row.add_child(SFUiKit.label("Whole pose", &"SFDimLabel"))
	_ease_whole = OptionButton.new()
	_ease_whole.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ease_whole.focus_mode = Control.FOCUS_NONE
	for mode: StringName in SFEasing.MODES:
		_ease_whole.add_item(SFEasing.MODE_NAMES[mode])
	_ease_whole.add_item("Spacing chart (above)")
	_ease_whole.tooltip_text = "How the inbetweens move to the next key: even steps, slow at both keys, starting slow, ending slow, or the spacing chart above."
	_ease_whole.item_selected.connect(func(i: int) -> void:
		if i >= SFEasing.MODES.size():
			set_spacing_chart(_spacing_card.chart_line.chart)
		else:
			set_spacing(&"", SFEasing.MODES[i]))
	whole_row.add_child(_ease_whole)
	SFUiKit.center_row(whole_row)
	var parts: VBoxContainer = SFUiKit.fold(pane, "Per body part", false, [], "Own inbetween mode for a body part, e.g. one arm smooth while a leg eases in.")
	_parts_card = parts.get_parent() as SFFoldCard
	# Pick a part on the figure, then its mode (#196): parts with their own mode are blue.
	var well := PanelContainer.new()
	well.theme_type_variation = &"SFWell"
	parts.add_child(well)
	_part_figure = SFPartFigure.new()
	_part_figure.name = "PartFigure"
	_part_figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_part_figure.part_picked.connect(func(_part: StringName) -> void: _sync_inbetween_panel())
	well.add_child(_part_figure)
	_part_label = SFUiKit.label("", &"SFDimLabel")
	_part_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parts.add_child(_part_label)
	var items: Array = [[&"", "Like pose", "Like the whole pose: no own mode."]]
	for mode: StringName in SFEasing.MODES:
		items.append([&"", SFEasing.MODE_NAMES[mode].get_slice(" (", 0), SFEasing.MODE_NAMES[mode]])
	_part_strip = SFUiKit.segmented(items, func(i: int) -> void:
		if not _part_figure.picked.is_empty():
			set_spacing(_part_figure.picked, &"" if i == 0 else SFEasing.MODES[i - 1]))
	parts.add_child(_part_strip)
	_part_figure.picked = &"right_arm"
	return pane


## Motion (#105, #102, #89): walk / run / jump to the next key, steps, the flight under the playhead
## and when the second hand lets go or grabs.
func _build_motion_pane() -> VBoxContainer:
	var pane: VBoxContainer = _pane("MotionPane")
	_travel_card = SFTravelCard.new()
	_travel_card.name = "TravelCard"
	_travel_card.fill_requested.connect(fill_travel)
	_travel_card.keep_requested.connect(keep_travel)
	_travel_card.remove_requested.connect(remove_travel)
	_travel_card.gait_changed.connect(set_travel_gait)
	_travel_card.slack_changed.connect(set_travel_slack)
	_travel_card.arm_changed.connect(set_travel_arm)
	_travel_card.problems_requested.connect(func() -> void:
		var found: Array[Dictionary] = travel_problems()
		if not found.is_empty():
			go_to_problem(found[0]))
	pane.add_child(_travel_card)
	_build_step_section(pane)
	var flight: VBoxContainer = SFUiKit.section(pane, "Flight (jump)")
	_flight_section = flight.get_parent()
	_flight_label = SFUiKit.label("", &"SFDimLabel")
	_flight_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flight.add_child(_flight_label)
	_flight_mode = OptionButton.new()
	_flight_mode.add_item("Fit to keys", SFKey.FlightMode.FIT_KEYS)
	_flight_mode.add_item("Momentum", SFKey.FlightMode.MOMENTUM)
	_flight_mode.add_item("Landing spot", SFKey.FlightMode.LANDING_SPOT)
	_flight_mode.tooltip_text = "Fit to keys: an arc in the take-off direction that lands on your landing key, on its frame; the frames between spread along it (gravity of the arc is cheated to fit).\nMomentum: keeps the take-off velocity, game gravity; the ghost shows where he really lands.\nLanding spot: hits your landing key's spot with game gravity; take-off speed and landing frame follow."
	_flight_mode.focus_mode = Control.FOCUS_NONE
	_flight_mode.item_selected.connect(func(index: int) -> void: set_flight_mode(_flight_mode.get_item_id(index)))
	flight.add_child(_flight_mode)
	_flight_fix_button = SFUiKit.button("Move landing key here", &"ground", "Move the landing key (and every key after it) to where and when the arc lands.", move_landing_key)
	flight.add_child(_flight_fix_button)

	var hand: VBoxContainer = SFUiKit.fold(pane, "Second hand", true, [], "When the second hand lets go of the weapon or grabs it on the way to the next key.")
	_release_label = SFUiKit.label("", &"SFDimLabel")
	hand.add_child(_release_label)
	_release_slider = HSlider.new()
	_release_slider.max_value = 1.0
	_release_slider.step = 0.01
	_release_slider.tooltip_text = "This key has the second hand on the weapon and the next one doesn't: where on the way it lets go. It then moves to its pose in the next key."
	_release_slider.value_changed.connect(func(v: float) -> void: set_hand_timing(v, NAN))
	hand.add_child(_release_slider)
	_catch_label = SFUiKit.label("", &"SFDimLabel")
	hand.add_child(_catch_label)
	_catch_slider = HSlider.new()
	_catch_slider.max_value = 1.0
	_catch_slider.step = 0.01
	_catch_slider.tooltip_text = "The next key has the second hand on the weapon and this one doesn't: where on the way the hand reaches the weapon and holds on."
	_catch_slider.value_changed.connect(func(v: float) -> void: set_hand_timing(NAN, v))
	hand.add_child(_catch_slider)
	_sync_inbetween_panel()
	_sync_flight_panel()
	return pane


## Steps (#102): a foot on the ground in this key and the next at another place lifts on the way.
func _build_step_section(pane: VBoxContainer) -> void:
	var steps: VBoxContainer = SFUiKit.fold(pane, "Steps", true, [], "How a foot that changes place on the ground lifts on the way to the next key (#102).")
	_step_strip = SFUiKit.segmented([
		[&"", "Auto", "A foot that changes place lifts in an arc; height and timing come from the step's length and time."],
		[&"", "Custom", "Set the arc yourself: height, when the foot leaves and lands, where it is highest."],
		[&"", "Slide", "The feet glide along the ground (a shuffle or a slide)."],
	], func(i: int) -> void: set_step_mode(i as SFKey.StepMode))
	steps.add_child(_step_strip)
	_step_label = SFUiKit.label("", &"SFDimLabel")
	_step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	steps.add_child(_step_label)
	_step_sliders[&"step_height"] = SFUiKit.slider_row(steps, "Height", 0.0, 0.8, 0.005, 0.15, func(v: float) -> void: set_step_value(&"step_height", v), " m")
	_step_sliders[&"step_lift_at"] = SFUiKit.slider_row(steps, "Lifts at", 0.0, 1.0, 0.01, 0.1, func(v: float) -> void: set_step_value(&"step_lift_at", v))
	_step_sliders[&"step_land_at"] = SFUiKit.slider_row(steps, "Lands at", 0.0, 1.0, 0.01, 0.9, func(v: float) -> void: set_step_value(&"step_land_at", v))
	_step_sliders[&"step_peak_at"] = SFUiKit.slider_row(steps, "Highest at", 0.05, 0.95, 0.01, 0.4, func(v: float) -> void: set_step_value(&"step_peak_at", v))
	_step_sliders[&"step_height"].tooltip_text = "How far the ankle rises above its straight path at the top of the arc."
	_step_sliders[&"step_lift_at"].tooltip_text = "Share of the way to the next key where the foot leaves the ground. When both feet change place, the rear one steps first and the other one after it."
	_step_sliders[&"step_land_at"].tooltip_text = "Share of the way to the next key where the foot is down on its spot again."
	_step_sliders[&"step_peak_at"].tooltip_text = "Share of the foot's path where it is highest. Lower: it rises quickly and comes down slowly onto its spot."


## The key whose section the playhead is in (its inbetween settings apply up to the next key).
func _section_key() -> SFKey:
	if _clip == null:
		return null
	return SFClipTiming.get_segment(_clip, _timeline.frame)[&"a"]


## Sets the inbetween mode of [param part] (&"" = the whole pose) from the playhead's key to the
## next; an empty [param mode] on a part makes it follow the whole pose again.
func set_spacing(part: StringName, mode: StringName) -> void:
	var key: SFKey = _section_key()
	if key == null:
		return
	if part.is_empty():
		key.spacing = mode
	elif mode.is_empty():
		key.part_spacing.erase(part)
	else:
		key.part_spacing[part] = mode
	_clip_changed()
	_show_frame()


# --- Exaggeration layer (#17) ----------------------------------------------------------------------

## The bone the exaggeration card stretches: the one the selected joint's rings turn.
func _exaggeration_bone() -> StringName:
	if _rig == null or _selected.is_empty() or not _weapon_hand(_selected).is_empty() or _selected == SFPoseRig.HIPS:
		return &""
	var bone: StringName = _ring_bone()
	var i: int = _rig.skeleton.find_bone(String(bone))
	return bone if i >= 0 and _rig.skeleton.get_bone_parent(i) >= 0 else &""


## Puts the clip's 2D cheats at the shown frame on the figure (after the pose).
func _apply_exaggeration() -> void:
	if _rig == null or _clip == null:
		return
	# On held drawings the cheat holds too (its drawn frame), as the bake draws it (#164).
	var f: float = _sample_frame()
	var at: float = float(SFClipTiming.get_drawn_frame(_clip, floori(f))) if _stepped_box.button_pressed else f
	SFDeform.show_at(_rig.skeleton, _clip, at)


## Turns the exaggeration layer on or off (the marks stay in the clip).
func set_exaggeration_layer(on: bool) -> void:
	if _clip == null:
		return
	_clip.use_exaggeration = on
	_clip_changed()
	_show_frame()


## Stretches [param bone] by [param value] on the playhead's frame (1 = none: removes it from the
## mark, and an empty mark goes away).
func set_exaggeration(bone: StringName, value: float) -> void:
	if _clip == null or bone.is_empty():
		return
	var mark: SFExaggeration = SFDeform.mark_at(_clip, _timeline.frame)
	if mark == null:
		if is_equal_approx(value, 1.0):
			return
		mark = SFExaggeration.new()
		mark.frame = _timeline.frame
		_clip.exaggeration.append(mark)
	if is_equal_approx(value, 1.0):
		mark.stretch.erase(bone)
	else:
		mark.stretch[bone] = value
	if mark.stretch.is_empty():
		_clip.exaggeration.erase(mark)
	_clip_changed()
	_show_frame()


func set_exaggeration_settle(frames: int) -> void:
	var mark: SFExaggeration = SFDeform.mark_at(_clip, _timeline.frame) if _clip != null else null
	if mark == null:
		return
	mark.settle = maxi(frames, 0)
	_clip_changed()
	_show_frame()


func remove_exaggeration_mark() -> void:
	var mark: SFExaggeration = SFDeform.mark_at(_clip, _timeline.frame) if _clip != null else null
	if mark == null:
		return
	_clip.exaggeration.erase(mark)
	_clip_changed()
	_show_frame()


func _sync_exaggeration_card() -> void:
	if _exaggeration_card == null or not _exaggeration_card.is_node_ready() or _clip == null:
		return
	var bone: StringName = _exaggeration_bone()
	var mark: SFExaggeration = SFDeform.mark_at(_clip, _timeline.frame)
	var now: Dictionary = SFDeform.stretch_at(_clip, _timeline.frame)
	_exaggeration_card.show_state(_clip.use_exaggeration, "" if bone.is_empty() else _ring_target_name(),
			float(now.get(bone, 1.0)), mark.settle if mark != null else 3, mark != null)
	_timeline.queue_redraw()


## The transition from [param key] to the next: frames between them (0 = no next key).
func _span_after(key: SFKey) -> int:
	var b: SFKey = SFClipTiming.get_segment(_clip, key.frame)[&"b"] if _clip != null and key != null else null
	return b.frame - key.frame if b != null else 0


func _sync_spacing_card(key: SFKey) -> void:
	if _spacing_card == null or not _spacing_card.is_node_ready():
		return
	var span: int = _span_after(key) if key != null else 0
	_spacing_card.set_chart(SFSpacing.chart_of(key, span) if span > 0 else PackedFloat32Array(), span > 0)


## Gives the playhead's key its own spacing chart to the next key (#15): the whole pose follows
## [param chart] (positions of the drawn inbetweens, 0..1). Body parts with their own mode keep it.
func set_spacing_chart(chart: PackedFloat32Array) -> void:
	var key: SFKey = _section_key()
	if key == null or _span_after(key) <= 0:
		return
	key.spacing = SFEasing.CHART
	key.spacing_chart = SFSpacing.tidy(chart)
	_clip_changed()
	_show_frame()


## How feet that change place on the ground move from the playhead's key to the next (#102). Going
## from Auto to Custom starts from what the automatic step does.
func set_step_mode(mode: SFKey.StepMode) -> void:
	var key: SFKey = _section_key()
	if key == null:
		return
	if mode == SFKey.StepMode.CUSTOM and key.step_mode == SFKey.StepMode.AUTO:
		key.step_lift_at = step_settings.lift_at
		key.step_land_at = step_settings.land_at
		key.step_peak_at = step_settings.peak_at
		for step in _step_plan:
			if not step[&"planted"]:
				key.step_height = step[&"height"]
				break
	key.step_mode = mode
	_clip_changed()
	_show_frame()


## One value of the custom step arc ([param field]: step_height, step_lift_at, step_land_at or
## step_peak_at) of the playhead's key; switches the key to Custom.
func set_step_value(field: StringName, value: float) -> void:
	var key: SFKey = _section_key()
	if key == null:
		return
	if key.step_mode != SFKey.StepMode.CUSTOM:
		set_step_mode(SFKey.StepMode.CUSTOM)
	key.set(field, value)
	_clip_changed()
	_show_frame()


## When the second hand lets go ([param release_at]) or grabs ([param catch_at]) on the way to the
## next key, as a share of the way; NAN keeps a value.
func set_hand_timing(release_at: float, catch_at: float) -> void:
	var key: SFKey = _section_key()
	if key == null:
		return
	if not is_nan(release_at):
		key.release_at = clampf(release_at, 0.0, 1.0)
	if not is_nan(catch_at):
		key.catch_at = clampf(catch_at, 0.0, 1.0)
	_sync_inbetween_panel()
	_clip_changed()
	_show_frame()


func _sync_inbetween_panel() -> void:
	if _ease_whole == null:
		return
	var key: SFKey = _section_key()
	var controls: Array[Control] = [_ease_whole, _release_slider, _catch_slider]
	controls.append_array(SFUiKit.segment_buttons(_part_strip))
	for c in controls:
		if c is BaseButton:
			(c as BaseButton).disabled = key == null
		elif c is Range:
			(c as Range).editable = key != null
	_inbetween_label.text = "Frames %d → next key." % key.frame if key != null else "Put a key first."
	_sync_travel_card(key)
	if key == null:
		_sync_spacing_card(null)
		return
	var whole: StringName = SFEasing.mode_of(key, &"")
	_ease_whole.select(SFEasing.MODES.size() if whole == SFEasing.CHART else maxi(SFEasing.MODES.find(whole), 0))
	_sync_spacing_card(key)
	var owned: Array = SFEasing.PARTS.keys().filter(func(part: StringName) -> bool: return SFEasing.MODES.has(key.part_spacing.get(part, &"")))
	_part_figure.set_marked(owned)
	_parts_card.set_summary("all like the whole pose" if owned.is_empty() else "%d with their own" % owned.size())
	var picked: StringName = _part_figure.picked
	var own: StringName = key.part_spacing.get(picked, &"")
	SFUiKit.select_segment(_part_strip, SFEasing.MODES.find(own) + 1 if SFEasing.MODES.has(own) else 0)
	_part_label.text = "%s: %s" % [SFEasing.PART_NAMES[picked], SFEasing.MODE_NAMES[own].to_lower() if SFEasing.MODES.has(own) else "like the whole pose"]
	_release_slider.set_value_no_signal(key.release_at)
	_catch_slider.set_value_no_signal(key.catch_at)
	_release_label.text = "Second hand lets go at %d %%" % roundi(key.release_at * 100.0)
	_catch_label.text = "Second hand grabs at %d %%" % roundi(key.catch_at * 100.0)
	_sync_step_panel(key)


# --- Walk / run between keys (#105) ---------------------------------------------------------------

func _sync_travel_card(key: SFKey) -> void:
	if _travel_card == null or not _travel_card.is_node_ready():
		return
	var b: SFKey = SFClipTiming.get_segment(_clip, key.frame)[&"b"] if key != null and _clip != null else null
	var travel: SFTravel = _clip.find_travel(key.id) if key != null and _clip != null else null
	_travel_card.show_travel(b != null and b.frame - key.frame >= 2, travel, travel != null and travel.is_current(key, b))
	_travel_card.show_problems(travel_problems().size() if travel != null else 0)


## Problems of the forces check (#106) on the way of the playhead's travel (#105 part 6): the
## physics check runs on the proposed drawings like on any inbetween.
func travel_problems() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var key: SFKey = _section_key()
	if key == null or _clip == null or _clip.find_travel(key.id) == null:
		return out
	var b: SFKey = SFClipTiming.get_segment(_clip, key.frame)[&"b"]
	if b == null:
		return out
	for p: Dictionary in _problems:
		if p[&"frame"] > key.frame and p[&"frame"] < b.frame and p[&"group"] != "Keys":
			out.append(p)
	return out


## The travel from the playhead's key, made when [param create] and there is none.
func _travel_here(create: bool) -> SFTravel:
	var key: SFKey = _section_key()
	if key == null:
		return null
	var travel: SFTravel = _clip.find_travel(key.id)
	if travel == null and create:
		travel = SFTravel.new()
		travel.from_key = key.id
		_clip.travels.append(travel)
	return travel


## Fills the way from the playhead's key to the next with a walk or run (#105): proposed drawings
## that play in place of the inbetweens. Returns whether it made any.
func fill_travel() -> bool:
	var travel: SFTravel = _travel_here(true)
	if travel == null or _rig == null:
		return false
	_show_keys_only()
	var ok: bool = SFTravelSolver.solve(_clip, travel, _stickman.character, _rig, _feet_of(), _flight_point())
	_status.text = ("Filled the way: %s, %d steps." % [travel.used_gait, travel.steps]) if ok else (travel.warnings[0] if not travel.warnings.is_empty() else "Couldn't fill the way.")
	_clip_changed()
	_show_frame()
	return ok


## Keeps the proposed drawings from the playhead's key as breakdown keys.
func keep_travel() -> int:
	var key: SFKey = _section_key()
	var travel: SFTravel = _travel_here(false)
	if travel == null:
		return 0
	var b: SFKey = SFClipTiming.get_segment(_clip, key.frame)[&"b"]
	if not travel.is_current(key, b):
		return 0
	var kept: Array[SFKey] = SFTravelSolver.accepted_keys(travel)
	_clip.travels.erase(travel)
	for k in kept:
		_clip.add_key(k)
	_status.text = "Kept %d drawings as breakdowns." % kept.size()
	_clip_changed()
	_show_frame()
	return kept.size()


func remove_travel() -> void:
	var travel: SFTravel = _travel_here(false)
	if travel == null:
		return
	_clip.travels.erase(travel)
	_clip_changed()
	_show_frame()


## Gait of the travel from the playhead's key (&"" = by speed); solves it again.
func set_travel_gait(gait: StringName) -> void:
	var travel: SFTravel = _travel_here(true)
	if travel == null:
		return
	travel.gait = gait
	fill_travel()


func set_travel_slack(slack: SFTravel.Slack) -> void:
	var travel: SFTravel = _travel_here(false)
	if travel == null:
		return
	travel.slack = slack
	fill_travel()


func set_travel_arm(left: bool, mode: SFTravel.Arm) -> void:
	var travel: SFTravel = _travel_here(false)
	if travel == null:
		return
	if left:
		travel.left_arm = mode
	else:
		travel.right_arm = mode
	fill_travel()


func _sync_step_panel(key: SFKey) -> void:
	if _step_strip == null:
		return
	for b in SFUiKit.segment_buttons(_step_strip):
		b.disabled = key == null
	for field: StringName in _step_sliders:
		_step_sliders[field].editable = key != null and key.step_mode != SFKey.StepMode.SLIDE
		if key != null:
			_step_sliders[field].set_value_no_signal(key.get(field))
	if key == null:
		_step_label.text = ""
		return
	SFUiKit.select_segment(_step_strip, key.step_mode)
	if key.step_mode == SFKey.StepMode.AUTO:
		_step_sliders[&"step_lift_at"].set_value_no_signal(step_settings.lift_at)
		_step_sliders[&"step_land_at"].set_value_no_signal(step_settings.land_at)
		_step_sliders[&"step_peak_at"].set_value_no_signal(step_settings.peak_at)
	var lines: PackedStringArray = []
	for step in _step_plan:
		if step[&"planted"]:
			continue
		var name: String = "Left foot" if step[&"foot"] == &"LeftFoot" else "Right foot"
		var length: float = Vector2(step[&"to"].x - step[&"from"].x, step[&"to"].z - step[&"from"].z).length()
		lines.append("%s steps %.2f m, lifts %.2f m, %d-%d %%." % [name, length, step[&"height"], roundi(step[&"lift_at"] * 100.0), roundi(step[&"land_at"] * 100.0)])
		if key.step_mode == SFKey.StepMode.AUTO and lines.size() == 1:
			_step_sliders[&"step_height"].set_value_no_signal(step[&"height"])
	if key.step_mode == SFKey.StepMode.SLIDE:
		_step_label.text = "Feet glide along the ground to the next key."
	elif lines.is_empty():
		_step_label.text = "No foot changes place on the ground to the next key."
	else:
		_step_label.text = "\n".join(lines)



## Inspector tab shown: [enum Tab].
func get_tab() -> Tab:
	return _tab


func is_wide() -> bool:
	return _wide


## Ultrawide: wider library and inspector, Forces as a column of its own (#6).
func _update_wide() -> void:
	var st: SFUiStyle = SFUiKit.style
	var wide: bool = size.x >= SFUiKit.px(st.wide_threshold)
	if wide == _wide and _library.get_parent().custom_minimum_size.x > 0.0:
		return
	_wide = wide
	(_library.get_parent() as Control).custom_minimum_size.x = SFUiKit.px(st.wide_library_width if wide else st.library_width)
	_inspector.custom_minimum_size.x = SFUiKit.px(st.wide_inspector_width if wide else st.inspector_width)
	_library.set_wide(wide)
	var border: Control = _inspector.get_child(0).get_node(^"ForcesBorder")
	border.visible = wide
	_forces_column.get_parent().get_parent().visible = wide
	var panes: Node = _panes[0].get_parent()
	if wide and _forces_pane.get_parent() != _forces_column:
		_forces_pane.reparent(_forces_column)
		_forces_pane.visible = true
	elif not wide and _forces_pane.get_parent() != panes:
		_forces_pane.reparent(panes)
		panes.move_child(_forces_pane, Tab.PHYSICS)
	SFUiKit.segment_buttons(_tab_strip)[Tab.PHYSICS].visible = not wide
	_pose_balance.visible = not wide
	_show_tab(_tab)


func _hint(keys: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", SFUiKit.px(5))
	var k: Label = SFUiKit.label(keys, &"SFDimLabel")
	k.add_theme_stylebox_override(&"normal", SFUiKit.box(SFUiKit.style.button, SFUiKit.px(4), Vector2i(5, 1)))
	k.add_theme_color_override(&"font_color", SFUiKit.style.text)
	row.add_child(k)
	row.add_child(SFUiKit.label(text, &"SFDimLabel"))
	_hints.add_child(row)


func _update_hints() -> void:
	for c in _hints.get_children():
		c.queue_free()
	if _view == View.FREE_3D:
		for h: Array in [["LMB", "pose"], ["MMB", "orbit"], ["Shift+MMB", "pan"], ["RMB+WASD", "fly"], ["Wheel", "zoom"], ["F", "frame"], ["Num 1/3/7", "views"]]:
			_hint(h[0], h[1])
	else:
		for h: Array in [["LMB", "pose"], ["RMB", "pin"], ["MMB", "pan"], ["Wheel", "zoom"], ["F", "frame"], ["Num 5", "3D"]]:
			_hint(h[0], h[1])
	for h: Array in [["K", "key"], ["Space", "play"], ["Tab", "pixel look"]]:
		_hint(h[0], h[1])


func _update_selection_label() -> void:
	_sync_exaggeration_card()
	if _selection_label == null:
		return
	var parts: PackedStringArray = []
	if not _selected.is_empty():
		parts.append(_nice(_selected))
		if _rings_visible():
			parts.append("rings turn the " + _ring_target_name())
	if _timeline != null:
		parts.append("frame %d" % _timeline.frame)
	var text: String = "  ·  ".join(parts)
	if _selection_label.text != text:
		_selection_label.text = text


# --- Character ------------------------------------------------------------------------------------

func _load_presets() -> void:
	_character_list.clear()
	var dir := DirAccess.open(PRESET_DIR)
	if dir == null:
		push_warning("SFPoseWorkspace: no presets in %s." % PRESET_DIR)
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	_characters.clear()
	for file in files:
		if not file.ends_with(".tres"):
			continue
		var path: String = PRESET_DIR.path_join(file)
		var character := ResourceLoader.load(path) as SFCharacter
		var id: StringName = character.id if character != null and not character.id.is_empty() else StringName(file.get_basename())
		var shown: String = character.display_name if character != null and not character.display_name.is_empty() else file.get_basename().capitalize()
		var colour: Color = character.colour if character != null else SFUiKit.style.text_dim
		_character_list.add_icon_item(SFUiKit.dot(colour, 12), shown)
		_character_list.set_item_metadata(_character_list.item_count - 1, path)
		_characters.append({&"id": id, &"name": shown, &"colour": colour, &"path": path})
	_library.characters = _characters
	if _character_list.item_count > 0:
		_character_list.select(0)
		_on_character_selected(0)


func _on_character_selected(index: int) -> void:
	var character: SFCharacter = SFData.load_resource(_character_list.get_item_metadata(index)) as SFCharacter
	set_character(character)
	# A clip remembers its character; picking another one reassigns the clip.
	if _clip != null and index < _characters.size() and _clip.character != _characters[index][&"id"]:
		_clip.character = _characters[index][&"id"]
		_update_clip_label()


## Id of the character on the stage.
func get_character_id() -> StringName:
	var i: int = _character_list.selected
	return _characters[i][&"id"] if i >= 0 and i < _characters.size() else &""


func _select_character(id: StringName) -> void:
	for i in _characters.size():
		if _characters[i][&"id"] == id and _character_list.selected != i:
			_character_list.select(i)
			set_character(SFData.load_resource(_characters[i][&"path"]) as SFCharacter)
			return


## Shows [param character]; the current pose carries over (it stores rotations, not positions).
func set_character(character: SFCharacter) -> void:
	_stickman.character = character
	_stickman.rebuild_now()
	_selected = &""


func _on_stickman_about_to_rebuild() -> void:
	_carried_pose = _capture() if _rig != null else null
	_rig = null
	_grips = null
	_statics = null


## The model is rebuilt when the character or its body changes: keep the pose on the new skeleton.
func _on_stickman_rebuilt() -> void:
	var pose: SFPose = _carried_pose
	_carried_pose = null
	var model: Node3D = _stickman.get_model()
	_rig = SFPoseRig.for_model(model, _stickman.character.body, settings) if model != null else null
	if _rig == null:
		return
	_rig.limits = joint_limits
	_rig.use_limits = _use_limits
	if _clip != null:
		_rig.contacts = _clip.contacts
	_grips = SFGripRig.new(_rig, model)
	_statics = SFPoseStatics.new(_rig, _grips, model, _stickman.character.body, physics_tuning)
	_apply_clay()
	if _clip != null:
		detect_flights()  # contacts depend on the body
	if pose != null:
		_apply(pose)
	_build_weapon_panel()
	_build_contacts_panel()
	_sync_pins()
	_mark_motion_dirty()
	_redraw()


## The whole pose: bones, pins and how the weapon is held.
func _capture() -> SFPose:
	var pose: SFPose = _rig.capture()
	if _grips != null:
		_grips.capture_into(pose)
	return pose


func _apply(pose: SFPose) -> void:
	# The second hand's following comes from the new pose, not the last one shown: without this the
	# rig would put it back on the handle while it shows a pose where it has let go.
	if _grips != null:
		_grips.drop_follows()
	_rig.apply(pose)
	if _grips != null:
		_grips.apply_from(pose)
		if _statics != null:
			_statics.reload_weapons()
	_sync_weapon_panel()


## Lit clay instead of the flat game colour, near side lighter than the far side.
func _apply_clay() -> void:
	var near := StandardMaterial3D.new()
	near.albedo_color = clay_colour
	near.roughness = 0.9
	var far := near.duplicate() as StandardMaterial3D
	far.albedo_color = far_clay_colour
	for mesh: Node in _stickman.find_children("*", "MeshInstance3D", true, false):
		if mesh.has_meta(SFPixelView.TWIN_META):
			continue
		var attach: Node = mesh.get_parent()
		var is_eye: bool = String(attach.name).ends_with("Eye")
		if not is_eye and mesh.name != &"Weapon":
			(mesh as MeshInstance3D).material_override = far if String(attach.name).begins_with(SFStickmanBuilder.FAR_SIDE) else near


func get_rig() -> SFPoseRig:
	return _rig


## The character on the stage.
func get_stage_character() -> SFCharacter:
	return _stickman.character


# --- Views and camera -----------------------------------------------------------------------------

func _set_view(view: int) -> void:
	_view = view as View
	for i in _view_buttons.size():
		_view_buttons[i].set_pressed_no_signal(i == view)
	_update_camera()
	_update_hints()


func _update_camera() -> void:
	if _view == View.FREE_3D:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = free_fov
		_free.apply(_camera)
	else:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = ortho_size * _zoom
		_camera.look_at_from_position(_focus + VIEW_DIRECTIONS[_view] * camera_distance, _focus, VIEW_UPS[_view])
		_reference.face_view(VIEW_DIRECTIONS[_view], Vector3.ZERO)
	_sync_reference()
	_sync_preview()
	_redraw()


## The free-view state of the 3D view.
func get_free_view() -> SFFreeView:
	return _free


## Frames the selected joint, or the whole figure (F). In the 2D views only the centre moves.
func frame_selection() -> void:
	if _rig == null:
		return
	var point: Vector3
	var radius: float = frame_figure_radius
	if _selected.is_empty():
		point = _to_world(_rig.get_handle_position(&"Hips"))
		point.y = _skeleton_xform().origin.y + focus_height
	else:
		point = _to_world(_handle_pos(_selected))
		radius = frame_joint_radius
	if _view == View.FREE_3D:
		_free.focus_on(point, radius, free_fov)
	else:
		_focus = point
		_zoom = clampf(radius * 2.0 / ortho_size, 0.05, 20.0)
	_update_camera()


## Shows the pixel look on the stage: [enum Preview].
func set_preview(mode: int) -> void:
	_preview = mode as Preview
	if _preview_list != null:
		_preview_list.select(mode)
	_pixel_view.process_mode = Node.PROCESS_MODE_DISABLED if _preview == Preview.OFF else Node.PROCESS_MODE_INHERIT
	_sync_preview()


func get_preview() -> Preview:
	return _preview


func get_pixel_view() -> SFPixelView:
	return _pixel_view


## Art pixels for the current view: the pixel look's density at the focus.
func preview_resolution() -> Vector2i:
	var stage: Vector2 = _stage.size if _stage != null else Vector2(640, 480)
	stage = Vector2(maxf(stage.x, 1.0), maxf(stage.y, 1.0))
	var visible_height: float = _camera.size
	if _camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
		visible_height = 2.0 * _free.distance * tan(deg_to_rad(_camera.fov) * 0.5)
	var h: int = clampi(roundi(visible_height * pixel_look.pixels_per_metre), 8, max_preview_height)
	return Vector2i(maxi(roundi(h * stage.x / stage.y), 1), h)


func _sync_preview() -> void:
	if _pixel_rect == null:
		return
	var on: bool = _preview != Preview.OFF
	_pixel_rect.visible = on
	_pixel_back.visible = _preview == Preview.PIXELS
	if not on:
		return
	var res: Vector2i = preview_resolution()
	if _pixel_view.resolution != res:
		_pixel_view.resolution = res
	_pixel_rect.modulate.a = overlay_opacity if _preview == Preview.OVERLAY else 1.0
	if _preview == Preview.CORNER:
		var box: Vector2 = _stage.size * corner_share
		_pixel_rect.position = Vector2(_stage.size.x - box.x - 8.0, _stage.size.y - box.y - 8.0)
		_pixel_rect.size = box
	else:
		_pixel_rect.position = Vector2.ZERO
		_pixel_rect.size = _stage.size


## The photo shows only in the 2D views (the game camera and its siblings).
func _sync_reference() -> void:
	if _reference == null:
		return
	_reference.visible = _reference.has_picture() and _view != View.FREE_3D
	for c in _reference_controls:
		if c is BaseButton:
			(c as BaseButton).disabled = not _reference.has_picture()
		elif c is Range:
			(c as Range).editable = _reference.has_picture()


func _open_reference_dialog() -> void:
	if _reference_dialog == null:
		_reference_dialog = FileDialog.new()
		_reference_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_reference_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_reference_dialog.title = "Reference photo"
		_reference_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.bmp, *.tga ; Images"])
		_reference_dialog.file_selected.connect(load_reference)
		add_child(_reference_dialog)
	_reference_dialog.popup_centered_ratio(0.6)


## Shows the picture at [param path] (any file on disk) as the reference photo.
func load_reference(path: String) -> bool:
	var ok: bool = _reference.load_picture(path)
	_status.text = "Reference: %s" % path if ok else "Could not read %s." % path
	_sync_reference()
	return ok


## Direction from the scene towards the camera: the axis 2D drags turn about.
func _view_normal() -> Vector3:
	return _camera.global_basis.z


func _redraw() -> void:
	var overlay: Control = _stage.get_node_or_null(^"Overlay") as Control if _stage != null else null
	if overlay != null:
		overlay.queue_redraw()
	_update_selection_label()


# --- Coordinates ----------------------------------------------------------------------------------

func _skeleton_xform() -> Transform3D:
	var skeleton: Skeleton3D = _stickman.get_skeleton()
	return skeleton.global_transform if skeleton != null and skeleton.is_inside_tree() else Transform3D.IDENTITY


func _to_world(p: Vector3) -> Vector3:
	return _skeleton_xform() * p


func _to_screen(p_skeleton: Vector3) -> Vector2:
	return _camera.unproject_position(_to_world(p_skeleton))


## The point under [param mouse] on the plane through [param through] (skeleton space) facing the
## camera, in skeleton space.
func _mouse_on_plane(mouse: Vector2, through: Vector3) -> Vector3:
	var xform: Transform3D = _skeleton_xform()
	var origin: Vector3 = _camera.project_ray_origin(mouse)
	var dir: Vector3 = _camera.project_ray_normal(mouse)
	var n: Vector3 = _view_normal()
	var p0: Vector3 = xform * through
	var denom: float = dir.dot(n)
	if absf(denom) < 1e-6:
		return through
	return xform.affine_inverse() * (origin + dir * ((p0 - origin).dot(n) / denom))


# --- Input ----------------------------------------------------------------------------------------

func _on_stage_input(event: InputEvent) -> void:
	if _rig == null:
		return
	if _transitions_active and _transition_input(event):
		return
	var mb := event as InputEventMouseButton
	if mb != null:
		_on_mouse_button(mb)
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		_on_mouse_motion(mm)
		return
	var key := event as InputEventKey
	if key == null:
		return
	if not _flying and _on_timeline_key(key):
		return
	_on_key(key)


func _on_key(key: InputEventKey) -> void:
	_held_keys[key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode] = key.pressed
	if not key.pressed or key.echo:
		return
	var handled := true
	if key.ctrl_pressed and key.keycode == KEY_Z:
		if key.shift_pressed:
			_redo_step()
		else:
			_undo_step()
	elif key.ctrl_pressed and key.keycode == KEY_C:
		copy_pose()
	elif key.ctrl_pressed and key.keycode == KEY_V:
		paste_pose()
	elif _flying:
		handled = false  # W A S D Q E while flying: read in _process.
	elif key.keycode == KEY_F:
		frame_selection()
	elif key.keycode == KEY_TAB:
		set_preview(Preview.OFF if _preview != Preview.OFF else Preview.PIXELS)
	elif key.keycode == KEY_KP_1:
		_set_view(View.BACK if key.ctrl_pressed else View.FRONT)
	elif key.keycode == KEY_KP_3:
		_set_view(View.OTHER_SIDE if key.ctrl_pressed else View.SIDE)
	elif key.keycode == KEY_KP_7:
		_set_view(View.TOP)
	elif key.keycode == KEY_KP_5:
		_set_view(View.FREE_3D)
	else:
		handled = false
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()


func _process_fly(delta: float) -> void:
	if not _flying:
		return
	var input := Vector3(
		_key_axis(KEY_D, KEY_A),
		_key_axis(KEY_E, KEY_Q),
		_key_axis(KEY_W, KEY_S))
	if input != Vector3.ZERO:
		_free.fly(input, delta, _held_keys.get(KEY_SHIFT, false))
		_update_camera()


func _key_axis(positive: Key, negative: Key) -> float:
	return (1.0 if _held_keys.get(positive, false) else 0.0) - (1.0 if _held_keys.get(negative, false) else 0.0)


func _on_mouse_button(mb: InputEventMouseButton) -> void:
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		if mb.pressed:
			var closer: bool = mb.button_index == MOUSE_BUTTON_WHEEL_UP
			if _flying:
				_free.fly_speed *= fly_speed_step if closer else 1.0 / fly_speed_step
			elif _view == View.FREE_3D:
				_free.zoom(1.0 / zoom_step if closer else zoom_step)
			else:
				_zoom *= 1.0 / zoom_step if closer else zoom_step
			_update_camera()
		return
	if mb.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = mb.pressed
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		if not mb.pressed:
			_flying = false
			_held_keys.clear()
			return
		var h: StringName = _pick_handle(mb.position)
		if _rig.can_pin(h):
			_on_pin_toggled(not _rig.is_pinned(h), h)
		elif _view == View.FREE_3D:
			_flying = true
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		var ring: int = _pick_ring(mb.position)
		if ring >= 0:
			_begin_ring_drag(ring, mb.position)
			return
		var h: StringName = _pick_handle(mb.position)
		_selected = h
		if not h.is_empty():
			_push_undo()
			_dragging = h
		_redraw()
	else:
		var changed: bool = not _dragging.is_empty() or _drag_ring >= 0
		_dragging = &""
		_drag_ring = -1
		_rig.last_stop = {}
		if changed:
			_pose_edited()
		_redraw()


func _on_mouse_motion(mm: InputEventMouseMotion) -> void:
	if _flying:
		_free.look(mm.relative * orbit_speed)
		_update_camera()
		return
	if _panning:
		if _view == View.FREE_3D:
			if mm.shift_pressed:
				_free.pan(mm.relative, 2.0 * _free.distance * tan(deg_to_rad(free_fov) * 0.5) / maxf(_stage.size.y, 1.0))
			else:
				_free.orbit(mm.relative * orbit_speed)
		else:
			var units_per_px: float = _camera.size / maxf(_stage.size.y, 1.0)
			_focus += (-_camera.global_basis.x * mm.relative.x + _camera.global_basis.y * mm.relative.y) * units_per_px
		_update_camera()
		return
	if _drag_ring >= 0:
		_drag_ring_total += mm.relative.dot(_drag_ring_tangent) / _drag_ring_pixels
		var want: float = _rig.snap_angle(_drag_ring_total) if mm.ctrl_pressed else _drag_ring_total
		_ring_rotate(_drag_ring, want - _drag_ring_applied)
		_drag_ring_applied = want
		_report_stop()
		_redraw()
		return
	if not _dragging.is_empty():
		_shift_held = mm.shift_pressed
		var start: Vector3 = _handle_pos(_dragging)
		_drag_to(_dragging, _mouse_on_plane(mm.position, start), (_skeleton_xform().basis.inverse() * _view_normal()).normalized())
		_attach_contacts()
		_report_stop()
		_redraw()
		return
	var h: StringName = _pick_handle(mm.position)
	var ring: int = _pick_ring(mm.position)
	if h != _hover or ring != _hover_ring:
		_hover = h
		_hover_ring = ring
		_redraw()


## The handle under [param mouse]. Joints that overlap on screen (left and right in the side view)
## go to the one nearer the camera.
func _pick_handle(mouse: Vector2) -> StringName:
	var best: StringName = &""
	var best_d: float = INF
	var best_depth: float = INF
	for h: StringName in _handles():
		var world: Vector3 = _to_world(_handle_pos(h))
		var d: float = _camera.unproject_position(world).distance_to(mouse)
		if d > pick_radius:
			continue
		var depth: float = _camera.global_transform.origin.distance_to(world)
		var overlaps: bool = absf(d - best_d) <= overlap_pixels
		if (overlaps and depth < best_depth) or (not overlaps and d < best_d):
			best = h
			best_d = d
			best_depth = depth
	return best


# --- Handles (body + weapon) ----------------------------------------------------------------------

const WEAPON_SUFFIX: String = "Weapon"


## Body handles plus one per hand that holds a weapon with a grip (e.g. "RightHandWeapon"); in
## the 3D view also the hip joints, which only have rings (#109).
func _handles() -> Array[StringName]:
	var out: Array[StringName] = _rig.get_handles()
	if _view == View.FREE_3D:
		for h: StringName in SFPoseRig.RING_ONLY:
			if not _rig.get_ring_bone(h).is_empty():
				out.append(h)
	if _grips != null:
		for hand: StringName in _grips.get_hands():
			out.append(StringName(String(hand) + WEAPON_SUFFIX))
	return out


## The hand a weapon handle belongs to, or &"" for a body handle.
func _weapon_hand(handle: StringName) -> StringName:
	var s := String(handle)
	if _grips != null and s.ends_with(WEAPON_SUFFIX):
		var hand := StringName(s.trim_suffix(WEAPON_SUFFIX))
		if _grips.has_grip(hand):
			return hand
	return &""


func _handle_pos(handle: StringName) -> Vector3:
	var hand: StringName = _weapon_hand(handle)
	if not hand.is_empty():
		return _grips.get_handle_point(hand, weapon_handle_inset)
	return _rig.get_handle_position(handle)


## The weapon hand whose second hand is [param handle], or &"".
func _supported_by(handle: StringName) -> StringName:
	if _grips == null:
		return &""
	for hand: StringName in _grips.get_hands():
		if _grips.is_supported(hand) and SFGripRig.OTHER_HAND[hand] == handle:
			return hand
	return &""


## A drag in the view plane: body handles go to the rig; a weapon handle turns the weapon in the
## hand about the fist; the second hand on a weapon slides along the grip zone.
func _drag_to(handle: StringName, target: Vector3, n: Vector3) -> void:
	if handle in SFPoseRig.RING_ONLY:
		return  # the hip joints only have rings
	var hand: StringName = _weapon_hand(handle)
	if not hand.is_empty():
		var pivot: Vector3 = _grips.get_grip_transform(hand).origin
		var from: Vector3 = _handle_pos(handle) - pivot
		var to: Vector3 = target - pivot
		from -= n * from.dot(n)
		to -= n * to.dot(n)
		if from.length() > settings.min_projected_length and to.length() > settings.min_projected_length:
			_grips.rotate_global(hand, n, from.signed_angle_to(to, n))
		return
	var held: StringName = _supported_by(handle)
	if not held.is_empty():
		var grip: Transform3D = _grips.get_grip_transform(held)
		var axis: Vector3 = (grip.basis * _grips.get_handle_axis(held)).normalized()
		_grips.set_support(held, true, _grips.get_slide(held) + (target - grip.origin).dot(axis))
		_sync_weapon_panel()
		return
	if handle == SFPoseRig.HIPS and _hips_only():
		var from: Vector3 = _rig.get_handle_position(SFPoseRig.HIPS)
		var delta: Vector3 = target - from
		_rig.move_hips(delta - n * delta.dot(n))
		return
	_rig.drag_handle(handle, target, n)


## Whether the hips handle moves only the hips now (the mode, flipped while Shift is held).
func _hips_only() -> bool:
	return (_hips_mode == HipsMode.HIPS_ONLY) != _shift_held


## Joint limits on or off (#93); the pose isn't changed until the next edit or "Fix joints".
func set_use_limits(on: bool) -> void:
	_use_limits = on
	if _rig != null:
		_rig.use_limits = on


func set_hips_mode(mode: HipsMode) -> void:
	_hips_mode = mode
	if _hips_strip != null:
		SFUiKit.select_segment(_hips_strip, mode)


# --- Rings (3D view) ------------------------------------------------------------------------------

## Frame the rings turn: the weapon's grip frame, or the bone the selected joint turns.
func _ring_frame() -> Transform3D:
	var hand: StringName = _weapon_hand(_selected)
	if not hand.is_empty():
		return _grips.get_grip_transform(hand)
	# Centred on the clicked joint (#109), in the axes of the bone the rings turn.
	return Transform3D(_rig.get_bone_transform(_ring_bone()).basis, _rig.get_handle_position(_selected))


func _ring_rotate(axis: int, angle: float) -> void:
	var hand: StringName = _weapon_hand(_selected)
	if not hand.is_empty():
		_grips.rotate(hand, _axis_vector(axis), angle)
	elif _selected == SFPoseRig.HIPS and _hips_mode == HipsMode.HIPS_ONLY:
		_rig.tilt_hips(_rig.get_bone_transform(SFPoseRig.HIPS).basis.orthonormalized() * _axis_vector(axis), angle)
	elif _selected == SFPoseRig.HIPS:
		# Whole figure (#108): the hips rings turn the whole body, so it can lie down.
		_rig.rotate_figure(_rig.get_bone_transform(SFPoseRig.HIPS).basis.orthonormalized() * _axis_vector(axis), angle)
	elif axis == 1 and _ring_bone() in [&"Spine", &"Chest", &"UpperChest"]:
		_rig.twist_torso(angle)  # turning the chest spreads over the whole back
	else:
		_rig.rotate_bone(_ring_bone(), _axis_vector(axis), angle)


func _ring_bone() -> StringName:
	return _rig.get_ring_bone(_selected)


## What the rings turn, for the status line: the weapon, the whole figure, the pelvis or a bone.
func _ring_target_name() -> String:
	if not _weapon_hand(_selected).is_empty():
		return "weapon"
	if _selected == SFPoseRig.HIPS:
		return "pelvis" if _hips_only() else "whole figure"
	var bone := String(_ring_bone())
	for side in ["Left", "Right"]:
		if bone.begins_with(side):
			return side.to_lower() + " " + BONE_NAMES.get(StringName("Right" + bone.substr(side.length())), bone)
	return BONE_NAMES.get(StringName(bone), bone)


func _rings_visible() -> bool:
	return _view == View.FREE_3D and not _selected.is_empty() and (not _weapon_hand(_selected).is_empty() or not _ring_bone().is_empty())


func _axis_vector(axis: int) -> Vector3:
	return [Vector3.RIGHT, Vector3.UP, Vector3.BACK][axis]


## Screen polyline of ring [param axis] around the selected bone's joint.
func _ring_points(axis: int) -> PackedVector2Array:
	var t: Transform3D = _ring_frame()
	var centre: Vector3 = t.origin
	var a: Vector3 = (t.basis * _axis_vector(axis)).normalized()
	var u: Vector3 = a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
	var v: Vector3 = a.cross(u)
	var radius: float = _world_per_pixel(centre) * ring_pixels
	var out := PackedVector2Array()
	var steps: int = 48
	for i in steps + 1:
		var ang: float = TAU * float(i) / float(steps)
		out.append(_to_screen(centre + (u * cos(ang) + v * sin(ang)) * radius))
	return out


func _world_per_pixel(p: Vector3) -> float:
	var s0: Vector2 = _to_screen(p)
	var s1: Vector2 = _camera.unproject_position(_to_world(p) + _camera.global_basis.x)
	return 1.0 / maxf(s0.distance_to(s1), 1e-3)


func _pick_ring(mouse: Vector2) -> int:
	if not _rings_visible():
		return -1
	var best: int = -1
	var best_d: float = ring_pick
	for axis in 3:
		var pts: PackedVector2Array = _ring_points(axis)
		for i in pts.size() - 1:
			var d: float = Geometry2D.get_closest_point_to_segment(mouse, pts[i], pts[i + 1]).distance_to(mouse)
			if d < best_d:
				best_d = d
				best = axis
	return best


func _begin_ring_drag(axis: int, mouse: Vector2) -> void:
	_push_undo()
	_drag_ring = axis
	_drag_ring_total = 0.0
	_drag_ring_applied = 0.0
	# Tangent of the ring at the grabbed point, on screen: moving along it turns the bone.
	var pts: PackedVector2Array = _ring_points(axis)
	var best: int = 0
	for i in pts.size() - 1:
		if pts[i].distance_to(mouse) < pts[best].distance_to(mouse):
			best = i
	var tangent: Vector2 = pts[best + 1] - pts[best]
	var step_angle: float = TAU / float(pts.size() - 1)
	_drag_ring_pixels = maxf(tangent.length() / step_angle, ring_pixels * 0.25)
	_drag_ring_tangent = tangent.normalized() if tangent.length() > 1e-3 else Vector2.RIGHT


# --- Drawing --------------------------------------------------------------------------------------

func _draw_overlay(overlay: Control) -> void:
	if _rig == null:
		return
	var font: Font = overlay.get_theme_default_font()
	if _view != View.FREE_3D:
		# Ground line: the plane is edge-on in the 2D views.
		var g0: Vector2 = _camera.unproject_position(_focus - _camera.global_basis.x * 50.0 - Vector3(0, _focus.y, 0))
		var g1: Vector2 = _camera.unproject_position(_focus + _camera.global_basis.x * 50.0 - Vector3(0, _focus.y, 0))
		overlay.draw_line(g0, g1, ground_colour.lightened(0.35), 2.0)
	_draw_contacts(overlay)
	# The clip's own overlays; the transitions tester (#18) shows another figure.
	if not _transitions_active:
		# Flight arc (centre of mass, one dot per frame) and the ghost of where he really lands.
		if _flight_arc.size() > 1:
			var arc_colour := Color(0.45, 0.75, 1.0, 0.9)
			for i in _flight_arc.size() - 1:
				overlay.draw_line(_to_screen(_flight_arc[i]), _to_screen(_flight_arc[i + 1]), Color(arc_colour, 0.4), 1.0, true)
				overlay.draw_circle(_to_screen(_flight_arc[i]), 2.5, arc_colour)
		for i in range(0, _flight_ghost.size() - 1, 2):
			overlay.draw_dashed_line(_to_screen(_flight_ghost[i]), _to_screen(_flight_ghost[i + 1]), Color(0.45, 0.75, 1.0, 0.8), 2.0, 5.0)
		_draw_compare(overlay)
		_draw_assist(overlay)
		_draw_steps(overlay)
		for ghost: Dictionary in _onion:
			var lines: PackedVector3Array = ghost[&"lines"]
			for i in range(0, lines.size() - 1, 2):
				overlay.draw_line(_to_screen(lines[i]), _to_screen(lines[i + 1]), ghost[&"colour"], 2.0, true)
	# Bones as lines between handles, so the joints read on top of the clay.
	for h: StringName in SFPoseRig.TURNS:
		var bone: StringName = SFPoseRig.TURNS[h]
		var skeleton: Skeleton3D = _stickman.get_skeleton()
		if skeleton.find_bone(String(h)) >= 0 and skeleton.find_bone(String(bone)) >= 0:
			overlay.draw_line(_to_screen(_rig.get_handle_position(h)), _to_screen(_rig.get_bone_transform(bone).origin), Color(1, 1, 1, 0.25), 1.0, true)
	_draw_limits(overlay)
	var efforts: Dictionary = _draw_forces(overlay, font) if _show_forces and _statics != null else {}
	if _statics != null:
		_update_forces_panel()
	for h: StringName in _handles():
		var p: Vector2 = _to_screen(_handle_pos(h))
		var colour := Color(1, 0.85, 0.3) if h == _selected else (Color(1, 1, 1) if h == _hover else Color(0.3, 0.8, 1.0))
		if not _weapon_hand(h).is_empty():
			var r: float = handle_radius + 1.0
			var diamond := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
			overlay.draw_colored_polygon(diamond, Color(1, 0.85, 0.3) if h == _selected else Color(0.95, 0.6, 1.0))
		elif _rig.is_pinned(h):
			var want: Vector3 = _rig.get_pin_position(h)
			if want.distance_to(_rig.get_handle_position(h)) > settings.contact_tolerance * 0.5:
				# Out of reach: show where the pin is and that the limb can't get there.
				var w2: Vector2 = _to_screen(want)
				overlay.draw_dashed_line(p, w2, Color(1, 0.4, 0.3), 1.5, 4.0)
				overlay.draw_line(w2 - Vector2(5, 5), w2 + Vector2(5, 5), Color(1, 0.4, 0.3), 2.0)
				overlay.draw_line(w2 - Vector2(5, -5), w2 + Vector2(5, -5), Color(1, 0.4, 0.3), 2.0)
			var r: float = handle_radius + 1.0
			overlay.draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Color(1, 0.4, 0.3), true)
		else:
			if efforts.has(h) and h != _selected and h != _hover:
				colour = _effort_colour(efforts[h])
			overlay.draw_circle(p, handle_radius, colour)
			overlay.draw_arc(p, handle_radius, 0, TAU, 16, Color(0, 0, 0, 0.6), 1.0, true)
	if not _hover.is_empty() and _dragging.is_empty():
		overlay.draw_string(font, _to_screen(_handle_pos(_hover)) + Vector2(10, -10), _nice(_hover), HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	if _rings_visible():
		for axis in 3:
			var width: float = 3.0 if axis == _hover_ring or axis == _drag_ring else 1.6
			overlay.draw_polyline(_ring_points(axis), AXIS_COLOURS[axis], width, true)
	# On top of the handles and rings, so it always reads.
	if _show_limits:
		var readout: Dictionary = get_limit_readout()
		if not readout.is_empty():
			_draw_limit_gauge(overlay, font, _to_screen(_rig.get_bone_transform(readout[&"bone"]).origin), readout)


# --- Balance and forces ---------------------------------------------------------------------------

## Draws the support area, the centre of mass and its ground point; fills the readout. Returns
## handle → effort for colouring the joints.
func _draw_forces(overlay: Control, font: Font) -> Dictionary:
	var poly: PackedVector2Array = _statics.get_support_polygon()
	var margin: float = _statics.get_balance_margin()
	var ok_colour := Color(0.35, 0.9, 0.45) if margin >= 0.0 else Color(1.0, 0.35, 0.3)
	if poly.size() >= 2:
		var pts := PackedVector2Array()
		for p in poly:
			pts.append(_to_screen(Vector3(p.x, 0.0, p.y)))
		pts.append(pts[0])
		overlay.draw_polyline(pts, Color(ok_colour, 0.8), 2.0, true)
	var com: Vector3 = _statics.get_com()
	var c2: Vector2 = _to_screen(com)
	var g2: Vector2 = _to_screen(Vector3(com.x, 0.0, com.z))
	overlay.draw_dashed_line(c2, g2, Color(ok_colour, 0.7), 1.5, 6.0)
	overlay.draw_circle(c2, 7.0, Color(0, 0, 0, 0.7))
	overlay.draw_arc(c2, 7.0, 0, TAU, 20, ok_colour, 2.0, true)
	overlay.draw_line(c2 - Vector2(7, 0), c2 + Vector2(7, 0), ok_colour, 1.5)
	overlay.draw_line(c2 - Vector2(0, 7), c2 + Vector2(0, 7), ok_colour, 1.5)
	overlay.draw_circle(g2, 3.5, ok_colour)

	var loads: Dictionary = _statics.get_joint_loads()
	var foot_loads: Dictionary = _statics.get_foot_loads()
	for foot: StringName in foot_loads:
		overlay.draw_string(font, _to_screen(_rig.get_handle_position(foot)) + Vector2(-18, 22), "%d%%" % roundi(foot_loads[foot] * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.85))
	# Joint handle that sits on each loaded joint.
	var efforts: Dictionary = {}
	for joint: StringName in loads:
		efforts[joint] = loads[joint][&"effort"]
	return efforts


## Fills the Forces readouts (feet, balance, joint effort, body) for the current pose.
func _update_forces_panel() -> void:
	var st: SFUiStyle = SFUiKit.style
	var foot_loads: Dictionary = _statics.get_foot_loads()
	var left: float = float(foot_loads.get(&"LeftFoot", 0.0))
	var right: float = float(foot_loads.get(&"RightFoot", 0.0))
	var parts: Array = [] if left + right <= 0.0 else [
		["L %d%%" % roundi(left * 100.0), left / (left + right), st.good.darkened(0.25)],
		["R %d%%" % roundi(right * 100.0), right / (left + right), st.good.darkened(0.05)],
	]
	_feet_bar.parts = parts
	_feet_bar_small.parts = parts
	var poly: PackedVector2Array = _statics.get_support_polygon()
	var margin: float = _statics.get_balance_margin()
	if poly.size() >= 3:
		_balance_label.text = ("Balanced, centre of mass %.0f cm inside the feet" if margin >= 0.0 else "Falls: centre of mass %.0f cm outside the feet") % (absf(margin) * 100.0)
	else:
		_balance_label.text = "No support area (in the air or on one edge)"
	_balance_label.add_theme_color_override(&"font_color", st.text_dim if margin >= 0.0 or poly.size() < 3 else st.bad)

	var loads: Dictionary = _statics.get_joint_loads()
	var sorted: Array = loads.keys()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return loads[a][&"effort"] > loads[b][&"effort"])
	var rows: int = mini(effort_rows, sorted.size())
	while _effort_grid.get_child_count() < rows * 3:
		var n: Label = SFUiKit.label("")
		n.custom_minimum_size.x = SFUiKit.px(100)
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_effort_grid.add_child(n)
		_effort_grid.add_child(SFBar.new())
		var v: Label = SFUiKit.label("", &"SFDimLabel")
		v.custom_minimum_size.x = SFUiKit.px(44)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_effort_grid.add_child(v)
	for i in _effort_grid.get_child_count() / 3:
		var shown: bool = i < rows
		for k in 3:
			(_effort_grid.get_child(i * 3 + k) as Control).visible = shown
		if not shown:
			continue
		var j: StringName = sorted[i]
		var effort: float = loads[j][&"effort"]
		(_effort_grid.get_child(i * 3) as Label).text = _nice(j)
		(_effort_grid.get_child(i * 3) as Label).tooltip_text = "%.0f N·m" % loads[j][&"torque"]
		var bar: SFBar = _effort_grid.get_child(i * 3 + 1)
		bar.value = effort
		bar.colour = _effort_colour(effort)
		bar.tooltip_text = "%.0f N·m, %d%% of strength" % [loads[j][&"torque"], roundi(effort * 100.0)]
		(_effort_grid.get_child(i * 3 + 2) as Label).text = "%d%%" % roundi(effort * 100.0)

	var facts: Array = [["Mass", "%.0f kg" % _statics.get_total_mass()], ["Weapon", "%.1f kg" % _weapon_total()], ["Gravity", "%.1f×" % physics_tuning.gravity_scale]]
	var jump: Dictionary = _statics.get_jump_estimate()
	if jump[&"push"] > 0.01:
		facts.append(["Jump", "~%.1f m (push %.0f cm)" % [jump[&"height"], jump[&"push"] * 100.0]])
	_fill_facts(_body_grid, facts)


func _fill_facts(grid: GridContainer, facts: Array) -> void:
	while grid.get_child_count() < facts.size() * 2:
		var k: Label = SFUiKit.label("", &"SFDimLabel")
		k.custom_minimum_size.x = SFUiKit.px(90)
		grid.add_child(k)
		grid.add_child(SFUiKit.label(""))
	for i in grid.get_child_count() / 2:
		var shown: bool = i < facts.size()
		(grid.get_child(i * 2) as Control).visible = shown
		(grid.get_child(i * 2 + 1) as Control).visible = shown
		if shown:
			(grid.get_child(i * 2) as Label).text = facts[i][0]
			(grid.get_child(i * 2 + 1) as Label).text = facts[i][1]


func _weapon_total() -> float:
	var m: float = 0.0
	for hand in _statics.weapon_mass:
		m += float(_statics.weapon_mass[hand])
	return m


## Green under half the strength, through yellow, red at the limit and over.
func _effort_colour(effort: float) -> Color:
	var t: float = clampf(effort, 0.0, 1.0)
	return Color(0.35, 0.9, 0.45).lerp(Color(1.0, 0.85, 0.25), clampf(t * 2.0, 0.0, 1.0)).lerp(Color(1.0, 0.3, 0.25), clampf(t * 2.0 - 1.0, 0.0, 1.0))


# --- Weapon panel ---------------------------------------------------------------------------------

var _weapon_sliders: Dictionary = {}
## [hand, zone name] → [length slider, its label, its title].
var _stretch_sliders: Dictionary = {}


func _build_weapon_panel() -> void:
	for c in _weapon_box.get_children():
		_weapon_box.remove_child(c)
		c.queue_free()
	_weapon_sliders.clear()
	_stretch_sliders.clear()
	if _grips == null:
		return
	_build_stretch_panel()
	if _grips.get_hands().is_empty():
		var none: Label = SFUiKit.label("No weapon grip on this character (fixed to the arm).", &"SFDimLabel")
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_weapon_box.add_child(none)
		return
	for hand: StringName in _grips.get_hands():
		var zone: Vector2 = _grips.get_zone(hand)
		var hint: Label = SFUiKit.label("drag the diamond to turn it", &"SFDimLabel")
		var body: VBoxContainer = SFUiKit.section(_weapon_box, _nice(hand), [hint])
		var slide: HSlider = SFUiKit.slider_row(body, "Held at", zone.x, zone.y, 0.005, _grips.get_slide(hand), func(v: float) -> void:
			_grips.set_slide(hand, v)
			_redraw(), " m")
		slide.tooltip_text = "Point of the grip zone held in the fist (metres along the handle)."
		slide.drag_started.connect(_push_undo)
		slide.drag_ended.connect(func(_c: bool) -> void: _pose_edited())
		var grid := GridContainer.new()
		grid.columns = 4
		body.add_child(grid)
		grid.add_child(SFUiKit.tile("Roll 90°", &"roll", "Turn the weapon a quarter about its handle.", func() -> void:
			_edit(func() -> void: _grips.rotate(hand, _grips.get_handle_axis(hand), PI / 2.0))))
		grid.add_child(SFUiKit.tile("Reverse", &"swap", "Reverse grip: the weapon leaves the other side of the fist.", func() -> void:
			_edit(func() -> void: _grips.rotate(hand, _reverse_axis(hand), PI))))
		grid.add_child(SFUiKit.tile("Reset", &"reset", "Back to the weapon's rest grip.", func() -> void:
			_edit(func() -> void:
				_grips.set_rotation(hand, Quaternion.IDENTITY)
				_grips.set_slide(hand, 0.0))))
		var over: Button = SFUiKit.tile("Hand over", &"hands", "Pass the weapon to the other hand without moving it: that hand goes to the weapon and is pinned there.", func() -> void:
			_push_undo()
			var moved: float = _grips.hand_over(hand)
			_statics = SFPoseStatics.new(_rig, _grips, _stickman.get_model(), _stickman.character.body, physics_tuning)
			_build_weapon_panel()
			_sync_pins()
			_pose_edited()
			_redraw()
			if moved > 0.01:
				_status.text = "The other hand can't reach the weapon: it moved %.0f cm." % (moved * 100.0))
		over.disabled = not _grips.can_hand_over(hand)
		grid.add_child(over)
		var two: Button = SFUiKit.button("Second hand on it", &"hands", "The other hand holds the same grip zone and follows the weapon. Drag that hand to slide it along the handle.", Callable(), &"SFChipButton")
		two.toggle_mode = true
		two.disabled = not _grips.can_support(hand)
		two.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		two.toggled.connect(func(on: bool) -> void:
			_push_undo()
			_grips.set_support(hand, on)
			_sync_pins()
			_sync_weapon_panel()
			_pose_edited()
			_redraw())
		body.add_child(two)
		var support: HSlider = SFUiKit.slider_row(body, "2nd hand", zone.x, zone.y, 0.005, _grips.get_support(hand), func(v: float) -> void:
			if _grips.is_supported(hand):
				_grips.set_support(hand, true, v)
				_redraw(), " m")
		support.tooltip_text = "Point of the grip zone the second hand holds."
		support.drag_started.connect(_push_undo)
		support.drag_ended.connect(func(_c: bool) -> void: _pose_edited())
		_weapon_sliders[hand] = [slide, two, support]
	_sync_weapon_panel()


## Length sliders for the weapons' stretch zones (#94): the change is kept in the pose, so a key can
## grow a blade for a special attack; between keys it blends.
func _build_stretch_panel() -> void:
	var body: VBoxContainer = null
	for hand: StringName in _grips.get_stretch_hands():
		for zone in _grips.get_stretch_zones(hand):
			if body == null:
				body = SFUiKit.section(_weapon_box, "Weapon length")
			var zone_name: String = zone.name
			var title: String = "%s %s" % ["R" if String(hand).begins_with("Right") else "L", zone_name]
			var slider: HSlider = SFUiKit.slider_row(body, title, minf(zone.min_length, zone.max_length), maxf(zone.min_length, zone.max_length), 0.005, _grips.get_length(hand, zone_name), func(v: float) -> void:
				_grips.set_length(hand, zone_name, v)
				_statics.reload_weapons()
				_redraw(), " m")
			slider.tooltip_text = "Length of the weapon's \"%s\" stretch zone in this pose (the character's own: %.2f m). Keys blend it." % [zone_name, _grips.get_base_length(hand, zone_name)]
			slider.drag_started.connect(_push_undo)
			slider.drag_ended.connect(func(_c: bool) -> void:
				_sync_weapon_panel()
				_pose_edited())
			_stretch_sliders[[hand, zone_name]] = [slider, slider.get_parent().get_child(slider.get_index() + 1)]


func _sync_weapon_panel() -> void:
	if _grips == null:
		return
	for k: Array in _stretch_sliders:
		var length: float = _grips.get_length(k[0], k[1])
		(_stretch_sliders[k][0] as HSlider).set_value_no_signal(length)
		(_stretch_sliders[k][1] as Label).text = "%.2f m" % length
	for hand: StringName in _weapon_sliders:
		var controls: Array = _weapon_sliders[hand]
		# A stretched handle has a longer grip zone (#94).
		var zone: Vector2 = _grips.get_zone(hand)
		for slider: HSlider in [controls[0], controls[2]]:
			slider.min_value = zone.x
			slider.max_value = zone.y
		(controls[0] as HSlider).set_value_no_signal(_grips.get_slide(hand))
		(controls[1] as BaseButton).set_pressed_no_signal(_grips.is_supported(hand))
		(controls[2] as HSlider).set_value_no_signal(_grips.get_support(hand))
		(controls[2] as HSlider).editable = _grips.is_supported(hand)


## Axis for a reverse grip, in the grip frame: across the handle and the forearm.
func _reverse_axis(hand: StringName) -> Vector3:
	var skeleton: Skeleton3D = _rig.skeleton
	var forearm: Vector3 = skeleton.get_bone_rest(skeleton.find_bone(hand)).origin.normalized()
	var axis: Vector3 = _grips.get_handle_axis(hand).cross(forearm)
	return axis.normalized() if axis.length() > 1e-4 else Vector3.RIGHT


# --- Timeline (#14) -------------------------------------------------------------------------------

const MARKER_KINDS: PackedStringArray = ["in", "out", "apex", "air_cut", "return", "loop", "cancel"]


func _build_timeline(parent: Control) -> void:
	var st: SFUiStyle = SFUiKit.style
	_timeline = SFTimeline.new()
	var bar_panel := PanelContainer.new()
	bar_panel.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(st.panel, 0, SIDE_BOTTOM))
	parent.add_child(bar_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override(&"margin_left", SFUiKit.px(12))
	margin.add_theme_constant_override(&"margin_right", SFUiKit.px(12))
	margin.custom_minimum_size.y = SFUiKit.px(st.timeline_bar_height)
	bar_panel.add_child(margin)
	var bar := HBoxContainer.new()
	bar.name = "TimelineBar"
	bar.add_theme_constant_override(&"separation", SFUiKit.px(6))
	margin.add_child(bar)
	bar.add_child(SFUiKit.icon_button(&"first", "First frame (Home).", func() -> void: set_frame(0)))
	bar.add_child(SFUiKit.icon_button(&"pk", "Previous key (Shift+Left).", func() -> void: _jump_key(-1)))
	bar.add_child(SFUiKit.icon_button(&"prev", "Previous frame (Left).", func() -> void: set_frame(_timeline.frame - 1)))
	_play_button = SFUiKit.icon_button(&"play", "Play the clip on its holds (Space).", toggle_play)
	_play_button.theme_type_variation = &"SFAccentButton"
	bar.add_child(_play_button)
	bar.add_child(SFUiKit.icon_button(&"next", "Next frame (Right).", func() -> void: set_frame(_timeline.frame + 1)))
	bar.add_child(SFUiKit.icon_button(&"nk", "Next key (Shift+Right).", func() -> void: _jump_key(1)))
	bar.add_child(SFUiKit.icon_button(&"last", "Last frame (End).", func() -> void: set_frame(maxi(SFClipTiming.get_length_frames(_clip) - 1, 0))))
	bar.add_child(_build_playback_options())
	var readout := HBoxContainer.new()
	readout.add_theme_constant_override(&"separation", SFUiKit.px(6))
	readout.custom_minimum_size.x = SFUiKit.px(200)
	bar.add_child(readout)
	_frame_label = SFUiKit.label("0", &"SFBigLabel")
	_frame_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	readout.add_child(_frame_label)
	_frame_info = SFUiKit.label("", &"SFDimLabel")
	_frame_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	readout.add_child(_frame_info)
	bar.add_child(SFUiKit.separator())

	var key_row := HBoxContainer.new()
	key_row.add_theme_constant_override(&"separation", 1)
	bar.add_child(key_row)
	var key: Button = SFUiKit.button("Key", &"key", "Keep the current pose as a key on this frame (K). Editing the pose on a key updates it.", set_key.bind(SFKey.Kind.KEY), &"SFAccentButton")
	key_row.add_child(key)
	_key_menu = SFUiKit.menu_button("", &"down", "More: breakdown, delete key")
	_key_menu.theme_type_variation = &"SFAccentButton"
	var key_popup: PopupMenu = _key_menu.get_popup()
	key_popup.add_icon_item(SFIcons.get_icon(&"key", _timeline.breakdown_colour, SFUiKit.px(14)), "Breakdown", 0)
	key_popup.set_item_tooltip(0, "Keep the current pose as a breakdown: an extra pose that shapes the arc between keys.")
	key_popup.add_icon_item(SFUiKit.icon(&"trash", 14), "Delete key", 1)
	key_popup.set_item_tooltip(1, "Remove the key on this frame (Delete). Events bound to it are reported, not dropped.")
	key_popup.id_pressed.connect(func(id: int) -> void:
		if id == 0:
			set_key(SFKey.Kind.BREAKDOWN)
		else:
			delete_key())
	key_row.add_child(_key_menu)

	_hold_list = OptionButton.new()
	for n in range(1, MAX_HOLD + 1):
		_hold_list.add_icon_item(SFUiKit.icon(&"hold"), "Hold %ds" % n, n)
	_hold_list.tooltip_text = "From this key on, a new drawing every N frames (1s, 2s, 3s…)."
	_hold_list.focus_mode = Control.FOCUS_NONE
	_hold_list.item_selected.connect(func(i: int) -> void: set_hold(_hold_list.get_item_id(i)))
	bar.add_child(_hold_list)

	var marker: MenuButton = SFUiKit.menu_button("", &"flag", "Put a phase marker on this frame (the same one again removes it).")
	for i in MARKER_KINDS.size():
		marker.get_popup().add_item(MARKER_KINDS[i], i)
	marker.get_popup().id_pressed.connect(func(id: int) -> void: add_marker(StringName(MARKER_KINDS[id])))
	bar.add_child(marker)

	var frames: MenuButton = SFUiKit.menu_button("", &"frames", "Insert or remove a frame at the playhead.")
	frames.get_popup().add_item("Insert frame here", 0)
	frames.get_popup().set_item_tooltip(0, "Everything after moves one frame later.")
	frames.get_popup().add_item("Remove frame here", 1)
	frames.get_popup().set_item_tooltip(1, "Everything after moves one frame earlier.")
	frames.get_popup().id_pressed.connect(func(id: int) -> void: shift_frames(1 if id == 0 else -1))
	bar.add_child(frames)
	bar.add_child(_build_onion_control())
	bar.add_child(_build_compare_control())

	bar.add_child(SFUiKit.spacer())
	bar.add_child(_icon_rect(&"search", st.text_dim))
	_zoom_slider = HSlider.new()
	_zoom_slider.custom_minimum_size.x = SFUiKit.px(120)
	_zoom_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zoom_slider.tooltip_text = "Timeline zoom (Ctrl + wheel over the timeline does the same)."
	bar.add_child(_zoom_slider)
	var gear: Button = SFUiKit.icon_button(&"gear", "Clip settings: drawings per second, show holds.", _open_clip_settings)
	bar.add_child(gear)
	SFUiKit.center_row(bar)
	SFUiKit.center_row(key_row)
	_build_clip_settings()

	var scroll: ScrollContainer = SFUiKit.vscroll()
	scroll.name = "TimelineScroll"
	_timeline_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	_timeline.name = "Timeline"
	_timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline.background_colour = st.panel
	_timeline.lane_colour = st.panel_raised
	_timeline.label_width = SFUiKit.px(150)
	_timeline.lane_height = SFUiKit.px(26)
	_timeline.ruler_height = SFUiKit.px(30)
	_timeline.chart_height = SFUiKit.px(36)
	_timeline.frame_changed.connect(_on_timeline_frame)
	_timeline.key_moved.connect(func(_id: int, _f: int) -> void: _clip_changed())
	_timeline.event_types = _events_panel.types.as_dictionary()
	_timeline.event_selected.connect(_on_timeline_event_selected)
	_timeline.event_changed.connect(func(_e: SFEvent) -> void: _clip_changed())
	_timeline.zoom_changed.connect(func(w: float) -> void: _zoom_slider.set_value_no_signal(w))
	_timeline.gui_input.connect(func(e: InputEvent) -> void:
		var k := e as InputEventKey
		if k != null and _on_timeline_key(k):
			_timeline.accept_event())
	scroll.add_child(_timeline)
	_zoom_slider.min_value = _timeline.min_frame_width
	_zoom_slider.max_value = _timeline.max_frame_width
	_zoom_slider.step = 0.5
	_zoom_slider.value = _timeline.get_frame_width()
	_zoom_slider.value_changed.connect(func(w: float) -> void: _timeline.set_frame_width(w))


## The clip settings pop-up under the gear: drawings per second and stepped holds.
func _build_clip_settings() -> void:
	_clip_settings = PopupPanel.new()
	_clip_settings.name = "ClipSettings"
	add_child(_clip_settings)
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, SFUiKit.px(10))
	_clip_settings.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = 2
	margin.add_child(grid)
	grid.add_child(SFUiKit.label("Drawings per second", &"SFDimLabel"))
	_rate_spin = SpinBox.new()
	_rate_spin.min_value = 1
	_rate_spin.max_value = 60
	_rate_spin.value = SFAnimation.DEFAULT_AUTHORING_RATE
	_rate_spin.tooltip_text = "Authoring rate of this clip. The game always runs at 60 ticks/s."
	_rate_spin.value_changed.connect(func(v: float) -> void:
		if _clip != null and _clip.authoring_rate != roundi(v):
			_clip.authoring_rate = roundi(v)
			_clip_changed())
	grid.add_child(_rate_spin)
	grid.add_child(SFUiKit.label("Show holds", &"SFDimLabel"))
	_stepped_box = CheckBox.new()
	_stepped_box.button_pressed = true
	_stepped_box.tooltip_text = "Show held drawings (stepped, as in the game). Off: smooth motion between keys."
	_stepped_box.toggled.connect(func(_on: bool) -> void: _show_frame())
	grid.add_child(_stepped_box)


func _open_clip_settings() -> void:
	var at: Vector2 = get_screen_position() + Vector2(size.x - SFUiKit.px(280), _timeline.get_global_rect().position.y - global_position.y - SFUiKit.px(10))
	_clip_settings.popup(Rect2i(Vector2i(at), Vector2i(SFUiKit.px(260), 0)))


func get_timeline() -> SFTimeline:
	return _timeline


func get_clip() -> SFAnimation:
	return _clip


## Starts an empty clip at the authoring rate from [constant SFAnimation.DEFAULT_AUTHORING_RATE].
func new_clip() -> void:
	var clip := SFAnimation.new()
	clip.id = &"untitled"
	clip.character = get_character_id() if _character_list != null else &""
	_clip_path = ""
	set_clip(clip)
	if _library != null:
		_library.set_selected("")


## Edits [param clip] on the timeline; the stage shows its first frame.
func set_clip(clip: SFAnimation) -> void:
	stop()
	# Undo belongs to the clip it was made in: its frames mean nothing in another clip (#111).
	_undo.clear()
	_redo.clear()
	_stage_attach_off.clear()
	_clip = clip
	if _rig != null:
		_rig.contacts = clip.contacts
	_timeline.animation = clip
	_timeline.selected_event = null
	_events_panel.set_animation(clip)
	_rate_spin.set_value_no_signal(clip.authoring_rate)
	_timeline.frame = 0
	if not clip.character.is_empty():
		_select_character(clip.character)
	_update_clip_label()
	detect_flights()
	_show_frame()
	_clip_changed()


## Moves the playhead; the stage shows the clip's pose there (if the clip has keys).
func set_frame(f: int) -> void:
	_shown_tick = -1
	_timeline.frame = maxi(f, 0)
	_show_frame()


func _on_timeline_frame(_f: int) -> void:
	_shown_tick = -1
	_show_frame()


func _show_frame() -> void:
	if _clip == null:
		return
	if _transitions_active:
		_show_transition_frame()
		return
	var key: SFKey = _clip.key_at(_timeline.frame)
	if _rig != null and not _clip.keys.is_empty():
		var seg: Dictionary = SFClipTiming.get_segment(_clip, _timeline.frame)
		_step_plan = SFFootStep.plan(seg[&"a"], seg[&"b"], _clip.authoring_rate, _feet_of(), step_settings)
		var pose: SFPose = SFClipTiming.sample(_clip, _sample_frame(), _stepped_box.button_pressed, _rig.skeleton, _flight_point(), _gravity(), _feet_of(), step_settings)
		_update_flight()
		_update_onion()
		_update_compare_figure()
		var physical: SFPose = _with_physics(pose)
		_physics_shown = physical != pose
		if physical != null:
			_apply(physical)
			_sync_pins()
		_update_compare_diff()
		_apply_exaggeration()
	_timeline.selected_key = key.id if key != null else SFTimeline.NO_KEY
	_sync_hold()
	_sync_inbetween_panel()
	_sync_physics_card()
	_sync_ragdoll_card()
	_update_frame_label()
	_redraw()


## The hold list shows the hold of the key on the playhead, or of the key before it.
func _sync_hold() -> void:
	var key: SFKey = SFClipTiming.get_segment(_clip, _timeline.frame)[&"a"] if _clip != null else null
	var hold: int = clampi(key.hold if key != null else 1, 1, MAX_HOLD)
	_hold_list.select(_hold_list.get_item_index(hold))


func _update_frame_label() -> void:
	var f: int = _timeline.frame
	var length: int = SFClipTiming.get_length_frames(_clip)
	var tick: int = shown_tick()
	var key: SFKey = _clip.key_at(f)
	var where: String = "key" if key != null and key.kind == SFKey.Kind.KEY else ("breakdown" if key != null else "between keys")
	_frame_label.text = str(f)
	_frame_info.text = "/ %d  ·  tick %d  ·  %s" % [length, tick, where]
	_update_selection_label()


## Keeps the current pose as a key (or breakdown) on the playhead's frame; replaces the pose of a
## key already there.
func set_key(kind: SFKey.Kind = SFKey.Kind.KEY) -> SFKey:
	if _rig == null or _clip == null:
		return null
	if _transitions_active:
		_status.text = "The stage shows the transitions tester. Open another tab to key the clip."
		return null
	_show_keys_only()  # a key holds the keyed pose, never the physics on top (#21)
	var key: SFKey = _clip.key_at(_timeline.frame)
	if key == null:
		key = SFKey.new()
		key.frame = _timeline.frame
		var before: Dictionary = SFClipTiming.get_segment(_clip, _timeline.frame)
		key.hold = (before[&"a"] as SFKey).hold if before[&"a"] != null else 1
		_clip.add_key(key)
	key.kind = kind
	if key.pose == null:
		key.attach_off = _stage_attach_off.duplicate()
	key.pose = _capture()
	key.pose_lost = false
	_measure_airborne(key)
	_timeline.selected_key = key.id
	_sync_hold()
	_sync_inbetween_panel()
	_clip_changed()
	return key


func delete_key() -> void:
	var key: SFKey = _clip.key_at(_timeline.frame) if _clip != null else null
	if key == null:
		return
	var bound: bool = _clip.get_bound_key_ids().has(key.id)
	_clip.remove_key(key.id)
	_clip_changed()
	_show_frame()
	if bound:
		_status.text = "Removed a key that events were bound to: bind them to another key (see the Events lanes)."


## Hold of the key on the playhead, or of the key before it when between keys.
func set_hold(frames: int) -> void:
	if _clip == null:
		return
	var key: SFKey = SFClipTiming.get_segment(_clip, _timeline.frame)[&"a"]
	if key == null or key.hold == frames:
		return
	key.hold = clampi(frames, 1, MAX_HOLD)
	_sync_hold()
	_clip_changed()
	_show_frame()


## Inserts ([param count] > 0) or removes frames at the playhead.
func shift_frames(count: int) -> void:
	if _clip == null:
		return
	var at: int = _timeline.frame + (1 if count < 0 and _clip.key_at(_timeline.frame) != null else 0)
	if not _clip.shift_frames(at, count):
		_status.text = "Can't remove a frame that holds a key; delete the key first."
		return
	_clip_changed()
	_show_frame()


## Puts a phase marker of [param kind] on the playhead's frame; the same marker there again removes it.
func add_marker(kind: StringName = &"in") -> void:
	if _clip == null:
		return
	for marker in _clip.markers:
		if marker != null and marker.kind == kind and marker.frame == _timeline.frame:
			_clip.markers.erase(marker)
			_clip_changed()
			return
	var m := SFMarker.new()
	m.kind = kind
	m.frame = _timeline.frame
	_clip.markers.append(m)
	_clip_changed()


func _jump_key(direction: int) -> void:
	if _clip == null:
		return
	var target: int = -1
	for key in _clip.keys:
		if key == null:
			continue
		if direction > 0 and key.frame > _timeline.frame:
			target = key.frame
			break
		if direction < 0 and key.frame < _timeline.frame:
			target = key.frame
	if target >= 0:
		set_frame(target)


## Space, arrows, Home, K, Delete. Returns true when the key was used.
func _on_timeline_key(key: InputEventKey) -> bool:
	if not key.pressed or key.ctrl_pressed:
		return false
	if key.alt_pressed and (key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT):
		step_tick(-1 if key.keycode == KEY_LEFT else 1)
		get_viewport().set_input_as_handled()
		return true
	match key.keycode:
		KEY_SPACE:
			toggle_play()
		KEY_LEFT:
			if key.shift_pressed:
				_jump_key(-1)
			else:
				set_frame(_timeline.frame - 1)
		KEY_RIGHT:
			if key.shift_pressed:
				_jump_key(1)
			else:
				set_frame(_timeline.frame + 1)
		KEY_HOME:
			set_frame(0)
		KEY_END:
			set_frame(maxi(SFClipTiming.get_length_frames(_clip) - 1, 0))
		KEY_K:
			set_key()
		KEY_DELETE:
			delete_key()
		_:
			return false
	get_viewport().set_input_as_handled()
	return true


func toggle_play() -> void:
	if _playing:
		stop()
	else:
		play()


func play() -> void:
	if _clip == null or SFClipTiming.get_length_frames(_clip) <= 0:
		return
	_playing = true
	_clock.reset()
	var span: Vector2i = _loop_frames()
	_play_start_frame = _timeline.frame if _timeline.frame >= span.x and _timeline.frame <= span.y else span.x
	_play_button.icon = SFUiKit.icon(&"pause")
	_play_button.tooltip_text = "Pause (Space)."


func stop() -> void:
	_playing = false
	if _play_button != null:
		_play_button.icon = SFUiKit.icon(&"play")
		_play_button.tooltip_text = "Play the clip on its holds (Space)."


func is_playing() -> bool:
	return _playing


func _process(delta: float) -> void:
	_process_fly(delta)
	if _playing:
		_clock.advance_seconds(delta * _play_speed)
		_show_tick(playback_tick(_clock.tick_index))
	if _analysis_dirty and not _playing:
		_analysis_wait -= delta
		if _analysis_wait <= 0.0:
			analyse_motion()


## The pose changed by hand: on a key, the key takes the new pose.
func _pose_edited() -> void:
	if _clip == null or _rig == null or _transitions_active:
		return
	_attach_contacts()
	var key: SFKey = _clip.key_at(_timeline.frame)
	if key != null:
		key.pose = _capture()
		key.pose_lost = false
		_measure_airborne(key)
		_clip_changed()
	elif not _clip.keys.is_empty():
		_status.text = "Between keys: press Key (K) to keep this pose, or it is lost when the playhead moves."


# --- Physics layer (#21) -------------------------------------------------------------------------

## [param pose] (the keyed pose on the playhead) with the clip's physics layer mixed in; the same
## object when the layer is off there.
func _with_physics(pose: SFPose) -> SFPose:
	var ragdoll: SFPose = _ragdoll_pose()
	if ragdoll != null:
		return ragdoll
	if pose == null or _clip == null or _clip.physics == null or not _clip.physics.has_work():
		return pose
	if _physics_dirty or _physics_pass == null or _physics_pass.layer != _clip.physics:
		run_physics()
	var f: float = _sample_frame()
	var at: float = float(SFClipTiming.get_drawn_frame(_clip, floori(f))) if _stepped_box.button_pressed else f
	return _physics_pass.apply(pose, at)


## Simulates the physics layer over the whole clip again (after a change). The rig is left in some
## pose of the clip: show a frame after.
func run_physics() -> void:
	_physics_dirty = false
	if _clip == null or _clip.physics == null or _rig == null:
		_physics_pass = null
		return
	var point_of: Callable = _flight_point()
	var feet_of: Callable = _feet_of()
	var sample := func(frame: float) -> SFPose:
		return SFClipTiming.sample(_clip, frame, false, _rig.skeleton, point_of, _gravity(), feet_of, step_settings)
	_physics_pass = SFPhysicsRunner.run(_clip, _rig, _grips, _statics, sample, settings.surface_depth)


## When the figure shows the physics layer, puts the keyed pose back (edits and Key work on keys).
func _show_keys_only() -> void:
	if not _physics_shown or _rig == null or _clip == null:
		return
	_physics_shown = false
	var pose: SFPose = SFClipTiming.sample(_clip, _sample_frame(), _stepped_box.button_pressed, _rig.skeleton, _flight_point(), _gravity(), _feet_of(), step_settings)
	if pose != null:
		_apply(pose)
		_sync_pins()


## The clip's physics layer, made when first needed.
func _physics_layer() -> SFPhysicsLayer:
	if _clip.physics == null:
		_clip.physics = SFPhysicsLayer.new()
	return _clip.physics


## Sets the blend of the physics layer on the playhead's frame (a point on the blend curve).
func set_physics_blend(value: float) -> void:
	if _clip == null:
		return
	_physics_layer().set_point(_timeline.frame, value)
	_clip_changed()
	_show_frame()


func remove_physics_point() -> void:
	if _clip == null or _clip.physics == null:
		return
	if _clip.physics.remove_point(_timeline.frame):
		_clip_changed()
		_show_frame()


func set_physics_part(part: StringName, share: float, frequency: float, damping: float) -> void:
	if _clip == null:
		return
	_physics_layer().set_part(part, share, frequency, damping)
	_clip_changed()
	_show_frame()


func _sync_physics_card() -> void:
	if _physics_card != null and _physics_card.is_node_ready() and _clip != null:
		if not _assist_suggestion.is_empty() and _assist_suggestion[&"frame"] != _timeline.frame:
			_clear_assist_suggestion()
		_physics_card.show_layer(_clip.physics, _timeline.frame)
		var kept: SFBalanceAssist = _clip.physics.assist_at(_timeline.frame) if _clip.physics != null else null
		_physics_card.show_assist(not _assist_suggestion.is_empty(), _assist_note(), kept)
		var autos: int = 0
		if _clip.physics != null:
			for a in _clip.physics.assists:
				if a != null and a.auto:
					autos += 1
		_physics_card.show_stabilise(autos, _stabilise_note, step_marker_at(_timeline.frame) != null)
		_physics_card.show_cheat(_clip.physics.cheat_at(_timeline.frame) if _clip.physics != null else Vector2(-1, -1))


## How much a weapon's swing pulls the trunk the other way (#53).
func set_weapon_pull(value: float) -> void:
	if _clip == null:
		return
	_physics_layer().weapon_pull = clampf(value, 0.0, 2.0)
	_clip_changed()
	_show_frame()


## Whether the floor stops the weapon, and how much it bounces (#53).
func set_weapon_floor(on: bool, bounce: float) -> void:
	if _clip == null:
		return
	var layer: SFPhysicsLayer = _physics_layer()
	layer.weapon_hits_floor = on
	layer.blade_bounce = clampf(bounce, 0.0, 1.0)
	_clip_changed()
	_show_frame()


## Whether the wrist's and elbow's strength limits how fast the weapon turns (#53).
func set_weapon_strength_limit(on: bool) -> void:
	if _clip == null:
		return
	_physics_layer().weapon_strength_limit = on
	_clip_changed()
	_show_frame()


## Allows going over strength between the keys around the playhead ("anime cheat", #53). Returns the
## range (start, end) in frames.
func add_strength_cheat() -> Vector2:
	if _clip == null or _clip.keys.is_empty():
		return Vector2(-1, -1)
	var seg: Dictionary = SFClipTiming.get_segment(_clip, _timeline.frame)
	var a: SFKey = seg[&"a"]
	var b: SFKey = seg[&"b"]
	var start: int = a.frame if a != null else 0
	var end: int = b.frame if b != null else SFClipTiming.get_length_frames(_clip)
	_physics_layer().add_cheat(start, end)
	_clip_changed()
	_show_frame()
	return _clip.physics.cheat_at(_timeline.frame)


## Checks strength around the playhead again.
func remove_strength_cheat() -> void:
	if _clip == null or _clip.physics == null or not _clip.physics.remove_cheat(_timeline.frame):
		return
	_clip_changed()
	_show_frame()


# --- Balance assist (#20) ------------------------------------------------------------------------

## Works out a balanced version of the keyed pose on the playhead (docs/PHYSICS.md §5) and shows it
## as a ghost. Nothing changes until [method apply_balance_assist]. Returns the statics' result.
func suggest_balance() -> Dictionary:
	if _rig == null or _statics == null or _clip == null:
		return {}
	_clear_assist_suggestion()
	var keyed: SFPose = SFClipTiming.sample(_clip, _sample_frame(), _stepped_box.button_pressed, _rig.skeleton, _flight_point(), _gravity(), _feet_of(), step_settings) if not _clip.keys.is_empty() else _capture()
	if keyed == null:
		return {}
	_apply(keyed)
	var holds: Dictionary = _statics.get_grounded_ankles()
	var result: Dictionary = _statics.suggest_balance()
	var suggested: SFPose = _capture()
	_assist_lines = _figure_lines()
	for foot: StringName in result.get(&"released", []):
		holds.erase(foot)
	_assist_suggestion = {&"frame": _timeline.frame, &"keyed": keyed, &"suggested": suggested, &"result": result, &"holds": holds}
	_show_frame()
	_status.text = _assist_note()
	return result


## Automatic stabilisation, first version (#54, docs/PHYSICS.md §4): looks at every frame of the
## clip; where the figure stands on the ground, moves slower than
## [member SFPosingSettings.stabilise_speed] and its centre of mass is outside the feet, the balance
## assist's correction is kept in the physics layer (every [member SFPosingSettings.stabilise_spacing]
## frames, blending into each other). Hand-made corrections stay; earlier automatic ones are
## replaced. Frames it can't balance without moving a foot come back as step proposals. Returns
## {&"corrected": [frames], &"steps": [frames still unbalanced]}.
func stabilise_clip() -> Dictionary:
	var out: Dictionary = {&"corrected": [] as Array[int], &"steps": [] as Array[int], &"second_hand": [] as Array[int]}
	if _rig == null or _statics == null or _clip == null or _clip.keys.is_empty():
		return out
	_clear_assist_suggestion()
	var kept: SFPose = _capture()
	var layer: SFPhysicsLayer = _physics_layer()
	var manual: Array[SFBalanceAssist] = []
	for a in layer.assists:
		if a != null and not a.auto:
			manual.append(a)
	layer.assists = manual
	var length: int = SFClipTiming.get_length_frames(_clip)
	var poses: Array[SFPose] = []
	var coms := PackedVector3Array()
	var needs: Array[bool] = []
	var tolerance: float = settings.balance_tolerance
	for f in length + 1:
		var pose: SFPose = SFClipTiming.sample(_clip, float(f), false, _rig.skeleton, _flight_point(), _gravity(), _feet_of(), step_settings)
		poses.append(pose)
		_apply(pose)
		coms.append(_statics.get_com())
		needs.append(not _statics.get_grounded_feet().is_empty() and (_statics.get_balance_margin() < -tolerance or _statics.get_over_effort() > 0.0))
	var spacing: int = maxi(settings.stabilise_spacing, 1)
	var limit: float = settings.stabilise_speed
	var fps: float = float(_clip.authoring_rate)
	var wanted: Array[int] = []
	for f in length + 1:
		if not needs[f]:
			continue
		var a: int = maxi(f - 1, 0)
		var b: int = mini(f + 1, length)
		var v: Vector3 = (coms[b] - coms[a]) * fps / float(maxi(b - a, 1))
		v.y = 0.0
		if v.length() <= limit:
			wanted.append(f)
	# Moving frames (#54): the capture point, where the centre of mass would come to rest if a foot
	# were put there now (com + speed × √(height / g)). Outside the feet = a fall in progress: a step.
	var spots: Dictionary = {}
	var falling: Array[int] = []
	var g: float = _statics.tuning.get_gravity()
	for f in length + 1:
		var a: int = maxi(f - 1, 0)
		var b: int = mini(f + 1, length)
		var v: Vector3 = (coms[b] - coms[a]) * fps / float(maxi(b - a, 1))
		v.y = 0.0
		if v.length() <= limit:
			continue
		_apply(poses[f])
		if _statics.get_grounded_feet().is_empty():
			continue
		var cp: Vector3 = coms[f] + v * sqrt(maxf(coms[f].y, 0.01) / maxf(g, 0.01))
		cp.y = 0.0
		if _statics.get_support_margin(Vector2(cp.x, cp.z)) < -settings.capture_tolerance:
			falling.append(f)
			spots[f] = cp
	# One correction every `spacing` frames over each stretch, always on its first and last frame.
	# A hand-made correction on a frame counts as one of them.
	var chosen: Array[int] = []
	var last_at: int = -1000000
	for i in wanted.size():
		var f: int = wanted[i]
		var first: bool = i == 0 or wanted[i - 1] != f - 1
		var last: bool = i == wanted.size() - 1 or wanted[i + 1] != f + 1
		if layer.assist_at(f) != null:
			last_at = f
		elif first or last or f - last_at >= spacing:
			chosen.append(f)
			last_at = f
	for f in chosen:
		_apply(poses[f])
		var holds: Dictionary = _statics.get_grounded_ankles()
		var result: Dictionary = _statics.suggest_balance()
		var suggested: SFPose = _capture()
		var assist := SFBalanceAssist.new()
		assist.frame = f
		assist.auto = true
		assist.fade = maxi(spacing - 1, 0)
		assist.root_offset = suggested.root.origin - poses[f].root.origin
		for bone: StringName in suggested.bone_rotations:
			var from: Quaternion = poses[f].bone_rotations.get(bone, Quaternion.IDENTITY)
			var turn: Quaternion = (from.inverse() * suggested.bone_rotations[bone]).normalized()
			if turn.get_angle() > 1e-4:
				assist.rotations[bone] = turn
		var released: Array = result.get(&"released", [])
		assist.released.assign(released)
		for foot: StringName in released:
			holds.erase(foot)
		assist.holds.assign(holds)
		layer.assists.append(assist)
		(out[&"corrected"] as Array[int]).append(f)
		if not result.get(&"balanced", false):
			(out[&"steps"] as Array[int]).append(f)
		if float(result.get(&"max_effort", 0.0)) > settings.assist_effort_limit and _second_hand_free():
			(out[&"second_hand"] as Array[int]).append(f)
	# Static frames that can't be balanced step under the centre of mass.
	for f: int in out[&"steps"]:
		spots[f] = Vector3(coms[f].x, 0.0, coms[f].z)
	var all_steps: Array[int] = []
	all_steps.assign(out[&"steps"])
	for f in falling:
		if not all_steps.has(f):
			all_steps.append(f)
	all_steps.sort()
	out[&"steps"] = all_steps
	out[&"falling"] = falling
	_mark_steps(all_steps, poses, spacing, spots)
	_apply(kept)
	_stabilise_note = _stabilise_text(out, wanted.size())
	layer.emit_changed()
	_clip_changed()
	_show_frame()
	return out


## Step proposals as markers on the timeline (#54): one range per stretch of [param frames] (gaps up
## to [param spacing]), named after the foot that should step: the one farther from the centre of
## mass, which carries less weight and can move towards it. The marker's position is where the
## foot should land ([param spots]: frame → ground point, else under the centre of mass). Earlier
## step markers are replaced.
func _mark_steps(frames: Array, poses: Array[SFPose], spacing: int, spots: Dictionary = {}) -> void:
	var kept: Array[SFMarker] = []
	for m in _clip.markers:
		if m != null and not STEP_MARKERS.has(m.kind):
			kept.append(m)
	_clip.markers = kept
	var i: int = 0
	while i < frames.size():
		var j: int = i
		while j + 1 < frames.size() and int(frames[j + 1]) - int(frames[j]) <= spacing:
			j += 1
		var first: int = frames[i]
		_apply(poses[first])
		var com: Vector3 = _statics.get_com()
		var ankles: Dictionary = _statics.get_grounded_ankles()
		var foot: StringName = &"LeftFoot"
		if ankles.size() == 1:
			# On one foot: the other one comes down.
			foot = &"RightFoot" if ankles.has(&"LeftFoot") else &"LeftFoot"
		else:
			var far: float = -1.0
			for a: StringName in ankles:
				var d: float = Vector2(ankles[a].x - com.x, ankles[a].z - com.z).length()
				if d > far:
					far = d
					foot = a
		var marker := SFMarker.new()
		marker.kind = STEP_MARKERS[0] if foot == &"LeftFoot" else STEP_MARKERS[1]
		marker.frame = first
		marker.end_frame = int(frames[j]) if j > i else -1
		marker.position = spots.get(first, Vector3(com.x, 0.0, com.z))
		_clip.markers.append(marker)
		i = j + 1


func _stabilise_text(result: Dictionary, unbalanced: int) -> String:
	var corrected: Array = result[&"corrected"]
	var steps: Array = result[&"steps"]
	if unbalanced == 0:
		return "Every standing frame is balanced: nothing to correct."
	var text: String = "%d standing frames were off balance; %d corrections kept." % [unbalanced, corrected.size()]
	if not steps.is_empty():
		text += " A step is proposed (marked on the timeline) around frame %s: no balanced pose there without moving a foot." % ", ".join(PackedStringArray(steps.map(func(f: int) -> String: return str(f))))
	var hands: Array = result.get(&"second_hand", [])
	if not hands.is_empty():
		text += " The weapon is still too heavy for one arm around frame %s: put the second hand on the grip there." % ", ".join(PackedStringArray(hands.map(func(f: int) -> String: return str(f))))
	return text


## A hand is free to join the weapon's grip: a one-handed hold of a weapon with a grip zone.
func _second_hand_free() -> bool:
	if _grips == null:
		return false
	for hand: StringName in _grips.get_hands():
		var other: StringName = SFGripRig.OTHER_HAND.get(hand, &"")
		if other != &"" and not _statics.weapon_mass.has(other) and not _grips.is_supported(hand):
			return true
	return false


## The step proposal marker around the playhead (#54), or null.
func step_marker_at(frame: int) -> SFMarker:
	if _clip == null:
		return null
	for m in _clip.markers:
		if m != null and STEP_MARKERS.has(m.kind):
			var end: int = m.end_frame if m.end_frame >= 0 else m.frame
			if frame >= m.frame and frame <= end + settings.step_key_frames:
				return m
	return null


## Keys the proposed step around the playhead (#54): on the marker's first frame the pose as it
## is; [member SFPosingSettings.step_key_frames] later (or at the marker's end) the stepping foot on
## the marker's spot, the other foot where it stands and the hips over the new stance. The step's
## lift and arc come from the step inbetweens (#102). Removes the marker; returns the new key.
func key_step() -> SFKey:
	var m: SFMarker = step_marker_at(_timeline.frame)
	if m == null or _rig == null or _statics == null:
		return null
	var foot: StringName = &"LeftFoot" if m.kind == STEP_MARKERS[0] else &"RightFoot"
	var other: StringName = &"RightFoot" if foot == &"LeftFoot" else &"LeftFoot"
	var land: int = maxi(m.end_frame, m.frame + settings.step_key_frames)
	var spot: Vector3 = m.position
	_show_keys_only()
	set_frame(m.frame)
	if _clip.key_at(m.frame) == null:
		set_key()
	set_frame(land)
	_edit(func() -> void:
		# Both feet pinned: the standing one where it is, the stepping one on the spot; the hips go
		# half way and a little lower (the step's stance), the legs reach the pins.
		_rig.pin(other)
		_rig.pin(foot)
		var t: Transform3D = _rig._pins[foot]
		var from: Vector3 = t.origin
		t.origin = Vector3(spot.x, from.y, spot.z)
		_rig._pins[foot] = t
		var half: Vector3 = (t.origin - from) * 0.5
		half.y = -settings.step_sink
		_rig.move_figure(half)
		_rig.solve_pins()
		var shift: Dictionary = _statics.balance_shift(settings.assist_margin)
		if not shift.is_empty():
			_rig.move_figure(shift[&"shift"]))
	var key: SFKey = set_key()
	_clip.markers.erase(m)
	_stabilise_note = "Step keyed: %s lands on frame %d." % [String(foot).capitalize(), land]
	_clip_changed()
	_show_frame()
	return key


## Removes the corrections and step markers Stabilise clip made; hand-made corrections stay.
func clear_stabilise() -> void:
	if _clip == null or _clip.physics == null:
		return
	var kept: Array[SFBalanceAssist] = []
	for a in _clip.physics.assists:
		if a != null and not a.auto:
			kept.append(a)
	var markers: Array[SFMarker] = []
	for m in _clip.markers:
		if m != null and not STEP_MARKERS.has(m.kind):
			markers.append(m)
	if kept.size() == _clip.physics.assists.size() and markers.size() == _clip.markers.size():
		return
	_clip.physics.assists = kept
	_clip.markers = markers
	_stabilise_note = ""
	_clip_changed()
	_show_frame()


## Keeps the suggestion as a correction in the physics layer on this frame (the keys stay).
func apply_balance_assist() -> SFBalanceAssist:
	if _assist_suggestion.is_empty() or _clip == null:
		return null
	var keyed: SFPose = _assist_suggestion[&"keyed"]
	var suggested: SFPose = _assist_suggestion[&"suggested"]
	var assist := SFBalanceAssist.new()
	assist.frame = _assist_suggestion[&"frame"]
	assist.root_offset = suggested.root.origin - keyed.root.origin
	for bone: StringName in suggested.bone_rotations:
		var a: Quaternion = keyed.bone_rotations.get(bone, Quaternion.IDENTITY)
		var turn: Quaternion = (a.inverse() * suggested.bone_rotations[bone]).normalized()
		if turn.get_angle() > 1e-4:
			assist.rotations[bone] = turn
	assist.released.assign(_assist_suggestion[&"result"].get(&"released", []))
	var holds: Dictionary = _assist_suggestion[&"holds"]
	for foot: StringName in holds:
		assist.holds[foot] = holds[foot]
	_physics_layer().set_assist(assist)
	_clear_assist_suggestion()
	_clip_changed()
	_show_frame()
	return assist


func remove_balance_assist() -> void:
	var kept: SFBalanceAssist = _clip.physics.assist_at(_timeline.frame) if _clip != null and _clip.physics != null else null
	if kept == null:
		return
	_clip.physics.assists.erase(kept)
	_clip_changed()
	_show_frame()


func set_balance_assist_amount(value: float) -> void:
	var kept: SFBalanceAssist = _clip.physics.assist_at(_timeline.frame) if _clip != null and _clip.physics != null else null
	if kept == null:
		return
	kept.amount = clampf(value, 0.0, 1.0)
	_clip_changed()
	_show_frame()


func _clear_assist_suggestion() -> void:
	_assist_suggestion = {}
	_assist_lines = PackedVector3Array()


## What the suggestion changed, for the card and the status line.
func _assist_note() -> String:
	if _assist_suggestion.is_empty():
		return ""
	var result: Dictionary = _assist_suggestion[&"result"]
	var names: Dictionary = {"hips": "hips", "free_leg": "free leg", "torso": "torso lean", "free_arm": "free arm", "effort": "weapon arm (less effort)"}
	var used: PackedStringArray = []
	for u: String in result.get(&"used", []):
		used.append(names.get(u, u))
	var margin: float = result.get(&"margin", -INF)
	if used.is_empty():
		return "Already balanced (%.0f cm inside the feet): nothing to change." % (margin * 100.0) if margin >= 0.0 else "No balanced pose found without moving a foot."
	var lifted: String = " Lifts a foot." if not (result.get(&"released", []) as Array).is_empty() else ""
	if float(result.get(&"max_effort", 0.0)) > settings.assist_effort_limit and _second_hand_free():
		lifted += " Still too heavy for one arm (%d %%): the second hand on the grip would help." % roundi(float(result[&"max_effort"]) * 100.0)
	if margin >= 0.0:
		return "Balanced by: %s (%.0f cm inside the feet).%s Apply keeps it." % [", ".join(used), margin * 100.0, lifted]
	return "Closer, not balanced: %s (%.0f cm outside; joint limits stop it).%s" % [", ".join(used), -margin * 100.0, lifted]


# --- Ragdoll (#22) -------------------------------------------------------------------------------

## The simulated pose on the playhead when the clip's ragdoll covers it, else null.
func _ragdoll_pose() -> SFPose:
	if _clip == null or _clip.ragdoll == null or _rig == null:
		return null
	var f: float = _sample_frame()
	var at: float = float(SFClipTiming.get_drawn_frame(_clip, floori(f))) if _stepped_box.button_pressed else f
	if not _clip.ragdoll.covers(at):
		return null
	if _ragdoll_dirty:
		run_ragdoll()
	if _ragdoll_frames.is_empty():
		return null
	var t: int = clampi(roundi((at - _clip.ragdoll.start_frame) * SFRagdoll.TICK_RATE / float(_clip.authoring_rate)), 0, _ragdoll_frames.size() - 1)
	return _ragdoll_frames[t]


## Simulates the clip's ragdoll again. The body starts from the shown pose (keys and physics
## layer) on its start frame, moving as the clip moved into it.
func run_ragdoll() -> void:
	_ragdoll_dirty = false
	_ragdoll_frames = []
	_ragdoll_note = ""
	var settings: SFRagdollSettings = _clip.ragdoll if _clip != null else null
	if settings == null or not settings.enabled or _rig == null or _statics == null or _clip.keys.is_empty():
		return
	if not SFRagdoll.is_available():
		_ragdoll_note = "MuJoCo is not available."
		return
	var snap: Array = _rig._snapshot()
	var start: float = settings.start_frame
	var before: float = maxf(start - float(_clip.authoring_rate) / SFRagdoll.TICK_RATE, 0.0)
	var p1: SFPose = _keyed_with_physics(start)
	var p0: SFPose = _keyed_with_physics(before)
	var sim := SFRagdoll.new(settings)
	if sim.build(_rig, _statics):
		var ticks: int = ceili(settings.length_frames * SFRagdoll.TICK_RATE / float(_clip.authoring_rate))
		_ragdoll_frames = sim.simulate(p1, p0, ticks)
	else:
		_ragdoll_note = sim.get_last_error()
	_rig._restore(snap)


## The smooth keyed pose at [param f] with the physics layer on top.
func _keyed_with_physics(f: float) -> SFPose:
	var p: SFPose = SFClipTiming.sample(_clip, f, false, _rig.skeleton, _flight_point(), _gravity(), _feet_of(), step_settings)
	if p != null and _clip.physics != null and _clip.physics.has_work():
		if _physics_dirty or _physics_pass == null or _physics_pass.layer != _clip.physics:
			run_physics()
		p = _physics_pass.apply(p, f)
	return p


## Hands the body to physics from the playhead's frame (on), or back to the keys (off).
func set_ragdoll(on: bool) -> void:
	if _clip == null:
		return
	if _clip.ragdoll == null:
		_clip.ragdoll = SFRagdollSettings.new()
	_clip.ragdoll.enabled = on
	if on:
		_clip.ragdoll.start_frame = _timeline.frame
	_clip_changed()
	_show_frame()


## Changes one ragdoll setting: hit_force, hit_angle (degrees in the side view), hit_bone,
## length_frames, damping or seed.
func set_ragdoll_setting(key: StringName, value: Variant) -> void:
	if _clip == null or _clip.ragdoll == null:
		return
	var rd: SFRagdollSettings = _clip.ragdoll
	match key:
		&"hit_angle":
			var a: float = deg_to_rad(float(value))
			rd.hit_direction = Vector3(cos(a), sin(a), 0.0)
		&"length_frames", &"seed":
			rd.set(key, int(value))
		_:
			rd.set(key, value)
	_clip_changed()
	_show_frame()


## Writes the simulated poses into keys: every frame of the ragdoll ([param all], which also
## switches it off), or the playhead's frame only. They are ordinary keys from then on.
func bake_ragdoll(all: bool) -> int:
	var rd: SFRagdollSettings = _clip.ragdoll if _clip != null else null
	if rd == null or not rd.enabled:
		return 0
	if _ragdoll_dirty:
		run_ragdoll()
	if _ragdoll_frames.is_empty():
		return 0
	var frames: Array[int] = []
	if all:
		for f in range(rd.start_frame, rd.start_frame + rd.length_frames + 1):
			frames.append(f)
	else:
		frames.append(_timeline.frame)
	var count: int = 0
	for f in frames:
		if not rd.covers(f):
			continue
		var t: int = clampi(roundi((f - rd.start_frame) * SFRagdoll.TICK_RATE / float(_clip.authoring_rate)), 0, _ragdoll_frames.size() - 1)
		var key: SFKey = _clip.key_at(f)
		if key == null:
			key = SFKey.new()
			key.frame = f
			_clip.add_key(key)
		key.pose = _ragdoll_frames[t].duplicate(true) as SFPose
		key.hold = 1
		key.pose_lost = false
		count += 1
	if all:
		rd.enabled = false
	_clip_changed()
	_show_frame()
	_status.text = "Baked %d ragdoll frame%s into keys." % [count, "" if count == 1 else "s"]
	return count


func _sync_ragdoll_card() -> void:
	if _ragdoll_card != null and _ragdoll_card.is_node_ready() and _clip != null:
		_ragdoll_card.show_settings(_clip.ragdoll, SFRagdoll.is_available(), _timeline.frame, _ragdoll_note)


# --- Flights (#89) -------------------------------------------------------------------------------

## The point that flies: the centre of mass (needs the statics), else the root.
func _flight_point() -> Callable:
	if _statics == null:
		return Callable()
	return func(pose: SFPose) -> Vector3:
		_rig.apply(pose)
		if _grips != null:
			_grips.apply_from(pose)
		return _statics.get_com()


## Which feet of a pose are on the ground, measured on the rig (#102): (SFPose) -> {foot: ankle}.
## Leaves the rig in that pose: the caller applies the frame's pose after.
func _feet_of() -> Callable:
	if _statics == null:
		return Callable()
	return func(pose: SFPose) -> Dictionary:
		_rig.apply(pose)
		return _statics.get_grounded_ankles()


func _gravity() -> float:
	return physics_tuning.get_gravity() if physics_tuning != null else SFFlight.default_gravity()


## Marks [param key] airborne when no foot of the pose on the rig touches the ground.
func _measure_airborne(key: SFKey) -> void:
	if key != null and _statics != null:
		key.airborne = _statics.get_grounded_feet().is_empty()


## Measures every key's contacts again (airborne or on the ground); the rig shows the playhead after.
func detect_flights() -> void:
	if _clip == null or _rig == null or _statics == null:
		return
	for key in _clip.keys:
		if key != null and key.pose != null:
			_apply(key.pose)
			_measure_airborne(key)


## The flight the playhead is in, its first air key up to and including its landing key.
func _flight_near(frame: float) -> Dictionary:
	for flight in SFFlight.find_flights(_clip):
		var landing: SFKey = flight[&"landing"]
		if frame >= (flight[&"first"] as SFKey).frame and (landing == null or frame <= landing.frame):
			return flight
	return {}


## Solves the flight under the playhead, its arc and the landing ghost. Leaves the rig in any pose:
## the caller applies the frame's pose after.
func _update_flight() -> void:
	_flight = _flight_near(_timeline.frame) if _clip != null else {}
	_flight_solution = {}
	_flight_fix = {}
	_flight_arc = PackedVector3Array()
	_flight_ghost = PackedVector3Array()
	if not _flight.is_empty() and _rig != null:
		var point_of: Callable = _flight_point()
		_flight_solution = SFFlight.solve(_clip, _flight, point_of, _gravity())
		_flight_fix = SFFlight.get_landing_fix(_flight_solution, _flight)
		var first: int = (_flight[&"first"] as SFKey).frame
		var end: float = minf(float(_flight_solution[&"land_frame"]), first + 600.0)
		if not is_finite(end):
			end = first + 48.0
		var f: float = first
		while f <= end + 1e-3:
			_flight_arc.append(SFFlight.point_at(_flight_solution, (f - first) / float(_clip.authoring_rate)))
			f += 1.0
		_flight_arc.append(SFFlight.point_at(_flight_solution, INF))
		if not _flight_fix.is_empty():
			var ghost: SFPose = (_flight[&"landing"] as SFKey).pose.duplicate(true) as SFPose
			var offset: Vector3 = _flight_fix[&"offset"]
			ghost.root.origin += offset
			for end_name: StringName in ghost.pins:
				ghost.pins[end_name] += offset
			_rig.apply(ghost)
			for h: StringName in SFPoseRig.TURNS:
				var bone: StringName = SFPoseRig.TURNS[h]
				if _rig.skeleton.find_bone(String(h)) >= 0 and _rig.skeleton.find_bone(String(bone)) >= 0:
					_flight_ghost.append(_rig.get_handle_position(h))
					_flight_ghost.append(_rig.get_bone_transform(bone).origin)
			for leg: Array in [[&"LeftUpperLeg", &"LeftLowerLeg"], [&"LeftLowerLeg", &"LeftFoot"], [&"RightUpperLeg", &"RightLowerLeg"],
					[&"RightLowerLeg", &"RightFoot"], [&"Hips", &"Neck"]]:
				if _rig.skeleton.find_bone(String(leg[0])) >= 0 and _rig.skeleton.find_bone(String(leg[1])) >= 0:
					_flight_ghost.append(_rig.get_bone_transform(leg[0]).origin)
					_flight_ghost.append(_rig.get_bone_transform(leg[1]).origin)
	_sync_flight_panel()


func _sync_flight_panel() -> void:
	if _flight_label == null:
		return
	var in_flight: bool = not _flight.is_empty()
	# Shown only while the playhead is in a flight, so the panel stays short.
	_flight_section.visible = in_flight
	_flight_mode.visible = in_flight
	_flight_fix_button.visible = in_flight and not _flight_fix.is_empty()
	if not in_flight:
		_flight_label.text = "Not in the air here. A flight starts at a key with no foot on the ground."
		return
	var first: SFKey = _flight[&"first"]
	_flight_mode.select(_flight_mode.get_item_index(first.flight_mode))
	var line: String = SFMotionAnalysis.flight_line({&"first_frame": first.frame, &"solution": _flight_solution, &"fix": _flight_fix})
	var v: Vector3 = _flight_solution.get(&"v0", Vector3.ZERO)
	_flight_label.text = "%s.\nTake-off %.1f m/s (%.1f forward, %.1f up)." % [line, v.length(), Vector2(v.x, v.z).length(), v.y]
	if not _flight_fix.is_empty():
		_flight_fix_button.text = "Move landing key to frame %d" % _flight_fix[&"frame"]


## Mode of the flight under the playhead ([enum SFKey.FlightMode]).
func set_flight_mode(mode: int) -> void:
	if _flight.is_empty():
		return
	(_flight[&"first"] as SFKey).flight_mode = mode as SFKey.FlightMode
	_clip_changed()
	_show_frame()


## Moves the landing key of the flight under the playhead (and every key after it) to where the
## arc lands. False when there is nothing to move or keys would collide.
func move_landing_key() -> bool:
	if _flight.is_empty() or _flight_fix.is_empty():
		return false
	var frames: int = _flight_fix[&"frames"]
	if not SFFlight.apply_landing_fix(_clip, _flight, _flight_fix):
		_status.text = "Can't move the landing key: another key is in the way."
		return false
	_status.text = "Landing key moved %+d frames and %.1f m (later keys with it)." % [frames, (_flight_fix[&"offset"] as Vector3).length()]
	_clip_changed()
	_show_frame()
	return true


func get_flight_solution() -> Dictionary:
	return _flight_solution


func _clip_changed() -> void:
	_physics_dirty = true
	_ragdoll_dirty = true
	_timeline.queue_redraw()
	if _events_panel != null:
		_events_panel.refresh()
	_update_frame_label()
	_mark_motion_dirty()


## Forces over time are measured again shortly after the last change (and not while playing).
func _mark_motion_dirty() -> void:
	_analysis_dirty = true
	_analysis_wait = 0.3


## Measures the whole clip now: charts and warnings on the timeline, peaks in the side panel.
func analyse_motion() -> Dictionary:
	_analysis_dirty = false
	if _statics == null or _clip == null:
		return {}
	var keyed: int = 0
	for key in _clip.keys:
		if key != null and key.pose != null:
			keyed += 1
	if keyed < 2:
		_analysis = {}
		_timeline.charts = []
		_set_problems(_lost_key_warnings())
		_set_clip_readout([], "Add two keys to see forces over time.")
		return _analysis
	var analysis := SFMotionAnalysis.new(_statics)
	analysis.step_settings = step_settings
	_analysis = analysis.analyse(_clip)
	# The analysis poses the rig itself and puts the keys' pose back: the 2D cheats on top too.
	_apply_exaggeration()
	_timeline.charts = _analysis[&"charts"]
	var warnings: Array[Dictionary] = _lost_key_warnings()
	warnings.append_array(_limit_warnings())
	warnings.append_array(_analysis[&"warnings"])
	_analysis[&"warnings"] = warnings
	_set_problems(warnings)
	_fill_clip_readout()
	_redraw()
	return _analysis


## A warning on every key with a joint past its limit (#113), when joint limits are on.
func _limit_warnings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _rig == null or not _use_limits:
		return out
	var snap: Array = _rig._snapshot()
	for key in _clip.keys:
		if key == null or key.pose == null:
			continue
		_rig.apply(key.pose)
		var bones: Array = _rig.get_joints_outside_limits().keys()
		if bones.is_empty():
			continue
		# One problem per key, worst joint first, so an old clip doesn't flood the list.
		bones.sort_custom(func(a: StringName, b: StringName) -> bool: return _rig._excess(_rig.skeleton.find_bone(a)) > _rig._excess(_rig.skeleton.find_bone(b)))
		var names: PackedStringArray = []
		for bone: StringName in bones:
			names.append(_joint_label(bone).to_lower())
		out.append({
			&"tick": SFClipTiming.frame_to_tick(key.frame, _clip.authoring_rate),
			&"level": "warning",
			&"kind": &"limit",
			&"joint": bones[0],
			&"joints": bones,
			&"text": _limit_text(names),
		})
	_rig._restore(snap)
	return out


func _limit_text(names: PackedStringArray) -> String:
	var list: String = ", ".join(names)
	list = list.left(1).to_upper() + list.substr(1)
	if names.size() == 1:
		return "%s is past its limit on this key. Fix joints brings it back." % list
	return "%s are past their limits on this key. Fix joints brings them back." % list


## Puts [param warnings] on the timeline and into the problems list and badge.
func _set_problems(warnings: Array[Dictionary]) -> void:
	_timeline.warnings = warnings
	call_deferred(&"_sync_travel_card", _section_key())
	_problems = []
	var rate: int = _clip.authoring_rate if _clip != null else SFAnimation.DEFAULT_AUTHORING_RATE
	var order: Array = PROBLEM_GROUPS.values()
	for w: Dictionary in warnings:
		var kind: StringName = w.get(&"kind", &"")
		_problems.append({
			&"level": w.get(&"level", "warning"),
			&"group": PROBLEM_GROUPS.get(kind, "Other"),
			&"text": w.get(&"text", ""),
			&"frame": floori(SFClipTiming.tick_to_frame(w.get(&"tick", 0), rate)),
			&"end_frame": floori(SFClipTiming.tick_to_frame(w.get(&"end_tick", w.get(&"tick", 0)), rate)),
			&"joint": w.get(&"joint", &""),
		})
	# Grouped in a fixed order, by frame inside a group.
	_problems.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ga: int = order.find(a[&"group"])
		var gb: int = order.find(b[&"group"])
		if ga != gb:
			return (ga if ga >= 0 else 99) < (gb if gb >= 0 else 99)
		return a[&"frame"] < b[&"frame"])
	if _problems_list != null:
		_problems_list.set_problems(_problems)
	if _problems_badge != null:
		_problems_badge.visible = not _problems.is_empty()
		_problems_badge.text = str(_problems.size())


## Every problem of the clip: {level, group, text, frame, end_frame, joint}.
func get_problems() -> Array[Dictionary]:
	return _problems


## Opens the problems list under the toolbar badge.
func open_problems() -> void:
	if _problems_panel == null:
		_problems_panel = PopupPanel.new()
		_problems_panel.name = "ProblemsPanel"
		add_child(_problems_panel)
		var margin := MarginContainer.new()
		for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
			margin.add_theme_constant_override(side, SFUiKit.px(10))
		_problems_panel.add_child(margin)
		_problems_list = SFProblemsList.new()
		_problems_list.problem_picked.connect(go_to_problem)
		margin.add_child(_problems_list)
		_problems_list.set_problems(_problems)
	var anchor: Control = _problems_badge if _problems_badge != null and _problems_badge.is_visible_in_tree() else self
	var at: Vector2 = anchor.get_screen_position() + Vector2(0, anchor.size.y + SFUiKit.px(4)) if anchor != self else get_screen_position() + Vector2(SFUiKit.px(40), SFUiKit.px(60))
	_problems_panel.popup(Rect2i(Vector2i(at), Vector2i(SFUiKit.px(420), SFUiKit.px(420))))


## Goes to a problem: the playhead on its frame, its joint selected, the timeline scrolled so the
## frame and the warnings lane are in sight, its text in the status line.
func go_to_problem(problem: Dictionary) -> void:
	if _problems_panel != null:
		_problems_panel.hide()
	set_frame(problem.get(&"frame", 0))
	var joint: StringName = problem.get(&"joint", &"")
	if not joint.is_empty() and _rig != null and _handles().has(joint):
		_selected = joint
		_update_selection_label()
	_reveal_on_timeline(problem.get(&"frame", 0))
	_status.text = "%s: %s" % [SFProblemsList.frames_text(problem).capitalize(), problem.get(&"text", "")]
	_redraw()


func _reveal_on_timeline(frame: int) -> void:
	var x: float = _timeline.frame_to_x(frame)
	if x < _timeline.label_width or x > _timeline.size.x - _timeline.get_frame_width():
		_timeline.scroll = maxf(frame - 4.0, 0.0)
		_timeline.queue_redraw()
	if _timeline_scroll != null:
		var top: float = _timeline._warnings_top()
		var bottom: float = top + _timeline.lane_height
		var view: float = maxf(_timeline_scroll.size.y, 1.0)
		if top < _timeline_scroll.scroll_vertical or bottom > _timeline_scroll.scroll_vertical + view:
			_timeline_scroll.scroll_vertical = maxi(int(bottom - view + SFUiKit.px(4)), 0)


## A warning on every key whose pose was lost in an old file and replaced on load (#111).
func _lost_key_warnings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key in _clip.keys:
		if key != null and key.pose_lost:
			out.append({
				&"tick": SFClipTiming.frame_to_tick(key.frame, _clip.authoring_rate),
				&"level": "warning",
				&"kind": &"lost_key",
				&"text": "Key at frame %d had no pose saved (old bug, #111). It shows the key before it; pose it and press Key, or Reset pose + Key for the rest pose." % key.frame,
			})
	return out


static func _peak_of(values: Variant) -> float:
	var best: float = 0.0
	if values is PackedFloat32Array or values is Array:
		for v: float in values:
			best = maxf(best, v)
	return best


## Whole-clip readout from the last analysis: peak tiles, events and problems.
func _fill_clip_readout() -> void:
	var tiles: Array = [
		["%.1f g" % _peak_of(_analysis.get(&"g_load", [])), "peak load"],
		["%.1f×" % _peak_of(_analysis.get(&"ground_bw", [])), "ground push"],
	]
	var tip: float = 0.0
	for hand: StringName in _analysis.get(&"tip_speed", {}):
		tip = maxf(tip, _peak_of(_analysis[&"tip_speed"][hand]))
	if tip > 0.0:
		tiles.append(["%.0f m/s" % tip, "weapon tip"])
	var lines: Array = []
	for line in SFMotionAnalysis.summary(_analysis).slice(1):
		lines.append(line)
	_set_clip_readout(tiles, "", lines, _analysis.get(&"warnings", []).size())


func _set_clip_readout(tiles: Array, empty_text: String, lines: Array = [], problems: int = 0) -> void:
	var st: SFUiStyle = SFUiKit.style
	for c in _clip_stats.get_children():
		c.queue_free()
	for c in _clip_lines.get_children():
		c.queue_free()
	for t: Array in tiles:
		var tile := PanelContainer.new()
		tile.theme_type_variation = &"SFWell"
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", SFUiKit.px(2))
		tile.add_child(col)
		col.add_child(SFUiKit.label(t[0], &"SFBigLabel"))
		col.add_child(SFUiKit.label(t[1], &"SFDimLabel"))
		_clip_stats.add_child(tile)
	if not empty_text.is_empty():
		var l: Label = SFUiKit.label(empty_text, &"SFDimLabel")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_clip_lines.add_child(l)
	for line: String in lines:
		if line.begins_with("No problems") or line.ends_with("on the timeline"):
			continue
		var l: Label = SFUiKit.label(line, &"SFDimLabel")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_clip_lines.add_child(l)
	if problems > 0:
		var warn := PanelContainer.new()
		warn.theme_type_variation = &"SFWarning"
		var row := HBoxContainer.new()
		warn.add_child(row)
		row.add_child(_icon_rect(&"warn", st.caution))
		var text: Label = SFUiKit.label("%d problem%s" % [problems, "" if problems == 1 else "s"])
		text.add_theme_color_override(&"font_color", st.caution)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var show: Button = SFUiKit.button("Show the list", &"", "Every problem with its frame; click one to go there.", open_problems, &"SFChipButton")
		show.name = "ShowProblems"
		row.add_child(show)
		SFUiKit.center_row(row)
		_clip_lines.add_child(warn)


func get_motion_analysis() -> Dictionary:
	return _analysis


func _open_clip_dialog(saving: bool) -> void:
	if _clip_dialog == null:
		_clip_dialog = FileDialog.new()
		_clip_dialog.access = FileDialog.ACCESS_RESOURCES
		_clip_dialog.filters = PackedStringArray(["*.tres ; SFAnimation"])
		_clip_dialog.file_selected.connect(_on_clip_file_selected)
		add_child(_clip_dialog)
	_clip_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	_clip_dialog.title = "Save clip" if saving else "Load clip"
	if saving:
		DirAccess.make_dir_recursive_absolute(settings.new_clip_dir)
		_clip_dialog.current_dir = settings.new_clip_dir
		_clip_dialog.current_file = "%s.tres" % _clip.id
	_clip_dialog.popup_centered_ratio(0.6)


func _on_clip_file_selected(path: String) -> void:
	if _clip_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		_save_clip_to(path)
		return
	load_clip(path)


## Saves the clip where it was loaded from or last saved; asks for a name the first time.
func save_clip() -> void:
	if _clip == null:
		return
	if _clip_path.is_empty():
		_open_clip_dialog(true)
	else:
		_save_clip_to(_clip_path)


## Bakes the clip on the stage's character (docs/RENDERING.md §5): sheet PNG + SFGameAnimation in
## the folder of the character's bake profile. Returns the written .tres path, or "".
func bake_clip() -> String:
	if _clip == null or _clip.keys.is_empty() or _stickman.character == null:
		_status.text = "Nothing to bake: the clip has no keys."
		return ""
	var character: SFCharacter = _stickman.character
	var profile: SFBakeProfile = character.bake if character.bake != null else SFBakeProfile.new()
	_bake_button.disabled = true
	var baker := SFSpriteBaker.new()
	add_child(baker)
	baker.progress.connect(func(done: int, total: int) -> void: _status.text = "Baking %s: %d / %d ticks..." % [_clip.id, done, total])
	var result: SFSpriteBaker.Result = await baker.bake(character, _clip, profile)
	remove_child(baker)
	baker.queue_free()
	_bake_button.disabled = false
	if result.animation == null:
		_status.text = "Bake failed: %s" % "; ".join(result.warnings)
		return ""
	var png: String = profile.get_output_path(character.id, _clip.id, "png")
	var tres: String = profile.get_output_path(character.id, _clip.id, "tres")
	var err: Error = SFSpriteBaker.save(result, png, tres, profile.get_output_path(character.id, _clip.id, "json") if profile.write_json else "")
	if err != OK:
		_status.text = "Could not write %s (%s)." % [tres, error_string(err)]
		return ""
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
	var anim: SFGameAnimation = result.animation
	_status.text = "Baked %s: %d frames, %d ticks%s." % [tres, anim.get_frame_count(), anim.get_length_ticks(),
		"" if result.warnings.is_empty() else ". " + "; ".join(result.warnings)]
	for w in result.warnings:
		push_warning(w)
	return tres


func _save_clip_to(path: String) -> Error:
	if _clip.id == &"untitled":
		_clip.id = StringName(path.get_file().get_basename())
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = SFData.save_resource(_clip, path)
	_status.text = "Saved %s." % path if err == OK else "Could not save %s (error %d)." % [path, err]
	if err == OK:
		_clip_path = path
		_update_clip_label()
		_library.refresh()
		_library.set_selected(path)
	return err


## Opens the clip at [param path] (and its character).
func load_clip(path: String) -> bool:
	var clip: SFAnimation = SFData.load_resource(path) as SFAnimation
	if clip == null:
		_status.text = "%s is not a clip." % path
		return false
	_clip_path = path
	set_clip(clip)
	_library.set_selected(path)
	_status.text = "Loaded %s." % path
	var lost: PackedStringArray = []
	for key in clip.keys:
		if key != null and key.pose_lost:
			lost.append(str(key.frame))
	if not lost.is_empty():
		_status.text += " Keys at frames %s had no pose saved (#111) and show the key before them: check them on the timeline." % ", ".join(lost)
	return true


## Applies the pose at [param path] to the stage (undo restores the previous pose).
func load_pose(path: String) -> bool:
	var pose: SFPose = SFData.load_resource(path) as SFPose
	if pose == null:
		_status.text = "%s is not a pose." % path
		return false
	_push_undo()
	_apply(pose)
	_sync_pins()
	_pose_edited()
	_redraw()
	_status.text = "Loaded %s." % path
	return true


func _update_clip_label() -> void:
	if _clip_label == null or _clip == null:
		return
	var who: String = ""
	for c in _characters:
		if c[&"id"] == _clip.character:
			who = c[&"name"]
	var shown: String = _clip_path.get_file().get_basename() if not _clip_path.is_empty() else "%s (not saved)" % _clip.id
	_clip_label.text = shown + ("  ·  " + who if not who.is_empty() else "")


# --- Pins, undo, file ----------------------------------------------------------------------------

func _on_pin_toggled(on: bool, end: StringName) -> void:
	if _rig == null:
		return
	_push_undo()
	# Switching a pin off by hand keeps that end off the contacts on this key (#118); on again
	# lets it attach.
	var off: Array[StringName] = _attach_off_here()
	if on:
		off.erase(end)
	elif not off.has(end):
		off.append(end)
	var held: StringName = _supported_by(end)
	if not held.is_empty():
		_grips.set_support(held, false)
		_sync_weapon_panel()
	if on:
		_rig.pin(end)
	else:
		_rig.unpin(end)
	_sync_pins()
	_pose_edited()
	_redraw()


func _sync_pins() -> void:
	for end: StringName in SFPoseRig.LIMBS:
		_pin_figure.set_pinned(end, _rig != null and _rig.is_pinned(end))


## Turns the limit view on or off (#110).
func set_show_limits(on: bool) -> void:
	_show_limits = on
	if _limits_view_button != null:
		_limits_view_button.set_pressed_no_signal(on)
	_redraw()


func is_showing_limits() -> bool:
	return _show_limits


## Puts the joint that stopped the drag in the status line (#110).
func _report_stop() -> void:
	var stop: Dictionary = _rig.last_stop
	if stop.is_empty():
		return
	var range: Vector2 = stop[&"range"]
	_status.text = "Stopped by %s %s at %.0f° (it turns %.0f° to %.0f°)." % [_joint_label(stop[&"bone"]), stop[&"axis"], stop[&"value"], range.x, range.y]


func _joint_label(bone: StringName) -> String:
	return JOINT_NAMES.get(bone, String(bone).capitalize())


## 0 inside the range, 1 within [member limit_near_degrees] of an end (or the last fifth of a small
## range), 2 at or past it.
func limit_state(value: float, range: Vector2) -> int:
	var margin: float = minf(value - range.x, range.y - value)
	if margin <= SFPoseRig.LIMIT_TOLERANCE:
		return 2
	# Near: the last few degrees, or the last fifth of a small range (a knee's few degrees of side play).
	return 1 if margin <= minf(limit_near_degrees, (range.y - range.x) * 0.2) else 0


func _state_colour(state: int) -> Color:
	return [limit_ok_colour, limit_near_colour, limit_over_colour][clampi(state, 0, 2)]


## The joint whose limits the view shows: the bone the selected joint's rings turn, if it has a limit.
func _limit_bone() -> StringName:
	if _rig == null or _selected.is_empty() or not _weapon_hand(_selected).is_empty():
		return &""
	var bone: StringName = _ring_bone()
	return bone if not _rig.get_joint_angles(bone).is_empty() else &""


## What the limit gauge shows: {bone, rows: [{axis, value, range, state}]} for bend, side, twist;
## empty when nothing with a limit is selected.
func get_limit_readout() -> Dictionary:
	var bone: StringName = _limit_bone()
	if bone.is_empty():
		return {}
	var angles: Dictionary = _rig.get_joint_angles(bone)
	var limit: SFJointLimit = angles[&"limit"]
	var rows: Array[Dictionary] = []
	for axis: StringName in [&"bend", &"side", &"twist"]:
		var range: Vector2 = limit.get(axis)
		var v: float = angles[axis]
		rows.append({&"axis": axis, &"value": v, &"range": range, &"state": limit_state(v, range)})
	return {&"bone": bone, &"rows": rows}


## Limit view: red rings on joints outside their limits, the selected joint's bend and side fans and
## its gauge; and, during a drag, a ring on the joint that stopped it.
func _draw_limits(overlay: Control) -> void:
	var dragging: bool = not _dragging.is_empty() or _drag_ring >= 0
	if dragging and not _rig.last_stop.is_empty():
		var at: Vector2 = _to_screen(_rig.get_bone_transform(_rig.last_stop[&"bone"]).origin)
		overlay.draw_arc(at, handle_radius + 6.0, 0.0, TAU, 32, limit_over_colour, 3.0, true)
	if not _show_limits:
		return
	for bone: StringName in _rig.get_joints_outside_limits():
		overlay.draw_arc(_to_screen(_rig.get_bone_transform(bone).origin), handle_radius + 4.0, 0.0, TAU, 24, limit_over_colour, 2.0, true)
	var readout: Dictionary = get_limit_readout()
	if readout.is_empty():
		return
	var bone: StringName = readout[&"bone"]
	var origin: Vector2 = _to_screen(_rig.get_bone_transform(bone).origin)
	for axis in 2:
		var fan: PackedVector3Array = _rig.get_limit_fan(bone, axis, limit_fan_steps, limit_fan_reach)
		var colour: Color = limit_ok_colour if axis == 0 else limit_side_colour
		var arc := PackedVector2Array()
		for p: Vector3 in fan:
			var q: Vector2 = _to_screen(p)
			arc.append(q)
			overlay.draw_line(origin, q, Color(colour, 0.12), 1.0, true)
		if arc.size() > 1:
			overlay.draw_polyline(arc, Color(colour, 0.85), 2.0, true)
			overlay.draw_line(origin, arc[0], Color(colour, 0.6), 1.5, true)
			overlay.draw_line(origin, arc[arc.size() - 1], Color(colour, 0.6), 1.5, true)


## A small card beside the joint: one bar per axis with the allowed range and a needle at the angle.
func _draw_limit_gauge(overlay: Control, font: Font, joint: Vector2, readout: Dictionary) -> void:
	var st: SFUiStyle = SFUiKit.style
	var row_h: float = SFUiKit.px(18)
	var w: float = SFUiKit.px(200)
	var label_w: float = SFUiKit.px(40)
	var value_w: float = SFUiKit.px(40)
	var pad: float = SFUiKit.px(8)
	var rows: Array = readout[&"rows"]
	var size := Vector2(w, pad * 2.0 + row_h * (rows.size() + 1))
	var at: Vector2 = joint + Vector2(ring_pixels + SFUiKit.px(16), -size.y * 0.5)
	at.x = clampf(at.x, 0.0, maxf(overlay.size.x - size.x, 0.0))
	at.y = clampf(at.y, 0.0, maxf(overlay.size.y - size.y, 0.0))
	overlay.draw_rect(Rect2(at, size), Color(st.panel, 0.92))
	overlay.draw_rect(Rect2(at, size), Color(st.text_dim, 0.4), false, 1.0)
	var font_size: int = SFUiKit.px(12)
	overlay.draw_string(font, at + Vector2(pad, pad + row_h * 0.75), _joint_label(readout[&"bone"]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, st.text)
	for r in rows.size():
		var row: Dictionary = rows[r]
		var y: float = at.y + pad + row_h * (r + 1)
		var range: Vector2 = row[&"range"]
		var v: float = row[&"value"]
		var colour: Color = _state_colour(row[&"state"])
		overlay.draw_string(font, Vector2(at.x + pad, y + row_h * 0.75), String(row[&"axis"]).capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, st.text_dim)
		var x0: float = at.x + pad + label_w
		var x1: float = at.x + w - pad - value_w
		var span: float = maxf(range.y - range.x, 1.0)
		var lo: float = range.x - span * 0.2
		var hi: float = range.y + span * 0.2
		var to_x := func(deg: float) -> float: return lerpf(x0, x1, clampf(inverse_lerp(lo, hi, deg), 0.0, 1.0))
		var mid: float = y + row_h * 0.5
		overlay.draw_line(Vector2(x0, mid), Vector2(x1, mid), Color(st.text_dim, 0.35), 2.0)
		overlay.draw_line(Vector2(to_x.call(range.x), mid), Vector2(to_x.call(range.y), mid), Color(limit_ok_colour, 0.55), 4.0)
		var nx: float = to_x.call(v)
		overlay.draw_line(Vector2(nx, mid - row_h * 0.35), Vector2(nx, mid + row_h * 0.35), colour, 3.0)
		overlay.draw_string(font, Vector2(x1 + SFUiKit.px(4), y + row_h * 0.75), "%.0f°" % v, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


# --- Playback (#16) --------------------------------------------------------------------------------

## The playback options next to the play buttons: speed and loop.
func _build_playback_options() -> Control:
	var row := HBoxContainer.new()
	row.name = "PlaybackOptions"
	row.add_theme_constant_override(&"separation", SFUiKit.px(4))
	var items: Array = []
	for speed: float in play_speeds:
		var label: String = "1×" if is_equal_approx(speed, 1.0) else ("½×" if is_equal_approx(speed, 0.5) else ("¼×" if is_equal_approx(speed, 0.25) else "%.2g×" % speed))
		items.append([&"", label, "Play at %s game speed. The game runs at 60 ticks a second; slower playback shows the same ticks, only slower." % label])
	_speed_strip = SFUiKit.segmented(items, func(i: int) -> void: set_play_speed(play_speeds[i]))
	SFUiKit.select_segment(_speed_strip, play_speeds.find(_play_speed))
	row.add_child(_speed_strip)
	var loop_row := HBoxContainer.new()
	loop_row.add_theme_constant_override(&"separation", 1)
	row.add_child(loop_row)
	_loop_button = SFUiKit.button("", &"loop", "Loop: play the clip (or the loop range) over and over. Off: stop at the end.", Callable(), &"SFChipButton")
	_loop_button.toggle_mode = true
	_loop_button.button_pressed = _loop_on
	_loop_button.toggled.connect(set_loop)
	loop_row.add_child(_loop_button)
	var range_menu: MenuButton = SFUiKit.menu_button("", &"down", "Loop range: only part of the clip.")
	range_menu.get_popup().add_item("Loop from this frame", 0)
	range_menu.get_popup().add_item("Loop to this frame", 1)
	range_menu.get_popup().add_item("Loop the whole clip", 2)
	range_menu.get_popup().id_pressed.connect(_on_loop_menu)
	loop_row.add_child(range_menu)
	SFUiKit.center_row(loop_row)
	SFUiKit.center_row(row)
	return row


## Loop range menu: 0 from this frame, 1 to this frame, 2 the whole clip.
func _on_loop_menu(id: int) -> void:
	var r: Vector2i = _timeline.loop_range
	var last: int = maxi(SFClipTiming.get_length_frames(_clip) - 1, 0)
	if id == 0:
		set_loop_range(_timeline.frame, r.y if r.x >= 0 and r.y >= _timeline.frame else last)
	elif id == 1:
		set_loop_range(r.x if r.x >= 0 and r.x <= _timeline.frame else 0, _timeline.frame)
	else:
		set_loop_range(-1, -1)


func set_play_speed(speed: float) -> void:
	_play_speed = maxf(speed, 0.01)
	if _speed_strip != null and play_speeds.find(_play_speed) >= 0:
		SFUiKit.select_segment(_speed_strip, play_speeds.find(_play_speed))


func get_play_speed() -> float:
	return _play_speed


func set_loop(on: bool) -> void:
	_loop_on = on
	if _loop_button != null:
		_loop_button.set_pressed_no_signal(on)


## Loops playback over frames [param first]..[param last] (inclusive); first < 0 = the whole clip.
func set_loop_range(first: int, last: int) -> void:
	_timeline.loop_range = Vector2i(first, last) if first >= 0 and last >= first else Vector2i(-1, -1)


## First and last frame playback runs over: the loop range, or the whole clip.
func _loop_frames() -> Vector2i:
	var last: int = maxi(SFClipTiming.get_length_frames(_clip) - 1, 0) if _clip != null else 0
	var r: Vector2i = _timeline.loop_range
	if r.x >= 0 and r.y >= r.x:
		return Vector2i(mini(r.x, last), mini(r.y, last))
	return Vector2i(0, last)


## The game tick playback shows [param ticks] after it started: from the playhead's tick, wrapping
## inside the loop range, or held on the last tick with loop off. The same ticks the bake draws.
func playback_tick(ticks: int) -> int:
	var rate: int = _clip.authoring_rate
	var span: Vector2i = _loop_frames()
	var first: int = SFClipTiming.frame_to_tick(span.x, rate)
	var end: int = maxi(SFClipTiming.frame_to_tick(span.y + 1, rate), first + 1)
	var t: int = SFClipTiming.frame_to_tick(_play_start_frame, rate) + ticks
	if t < end:
		return t
	if _loop_on:
		return first + (t - first) % (end - first)
	return end - 1


## Shows game tick [param tick] (during playback or a tick step); with loop off, playback stops on
## the last tick.
func _show_tick(tick: int) -> void:
	var f: int = floori(SFClipTiming.tick_to_frame(tick, _clip.authoring_rate) + 1e-6)
	var changed: bool = tick != _shown_tick
	var new_frame: bool = f != _timeline.frame
	_shown_tick = tick
	if new_frame:
		_timeline.frame = f
	# With held drawings the pose only changes with the frame (like the bake); smooth, every tick.
	if new_frame or (changed and not _stepped_box.button_pressed):
		_show_frame()
	elif changed:
		_update_frame_label()
	if _playing and not _loop_on and tick >= SFClipTiming.frame_to_tick(_loop_frames().y + 1, _clip.authoring_rate) - 1:
		stop()


## Steps the playhead by one game tick (Alt+Left / Alt+Right): shows what the game shows between
## authoring frames.
func step_tick(direction: int) -> void:
	if _clip == null:
		return
	var last: int = maxi(SFClipTiming.get_length_ticks(_clip) - 1, 0)
	_show_tick(clampi(shown_tick() + direction, 0, last))


## The game tick on the stage.
func shown_tick() -> int:
	if _clip == null:
		return 0
	return _shown_tick if _shown_tick >= 0 else SFClipTiming.frame_to_tick(_timeline.frame, _clip.authoring_rate)


## The (fractional) authoring frame the stage samples: the shown tick's, like the bake.
func _sample_frame() -> float:
	if _shown_tick >= 0:
		return SFClipTiming.tick_to_frame(_shown_tick, _clip.authoring_rate)
	return _timeline.frame


# --- A/B compare (#16) -----------------------------------------------------------------------------

## The Compare switch in the timeline bar and its pop-up: what to compare with and how.
func _build_compare_control() -> Control:
	var row := HBoxContainer.new()
	row.name = "CompareControl"
	row.add_theme_constant_override(&"separation", 1)
	_compare_button = SFUiKit.button("A/B", &"swap", "Compare this clip (A) with another version (B): its figure in pink, over this one or beside it; joints that differ are marked.", Callable(), &"SFChipButton")
	_compare_button.toggle_mode = true
	_compare_button.toggled.connect(func(on: bool) -> void:
		if on and _compare_clip == null:
			compare_with_saved()
		set_compare_mode(_compare_mode if on else Compare.OFF))
	row.add_child(_compare_button)
	row.add_child(SFUiKit.icon_button(&"down", "What to compare with, and how.", _open_compare_panel))
	SFUiKit.center_row(row)

	_compare_panel = PopupPanel.new()
	_compare_panel.name = "ComparePanel"
	add_child(_compare_panel)
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, SFUiKit.px(10))
	_compare_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", SFUiKit.px(8))
	margin.add_child(column)
	column.add_child(SFUiKit.label("Compare with (B)", &"SFDimLabel"))
	var sources := HBoxContainer.new()
	column.add_child(sources)
	sources.add_child(SFUiKit.button("Saved version", &"save", "B = this clip as it is saved on disk: see what your edits changed.", compare_with_saved, &"SFChipButton"))
	sources.add_child(SFUiKit.button("Other clip…", &"open", "B = another clip file.", _open_compare_dialog, &"SFChipButton"))
	column.add_child(SFUiKit.label("Show B", &"SFDimLabel"))
	_compare_strip = SFUiKit.segmented([
		[&"layers", "Over A", "B drawn over this clip's figure; joints that differ get a line to where B has them."],
		[&"swap", "Side by side", "B stands beside this clip's figure."],
	], func(i: int) -> void: set_compare_mode(Compare.OVERLAY if i == 0 else Compare.SIDE_BY_SIDE))
	column.add_child(_compare_strip)
	var well := PanelContainer.new()
	well.theme_type_variation = &"SFWell"
	column.add_child(well)
	_compare_info = SFUiKit.label("Nothing to compare yet.", &"SFDimLabel")
	_compare_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compare_info.custom_minimum_size.x = SFUiKit.px(240)
	well.add_child(_compare_info)
	return row


func _open_compare_panel() -> void:
	SFUiKit.select_segment(_compare_strip, 1 if _compare_mode == Compare.SIDE_BY_SIDE else 0)
	var at: Vector2 = _compare_button.get_screen_position() + Vector2(0, _compare_button.size.y + SFUiKit.px(4))
	_compare_panel.popup(Rect2i(Vector2i(at), Vector2i(SFUiKit.px(300), 0)))


func _open_compare_dialog() -> void:
	if _compare_dialog == null:
		_compare_dialog = FileDialog.new()
		_compare_dialog.access = FileDialog.ACCESS_RESOURCES
		_compare_dialog.filters = PackedStringArray(["*.tres ; SFAnimation"])
		_compare_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_compare_dialog.title = "Compare with clip"
		_compare_dialog.file_selected.connect(func(path: String) -> void: compare_with_file(path))
		add_child(_compare_dialog)
	_compare_panel.hide()
	_compare_dialog.popup_centered_ratio(0.6)


## Compares with this clip as saved on disk (a fresh copy: the open clip's edits stay).
func compare_with_saved() -> bool:
	if _clip_path.is_empty():
		_status.text = "This clip isn't saved yet: nothing to compare with. Save it, or pick another clip."
		return false
	return compare_with_file(_clip_path, "saved version")


## Compares with the clip at [param path] (a fresh copy, never the open clip itself).
func compare_with_file(path: String, label: String = "") -> bool:
	var clip: SFAnimation = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as SFAnimation
	if clip == null or SFData.upgrade_tree(clip) != OK:
		_status.text = "%s is not a clip." % path
		return false
	set_compare_clip(clip, label if not label.is_empty() else path.get_file().get_basename())
	return true


## Compares with [param clip] (null = stop comparing).
func set_compare_clip(clip: SFAnimation, label: String = "B") -> void:
	_compare_clip = clip
	_compare_name = label
	_compare_hidden = false
	if _compare_button != null:
		_compare_button.set_pressed_no_signal(_comparing())
	_show_frame()


## How B is shown: over A, beside it, or hidden (OFF keeps the clip and the last way to show it).
func set_compare_mode(mode: Compare) -> void:
	if mode == Compare.OFF:
		_compare_hidden = true
	else:
		_compare_mode = mode
		_compare_hidden = false
	if _compare_button != null:
		_compare_button.set_pressed_no_signal(_comparing())
	if _compare_strip != null:
		SFUiKit.select_segment(_compare_strip, 1 if _compare_mode == Compare.SIDE_BY_SIDE else 0)
	_show_frame()


func _comparing() -> bool:
	return _compare_clip != null and not _compare_hidden


## Joints that differ between A and B at the shown tick, biggest first: {joint, a, b, metres}.
func get_compare_diff() -> Array[Dictionary]:
	return _compare_diff


## B's figure at the shown tick: its bone lines and joint positions. Leaves the rig in any pose:
## the caller applies the frame's pose after.
func _update_compare_figure() -> void:
	_compare_lines = PackedVector3Array()
	_compare_joints.clear()
	if not _comparing() or _rig == null or _compare_clip.keys.is_empty():
		return
	var frame: float = SFClipTiming.tick_to_frame(shown_tick(), _compare_clip.authoring_rate)
	var pose: SFPose = SFClipTiming.sample(_compare_clip, frame, _stepped_box.button_pressed, _rig.skeleton, _flight_point(), _gravity(), _feet_of(), step_settings)
	if pose == null:
		return
	_rig.apply(pose)
	var offset := Vector3.ZERO
	if _compare_mode == Compare.SIDE_BY_SIDE:
		offset = (_skeleton_xform().basis.inverse() * _camera.global_basis.x).normalized() * compare_side_offset
	for p: Vector3 in _figure_lines():
		_compare_lines.append(p + offset)
	for h: StringName in _rig.get_handles():
		_compare_joints[h] = _rig.get_handle_position(h)


## After A's pose is on the stage: which joints differ from B, and the readout.
func _update_compare_diff() -> void:
	_compare_diff = []
	if not _comparing() or _compare_joints.is_empty():
		_sync_compare_info()
		return
	for h: StringName in _compare_joints:
		var a: Vector3 = _rig.get_handle_position(h)
		var b: Vector3 = _compare_joints[h]
		var d: float = a.distance_to(b)
		if d > compare_diff_metres:
			_compare_diff.append({&"joint": h, &"a": a, &"b": b, &"metres": d})
	_compare_diff.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x[&"metres"] > y[&"metres"])
	_sync_compare_info()


func _sync_compare_info() -> void:
	if _compare_info == null:
		return
	if _compare_clip == null:
		_compare_info.text = "Nothing to compare yet."
	elif not _comparing():
		_compare_info.text = "B (%s) is hidden." % _compare_name
	elif _compare_diff.is_empty():
		_compare_info.text = "B (%s): the same pose at tick %d." % [_compare_name, shown_tick()]
	else:
		var top: Dictionary = _compare_diff[0]
		_compare_info.text = "B (%s) at tick %d: %d joint%s differ, most %s by %.0f cm." % [_compare_name, shown_tick(), _compare_diff.size(),
				"" if _compare_diff.size() == 1 else "s", _nice(top[&"joint"]).to_lower(), float(top[&"metres"]) * 100.0]


## The balance assist's suggested pose (#20), as a ghost.
func _draw_assist(overlay: Control) -> void:
	for i in range(0, _assist_lines.size() - 1, 2):
		overlay.draw_line(_to_screen(_assist_lines[i]), _to_screen(_assist_lines[i + 1]), assist_colour, 2.0, true)


## Step proposals (#54) around the playhead: a ring on the ground where the foot should land.
func _draw_steps(overlay: Control) -> void:
	if _clip == null:
		return
	var f: int = _timeline.frame
	for m in _clip.markers:
		if m == null or not STEP_MARKERS.has(m.kind):
			continue
		var end: int = m.end_frame if m.end_frame >= 0 else m.frame
		if f < m.frame - 2 or f > end + 2:
			continue
		var at: Vector2 = _to_screen(m.position)
		overlay.draw_arc(at, 9.0, 0.0, TAU, 24, step_colour, 2.0, true)
		overlay.draw_line(at + Vector2(-4, 0), at + Vector2(4, 0), step_colour, 2.0)
		overlay.draw_string(get_theme_default_font(), at + Vector2(12, 4), "L" if m.kind == STEP_MARKERS[0] else "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, step_colour)


func _draw_compare(overlay: Control) -> void:
	if not _comparing():
		return
	for i in range(0, _compare_lines.size() - 1, 2):
		overlay.draw_line(_to_screen(_compare_lines[i]), _to_screen(_compare_lines[i + 1]), compare_colour, 2.0, true)

	if _compare_mode == Compare.OVERLAY:
		for d: Dictionary in _compare_diff:
			var a: Vector2 = _to_screen(d[&"a"])
			var b: Vector2 = _to_screen(d[&"b"])
			overlay.draw_dashed_line(a, b, Color(compare_colour, 0.9), 1.5, 4.0)
			overlay.draw_circle(b, 3.0, compare_colour)


## Copies the pose on the stage (with the weapon grips) for [method paste_pose].
func copy_pose() -> void:
	if _rig == null:
		return
	_clipboard = _capture().duplicate(true) as SFPose
	_status.text = "Pose copied. Ctrl+V pastes it on another frame."


func has_copied_pose() -> bool:
	return _clipboard != null


## Puts the copied pose on the stage; on a key it becomes the key's pose (undo brings the old one back).
func paste_pose() -> void:
	if _rig == null or _clipboard == null:
		return
	var pose: SFPose = _clipboard.duplicate(true) as SFPose
	_edit(func() -> void: _apply(pose))
	_status.text = "Pose pasted."


## Mirrors the body left ↔ right. Weapons stay in the hand that holds them (the dominant hand),
## so red's sword stays in his right hand: the right arm takes the left arm's mirrored pose.
func mirror_pose() -> void:
	if _rig == null:
		return
	_edit(func() -> void: _rig.mirror())


## The onion skin switch in the timeline bar and its pop-up with the frame counts.
func _build_onion_control() -> Control:
	var row := HBoxContainer.new()
	row.name = "OnionSkin"
	row.add_theme_constant_override(&"separation", 1)
	_onion_button = SFUiKit.button("Onion", &"onion", "Onion skin: faint figures of the frames before (red) and after (green) the playhead.", Callable(), &"SFChipButton")
	_onion_button.toggle_mode = true
	_onion_button.toggled.connect(set_onion)
	row.add_child(_onion_button)
	var more: Button = SFUiKit.icon_button(&"down", "How many frames onion skin shows before and after.", _open_onion_panel)
	row.add_child(more)
	SFUiKit.center_row(row)

	_onion_panel = PopupPanel.new()
	_onion_panel.name = "OnionPanel"
	add_child(_onion_panel)
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, SFUiKit.px(10))
	_onion_panel.add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.add_child(SFUiKit.label("Onion skin", &"SFDimLabel"))
	var well := PanelContainer.new()
	well.theme_type_variation = &"SFWell"
	column.add_child(well)
	var rows := VBoxContainer.new()
	well.add_child(rows)
	_onion_sliders.clear()
	_onion_counts.clear()
	for side in 2:
		var line := HBoxContainer.new()
		rows.add_child(line)
		var swatch := TextureRect.new()
		swatch.texture = SFUiKit.dot(onion_before_colour if side == 0 else onion_after_colour, 12)
		swatch.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		line.add_child(swatch)
		var name_label: Label = SFUiKit.label("Before" if side == 0 else "After", &"SFDimLabel")
		name_label.custom_minimum_size.x = SFUiKit.px(50)
		line.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = MAX_ONION
		slider.step = 1
		slider.value = _onion_before if side == 0 else _onion_after
		slider.custom_minimum_size.x = SFUiKit.px(140)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.tooltip_text = "Frames shown %s the playhead (0 = none)." % ("before" if side == 0 else "after")
		line.add_child(slider)
		var count: Label = SFUiKit.label("", &"SFDimLabel")
		count.custom_minimum_size.x = SFUiKit.px(24)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.text = str(int(slider.value))
		line.add_child(count)
		SFUiKit.center_row(line)
		slider.value_changed.connect(func(v: float) -> void:
			count.text = str(int(v))
			if side == 0:
				set_onion_frames(int(v), _onion_after)
			else:
				set_onion_frames(_onion_before, int(v)))
		_onion_sliders.append(slider)
		_onion_counts.append(count)
	return row


func _open_onion_panel() -> void:
	var at: Vector2 = _onion_button.get_screen_position() + Vector2(0, _onion_button.size.y + SFUiKit.px(4))
	_onion_panel.popup(Rect2i(Vector2i(at), Vector2i(SFUiKit.px(260), 0)))


## Turns onion skin on or off.
func set_onion(on: bool) -> void:
	_onion_on = on
	if _onion_button != null:
		_onion_button.set_pressed_no_signal(on)
	_show_frame()


## Frames onion skin shows before and after the playhead (0 to [constant MAX_ONION] each).
func set_onion_frames(before: int, after: int) -> void:
	_onion_before = clampi(before, 0, MAX_ONION)
	_onion_after = clampi(after, 0, MAX_ONION)
	for i in _onion_sliders.size():
		_onion_sliders[i].set_value_no_signal(_onion_before if i == 0 else _onion_after)
		_onion_counts[i].text = str(int(_onion_sliders[i].value))
	if _onion_on:
		_show_frame()


## The onion skin figures now shown: {frame, lines, colour} each, nearest first on each side.
func get_onion() -> Array[Dictionary]:
	return _onion


## Samples the frames around the playhead and keeps their bone lines. Leaves the rig in any pose:
## the caller applies the frame's pose after. Off while playing.
func _update_onion() -> void:
	_onion = []
	if not _onion_on or _playing or _clip == null or _rig == null or _clip.keys.is_empty():
		return
	var last: int = maxi(SFClipTiming.get_length_frames(_clip) - 1, 0)
	var stepped: bool = _stepped_box.button_pressed
	for side in 2:
		var count: int = _onion_before if side == 0 else _onion_after
		var base: Color = onion_before_colour if side == 0 else onion_after_colour
		for k in range(1, count + 1):
			var f: int = _timeline.frame + (k if side == 1 else -k)
			if f < 0 or f > last:
				break
			var pose: SFPose = SFClipTiming.sample(_clip, f, stepped, _rig.skeleton, _flight_point(), _gravity(), _feet_of(), step_settings)
			if pose == null:
				continue
			_rig.apply(pose)
			var t: float = float(k - 1) / float(maxi(count - 1, 1))
			_onion.append({&"frame": f, &"lines": _figure_lines(), &"colour": Color(base, lerpf(onion_near_alpha, onion_far_alpha, t))})


## Every bone of the figure as a line from its parent joint, in skeleton space (the Root left out).
func _figure_lines() -> PackedVector3Array:
	var out := PackedVector3Array()
	var skeleton: Skeleton3D = _rig.skeleton
	var root: int = skeleton.find_bone(String(SFPoseRig.ROOT))
	for i in skeleton.get_bone_count():
		var parent: int = skeleton.get_bone_parent(i)
		if parent < 0 or parent == root:
			continue
		out.append(skeleton.get_bone_global_pose(parent).origin)
		out.append(skeleton.get_bone_global_pose(i).origin)
	return out


func _edit(change: Callable) -> void:
	if _rig == null:
		return
	_push_undo()
	change.call()
	_sync_pins()
	_pose_edited()
	_redraw()


func _reset_selected() -> void:
	var hand: StringName = _weapon_hand(_selected)
	if not hand.is_empty():
		_edit(func() -> void: _grips.set_rotation(hand, Quaternion.IDENTITY))
		return
	# What the selection turns here: the rings' bone in 3D, the dragged bone in the 2D views.
	var bone: StringName = _ring_bone()
	if _view != View.FREE_3D and _selected != SFPoseRig.HIPS:
		bone = _rig.get_turned_bone(_selected)
	if not bone.is_empty():
		_edit(func() -> void: _rig.reset_bone(bone))


## A pose to go back to and the frame it was shown on. Undo goes back to that frame before it
## restores the pose, so it changes the key it was edited on and never a key elsewhere (#111).
func _undo_entry() -> Dictionary:
	return {&"pose": _capture(), &"frame": _timeline.frame}


func _push_undo() -> void:
	# Edits work on the keys' own pose: the physics layer (#21) and the 2D cheats (#17) come back
	# when the frame is shown again.
	_show_keys_only()
	if _rig != null:
		SFDeform.clear(_rig.skeleton)
	_undo.append(_undo_entry())
	_redo.clear()


func _undo_step() -> void:
	_step_history(_undo, _redo)


func _redo_step() -> void:
	_step_history(_redo, _undo)


func _step_history(from: Array[Dictionary], to: Array[Dictionary]) -> void:
	if from.is_empty() or _rig == null:
		return
	var entry: Dictionary = from.pop_back()
	if _clip != null and int(entry[&"frame"]) != _timeline.frame:
		stop()
		set_frame(int(entry[&"frame"]))
	to.append(_undo_entry())
	_apply(entry[&"pose"])
	_sync_pins()
	_pose_edited()
	_redraw()


func _open_file_dialog(saving: bool) -> void:
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.access = FileDialog.ACCESS_RESOURCES
		_file_dialog.filters = PackedStringArray(["*.tres ; SFPose"])
		_file_dialog.file_selected.connect(_on_file_selected)
		add_child(_file_dialog)
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.title = "Save pose" if saving else "Load pose"
	if saving:
		DirAccess.make_dir_recursive_absolute(settings.new_pose_dir)
		_file_dialog.current_dir = settings.new_pose_dir
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_selected(path: String) -> void:
	if _file_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		save_pose(path)
		return
	load_pose(path)


## Saves the current pose to [param path], assigned to the character on the stage.
func save_pose(path: String) -> Error:
	var pose: SFPose = _capture()
	pose.character = get_character_id()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = ResourceSaver.save(pose, path)
	_status.text = "Saved %s." % path if err == OK else "Could not save %s (error %d)." % [path, err]
	if err == OK:
		_library.refresh()
	return err


static func _nice(handle: StringName) -> String:
	return JOINT_NAMES.get(handle, String(handle).capitalize())


# --- Contacts (#118) -------------------------------------------------------------------------------

const CONTACT_PRESETS: Array[String] = ["Floor", "Wall", "Bar", "Point"]
const CONTACT_PRESET_ICONS: Array[StringName] = [&"contact_plane", &"contact_plane", &"contact_line", &"contact_point"]


## Adds a contact made from preset [param index] of [constant CONTACT_PRESETS] to the clip, placed
## by the figure (Floor on the ground, Wall in front, Bar above the head, Point in front of the
## chest).
func add_contact_preset(index: int) -> SFContact:
	if _clip == null or _rig == null:
		return null
	var hips: Vector3 = _rig.get_handle_position(SFPoseRig.HIPS)
	var c: SFContact
	match index:
		0:
			c = SFContact.make(SFContact.Kind.PLANE, Transform3D.IDENTITY, "Floor")
		1:
			c = SFContact.make(SFContact.Kind.PLANE, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(hips.x + 0.6, 0, 0)), "Wall")
		2:
			c = SFContact.make(SFContact.Kind.LINE, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(hips.x + 0.2, hips.y * 2.2, 0)), "Bar", Vector2(1.5, 0))
		_:
			c = SFContact.make(SFContact.Kind.POINT, Transform3D(Basis.IDENTITY, Vector3(hips.x + 0.4, hips.y * 1.3, 0)), "Point")
	add_contact(c)
	return c


func add_contact(contact: SFContact) -> void:
	if _clip == null:
		return
	_clip.contacts.append(contact)
	_contacts_changed()


func remove_contact(contact: SFContact) -> void:
	if _clip == null:
		return
	_clip.contacts.erase(contact)
	_contacts_changed()


## A contact was added, removed or moved: ends attach or let go, the key keeps the result.
func _contacts_changed() -> void:
	if _rig != null and _clip != null:
		_rig.contacts = _clip.contacts
	_build_contacts_panel()
	_edit(func() -> void: pass)


## Hands and feet that may not attach here: the key's own list on a key, else the stage's.
func _attach_off_here() -> Array[StringName]:
	var key: SFKey = _clip.key_at(_timeline.frame) if _clip != null else null
	return key.attach_off if key != null else _stage_attach_off


func _attach_contacts() -> void:
	if _rig == null or (_rig.contacts.is_empty() and not _rig.has_attached()):
		return
	if _rig.attach_to_contacts(_attach_off_here()):
		_sync_pins()


func _build_contacts_panel() -> void:
	if _contacts_box == null:
		return
	for child in _contacts_box.get_children():
		if child is SFContactCard:
			child.queue_free()
	if _clip == null:
		return
	for c in _clip.contacts:
		if c == null:
			continue
		var card := SFContactCard.new(c)
		card.changed.connect(_contacts_changed_soft)
		card.remove_requested.connect(remove_contact.bind(c))
		_contacts_box.add_child(card)


## A contact's values changed on its card: re-attach without rebuilding the cards (one holds the
## focus).
func _contacts_changed_soft() -> void:
	if _rig != null and _clip != null:
		_rig.contacts = _clip.contacts
	_edit(func() -> void: pass)


func _draw_contacts(overlay: Control) -> void:
	if _clip == null:
		return
	for c in _clip.contacts:
		if c == null:
			continue
		var t: Transform3D = c.transform
		match c.kind:
			SFContact.Kind.POINT:
				var p: Vector2 = _to_screen(t.origin)
				overlay.draw_polyline(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0), p + Vector2(0, -6)]), CONTACT_COLOUR, 2.0, true)
			SFContact.Kind.LINE:
				var half: float = (c.size.x if c.size.x > 0.0 else CONTACT_DRAW_SIZE) * 0.5
				overlay.draw_line(_to_screen(t * Vector3(-half, 0, 0)), _to_screen(t * Vector3(half, 0, 0)), CONTACT_COLOUR, 3.0, true)
			SFContact.Kind.PLANE:
				var hx: float = (c.size.x if c.size.x > 0.0 else CONTACT_DRAW_SIZE) * 0.5
				var hz: float = (c.size.y if c.size.y > 0.0 else CONTACT_DRAW_SIZE) * 0.5
				var corners: PackedVector2Array = []
				for corner: Vector3 in [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz), Vector3(-hx, 0, -hz)]:
					corners.append(_to_screen(t * corner))
				overlay.draw_polyline(corners, CONTACT_COLOUR, 1.5, true)
		overlay.draw_string(overlay.get_theme_default_font(), _to_screen(t.origin) + Vector2(6, -6), c.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CONTACT_COLOUR)
