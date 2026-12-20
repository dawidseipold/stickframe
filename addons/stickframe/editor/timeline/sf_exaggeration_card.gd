@tool
class_name SFExaggerationCard
extends PanelContainer
## The exaggeration layer (#17) for the selected joint on this frame, as one card: the layer's
## switch, which bone it stretches, how much (a slider with the value) and how fast it settles
## back, plus removing the mark on this frame.

signal layer_toggled(on: bool)
signal stretch_changed(value: float)
signal settle_changed(frames: int)
signal clear_requested

const MIN_STRETCH: float = 0.5
const MAX_STRETCH: float = 2.0
const MAX_SETTLE: int = 12

var layer_button: Button
var stretch_slider: HSlider
var settle_slider: HSlider
var _bone_label: Label
var _stretch_value: Label
var _settle_value: Label
var _clear: Button


func _init() -> void:
	theme_type_variation = &"SFWell"


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(SFUiKit.label("Exaggeration (2D)", &"SFSectionLabel"))
	header.add_child(SFUiKit.spacer())
	layer_button = SFUiKit.button("Layer on", &"eye", "Show the 2D cheats (and bake them). Off: the keys exactly as they are; the cheats stay saved.", Callable(), &"SFChipButton")
	layer_button.toggle_mode = true
	layer_button.toggled.connect(func(on: bool) -> void: layer_toggled.emit(on))
	header.add_child(layer_button)
	SFUiKit.center_row(header)
	_bone_label = SFUiKit.label("", &"SFDimLabel")
	_bone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_bone_label)
	var rows := GridContainer.new()
	rows.columns = 3
	box.add_child(rows)
	rows.add_child(SFUiKit.label("Stretch", &"SFDimLabel"))
	stretch_slider = _slider(MIN_STRETCH, MAX_STRETCH, 0.01, "How much longer (or shorter) the bone is on this frame. It gets thinner as it stretches.")
	stretch_slider.value_changed.connect(func(v: float) -> void:
		_stretch_value.text = "%d %%" % roundi(v * 100.0)
		stretch_changed.emit(v))
	rows.add_child(stretch_slider)
	_stretch_value = SFUiKit.label("100 %", &"SFDimLabel")
	_stretch_value.custom_minimum_size.x = SFUiKit.px(48)
	rows.add_child(_stretch_value)
	rows.add_child(SFUiKit.label("Settles in", &"SFDimLabel"))
	settle_slider = _slider(0, MAX_SETTLE, 1, "Frames after this mark until the bone is normal again (when no later mark follows).")
	settle_slider.value_changed.connect(func(v: float) -> void:
		_settle_value.text = "%d fr" % int(v)
		settle_changed.emit(int(v)))
	rows.add_child(settle_slider)
	_settle_value = SFUiKit.label("3 fr", &"SFDimLabel")
	rows.add_child(_settle_value)
	_clear = SFUiKit.button("Remove mark here", &"trash", "Remove the exaggeration mark on this frame.", func() -> void: clear_requested.emit(), &"SFChipButton")
	box.add_child(_clear)


func _slider(from: float, to: float, step: float, tip: String) -> HSlider:
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.tooltip_text = tip
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s


## Shows the layer state, the bone ([param bone_name] empty = nothing selected), its stretch on
## this frame, the mark's settle frames and whether there is a mark to remove.
func show_state(layer_on: bool, bone_name: String, stretch: float, settle: int, has_mark: bool) -> void:
	layer_button.set_pressed_no_signal(layer_on)
	var usable: bool = layer_on and not bone_name.is_empty()
	_bone_label.text = "Select a joint to stretch its bone on this frame." if bone_name.is_empty() else "Stretches the %s on this frame." % bone_name
	stretch_slider.set_value_no_signal(stretch)
	_stretch_value.text = "%d %%" % roundi(stretch * 100.0)
	settle_slider.set_value_no_signal(settle)
	_settle_value.text = "%d fr" % settle
	stretch_slider.editable = usable
	settle_slider.editable = usable and has_mark
	_clear.disabled = not has_mark
