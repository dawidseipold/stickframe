@tool
class_name SFBar
extends Control
## A rounded bar (#6). As a meter it fills [member value] (0-1) in [member colour]. With
## [member parts] set it is split into labelled shares that add up to 1, e.g. the load on each foot.

@export var value: float = 0.0:
	set(v):
		value = v
		queue_redraw()
@export var colour: Color = Color(0.37, 0.75, 0.42):
	set(v):
		colour = v
		queue_redraw()
@export var bar_height: float = 8.0

## [label, share, colour] per part; empty = a meter.
var parts: Array = []:
	set(v):
		parts = v
		update_minimum_size()
		queue_redraw()


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS


func _get_minimum_size() -> Vector2:
	return Vector2(SFUiKit.px(40), SFUiKit.px(26.0 if not parts.is_empty() else bar_height))


func _draw() -> void:
	var st: SFUiStyle = SFUiKit.style
	var r: float = size.y * 0.5 if parts.is_empty() else float(SFUiKit.px(6))
	_rounded(Rect2(Vector2.ZERO, size), st.well, r)
	if parts.is_empty():
		var w: float = size.x * clampf(value, 0.0, 1.0)
		if w > 0.5:
			_rounded(Rect2(0, 0, maxf(w, size.y), size.y), colour, r)
		return
	var font: Font = get_theme_default_font()
	var font_size: int = SFUiKit.px(st.small_font_size - 1)
	var x: float = 0.0
	for i in parts.size():
		var part: Array = parts[i]
		var w: float = size.x * clampf(float(part[1]), 0.0, 1.0)
		if w <= 0.0:
			continue
		var rect := Rect2(x, 0, w, size.y)
		var sb := StyleBoxFlat.new()
		sb.bg_color = part[2]
		sb.anti_aliasing = true
		if i == 0:
			sb.corner_radius_top_left = int(r)
			sb.corner_radius_bottom_left = int(r)
		if i == parts.size() - 1:
			sb.corner_radius_top_right = int(r)
			sb.corner_radius_bottom_right = int(r)
		draw_style_box(sb, rect)
		var text: String = String(part[0])
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if tw + 6.0 < w:
			draw_string(font, Vector2(x + (w - tw) * 0.5, size.y * 0.5 + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
		x += w


func _rounded(rect: Rect2, c: Color, r: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(r))
	sb.anti_aliasing = true
	draw_style_box(sb, rect)
