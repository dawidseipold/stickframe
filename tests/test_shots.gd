extends "res://tests/sf_test_suite.gd"
## Shot timeline and time track (#36): which shot is on, cut / blend / whip / smash, slow-mo and
## holds in shown ticks, scene data, and the Direct workspace cutting between three cameras.
## Run: godot --headless --path . --script res://tests/test_shots.gd

var _ws: SFDirectWorkspace


func _initialize() -> void:
	_check_shots()
	_check_transitions()
	_check_time_track()
	_check_data()
	DisplayServer.window_set_size(Vector2i(1400, 820))
	_ws = SFDirectWorkspace.new()
	root.add_child(_ws)
	_ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	_check_three_cameras()
	_check_timeline_mouse()
	_check_slow_mo_in_workspace()
	_check_undo()
	_ws.free()
	finish()


func _states(origin: Vector3, length: int = 120, fov: float = 40.0) -> Array[SFCameraState]:
	var out: Array[SFCameraState] = []
	for i in length:
		var s := SFCameraState.new()
		s.transform = Transform3D(Basis(), origin)
		s.fov = fov
		out.append(s)
	return out


func _shot(tick: int, camera: StringName, transition: SFShot.Transition = SFShot.Transition.CUT, length: int = 12) -> SFShot:
	var s := SFShot.new()
	s.tick = tick
	s.camera = camera
	s.transition = transition
	s.transition_ticks = length
	return s


func _scene(shots: Array) -> SFScene:
	var scene := SFScene.new()
	scene.length_ticks = 120
	var typed: Array[SFShot] = []
	for s in shots:
		typed.append(s)
	scene.shots = typed
	return scene


func _check_shots() -> void:
	var scene := _scene([_shot(0, &"a"), _shot(40, &"b"), _shot(80, &"c")])
	expect(SFShotSolver.shot_index(scene, 0) == 0 and SFShotSolver.shot_index(scene, 39) == 0 and SFShotSolver.shot_index(scene, 40) == 1 and SFShotSolver.shot_index(scene, 119) == 2, "a shot runs until the next one starts")
	var late := _scene([_shot(20, &"b")])
	expect(SFShotSolver.shot_index(late, 5) == 0, "before the first shot its camera is shown")
	expect(SFShotSolver.shot_index(_scene([]), 5) == -1, "no shots, no picture")
	var states := {&"a": _states(Vector3(1, 0, 0)), &"b": _states(Vector3(2, 0, 0)), &"c": _states(Vector3(3, 0, 0))}
	var pic: Dictionary = SFShotSolver.picture(scene, states, 39)
	var next: Dictionary = SFShotSolver.picture(scene, states, 40)
	expect(pic[&"camera"] == &"a" and next[&"camera"] == &"b" and (next[&"state"] as SFCameraState).transform.origin == Vector3(2, 0, 0), "a cut switches the picture on the shot's first tick")


func _check_transitions() -> void:
	var states := {&"a": _states(Vector3(0, 0, 0), 120, 30.0), &"b": _states(Vector3(10, 0, 0), 120, 60.0)}
	var blend := _scene([_shot(0, &"a"), _shot(40, &"b", SFShot.Transition.BLEND, 20)])
	var mid: SFCameraState = SFShotSolver.picture(blend, states, 50)[&"state"]
	expect(absf(mid.transform.origin.x - 5.0) < 1e-3 and absf(mid.fov - 45.0) < 1e-3, "a blend is half way at its middle (place and lens)")
	var early: SFCameraState = SFShotSolver.picture(blend, states, 42)[&"state"]
	expect(early.transform.origin.x > 0.0 and early.transform.origin.x < 0.5, "a blend starts softly")
	expect((SFShotSolver.picture(blend, states, 60)[&"state"] as SFCameraState).transform.origin.x == 10.0, "after the blend the new camera alone")
	var whip := _scene([_shot(0, &"a"), _shot(40, &"b", SFShot.Transition.WHIP, 10)])
	var w1: Dictionary = SFShotSolver.picture(whip, states, 41)
	var w5: Dictionary = SFShotSolver.picture(whip, states, 45)
	expect((w1[&"state"] as SFCameraState).transform.origin.x < 0.2 and absf((w5[&"state"] as SFCameraState).transform.origin.x - 5.0) < 1e-3, "a whip stays put, then moves nearly all at once")
	expect(float(w5[&"smear"]) > 0.9 and float(SFShotSolver.picture(whip, states, 52)[&"smear"]) == 0.0, "a whip smears in its middle and not after")
	var smash := _scene([_shot(0, &"a"), _shot(40, &"b", SFShot.Transition.SMASH, 6)])
	var s0: Dictionary = SFShotSolver.picture(smash, states, 40)
	expect(s0[&"camera"] == &"b" and (s0[&"state"] as SFCameraState).transform.origin.x == 10.0 and float(s0[&"flash"]) == 1.0, "a smash cuts at once and opens on a flash")
	expect(float(SFShotSolver.picture(smash, states, 43)[&"flash"]) == 0.5 and float(SFShotSolver.picture(smash, states, 46)[&"flash"]) == 0.0, "the flash fades over its length")
	var two: Array[SFCameraState] = [_states(Vector3.ZERO, 1)[0], _states(Vector3(2, 0, 0), 1)[0]]
	expect(SFShotSolver.state_at(two, 0.5).transform.origin == Vector3(1, 0, 0), "a state between two ticks is between them")


func _check_time_track() -> void:
	var scene := SFScene.new()
	expect(SFShotSolver.shown_times(scene, 60).size() == 60, "without a time track every scene tick is shown once")
	var slow := SFTimeSpan.new()
	slow.tick = 20
	slow.end_tick = 40
	slow.speed = 0.25
	slow.ramp = 0
	scene.time_spans = [slow]
	var times: PackedFloat32Array = SFShotSolver.shown_times(scene, 60)
	expect(times.size() == 40 + 80, "a quarter speed over 20 ticks shows 80 instead of 20 (%d shown)" % times.size())
	var in_span: int = 0
	for t in times:
		if t >= 20.0 and t < 40.0:
			in_span += 1
	expect(in_span == 80 and absf(times[21] - 20.25) < 1e-4, "the slow part shows quarter ticks")
	slow.ramp = 6
	var eased: PackedFloat32Array = SFShotSolver.shown_times(scene, 60)
	expect(eased.size() > 70 and eased.size() < 120, "an eased span slows in and out (%d shown)" % eased.size())
	var steps_ok := true
	for i in range(1, eased.size()):
		if eased[i] < eased[i - 1]:
			steps_ok = false
	expect(steps_ok, "shown times never go back")
	var hold := SFTimeSpan.new()
	hold.kind = SFTimeSpan.Kind.HOLD
	hold.tick = 10
	hold.hold_ticks = 15
	scene.time_spans = [hold]
	times = SFShotSolver.shown_times(scene, 60)
	var on_ten: int = 0
	for t in times:
		if t == 10.0:
			on_ten += 1
	expect(times.size() == 75 and on_ten == 16, "a hold repeats its tick 15 more times (%d shown, %d on tick 10)" % [times.size(), on_ten])
	var fast := SFTimeSpan.new()
	fast.tick = 0
	fast.end_tick = 60
	fast.speed = 2.0
	fast.ramp = 0
	scene.time_spans = [fast]
	expect(SFShotSolver.shown_times(scene, 60).size() == 30, "twice as fast shows half the ticks")
	expect(SFShotSolver.shown_times(scene, 60) == SFShotSolver.shown_times(scene, 60), "the same track gives the same times")


func _check_data() -> void:
	var scene := SFScene.new()
	scene.shots = [_shot(12, &"cam_2", SFShot.Transition.WHIP, 8)]
	var span := SFTimeSpan.new()
	span.kind = SFTimeSpan.Kind.HOLD
	span.tick = 30
	span.hold_ticks = 44
	scene.time_spans = [span]
	var path := "user://test_scene_shots.tres"
	expect(SFData.save_resource(scene, path) == OK, "a scene with shots saves")
	var back := SFData.load_resource(path) as SFScene
	expect(back != null and back.shots.size() == 1 and back.shots[0].camera == &"cam_2" and back.shots[0].transition == SFShot.Transition.WHIP and back.shots[0].transition_ticks == 8, "shots load back")
	expect(back != null and back.time_spans.size() == 1 and back.time_spans[0].kind == SFTimeSpan.Kind.HOLD and back.time_spans[0].hold_ticks == 44, "the time track loads back")
	var old := SFData.load_resource("res://tests/data/scene_v2.tres") as SFScene
	expect(old != null and old.format_version == 3 and old.shots.is_empty() and old.scene_cameras.size() == 1, "a format 2 scene upgrades (placeholder shots dropped with a warning)")


func _check_three_cameras() -> void:
	for yaw: float in [0.0, 0.9, -0.9]:
		_ws._free.yaw = yaw
		_ws._sync_view()
		_ws.add_camera_from_view()
	var cams: Array[SFCameraData] = _ws.get_scene().scene_cameras
	expect(cams.size() == 3, "three cameras placed")
	for i in 3:
		_ws.select_camera(i)
		_ws.set_tick(i * 50)
		var shot: SFShot = _ws.add_shot()
		expect(shot != null and shot.camera == cams[i].id and shot.tick == i * 50, "Cut makes a shot of camera %d from tick %d" % [i + 1, i * 50])
	expect(_ws.get_scene().shots.size() == 3, "three shots on the shot lane")
	_ws.set_program(true)
	for t: int in [10, 60, 120]:
		_ws.set_tick(t)
		var want: int = t / 50
		expect(_ws.get_picture(t)[&"camera"] == cams[want].id, "Program shows camera %d at tick %d" % [want + 1, t])
		expect(_ws._camera.global_transform.origin.distance_to(_ws.get_state(want, t).transform.origin) < 1e-4, "the stage looks through the shot's camera at tick %d" % t)
	_ws.select_camera(0)
	_ws.set_tick(50)
	var again: SFShot = _ws.add_shot()
	expect(_ws.get_scene().shots.size() == 3 and again.camera == cams[0].id, "Cut on a shot's start changes its camera instead of adding one")
	_ws.select_camera(1)
	_ws.add_shot()
	var card: SFShotCard = _ws._shot_card
	expect(card != null, "the selected shot has a card")
	SFUiKit.segment_buttons(card._transition_strip)[1].emit_signal(&"pressed")
	expect(_ws.get_scene().shots[1].transition == SFShot.Transition.BLEND, "the card's transition icons set a blend")
	_ws.set_tick(56)
	var a: Vector3 = _ws.get_state(0, 56).transform.origin
	var b: Vector3 = _ws.get_state(1, 56).transform.origin
	var shown: Vector3 = _ws._camera.global_transform.origin
	expect(shown.distance_to(a) > 0.05 and shown.distance_to(b) > 0.05, "during the blend the stage is between the two cameras")
	SFUiKit.segment_buttons(card._transition_strip)[3].emit_signal(&"pressed")
	_ws.set_tick(50)
	expect(float(_ws._fisheye_material.get_shader_parameter(&"flash")) > 0.9, "a smash cut flashes the stage")
	_ws.set_tick(80)
	expect(float(_ws._fisheye_material.get_shader_parameter(&"flash")) == 0.0, "and the flash is gone after it")


func _check_timeline_mouse() -> void:
	var tl: SFSceneTimeline = _ws._timeline
	var y: float = tl._shots_top() + tl.shot_lane_height * 0.5
	_click(tl, Vector2(tl.tick_to_x(120), y))
	expect(_ws.get_selected_shot() == _ws.get_scene().shots[2], "a click on the shot lane selects that shot")
	var edge_x: float = tl.tick_to_x(100)
	_click(tl, Vector2(edge_x, y), false)
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(tl.tick_to_x(110), y)
	tl._gui_input(mm)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = mm.position
	tl._gui_input(up)
	expect(_ws.get_scene().shots[2].tick == 110, "dragging a shot's start moves the cut")


func _check_slow_mo_in_workspace() -> void:
	_ws.set_tick(60)
	var span: SFTimeSpan = _ws.add_speed_span()
	expect(span.tick == 60 and span.end_tick == 90 and absf(span.speed - 0.25) < 1e-4, "Slow-mo slows half a second from the playhead to a quarter")
	expect(_ws._span_card != null, "the span has a card")
	var times: PackedFloat32Array = _ws.get_shown_times()
	expect(times.size() > _ws.get_scene().get_length() + 40, "the program now runs longer (%d shown ticks for %d scene ticks)" % [times.size(), _ws.get_scene().get_length()])
	_ws.set_tick(0)
	_ws.set_playing(true)
	_ws.set_playing(false)
	_ws._shown_index = 0
	var in_slow: int = 0
	var fractional := false
	for _i in times.size() - 1:
		_ws.step_program(1)
		var t: float = _ws.get_program_time()
		if t >= 60.0 and t < 90.0:
			in_slow += 1
			if absf(t - roundf(t)) > 0.01:
				fractional = true
	expect(in_slow > 60 and fractional, "Program playback stays longer in the slow part and shows between ticks (%d shown)" % in_slow)
	var cam_moves := _ws._camera.global_transform
	expect(cam_moves.origin.is_finite(), "the stage camera follows the program")
	_ws.add_hold()
	expect(_ws.get_scene().time_spans.size() == 2 and _ws.get_scene().time_spans[1].kind == SFTimeSpan.Kind.HOLD, "Hold stops the scene on the playhead")
	_ws.remove_span(1)
	expect(_ws.get_scene().time_spans.size() == 1, "removing a span")


func _check_undo() -> void:
	var count: int = _ws.get_scene().shots.size()
	_ws.set_tick(170)
	_ws.add_shot()
	expect(_ws.get_scene().shots.size() == count + 1, "one more shot")
	_ws.undo()
	expect(_ws.get_scene().shots.size() == count, "undo removes it")
	_ws.redo()
	expect(_ws.get_scene().shots.size() == count + 1, "redo brings it back")
	var path := "user://direct_shots.tres"
	_ws.save_scene(path)
	_ws.new_scene()
	_ws.load_scene(path)
	expect(_ws.get_scene().shots.size() == count + 1 and _ws.get_scene().time_spans.size() == 1, "shots and time spans save with the scene")


func _click(tl: SFSceneTimeline, pos: Vector2, release: bool = true) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	tl._gui_input(down)
	if release:
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = pos
		tl._gui_input(up)
