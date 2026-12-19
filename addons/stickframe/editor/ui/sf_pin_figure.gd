@tool
class_name SFPinFigure
extends Control
## A small figure, seen from the front, whose hands and feet are pin toggles (#6). A pinned end is
## filled with the accent colour and shows a cross. Click an end to toggle it.

signal pin_toggled(end: StringName, on: bool)

## End → its place on the figure in a 120 × 150 box, seen from the front (the character's right
## side on the viewer's left).
const LAYOUT: Dictionary[StringName, Vector2] = {
	&"RightHand": Vector2(32, 64), &"LeftHand": Vector2(88, 64),
	&"RightFoot": Vector2(41, 134), &"LeftFoot": Vector2(79, 134),
}
const NAMES: Dictionary[StringName, String] = {
	&"RightHand": "Right hand", &"LeftHand": "Left hand", &"RightFoot": "Right foot", &"LeftFoot": "Left foot",
}
const BOX: Vector2 = Vector2(120, 150)

## Radius of an end on the 120 × 150 figure.
@export var end_radius: float = 8.0
@export var line_width: float = 2.5

var _pinned: Dictionary[StringName, bool] = {}
var _hover: StringName = &""


func _init() -> void:
	custom_minimum_size = Vector2(SFUiKit.px(150), SFUiKit.px(180))
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = " "


func set_pinned(end: StringName, on: bool) -> void:
	if _pinned.get(end, false) != on:
		_pinned[end] = on
		queue_redraw()


func is_pinned(end: StringName) -> bool:
	return _pinned.get(end, false)


## Toggles [param end] as a click would.
func toggle(end: StringName) -> void:
	set_pinned(end, not is_pinned(end))
	pin_toggled.emit(end, is_pinned(end))


func _scale() -> float:
	return minf(size.x / BOX.x, size.y / BOX.y) * 0.9


func _to_local(p: Vector2) -> Vector2:
	var s: float = _scale()
	return size * 0.5 + (p - BOX * 0.5) * s


func end_at(local: Vector2) -> StringName:
	var reach: float = (end_radius + 6.0) * _scale()
	for end: StringName in LAYOUT:
		if _to_local(LAYOUT[end]).distance_to(local) <= reach:
			return end
	return &""


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm != null:
		var h: StringName = end_at(mm.position)
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not h.is_empty() else Control.CURSOR_ARROW
			queue_redraw()
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var end: StringName = end_at(mb.position)
		if not end.is_empty():
			toggle(end)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and not _hover.is_empty():
		_hover = &""
		queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	var end: StringName = end_at(at)
	if end.is_empty():
		return "Click a hand or foot to pin it: it stays in place while the rest moves (right click on it in the stage does the same)."
	return "%s: %s" % [NAMES[end], "pinned, click to free" if is_pinned(end) else "click to pin"]


func _draw() -> void:
	var st: SFUiStyle = SFUiKit.style
	var s: float = _scale()
	var w: float = line_width * s
	var body := st.text_dim
	draw_circle(_to_local(Vector2(60, 20)), 11.0 * s, body, false, w, true)
	var lines: Array = [[60, 31, 60, 83], [60, 40, 32, 64], [60, 40, 88, 64], [60, 83, 41, 134], [60, 83, 79, 134]]
	for l: Array in lines:
		draw_line(_to_local(Vector2(l[0], l[1])), _to_local(Vector2(l[2], l[3])), body, w, true)
	var font: Font = get_theme_default_font()
	var font_size: int = SFUiKit.px(st.small_font_size - 2)
	for end: StringName in LAYOUT:
		var c: Vector2 = _to_local(LAYOUT[end])
		var r: float = end_radius * s
		var on: bool = is_pinned(end)
		var ring: Color = st.accent if on else (Color.WHITE if end == _hover else body)
		draw_circle(c, r, st.accent if on else st.well, true, -1.0, true)
		draw_circle(c, r, ring, false, w, true)
		if on:
			var k: float = r * 0.45
			draw_line(c + Vector2(-k, -k), c + Vector2(k, k), Color.WHITE, w * 0.8, true)
			draw_line(c + Vector2(k, -k), c + Vector2(-k, k), Color.WHITE, w * 0.8, true)
		var letter: String = "R" if String(end).begins_with("Right") else "L"
		var side: float = -1.0 if letter == "R" else 1.0
		var text_w: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var x: float = c.x + r + 6.0 * s if side > 0 else c.x - r - 6.0 * s - text_w
		draw_string(font, Vector2(x, c.y + font_size * 0.35), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(st.text_dim, 0.8))
