@tool
class_name SFTimeline
extends Control
## The timeline under the stage (#14, docs/EDITOR_UI.md "Timeline").
##
## Lanes from the top: a ruler (authoring frames, with the game tick of each labelled frame), keys
## (diamond = key, dot = breakdown; small strokes mark every new drawing, so 1s / 2s / 3s read at a
## glance), markers, one lane per event track, then charts of values over game ticks (forces from
## [SFMotionAnalysis]) and a lane of warnings. Milliseconds appear only in tooltips.
##
## Mouse: click or drag anywhere = move the playhead; drag a key = move it (events bound to it
## follow, see [method SFAnimation.move_key]); click an event = select it, drag it = move it, drag
## the end of a range = resize it (#27); wheel = scroll; Ctrl+wheel = zoom.

signal frame_changed(frame: int)
signal key_selected(id: int)
## A key was dragged to a new frame (already moved in the animation).
signal key_moved(id: int, frame: int)
## The width of one frame changed (wheel zoom or [method set_frame_width]).
signal zoom_changed(frame_width: float)
## An event was clicked (null: a click on an empty spot of an event lane).
signal event_selected(event: SFEvent)
## An event was dragged to new frames (already changed in the animation).
signal event_changed(event: SFEvent)

const NO_KEY: int = 0
enum EventDrag { NONE, MOVE, START, END }

## Pixels per authoring frame at zoom 1.
@export var frame_width: float = 14.0
@export var min_frame_width: float = 3.0
@export var max_frame_width: float = 60.0
@export var label_width: float = 92.0
@export var ruler_height: float = 30.0
@export var lane_height: float = 18.0
@export var chart_height: float = 32.0
@export var key_radius: float = 6.0
@export var background_colour: Color = Color(0.13, 0.14, 0.16)
@export var lane_colour: Color = Color(0.17, 0.18, 0.21)
@export var key_colour: Color = Color(0.95, 0.8, 0.35)
@export var breakdown_colour: Color = Color(0.45, 0.75, 1.0)
@export var selected_colour: Color = Color(1, 1, 1)
@export var playhead_colour: Color = Color(1.0, 0.35, 0.3)
@export var marker_colour: Color = Color(0.6, 0.9, 0.55)
@export var event_colour: Color = Color(0.8, 0.55, 1.0)
@export var warning_colour: Color = Color(1.0, 0.4, 0.3)
@export var caution_colour: Color = Color(1.0, 0.8, 0.3)
## Pixels around the end of a range bar that grab the end instead of the whole bar.
@export var event_edge_grab: float = 5.0

var animation: SFAnimation:
	set(value):
		animation = value
		selected_key = NO_KEY
		queue_redraw()
var frame: int = 0:
	set(value):
		frame = maxi(value, 0)
		queue_redraw()
var selected_key: int = NO_KEY:
	set(value):
		selected_key = value
		queue_redraw()
## The event picked on the timeline or in the Events tab (#27), drawn with an outline.
var selected_event: SFEvent:
	set(value):
		selected_event = value
		queue_redraw()
## Event types by name (built-in and custom, [method SFEventTypes.as_dictionary]) for the colour
## of each bar. Unknown types draw in [member event_colour].
var event_types: Dictionary = {}:
	set(value):
		event_types = value
		queue_redraw()
## Charts over game ticks: [{name, values: PackedFloat32Array (one per tick), colour, limit, unit,
## format}]. A value over [code]limit[/code] draws in the warning colour.
var charts: Array[Dictionary] = []:
	set(value):
		charts = value
		_fit_height()
		queue_redraw()
## Problems over game ticks: [{tick, end_tick, text, level ("warning" or "caution")}].
var warnings: Array[Dictionary] = []:
	set(value):
		warnings = value
		queue_redraw()

## Frames the playback loops over (#16), first and last inclusive; x < 0 = the whole clip.
var loop_range: Vector2i = Vector2i(-1, -1):
	set(value):
		loop_range = value
		queue_redraw()
## Colour of the ragdoll band (#22) on the markers lane.
@export var ragdoll_colour: Color = Color(1.0, 0.55, 0.2)
## Colour of the anime cheat ranges (#53, strength not checked) on the markers lane.
@export var cheat_colour: Color = Color(0.95, 0.4, 0.85)
## Colour of the physics blend curve (#21) on the markers lane.
@export var physics_colour: Color = Color(0.35, 0.85, 0.75)
## Colour of exaggeration marks (#17) on the markers lane.
@export var exaggeration_colour: Color = Color(0.85, 0.5, 1.0)
## Colour of walks and runs between keys (#105): a band on the markers lane, a ring per proposed
## drawing on the keys lane.
@export var travel_colour: Color = Color(0.55, 0.85, 1.0)
## Colour of the loop band on the ruler.
@export var loop_colour: Color = Color(0.45, 0.7, 1.0)

## First frame shown at the left edge.
var scroll: float = 0.0
var _zoom: float = 1.0
var _scrubbing: bool = false
var _dragging_key: int = NO_KEY
var _drag_frame: int = 0
var _event_drag: EventDrag = EventDrag.NONE
## Frame under the mouse when an event drag began, and the event's start/end then.
var _event_grab: Vector3i = Vector3i.ZERO
var _event_moved: bool = false


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit_height()


func _fit_height() -> void:
	custom_minimum_size.y = _lanes_bottom() + (lane_height if not charts.is_empty() or not warnings.is_empty() else 0.0) + 4.0


# --- Layout ---------------------------------------------------------------------------------------

func get_frame_width() -> float:
	return frame_width * _zoom


## Zooms so one frame is [param width] pixels wide (within the min and max frame width).
func set_frame_width(width: float) -> void:
	_zoom = clampf(width, min_frame_width, max_frame_width) / frame_width
	queue_redraw()
	zoom_changed.emit(get_frame_width())


func frame_to_x(f: float) -> float:
	return label_width + (f - scroll) * get_frame_width()


func x_to_frame(x: float) -> int:
	return maxi(roundi((x - label_width) / get_frame_width() + scroll), 0)


func _rate() -> int:
	return animation.authoring_rate if animation != null else SFAnimation.DEFAULT_AUTHORING_RATE


func tick_to_x(tick: float) -> float:
	return frame_to_x(SFClipTiming.tick_to_frame(tick, _rate()))


func _keys_top() -> float:
	return ruler_height


func _markers_top() -> float:
	return ruler_height + lane_height


func _events_top() -> float:
	return ruler_height + lane_height * 2.0


func _event_lane_count() -> int:
	return animation.event_lanes.size() if animation != null else 0


func _charts_top() -> float:
	return _events_top() + lane_height * _event_lane_count()


func _warnings_top() -> float:
	return _charts_top() + chart_height * charts.size()


func _lanes_bottom() -> float:
	return _warnings_top()


## Index of the event lane under [param pos], or -1.
func lane_at_position(pos: Vector2) -> int:
	var top: float = _events_top()
	if animation == null or pos.y < top or pos.y >= _charts_top() or pos.x < label_width:
		return -1
	return int((pos.y - top) / lane_height)


## The event under [param pos] and which part of it is grabbed: {event, part: [enum EventDrag]}.
## Empty when there is none.
func event_at_position(pos: Vector2) -> Dictionary:
	var lane_index: int = lane_at_position(pos)
	if lane_index < 0:
		return {}
	var track: SFEventTrack = animation.event_lanes[lane_index]
	if track == null:
		return {}
	for i in range(track.events.size() - 1, -1, -1):
		var event: SFEvent = track.events[i]
		if event == null:
			continue
		var span: Vector2 = _event_span_x(event)
		if span.x < 0.0:
			continue
		if pos.x < span.x - 2.0 or pos.x > span.y + 2.0:
			continue
		var part: EventDrag = EventDrag.MOVE
		if event.is_range() and span.y - span.x > event_edge_grab * 3.0:
			if pos.x <= span.x + event_edge_grab:
				part = EventDrag.START
			elif pos.x >= span.y - event_edge_grab:
				part = EventDrag.END
		return {&"event": event, &"part": part}
	return {}


## Left and right x of [param event]'s bar (x < 0 when its key is gone). A range covers its last
## frame; a marker is one frame wide.
func _event_span_x(event: SFEvent) -> Vector2:
	var t0: int = SFEventEditing.anchor_tick(animation, event.start)
	if t0 < 0:
		return Vector2(-1, -1)
	var t1: int = SFEventEditing.anchor_tick(animation, event.end) if event.is_range() else t0
	if t1 < 0:
		t1 = t0
	var x0: float = tick_to_x(t0)
	var x1: float = maxf(tick_to_x(maxi(t1, t0)) + get_frame_width(), x0 + 4.0)
	return Vector2(x0, x1)


## The key whose diamond is under [param pos], or [constant NO_KEY].
func key_at_position(pos: Vector2) -> int:
	if animation == null or pos.y < _keys_top() or pos.y > _keys_top() + lane_height:
		return NO_KEY
	var best: int = NO_KEY
	var best_d: float = key_radius + 3.0
	for key in animation.keys:
		if key == null:
			continue
		var d: float = absf(frame_to_x(key.frame) - pos.x)
		if d <= best_d:
			best_d = d
			best = key.id
	return best


# --- Input ----------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				var dir: float = -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				if mb.ctrl_pressed:
					var at: float = (mb.position.x - label_width) / get_frame_width() + scroll
					_zoom = clampf(_zoom * pow(1.15, -dir), min_frame_width / frame_width, max_frame_width / frame_width)
					scroll = maxf(at - (mb.position.x - label_width) / get_frame_width(), 0.0)
					zoom_changed.emit(get_frame_width())
				else:
					scroll = maxf(scroll + dir * 40.0 / get_frame_width(), 0.0)
				queue_redraw()
				accept_event()
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			var id: int = key_at_position(mb.position)
			var hit: Dictionary = event_at_position(mb.position) if id == NO_KEY else {}
			if not hit.is_empty():
				_begin_event_drag(hit[&"event"], hit[&"part"], x_to_frame(mb.position.x))
			elif id != NO_KEY:
				selected_key = id
				_dragging_key = id
				_drag_frame = animation.find_key(id).frame
				key_selected.emit(id)
				_set_frame(_drag_frame)
			else:
				if lane_at_position(mb.position) >= 0 and selected_event != null:
					selected_event = null
					event_selected.emit(null)
				_scrubbing = true
				_set_frame(x_to_frame(mb.position.x))
		else:
			if _event_drag != EventDrag.NONE:
				if _event_moved:
					event_changed.emit(selected_event)
				_event_drag = EventDrag.NONE
			if _dragging_key != NO_KEY:
				var key: SFKey = animation.find_key(_dragging_key)
				if key != null and key.frame != _drag_frame and animation.move_key(_dragging_key, _drag_frame):
					key_moved.emit(_dragging_key, _drag_frame)
				_set_frame(key.frame if key != null else frame)
			_dragging_key = NO_KEY
			_scrubbing = false
			queue_redraw()
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _event_drag != EventDrag.NONE:
			_drag_event_to(x_to_frame(mm.position.x))
			accept_event()
		elif _dragging_key != NO_KEY:
			_drag_frame = x_to_frame(mm.position.x)
			queue_redraw()
			accept_event()
		elif _scrubbing:
			_set_frame(x_to_frame(mm.position.x))
			accept_event()


func _begin_event_drag(event: SFEvent, part: EventDrag, at_frame: int) -> void:
	selected_event = event
	event_selected.emit(event)
	_event_drag = part
	_event_moved = false
	var f0: int = SFEventEditing.anchor_frame(animation, event.start)
	var f1: int = SFEventEditing.anchor_frame(animation, event.end) if event.is_range() else f0
	_event_grab = Vector3i(at_frame, f0, f1)
	_set_frame(f1 if part == EventDrag.END else f0)


func _drag_event_to(at_frame: int) -> void:
	var event: SFEvent = selected_event
	if event == null:
		_event_drag = EventDrag.NONE
		return
	var delta: int = at_frame - _event_grab.x
	var before: Vector2i = Vector2i(SFEventEditing.anchor_frame(animation, event.start), SFEventEditing.anchor_frame(animation, event.end) if event.is_range() else -1)
	match _event_drag:
		EventDrag.MOVE:
			SFEventEditing.move_event(animation, event, _event_grab.y + delta)
			_set_frame(SFEventEditing.anchor_frame(animation, event.start))
		EventDrag.START:
			SFEventEditing.set_start(animation, event, _event_grab.y + delta)
			_set_frame(SFEventEditing.anchor_frame(animation, event.start))
		EventDrag.END:
			SFEventEditing.set_end(animation, event, _event_grab.z + delta)
			_set_frame(SFEventEditing.anchor_frame(animation, event.end))
	var after: Vector2i = Vector2i(SFEventEditing.anchor_frame(animation, event.start), SFEventEditing.anchor_frame(animation, event.end) if event.is_range() else -1)
	if after != before:
		_event_moved = true
	queue_redraw()


func _set_frame(f: int) -> void:
	if f == frame:
		return
	frame = f
	frame_changed.emit(frame)


# --- Tooltips -------------------------------------------------------------------------------------

func _get_tooltip(at_position: Vector2) -> String:
	var f: int = x_to_frame(at_position.x)
	var tick: int = SFClipTiming.frame_to_tick(f, _rate())
	var head: String = "Frame %d, tick %d (%d ms)" % [f, tick, roundi(SFClock.ticks_to_seconds(tick) * 1000.0)]
	if animation == null:
		return head
	var y: float = at_position.y
	if y >= _keys_top() and y < _keys_top() + lane_height:
		var id: int = key_at_position(at_position)
		if id != NO_KEY:
			var key: SFKey = animation.find_key(id)
			return "%s\n%s on frame %d, held on %ds" % [head, "Breakdown" if key.kind == SFKey.Kind.BREAKDOWN else "Key", key.frame, key.hold]
	var hit: Dictionary = event_at_position(at_position)
	if not hit.is_empty():
		return "%s\n%s" % [head, _event_tooltip(hit[&"event"])]
	for i in charts.size():
		var top: float = _charts_top() + chart_height * i
		if y >= top and y < top + chart_height:
			var c: Dictionary = charts[i]
			var values: PackedFloat32Array = c[&"values"]
			var t: int = clampi(tick, 0, maxi(values.size() - 1, 0))
			if values.is_empty():
				return head
			return "%s\n%s: %s" % [head, c[&"name"], String(c.get(&"format", "%.1f")) % values[t]]
	var texts: PackedStringArray = []
	for w in warnings:
		if tick >= int(w[&"tick"]) and tick <= int(w.get(&"end_tick", w[&"tick"])):
			texts.append(w[&"text"])
	if not texts.is_empty():
		return head + "\n" + "\n".join(texts)
	return head


func _event_tooltip(event: SFEvent) -> String:
	var f0: int = SFEventEditing.anchor_frame(animation, event.start)
	var text: String = event_label(event)
	if event.is_range():
		text += ", frames %d–%d" % [f0, SFEventEditing.anchor_frame(animation, event.end)]
	else:
		text += ", frame %d" % f0
	var key_frame: int = SFEventEditing.bound_key_frame(animation, event)
	text += "\nFollows the key on frame %d" % key_frame if key_frame >= 0 else "\nFixed on its frame"
	return text + "\nDrag to move%s; edit it in the Events tab." % (", drag an end to resize" if event.is_range() else "")


## Short text on an event's bar: the type, and for phases and cancel windows their main value.
static func event_label(event: SFEvent) -> String:
	match event.type:
		&"phase":
			return String(event.payload.get(&"phase", "phase")).replace("_", " ")
		&"cancel_window":
			return "cancel → %s" % String(event.payload.get(&"into", "any"))
		&"sound":
			var sound: String = String(event.payload.get(&"sound", ""))
			return "sound" if sound.is_empty() else "♪ " + sound.get_file()
	return String(event.type).replace("_", " ")


func _event_colour(event: SFEvent) -> Color:
	var type: SFEventType = event_types.get(event.type, SFBuiltinEvents.get_type(event.type))
	return type.colour if type != null else event_colour


# --- Drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	var font: Font = get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), background_colour)
	if animation == null:
		draw_string(font, Vector2(8, ruler_height), "No clip", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.5))
		return
	var length: int = SFClipTiming.get_length_frames(animation)
	# Clip area.
	var end_x: float = frame_to_x(length)
	draw_rect(Rect2(Vector2(label_width, 0), Vector2(maxf(end_x - label_width, 0.0), _lanes_bottom())), lane_colour)
	_draw_ruler(font, length)
	_draw_lane_label(font, _keys_top(), "Keys")
	_draw_lane_label(font, _markers_top(), "Markers")
	_draw_keys(font)
	_draw_markers(font)
	_draw_events(font)
	_draw_charts(font)
	_draw_warnings(font)
	# Playhead.
	var px: float = frame_to_x(frame)
	if px >= label_width:
		draw_line(Vector2(px, 0), Vector2(px, size.y), playhead_colour, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(px - 5, 0), Vector2(px + 5, 0), Vector2(px, 7)]), playhead_colour)
	draw_line(Vector2(label_width, 0), Vector2(label_width, size.y), Color(1, 1, 1, 0.15))


func _draw_lane_label(font: Font, top: float, text: String) -> void:
	draw_line(Vector2(0, top), Vector2(size.x, top), Color(1, 1, 1, 0.07))
	draw_string(font, Vector2(6, top + lane_height * 0.5 + 4), text, HORIZONTAL_ALIGNMENT_LEFT, label_width - 8, 11, Color(1, 1, 1, 0.55))


func _draw_ruler(font: Font, length: int) -> void:
	if loop_range.x >= 0 and loop_range.y >= loop_range.x:
		var x0: float = maxf(frame_to_x(loop_range.x), label_width)
		var x1: float = frame_to_x(loop_range.y + 1)
		if x1 > x0:
			draw_rect(Rect2(Vector2(x0, 0), Vector2(x1 - x0, ruler_height)), Color(loop_colour, 0.16))
			draw_line(Vector2(x0, 1), Vector2(x1, 1), loop_colour, 2.0)
	var step: int = 1
	for s in [1, 2, 4, 6, 12, 24, 48, 96]:
		step = s
		if s * get_frame_width() >= 34.0:
			break
	var first: int = floori(scroll)
	var last: int = ceili(scroll + (size.x - label_width) / get_frame_width())
	for f in range(first, last + 1):
		var x: float = frame_to_x(f)
		if x < label_width:
			continue
		var major: bool = f % step == 0
		draw_line(Vector2(x, ruler_height - (8.0 if major else 3.0)), Vector2(x, ruler_height), Color(1, 1, 1, 0.4 if major else 0.15))
		if major:
			draw_string(font, Vector2(x + 2, 12), str(f), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.75))
			draw_string(font, Vector2(x + 2, 23), "t%d" % SFClipTiming.frame_to_tick(f, _rate()), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.4))
	draw_string(font, Vector2(6, 12), "frame @%d" % _rate(), HORIZONTAL_ALIGNMENT_LEFT, label_width - 8, 11, Color(1, 1, 1, 0.55))
	draw_string(font, Vector2(6, 23), "tick @60  %d" % SFClipTiming.frame_to_tick(length, _rate()), HORIZONTAL_ALIGNMENT_LEFT, label_width - 8, 9, Color(1, 1, 1, 0.4))


func _draw_keys(font: Font) -> void:
	var cy: float = _keys_top() + lane_height * 0.5
	var keys: Array[SFKey] = []
	for key in animation.keys:
		if key != null:
			keys.append(key)
	# Drawings between keys: a stroke wherever a new drawing comes (every hold frames).
	for i in keys.size():
		var key: SFKey = keys[i]
		var stop: int = keys[i + 1].frame if i + 1 < keys.size() else key.frame + maxi(key.hold, 1)
		var hold: int = maxi(key.hold, 1)
		var f: int = key.frame + hold
		while f < stop:
			var x: float = frame_to_x(f)
			draw_line(Vector2(x, cy - 4), Vector2(x, cy + 4), Color(1, 1, 1, 0.35), 1.0)
			f += hold
		var x0: float = frame_to_x(key.frame)
		var x1: float = frame_to_x(stop)
		draw_line(Vector2(x0, cy), Vector2(x1, cy), Color(1, 1, 1, 0.12), 2.0)
		if hold > 1 and x1 - x0 > 28.0:
			draw_string(font, Vector2(x0 + key_radius + 2, cy - 2), "%ds" % hold, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.5))
	var bound: Dictionary = animation.get_bound_key_ids()
	for key in keys:
		var f: int = _drag_frame if key.id == _dragging_key else key.frame
		var x: float = frame_to_x(f)
		if x < label_width - key_radius:
			continue
		var colour: Color = breakdown_colour if key.kind == SFKey.Kind.BREAKDOWN else key_colour
		if key.id == selected_key:
			colour = selected_colour
		var r: float = key_radius if key.kind == SFKey.Kind.KEY else key_radius * 0.7
		if key.kind == SFKey.Kind.KEY:
			draw_colored_polygon(PackedVector2Array([Vector2(x, cy - r), Vector2(x + r, cy), Vector2(x, cy + r), Vector2(x - r, cy)]), colour)
		else:
			draw_circle(Vector2(x, cy), r, colour)
		if bound.has(key.id):
			# Events are tied to this key: a small dot under it.
			draw_circle(Vector2(x, cy + r + 3), 1.8, event_colour)


## Walks and runs between keys (#105): a band with the gait on the markers lane and a small ring
## per proposed drawing on the keys lane. Proposals that no longer fit their keys draw dim.
func _draw_travels(font: Font, top: float) -> void:
	for travel in animation.travels:
		if travel == null or travel.proposed.is_empty():
			continue
		var a: SFKey = animation.find_key(travel.from_key)
		var b: SFKey = animation.find_key(travel.to_key)
		if a == null or b == null:
			continue
		var colour := Color(travel_colour, 1.0 if travel.is_current(a, b) else 0.35)
		var x0: float = frame_to_x(a.frame)
		var x1: float = frame_to_x(b.frame)
		draw_rect(Rect2(Vector2(x0, top + lane_height - 6), Vector2(maxf(x1 - x0, 2.0), 3)), colour)
		draw_string(font, Vector2(x0 + 4, top + lane_height - 8), String(travel.used_gait), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, colour)
		var key_y: float = _keys_top() + lane_height * 0.5
		for k in travel.proposed:
			draw_arc(Vector2(frame_to_x(k.frame), key_y), 2.5, 0.0, TAU, 8, colour, 1.0)


func _draw_markers(font: Font) -> void:
	var top: float = _markers_top()
	for marker in animation.markers:
		if marker == null:
			continue
		var x: float = frame_to_x(marker.frame)
		if marker.end_frame >= 0:
			var x1: float = frame_to_x(marker.end_frame)
			draw_rect(Rect2(Vector2(x, top + 5), Vector2(maxf(x1 - x, 2.0), lane_height - 10)), Color(marker_colour, 0.35))
		draw_line(Vector2(x, top + 2), Vector2(x, top + lane_height - 2), marker_colour, 2.0)
		draw_string(font, Vector2(x + 3, top + lane_height * 0.5 + 4), String(marker.kind), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, marker_colour)
	_draw_physics_blend(top)
	_draw_travels(font, top)
	# Ragdoll (#22): a band from the frame physics takes over, for the simulated frames.
	var rd: SFRagdollSettings = animation.ragdoll
	if rd != null and rd.enabled:
		var x0: float = frame_to_x(rd.start_frame)
		draw_rect(Rect2(Vector2(x0, top + lane_height - 8), Vector2(rd.length_frames * get_frame_width(), 5)), Color(ragdoll_colour, 0.6))
		draw_line(Vector2(x0, top + 2), Vector2(x0, top + lane_height - 2), ragdoll_colour, 2.0)
	# Anime cheats (#53): a thin band on top where strength is allowed to go over on purpose.
	if animation.physics != null:
		for r in animation.physics.strength_cheats:
			var cx: float = frame_to_x(r.x)
			draw_rect(Rect2(Vector2(cx, top + 2), Vector2((r.y + 1.0 - r.x) * get_frame_width(), 3)), Color(cheat_colour, 0.8))
	# Exaggeration marks (#17): a diamond on the mark, a fading bar while it settles.
	if not animation.use_exaggeration:
		return
	for mark in animation.exaggeration:
		if mark == null:
			continue
		var c := Vector2(frame_to_x(mark.frame) + get_frame_width() * 0.5, top + lane_height * 0.5)
		if mark.settle > 0:
			draw_rect(Rect2(c + Vector2(0, -2), Vector2(mark.settle * get_frame_width(), 4)), Color(exaggeration_colour, 0.35))
		var r: float = 5.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), exaggeration_colour)


## The physics layer's blend curve (#21) across the markers lane: 0 % at the bottom, 100 % at
## the top, a dot on each point.
func _draw_physics_blend(top: float) -> void:
	var layer: SFPhysicsLayer = animation.physics
	if layer == null or layer.blend_points.is_empty():
		return
	var lo: float = top + lane_height - 3.0
	var span: float = lane_height - 6.0
	var half: float = get_frame_width() * 0.5
	var pts := PackedVector2Array()
	pts.append(Vector2(frame_to_x(0) , lo - layer.blend_points[0].y * span))
	for p in layer.blend_points:
		pts.append(Vector2(frame_to_x(p.x) + half, lo - p.y * span))
	pts.append(Vector2(size.x, lo - layer.blend_points[layer.blend_points.size() - 1].y * span))
	draw_polyline(pts, Color(physics_colour, 0.8), 1.5)
	for p in layer.blend_points:
		draw_circle(Vector2(frame_to_x(p.x) + half, lo - p.y * span), 3.0, physics_colour)


func _draw_events(font: Font) -> void:
	for i in animation.event_lanes.size():
		var track: SFEventTrack = animation.event_lanes[i]
		var top: float = _events_top() + lane_height * i
		var lane_name: String = String(track.name) if track != null and not String(track.name).is_empty() else "Events %d" % (i + 1)
		_draw_lane_label(font, top, lane_name + (" (muted)" if track != null and track.muted else ""))
		if track == null:
			continue
		for event in track.events:
			if event == null:
				continue
			var span: Vector2 = _event_span_x(event)
			if span.x < 0.0 or span.y < label_width:
				continue
			var x0: float = maxf(span.x, label_width)
			var colour: Color = Color(_event_colour(event), 0.35 if track.muted else 0.85)
			var rect := Rect2(Vector2(x0, top + 4), Vector2(span.y - x0, lane_height - 8))
			draw_rect(rect, colour)
			if event == selected_event:
				draw_rect(rect.grow(1.5), selected_colour, false, 2.0)
				if event.is_range():
					for x: float in [span.x, span.y]:
						if x >= label_width:
							draw_line(Vector2(x, top + 2), Vector2(x, top + lane_height - 2), selected_colour, 3.0)
			var baseline: float = top + lane_height * 0.5 + 4
			if event.is_range():
				var text_colour: Color = Color(0, 0, 0, 0.8) if colour.get_luminance() > 0.45 else Color(1, 1, 1, 0.9)
				draw_string(font, Vector2(x0 + 3, baseline), event_label(event), HORIZONTAL_ALIGNMENT_LEFT, maxf(span.y - x0 - 4.0, 1.0), 10, text_colour)
			else:
				# A marker is one frame wide: its name goes beside it, in its colour.
				draw_string(font, Vector2(span.y + 3, baseline), event_label(event), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(_event_colour(event), 0.5 if track.muted else 1.0))


func _draw_charts(font: Font) -> void:
	for i in charts.size():
		var c: Dictionary = charts[i]
		var top: float = _charts_top() + chart_height * i
		draw_line(Vector2(0, top), Vector2(size.x, top), Color(1, 1, 1, 0.07))
		var values: PackedFloat32Array = c[&"values"]
		var limit: float = float(c.get(&"limit", INF))
		var peak: float = 0.0
		for v in values:
			peak = maxf(peak, v)
		var scale_max: float = maxf(peak, limit if limit < INF else 0.0) * 1.1
		if scale_max <= 0.0:
			scale_max = 1.0
		var to_y := func(v: float) -> float: return top + chart_height - 3.0 - (chart_height - 8.0) * clampf(v / scale_max, 0.0, 1.0)
		var colour: Color = c.get(&"colour", Color(0.5, 0.8, 1.0))
		if limit < INF:
			var ly: float = to_y.call(limit)
			draw_dashed_line(Vector2(label_width, ly), Vector2(size.x, ly), Color(warning_colour, 0.6), 1.0, 4.0)
		var prev := Vector2.INF
		for t in values.size():
			var p := Vector2(tick_to_x(t), to_y.call(values[t]))
			if prev != Vector2.INF and p.x >= label_width:
				var over: bool = values[t] > limit or values[t - 1] > limit
				draw_line(prev, p, warning_colour if over else colour, 1.5, true)
			prev = p
		draw_string(font, Vector2(6, top + 13), String(c[&"name"]), HORIZONTAL_ALIGNMENT_LEFT, label_width - 8, 10, Color(colour, 0.9))
		draw_string(font, Vector2(6, top + 26), ("peak " + String(c.get(&"format", "%.1f"))) % peak, HORIZONTAL_ALIGNMENT_LEFT, label_width - 8, 9, Color(1, 1, 1, 0.45))


func _draw_warnings(font: Font) -> void:
	if warnings.is_empty() and charts.is_empty():
		return
	var top: float = _warnings_top()
	_draw_lane_label(font, top, "Warnings")
	for w in warnings:
		var x0: float = tick_to_x(int(w[&"tick"]))
		var x1: float = maxf(tick_to_x(int(w.get(&"end_tick", w[&"tick"])) + 1), x0 + 3.0)
		var colour: Color = warning_colour if String(w.get(&"level", "warning")) == "warning" else caution_colour
		draw_rect(Rect2(Vector2(x0, top + 4), Vector2(x1 - x0, lane_height - 8)), Color(colour, 0.8))
