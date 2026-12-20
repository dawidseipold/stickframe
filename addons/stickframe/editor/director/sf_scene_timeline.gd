@tool
class_name SFSceneTimeline
extends Control
## The scene timeline of the Direct workspace (#35, #36): a ruler in seconds and game ticks, the
## shot lane (one block per shot in its camera's colour, the transition drawn at its start), the time
## lane (speed spans as bars, holds as pause marks), then one lane per camera with its keys (diamonds)
## and shakes (waves).
##
## Mouse: click or drag on the ruler or an empty spot = move the playhead; click a lane = select
## its camera, shot or time span; drag a key or the start of a shot = move it; wheel = scroll;
## Ctrl+wheel = zoom.

signal tick_changed(tick: int)
signal camera_selected(index: int)
## A key was dragged from [param from] to [param to] (not moved yet: the workspace moves it).
signal key_moved(camera: int, from: int, to: int)
signal shot_selected(index: int)
## The start of shot [param index] was dragged to [param to] (not moved yet).
signal shot_moved(index: int, to: int)
signal span_selected(index: int)
signal shutter_selected(index: int)

## Gap between the labels and tick 0, so a key on tick 0 shows whole.
const PAD: float = 10.0

@export var tick_width: float = 4.0
@export var min_tick_width: float = 0.5
@export var max_tick_width: float = 24.0
@export var label_width: float = 110.0
@export var ruler_height: float = 28.0
@export var lane_height: float = 26.0
@export var shot_lane_height: float = 32.0
@export var time_lane_height: float = 22.0
@export var time_colour: Color = Color(0.45, 0.8, 1.0)
@export var background_colour: Color = Color(0.13, 0.14, 0.16)
@export var lane_colour: Color = Color(0.17, 0.18, 0.21)
@export var selected_lane_colour: Color = Color(0.2, 0.24, 0.33)
@export var key_colour: Color = Color(0.95, 0.8, 0.35)
@export var shake_colour: Color = Color(1.0, 0.55, 0.4)
@export var playhead_colour: Color = Color(1.0, 0.35, 0.3)
@export var text_colour: Color = Color(0.75, 0.77, 0.82)

var scene: SFScene:
	set(value):
		scene = value
		_fit_height()
		queue_redraw()
var tick: int = 0:
	set(value):
		tick = maxi(value, 0)
		queue_redraw()
var selected_camera: int = -1:
	set(value):
		selected_camera = value
		queue_redraw()
var selected_shot: int = -1:
	set(value):
		selected_shot = value
		queue_redraw()
var selected_span: int = -1:
	set(value):
		selected_span = value
		queue_redraw()
var selected_shutter: int = -1:
	set(value):
		selected_shutter = value
		queue_redraw()
var scroll: float = 0.0
var _drag_shot: int = -1
var _scrubbing: bool = false
var _drag_camera: int = -1
var _drag_from: int = -1
var _drag_to: int = -1


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	_fit_height()


## Redraws and refits after cameras were added or removed.
func refresh() -> void:
	_fit_height()
	queue_redraw()


func _fit_height() -> void:
	var lanes: int = maxi(scene.scene_cameras.size() if scene != null else 0, 1)
	custom_minimum_size.y = _cameras_top() + lanes * lane_height + 6.0


func _shots_top() -> float:
	return ruler_height


func _time_top() -> float:
	return ruler_height + shot_lane_height


func _cameras_top() -> float:
	return ruler_height + shot_lane_height + time_lane_height


## Colour of camera [param index] in the shot lane.
static func camera_colour(index: int) -> Color:
	return Color.from_hsv(fposmod(0.58 + index * 0.17, 1.0), 0.45, 0.75)


func tick_to_x(t: float) -> float:
	return label_width + PAD + t * tick_width - scroll


func x_to_tick(x: float) -> int:
	return maxi(roundi((x - label_width - PAD + scroll) / tick_width), 0)


## The camera lane under [param y], or -1.
func lane_at(y: float) -> int:
	if scene == null or y < _cameras_top():
		return -1
	var i: int = floori((y - _cameras_top()) / lane_height)
	return i if i < scene.scene_cameras.size() else -1


## The key tick under [param pos] on its lane, or -1.
func key_at_position(pos: Vector2) -> Vector2i:
	var lane: int = lane_at(pos.y)
	if lane < 0:
		return Vector2i(-1, -1)
	var cam: SFCameraData = scene.scene_cameras[lane]
	for key in cam.keys:
		if absf(tick_to_x(key.tick) - pos.x) <= 7.0:
			return Vector2i(lane, key.tick)
	return Vector2i(-1, -1)


## The shot whose start edge is under [param pos] (within a few pixels), or -1.
func shot_edge_at(pos: Vector2) -> int:
	if scene == null or pos.y < _shots_top() or pos.y >= _time_top():
		return -1
	for i in scene.shots.size():
		if absf(tick_to_x(scene.shots[i].tick) - pos.x) <= 6.0:
			return i
	return -1


## The shot drawn under [param pos] on the shot lane, or -1.
func shot_at(pos: Vector2) -> int:
	if scene == null or pos.y < _shots_top() or pos.y >= _time_top():
		return -1
	var t: float = (pos.x - label_width - PAD + scroll) / tick_width
	var found: int = -1
	for i in scene.shots.size():
		if scene.shots[i].tick <= t:
			found = i
	return found


## The shutter drawn under [param pos] on the time lane, or -1.
func shutter_at(pos: Vector2) -> int:
	if scene == null or pos.y < _time_top() or pos.y >= _cameras_top():
		return -1
	var t: float = (pos.x - label_width - PAD + scroll) / tick_width
	for i in scene.shutters.size():
		var sh: SFShutter = scene.shutters[i]
		if t >= sh.tick - 2 and t <= sh.tick + sh.duration:
			return i
	return -1


## The time span under [param pos] on the time lane, or -1.
func span_at(pos: Vector2) -> int:
	if scene == null or pos.y < _time_top() or pos.y >= _cameras_top():
		return -1
	var t: float = (pos.x - label_width - PAD + scroll) / tick_width
	for i in scene.time_spans.size():
		var span: SFTimeSpan = scene.time_spans[i]
		if span.kind == SFTimeSpan.Kind.SPEED and t >= span.tick and t <= span.end_tick:
			return i
		if span.kind == SFTimeSpan.Kind.HOLD and absf(tick_to_x(span.tick) - pos.x) <= 8.0:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var up: bool = mb.button_index == MOUSE_BUTTON_WHEEL_UP
			if mb.ctrl_pressed:
				var at: float = (mb.position.x - label_width - PAD + scroll) / tick_width
				tick_width = clampf(tick_width * (1.25 if up else 0.8), min_tick_width, max_tick_width)
				scroll = maxf(at * tick_width - (mb.position.x - label_width - PAD), 0.0)
			else:
				scroll = maxf(scroll + (-40.0 if up else 40.0), 0.0)
			queue_redraw()
			accept_event()
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			var edge: int = shot_edge_at(mb.position)
			if edge >= 0:
				_drag_shot = edge
				_drag_to = scene.shots[edge].tick
				selected_shot = edge
				shot_selected.emit(edge)
				accept_event()
				return
			var on_shot: int = shot_at(mb.position)
			if on_shot >= 0:
				selected_shot = on_shot
				shot_selected.emit(on_shot)
			var on_shutter: int = shutter_at(mb.position)
			if on_shutter >= 0:
				selected_shutter = on_shutter
				shutter_selected.emit(on_shutter)
			var on_span: int = span_at(mb.position) if on_shutter < 0 else -1
			if on_span >= 0:
				selected_span = on_span
				span_selected.emit(on_span)
			var hit: Vector2i = key_at_position(mb.position)
			if hit.x >= 0:
				_drag_camera = hit.x
				_drag_from = hit.y
				_drag_to = hit.y
				_select(hit.x)
			else:
				var lane: int = lane_at(mb.position.y)
				if lane >= 0:
					_select(lane)
				_scrubbing = true
			_set_tick(x_to_tick(mb.position.x) if hit.x < 0 else hit.y)
		else:
			if _drag_camera >= 0 and _drag_to != _drag_from:
				key_moved.emit(_drag_camera, _drag_from, _drag_to)
			if _drag_shot >= 0 and _drag_to != scene.shots[_drag_shot].tick:
				shot_moved.emit(_drag_shot, _drag_to)
			_drag_camera = -1
			_drag_shot = -1
			_scrubbing = false
			queue_redraw()
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _drag_camera >= 0 or _drag_shot >= 0:
			_drag_to = x_to_tick(mm.position.x)
			queue_redraw()
		elif _scrubbing:
			_set_tick(x_to_tick(mm.position.x))
		accept_event()


func _select(lane: int) -> void:
	if lane != selected_camera:
		selected_camera = lane
		camera_selected.emit(lane)


func _set_tick(t: int) -> void:
	if t != tick:
		tick = t
		tick_changed.emit(t)


func _get_tooltip(at_position: Vector2) -> String:
	var hit: Vector2i = key_at_position(at_position)
	if hit.x >= 0:
		return "Key at tick %d (%.2f s). Drag to move it." % [hit.y, hit.y / float(SFClock.TICKS_PER_SECOND)]
	if at_position.y < ruler_height:
		return "Click or drag to move the playhead. Ctrl+wheel zooms."
	if at_position.y < _time_top():
		return "Shots: click one to set its camera and transition; drag its start to move the cut."
	if at_position.y < _cameras_top():
		return "Time: slow-mo, fast and hold spans, shutters. Click one to change it."
	return "Click a lane to select its camera."


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), background_colour)
	var font: Font = get_theme_default_font()
	var fs: int = get_theme_default_font_size()
	var length: int = scene.get_length() if scene != null else SFClock.TICKS_PER_SECOND
	# Lanes.
	var cams: Array[SFCameraData] = scene.scene_cameras if scene != null else ([] as Array[SFCameraData])
	for i in cams.size():
		var top: float = _cameras_top() + i * lane_height
		draw_rect(Rect2(0, top + 1, size.x, lane_height - 2), selected_lane_colour if i == selected_camera else lane_colour)
		var cam: SFCameraData = cams[i]
		var mid: float = top + lane_height * 0.5
		for shake in cam.shakes:
			var x0: float = tick_to_x(shake.tick)
			var x1: float = tick_to_x(shake.tick + shake.get_length_ticks())
			var pts := PackedVector2Array()
			var n: int = 24
			for k in n + 1:
				var u: float = k / float(n)
				pts.append(Vector2(lerpf(x0, x1, u), mid + sin(u * 18.0) * (1.0 - u) * lane_height * 0.3))
			draw_polyline(pts, shake_colour, 1.5)
		for key in cam.keys:
			var t: int = key.tick
			if i == _drag_camera and t == _drag_from:
				t = _drag_to
			_diamond(Vector2(tick_to_x(t), mid), 6.0, key_colour)
	_draw_shots(font, fs, length)
	_draw_time(font, fs)
	# End of the scene.
	var end_x: float = tick_to_x(length)
	if end_x < size.x:
		draw_rect(Rect2(end_x, ruler_height, size.x - end_x, size.y - ruler_height), Color(0, 0, 0, 0.35))
	# Labels column.
	draw_rect(Rect2(0, 0, label_width, size.y), background_colour)
	draw_string(font, Vector2(8, _shots_top() + shot_lane_height * 0.5 + fs * 0.35), "Shots", HORIZONTAL_ALIGNMENT_LEFT, label_width - 12, fs, text_colour)
	draw_string(font, Vector2(8, _time_top() + time_lane_height * 0.5 + fs * 0.35), "Time", HORIZONTAL_ALIGNMENT_LEFT, label_width - 12, fs, text_colour)
	for i in cams.size():
		var top: float = _cameras_top() + i * lane_height
		var text: String = cams[i].label if not cams[i].label.is_empty() else String(cams[i].id)
		draw_string(font, Vector2(8, top + lane_height * 0.5 + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, label_width - 12, fs, text_colour if i != selected_camera else key_colour)
	if cams.is_empty():
		draw_string(font, Vector2(8, _cameras_top() + lane_height * 0.5 + fs * 0.35), "No cameras yet", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(text_colour, 0.6))
	# Ruler: a stroke per tick when roomy, a label per second (or quarter second when zoomed in).
	draw_rect(Rect2(label_width, 0, size.x - label_width, ruler_height), lane_colour)
	var step: int = SFClock.TICKS_PER_SECOND
	if tick_width >= 8.0:
		step = SFClock.TICKS_PER_SECOND / 4
	elif tick_width >= 3.0:
		step = SFClock.TICKS_PER_SECOND / 2
	var first: int = maxi(x_to_tick(label_width) - step, 0)
	var last: int = x_to_tick(size.x) + step
	for t in range(first - first % step, last, step):
		var x: float = tick_to_x(t)
		if x < label_width + PAD - 1.0:
			continue
		draw_line(Vector2(x, ruler_height - 10), Vector2(x, ruler_height), text_colour)
		draw_string(font, Vector2(x + 3, ruler_height - 12), "%ss · %d" % [String.num(t / float(SFClock.TICKS_PER_SECOND), 2), t], HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, text_colour)
	# Playhead.
	var px: float = tick_to_x(tick)
	if px >= label_width:
		draw_line(Vector2(px, 0), Vector2(px, size.y), playhead_colour, 2.0)


func _draw_shots(font: Font, fs: int, length: int) -> void:
	var top: float = _shots_top()
	draw_rect(Rect2(0, top + 1, size.x, shot_lane_height - 2), lane_colour)
	if scene == null:
		return
	for i in scene.shots.size():
		var shot: SFShot = scene.shots[i]
		var start: int = _drag_to if i == _drag_shot else shot.tick
		var end: int = scene.shots[i + 1].tick if i + 1 < scene.shots.size() else length
		var x0: float = tick_to_x(start)
		var x1: float = tick_to_x(end)
		var cam_i: int = -1
		for c in scene.scene_cameras.size():
			if scene.scene_cameras[c].id == shot.camera:
				cam_i = c
		var colour: Color = camera_colour(cam_i) if cam_i >= 0 else Color(0.5, 0.2, 0.2)
		var rect := Rect2(x0, top + 3, maxf(x1 - x0, 2.0), shot_lane_height - 6)
		draw_rect(rect, colour.darkened(0.25) if i != selected_shot else colour)
		if i == selected_shot:
			draw_rect(rect, Color.WHITE, false, 2.0)
		var trans_w: float = shot.transition_ticks * tick_width
		match shot.transition:
			SFShot.Transition.BLEND, SFShot.Transition.WHIP:
				draw_colored_polygon(PackedVector2Array([Vector2(x0, rect.end.y), Vector2(x0 + trans_w, rect.position.y), Vector2(x0, rect.position.y)]), Color(0, 0, 0, 0.35))
			SFShot.Transition.SMASH:
				draw_rect(Rect2(x0, rect.position.y, minf(trans_w, rect.size.x), rect.size.y), Color(1, 1, 1, 0.45))
		var name_text: String = "?"
		if cam_i >= 0:
			var cam: SFCameraData = scene.scene_cameras[cam_i]
			name_text = cam.label if not cam.label.is_empty() else String(cam.id)
		name_text += ["", "  blend", "  whip", "  smash"][shot.transition]
		draw_string(font, Vector2(x0 + 6, top + shot_lane_height * 0.5 + fs * 0.35), name_text, HORIZONTAL_ALIGNMENT_LEFT, maxf(rect.size.x - 10, 1), fs, Color.WHITE)
		draw_line(Vector2(x0, top), Vector2(x0, top + shot_lane_height), Color.WHITE, 2.0)


func _draw_time(font: Font, fs: int) -> void:
	var top: float = _time_top()
	draw_rect(Rect2(0, top + 1, size.x, time_lane_height - 2), lane_colour)
	if scene == null:
		return
	for i in scene.time_spans.size():
		var span: SFTimeSpan = scene.time_spans[i]
		var c: Color = time_colour if i != selected_span else Color.WHITE
		if span.kind == SFTimeSpan.Kind.SPEED:
			var x0: float = tick_to_x(span.tick)
			var x1: float = tick_to_x(span.end_tick)
			draw_rect(Rect2(x0, top + 4, x1 - x0, time_lane_height - 8), Color(c, 0.45))
			draw_string(font, Vector2(x0 + 4, top + time_lane_height * 0.5 + fs * 0.3), "%s×" % String.num(span.speed, 2), HORIZONTAL_ALIGNMENT_LEFT, maxf(x1 - x0 - 6, 1), fs - 2, Color.WHITE)
		else:
			var x: float = tick_to_x(span.tick)
			draw_rect(Rect2(x - 4, top + 4, 3, time_lane_height - 8), c)
			draw_rect(Rect2(x + 1, top + 4, 3, time_lane_height - 8), c)
			draw_string(font, Vector2(x + 7, top + time_lane_height * 0.5 + fs * 0.3), "hold %d" % span.hold_ticks, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, c)
	for i in scene.shutters.size():
		var sh: SFShutter = scene.shutters[i]
		var x0: float = tick_to_x(sh.tick)
		var x1: float = tick_to_x(sh.tick + sh.duration)
		var y0: float = top + 3
		var y1: float = top + time_lane_height - 3
		var c: Color = Color(0.85, 0.85, 0.9) if i == selected_shutter else Color(0.55, 0.55, 0.6)
		var pts := PackedVector2Array([Vector2(x0, y1), Vector2(x1, y0), Vector2(x1, y1)] if sh.closing else [Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1)])
		draw_colored_polygon(pts, Color(c, 0.6))
		draw_string(font, Vector2(x1 + 4, top + time_lane_height * 0.5 + fs * 0.3), "shutter", HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, c)


func _diamond(c: Vector2, r: float, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), colour)
