@tool
class_name SFRagdollCard
extends SFFoldCard
## The clip's ragdoll (#22) as one fold card (#196, folded until it is on): the switch that hands the body to physics from the
## playhead's frame, the hit (direction in the view, force, where it lands), how long and how stiff,
## the seed, and baking the result into keys.

signal toggled_on(on: bool)
signal changed_setting(key: StringName, value: Variant)
signal reseed
signal bake_all
signal bake_frame

const HIT_BONES: Array[StringName] = [&"Chest", &"Head", &"Hips", &"RightUpperLeg", &"RightHand"]
const HIT_NAMES: PackedStringArray = ["Chest", "Head", "Hips", "Leg", "Hand"]

var switch: Button
var force_slider: HSlider
var angle_slider: HSlider
var length_slider: HSlider
var damping_slider: HSlider
var bone_picker: OptionButton
var bake_all_button: Button
var bake_frame_button: Button
var _info: Label
var _seed_label: Label
var _values: Dictionary[StringName, Label] = {}
var _syncing: bool = false
var _was_enabled: bool = false


func _init() -> void:
	super("Ragdoll", false, "The body goes limp and falls with physics from a frame (KO, poise break).")


func _ready() -> void:
	var box: VBoxContainer = body
	switch = SFUiKit.button("From this frame", &"bolt", "Hand the body over to physics from the playhead's frame: it keeps the speed it had and falls, with the hit below. Shown on top of the keys until you bake it.", Callable(), &"SFChipButton")
	switch.toggle_mode = true
	switch.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			toggled_on.emit(on))
	add_action(switch)
	_info = SFUiKit.label("", &"SFDimLabel")
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)
	var hit := PanelContainer.new()
	hit.theme_type_variation = &"SFWell"
	box.add_child(hit)
	var grid := GridContainer.new()
	grid.columns = 3
	hit.add_child(grid)
	force_slider = _row(grid, &"hit_force", "Hit", 0.0, 6000.0, 50.0, "Force of the hit (N), pushing for the hit time.", " N")
	angle_slider = _row(grid, &"hit_angle", "Direction", -180.0, 180.0, 5.0, "Where the hit pushes, in the side view: 0° forward, 90° up, 180° back.", "°")
	grid.add_child(SFUiKit.label("Lands on", &"SFDimLabel"))
	bone_picker = OptionButton.new()
	for n in HIT_NAMES:
		bone_picker.add_item(n)
	bone_picker.tooltip_text = "The body part the hit lands on."
	bone_picker.item_selected.connect(func(i: int) -> void:
		if not _syncing:
			changed_setting.emit(&"hit_bone", HIT_BONES[i]))
	grid.add_child(bone_picker)
	grid.add_child(Control.new())
	length_slider = _row(grid, &"length_frames", "Length", 6.0, 120.0, 1.0, "How many frames are simulated.", " fr")
	damping_slider = _row(grid, &"damping", "Stiffness", 0.0, 10.0, 0.1, "Joint friction: higher = stiffer, settles sooner.", "")
	var seed_row := HBoxContainer.new()
	box.add_child(seed_row)
	_seed_label = SFUiKit.label("Seed 1", &"SFDimLabel")
	seed_row.add_child(_seed_label)
	seed_row.add_child(SFUiKit.spacer())
	seed_row.add_child(SFUiKit.button("Try another", &"swap", "Same fall with another small random spin (each seed always gives the same result).", func() -> void: reseed.emit(), &"SFChipButton"))
	SFUiKit.center_row(seed_row)
	var bake_row := HBoxContainer.new()
	box.add_child(bake_row)
	bake_all_button = SFUiKit.button("Bake to keys", &"key", "Write every simulated frame as a key you can keep editing, and switch the ragdoll off.", func() -> void: bake_all.emit(), &"SFChipButton")
	bake_row.add_child(bake_all_button)
	bake_frame_button = SFUiKit.button("Key this frame", &"key", "Keep only the simulated pose on the playhead as a key.", func() -> void: bake_frame.emit(), &"SFChipButton")
	bake_row.add_child(bake_frame_button)


func _row(grid: GridContainer, key: StringName, title: String, from: float, to: float, step: float, tip: String, unit: String) -> HSlider:
	grid.add_child(SFUiKit.label(title, &"SFDimLabel"))
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.tooltip_text = tip
	s.custom_minimum_size.x = SFUiKit.px(120)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(s)
	var value: Label = SFUiKit.label("", &"SFDimLabel")
	value.custom_minimum_size.x = SFUiKit.px(56)
	grid.add_child(value)
	_values[key] = value
	s.value_changed.connect(func(v: float) -> void:
		value.text = ("%d" % roundi(v) if step >= 1.0 else "%.1f" % v) + unit
		if not _syncing:
			changed_setting.emit(key, v))
	return s


## Shows [param settings] (null = none yet); [param available] false when MuJoCo is missing;
## [param frame] the playhead.
func show_settings(settings: SFRagdollSettings, available: bool, frame: int, note: String = "") -> void:
	if switch == null:
		return
	_syncing = true
	var s: SFRagdollSettings = settings if settings != null else SFRagdollSettings.new()
	switch.button_pressed = s.enabled
	switch.disabled = not available
	force_slider.value = s.hit_force
	angle_slider.value = rad_to_deg(atan2(s.hit_direction.y, s.hit_direction.x))
	length_slider.value = s.length_frames
	damping_slider.value = s.damping
	var b: int = HIT_BONES.find(s.hit_bone)
	bone_picker.select(b if b >= 0 else 0)
	_seed_label.text = "Seed %d" % s.seed
	for c: Control in [force_slider, angle_slider, length_slider, damping_slider]:
		(c as HSlider).editable = s.enabled
	bone_picker.disabled = not s.enabled
	bake_all_button.disabled = not s.enabled
	bake_frame_button.disabled = not s.covers(frame)
	set_summary("from frame %d" % s.start_frame if s.enabled else "off")
	if s.enabled and not _was_enabled:
		set_open(true)
	_was_enabled = s.enabled
	if not available:
		_info.text = "Needs MuJoCo (native/stickframe_mujoco) in this editor."
	elif not s.enabled:
		_info.text = "Off. Press the switch on the frame where the body should go limp."
	else:
		_info.text = "Physics from frame %d for %d frames.%s" % [s.start_frame, s.length_frames, (" " + note) if not note.is_empty() else ""]
	_syncing = false
