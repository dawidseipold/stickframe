extends "res://tests/sf_test_suite.gd"
## Event editor (#27): adding, moving and binding events (SFEventEditing), picking and dragging
## them on the timeline, and the Events tab of the Pose workspace.
## Run: godot --headless --path . --script res://tests/test_event_editor.gd


func _initialize() -> void:
	_check_add_binds_to_nearest_key()
	_check_move_and_resize()
	_check_bind_and_free()
	_check_lanes()
	await _check_timeline_drag()
	await _check_workspace_tab()
	finish()


## 24 drawings/s, keys on frames 0, 6 and 12 (ids 1, 2, 3).
func _make_animation() -> SFAnimation:
	var anim := SFAnimation.new()
	anim.id = &"slash"
	anim.authoring_rate = 24
	for f in [0, 6, 12]:
		var key := SFKey.new()
		key.frame = f
		key.hold = 2
		anim.add_key(key)
	return anim


func _check_add_binds_to_nearest_key() -> void:
	var anim := _make_animation()
	var phase: SFEvent = SFEventEditing.add_event(anim, SFBuiltinEvents.get_type(&"phase"), 7)
	expect(phase.start.key_id == 2 and phase.start.offset_ticks == 3, "a marker on frame 7 follows the key on frame 6, 3 ticks later (got key %d %+d)" % [phase.start.key_id, phase.start.offset_ticks])
	expect(phase.end == null and phase.payload.get(&"phase") == "startup", "a phase is a marker with the type's default values")
	expect(anim.event_lanes.size() == 1 and anim.event_lanes[0].name == &"Phases", "it goes to the Phases lane, made for it")
	var cancel: SFEvent = SFEventEditing.add_event(anim, SFBuiltinEvents.get_type(&"cancel_window"), 9, "", 4)
	expect(cancel.is_range() and SFEventEditing.anchor_frame(anim, cancel.end) == 13 and cancel.end.key_id == 3, "a cancel window gets an end 4 frames later, bound to the key on 12")
	expect(anim.event_lanes.size() == 2 and anim.event_lanes[1].name == &"Cancel windows", "cancel windows get their own lane")
	anim.move_key(2, 8)
	expect(SFEventEditing.anchor_frame(anim, phase.start) == 9, "the phase moves with its key (key 6 → 8, event 7 → 9)")
	var resolver := SFEventResolver.new()
	var events: Array[SFGameEvent] = resolver.resolve(anim)
	expect(resolver.errors.is_empty() and events.size() == 2, "added events resolve without errors (%s)" % [resolver.errors])
	var bare := SFAnimation.new()
	var sound: SFEvent = SFEventEditing.add_event(bare, SFBuiltinEvents.get_type(&"sound"), 5)
	expect(not sound.start.is_on_key() and sound.start.frame == 5, "without keys the event sits on its frame")


func _check_move_and_resize() -> void:
	var anim := _make_animation()
	var cancel: SFEvent = SFEventEditing.add_event(anim, SFBuiltinEvents.get_type(&"cancel_window"), 2, "", 3)
	SFEventEditing.move_event(anim, cancel, 10)
	expect(SFEventEditing.anchor_frame(anim, cancel.start) == 10 and SFEventEditing.anchor_frame(anim, cancel.end) == 13, "moving a range keeps its length (10–13)")
	expect(cancel.start.key_id == 3, "after the move it follows the nearest key (frame 12)")
	SFEventEditing.set_end(anim, cancel, 8)
	expect(SFEventEditing.anchor_frame(anim, cancel.end) == 10, "the end can't go before the start")
	SFEventEditing.set_end(anim, cancel, 15)
	SFEventEditing.set_start(anim, cancel, 20)
	expect(SFEventEditing.anchor_frame(anim, cancel.start) == 15, "the start can't go after the end")
	SFEventEditing.move_event(anim, cancel, -5)
	expect(SFEventEditing.anchor_frame(anim, cancel.start) == 0, "nothing goes before frame 0")
	var hits: Array[SFEvent] = SFEventEditing.events_at(anim, anim.event_lanes[0], 0)
	expect(hits.size() == 1 and hits[0] == cancel, "events_at finds the range under a frame")


func _check_bind_and_free() -> void:
	var anim := _make_animation()
	var fx: SFEvent = SFEventEditing.add_event(anim, SFBuiltinEvents.get_type(&"fx"), 5)
	SFEventEditing.set_bound(anim, fx, false)
	expect(not fx.start.is_on_key() and SFEventEditing.anchor_frame(anim, fx.start) == 5, "freeing an event keeps it on its frame")
	anim.move_key(2, 9)
	expect(SFEventEditing.anchor_frame(anim, fx.start) == 5, "a free event stays when keys move")
	SFEventEditing.set_bound(anim, fx, true)
	expect(fx.start.key_id == 2 and SFEventEditing.anchor_frame(anim, fx.start) == 5, "binding again picks the nearest key (now on frame 9) and keeps the frame")
	expect(SFEventEditing.bound_key_frame(anim, fx) == 9 and fx.start.offset_ticks == -10, "the card can name the key's frame and the offset (-10 ticks)")


func _check_lanes() -> void:
	var anim := _make_animation()
	var a: SFEvent = SFEventEditing.add_event(anim, SFBuiltinEvents.get_type(&"sound"), 1)
	var other: SFEventTrack = SFEventEditing.ensure_lane(anim, "Hits")
	expect(SFEventEditing.ensure_lane(anim, "Hits") == other and anim.event_lanes.size() == 2, "ensure_lane reuses a lane by name")
	expect(SFEventEditing.move_to_lane(anim, a, other) and SFEventEditing.lane_of(anim, a) == other and anim.event_lanes[0].events.is_empty(), "an event moves to another lane")
	expect(SFEventEditing.remove_event(anim, a) and other.events.is_empty(), "an event is removed")
	var custom := SFEventType.new()
	custom.name = &"heat"
	expect(SFEventEditing.default_lane_name(custom.name) == "Custom", "custom types go to the Custom lane")


func _check_timeline_drag() -> void:
	var anim := _make_animation()
	var cancel: SFEvent = SFEventEditing.add_event(anim, SFBuiltinEvents.get_type(&"cancel_window"), 2, "", 4)
	var tl := SFTimeline.new()
	tl.size = Vector2(900, 200)
	root.add_child(tl)
	tl.animation = anim
	await process_frame
	var picked: Array = []
	var moved: Array = []
	tl.event_selected.connect(func(e: SFEvent) -> void: picked.append(e))
	tl.event_changed.connect(func(e: SFEvent) -> void: moved.append(e))
	var y: float = tl._events_top() + tl.lane_height * 0.5
	var mid := Vector2(tl.frame_to_x(4) + 2.0, y)
	expect(tl.event_at_position(mid).get(&"event") == cancel and tl.event_at_position(mid)[&"part"] == SFTimeline.EventDrag.MOVE, "the middle of the bar grabs the whole event")
	_click(tl, mid, true)
	expect(picked == [cancel] and tl.selected_event == cancel, "a click selects the event")
	_drag(tl, mid, mid + Vector2(tl.get_frame_width() * 3.0, 0))
	_click(tl, mid + Vector2(tl.get_frame_width() * 3.0, 0), false)
	expect(SFEventEditing.anchor_frame(anim, cancel.start) == 5 and SFEventEditing.anchor_frame(anim, cancel.end) == 9 and moved.size() == 1, "dragging moves it 3 frames (2–6 → 5–9)")
	var span: Vector2 = tl._event_span_x(cancel)
	var end_pos := Vector2(span.y - 2.0, y)
	expect(tl.event_at_position(end_pos)[&"part"] == SFTimeline.EventDrag.END, "the right end of a range grabs its end")
	_click(tl, end_pos, true)
	_drag(tl, end_pos, end_pos + Vector2(tl.get_frame_width() * 2.0, 0))
	_click(tl, end_pos + Vector2(tl.get_frame_width() * 2.0, 0), false)
	expect(SFEventEditing.anchor_frame(anim, cancel.start) == 5 and SFEventEditing.anchor_frame(anim, cancel.end) == 11, "dragging the end resizes it (5–11)")
	_click(tl, Vector2(tl.frame_to_x(30), y), true)
	_click(tl, Vector2(tl.frame_to_x(30), y), false)
	expect(tl.selected_event == null and picked.back() == null, "a click on an empty spot of the lane deselects")
	expect(SFTimeline.event_label(cancel) == "cancel → any", "a cancel window's bar names where it cancels into")
	tl.free()


func _click(tl: SFTimeline, at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	tl._gui_input(e)


func _drag(tl: SFTimeline, from: Vector2, to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.relative = to - from
	tl._gui_input(e)


func _check_workspace_tab() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	var clip: SFAnimation = _make_animation()
	ws.set_clip(clip)
	ws.set_frame(6)
	var panel: SFEventsPanel = ws._events_pane.events_panel
	expect(panel != null and panel.get_node_or_null("AddEventSection") != null, "the Events tab has an Add event section")
	var add_phase: Button = panel.find_child("Add_phase", true, false) as Button
	expect(add_phase != null, "there is an add button per type")
	add_phase.pressed.emit()
	await process_frame
	expect(clip.event_lanes.size() == 1 and clip.event_lanes[0].events.size() == 1, "the button adds a phase to the clip")
	var phase: SFEvent = clip.event_lanes[0].events[0]
	expect(phase.start.key_id == 2 and phase.start.offset_ticks == 0, "at the playhead (frame 6), on its key")
	expect(ws.get_timeline().selected_event == phase and panel.selected == phase, "the new event is selected on the timeline and in the card")
	var card: SFEventCard = panel.find_child("EventCard", true, false) as SFEventCard
	expect(card != null, "the selected event shows as a card")
	var list: OptionButton = _find_enum(card)
	expect(list != null and list.item_count == 5, "the phase value is a list of the 5 phases")
	list.select(1)
	list.item_selected.emit(1)
	expect(phase.payload[&"phase"] == "active", "picking active writes it into the event")
	expect(SFTimeline.event_label(phase) == "active", "the bar on the timeline says active")
	card._start_spin.value = 8
	expect(SFEventEditing.anchor_frame(clip, phase.start) == 8, "the frame field moves the event")
	var cancel: SFEvent = ws.add_event(&"cancel_window")
	await process_frame
	expect(cancel != null and cancel.is_range() and clip.event_lanes.size() == 2, "a cancel window from the workspace gets its own lane")
	card = panel.find_child("EventCard", true, false) as SFEventCard
	expect(card != null and card._end_spin != null, "a range card has an end field")
	ws._show_tab(SFPoseWorkspace.Tab.POSE)
	ws.get_timeline().event_selected.emit(phase)
	expect(ws.get_tab() == SFPoseWorkspace.Tab.EVENTS and panel.selected == phase, "clicking an event on the timeline opens it in the Events tab")
	panel.remove_selected()
	expect(clip.event_lanes[0].events.is_empty() and ws.get_timeline().selected_event == null, "removing the event clears the selection")
	clip.remove_key(3)
	panel.refresh()
	expect(panel._problems.text.contains("no longer exists"), "an event whose key was deleted is listed as a problem")
	ws.free()


func _find_enum(node: Node) -> OptionButton:
	for c in node.find_children("*", "OptionButton", true, false):
		var o := c as OptionButton
		if o.item_count == 5:
			return o
	return null
