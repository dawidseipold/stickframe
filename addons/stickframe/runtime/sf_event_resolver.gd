class_name SFEventResolver
extends RefCounted
## Turns an animation's authored events into tick-timed [SFGameEvent]s (docs/EVENTS.md,
## docs/DATA_FORMATS.md §4). Anchors bound to a key follow that key wherever it moves.
## Problems are reported in [member errors], never dropped silently.

## Messages about events that could not be placed (unknown key, end before start, ...).
var errors: PackedStringArray = []


## Game tick of authoring [param frame] at [param rate] drawings per second. Rounds the
## position, not each duration, so rounding errors never add up over a clip.
static func frame_to_tick(frame: int, rate: int) -> int:
	return SFClipTiming.frame_to_tick(frame, rate)


## Tick of [param anchor] in [param anim], or -1 (and an error) when its key is gone.
func anchor_tick(anim: SFAnimation, anchor: SFEventAnchor) -> int:
	if anchor == null:
		errors.append("%s: event without a start anchor" % anim.id)
		return -1
	var frame: int = anchor.frame
	if anchor.is_on_key():
		var key: SFKey = anim.find_key(anchor.key_id)
		if key == null:
			errors.append("%s: event bound to key %d, which no longer exists" % [anim.id, anchor.key_id])
			return -1
		frame = key.frame
	return frame_to_tick(frame, anim.authoring_rate) + anchor.offset_ticks


## Every event of every unmuted track, as game events sorted by tick (stable within a tick:
## track order, then event order). [param types] maps custom type names to their
## SFEventType so missing payload values get defaults; built-in types are known already.
func resolve(anim: SFAnimation, types: Dictionary = {}) -> Array[SFGameEvent]:
	errors.clear()
	var out: Array[SFGameEvent] = []
	for track in anim.event_lanes:
		if track == null or track.muted:
			continue
		for event in track.events:
			var game_event: SFGameEvent = _resolve_event(anim, event, types)
			if game_event != null:
				out.append(game_event)
	var order: Dictionary = {}
	for i in out.size():
		order[out[i]] = i
	out.sort_custom(func(a: SFGameEvent, b: SFGameEvent) -> bool:
		return a.tick < b.tick or (a.tick == b.tick and order[a] < order[b]))
	return out


func _resolve_event(anim: SFAnimation, event: SFEvent, types: Dictionary) -> SFGameEvent:
	var start: int = anchor_tick(anim, event.start)
	if start < 0:
		return null
	var type: SFEventType = types.get(event.type, SFBuiltinEvents.get_type(event.type))
	if type == null and not SFBuiltinEvents.removed_reason(event.type).is_empty():
		errors.append("%s: %s events are no longer part of Stickframe (%s); delete them from the clip" % [anim.id, event.type, SFBuiltinEvents.removed_reason(event.type)])
		return null
	var game_event := SFGameEvent.new()
	game_event.type = event.type
	game_event.tick = start
	game_event.persist = event.persist
	if type != null:
		game_event.handler = type.handler_name
	var code: String = _find_code(event.payload)
	if not code.is_empty():
		errors.append("%s: %s payload holds a script (%s); animation files may only name handlers" % [anim.id, event.type, code])
		return null
	game_event.payload = _payload_with_defaults(event, type)
	if not event.bone.is_empty():
		game_event.payload[&"bone"] = event.bone
	if event.is_range():
		var end: int = anchor_tick(anim, event.end)
		if end < 0:
			return null
		if end < start:
			errors.append("%s: %s range ends (tick %d) before it starts (tick %d)" % [anim.id, event.type, end, start])
			return null
		game_event.end_tick = end
	elif type != null and type.is_range:
		errors.append("%s: %s is a range type but the event has no end" % [anim.id, event.type])
		return null
	return game_event


## Path of the first Script found in [param value] (nested), or "".
func _find_code(value: Variant) -> String:
	if value is Script:
		return (value as Script).resource_path if not (value as Script).resource_path.is_empty() else "inline script"
	if value is Object and value != null and (value as Object).get_script() != null and not (value is SFVersionedResource):
		return "object with a script"
	if value is Array:
		for item in value:
			var found: String = _find_code(item)
			if not found.is_empty():
				return found
	if value is Dictionary:
		for item in (value as Dictionary).values():
			var found: String = _find_code(item)
			if not found.is_empty():
				return found
	return ""


func _payload_with_defaults(event: SFEvent, type: SFEventType) -> Dictionary:
	var payload: Dictionary = {}
	if type != null:
		for param in type.params:
			payload[param.name] = param.default_value
	payload.merge(event.payload, true)
	return payload
