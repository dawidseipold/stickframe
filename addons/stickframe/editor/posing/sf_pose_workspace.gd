@tool
class_name SFPoseWorkspace
extends HBoxContainer
## The Pose workspace (#12): a stage with the stickman and a side panel.
##
## 2D views (side, other side, front, back) are orthographic: dragging a joint turns the bone it
## ends in the view plane ([SFPoseRig]). The 3D view orbits freely; there a click on a joint shows
## three rings in that bone's own axes (never the camera's), and a ring under the cursor wins over
## a joint behind it. A drag keeps going when the cursor leaves the stage (the stage keeps the mouse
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

const VIEW_NAMES: PackedStringArray = ["Side", "Other side", "Front", "Back", "3D", "Top"]
const PREVIEW_NAMES: PackedStringArray = ["Off", "Pixels only", "Overlay", "Corner"]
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
	&"RightLowerLeg": "Right knee", &"RightFoot": "Right foot", &"RightToes": "Right ball of the foot", &"RightToeTip": "Right toe tip (bends the toes)",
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
@export var timeline_height: float = 330.0
@export var settings: SFPosingSettings
## Gravity, strengths and the mass table for the balance and force readouts.
@export var physics_tuning: SFPhysicsTuning
## How far each joint turns (#93).
@export var joint_limits: SFJointLimits

var _stage: Control
var _viewport: SubViewport
var _camera: Camera3D
var _stickman: SFStickman
var _rig: SFPoseRig
var _status: Label
var _pin_boxes: Dictionary[StringName, CheckBox] = {}
var _character_list: OptionButton
var _view_buttons: Array[Button] = []

var _view: View = View.SIDE
var _focus: Vector3 = Vector3.ZERO
var _zoom: float = 1.0

var _hover: StringName = &""
var _hover_ring: int = -1
var _selected: StringName = &""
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

var _undo: Array[SFPose] = []
var _redo: Array[SFPose] = []
var _file_dialog: FileDialog
var _carried_pose: SFPose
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
var _ease_parts: Dictionary[StringName, OptionButton] = {}
var _release_slider: HSlider
var _release_label: Label
var _catch_slider: HSlider
var _catch_label: Label
var _inbetween_label: Label
var _forces_label: Label
var _weapon_box: VBoxContainer
var _reference: SFPoseReference
var _reference_dialog: FileDialog
var _reference_controls: Array[Control] = []

# Timeline (#14).
var _clip: SFAnimation
var _timeline: SFTimeline
var _frame_label: Label
var _hold_spin: SpinBox
var _rate_spin: SpinBox
var _marker_kind: OptionButton
var _stepped_box: CheckBox
var _play_button: Button
var _motion_label: Label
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
	if pixel_look == null:
		pixel_look = SFPixelLook.new()
	_focus = Vector3(0, focus_height, 0)
	_free.focus = _focus
	_free.distance = camera_distance
	_build_stage()
	_build_panel()
	_load_presets()
	_set_view(View.SIDE)
	new_clip()


# --- Building the UI ------------------------------------------------------------------------------

func _build_stage() -> void:
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	# Stage above, timeline below; the split can be dragged.
	var left := VSplitContainer.new()
	left.name = "Left"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(left)
	left.add_child(_stage)
	var bottom := VBoxContainer.new()
	bottom.name = "TimelineArea"
	bottom.custom_minimum_size.y = timeline_height
	left.add_child(bottom)
	_build_timeline(bottom)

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


func _build_panel() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(230, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)

	_section(panel, "Character")
	_character_list = OptionButton.new()
	_character_list.tooltip_text = "Character to pose."
	_character_list.item_selected.connect(_on_character_selected)
	panel.add_child(_character_list)

	_section(panel, "View")
	var views := GridContainer.new()
	views.columns = 2
	panel.add_child(views)
	for i in VIEW_NAMES.size():
		var b := Button.new()
		b.text = VIEW_NAMES[i]
		b.toggle_mode = true
		b.tooltip_text = "3D: orbit with the middle mouse button, fly with the right button + W A S D, turn a joint with its rings." if i == View.FREE_3D else "Drag a joint to turn the bone it ends in this plane. Bone lengths and depth stay."
		b.pressed.connect(_set_view.bind(i))
		views.add_child(b)
		_view_buttons.append(b)
	_button(panel, "Frame (F)", "Frame the selected joint, or the whole figure when nothing is selected.", frame_selection)
	var grid_box := CheckBox.new()
	grid_box.text = "Grid"
	grid_box.button_pressed = true
	grid_box.tooltip_text = "Ground grid: a line every half metre; red = the facing axis (+X), blue = the right side (+Z)."
	grid_box.toggled.connect(func(on: bool) -> void: _grid.visible = on)
	panel.add_child(grid_box)
	var preview_label := Label.new()
	preview_label.text = "Pixel look (Tab)"
	panel.add_child(preview_label)
	_preview_list = OptionButton.new()
	for name in PREVIEW_NAMES:
		_preview_list.add_item(name)
	_preview_list.tooltip_text = "Show the character in the game's pixel look: alone, over the clay, or in a corner. Tab switches it on and off."
	_preview_list.item_selected.connect(func(i: int) -> void: set_preview(i))
	panel.add_child(_preview_list)

	_section(panel, "Pins")
	for end: StringName in SFPoseRig.LIMBS:
		var box := CheckBox.new()
		box.text = _nice(end)
		box.tooltip_text = "Keep this %s in place while the rest moves (right click on it in the stage does the same)." % _nice(end).to_lower()
		box.toggled.connect(_on_pin_toggled.bind(end))
		panel.add_child(box)
		_pin_boxes[end] = box

	_section(panel, "Pose")
	_button(panel, "Undo", "Ctrl+Z", _undo_step)
	_button(panel, "Redo", "Ctrl+Shift+Z", _redo_step)
	_button(panel, "Mirror", "Swap left and right.", _edit.bind(func() -> void: _rig.mirror()))
	_button(panel, "Reset joint", "Put the selected joint's bone back to its rest rotation.", _reset_selected)
	_button(panel, "Reset pose", "Back to the rest pose, no pins.", _edit.bind(func() -> void: _rig.reset_all()))
	_button(panel, "Put on ground", "Move the figure so the lowest sole touches the ground.", _edit.bind(func() -> void: _rig.put_on_ground()))
	var limits_box := CheckBox.new()
	limits_box.text = "Joint limits"
	limits_box.button_pressed = _use_limits
	limits_box.tooltip_text = "Joints only turn as far as a body can: no knee bending forward or sideways, no foot or knee twisted round. Pinned arms and legs bend at the elbow or knee."
	limits_box.toggled.connect(set_use_limits)
	panel.add_child(limits_box)
	_button(panel, "Fix joints", "Bring every joint of this pose inside its limits (for poses made before the limits or with them off).", _edit.bind(func() -> void: _rig.limit_pose()))
	var hips_label := Label.new()
	hips_label.text = "Hips handle (Shift: the other)"
	panel.add_child(hips_label)
	var hips_list := OptionButton.new()
	hips_list.add_item("Moves the whole figure")
	hips_list.add_item("Moves only the hips")
	hips_list.tooltip_text = "Only the hips: the pelvis and legs move, the chest and head stay (the back bends), pinned hands and feet stay. In 3D the hips' rings then tilt the pelvis without turning the chest."
	hips_list.item_selected.connect(func(i: int) -> void: _hips_mode = i as HipsMode)
	panel.add_child(hips_list)
	_button(panel, "Save pose…", "Save as an SFPose resource (.tres).", _open_file_dialog.bind(true))
	_button(panel, "Load pose…", "Load an SFPose resource.", _open_file_dialog.bind(false))

	_section(panel, "Balance and forces")
	var forces_box := CheckBox.new()
	forces_box.text = "Show centre of mass and forces"
	forces_box.button_pressed = _show_forces
	forces_box.tooltip_text = "Centre of mass (weapon included) over the support area of the feet, the load on each foot, and joints coloured by effort (share of their strength)."
	forces_box.toggled.connect(func(on: bool) -> void:
		_show_forces = on
		_redraw())
	panel.add_child(forces_box)
	_button(panel, "Balance", "Move the hips so the centre of mass is over the middle of the feet. Feet stay where they are.", _edit.bind(func() -> void: _statics.balance()))
	_button(panel, "Feet flat on ground", "Put every foot near the ground flat on it and pin it there.", _edit.bind(func() -> void: _rig.put_feet_flat(settings.contact_tolerance * 3.0)))
	_forces_label = Label.new()
	_forces_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_forces_label)

	_section(panel, "Motion (whole clip)")
	_motion_label = Label.new()
	_motion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_motion_label.text = "Add two keys to see forces over time."
	panel.add_child(_motion_label)

	_section(panel, "Flight (jump)")
	_flight_label = Label.new()
	_flight_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flight_label.text = "Not in the air here."
	panel.add_child(_flight_label)
	_flight_mode = OptionButton.new()
	_flight_mode.add_item("Fit to keys", SFKey.FlightMode.FIT_KEYS)
	_flight_mode.add_item("Momentum", SFKey.FlightMode.MOMENTUM)
	_flight_mode.add_item("Landing spot", SFKey.FlightMode.LANDING_SPOT)
	_flight_mode.tooltip_text = "Fit to keys: an arc in the take-off direction that lands on your landing key, on its frame; the frames between spread along it (gravity of the arc is cheated to fit).\nMomentum: keeps the take-off velocity, game gravity; the ghost shows where he really lands.\nLanding spot: hits your landing key's spot with game gravity; take-off speed and landing frame follow."
	_flight_mode.item_selected.connect(func(index: int) -> void: set_flight_mode(_flight_mode.get_item_id(index)))
	panel.add_child(_flight_mode)
	_flight_fix_button = _button(panel, "Move landing key here", "Move the landing key (and every key after it) to where and when the arc lands.", move_landing_key)
	_sync_flight_panel()

	_build_inbetween_panel(panel)

	_section(panel, "Weapon")
	_weapon_box = VBoxContainer.new()
	panel.add_child(_weapon_box)

	_section(panel, "Reference photo")
	_button(panel, "Load photo…", "Show a photo under the character in the 2D views, to match joints and pin them.", _open_reference_dialog)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var front_box := CheckBox.new()
	front_box.text = "In front"
	front_box.tooltip_text = "Draw the photo over the character instead of behind it."
	front_box.toggled.connect(func(on: bool) -> void: _reference.in_front = on)
	row.add_child(front_box)
	var flip_box := CheckBox.new()
	flip_box.text = "Flip"
	flip_box.tooltip_text = "Mirror the photo left to right."
	flip_box.toggled.connect(func(on: bool) -> void: _reference.mirrored = on)
	row.add_child(flip_box)
	_reference_controls.append(front_box)
	_reference_controls.append(flip_box)
	_reference_controls.append(_slider(panel, "Opacity", 0.0, 1.0, 0.01, _reference.opacity, func(v: float) -> void: _reference.opacity = v))
	_reference_controls.append(_slider(panel, "Height (m)", 0.2, 6.0, 0.01, _reference.picture_height, func(v: float) -> void: _reference.picture_height = v))
	_reference_controls.append(_slider(panel, "Offset X (m)", -3.0, 3.0, 0.01, 0.0, func(v: float) -> void: _reference.offset_m = Vector2(v, _reference.offset_m.y)))
	_reference_controls.append(_slider(panel, "Offset Y (m)", -3.0, 3.0, 0.01, 0.0, func(v: float) -> void: _reference.offset_m = Vector2(_reference.offset_m.x, v)))
	_button(panel, "Remove photo", "Take the reference photo away.", func() -> void:
		_reference.clear()
		_sync_reference())
	_sync_reference()

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.modulate = Color(1, 1, 1, 0.7)
	panel.add_child(_status)


## Inbetween modes (#96): how the pose moves from the key at or before the playhead to the next
## key, for the whole pose and per body part, and when the second hand lets go or grabs.
func _build_inbetween_panel(panel: Control) -> void:
	_section(panel, "Inbetweens (this key → next)")
	_inbetween_label = Label.new()
	_inbetween_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inbetween_label.modulate = Color(1, 1, 1, 0.7)
	panel.add_child(_inbetween_label)
	var grid := GridContainer.new()
	grid.columns = 2
	panel.add_child(grid)
	var whole_label := Label.new()
	whole_label.text = "Whole pose"
	grid.add_child(whole_label)
	_ease_whole = OptionButton.new()
	for mode: StringName in SFEasing.MODES:
		_ease_whole.add_item(SFEasing.MODE_NAMES[mode])
	_ease_whole.tooltip_text = "How the inbetweens move to the next key: even steps, slow at both keys, starting slow, or ending slow."
	_ease_whole.item_selected.connect(func(i: int) -> void: set_spacing(&"", SFEasing.MODES[i]))
	grid.add_child(_ease_whole)
	for part: StringName in SFEasing.PARTS:
		var label := Label.new()
		label.text = SFEasing.PART_NAMES[part]
		grid.add_child(label)
		var list := OptionButton.new()
		list.add_item("Like the whole pose")
		for mode: StringName in SFEasing.MODES:
			list.add_item(SFEasing.MODE_NAMES[mode])
		list.tooltip_text = "Own inbetween mode for the %s, e.g. one arm smooth while a leg eases in." % SFEasing.PART_NAMES[part].to_lower()
		list.item_selected.connect(func(i: int) -> void: set_spacing(part, &"" if i == 0 else SFEasing.MODES[i - 1]))
		grid.add_child(list)
		_ease_parts[part] = list
	_release_label = Label.new()
	panel.add_child(_release_label)
	_release_slider = HSlider.new()
	_release_slider.max_value = 1.0
	_release_slider.step = 0.01
	_release_slider.tooltip_text = "This key has the second hand on the weapon and the next one doesn't: where on the way it lets go. It then moves to its pose in the next key."
	_release_slider.value_changed.connect(func(v: float) -> void: set_hand_timing(v, NAN))
	panel.add_child(_release_slider)
	_catch_label = Label.new()
	panel.add_child(_catch_label)
	_catch_slider = HSlider.new()
	_catch_slider.max_value = 1.0
	_catch_slider.step = 0.01
	_catch_slider.tooltip_text = "The next key has the second hand on the weapon and this one doesn't: where on the way the hand reaches the weapon and holds on."
	_catch_slider.value_changed.connect(func(v: float) -> void: set_hand_timing(NAN, v))
	panel.add_child(_catch_slider)
	_sync_inbetween_panel()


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
	controls.append_array(_ease_parts.values())
	for c in controls:
		if c is BaseButton:
			(c as BaseButton).disabled = key == null
		elif c is Range:
			(c as Range).editable = key != null
	_inbetween_label.text = "Frames %d → next key." % key.frame if key != null else "Put a key first."
	if key == null:
		return
	_ease_whole.select(maxi(SFEasing.MODES.find(SFEasing.mode_of(key, &"")), 0))
	for part: StringName in _ease_parts:
		var own: StringName = key.part_spacing.get(part, &"")
		_ease_parts[part].select(SFEasing.MODES.find(own) + 1 if SFEasing.MODES.has(own) else 0)
	_release_slider.set_value_no_signal(key.release_at)
	_catch_slider.set_value_no_signal(key.catch_at)
	_release_label.text = "Second hand lets go at %d %%" % roundi(key.release_at * 100.0)
	_catch_label.text = "Second hand grabs at %d %%" % roundi(key.catch_at * 100.0)


func _section(parent: Control, title: String) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.55))
	parent.add_child(HSeparator.new())
	parent.add_child(label)


## A labelled slider with its value; returns the slider.
func _slider(parent: Control, text: String, from: float, to: float, step: float, value: float, on_change: Callable) -> HSlider:
	var label := Label.new()
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = step
	slider.value = value
	slider.tooltip_text = text
	var show_value := func(v: float) -> void: label.text = "%s: %.2f" % [text, v]
	show_value.call(value)
	slider.value_changed.connect(func(v: float) -> void:
		show_value.call(v)
		on_change.call(v))
	parent.add_child(slider)
	return slider


func _button(parent: Control, text: String, tooltip: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


# --- Character ------------------------------------------------------------------------------------

func _load_presets() -> void:
	_character_list.clear()
	var dir := DirAccess.open(PRESET_DIR)
	if dir == null:
		push_warning("SFPoseWorkspace: no presets in %s." % PRESET_DIR)
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file in files:
		if file.ends_with(".tres"):
			_character_list.add_item(file.get_basename().capitalize())
			_character_list.set_item_metadata(_character_list.item_count - 1, PRESET_DIR.path_join(file))
	if _character_list.item_count > 0:
		_character_list.select(0)
		_on_character_selected(0)


func _on_character_selected(index: int) -> void:
	var character: SFCharacter = SFData.load_resource(_character_list.get_item_metadata(index)) as SFCharacter
	set_character(character)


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
	_grips = SFGripRig.new(_rig, model)
	_statics = SFPoseStatics.new(_rig, _grips, model, _stickman.character.body, physics_tuning)
	_apply_clay()
	if _clip != null:
		detect_flights()  # contacts depend on the body
	if pose != null:
		_apply(pose)
	_build_weapon_panel()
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


# --- Views and camera -----------------------------------------------------------------------------

func _set_view(view: int) -> void:
	_view = view as View
	for i in _view_buttons.size():
		_view_buttons[i].set_pressed_no_signal(i == view)
	_update_camera()
	if _view == View.FREE_3D:
		_status.text = "3D view. Left drag: pose. Middle drag: orbit (Shift: pan). Hold right: look, W A S D Q E fly. Wheel: zoom. F: frame. Numpad 1/3/7: front/side/top. Tab: pixel look."
	else:
		_status.text = "%s view. Left drag: pose. Right click hand/foot: pin. Middle drag: pan. Wheel: zoom. F: frame. Numpad 5: 3D. Tab: pixel look." % VIEW_NAMES[view]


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
		_redraw()
		return
	if not _dragging.is_empty():
		_shift_held = mm.shift_pressed
		var start: Vector3 = _handle_pos(_dragging)
		_drag_to(_dragging, _mouse_on_plane(mm.position, start), (_skeleton_xform().basis.inverse() * _view_normal()).normalized())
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


## Body handles plus one per hand that holds a weapon with a grip (e.g. "RightHandWeapon").
func _handles() -> Array[StringName]:
	var out: Array[StringName] = _rig.get_handles()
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


# --- Rings (3D view) ------------------------------------------------------------------------------

## Frame the rings turn: the weapon's grip frame, or the bone the selected joint turns.
func _ring_frame() -> Transform3D:
	var hand: StringName = _weapon_hand(_selected)
	if not hand.is_empty():
		return _grips.get_grip_transform(hand)
	return _rig.get_bone_transform(_ring_bone())


func _ring_rotate(axis: int, angle: float) -> void:
	var hand: StringName = _weapon_hand(_selected)
	if not hand.is_empty():
		_grips.rotate(hand, _axis_vector(axis), angle)
	elif _selected == SFPoseRig.HIPS and _hips_mode == HipsMode.HIPS_ONLY:
		_rig.tilt_hips(_rig.get_bone_transform(SFPoseRig.HIPS).basis.orthonormalized() * _axis_vector(axis), angle)
	elif axis == 1 and _ring_bone() in [&"Spine", &"Chest", &"UpperChest"]:
		_rig.twist_torso(angle)  # turning the chest spreads over the whole back
	else:
		_rig.rotate_bone(_ring_bone(), _axis_vector(axis), angle)


func _ring_bone() -> StringName:
	if _selected == SFPoseRig.HIPS:
		return SFPoseRig.HIPS
	return _rig.get_turned_bone(_selected)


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
	# Flight arc (centre of mass, one dot per frame) and the ghost of where he really lands.
	if _flight_arc.size() > 1:
		var arc_colour := Color(0.45, 0.75, 1.0, 0.9)
		for i in _flight_arc.size() - 1:
			overlay.draw_line(_to_screen(_flight_arc[i]), _to_screen(_flight_arc[i + 1]), Color(arc_colour, 0.4), 1.0, true)
			overlay.draw_circle(_to_screen(_flight_arc[i]), 2.5, arc_colour)
	for i in range(0, _flight_ghost.size() - 1, 2):
		overlay.draw_dashed_line(_to_screen(_flight_ghost[i]), _to_screen(_flight_ghost[i + 1]), Color(0.45, 0.75, 1.0, 0.8), 2.0, 5.0)
	# Bones as lines between handles, so the joints read on top of the clay.
	for h: StringName in SFPoseRig.TURNS:
		var bone: StringName = SFPoseRig.TURNS[h]
		var skeleton: Skeleton3D = _stickman.get_skeleton()
		if skeleton.find_bone(String(h)) >= 0 and skeleton.find_bone(String(bone)) >= 0:
			overlay.draw_line(_to_screen(_rig.get_handle_position(h)), _to_screen(_rig.get_bone_transform(bone).origin), Color(1, 1, 1, 0.25), 1.0, true)
	var efforts: Dictionary = _draw_forces(overlay, font) if _show_forces and _statics != null else {}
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
	# Readout.
	var lines: PackedStringArray = []
	lines.append("Mass %.0f kg (weapon %.0f kg), gravity %.1f×" % [_statics.get_total_mass(), _weapon_total(), physics_tuning.gravity_scale])
	if poly.size() >= 3:
		lines.append(("Balanced, %.0f cm inside" if margin >= 0.0 else "Falls: centre of mass %.0f cm outside the feet") % (absf(margin) * 100.0))
	else:
		lines.append("No support area (in the air or on one edge)")
	var sorted: Array = loads.keys()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return loads[a][&"effort"] > loads[b][&"effort"])
	for i in mini(4, sorted.size()):
		var j: StringName = sorted[i]
		lines.append("%s: %.0f N·m, %d%% of strength" % [_nice(j), loads[j][&"torque"], roundi(loads[j][&"effort"] * 100.0)])
	var jump: Dictionary = _statics.get_jump_estimate()
	if jump[&"push"] > 0.01:
		lines.append("Jump from this crouch: ~%.1f m (push %.0f cm)" % [jump[&"height"], jump[&"push"] * 100.0])
	_forces_label.text = "\n".join(lines)
	return efforts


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
		c.queue_free()
	_weapon_sliders.clear()
	_stretch_sliders.clear()
	if _grips == null:
		return
	_build_stretch_panel()
	if _grips.get_hands().is_empty():
		var none := Label.new()
		none.text = "No weapon grip on this character (fixed to the arm)."
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_weapon_box.add_child(none)
		return
	for hand: StringName in _grips.get_hands():
		var zone: Vector2 = _grips.get_zone(hand)
		var title := Label.new()
		title.text = "%s: drag the diamond to turn it" % _nice(hand)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_weapon_box.add_child(title)
		var slide: HSlider = _slider(_weapon_box, "Held at (m)", zone.x, zone.y, 0.005, _grips.get_slide(hand), func(v: float) -> void:
			_grips.set_slide(hand, v)
			_redraw())
		slide.drag_started.connect(_push_undo)
		slide.drag_ended.connect(func(_c: bool) -> void: _pose_edited())
		var row := HBoxContainer.new()
		_weapon_box.add_child(row)
		_button(row, "Roll 90°", "Turn the weapon a quarter about its handle.", func() -> void:
			_edit(func() -> void: _grips.rotate(hand, _grips.get_handle_axis(hand), PI / 2.0)))
		_button(row, "Reverse", "Reverse grip: the weapon leaves the other side of the fist.", func() -> void:
			_edit(func() -> void: _grips.rotate(hand, _reverse_axis(hand), PI)))
		_button(row, "Reset", "Back to the weapon's rest grip.", func() -> void:
			_edit(func() -> void:
				_grips.set_rotation(hand, Quaternion.IDENTITY)
				_grips.set_slide(hand, 0.0)))
		var over: Button = _button(row, "Hand over", "Pass the weapon to the other hand without moving it: that hand goes to the weapon and is pinned there.", func() -> void:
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
		var two := CheckBox.new()
		two.text = "Second hand on it"
		two.tooltip_text = "The other hand holds the same grip zone and follows the weapon. Drag that hand to slide it along the handle."
		two.disabled = not _grips.can_support(hand)
		two.toggled.connect(func(on: bool) -> void:
			_push_undo()
			_grips.set_support(hand, on)
			_sync_pins()
			_sync_weapon_panel()
			_pose_edited()
			_redraw())
		_weapon_box.add_child(two)
		var support: HSlider = _slider(_weapon_box, "Second hand at (m)", zone.x, zone.y, 0.005, _grips.get_support(hand), func(v: float) -> void:
			if _grips.is_supported(hand):
				_grips.set_support(hand, true, v)
				_redraw())
		support.drag_started.connect(_push_undo)
		support.drag_ended.connect(func(_c: bool) -> void: _pose_edited())
		_weapon_sliders[hand] = [slide, two, support]
	_sync_weapon_panel()


## Length sliders for the weapons' stretch zones (#94): the change is kept in the pose, so a key can
## grow a blade for a special attack; between keys it blends.
func _build_stretch_panel() -> void:
	for hand: StringName in _grips.get_stretch_hands():
		for zone in _grips.get_stretch_zones(hand):
			var zone_name: String = zone.name
			var title: String = "%s %s length (m)" % [_nice(hand), zone_name]
			var slider: HSlider = _slider(_weapon_box, title, minf(zone.min_length, zone.max_length), maxf(zone.min_length, zone.max_length), 0.005, _grips.get_length(hand, zone_name), func(v: float) -> void:
				_grips.set_length(hand, zone_name, v)
				_statics.reload_weapons()
				_redraw())
			slider.tooltip_text = "Length of the weapon's \"%s\" stretch zone in this pose (the character's own: %.2f m). Keys blend it." % [zone_name, _grips.get_base_length(hand, zone_name)]
			slider.drag_started.connect(_push_undo)
			slider.drag_ended.connect(func(_c: bool) -> void:
				_sync_weapon_panel()
				_pose_edited())
			_stretch_sliders[[hand, zone_name]] = [slider, _weapon_box.get_child(slider.get_index() - 1), title]


func _sync_weapon_panel() -> void:
	if _grips == null:
		return
	for k: Array in _stretch_sliders:
		var length: float = _grips.get_length(k[0], k[1])
		(_stretch_sliders[k][0] as HSlider).set_value_no_signal(length)
		(_stretch_sliders[k][1] as Label).text = "%s: %.2f" % [_stretch_sliders[k][2], length]
	for hand: StringName in _weapon_sliders:
		var controls: Array = _weapon_sliders[hand]
		# A stretched handle has a longer grip zone (#94).
		var zone: Vector2 = _grips.get_zone(hand)
		for slider: HSlider in [controls[0], controls[2]]:
			slider.min_value = zone.x
			slider.max_value = zone.y
		(controls[0] as HSlider).set_value_no_signal(_grips.get_slide(hand))
		(controls[1] as CheckBox).set_pressed_no_signal(_grips.is_supported(hand))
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
	var bar := HFlowContainer.new()
	bar.name = "TimelineBar"
	parent.add_child(bar)
	_play_button = _tool(bar, "Play", "Play the clip on its holds (Space).", toggle_play)
	_tool(bar, "|<", "First frame (Home).", func() -> void: set_frame(0))
	_tool(bar, "<", "Previous frame (Left).", func() -> void: set_frame(_timeline.frame - 1))
	_tool(bar, ">", "Next frame (Right).", func() -> void: set_frame(_timeline.frame + 1))
	_tool(bar, "<K", "Previous key (Shift+Left).", func() -> void: _jump_key(-1))
	_tool(bar, "K>", "Next key (Shift+Right).", func() -> void: _jump_key(1))
	_frame_label = Label.new()
	_frame_label.custom_minimum_size.x = 190
	bar.add_child(_frame_label)
	bar.add_child(VSeparator.new())
	_tool(bar, "Key", "Keep the current pose as a key on this frame (K). Editing the pose on a key updates it.", set_key.bind(SFKey.Kind.KEY))
	_tool(bar, "Breakdown", "Keep the current pose as a breakdown: an extra pose that shapes the arc between keys.", set_key.bind(SFKey.Kind.BREAKDOWN))
	_tool(bar, "Delete key", "Remove the key on this frame (Delete). Events bound to it are reported, not dropped.", delete_key)
	bar.add_child(VSeparator.new())
	var hold_label := Label.new()
	hold_label.text = "Hold"
	bar.add_child(hold_label)
	for n in [1, 2, 3]:
		_tool(bar, "%ds" % n, "From this key on, a new drawing every %d frame%s." % [n, "" if n == 1 else "s"], set_hold.bind(n))
	_hold_spin = SpinBox.new()
	_hold_spin.min_value = 1
	_hold_spin.max_value = 12
	_hold_spin.tooltip_text = "Frames each drawing of this key's section stays on screen."
	_hold_spin.value_changed.connect(func(v: float) -> void: set_hold(roundi(v)))
	bar.add_child(_hold_spin)
	bar.add_child(VSeparator.new())
	_tool(bar, "+frame", "Insert a frame here: everything after moves one frame later.", func() -> void: shift_frames(1))
	_tool(bar, "-frame", "Remove a frame here: everything after moves one frame earlier.", func() -> void: shift_frames(-1))
	_marker_kind = OptionButton.new()
	for kind in MARKER_KINDS:
		_marker_kind.add_item(kind)
	_marker_kind.tooltip_text = "Phase marker to add."
	bar.add_child(_marker_kind)
	_tool(bar, "Marker", "Put the chosen phase marker on this frame (again removes it).", add_marker)
	bar.add_child(VSeparator.new())
	var rate_label := Label.new()
	rate_label.text = "Drawings/s"
	bar.add_child(rate_label)
	_rate_spin = SpinBox.new()
	_rate_spin.min_value = 1
	_rate_spin.max_value = 60
	_rate_spin.value = SFAnimation.DEFAULT_AUTHORING_RATE
	_rate_spin.tooltip_text = "Authoring rate of this clip. The game always runs at 60 ticks/s."
	_rate_spin.value_changed.connect(func(v: float) -> void:
		if _clip != null and _clip.authoring_rate != roundi(v):
			_clip.authoring_rate = roundi(v)
			_clip_changed())
	bar.add_child(_rate_spin)
	_stepped_box = CheckBox.new()
	_stepped_box.text = "Holds"
	_stepped_box.button_pressed = true
	_stepped_box.tooltip_text = "Show held drawings (stepped, as in the game). Off: smooth motion between keys."
	_stepped_box.toggled.connect(func(_on: bool) -> void: _show_frame())
	bar.add_child(_stepped_box)
	bar.add_child(VSeparator.new())
	_tool(bar, "New clip", "Start an empty clip.", new_clip)
	_tool(bar, "Save clip…", "Save the clip as an SFAnimation resource (.tres).", _open_clip_dialog.bind(true))
	_tool(bar, "Load clip…", "Load an SFAnimation resource.", _open_clip_dialog.bind(false))

	var scroll := ScrollContainer.new()
	scroll.name = "TimelineScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	_timeline = SFTimeline.new()
	_timeline.name = "Timeline"
	_timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline.frame_changed.connect(_on_timeline_frame)
	_timeline.key_moved.connect(func(_id: int, _f: int) -> void: _clip_changed())
	_timeline.gui_input.connect(func(e: InputEvent) -> void:
		var k := e as InputEventKey
		if k != null and _on_timeline_key(k):
			_timeline.accept_event())
	scroll.add_child(_timeline)


func _tool(parent: Control, text: String, tooltip: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func get_timeline() -> SFTimeline:
	return _timeline


func get_clip() -> SFAnimation:
	return _clip


## Starts an empty clip at the authoring rate from [constant SFAnimation.DEFAULT_AUTHORING_RATE].
func new_clip() -> void:
	var clip := SFAnimation.new()
	clip.id = &"untitled"
	set_clip(clip)


## Edits [param clip] on the timeline; the stage shows its first frame.
func set_clip(clip: SFAnimation) -> void:
	stop()
	_clip = clip
	_timeline.animation = clip
	_rate_spin.set_value_no_signal(clip.authoring_rate)
	_timeline.frame = 0
	detect_flights()
	_show_frame()
	_clip_changed()


## Moves the playhead; the stage shows the clip's pose there (if the clip has keys).
func set_frame(f: int) -> void:
	_timeline.frame = maxi(f, 0)
	_show_frame()


func _on_timeline_frame(_f: int) -> void:
	_show_frame()


func _show_frame() -> void:
	if _clip == null:
		return
	var key: SFKey = _clip.key_at(_timeline.frame)
	if _rig != null and not _clip.keys.is_empty():
		var pose: SFPose = SFClipTiming.sample(_clip, _timeline.frame, _stepped_box.button_pressed, _rig.skeleton, _flight_point(), _gravity())
		_update_flight()
		if pose != null:
			_apply(pose)
			_sync_pins()
	_timeline.selected_key = key.id if key != null else SFTimeline.NO_KEY
	if key != null:
		_hold_spin.set_value_no_signal(key.hold)
	_sync_inbetween_panel()
	_update_frame_label()
	_redraw()


func _update_frame_label() -> void:
	var f: int = _timeline.frame
	var length: int = SFClipTiming.get_length_frames(_clip)
	var tick: int = SFClipTiming.frame_to_tick(f, _clip.authoring_rate)
	var key: SFKey = _clip.key_at(f)
	var where: String = ("key, %ds" % key.hold) if key != null and key.kind == SFKey.Kind.KEY else ("breakdown, %ds" % key.hold if key != null else "between keys")
	_frame_label.text = "Frame %d / %d  ·  tick %d  ·  %s" % [f, length, tick, where]


## Keeps the current pose as a key (or breakdown) on the playhead's frame; replaces the pose of a
## key already there.
func set_key(kind: SFKey.Kind = SFKey.Kind.KEY) -> SFKey:
	if _rig == null or _clip == null:
		return null
	var key: SFKey = _clip.key_at(_timeline.frame)
	if key == null:
		key = SFKey.new()
		key.frame = _timeline.frame
		var before: Dictionary = SFClipTiming.get_segment(_clip, _timeline.frame)
		key.hold = (before[&"a"] as SFKey).hold if before[&"a"] != null else 1
		_clip.add_key(key)
	key.kind = kind
	key.pose = _capture()
	_measure_airborne(key)
	_timeline.selected_key = key.id
	_hold_spin.set_value_no_signal(key.hold)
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
	key.hold = clampi(frames, 1, 12)
	_hold_spin.set_value_no_signal(key.hold)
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


func add_marker() -> void:
	if _clip == null:
		return
	var kind := StringName(MARKER_KINDS[_marker_kind.selected])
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
	_play_start_frame = _timeline.frame if _timeline.frame < SFClipTiming.get_length_frames(_clip) else 0
	_play_button.text = "Pause"


func stop() -> void:
	_playing = false
	if _play_button != null:
		_play_button.text = "Play"


func is_playing() -> bool:
	return _playing


func _process(delta: float) -> void:
	_process_fly(delta)
	if _playing:
		_clock.advance_seconds(delta)
		var length: int = SFClipTiming.get_length_frames(_clip)
		var start_tick: int = SFClipTiming.frame_to_tick(_play_start_frame, _clip.authoring_rate)
		var tick: int = (start_tick + _clock.tick_index) % maxi(SFClipTiming.get_length_ticks(_clip), 1)
		var f: int = mini(floori(SFClipTiming.tick_to_frame(tick, _clip.authoring_rate) + 1e-6), length - 1)
		if f != _timeline.frame:
			set_frame(f)
	if _analysis_dirty and not _playing:
		_analysis_wait -= delta
		if _analysis_wait <= 0.0:
			analyse_motion()


## The pose changed by hand: on a key, the key takes the new pose.
func _pose_edited() -> void:
	if _clip == null or _rig == null:
		return
	var key: SFKey = _clip.key_at(_timeline.frame)
	if key != null:
		key.pose = _capture()
		_measure_airborne(key)
		_clip_changed()
	elif not _clip.keys.is_empty():
		_status.text = "Between keys: press Key (K) to keep this pose, or it is lost when the playhead moves."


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
	_timeline.queue_redraw()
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
		_timeline.warnings = []
		_motion_label.text = "Add two keys to see forces over time."
		return _analysis
	_analysis = SFMotionAnalysis.new(_statics).analyse(_clip)
	_timeline.charts = _analysis[&"charts"]
	_timeline.warnings = _analysis[&"warnings"]
	_motion_label.text = "\n".join(SFMotionAnalysis.summary(_analysis))
	_redraw()
	return _analysis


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
	_clip_dialog.popup_centered_ratio(0.6)


func _on_clip_file_selected(path: String) -> void:
	if _clip_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		if _clip.id == &"untitled":
			_clip.id = StringName(path.get_file().get_basename())
		var err: Error = SFData.save_resource(_clip, path)
		_status.text = "Saved %s." % path if err == OK else "Could not save %s (error %d)." % [path, err]
		return
	var clip: SFAnimation = SFData.load_resource(path) as SFAnimation
	if clip == null:
		_status.text = "%s is not a clip." % path
		return
	set_clip(clip)
	_status.text = "Loaded %s." % path


# --- Pins, undo, file ----------------------------------------------------------------------------

func _on_pin_toggled(on: bool, end: StringName) -> void:
	if _rig == null:
		return
	_push_undo()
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
	for end: StringName in _pin_boxes:
		_pin_boxes[end].set_pressed_no_signal(_rig != null and _rig.is_pinned(end))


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
	var bone: StringName = _ring_bone()
	if not bone.is_empty():
		_edit(func() -> void: _rig.reset_bone(bone))


func _push_undo() -> void:
	_undo.append(_capture())
	_redo.clear()


func _undo_step() -> void:
	if _undo.is_empty() or _rig == null:
		return
	_redo.append(_capture())
	_apply(_undo.pop_back())
	_sync_pins()
	_pose_edited()
	_redraw()


func _redo_step() -> void:
	if _redo.is_empty() or _rig == null:
		return
	_undo.append(_capture())
	_apply(_redo.pop_back())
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
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_selected(path: String) -> void:
	if _file_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		var err: Error = ResourceSaver.save(_capture(), path)
		_status.text = "Saved %s." % path if err == OK else "Could not save %s (error %d)." % [path, err]
		return
	var pose: SFPose = SFData.load_resource(path) as SFPose
	if pose == null:
		_status.text = "%s is not a pose." % path
		return
	_push_undo()
	_apply(pose)
	_sync_pins()
	_pose_edited()
	_redraw()
	_status.text = "Loaded %s." % path


static func _nice(handle: StringName) -> String:
	return JOINT_NAMES.get(handle, String(handle).capitalize())
