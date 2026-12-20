@tool
class_name SFFilterRow
extends PanelContainer
## One film filter of a camera (#37) as a compact card: on/off, its name, a style flag when it breaks
## the house style (preview only), the strength slider with a key button, and its own colour or cut
## when it has one.

signal changed
## Key the shown strength on the playhead.
signal key_requested
signal remove_requested

var filter: SFFilter
var _strength: HSlider
var _syncing: bool = false


func _init(p_filter: SFFilter = null) -> void:
	filter = p_filter
	theme_type_variation = &"SFWell"
	name = "Filter%s" % (SFFilter.NAMES[p_filter.kind].to_pascal_case() if p_filter != null else "")


func _ready() -> void:
	if filter == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(4))
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var on := CheckBox.new()
	on.button_pressed = filter.enabled
	on.tooltip_text = "Draw this filter."
	on.focus_mode = Control.FOCUS_NONE
	on.toggled.connect(func(v: bool) -> void:
		filter.enabled = v
		changed.emit())
	head.add_child(on)
	var title: Label = SFUiKit.label(SFFilter.NAMES[filter.kind], &"SFTitleLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if filter.breaks_style():
		var flag := SFUiKit.button("Preview only", &"warn", "Breaks the house style: %s It shows here but is flagged for a final bake (docs/STYLE.md)." % SFFilter.style_reason(filter.kind), Callable(), &"SFChipButton")
		flag.name = "StyleFlag"
		flag.add_theme_color_override(&"font_color", SFUiKit.style.caution)
		flag.add_theme_color_override(&"icon_normal_color", SFUiKit.style.caution)
		head.add_child(flag)
	head.add_child(SFUiKit.icon_button(&"key", "Key this strength on the playhead.", func() -> void: key_requested.emit()))
	head.add_child(SFUiKit.icon_button(&"trash", "Remove this filter.", func() -> void: remove_requested.emit()))
	_strength = SFUiKit.slider_row(box, "Strength", 0.0, 1.0, 0.01, filter.strength, func(v: float) -> void:
		if _syncing:
			return
		if filter.keys.is_empty():
			filter.strength = v
		else:
			# With keys the slider shows the keyed value; moving it edits the key on the playhead.
			key_requested.emit()
		changed.emit())
	match filter.kind:
		SFFilter.Kind.GRADE:
			_colour_row(box, "Tint", filter.tint, func(c: Color) -> void: filter.tint = c)
		SFFilter.Kind.SPEED_LINES:
			_colour_row(box, "Lines", filter.colour, func(c: Color) -> void: filter.colour = c)
		SFFilter.Kind.THRESHOLD:
			SFUiKit.slider_row(box, "Cut", 0.0, 1.0, 0.01, filter.cut, func(v: float) -> void:
				filter.cut = v
				changed.emit()).tooltip_text = "Brighter than this turns light, the rest dark."


func _colour_row(box: Control, text: String, value: Color, set_value: Callable) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l: Label = SFUiKit.label(text, &"SFDimLabel")
	l.custom_minimum_size.x = SFUiKit.px(72)
	row.add_child(l)
	var picker := ColorPickerButton.new()
	picker.color = value
	picker.edit_alpha = false
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.custom_minimum_size.y = SFUiKit.px(24)
	picker.color_changed.connect(func(c: Color) -> void:
		set_value.call(c)
		changed.emit())
	row.add_child(picker)


## Shows the strength on scene [param tick] (keyed filters change over time).
func sync(tick: int) -> void:
	if _strength == null:
		return
	_syncing = true
	_strength.value = filter.strength_at(tick) if filter.enabled else filter.strength
	_syncing = false


func get_strength_slider() -> HSlider:
	return _strength
