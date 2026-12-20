class_name SFEventEditing
extends RefCounted
## Editing an animation's events (#27, docs/EVENTS.md §1) for the editor and for tools (MCP): add
## an event on a frame, move it or its ends, bind it to a key or a frame, change lanes. Positions
## are authoring frames here; anchors store a key plus an offset in game ticks, so an event placed
## near a key follows that key when the key moves.

## Lane a new event of a type goes to when the caller names none: one lane per kind of thing, so
## the timeline reads like a frame data view (phases on top, then cancels, then effects and sound).
const DEFAULT_LANES: Dictionary[StringName, String] = {
	&"phase": "Phases",
	&"cancel_window": "Cancel windows",
	&"sound": "Sounds",
	&"fx": "Effects",
	&"smear": "Effects",
	&"impact": "Effects",
	&"camera": "Camera",
	&"projectile": "Projectiles",
}
## Lane for custom types (#28) when the caller names none.
const CUSTOM_LANE: String = "Custom"


## Lane name a new event of [param type] goes to by default.
static func default_lane_name(type: StringName) -> String:
	return DEFAULT_LANES.get(type, CUSTOM_LANE)


## The lane called [param lane_name], made (at the end) when the animation has none.
static func ensure_lane(anim: SFAnimation, lane_name: String) -> SFEventTrack:
	for track in anim.event_lanes:
		if track != null and String(track.name) == lane_name:
			return track
	var track := SFEventTrack.new()
	track.name = StringName(lane_name)
	anim.event_lanes.append(track)
	return track


## The lane that holds [param event], or null.
static func lane_of(anim: SFAnimation, event: SFEvent) -> SFEventTrack:
	for track in anim.event_lanes:
		if track != null and track.events.has(event):
			return track
	return null


## Game tick of [param anchor], or -1 when it is bound to a key that is gone.
static func anchor_tick(anim: SFAnimation, anchor: SFEventAnchor) -> int:
	if anchor == null:
		return -1
	var frame: int = anchor.frame
	if anchor.is_on_key():
		var key: SFKey = anim.find_key(anchor.key_id)
		if key == null:
			return -1
		frame = key.frame
	return SFClipTiming.frame_to_tick(frame, anim.authoring_rate) + anchor.offset_ticks


## Authoring frame of [param anchor] (rounded to the nearest frame), or -1 when its key is gone.
static func anchor_frame(anim: SFAnimation, anchor: SFEventAnchor) -> int:
	var tick: int = anchor_tick(anim, anchor)
	if tick < 0:
		return -1
	return roundi(SFClipTiming.tick_to_frame(tick, anim.authoring_rate))


## The key closest to [param frame] (the earlier one on a tie), or null without keys.
static func nearest_key(anim: SFAnimation, frame: int) -> SFKey:
	var best: SFKey = null
	for key in anim.keys:
		if key == null:
			continue
		if best == null or absi(key.frame - frame) < absi(best.frame - frame):
			best = key
	return best


## An anchor on [param frame]: bound to the nearest key with an offset when [param bind] and the
## animation has keys, else on the frame itself.
static func anchor_at(anim: SFAnimation, frame: int, bind: bool = true) -> SFEventAnchor:
	frame = maxi(frame, 0)
	var key: SFKey = nearest_key(anim, frame) if bind else null
	if key == null:
		return SFEventAnchor.on_frame(frame)
	var rate: int = anim.authoring_rate
	return SFEventAnchor.on_key(key.id, SFClipTiming.frame_to_tick(frame, rate) - SFClipTiming.frame_to_tick(key.frame, rate))


## Adds an event of [param type] on [param frame] to [param lane_name] (default lane of the type
## when empty), bound to the nearest key. A range type gets an end [param range_frames] later.
## The payload starts with the type's defaults, so every field shows in the editor.
static func add_event(anim: SFAnimation, type: SFEventType, frame: int, lane_name: String = "", range_frames: int = 4) -> SFEvent:
	var event := SFEvent.new()
	event.type = type.name
	event.start = anchor_at(anim, frame)
	if type.is_range:
		event.end = anchor_at(anim, frame + maxi(range_frames, 0))
	for param in type.params:
		event.payload[param.name] = param.default_value
	var lane: SFEventTrack = ensure_lane(anim, lane_name if not lane_name.is_empty() else default_lane_name(type.name))
	lane.events.append(event)
	return event


## Removes [param event] from its lane. An empty lane stays (it may be named on purpose).
static func remove_event(anim: SFAnimation, event: SFEvent) -> bool:
	var lane: SFEventTrack = lane_of(anim, event)
	if lane == null:
		return false
	lane.events.erase(event)
	return true


## Moves [param event] to [param lane]. Returns false when it isn't in the animation.
static func move_to_lane(anim: SFAnimation, event: SFEvent, lane: SFEventTrack) -> bool:
	var from: SFEventTrack = lane_of(anim, event)
	if from == null or lane == null or not anim.event_lanes.has(lane):
		return false
	if from != lane:
		from.events.erase(event)
		lane.events.append(event)
	return true


## Whether [param event] follows a key (its start does).
static func is_bound(event: SFEvent) -> bool:
	return event.start != null and event.start.is_on_key()


## Places the start of [param event] on [param frame]. A range keeps its length. The anchors are
## bound again to the nearest key when the event followed a key.
static func move_event(anim: SFAnimation, event: SFEvent, frame: int) -> void:
	var bind: bool = is_bound(event)
	var old_start: int = anchor_frame(anim, event.start)
	frame = maxi(frame, 0)
	if event.is_range():
		var length: int = maxi(anchor_frame(anim, event.end) - old_start, 0) if old_start >= 0 else 0
		event.end = anchor_at(anim, frame + length, event.end.is_on_key() if event.end != null else bind)
	event.start = anchor_at(anim, frame, bind)


## Places the start of a range on [param frame] (never after its end), or moves a marker.
static func set_start(anim: SFAnimation, event: SFEvent, frame: int) -> void:
	if not event.is_range():
		move_event(anim, event, frame)
		return
	var end: int = anchor_frame(anim, event.end)
	event.start = anchor_at(anim, clampi(frame, 0, maxi(end, 0)), is_bound(event))


## Places the end of a range on [param frame] (never before its start). Ignored for a marker.
static func set_end(anim: SFAnimation, event: SFEvent, frame: int) -> void:
	if not event.is_range():
		return
	var start: int = maxi(anchor_frame(anim, event.start), 0)
	event.end = anchor_at(anim, maxi(frame, start), event.end.is_on_key())


## Binds [param event] (both ends) to the nearest keys, or frees it onto fixed frames. It stays
## where it is.
static func set_bound(anim: SFAnimation, event: SFEvent, bind: bool) -> void:
	var start: int = maxi(anchor_frame(anim, event.start), 0)
	if event.is_range():
		event.end = anchor_at(anim, maxi(anchor_frame(anim, event.end), start), bind)
	event.start = anchor_at(anim, start, bind)


## Frame of the key the start follows, or -1 when it is on a frame or the key is gone.
static func bound_key_frame(anim: SFAnimation, event: SFEvent) -> int:
	if not is_bound(event):
		return -1
	var key: SFKey = anim.find_key(event.start.key_id)
	return key.frame if key != null else -1


## The events of [param lane] whose span covers [param frame] (markers: that frame), last drawn
## first, so a click picks the one on top.
static func events_at(anim: SFAnimation, lane: SFEventTrack, frame: int) -> Array[SFEvent]:
	var out: Array[SFEvent] = []
	if lane == null:
		return out
	for i in range(lane.events.size() - 1, -1, -1):
		var event: SFEvent = lane.events[i]
		if event == null:
			continue
		var f0: int = anchor_frame(anim, event.start)
		if f0 < 0:
			continue
		var f1: int = anchor_frame(anim, event.end) if event.is_range() else f0
		if frame >= f0 and frame <= maxi(f1, f0):
			out.append(event)
	return out
