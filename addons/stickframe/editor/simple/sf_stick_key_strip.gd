@tool
class_name SFStickKeyStrip
extends Control
## The Simple workspace's timeline (#228). A ruler with a tick on every frame boundary (labels every
## few frames, markers as flags), one row of keys and one row per effect. A frame is the cell from
## its tick to the next; the playhead covers the cell of the frame on screen.
##
## Everything is grabbed with the mouse:
## - ruler: click or drag to scrub; a marker flag drags along it;
## - key: click picks it (Shift adds to the pick), drag moves the picked keys together, its right
##   edge sets how long it holds; drag on empty key row draws a box to pick keys;
## - with two or more keys picked, the handles at both ends of the pick stretch or squeeze their
##   timing;
## - effect: drag to move, its left edge sets where it starts, its right edge how long it lasts.
## Ctrl+wheel zooms, Shift+wheel (or middle drag) scrolls along time.

signal edit_started
signal edit_finished

const RULER_HEIGHT: float = 22.0
const KEY_ROW: float = 30.0
const EFFECT_ROW: float = 16.0
const GAP: float = 4.0
const EDGE_PICK_PX: float = 5.0
const MIN_PX_PER_FRAME: float = 1.0
const MAX_PX_PER_FRAME: float = 80.0
const SIDE_PAD: float = 10.0
const HANDLE_W: float = 7.0

enum Drag { NONE, SCRUB, MOVE, HOLD, BOX, STRETCH_LEFT, STRETCH_RIGHT, EFFECT, EFFECT_START, EFFECT_END, MARKER, PAN }

var workspace: SFSimpleWorkspace
## Horizontal zoom (1 = the whole clip fits) and the first frame shown at the left edge.
var zoom: float = 1.0
var scroll: float = 0.0

var _drag: Drag = Drag.NONE
var _drag_index: int = -1
var _drag_from: float = 0.0
var _drag_start_pos: Vector2 = Vector2.ZERO
## Keys as they were when the drag started: [[frame, hold], ...].
var _base: Array = []
var _base_effect: Array = []
var _box: Rect2 = Rect2()
var _moved: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_CLICK
	clip_contents = true
	resized.connect(queue_redraw)


func _clip() -> SFStickClip:
	return workspace.clip if workspace != null else null


func _length() -> int:
	return maxi(_clip().get_length_frames(), 1) if _clip() != null else 1


## Height the rows need (the workspace's bottom pane scrolls when it is shorter).
func needed_height() -> float:
	var n: int = _clip().effects.size() if _clip() != null else 0
	return RULER_HEIGHT + GAP + KEY_ROW + GAP + n * EFFECT_ROW + GAP * 2.0


func update_size() -> void:
	custom_minimum_size.y = needed_height()
	queue_redraw()


func fit_px_per_frame() -> float:
	return clampf((size.x - SIDE_PAD * 2.0) / float(_length() + 1), 2.0, 24.0)


func px_per_frame() -> float:
	return clampf(fit_px_per_frame() * zoom, MIN_PX_PER_FRAME, MAX_PX_PER_FRAME)


## Left edge of frame [param frame]'s cell.
func frame_x(frame: float) -> float:
	return SIDE_PAD + (frame - scroll) * px_per_frame()


## The frame whose cell is under [param x].
func x_frame(x: float) -> int:
	return maxi(floori((x - SIDE_PAD) / px_per_frame() + scroll), 0)


## The frame boundary nearest [param x] (for edges: holds, lengths, stretching).
func x_boundary(x: float) -> int:
	return maxi(roundi((x - SIDE_PAD) / px_per_frame() + scroll), 0)


func _keys_top() -> float:
	return RULER_HEIGHT + GAP


func _keys_rect() -> Rect2:
	return Rect2(0.0, _keys_top(), size.x, KEY_ROW)


func _effect_row_y(i: int) -> float:
	return _keys_top() + KEY_ROW + GAP + i * EFFECT_ROW


func _key_rect(i: int) -> Rect2:
	var key: SFStickKey = _clip().keys[i]
	var x0: float = frame_x(key.frame)
	var x1: float = frame_x(key.frame + maxi(key.hold, 1))
	return Rect2(x0, _keys_top() + 2.0, maxf(x1 - x0 - 1.0, 3.0), KEY_ROW - 4.0)


func _effect_rect(i: int) -> Rect2:
	var e: SFStickEffect = _clip().effects[i]
	var x0: float = frame_x(e.frame)
	var x1: float = frame_x(e.end_frame(_clip().get_length_frames()))
	return Rect2(x0, _effect_row_y(i) + 1.0, maxf(x1 - x0, 6.0), EFFECT_ROW - 2.0)


## The span of the picked keys (first key's start to the last key's end), in frames.
func _selection_span() -> Vector2i:
	var sel: PackedInt32Array = workspace.selected_keys
	if sel.size() < 2:
		return Vector2i(-1, -1)
	var first: SFStickKey = _clip().keys[sel[0]]
	var last: SFStickKey = _clip().keys[sel[sel.size() - 1]]
	return Vector2i(first.frame, last.frame + maxi(last.hold, 1))


func _stretch_handles() -> Array[Rect2]:
	var span: Vector2i = _selection_span()
	if span.x < 0:
		return []
	var y: float = _keys_top()
	return [Rect2(frame_x(span.x) - HANDLE_W, y, HANDLE_W, KEY_ROW), Rect2(frame_x(span.y), y, HANDLE_W, KEY_ROW)]


func _draw() -> void:
	var style: SFUiStyle = SFUiKit.style
	var well: Color = style.well if style != null else Color(0.1, 0.1, 0.12)
	var accent: Color = style.accent if style != null else Color(0.29, 0.52, 0.97)
	var soft: Color = style.accent_soft if style != null else Color(0.18, 0.31, 0.56)
	var dim: Color = style.text_dim if style != null else Color(0.55, 0.58, 0.63)
	var text: Color = style.text if style != null else Color(0.9, 0.9, 0.92)
	draw_rect(Rect2(Vector2.ZERO, size), well)
	var clip: SFStickClip = _clip()
	if clip == null:
		return
	var font: Font = get_theme_default_font()
	var ppf: float = px_per_frame()
	var length: int = clip.get_length_frames()
	# Clip end shading.
	var end_x: float = frame_x(length)
	if end_x < size.x:
		draw_rect(Rect2(end_x, 0, size.x - end_x, size.y), Color(0, 0, 0, 0.25))
	# Ruler: a tick on every frame boundary (when there is room), taller every 5, labelled every few.
	var label_every: int = 1
	for step: int in [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000]:
		label_every = step
		if step * ppf >= 34.0:
			break
	var first: int = maxi(floori(scroll), 0)
	var last: int = ceili(scroll + (size.x - SIDE_PAD) / ppf) + 1
	for f in range(first, last + 1):
		var x: float = frame_x(f)
		var tall: float = 0.0
		if f % label_every == 0:
			tall = 10.0
		elif f % 5 == 0 and ppf >= 3.0:
			tall = 6.0
		elif ppf >= 5.0:
			tall = 3.0
		if tall > 0.0:
			draw_line(Vector2(x, RULER_HEIGHT - tall), Vector2(x, RULER_HEIGHT), dim, 1.0)
		if f % label_every == 0:
			draw_string(font, Vector2(x + 2, RULER_HEIGHT - 9), str(f), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, dim)
			# Faint grid line through the rows.
			draw_line(Vector2(x, RULER_HEIGHT), Vector2(x, size.y), Color(1, 1, 1, 0.05), 1.0)
	draw_line(Vector2(0, RULER_HEIGHT), Vector2(size.x, RULER_HEIGHT), Color(1, 1, 1, 0.12), 1.0)
	# Markers: flags on the ruler.
	for m: SFMarker in clip.markers:
		var mx: float = frame_x(m.frame)
		draw_line(Vector2(mx, 2), Vector2(mx, RULER_HEIGHT), Color(1, 0.8, 0.3, 0.9), 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(mx, 2), Vector2(mx + 7, 5), Vector2(mx, 8)]), Color(1, 0.8, 0.3, 0.9))
	# Keys.
	var key_rect: Rect2 = _keys_rect()
	draw_rect(key_rect, Color(1, 1, 1, 0.03))
	var mid_y: float = key_rect.get_center().y
	var current: int = clip.key_before(workspace.frame)
	for i in clip.keys.size():
		var key: SFStickKey = clip.keys[i]
		var r: Rect2 = _key_rect(i)
		if i + 1 < clip.keys.size() and clip.keys[i + 1].frame > key.frame + key.hold:
			# Inbetween to the next key.
			draw_dashed_line(Vector2(r.end.x, mid_y), Vector2(frame_x(clip.keys[i + 1].frame), mid_y), dim, 1.0, 3.0)
		var picked: bool = workspace.selected_keys.has(i)
		draw_rect(r, accent if i == current else soft)
		if picked:
			draw_rect(r.grow(1.0), Color(1, 1, 1, 0.95), false, 2.0)
		# Grab strip on the right edge (hold).
		if r.size.x > 8.0:
			draw_rect(Rect2(r.end.x - 3.0, r.position.y + 3.0, 2.0, r.size.y - 6.0), Color(1, 1, 1, 0.35))
		var d: float = minf(5.0, r.size.y * 0.3)
		draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 2, mid_y - d), Vector2(r.position.x + 2 + d, mid_y), Vector2(r.position.x + 2, mid_y + d)]), Color(1, 1, 1, 0.9))
	for h in _stretch_handles():
		draw_rect(h, Color(1, 0.85, 0.3, 0.9))
	# Effects: one row each.
	for i in clip.effects.size():
		var e: SFStickEffect = clip.effects[i]
		var r: Rect2 = _effect_rect(i)
		var tint: Color = e.color if e.color.a > 0.0 else Color(1.0, 0.7, 0.25)
		var on: bool = i == workspace.selected_effect_index
		draw_rect(r, Color(tint, 0.95 if on else 0.6))
		if on:
			draw_rect(r.grow(1.0), Color(1, 1, 1, 0.95), false, 1.5)
		draw_rect(Rect2(r.position.x, r.position.y, 2.0, r.size.y), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(r.end.x - 2.0, r.position.y, 2.0, r.size.y), Color(0, 0, 0, 0.5))
		draw_string(font, r.position + Vector2(5, r.size.y - 3), e.label(), HORIZONTAL_ALIGNMENT_LEFT, maxf(r.size.x - 8.0, 1.0), 10, Color(0, 0, 0, 0.85))
		# Path keys: where the effect was placed and aimed (diamonds).
		for k in e.moves:
			var kx: float = frame_x(e.frame + k.frame) + maxf(ppf, 1.0) * 0.5
			var ky: float = r.position.y + r.size.y * 0.5
			var kd: float = minf(5.0, r.size.y * 0.4)
			draw_colored_polygon(PackedVector2Array([Vector2(kx, ky - kd), Vector2(kx + kd, ky), Vector2(kx, ky + kd), Vector2(kx - kd, ky)]), Color(1, 1, 1, 0.95))
	if _drag == Drag.BOX:
		draw_rect(_box, Color(accent, 0.15))
		draw_rect(_box, accent, false, 1.0)
	# Playhead: the cell of the frame on screen, its left edge as the line, the frame on a tag.
	var px: float = frame_x(workspace.frame)
	draw_rect(Rect2(px, RULER_HEIGHT, maxf(ppf, 1.0), size.y - RULER_HEIGHT), Color(1, 1, 1, 0.08))
	draw_line(Vector2(px, 0), Vector2(px, size.y), Color(1, 1, 1, 0.95), 1.5)
	var tag: String = str(workspace.frame)
	var tw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 6.0
	draw_rect(Rect2(px - tw * 0.5, 0, tw, 13), Color(1, 1, 1, 0.95))
	draw_string(font, Vector2(px - tw * 0.5 + 3, 10), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.08, 0.08, 0.1))
	var _unused: Color = text


func _effect_hit(pos: Vector2) -> Array:
	# [effect index, part: 0 body, 1 start edge, 2 end edge] or [-1, 0].
	var clip: SFStickClip = _clip()
	for i in range(clip.effects.size() - 1, -1, -1):
		var r: Rect2 = _effect_rect(i)
		if r.grow(1.0).has_point(pos):
			if pos.x <= r.position.x + EDGE_PICK_PX:
				return [i, 1]
			if pos.x >= r.end.x - EDGE_PICK_PX:
				return [i, 2]
			return [i, 0]
	return [-1, 0]


func _key_hit(pos: Vector2) -> Array:
	# [key index, true when on its right edge] or [-1, false].
	if not _keys_rect().has_point(pos):
		return [-1, false]
	var clip: SFStickClip = _clip()
	for i in range(clip.keys.size() - 1, -1, -1):
		var r: Rect2 = _key_rect(i)
		if pos.x >= r.position.x and pos.x <= r.end.x + EDGE_PICK_PX * 0.5:
			return [i, pos.x >= r.end.x - EDGE_PICK_PX]
	return [-1, false]


func _marker_hit(pos: Vector2) -> int:
	if pos.y > RULER_HEIGHT:
		return -1
	var clip: SFStickClip = _clip()
	for i in clip.markers.size():
		if absf(pos.x - frame_x(clip.markers[i].frame)) <= 5.0 and pos.y <= 12.0:
			return i
	return -1


func _snapshot() -> void:
	_base.clear()
	for k: SFStickKey in _clip().keys:
		_base.append([k.frame, k.hold])


func _begin(kind: Drag) -> void:
	_drag = kind
	_moved = false
	if kind != Drag.SCRUB and kind != Drag.BOX and kind != Drag.PAN:
		edit_started.emit()


func _gui_input(event: InputEvent) -> void:
	if workspace != null and event is InputEventKey:
		# Shortcuts first, so arrows don't move the editor's focus and Space doesn't press buttons.
		if workspace.handle_key(event):
			accept_event()
		return
	if _clip() == null:
		return
	var mb := event as InputEventMouseButton
	if mb != null:
		_mouse_button(mb)
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _drag != Drag.NONE:
		_mouse_drag(mm)
		accept_event()


func _mouse_button(mb: InputEventMouseButton) -> void:
	if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var dir: float = 1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
		if mb.ctrl_pressed:
			var at: float = (mb.position.x - SIDE_PAD) / px_per_frame() + scroll
			zoom = clampf(zoom * (1.25 if dir > 0.0 else 0.8), 0.25, 40.0)
			scroll = maxf(at - (mb.position.x - SIDE_PAD) / px_per_frame(), 0.0)
		elif mb.shift_pressed:
			scroll = maxf(scroll - dir * 40.0 / px_per_frame(), 0.0)
		else:
			return  # plain wheel scrolls the rows (the pane around the timeline)
		queue_redraw()
		accept_event()
		return
	if mb.button_index == MOUSE_BUTTON_MIDDLE:
		if mb.pressed:
			_drag = Drag.PAN
			_drag_start_pos = mb.position
			_drag_from = scroll
		else:
			_drag = Drag.NONE
		accept_event()
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if not mb.pressed:
		_finish()
		return
	if workspace.playing:
		workspace.stop()
	_drag_start_pos = mb.position
	var clip: SFStickClip = _clip()
	var marker: int = _marker_hit(mb.position)
	if marker >= 0:
		_drag_index = marker
		_drag_from = clip.markers[marker].frame
		_begin(Drag.MARKER)
		return
	if mb.position.y < RULER_HEIGHT:
		_begin(Drag.SCRUB)
		workspace.set_frame(x_frame(mb.position.x))
		return
	var handles: Array[Rect2] = _stretch_handles()
	for h in handles.size():
		if handles[h].grow(2.0).has_point(mb.position):
			_snapshot()
			_begin(Drag.STRETCH_LEFT if h == 0 else Drag.STRETCH_RIGHT)
			return
	var fx: Array = _effect_hit(mb.position)
	if fx[0] >= 0:
		_drag_index = fx[0]
		var e: SFStickEffect = clip.effects[fx[0]]
		_base_effect = [e.frame, e.length if e.length > 0 else e.end_frame(clip.get_length_frames()) - e.frame]
		_drag_from = x_frame(mb.position.x)
		workspace.select_effect(fx[0])
		_begin([Drag.EFFECT, Drag.EFFECT_START, Drag.EFFECT_END][fx[1]])
		return
	var hit: Array = _key_hit(mb.position)
	if hit[0] >= 0:
		_drag_index = hit[0]
		_snapshot()
		if hit[1] and not mb.shift_pressed:
			workspace.select_keys(PackedInt32Array([hit[0]]))
			_begin(Drag.HOLD)
			return
		if mb.shift_pressed:
			workspace.toggle_key_selected(hit[0])
		elif not workspace.selected_keys.has(hit[0]):
			workspace.select_keys(PackedInt32Array([hit[0]]))
		_drag_from = x_frame(mb.position.x)
		workspace.set_frame(clip.keys[hit[0]].frame)
		_begin(Drag.MOVE)
		return
	if _keys_rect().has_point(mb.position):
		# Empty key row: scrub there, and a drag draws a box that picks keys.
		if not mb.shift_pressed:
			workspace.select_keys(PackedInt32Array())
		workspace.set_frame(x_frame(mb.position.x))
		_box = Rect2(mb.position, Vector2.ZERO)
		_begin(Drag.BOX)
		return
	_begin(Drag.SCRUB)
	workspace.set_frame(x_frame(mb.position.x))


func _mouse_drag(mm: InputEventMouseMotion) -> void:
	var clip: SFStickClip = _clip()
	var at: int = x_frame(mm.position.x)
	_moved = _moved or mm.position.distance_to(_drag_start_pos) > 2.0
	match _drag:
		Drag.PAN:
			scroll = maxf(_drag_from - (mm.position.x - _drag_start_pos.x) / px_per_frame(), 0.0)
			queue_redraw()
		Drag.SCRUB:
			workspace.set_frame(at)
		Drag.BOX:
			_box = Rect2(_drag_start_pos, Vector2.ZERO).expand(mm.position)
			var picked := PackedInt32Array()
			for i in clip.keys.size():
				if _key_rect(i).intersects(_box):
					picked.append(i)
			workspace.select_keys(picked)
			queue_redraw()
		Drag.MOVE:
			if _moved:
				workspace.retime_keys(_base, workspace.selected_keys, at - int(_drag_from))
		Drag.HOLD:
			var key: Array = _base[_drag_index]
			workspace.set_key_hold(_drag_index, x_boundary(mm.position.x) - int(key[0]))
		Drag.STRETCH_LEFT, Drag.STRETCH_RIGHT:
			var sel: PackedInt32Array = workspace.selected_keys
			var start: int = int(_base[sel[0]][0])
			var end: int = int(_base[sel[sel.size() - 1]][0]) + maxi(int(_base[sel[sel.size() - 1]][1]), 1)
			var span: float = float(end - start)
			var edge: int = x_boundary(mm.position.x)
			if _drag == Drag.STRETCH_RIGHT:
				workspace.retime_keys(_base, sel, 0, start, maxf(float(edge - start), 1.0) / span)
			else:
				workspace.retime_keys(_base, sel, 0, end, maxf(float(end - edge), 1.0) / span)
		Drag.EFFECT:
			workspace.set_effect_span(_drag_index, int(_base_effect[0]) + at - int(_drag_from), int(_base_effect[1]))
		Drag.EFFECT_START:
			var end: int = int(_base_effect[0]) + int(_base_effect[1])
			var start: int = mini(x_boundary(mm.position.x), end - 1)
			workspace.set_effect_span(_drag_index, start, end - start)
		Drag.EFFECT_END:
			workspace.set_effect_span(_drag_index, int(_base_effect[0]), maxi(x_boundary(mm.position.x) - int(_base_effect[0]), 1))
		Drag.MARKER:
			workspace.move_marker(_drag_index, at)


func _finish() -> void:
	var was: Drag = _drag
	_drag = Drag.NONE
	if was in [Drag.MOVE, Drag.HOLD, Drag.STRETCH_LEFT, Drag.STRETCH_RIGHT, Drag.EFFECT, Drag.EFFECT_START, Drag.EFFECT_END, Drag.MARKER]:
		edit_finished.emit()
	queue_redraw()


func _notification(what: int) -> void:
	# Take the keys when the mouse comes over, unless a text field is being typed in.
	if what == NOTIFICATION_MOUSE_ENTER and workspace != null and is_visible_in_tree():
		var focused: Control = get_viewport().gui_get_focus_owner()
		if not (focused is LineEdit or focused is TextEdit or focused is SpinBox):
			grab_focus()
