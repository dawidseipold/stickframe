@tool
class_name SFPhysicsCard
extends VBoxContainer
## The physics layer (#21) as fold cards (#196): the layer (the blend on the playhead's frame, a point
## on the clip's blend curve; per body part how much physics it takes, how fast it follows the keys
## and how much it bounces, folded away), the balance assist and the anime cheat.

signal blend_changed(value: float)
signal point_removed
signal part_changed(part: StringName, share: float, frequency: float, damping: float)
signal assist_suggested
signal assist_applied
signal assist_removed
signal assist_amount_changed(value: float)
signal weapon_pull_changed(value: float)
signal strength_limit_toggled(on: bool)
signal floor_changed(on: bool, bounce: float)
signal stabilise_requested
signal stabilise_cleared
signal step_keyed
signal cheat_added
signal cheat_removed

const MAX_FREQUENCY: float = 8.0
const MIN_FREQUENCY: float = 0.5

var blend_slider: HSlider
var share_sliders: Dictionary[StringName, HSlider] = {}
var speed_sliders: Dictionary[StringName, HSlider] = {}
var bounce_sliders: Dictionary[StringName, HSlider] = {}
var _blend_value: Label
var _blend_note: Label
var _remove: Button
var _syncing: bool = false
var suggest_button: Button
var apply_button: Button
var assist_slider: HSlider
var _assist_remove: Button
var _assist_note: Label
var pull_slider: HSlider
var strength_toggle: CheckBox
var floor_toggle: CheckBox
var bounce_slider: HSlider
var stabilise_button: Button
var _stabilise_clear: Button
var step_button: Button
var _stabilise_note: Label
var cheat_button: Button
var _cheat_remove: Button
var _cheat_note: Label
var layer_card: SFFoldCard
var parts_card: SFFoldCard
var balance_card: SFFoldCard
var cheat_card: SFFoldCard

const PART_NAMES: Dictionary[StringName, String] = {
	SFPhysicsLayer.PART_SPINE: "Spine",
	SFPhysicsLayer.PART_ARMS: "Arms",
	SFPhysicsLayer.PART_PELVIS: "Pelvis",
	SFPhysicsLayer.PART_WEAPON: "Weapon",
}
const PART_TIPS: Dictionary[StringName, String] = {
	SFPhysicsLayer.PART_SPINE: "Spine, neck and head trail behind fast moves and swing on after a stop.",
	SFPhysicsLayer.PART_ARMS: "Shoulders and arms lag behind the body and overshoot when it brakes.",
	SFPhysicsLayer.PART_PELVIS: "The pelvis moves the centre of mass back over the feet; the feet stay where they are.",
	SFPhysicsLayer.PART_WEAPON: "The forearm and hand that hold a weapon: a heavy blade keeps swinging past the key and settles. Its speed is for red's sword; heavier weapons follow slower on their own.",
}


func _init() -> void:
	add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))


func _ready() -> void:
	layer_card = SFFoldCard.new("Physics layer", true, "Physics put on top of the keys: trailing, overshoot, balance.")
	add_child(layer_card)
	var box: VBoxContainer = layer_card.body
	var blend_row := HBoxContainer.new()
	box.add_child(blend_row)
	blend_row.add_child(SFUiKit.label("Blend here", &"SFDimLabel"))
	blend_slider = _slider(0.0, 1.0, 0.05, "How much physics is put on the keys on this frame (a point on the clip's blend curve). 0 % = the keys exactly.")
	blend_slider.value_changed.connect(func(v: float) -> void:
		_blend_value.text = "%d %%" % roundi(v * 100.0)
		if not _syncing:
			blend_changed.emit(v))
	blend_row.add_child(blend_slider)
	_blend_value = SFUiKit.label("0 %", &"SFDimLabel")
	_blend_value.custom_minimum_size.x = SFUiKit.px(44)
	blend_row.add_child(_blend_value)
	_remove = SFUiKit.icon_button(&"trash", "Remove the blend point on this frame.", func() -> void: point_removed.emit())
	blend_row.add_child(_remove)
	SFUiKit.center_row(blend_row)
	_blend_note = SFUiKit.label("", &"SFDimLabel")
	_blend_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_blend_note)
	# The per-part tuning is set once per clip or character: folded away.
	parts_card = SFFoldCard.new("Body parts and weapon", false, "Per body part: how much physics, how fast it follows, how it stops. The weapon's pull, wrist strength and the floor.")
	box.add_child(parts_card)
	box = parts_card.body
	var grid := GridContainer.new()
	grid.columns = 4
	box.add_child(grid)
	grid.add_child(Control.new())
	for title: String in ["Share", "Speed", "Bounce"]:
		var head: Label = SFUiKit.label(title, &"SFDimLabel")
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(head)
	for part: StringName in SFPhysicsLayer.PARTS:
		var name: Label = SFUiKit.label(PART_NAMES[part], &"SFDimLabel")
		name.tooltip_text = PART_TIPS[part]
		name.mouse_filter = Control.MOUSE_FILTER_STOP
		grid.add_child(name)
		share_sliders[part] = _part_slider(grid, part, 0.0, 1.0, 0.05, "How much of the physics this part takes.")
		speed_sliders[part] = _part_slider(grid, part, MIN_FREQUENCY, MAX_FREQUENCY, 0.1, "How fast it follows: left = heavy, trails more; right = quick.")
		bounce_sliders[part] = _part_slider(grid, part, 0.1, 1.2, 0.05, "How it stops: left = swings on, right = settles without overshoot.")
	var pull_row := HBoxContainer.new()
	box.add_child(pull_row)
	var pull_label: Label = SFUiKit.label("Swing pulls body", &"SFDimLabel")
	pull_label.tooltip_text = "A heavy weapon's swing pushes the trunk the other way (its real reaction at 100 %)."
	pull_label.mouse_filter = Control.MOUSE_FILTER_STOP
	pull_row.add_child(pull_label)
	pull_slider = _slider(0.0, 2.0, 0.05, "How much the weapon's swing pulls the trunk: 0 = not at all, 100 % = its real reaction.")
	pull_slider.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			weapon_pull_changed.emit(v))
	pull_row.add_child(pull_slider)
	strength_toggle = CheckBox.new()
	strength_toggle.text = "Wrist strength"
	strength_toggle.tooltip_text = "The wrist and elbow can only turn (and stop) the weapon as fast as their strength allows: a heavy blade runs on past the key. Off: the weapon follows its spring freely."
	strength_toggle.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			strength_limit_toggled.emit(on))
	pull_row.add_child(strength_toggle)
	SFUiKit.center_row(pull_row)
	var floor_row := HBoxContainer.new()
	box.add_child(floor_row)
	floor_toggle = CheckBox.new()
	floor_toggle.text = "Floor stops weapon"
	floor_toggle.tooltip_text = "A blade the follow-through would push into the ground stops on it and bounces back. Keys that put it in the ground stay as they are."
	floor_toggle.toggled.connect(func(_on: bool) -> void:
		if not _syncing:
			floor_changed.emit(floor_toggle.button_pressed, bounce_slider.value))
	floor_row.add_child(floor_toggle)
	floor_row.add_child(SFUiKit.label("Bounce", &"SFDimLabel"))
	bounce_slider = _slider(0.0, 1.0, 0.05, "How much of its speed the blade keeps when it bounces off the floor.")
	bounce_slider.value_changed.connect(func(_v: float) -> void:
		if not _syncing:
			floor_changed.emit(floor_toggle.button_pressed, bounce_slider.value))
	floor_row.add_child(bounce_slider)
	SFUiKit.center_row(floor_row)
	balance_card = SFFoldCard.new("Balance assist", false, "Balanced versions of a frame or the whole clip, kept in the physics layer.")
	add_child(balance_card)
	_build_assist(balance_card.body)
	cheat_card = SFFoldCard.new("Anime cheat", false, "Allow going over strength on purpose in a stretch of the clip.")
	add_child(cheat_card)
	_build_cheat(cheat_card.body)


## Strength cheat (#53): allow a joint to go over its strength in one stretch of the clip on purpose,
## so motion analysis stops warning there.
func _build_cheat(box: VBoxContainer) -> void:
	var inner: VBoxContainer = box
	var row := HBoxContainer.new()
	inner.add_child(row)
	cheat_button = SFUiKit.button("Allow here", &"bolt", "Allow going over strength between the keys around the playhead (a strike faster than the body could really swing). Motion analysis stops warning about strength there; nothing else changes.", func() -> void: cheat_added.emit(), &"SFChipButton")
	row.add_child(cheat_button)
	row.add_child(SFUiKit.spacer())
	_cheat_remove = SFUiKit.icon_button(&"trash", "Warn about strength here again.", func() -> void: cheat_removed.emit())
	row.add_child(_cheat_remove)
	SFUiKit.center_row(row)
	_cheat_note = SFUiKit.label("", &"SFDimLabel")
	_cheat_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(_cheat_note)


## Shows how many automatic corrections the clip has and what the last run said.
func show_stabilise(count: int, note: String, step_here: bool = false) -> void:
	if stabilise_button == null:
		return
	step_button.disabled = not step_here
	_stabilise_clear.disabled = count == 0
	if note != "":
		_stabilise_note.text = note
	elif count > 0:
		_stabilise_note.text = "%d automatic corrections in the clip." % count
	else:
		_stabilise_note.text = "Stabilise clip balances every standing frame at once."
	balance_card.set_summary("%d automatic" % count if count > 0 else "")
	_stabilise_note.visible = true


## Shows whether the playhead is in a strength cheat range ((-1, -1) = no).
func show_cheat(range_frames: Vector2) -> void:
	if cheat_button == null:
		return
	var inside: bool = range_frames.x >= 0.0
	cheat_button.disabled = inside
	_cheat_remove.disabled = not inside
	cheat_card.set_summary("frames %d-%d" % [roundi(range_frames.x), roundi(range_frames.y)] if inside else "")
	if inside:
		_cheat_note.text = "Frames %d-%d may go over strength on purpose." % [roundi(range_frames.x), roundi(range_frames.y)]
	else:
		_cheat_note.text = "Strength is checked here."


## Balance assist (#20): suggest a balanced pose (a ghost), apply it to the layer, dial or remove it.
func _build_assist(box: VBoxContainer) -> void:
	var inner: VBoxContainer = box
	var row := HBoxContainer.new()
	inner.add_child(row)
	suggest_button = SFUiKit.button("Suggest", &"balance", "Show a balanced version of this frame as a ghost: hips first, then a free leg, the torso, the free arm (smallest change). The keys stay as they are.", func() -> void: assist_suggested.emit(), &"SFChipButton")
	row.add_child(suggest_button)
	apply_button = SFUiKit.button("Apply", &"check", "Keep the suggested correction in the physics layer on this frame (it fades in and out around it). The keys stay as they are.", func() -> void: assist_applied.emit(), &"SFChipButton")
	row.add_child(apply_button)
	row.add_child(SFUiKit.spacer())
	_assist_remove = SFUiKit.icon_button(&"trash", "Remove the balance correction on this frame.", func() -> void: assist_removed.emit())
	row.add_child(_assist_remove)
	SFUiKit.center_row(row)
	var amount_row := HBoxContainer.new()
	inner.add_child(amount_row)
	amount_row.add_child(SFUiKit.label("Amount", &"SFDimLabel"))
	assist_slider = _slider(0.0, 1.0, 0.05, "How much of the correction on this frame is used.")
	assist_slider.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			assist_amount_changed.emit(v))
	amount_row.add_child(assist_slider)
	SFUiKit.center_row(amount_row)
	_assist_note = SFUiKit.label("", &"SFDimLabel")
	_assist_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(_assist_note)
	# Whole clip (#54): the same correction on every standing frame that is off balance.
	var clip_row := HBoxContainer.new()
	inner.add_child(clip_row)
	stabilise_button = SFUiKit.button("Stabilise clip", &"balance", "Balance every frame where the figure stands still enough and falls: the corrections go into the physics layer (keys stay). Moving frames (a lunge, a run) are left alone; where no balanced pose exists without moving a foot, a step is proposed.", func() -> void: stabilise_requested.emit(), &"SFChipButton")
	clip_row.add_child(stabilise_button)
	step_button = SFUiKit.button("Key the step", &"feet", "Key the step proposed here: the foot named on the marker lands on its ring a few frames later, the hips go over the new stance. The step's lift comes from the step inbetweens.", func() -> void: step_keyed.emit(), &"SFChipButton")
	clip_row.add_child(step_button)
	clip_row.add_child(SFUiKit.spacer())
	_stabilise_clear = SFUiKit.icon_button(&"trash", "Remove the corrections Stabilise clip made (hand-made ones stay).", func() -> void: stabilise_cleared.emit())
	clip_row.add_child(_stabilise_clear)
	SFUiKit.center_row(clip_row)
	_stabilise_note = SFUiKit.label("", &"SFDimLabel")
	_stabilise_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(_stabilise_note)


## Shows the balance assist state: a suggestion waiting ([param note] says what it changed), and
## the correction kept on this frame (null = none).
func show_assist(suggested: bool, note: String, kept: SFBalanceAssist) -> void:
	if apply_button == null:
		return
	_syncing = true
	apply_button.disabled = not suggested
	_assist_remove.disabled = kept == null
	assist_slider.editable = kept != null
	assist_slider.value = kept.amount if kept != null else 0.0
	if suggested:
		_assist_note.text = note
	elif kept != null:
		_assist_note.text = "A balance correction is kept on this frame."
	else:
		_assist_note.text = "Suggest shows a balanced ghost of this frame."
	_syncing = false


func _part_slider(grid: GridContainer, part: StringName, from: float, to: float, step: float, tip: String) -> HSlider:
	var s: HSlider = _slider(from, to, step, tip)
	s.custom_minimum_size.x = SFUiKit.px(60)
	s.value_changed.connect(func(_v: float) -> void:
		if not _syncing:
			part_changed.emit(part, share_sliders[part].value, speed_sliders[part].value, bounce_sliders[part].value))
	grid.add_child(s)
	return s


func _slider(from: float, to: float, step: float, tip: String) -> HSlider:
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.tooltip_text = tip
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s


## Shows [param layer] (null = the clip has none yet) at the playhead's [param frame].
func show_layer(layer: SFPhysicsLayer, frame: int) -> void:
	if blend_slider == null:
		return
	_syncing = true
	var blend: float = layer.blend_at(frame) if layer != null else 0.0
	var has_point: bool = layer != null and layer.has_point(frame)
	blend_slider.value = blend
	_blend_value.text = "%d %%" % roundi(blend * 100.0)
	_remove.disabled = not has_point
	layer_card.set_summary("off" if layer == null or layer.blend_points.is_empty() else "%d %% here" % roundi(blend * 100.0))
	if layer == null or layer.blend_points.is_empty():
		_blend_note.text = "Off: the clip shows its keys exactly. Raise the blend to put physics on top."
	elif has_point:
		_blend_note.text = "A point of the blend curve is on this frame."
	else:
		_blend_note.text = "From the curve between its points. Moving the slider adds a point here."
	for part: StringName in SFPhysicsLayer.PARTS:
		share_sliders[part].value = layer.weight_of(part) if layer != null else 1.0
		speed_sliders[part].value = _frequency(layer, part)
		bounce_sliders[part].value = _damping(layer, part)
		var on: bool = layer != null and not layer.blend_points.is_empty()
		share_sliders[part].editable = on
		speed_sliders[part].editable = on
		bounce_sliders[part].editable = on
	pull_slider.value = layer.weapon_pull if layer != null else 1.0
	pull_slider.editable = layer != null and not layer.blend_points.is_empty()
	strength_toggle.button_pressed = layer.weapon_strength_limit if layer != null else true
	strength_toggle.disabled = not pull_slider.editable
	floor_toggle.button_pressed = layer.weapon_hits_floor if layer != null else true
	floor_toggle.disabled = not pull_slider.editable
	bounce_slider.value = layer.blade_bounce if layer != null else 0.3
	bounce_slider.editable = pull_slider.editable and floor_toggle.button_pressed
	_syncing = false


static func _frequency(layer: SFPhysicsLayer, part: StringName) -> float:
	var l: SFPhysicsLayer = layer if layer != null else SFPhysicsLayer.new()
	match part:
		SFPhysicsLayer.PART_SPINE:
			return l.spine_frequency
		SFPhysicsLayer.PART_ARMS:
			return l.arm_frequency
		SFPhysicsLayer.PART_WEAPON:
			return l.weapon_frequency
	return l.pelvis_frequency


static func _damping(layer: SFPhysicsLayer, part: StringName) -> float:
	var l: SFPhysicsLayer = layer if layer != null else SFPhysicsLayer.new()
	match part:
		SFPhysicsLayer.PART_SPINE:
			return l.spine_damping
		SFPhysicsLayer.PART_ARMS:
			return l.arm_damping
		SFPhysicsLayer.PART_WEAPON:
			return l.weapon_damping
	return l.pelvis_damping
