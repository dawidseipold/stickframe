@tool
class_name SFStickKeyStrip
extends Control
## The Simple workspace's timeline (#228): one row of keys. Each key is a block as long as it is
## held; a thin line joins it to the next key where the drawing inbetweens. Click or drag on empty
## space to scrub; drag a key to move it; drag a key's right edge to change how long it holds.

signal edit_started
signal edit_finished

const RULER_HEIGHT: float = 18.0
const EDGE_PICK_PX: float = 5.0
const MIN_PX_PER_FRAME: float = 2.0
const MAX_PX_PER_FRAME: float = 24.0
const SIDE_PAD: float = 10.0

var workspace: SFSimpleWorkspace

enum Drag { NONE, SCRUB, MOVE, HOLD, EFFECT }

## Height of one effect lane under the keys.
const EFFECT_ROW: float = 12.0
var _drag: Drag = Drag.NONE
var _drag_key: int = -1
var _drag_offset: int = 0


func _ready() -> void:
	custom_minimum_size.y = 64
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_CLICK
	resized.connect(queue_redraw)


func _length() -> int:
	return maxi(workspace.clip.get_length_frames(), 1) if workspace != null and workspace.clip != null else 1


func px_per_frame() -> float:
	return clampf((size.x - SIDE_PAD * 2.0) / float(_length() + 1), MIN_PX_PER_FRAME, MAX_PX_PER_FRAME)


func frame_x(frame: float) -> float:
	return SIDE_PAD + frame * px_per_frame()


func x_frame(x: float) -> int:
	return maxi(floori((x - SIDE_PAD) / px_per_frame()), 0)


func _draw() -> void:
	var style: SFUiStyle = SFUiKit.style
	var well: Color = style.well if style != null else Color(0.1, 0.1, 0.12)
	var accent: Color = style.accent if style != null else Color(0.29, 0.52, 0.97)
	var soft: Color = style.accent_soft if style != null else Color(0.18, 0.31, 0.56)
	var dim: Color = style.text_dim if style != null else Color(0.55, 0.58, 0.63)
	draw_rect(Rect2(Vector2.ZERO, size), well)
	if workspace == null or workspace.clip == null:
		return
	var clip: SFStickClip = workspace.clip
	var font: Font = get_theme_default_font()
	var ppf: float = px_per_frame()
	var every: int = 1
	for step: int in [1, 5, 10, 20, 50, 100, 200, 500]:
		every = step
		if step * ppf >= 36.0:
			break
	var f: int = 0
	while f <= _length():
		var x: float = frame_x(f)
		draw_line(Vector2(x, RULER_HEIGHT - 5), Vector2(x, RULER_HEIGHT), dim, 1.0)
		draw_string(font, Vector2(x + 2, RULER_HEIGHT - 6), str(f), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, dim)
		f += every
	var row_top: float = RULER_HEIGHT + 6.0
	var row_h: float = _keys_bottom() - row_top
	var mid_y: float = row_top + row_h * 0.5
	var current: int = clip.key_before(workspace.frame)
	for i in clip.keys.size():
		var key: SFStickKey = clip.keys[i]
		var x0: float = frame_x(key.frame)
		var x1: float = frame_x(key.frame + maxi(key.hold, 1))
		if i + 1 < clip.keys.size() and clip.keys[i + 1].frame > key.frame + key.hold:
			draw_line(Vector2(x1, mid_y), Vector2(frame_x(clip.keys[i + 1].frame), mid_y), dim, 1.0)
		var block := Rect2(Vector2(x0, row_top), Vector2(maxf(x1 - x0 - 1.0, 2.0), row_h))
		draw_rect(block, accent if i == current else soft)
		var d: float = minf(5.0, row_h * 0.3)
		var dpts := PackedVector2Array([Vector2(x0 + 1, mid_y - d), Vector2(x0 + 1 + d, mid_y), Vector2(x0 + 1, mid_y + d)])
		draw_colored_polygon(dpts, Color(1, 1, 1, 0.9))
	for m: SFMarker in clip.markers:
		var mx: float = frame_x(m.frame)
		draw_line(Vector2(mx, row_top - 5), Vector2(mx, row_top), Color(1, 0.8, 0.3, 0.8), 2.0)
	var length: int = clip.get_length_frames()
	for i in clip.effects.size():
		var r: Rect2 = _effect_rect(i)
		var e: SFStickEffect = clip.effects[i]
		var tint: Color = e.color if e.color.a > 0.0 else Color(1.0, 0.7, 0.25)
		draw_rect(r, Color(tint, 0.95 if i == workspace.selected_effect_index else 0.55))
		draw_string(font, r.position + Vector2(3, r.size.y - 2), e.label(), HORIZONTAL_ALIGNMENT_LEFT, maxf(r.size.x - 4.0, 1.0), 10, Color(0, 0, 0, 0.85))
	var _unused: int = length
	var px: float = frame_x(workspace.frame) + ppf * 0.5
	draw_line(Vector2(px, 0), Vector2(px, size.y), Color(1, 1, 1, 0.9), 2.0)


func _lanes() -> int:
	return mini(workspace.clip.effects.size(), 4) if workspace != null and workspace.clip != null else 0


func _keys_bottom() -> float:
	return size.y - 8.0 - _lanes() * (EFFECT_ROW + 2.0)


## Rect of effect [param i] in its lane (effects share up to four lanes, by index).
func _effect_rect(i: int) -> Rect2:
	var clip: SFStickClip = workspace.clip
	var e: SFStickEffect = clip.effects[i]
	var lane: int = i % maxi(_lanes(), 1)
	var y: float = _keys_bottom() + 4.0 + lane * (EFFECT_ROW + 2.0)
	var x0: float = frame_x(e.frame)
	var x1: float = frame_x(e.end_frame(clip.get_length_frames()))
	return Rect2(Vector2(x0, y), Vector2(maxf(x1 - x0, 6.0), EFFECT_ROW))


func _effect_hit(pos: Vector2) -> int:
	if workspace == null or workspace.clip == null:
		return -1
	for i in range(workspace.clip.effects.size() - 1, -1, -1):
		if _effect_rect(i).grow(1.0).has_point(pos):
			return i
	return -1


func _key_hit(pos: Vector2) -> Array:
	# [key index, true when on its right edge] or [-1, false].
	var clip: SFStickClip = workspace.clip
	for i in range(clip.keys.size() - 1, -1, -1):
		var key: SFStickKey = clip.keys[i]
		var x0: float = frame_x(key.frame)
		var x1: float = frame_x(key.frame + maxi(key.hold, 1))
		if pos.y >= RULER_HEIGHT and pos.y <= _keys_bottom() and pos.x >= x0 and pos.x <= x1 + EDGE_PICK_PX * 0.5:
			return [i, pos.x >= x1 - EDGE_PICK_PX]
	return [-1, false]


func _gui_input(event: InputEvent) -> void:
	if workspace != null and event is InputEventKey:
		# Shortcuts first, so arrows don't move the editor's focus and Space doesn't press buttons.
		if workspace.handle_key(event):
			accept_event()
		return
	if workspace == null or workspace.clip == null:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			var fx: int = _effect_hit(mb.position)
			var hit: Array = _key_hit(mb.position)
			if fx >= 0 and not workspace.playing:
				_drag = Drag.EFFECT
				_drag_key = fx
				_drag_offset = x_frame(mb.position.x) - workspace.clip.effects[fx].frame
				edit_started.emit()
				workspace.select_effect(fx)
			elif hit[0] >= 0 and not workspace.playing:
				_drag_key = hit[0]
				_drag = Drag.HOLD if hit[1] else Drag.MOVE
				_drag_offset = x_frame(mb.position.x) - workspace.clip.keys[_drag_key].frame
				edit_started.emit()
				if _drag == Drag.MOVE:
					workspace.set_frame(workspace.clip.keys[_drag_key].frame)
			else:
				_drag = Drag.SCRUB
				workspace.set_frame(x_frame(mb.position.x))
		else:
			if _drag == Drag.MOVE or _drag == Drag.HOLD or _drag == Drag.EFFECT:
				edit_finished.emit()
			_drag = Drag.NONE
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm == null or _drag == Drag.NONE:
		return
	var at: int = x_frame(mm.position.x)
	match _drag:
		Drag.SCRUB:
			workspace.set_frame(at)
		Drag.MOVE:
			workspace.move_key(_drag_key, at - _drag_offset)
		Drag.EFFECT:
			workspace.move_effect(_drag_key, at - _drag_offset)
		Drag.HOLD:
			var key: SFStickKey = workspace.clip.keys[_drag_key]
			workspace.set_key_hold(_drag_key, at - key.frame + 1)
	accept_event()


func _notification(what: int) -> void:
	# Take the keys when the mouse comes over, unless a text field is being typed in.
	if what == NOTIFICATION_MOUSE_ENTER and workspace != null and is_visible_in_tree():
		var focused: Control = get_viewport().gui_get_focus_owner()
		if not (focused is LineEdit or focused is TextEdit or focused is SpinBox):
			grab_focus()
