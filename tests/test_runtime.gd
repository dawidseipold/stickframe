extends "res://tests/sf_test_suite.gd"
## Runtime playback (#29): SFSpritePlayer on ticks and SFEventBus.
## Run: godot --headless --path . --script res://tests/test_runtime.gd

var _log: PackedStringArray = []


func _initialize() -> void:
	_check_frames_follow_ticks()
	_check_skipped_ticks_fire_everything_in_order()
	_check_hitstop_pauses_playback()
	_check_cancel_closes_ranges()
	_check_loop()
	_check_seek_fires_nothing()
	_check_handlers()
	_check_sprite_regions()
	_check_facing()
	_check_round_trip()
	finish()


## 3 frames held 2, 3 and 1 ticks (6 ticks). Events: &"a" at 0, &"hitbox" range 1-3,
## &"b" at 4, &"c" at 5.
func _make_animation(loop_from_frame: int = -1) -> SFGameAnimation:
	var anim := SFGameAnimation.new()
	anim.id = &"test"
	anim.frame_rects = [Rect2i(0, 0, 64, 32), Rect2i(64, 0, 64, 32), Rect2i(128, 0, 64, 32)]
	anim.frame_ticks = PackedInt32Array([2, 3, 1])
	anim.pivots = PackedVector2Array([Vector2(32, 30), Vector2(30, 30), Vector2(34, 28)])
	anim.frame_rects_left = [Rect2i(0, 32, 64, 32), Rect2i(64, 32, 64, 32), Rect2i(128, 32, 64, 32)]
	anim.pivots_left = PackedVector2Array([Vector2(32, 30), Vector2(34, 30), Vector2(30, 28)])
	anim.loop_from_frame = loop_from_frame
	anim.events = [_event(&"a", 0), _event(&"hitbox", 1, 3), _event(&"b", 4), _event(&"c", 5)]
	return anim


func _event(type: StringName, tick: int, end_tick: int = -1, persist: bool = false) -> SFGameEvent:
	var e := SFGameEvent.new()
	e.type = type
	e.tick = tick
	e.end_tick = end_tick
	e.persist = persist
	e.payload = {"tick": tick}
	return e


func _make_player() -> SFSpritePlayer:
	_log = []
	var player := SFSpritePlayer.new()
	player.event_bus.event_fired.connect(func(type: StringName, _p: Dictionary, _f: Object) -> void: _log.append(String(type)))
	player.event_bus.range_ended.connect(func(type: StringName, _p: Dictionary, _f: Object) -> void: _log.append("/" + String(type)))
	player.finished.connect(func(_a: SFGameAnimation) -> void: _log.append("finished"))
	return player


func _check_frames_follow_ticks() -> void:
	var player := _make_player()
	var anim := _make_animation()
	expect(anim.get_length_ticks() == 6, "length is the sum of frame ticks")
	player.play(anim)
	var frames := PackedInt32Array([player.current_frame])
	for i in 5:
		player.advance()
		frames.append(player.current_frame)
	expect(frames == PackedInt32Array([0, 0, 1, 1, 1, 2]), "frames are held for their ticks (got %s)" % frames)
	player.free()


func _check_skipped_ticks_fire_everything_in_order() -> void:
	var one_by_one := _make_player()
	one_by_one.play(_make_animation())
	for i in 10:
		one_by_one.advance()
	var expected: PackedStringArray = _log.duplicate()
	one_by_one.free()
	var at_once := _make_player()
	at_once.play(_make_animation())
	at_once.advance(10)
	expect(expected == PackedStringArray(["a", "hitbox", "/hitbox", "b", "c", "finished"]), "events fire in tick order and the range ends after its last tick (got %s)" % expected)
	expect(_log == expected, "advancing 10 ticks at once fires the same events in the same order")
	expect(at_once.current_frame == 2 and not at_once.is_playing, "a finished animation holds its last frame")
	at_once.free()


func _check_hitstop_pauses_playback() -> void:
	var player := _make_player()
	var clock := SFClock.new()
	player.play(_make_animation())
	clock.hitstop(3)
	var frames := PackedInt32Array()
	for i in 5:
		player.advance(1 if clock.advance_frame() else 0)
		frames.append(player.current_frame)
	expect(frames == PackedInt32Array([0, 0, 0, 0, 1]), "hitstop holds the frame for exactly 3 frames (got %s)" % frames)
	expect(_log == PackedStringArray(["a", "hitbox"]), "events wait during hitstop")
	player.free()


func _check_cancel_closes_ranges() -> void:
	var player := _make_player()
	var anim := _make_animation()
	anim.events.append(_event(&"armor", 1, 5, true))
	player.play(anim)
	player.advance(2)
	player.cancel()
	expect(_log == PackedStringArray(["a", "hitbox", "armor", "/hitbox"]), "cancel ends open ranges except persistent ones (got %s)" % _log)
	expect(not player.is_playing, "cancel stops playback")
	player.free()


func _check_loop() -> void:
	var player := _make_player()
	var anim := _make_animation(1)
	anim.events.append(_event(&"spin", 3, 5))
	player.play(anim)
	var frames := PackedInt32Array([player.current_frame])
	for i in 11:
		player.advance()
		frames.append(player.current_frame)
	expect(frames == PackedInt32Array([0, 0, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1]), "loop replays from the loop frame (got %s)" % frames)
	expect(_log == PackedStringArray(["a", "hitbox", "spin", "/hitbox", "b", "c", "/spin", "spin", "b", "c", "/spin", "spin"]), "loop events fire on every pass, ranges end at the wrap (got %s)" % _log)
	expect(player.is_playing, "a looping animation keeps playing")
	player.free()


func _check_seek_fires_nothing() -> void:
	var player := _make_player()
	player.play(_make_animation())
	_log.clear()
	player.seek(4)
	expect(player.current_frame == 1 and _log.is_empty(), "seek shows the frame and fires nothing")
	player.free()


func _check_handlers() -> void:
	var player := _make_player()
	var got: Array = []
	var fighter := Node.new()
	player.fighter = fighter
	player.event_bus.connect_handler(&"b", func(type: StringName, payload: Dictionary, f: Object) -> void: got.append([type, payload["tick"], f]))
	player.play(_make_animation())
	player.advance(6)
	expect(got.size() == 1 and got[0][0] == &"b" and got[0][1] == 4 and got[0][2] == fighter, "handler by type gets type, payload and fighter")
	player.free()
	fighter.free()


func _check_sprite_regions() -> void:
	var player := _make_player()
	var sprite_2d := Sprite2D.new()
	player.sprite = sprite_2d
	player.play(_make_animation())
	player.advance(2)
	expect(sprite_2d.region_enabled and sprite_2d.region_rect == Rect2(64, 0, 64, 32), "Sprite2D shows the frame's region")
	expect(sprite_2d.offset == Vector2(2, -14), "Sprite2D offset puts the pivot on the origin (got %s)" % sprite_2d.offset)
	var sprite_3d := Sprite3D.new()
	player.sprite = sprite_3d
	player.play(_make_animation())
	player.advance(2)
	expect(sprite_3d.offset == Vector2(2, 14), "Sprite3D offset points up (got %s)" % sprite_3d.offset)
	player.free()
	sprite_2d.free()
	sprite_3d.free()


func _check_facing() -> void:
	var right := _make_player()
	right.play(_make_animation())
	right.advance(10)
	var right_log: PackedStringArray = _log.duplicate()
	right.free()
	var player := _make_player()
	var sprite := Sprite2D.new()
	player.sprite = sprite
	player.facing = SFGameAnimation.Facing.LEFT
	player.play(_make_animation())
	player.advance(2)
	expect(sprite.region_rect == Rect2(64, 32, 64, 32) and sprite.offset == Vector2(-2, -14), "facing left shows the left-side frame and pivot (got %s %s)" % [sprite.region_rect, sprite.offset])
	player.facing = SFGameAnimation.Facing.RIGHT
	expect(sprite.region_rect == Rect2(64, 0, 64, 32) and player.elapsed_ticks == 2, "turning around swaps frames without changing time")
	player.facing = SFGameAnimation.Facing.LEFT
	player.advance(8)
	expect(_log == right_log, "both facings fire the same events at the same ticks")
	var no_left := _make_animation()
	no_left.frame_rects_left = []
	no_left.pivots_left = PackedVector2Array()
	print("(a warning about missing facing-left frames is expected below)")
	player.play(no_left)
	expect(sprite.region_rect == Rect2(0, 0, 64, 32), "missing left frames fall back to the right ones")
	player.free()
	sprite.free()


func _check_round_trip() -> void:
	var path: String = "user://test_runtime_anim.tres"
	SFData.save_resource(_make_animation(1), path)
	var loaded: SFGameAnimation = SFData.load_resource(path) as SFGameAnimation
	expect(loaded != null and loaded.events.size() == 4 and loaded.events[1].end_tick == 3 and loaded.loop_from_frame == 1 and loaded.frame_rects_left.size() == 3, "SFGameAnimation saves and loads")
