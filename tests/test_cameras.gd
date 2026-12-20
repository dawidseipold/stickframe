extends "res://tests/sf_test_suite.gd"
## Cameras as objects (#35): the camera solver (keys, follow, look-at, rail, shake), scene data, and
## the Direct workspace driven like a user (place, pilot, key, distance readout).
## Run: godot --headless --path . --script res://tests/test_cameras.gd

var _ws: SFDirectWorkspace


func _initialize() -> void:
	_check_keys()
	_check_follow()
	_check_look_at()
	_check_rail()
	_check_shake()
	_check_data()
	DisplayServer.window_set_size(Vector2i(1400, 820))
	_ws = SFDirectWorkspace.new()
	root.add_child(_ws)
	_ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	_check_new_scene()
	_check_place_and_pilot()
	_check_auto_key_and_lens()
	_check_follow_in_workspace()
	_check_lens_post()
	_check_undo_and_save()
	await _check_main_screen()
	_ws.free()
	finish()


func _key(tick: int, origin: Vector3, fov: float = 40.0, ease: SFCameraKey.Ease = SFCameraKey.Ease.LINEAR) -> SFCameraKey:
	var k := SFCameraKey.new()
	k.tick = tick
	k.transform = Transform3D(Basis(), origin)
	k.fov = fov
	k.ease = ease
	return k


func _check_keys() -> void:
	var cam := SFCameraData.new()
	cam.keys = [_key(0, Vector3.ZERO, 30.0), _key(60, Vector3(6, 0, 0), 60.0)]
	var states: Array[SFCameraState] = SFCameraSolver.solve(cam, 90)
	expect(states.size() == 90, "one state per tick")
	expect(states[30].transform.origin.distance_to(Vector3(3, 0, 0)) < 1e-4 and absf(states[30].fov - 45.0) < 1e-4, "linear keys: half way at the middle tick, lens too")
	expect(states[80].transform.origin == Vector3(6, 0, 0), "after the last key the camera stays on it")
	cam.keys[0].ease = SFCameraKey.Ease.SMOOTH
	var s10: Vector3 = SFCameraSolver.sample_keys(cam, 10).transform.origin
	expect(s10.x < 1.0 and s10.x > 0.0, "smooth keys start slowly (%.3f m after 10 of 60 ticks)" % s10.x)
	expect(SFCameraSolver.sample_keys(cam, 30).transform.origin.distance_to(Vector3(3, 0, 0)) < 1e-4, "smooth keys still pass the middle half way")
	cam.keys[0].ease = SFCameraKey.Ease.HOLD
	expect(SFCameraSolver.sample_keys(cam, 59).transform.origin == Vector3.ZERO and SFCameraSolver.sample_keys(cam, 60).transform.origin == Vector3(6, 0, 0), "hold stays on the key and cuts on the next")
	var turned := _key(0, Vector3.ZERO)
	turned.transform.basis = Basis(Vector3.UP, PI * 0.5)
	cam.keys = [_key(0, Vector3.ZERO), turned]
	cam.keys[1].tick = 40
	cam.keys[0].ease = SFCameraKey.Ease.LINEAR
	var mid: Basis = SFCameraSolver.sample_keys(cam, 20).transform.basis
	expect(absf(mid.get_euler().y - PI * 0.25) < 1e-3, "turns blend on the shortest arc")
	# A path of three keys has no corner at the middle one (smooth).
	cam.keys = [_key(0, Vector3(0, 0, 0), 40.0, SFCameraKey.Ease.SMOOTH), _key(30, Vector3(3, 0, 3), 40.0, SFCameraKey.Ease.SMOOTH), _key(60, Vector3(6, 0, 0), 40.0, SFCameraKey.Ease.SMOOTH)]
	var before: Vector3 = SFCameraSolver.sample_keys(cam, 30).transform.origin - SFCameraSolver.sample_keys(cam, 29.5).transform.origin
	var after: Vector3 = SFCameraSolver.sample_keys(cam, 30.5).transform.origin - SFCameraSolver.sample_keys(cam, 30).transform.origin
	expect(before.length() < 0.01 and after.length() < 0.01, "smooth keys ease in and out of each key (no jump: %.4f, %.4f m per half tick)" % [before.length(), after.length()])


func _check_follow() -> void:
	var cam := SFCameraData.new()
	cam.keys = [_key(0, Vector3(0, 1, 4))]
	cam.follow.enabled = true
	var target := func(_t: SFCameraTarget, tick: int) -> Vector3: return Vector3(tick * 0.05, 1, 0)
	var states: Array[SFCameraState] = SFCameraSolver.solve(cam, 120, target)
	expect(states[60].transform.origin.distance_to(Vector3(3, 2, 4)) < 1e-4, "follow: the key is an offset from the target")
	cam.follow.damping = 0.3
	states = SFCameraSolver.solve(cam, 120, target)
	var lag: float = 3.0 - states[60].transform.origin.x
	expect(lag > 0.5 and lag < 1.0, "lag 0.3 s trails a target moving 3 m/s by about 0.9 m (%.2f)" % lag)
	expect(SFCameraSolver.solve(cam, 120, target)[60].transform.origin == states[60].transform.origin, "the same scene always lags the same")
	var still := func(_t: SFCameraTarget, tick: int) -> Vector3: return Vector3(2, 1, 0) if tick > 10 else Vector3.ZERO
	states = SFCameraSolver.solve(cam, 200, still)
	expect(states[199].transform.origin.distance_to(Vector3(2, 2, 4)) < 1e-3, "a lagging camera settles on a target that stops")
	cam.follow.damping = 0.0
	cam.follow.lock_y = true
	states = SFCameraSolver.solve(cam, 120, target)
	expect(absf(states[60].transform.origin.y - 1.0) < 1e-4 and absf(states[60].transform.origin.x - 3.0) < 1e-4, "a locked axis keeps the keyed value")


func _check_look_at() -> void:
	var cam := SFCameraData.new()
	var k := _key(0, Vector3(0, 1.5, 5))
	k.transform.basis = Basis(Vector3(0, 0, -1), 0.3)  # rolled 0.3 rad
	cam.keys = [k]
	cam.look_at.enabled = true
	var target := func(_t: SFCameraTarget, tick: int) -> Vector3: return Vector3(-2.0 + tick * 0.05, 1, 0)
	var states: Array[SFCameraState] = SFCameraSolver.solve(cam, 90, target)
	for tick: int in [0, 45, 89]:
		var s: SFCameraState = states[tick]
		var want: Vector3 = (target.call(cam.look_at, tick) - s.transform.origin).normalized()
		expect((-s.transform.basis.z).dot(want) > 0.9999, "look-at aims at the target on tick %d" % tick)
	expect(absf(SFCameraSolver.roll_of(states[45].transform.basis) - 0.3) < 1e-3, "look-at keeps the keyed roll")
	for roll: float in [-1.0, 0.0, 0.4]:
		expect(absf(SFCameraSolver.roll_of(SFCameraSolver.aim(Vector3(1, 2, 3), Vector3(-1, 0.5, 0), roll)) - roll) < 1e-4, "aim and roll_of agree (%.1f)" % roll)


func _check_rail() -> void:
	var cam := SFCameraData.new()
	cam.rail = Curve3D.new()
	cam.rail.add_point(Vector3(-4, 1, 6))
	cam.rail.add_point(Vector3(4, 1, 6))
	var a := _key(0, Vector3.ZERO)
	a.rail_t = 0.0
	var b := _key(60, Vector3(100, 100, 100))
	b.rail_t = 1.0
	cam.keys = [a, b]
	expect(cam.uses_rail(), "two points make a rail")
	var s: SFCameraState = SFCameraSolver.sample_keys(cam, 30)
	expect(s.transform.origin.distance_to(Vector3(0, 1, 6)) < 1e-3, "on a rail the keyed place sets the position (middle of the rail)")
	expect(SFCameraSolver.sample_keys(cam, 60).transform.origin.distance_to(Vector3(4, 1, 6)) < 1e-3, "place 1 = the rail's end")


func _check_shake() -> void:
	var cam := SFCameraData.new()
	cam.keys = [_key(0, Vector3(0, 1, 4))]
	var shake := SFCameraShake.new()
	shake.tick = 30
	shake.amplitude = 0.1
	cam.shakes = [shake]
	var states: Array[SFCameraState] = SFCameraSolver.solve(cam, 300)
	expect(states[29].transform.origin == Vector3(0, 1, 4), "nothing shakes before the shake starts")
	var peak: float = 0.0
	for t in range(30, 45):
		peak = maxf(peak, states[t].transform.origin.distance_to(Vector3(0, 1, 4)))
	expect(peak > 0.03 and peak < 0.2, "the shake moves the camera by about its amplitude (%.3f m)" % peak)
	var end: int = 30 + shake.get_length_ticks() + 1
	expect(end < 300 and states[end].transform.origin == Vector3(0, 1, 4), "the shake dies away (gone after %d ticks)" % shake.get_length_ticks())
	var again: Array[SFCameraState] = SFCameraSolver.solve(cam, 300)
	expect(again[36].transform.origin == states[36].transform.origin, "the same seed gives the same shake")
	shake.rng_seed = 7
	expect(SFCameraSolver.solve(cam, 300)[36].transform.origin != states[36].transform.origin, "another seed another shake")


func _check_data() -> void:
	var scene := SFScene.new()
	scene.id = &"test"
	var cam := SFCameraData.new()
	cam.id = &"cam_1"
	cam.label = "Wide"
	cam.keys = [_key(0, Vector3(1, 2, 3), 33.0), _key(42, Vector3(4, 5, 6))]
	cam.follow.enabled = true
	cam.follow.part = &"head"
	cam.rail = Curve3D.new()
	cam.rail.add_point(Vector3.ONE)
	var shake := SFCameraShake.new()
	shake.tick = 9
	cam.shakes = [shake]
	cam.pixels_per_metre = 80.0
	scene.scene_cameras = [cam]
	var path := "user://test_scene_cameras.tres"
	expect(SFData.save_resource(scene, path) == OK, "a scene with cameras saves")
	var back := SFData.load_resource(path) as SFScene
	var c: SFCameraData = back.scene_cameras[0] if back != null and back.scene_cameras.size() == 1 else null
	expect(c != null and c.label == "Wide" and c.keys.size() == 2 and c.keys[1].tick == 42 and absf(c.keys[0].fov - 33.0) < 1e-4, "cameras and their keys load back")
	expect(c != null and c.follow.enabled and c.follow.part == &"head" and c.rail.point_count == 1 and c.shakes[0].tick == 9 and c.pixels_per_metre == 80.0, "targets, rail, shakes and pixel scale load back")
	expect(back.next_camera_id() == &"cam_2", "the next camera id is free")
	var old := SFData.load_resource("res://tests/data/scene_v1.tres") as SFScene
	expect(old != null and old.format_version == old.get_current_version() and old.scene_cameras.is_empty() and old.actors.size() == 1, "a format 1 scene upgrades (placeholder cameras dropped with a warning)")


func _check_new_scene() -> void:
	var scene: SFScene = _ws.get_scene()
	expect(scene.actors.size() == 2 and scene.scene_cameras.is_empty(), "a new scene has two actors and no camera (cameras are the director's choice)")
	var a: Vector3 = _ws.get_posers()[0].point(&"hips", 0)
	var b: Vector3 = _ws.get_posers()[1].point(&"hips", 0)
	var start: float = _ws.get_distance()
	expect(absf(start - Vector2(a.x - b.x, a.z - b.z).length()) < 1e-4 and absf(start - 3.0) < 0.3, "the distance readout measures between the fighters on the ground (%.2f m for places 3 m apart)" % start)
	var card: SFActorCard = _ws.find_child("Actor2", true, false) as SFActorCard
	card._place.value = 6.0
	expect(absf(_ws.get_distance() - start - 4.5) < 1e-3, "moving an actor's place slider 4.5 m adds 4.5 m (%.3f)" % _ws.get_distance())
	card._place.value = 1.5


func _check_place_and_pilot() -> void:
	_ws.set_tick(0)
	var cam: SFCameraData = _ws.add_camera_from_view()
	expect(cam != null and _ws.get_scene().scene_cameras.size() == 1 and cam.keys.size() == 1, "+ places a camera keyed on the playhead")
	var free_cam: Transform3D = _ws._camera.global_transform
	expect(cam.keys[0].transform.origin.distance_to(free_cam.origin) < 1e-4, "the new camera stands where the free view was")
	_ws.set_piloting(true)
	expect(_ws.is_piloting() and _ws.get_through() == 0, "pilot looks through the camera")
	var start: Vector3 = _ws._camera.global_transform.origin
	_press_right(true)
	_ws._on_key(_key_event(KEY_W, true))
	_ws._process_fly(0.5)
	_ws._on_key(_key_event(KEY_W, false))
	_press_right(false)
	var moved: Vector3 = _ws._camera.global_transform.origin
	expect(moved.distance_to(start) > 0.5, "flying with W moves the piloted camera (%.2f m)" % moved.distance_to(start))
	expect(cam.keys[0].transform.origin.distance_to(start) < 1e-4, "without a key the camera's key is unchanged")
	_ws.set_tick(60)
	expect(_ws._camera.global_transform.origin.distance_to(start) < 1e-4, "moving in time drops a move that wasn't keyed")
	_press_right(true)
	_ws._on_key(_key_event(KEY_D, true))
	_ws._process_fly(0.5)
	_ws._on_key(_key_event(KEY_D, false))
	_press_right(false)
	var right_pos: Vector3 = _ws._camera.global_transform.origin
	_ws._on_key(_key_event(KEY_K, true))
	expect(cam.keys.size() == 2 and cam.key_at(60) != null and cam.key_at(60).transform.origin.distance_to(right_pos) < 1e-4, "K keys the piloted camera on the playhead")
	_ws.set_tick(30)
	var mid: Vector3 = _ws.get_state(0, 30).transform.origin
	expect(mid.distance_to(start.lerp(right_pos, 0.5)) < 1e-3, "between the keys the camera is on its way (smooth, half way at the middle)")
	_ws.set_piloting(false)
	expect(not _ws.is_piloting() and _ws.get_through() == 0, "stopping the pilot keeps looking through")
	_ws._on_key(_key_event(KEY_ESCAPE, true))
	expect(_ws.get_through() == -1, "Esc goes back to the free view")


func _check_auto_key_and_lens() -> void:
	var cam: SFCameraData = _ws.get_selected_camera()
	_ws.set_tick(90)
	_ws.set_piloting(true)
	_ws._auto_button.button_pressed = true
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var fov_before: float = _ws.get_state(0, 90).fov
	_ws._on_mouse_button(wheel)
	expect(cam.key_at(90) != null, "Auto key keys every pilot move")
	expect(cam.key_at(90) != null and cam.key_at(90).fov < fov_before - 1.0, "the wheel narrows the piloted lens (%.1f° → %.1f°)" % [fov_before, cam.key_at(90).fov if cam.key_at(90) != null else 0.0])
	_ws._auto_button.button_pressed = false
	_ws.set_piloting(false)
	_ws.set_tick(100)
	var card: SFCameraCard = _ws._card
	card._fisheye.value = 0.4
	expect(cam.key_at(100) != null and absf(cam.key_at(100).fisheye - 0.4) < 1e-4, "a lens slider keys its value on the playhead")
	card._letterbox.value = 0.5
	expect(absf(cam.key_at(100).letterbox - 0.5) < 1e-4, "letterbox is keyed too")
	_ws.delete_key()
	expect(cam.key_at(100) == null, "Delete removes the key on the playhead")


func _check_follow_in_workspace() -> void:
	var cam: SFCameraData = _ws.get_selected_camera()
	_ws.set_tick(0)
	var follow: SFTargetCard = _ws.find_child("FollowCard", true, false) as SFTargetCard
	follow._switch.button_pressed = true
	SFUiKit.segment_buttons(follow._actor_strip)[1].emit_signal(&"pressed")
	expect(cam.follow.enabled and cam.follow.actor == 1, "the Follow card follows the second actor")
	var before: Vector3 = _ws.get_state(0, 0).transform.origin
	var actor_card: SFActorCard = _ws.find_child("Actor2", true, false) as SFActorCard
	actor_card._place.value = 2.5
	var after: Vector3 = _ws.get_state(0, 0).transform.origin
	expect(absf((after - before).x - 1.0) < 1e-3 and absf((after - before).y) < 1e-4, "moving the followed actor 1 m moves the camera 1 m")
	actor_card._place.value = 1.5
	_ws.set_piloting(true)
	_press_right(true)
	_ws._on_key(_key_event(KEY_E, true))
	_ws._process_fly(0.25)
	_ws._on_key(_key_event(KEY_E, false))
	_press_right(false)
	var shown: Vector3 = _ws._camera.global_transform.origin
	_ws.key_camera()
	expect(_ws.get_state(0, 0).transform.origin.distance_to(shown) < 1e-3, "keying a following camera keeps what the pilot showed (stored as offset)")
	_ws.set_piloting(false)
	var look: SFTargetCard = _ws.find_child("LookAtCard", true, false) as SFTargetCard
	look._switch.button_pressed = true
	var s: SFCameraState = _ws.get_state(0, 0)
	var aim: Vector3 = (_ws.get_posers()[0].point(&"hips", 0) - s.transform.origin).normalized()
	expect((-s.transform.basis.z).dot(aim) > 0.999, "Look at turns the camera to the first actor's hips")
	look._switch.button_pressed = false
	follow._switch.button_pressed = false


func _check_lens_post() -> void:
	var cam: SFCameraData = _ws.get_selected_camera()
	_ws.set_tick(0)
	_ws._card._fisheye.value = 0.6
	_ws.look_through(0)
	expect(absf(float(_ws._fisheye_material.get_shader_parameter(&"strength")) - 0.6) < 1e-4, "looking through a fisheye camera bends the stage image")
	_ws.look_through(-1)
	expect(absf(float(_ws._fisheye_material.get_shader_parameter(&"strength"))) < 1e-6, "the free view has no fisheye")
	cam.pixels_per_metre = 120.0
	_ws._mark_dirty()
	_ws.look_through(0)
	expect(absf(_ws._camera.pixels_per_metre - 120.0) < 1e-4, "the stage camera takes the camera's own pixel scale (#24)")
	_ws.set_pixels(true)
	var views: Array[SFPixelView] = _ws.get_pixel_views()
	expect(views.size() == 2 and views[0].follow_camera == _ws._camera and views[0].fit_to_camera, "the pixel look renders each actor through the camera")
	_ws.set_pixels(false)
	_ws.look_through(-1)
	var shake: SFCameraShake = _ws.add_shake()
	expect(shake != null and cam.shakes.size() == 1 and shake.tick == 0, "+ in Shake shakes from the playhead")
	for uv: Vector2 in [Vector2(0.1, 0.2), Vector2(0.5, 0.5), Vector2(0.93, 0.85)]:
		var screen: Vector2 = SFCamera.fisheye_screen(uv, 0.8, 16.0 / 9.0)
		expect(SFCamera.fisheye_source(screen, 0.8, 16.0 / 9.0).distance_to(uv) < 1e-4, "overlays follow the fisheye (%s)" % uv)
	var hit: int = _ws.pick_camera(_ws._to_screen(_ws.get_state(0, 0).transform.origin))
	expect(hit == 0, "clicking a camera on the stage picks it")


func _check_undo_and_save() -> void:
	var cam: SFCameraData = _ws.get_selected_camera()
	var keys: int = cam.keys.size()
	_ws.set_tick(150)
	_ws.key_camera()
	expect(_ws.get_selected_camera().keys.size() == keys + 1, "one more key")
	_ws.undo()
	expect(_ws.get_selected_camera().keys.size() == keys, "Ctrl+Z takes the key back")
	_ws.redo()
	expect(_ws.get_selected_camera().keys.size() == keys + 1, "Ctrl+Shift+Z puts it back")
	var path := "user://direct_scene.tres"
	expect(_ws.save_scene(path) == OK, "the scene saves")
	_ws.new_scene()
	expect(_ws.get_scene().scene_cameras.is_empty(), "a new scene starts empty")
	expect(_ws.load_scene(path) and _ws.get_scene().scene_cameras.size() == 1 and _ws.get_scene().scene_cameras[0].keys.size() == keys + 1, "it opens again with its cameras and keys")


func _check_main_screen() -> void:
	var screen: Control = (load("res://addons/stickframe/editor/ui/sf_main_screen.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	var direct: Control = screen.call(&"get_workspace", 2)
	expect(direct is SFDirectWorkspace, "the main screen has a Direct workspace")
	screen.call(&"show_workspace", 2)
	expect(direct.visible and not (screen.call(&"get_workspace", 0) as Control).visible, "the Direct switch shows it and hides Pose")
	expect((direct as SFDirectWorkspace).get_toolbar().is_visible_in_tree(), "its tools are in the main top bar")
	screen.free()


func _press_right(pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = pressed
	_ws._on_mouse_button(e)


func _key_event(code: Key, pressed: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	return e
