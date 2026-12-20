@tool
class_name SFTimeSpanCard
extends PanelContainer
## The selected piece of the time track (#36) as one card: a speed span (speed, its end, how soft it
## eases in and out) or a hold (how long the scene stops).

signal changed
signal remove_requested

var span: SFTimeSpan
var _speed: HSlider


func _init(p_span: SFTimeSpan = null) -> void:
	span = p_span
	name = "TimeSpanCard"
	theme_type_variation = &"SFWell"


func _ready() -> void:
	if span == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var icon := TextureRect.new()
	icon.texture = SFUiKit.icon(&"gauge" if span.kind == SFTimeSpan.Kind.SPEED else &"pause")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)
	var text: String = ("Speed from tick %d" if span.kind == SFTimeSpan.Kind.SPEED else "Hold on tick %d") % span.tick
	var title: Label = SFUiKit.label(text, &"SFTitleLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(SFUiKit.icon_button(&"trash", "Remove it.", func() -> void: remove_requested.emit()))
	if span.kind == SFTimeSpan.Kind.SPEED:
		var presets := HBoxContainer.new()
		for p: float in [0.1, 0.25, 0.5, 2.0]:
			var label_text: String = "%s×" % String.num(p, 2)
			presets.add_child(SFUiKit.button(label_text, &"", "Run the scene at %s× here." % String.num(p, 2), func() -> void:
				_speed.value = p, &"SFChipButton"))
		box.add_child(presets)
		_speed = SFUiKit.slider_row(box, "Speed", 0.05, 4.0, 0.01, span.speed, func(v: float) -> void:
			span.speed = v
			changed.emit(), "×")
		_speed.tooltip_text = "Scene ticks per shown tick: 0.25 = four times slower."
		SFUiKit.slider_row(box, "Length", 1.0, 240.0, 1.0, span.end_tick - span.tick, func(v: float) -> void:
			span.end_tick = span.tick + int(v)
			changed.emit(), " ticks").tooltip_text = "Scene ticks it lasts."
		SFUiKit.slider_row(box, "Ease", 0.0, 60.0, 1.0, span.ramp, func(v: float) -> void:
			span.ramp = int(v)
			changed.emit(), " ticks").tooltip_text = "Scene ticks over which the speed eases in and out (0 = a jump)."
	else:
		SFUiKit.slider_row(box, "Hold", 1.0, 300.0, 1.0, span.hold_ticks, func(v: float) -> void:
			span.hold_ticks = int(v)
			changed.emit(), " ticks").tooltip_text = "How many shown ticks the scene stops for."
