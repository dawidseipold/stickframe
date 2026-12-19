extends "res://tests/sf_test_suite.gd"
## Event tracks (#27): events bound to keys move with them; built-in types; resolution to ticks.
## Run: godot --headless --path . --script res://tests/test_events.gd


func _initialize() -> void:
	_check_frame_to_tick()
	_check_builtin_types()
	_check_events_move_with_their_key()
	_check_order_and_payload()
	_check_errors_are_reported()
	_check_baked_events_play()
	finish()


## Animation at 24 drawings/s with keys on frames 0, 6 and 12 (ids 1, 2, 3).
func _make_animation() -> SFAnimation:
	var anim := SFAnimation.new()
	anim.id = &"slash"
	anim.authoring_rate = 24
	for f in [0, 6, 12]:
		var key := SFKey.new()
		key.frame = f
		anim.add_key(key)
	return anim


func _add_event(anim: SFAnimation, type: StringName, start: SFEventAnchor, end: SFEventAnchor = null, payload: Dictionary = {}) -> SFEvent:
	if anim.event_lanes.is_empty():
		anim.event_lanes.append(SFEventTrack.new())
	var e := SFEvent.new()
	e.type = type
	e.start = start
	e.end = end
	e.payload = payload
	anim.event_lanes[0].events.append(e)
	return e


func _check_frame_to_tick() -> void:
	expect(SFEventResolver.frame_to_tick(6, 24) == 15 and SFEventResolver.frame_to_tick(12, 24) == 30, "24 fps frames map to 60 Hz ticks")
	var ticks: Array[int] = []
	for f in 25:
		ticks.append(SFEventResolver.frame_to_tick(f, 24))
	expect(ticks[24] == 60, "a second of drawings is exactly 60 ticks (no drift)")


func _check_builtin_types() -> void:
	var names: Array = SFBuiltinEvents.get_types().map(func(t: SFEventType) -> StringName: return t.name)
	expect(names == [&"hitbox", &"hurtbox_override", &"launch", &"cancel_window", &"move", &"fx", &"smear", &"impact", &"sound", &"camera", &"phase", &"projectile", &"status"], "all 13 built-in types from EVENTS.md exist")
	var hitbox: SFEventType = SFBuiltinEvents.get_type(&"hitbox")
	expect(hitbox.is_range and not SFBuiltinEvents.get_type(&"launch").is_range, "hitbox is a range, launch a marker")
	expect(SFBuiltinEvents.get_type(&"nope") == null, "unknown type is not built in")


func _check_events_move_with_their_key() -> void:
	var anim := _make_animation()
	_add_event(anim, &"hitbox", SFEventAnchor.on_key(2, 1), SFEventAnchor.on_key(2, 4))
	_add_event(anim, &"sound", SFEventAnchor.on_frame(12))
	var resolver := SFEventResolver.new()
	var before: Array[SFGameEvent] = resolver.resolve(anim)
	expect(before[0].tick == 16 and before[0].end_tick == 19, "hitbox sits 1-4 ticks after key 2 (frame 6 = tick 15)")
	anim.find_key(2).frame = 8
	var inserted := SFKey.new()
	inserted.frame = 3
	anim.add_key(inserted)
	var after: Array[SFGameEvent] = resolver.resolve(anim)
	expect(after[0].tick == 21 and after[0].end_tick == 24, "moving the key moves the event, an inserted key doesn't steal it")
	expect(after[1].type == &"sound" and after[1].tick == 30, "a frame-anchored event stays on its frame")


func _check_order_and_payload() -> void:
	var anim := _make_animation()
	_add_event(anim, &"sound", SFEventAnchor.on_key(3))
	_add_event(anim, &"launch", SFEventAnchor.on_key(1), null, {&"strength": 7.0})
	var muted := SFEventTrack.new()
	muted.muted = true
	var hidden := SFEvent.new()
	hidden.type = &"fx"
	hidden.start = SFEventAnchor.on_key(1)
	muted.events = [hidden]
	anim.event_lanes.append(muted)
	var events: Array[SFGameEvent] = SFEventResolver.new().resolve(anim)
	expect(events.size() == 2 and events[0].type == &"launch" and events[1].type == &"sound", "events come out sorted by tick; muted tracks are skipped")
	expect(events[0].payload[&"strength"] == 7.0 and events[0].payload[&"direction"] == Vector2.UP, "payload keeps set values and fills type defaults")


func _check_errors_are_reported() -> void:
	var anim := _make_animation()
	_add_event(anim, &"launch", SFEventAnchor.on_key(99))
	_add_event(anim, &"hitbox", SFEventAnchor.on_key(3), SFEventAnchor.on_key(1))
	_add_event(anim, &"hitbox", SFEventAnchor.on_key(1))
	var resolver := SFEventResolver.new()
	var events: Array[SFGameEvent] = resolver.resolve(anim)
	expect(events.is_empty() and resolver.errors.size() == 3, "missing key, reversed range and range without end are reported (%s)" % [resolver.errors])


func _check_baked_events_play() -> void:
	var anim := _make_animation()
	_add_event(anim, &"hitbox", SFEventAnchor.on_key(2), SFEventAnchor.on_key(2, 2))
	var baked := SFGameAnimation.new()
	baked.frame_ticks = PackedInt32Array([15, 15, 10])
	baked.frame_rects = [Rect2i(), Rect2i(), Rect2i()]
	baked.events = SFEventResolver.new().resolve(anim)
	var player := SFSpritePlayer.new()
	var log: Array = []
	player.event_bus.event_fired.connect(func(t: StringName, _p: Dictionary, _f: Object) -> void: log.append([t, player.elapsed_ticks]))
	player.event_bus.range_ended.connect(func(t: StringName, _p: Dictionary, _f: Object) -> void: log.append(["/" + t, player.elapsed_ticks]))
	player.play(baked)
	player.advance(40)
	expect(log == [[&"hitbox", 15], ["/hitbox", 18]], "resolved events play on the right ticks (got %s)" % [log])
	player.free()
