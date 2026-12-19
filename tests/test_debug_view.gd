extends "res://tests/sf_test_suite.gd"
## Debug view (#30): frame data from `phase` events and the overlay that shows it.
## Run: godot --headless --path . --script res://tests/test_debug_view.gd


func _initialize() -> void:
	_check_frame_data()
	await _check_overlay()
	finish()


## 30 ticks: startup 0-7, active 8-10, recovery 11-29; a second hit active 20-21; cancel 12-16.
func _make_move() -> SFGameAnimation:
	var anim := SFGameAnimation.new()
	anim.id = &"jab"
	anim.frame_ticks = PackedInt32Array([8, 3, 9, 2, 8])
	anim.frame_rects = [Rect2i(), Rect2i(), Rect2i(), Rect2i(), Rect2i()]
	anim.events = [_phase(8, "active"), _phase(11, "recovery"), _phase(20, "active"), _phase(22, "recovery"),
		_event(&"cancel_window", 12, 16), _event(&"sound", 8, -1)]
	return anim


func _check_frame_data() -> void:
	var data: SFFrameData = SFFrameData.from_animation(_make_move())
	expect(data.length == 30, "frame data spans the move")
	expect(data.get_total(SFFrameData.STARTUP) == 8 and data.get_total(SFFrameData.ACTIVE) == 5 and data.get_total(SFFrameData.RECOVERY) == 17, "startup 8, active 3 + 2, recovery 9 + 8 (got %d/%d/%d)" % [data.get_total(SFFrameData.STARTUP), data.get_total(SFFrameData.ACTIVE), data.get_total(SFFrameData.RECOVERY)])
	expect(data.segments.size() == 5 and data.get_first_active() == 8, "a multi-hit move has separate active segments")
	expect(data.get_phase_at(0) == SFFrameData.STARTUP and data.get_phase_at(9) == SFFrameData.ACTIVE and data.get_phase_at(29) == SFFrameData.RECOVERY and data.get_phase_at(30) == &"", "phase at a tick")
	expect(data.cancel_windows.size() == 1 and data.cancel_windows[0][&"from"] == 12 and data.cancel_windows[0][&"to"] == 16, "cancel windows are read")
	var plain := SFGameAnimation.new()
	plain.frame_ticks = PackedInt32Array([10])
	var none: SFFrameData = SFFrameData.from_animation(plain)
	expect(not none.has_phases() and none.get_total(SFFrameData.STARTUP) == 10 and none.get_first_active() == -1, "a move without phase events is all startup and says so")


func _check_overlay() -> void:
	var player := SFSpritePlayer.new()
	root.add_child(player)
	var overlay := SFDebugOverlay.new()
	overlay.size = Vector2(300, 120)
	overlay.label_ticks = 5
	root.add_child(overlay)
	overlay.player = player
	player.play(_make_move())
	overlay.refresh()
	expect(overlay.get_summary() == "startup 8  active 3  recovery 17  ·  tick 0 / 30" or overlay.get_summary().begins_with("startup 8  active 5"), "the overlay shows the counts (%s)" % overlay.get_summary())
	player.advance(8)
	overlay.refresh()
	var texts: Array = overlay.labels.map(func(l: Dictionary) -> String: return l[&"text"])
	expect(texts.has("phase: active") and texts.has("sound"), "fired events show as labels (%s)" % [texts])
	expect(overlay.get_summary().ends_with("tick 8 / 30"), "the current tick is shown")
	player.advance(6)
	overlay.refresh()
	texts = overlay.labels.map(func(l: Dictionary) -> String: return l[&"text"])
	expect(not texts.has("sound") and texts.has("cancel_window"), "labels go after label_ticks (%s)" % [texts])
	var other := SFGameAnimation.new()
	other.frame_ticks = PackedInt32Array([4])
	player.play(other)
	overlay.refresh()
	expect(overlay.frame_data.length == 4 and overlay.labels.is_empty(), "a new animation resets the overlay")
	await process_frame
	overlay.queue_free()
	player.queue_free()


func _phase(tick: int, phase: String) -> SFGameEvent:
	var e := _event(&"phase", tick, -1)
	e.payload = {&"phase": phase}
	return e


func _event(type: StringName, tick: int, end_tick: int) -> SFGameEvent:
	var e := SFGameEvent.new()
	e.type = type
	e.tick = tick
	e.end_tick = end_tick
	return e
