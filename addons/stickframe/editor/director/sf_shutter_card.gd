@tool
class_name SFShutterCard
extends PanelContainer
## The selected shutter (#37) as one card: closes or opens (icon switch), iris or blades (icon
## switch), number of blades, how long, how soft and its colour.

signal changed
signal remove_requested

var shutter: SFShutter
var _blades_row: Control


func _init(p_shutter: SFShutter = null) -> void:
	shutter = p_shutter
	name = "ShutterCard"
	theme_type_variation = &"SFWell"


func _ready() -> void:
	if shutter == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var icon := TextureRect.new()
	icon.texture = SFUiKit.icon(&"shutter")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)
	var title: Label = SFUiKit.label("Shutter on tick %d" % shutter.tick, &"SFTitleLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(SFUiKit.icon_button(&"trash", "Remove this shutter.", func() -> void: remove_requested.emit()))
	var way := SFUiKit.segmented([
		[&"shutter", "Close", "Closes over the picture (an ending)."],
		[&"eye", "Open", "Opens from the colour into the picture."],
	], func(i: int) -> void:
		shutter.closing = i == 0
		changed.emit())
	way.name = "Way"
	SFUiKit.select_segment(way, 0 if shutter.closing else 1)
	box.add_child(way)
	var shape := SFUiKit.segmented([
		[&"contact_point", "Iris", "A round iris."],
		[&"shutter", "Blades", "A ring of blades that turn as they close."],
	], func(i: int) -> void:
		shutter.shape = i as SFShutter.Shape
		_blades_row.visible = shutter.shape == SFShutter.Shape.BLADES
		changed.emit())
	shape.name = "Shape"
	SFUiKit.select_segment(shape, shutter.shape)
	box.add_child(shape)
	var blades: HSlider = SFUiKit.slider_row(box, "Blades", 3.0, 12.0, 1.0, shutter.blades, func(v: float) -> void:
		shutter.blades = int(v)
		changed.emit())
	_blades_row = blades.get_parent()
	_blades_row.visible = shutter.shape == SFShutter.Shape.BLADES
	SFUiKit.slider_row(box, "Length", 2.0, 120.0, 1.0, shutter.duration, func(v: float) -> void:
		shutter.duration = int(v)
		changed.emit(), " ticks").tooltip_text = "Scene ticks from open to closed."
	SFUiKit.slider_row(box, "Ease", 0.0, 1.0, 0.01, shutter.ease, func(v: float) -> void:
		shutter.ease = v
		changed.emit()).tooltip_text = "0 = constant speed, 1 = slow start and end."
	var row := HBoxContainer.new()
	box.add_child(row)
	var l: Label = SFUiKit.label("Colour", &"SFDimLabel")
	l.custom_minimum_size.x = SFUiKit.px(72)
	row.add_child(l)
	var picker := ColorPickerButton.new()
	picker.color = shutter.colour
	picker.edit_alpha = false
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.custom_minimum_size.y = SFUiKit.px(24)
	picker.color_changed.connect(func(c: Color) -> void:
		shutter.colour = c
		changed.emit())
	row.add_child(picker)
