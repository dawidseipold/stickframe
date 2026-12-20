@tool
class_name SFPhysicsCard
extends PanelContainer
## The physics layer (#21) as one card: the blend on the playhead's frame (a point on the clip's
## blend curve), and per body part how much physics it takes, how fast it follows the keys and how
## much it bounces when it stops.

signal blend_changed(value: float)
signal point_removed
signal part_changed(part: StringName, share: float, frequency: float, damping: float)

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

const PART_NAMES: Dictionary[StringName, String] = {
	SFPhysicsLayer.PART_SPINE: "Spine",
	SFPhysicsLayer.PART_ARMS: "Arms",
	SFPhysicsLayer.PART_PELVIS: "Pelvis",
}
const PART_TIPS: Dictionary[StringName, String] = {
	SFPhysicsLayer.PART_SPINE: "Spine, neck and head trail behind fast moves and swing on after a stop.",
	SFPhysicsLayer.PART_ARMS: "Shoulders and arms lag behind the body and overshoot when it brakes.",
	SFPhysicsLayer.PART_PELVIS: "The pelvis moves the centre of mass back over the feet; the feet stay where they are.",
}


func _init() -> void:
	theme_type_variation = &"SFWell"


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	box.add_child(SFUiKit.label("Physics layer", &"SFSectionLabel"))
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
	_syncing = false


static func _frequency(layer: SFPhysicsLayer, part: StringName) -> float:
	var l: SFPhysicsLayer = layer if layer != null else SFPhysicsLayer.new()
	match part:
		SFPhysicsLayer.PART_SPINE:
			return l.spine_frequency
		SFPhysicsLayer.PART_ARMS:
			return l.arm_frequency
	return l.pelvis_frequency


static func _damping(layer: SFPhysicsLayer, part: StringName) -> float:
	var l: SFPhysicsLayer = layer if layer != null else SFPhysicsLayer.new()
	match part:
		SFPhysicsLayer.PART_SPINE:
			return l.spine_damping
		SFPhysicsLayer.PART_ARMS:
			return l.arm_damping
	return l.pelvis_damping
