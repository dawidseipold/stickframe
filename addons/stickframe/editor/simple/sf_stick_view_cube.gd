@tool
class_name SFStickViewCube
extends Control
## A small clickable cube in the stage's top-right corner (#228, Dawid 2026-12-21): it turns with
## the view, and a click on a face looks from that side (Side, Other side, Front, Back, Top, Bottom).
## Drawn a little turned from the real view, so three faces are always there to click.

signal picked(yaw: float, pitch: float)

## Faces: label, outward normal (clip space: X forward, Y down, Z towards the side view), view.
const FACES: Array = [
	["Side", Vector3(0, 0, 1), 0.0, 0.0],  # the game's view
	["Other", Vector3(0, 0, -1), 180.0, 0.0],
	["Front", Vector3(1, 0, 0), 90.0, 0.0],
	["Back", Vector3(-1, 0, 0), -90.0, 0.0],
	["Top", Vector3(0, -1, 0), 0.0, 90.0],
	["Bottom", Vector3(0, 1, 0), 0.0, -90.0],
]
const SHOW_YAW_OFFSET: float = 28.0
const SHOW_PITCH_OFFSET: float = 22.0
const SIZE_PX: float = 116.0

var yaw: float = 0.0
var pitch: float = 0.0
var _hover: int = -1


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE_PX, SIZE_PX)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Click a face to look from that side. Right-drag on the stage turns the view freely."


func set_view(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = new_pitch
	queue_redraw()


func _show_view() -> SFStickView:
	return SFStickView.new(yaw + SHOW_YAW_OFFSET, Vector3.ZERO, size * 0.5, clampf(pitch + SHOW_PITCH_OFFSET, -62.0, 62.0))


## Visible faces, nearest last: [index, polygon, depth].
func _faces() -> Array:
	var view: SFStickView = _show_view()
	view.snap = false
	view.update()
	var half: float = size.x * 0.26
	var out: Array = []
	for i in FACES.size():
		var n: Vector3 = FACES[i][1]
		var d: float = view.depth(n) - view.depth(Vector3.ZERO)
		if d <= 0.02:
			continue
		var u: Vector3 = Vector3(n.y, n.z, n.x)
		var v: Vector3 = n.cross(u)
		var c: Vector3 = n * half
		var poly := PackedVector2Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			poly.append(view.to_screen(c + (u * corner.x + v * corner.y) * half))
		out.append([i, poly, d])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	return out


func _current_face() -> int:
	for i in FACES.size():
		if is_equal_approx(wrapf(yaw - FACES[i][2], -180.0, 180.0), 0.0) and is_equal_approx(pitch, FACES[i][3]):
			return i
	if absf(pitch) >= 89.0:
		return 4 if pitch > 0.0 else 5
	return -1


func _draw() -> void:
	var style: SFUiStyle = SFUiKit.style
	var accent: Color = style.accent if style != null else Color(0.29, 0.52, 0.97)
	var current: int = _current_face()
	var font: Font = get_theme_default_font()
	for f: Array in _faces():
		var i: int = f[0]
		var poly: PackedVector2Array = f[1]
		var shade: float = clampf(0.45 + 0.5 * f[2], 0.45, 0.95)
		var fill := Color(shade * 0.36, shade * 0.38, shade * 0.45, 0.95)
		if i == current:
			fill = accent
		elif i == _hover:
			fill = fill.lightened(0.25)
		draw_colored_polygon(poly, fill)
		draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0, 0, 0, 0.7), 1.0)
		var centre: Vector2 = (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
		var area: float = absf((poly[2] - poly[0]).cross(poly[3] - poly[1])) * 0.5
		var text: String = FACES[i][0]
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var face_w: float = minf(poly[0].distance_to(poly[1]), poly[1].distance_to(poly[2]))
		if area > 260.0 and w < face_w * 1.15 + 6.0:
			draw_string(font, centre + Vector2(-w * 0.5, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.95))


func _face_at(pos: Vector2) -> int:
	var faces: Array = _faces()
	for k in range(faces.size() - 1, -1, -1):
		if Geometry2D.is_point_in_polygon(pos, faces[k][1]):
			return faces[k][0]
	return -1


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm != null:
		var h: int = _face_at(mm.position)
		if h != _hover:
			_hover = h
			tooltip_text = ("Look from: %s" % FACES[h][0]) if h >= 0 else "Click a face to look from that side."
			queue_redraw()
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var i: int = _face_at(mb.position)
		if i >= 0:
			picked.emit(FACES[i][2], FACES[i][3])
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover >= 0:
		_hover = -1
		queue_redraw()
