@tool
class_name SFSceneTimeline
extends Control
## The scene timeline of the Direct workspace (#35): a ruler in seconds and game ticks, then one lane
## per camera with its keys (diamonds) and shakes (waves). Shots and the time track come with #36.
##
## Mouse: click or drag on the ruler or an empty spot = move the playhead; click a lane = select
## its camera; drag a key = move it; wheel = scroll; Ctrl+wheel = zoom.

signal tick_changed(tick: int)
signal camera_selected(index: int)
## A key was dragged from [param from] to [param to] (not moved yet: the workspace moves it).
signal key_moved(camera: int, from: int, to: int)

## Gap between the labels and tick 0, so a key on tick 0 shows whole.
const PAD: float = 10.0

@export var tick_width: float = 4.0
@export var min_tick_width: float = 0.5
@export var max_tick_width: float = 24.0
@export var label_width: float = 110.0
@export var ruler_height: float = 28.0
@export var lane_height: float = 26.0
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
var scroll: float = 0.0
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
	custom_minimum_size.y = ruler_height + lanes * lane_height + 6.0


func tick_to_x(t: float) -> float:
	return label_width + PAD + t * tick_width - scroll


func x_to_tick(x: float) -> int:
	return maxi(roundi((x - label_width - PAD + scroll) / tick_width), 0)


## The camera lane under [param y], or -1.
func lane_at(y: float) -> int:
	if scene == null or y < ruler_height:
		return -1
	var i: int = floori((y - ruler_height) / lane_height)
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
			_drag_camera = -1
			_scrubbing = false
			queue_redraw()
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _drag_camera >= 0:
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
	return "Click a lane to select its camera."


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), background_colour)
	var font: Font = get_theme_default_font()
	var fs: int = get_theme_default_font_size()
	var length: int = scene.get_length() if scene != null else SFClock.TICKS_PER_SECOND
	# Lanes.
	var cams: Array[SFCameraData] = scene.scene_cameras if scene != null else ([] as Array[SFCameraData])
	for i in cams.size():
		var top: float = ruler_height + i * lane_height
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
	# End of the scene.
	var end_x: float = tick_to_x(length)
	if end_x < size.x:
		draw_rect(Rect2(end_x, ruler_height, size.x - end_x, size.y - ruler_height), Color(0, 0, 0, 0.35))
	# Labels column.
	draw_rect(Rect2(0, 0, label_width, size.y), background_colour)
	for i in cams.size():
		var top: float = ruler_height + i * lane_height
		var text: String = cams[i].label if not cams[i].label.is_empty() else String(cams[i].id)
		draw_string(font, Vector2(8, top + lane_height * 0.5 + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, label_width - 12, fs, text_colour if i != selected_camera else key_colour)
	if cams.is_empty():
		draw_string(font, Vector2(8, ruler_height + lane_height * 0.5 + fs * 0.35), "No cameras yet", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(text_colour, 0.6))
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


func _diamond(c: Vector2, r: float, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), colour)
