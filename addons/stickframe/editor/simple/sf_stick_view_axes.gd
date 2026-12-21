@tool
class_name SFStickViewAxes
extends Control
## The view picker in the stage's top-right corner (#228, Dawid 2026-12-21): a 3D cross of the three
## axes turning with the view, a dot at each end. Click a dot to look from that side (Side, Other
## side, Front, Back, Top, Bottom); clicking the side already faced looks from the opposite one.
## Drag on it to turn the view.

signal picked(yaw: float, pitch: float)
signal turned(by_yaw: float, by_pitch: float)

## Ends: name, letter, direction (clip space: X forward, Y down, Z towards the side view), view
## (yaw, pitch), axis colour, index of the opposite end.
const ENDS: Array = [
	["Side (the game's view)", "S", Vector3(0, 0, 1), 0.0, 0.0, Color(0.33, 0.55, 1.0), 1],
	["Other side", "", Vector3(0, 0, -1), 180.0, 0.0, Color(0.33, 0.55, 1.0), 0],
	["Front", "F", Vector3(1, 0, 0), 90.0, 0.0, Color(1.0, 0.36, 0.38), 3],
	["Back", "", Vector3(-1, 0, 0), -90.0, 0.0, Color(1.0, 0.36, 0.38), 2],
	["Top", "T", Vector3(0, -1, 0), 0.0, 90.0, Color(0.45, 0.85, 0.35), 5],
	["Bottom", "", Vector3(0, 1, 0), 0.0, -90.0, Color(0.45, 0.85, 0.35), 4],
]
const SIZE_PX: float = 104.0
const DOT_RADIUS: float = 9.0
const BACK_DOT_RADIUS: float = 6.5
## Degrees of turn per pixel dragged.
const DRAG_DEGREES: float = 0.8

var yaw: float = 0.0
var pitch: float = 0.0
var _hover: int = -1
var _press: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _pressed: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE_PX, SIZE_PX)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Click a dot to look from that side; drag to turn the view."


func set_view(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = new_pitch
	queue_redraw()


func _view() -> SFStickView:
	var v := SFStickView.new(yaw, Vector3.ZERO, size * 0.5, pitch)
	v.snap = false
	v.update()
	return v


## The ends far to near: [index, screen position, depth].
func _ends() -> Array:
	var view: SFStickView = _view()
	var reach: float = size.x * 0.5 - DOT_RADIUS - 2.0
	var out: Array = []
	for i in ENDS.size():
		var d: Vector3 = ENDS[i][2]
		out.append([i, view.to_screen(d * reach), view.depth(d)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	return out


func _current() -> int:
	for i in ENDS.size():
		if absf(wrapf(yaw - ENDS[i][3], -180.0, 180.0)) < 0.5 and absf(pitch - ENDS[i][4]) < 0.5:
			return i
	if absf(pitch) >= 89.5:
		return 4 if pitch > 0.0 else 5
	return -1


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	if _hover >= 0 or _dragging:
		draw_circle(centre, size.x * 0.5, Color(1, 1, 1, 0.07))
	var font: Font = get_theme_default_font()
	var current: int = _current()
	for e: Array in _ends():
		var i: int = e[0]
		var at: Vector2 = e[1]
		var colour: Color = ENDS[i][5]
		var positive: bool = not String(ENDS[i][1]).is_empty()
		var near: float = clampf(0.55 + 0.45 * float(e[2]), 0.35, 1.0)
		if positive:
			draw_line(centre, at, Color(colour, 0.9 * near), 2.0, true)
		else:
			draw_line(centre, at, Color(colour, 0.35 * near), 1.5, true)
		var r: float = DOT_RADIUS if positive else BACK_DOT_RADIUS
		if i == _hover:
			draw_circle(at, r + 3.0, Color(1, 1, 1, 0.35))
		if positive:
			draw_circle(at, r, colour.darkened(0.45 * (1.0 - near)))
			var letter: String = ENDS[i][1]
			var w: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(font, at + Vector2(-w * 0.5, 4.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.05, 0.05, 0.08))
		else:
			draw_circle(at, r, Color(colour.darkened(0.55), 0.85 * near))
			draw_arc(at, r, 0.0, TAU, 20, Color(colour, near), 1.5, true)
		if i == current:
			draw_arc(at, r + 2.5, 0.0, TAU, 24, Color(1, 1, 1, 0.95), 1.5, true)
	if _hover >= 0:
		var name: String = ENDS[_hover][0]
		var w: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, Vector2(centre.x - w * 0.5, size.y - 1.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.9))


func _end_at(pos: Vector2) -> int:
	var ends: Array = _ends()
	for k in range(ends.size() - 1, -1, -1):
		var i: int = ends[k][0]
		var r: float = DOT_RADIUS if not String(ENDS[i][1]).is_empty() else BACK_DOT_RADIUS
		if (ends[k][1] as Vector2).distance_to(pos) <= r + 2.0:
			return i
	return -1


## The view a click on end [param i] gives (the opposite one when it is already faced).
func view_for(i: int) -> Vector2:
	if i == _current():
		i = ENDS[i][6]
	return Vector2(ENDS[i][3], ENDS[i][4])


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _pressed and (_dragging or mm.position.distance_to(_press) > 3.0):
			_dragging = true
			turned.emit(mm.relative.x * DRAG_DEGREES, -mm.relative.y * DRAG_DEGREES)
		var h: int = _end_at(mm.position) if not _dragging else -1
		if h != _hover:
			_hover = h
			queue_redraw()
		accept_event()
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_pressed = true
			_dragging = false
			_press = mb.position
		else:
			if not _dragging:
				var i: int = _end_at(mb.position)
				if i >= 0:
					var v: Vector2 = view_for(i)
					picked.emit(v.x, v.y)
			_pressed = false
			_dragging = false
			queue_redraw()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover >= 0:
		_hover = -1
		queue_redraw()
