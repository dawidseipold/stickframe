extends "res://tests/sf_test_suite.gd"
## Cinematic render and playback (#38): the pre-rendered path (SFSceneRenderer → SFCinematic →
## SFCinematicPlayer) and the live path (SFCameraTrackPlayer drives the game's camera).
## Run headless for the logic:
##   godot --headless --path . --script res://tests/test_cinematic.gd
## With a renderer (a GPU, or lavapipe under xvfb) it also renders a scene to frames:
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/test_cinematic.gd

var _ws: SFDirectWorkspace


func _initialize() -> void:
	_check_cinematic_data()
	_check_cinematic_player()
	_check_green_screen_data()
	_check_track_player()
	DisplayServer.window_set_size(Vector2i(1400, 820))
	_ws = SFDirectWorkspace.new()
	root.add_child(_ws)
	_ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	var none: SFCinematic = await _ws.render_scene("user://render_none")
	expect(none == null and _ws.get_message().contains("Cut"), "a scene without shots doesn't render and says why")
	if DisplayServer.get_name() == "headless":
		print("skip render checks: no renderer (run under xvfb with --rendering-driver vulkan)")
	else:
		await _check_render()
	_ws.free()
	finish()


func _check_cinematic_data() -> void:
	var c := SFCinematic.new()
	c.frame_paths = PackedStringArray(["a.png", "b.png", "c.png"])
	c.ticks_per_frame = 2
	expect(c.get_length_ticks() == 6 and c.frame_at(0) == 0 and c.frame_at(3) == 1 and c.frame_at(99) == 2, "frames last their ticks and the last one holds")
	c.take_over_path("res://renders/x/ult.tres")
	expect(c.frame_path(1) == "res://renders/x/b.png", "frame paths are next to the cinematic")


func _check_cinematic_player() -> void:
	var dir := "user://cinematic_player"
	DirAccess.make_dir_recursive_absolute(dir)
	var c := SFCinematic.new()
	for i in 3:
		var img := Image.create_empty(8, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(i / 2.0, 0, 0))
		img.save_png(dir.path_join("f%d.png" % i))
		c.frame_paths.append("f%d.png" % i)
	c.ticks_per_frame = 2
	SFData.save_resource(c, dir.path_join("test.tres"))
	var loaded := SFData.load_resource(dir.path_join("test.tres")) as SFCinematic
	var player := SFCinematicPlayer.new()
	player.autoplay = false
	root.add_child(player)
	player.cinematic = loaded
	var done: Array[bool] = [false]
	player.finished.connect(func() -> void: done[0] = true)
	expect(player.is_playing() and player.texture != null and player.texture.get_image().get_pixel(0, 0).r < 0.1, "the player shows the first frame")
	player.advance(2)
	expect(absf(player.texture.get_image().get_pixel(0, 0).r - 0.5) < 0.02, "two ticks later the second frame")
	player.advance(10)
	expect(done[0] and not player.is_playing() and player.texture.get_image().get_pixel(0, 0).r > 0.98, "it ends on the last frame and says so once")
	player.free()


func _check_green_screen_data() -> void:
	var dir := "user://cinematic_green"
	DirAccess.make_dir_recursive_absolute(dir)
	var c := SFCinematic.new()
	c.transparent = true
	for i in 2:
		var img := Image.create_empty(8, 4, false, Image.FORMAT_RGBA8)
		img.save_png(dir.path_join("f%d.png" % i))
		c.frame_paths.append("f%d.png" % i)
		c.camera_transforms.append(Transform3D(Basis(), Vector3(i * 3, 1, 5)))
	c.camera_fovs = PackedFloat32Array([40.0, 0.0])
	c.camera_sizes = PackedFloat32Array([0.0, 6.0])
	expect(c.has_cameras(), "a green-screen cinematic carries a camera per frame")
	SFData.save_resource(c, dir.path_join("green.tres"))
	var loaded := SFData.load_resource(dir.path_join("green.tres")) as SFCinematic
	expect(loaded.transparent and loaded.has_cameras() and loaded.camera_transforms[1].origin == Vector3(3, 1, 5), "transparency and cameras survive a save")
	var camera := Camera3D.new()
	root.add_child(camera)
	var player := SFCinematicPlayer.new()
	player.autoplay = false
	player.camera = camera
	player.origin = Transform3D(Basis(), Vector3(10, 0, 0))
	root.add_child(player)
	player.cinematic = loaded
	expect(camera.transform.origin == Vector3(10, 1, 5) and camera.projection == Camera3D.PROJECTION_PERSPECTIVE and absf(camera.fov - 40.0) < 1e-4, "the game's camera stands where the first frame's camera stood, moved to the ult's place")
	player.advance(1)
	expect(camera.transform.origin == Vector3(13, 1, 5) and camera.projection == Camera3D.PROJECTION_ORTHOGONAL and absf(camera.size - 6.0) < 1e-4, "and follows the next frame's camera, orthographic included")
	player.free()
	camera.free()
	# A v1 cinematic (before green screen) upgrades as opaque, without cameras.
	var v1 := SFCinematic.new()
	v1.format_version = 1
	expect(v1.upgrade() == OK and v1.format_version == 2 and not v1.transparent and not v1.has_cameras(), "a v1 cinematic upgrades to v2 as opaque, without cameras")


func _check_track_player() -> void:
	var scene := SFScene.new()
	scene.length_ticks = 120
	var cams: Array[SFCameraData] = []
	for i in 2:
		var cam := SFCameraData.new()
		cam.id = StringName("cam_%d" % i)
		var k := SFCameraKey.new()
		k.transform = Transform3D(Basis(), Vector3(i * 5, 1, 4))
		k.fov = 30.0 + i * 20.0
		cam.keys = [k]
		cams.append(cam)
	scene.scene_cameras = cams
	var a := SFShot.new()
	a.camera = &"cam_0"
	var b := SFShot.new()
	b.camera = &"cam_1"
	b.tick = 60
	scene.shots = [a, b]
	var slow := SFTimeSpan.new()
	slow.tick = 20
	slow.end_tick = 40
	slow.speed = 0.5
	slow.ramp = 0
	scene.time_spans = [slow]
	var camera := SFCamera.new()
	root.add_child(camera)
	var player := SFCameraTrackPlayer.new()
	player.autoplay = false
	player.scene = scene
	player.camera = camera
	root.add_child(player)
	player.play()
	expect(player.get_length() == 140, "the live player knows the edit's length in shown ticks (%d)" % player.get_length())
	expect(camera.transform.origin == Vector3(0, 1, 4) and absf(camera.fov - 30.0) < 1e-4, "the game's camera starts on the first shot")
	player.advance(25)
	expect(absf(player.get_speed() - 0.5) < 1e-4, "in slow-mo it tells the game to run at half speed")
	player.advance(80)
	expect(camera.transform.origin == Vector3(5, 1, 4) and absf(camera.fov - 50.0) < 1e-4, "after the cut the game's camera is the second camera")
	var done: Array[bool] = [false]
	player.finished.connect(func() -> void: done[0] = true)
	player.advance(100)
	expect(done[0] and not player.is_playing(), "the live player finishes")
	player.free()
	camera.free()


func _check_render() -> void:
	for yaw: float in [0.2, -0.8]:
		_ws._free.yaw = yaw
		_ws._sync_view()
		_ws.add_camera_from_view()
	_ws.get_scene().length_ticks = 40
	_ws.select_camera(0)
	_ws.set_tick(0)
	_ws.add_shot()
	_ws.select_camera(1)
	_ws.set_tick(20)
	_ws.add_shot()
	_ws.get_renderer().size = Vector2i(160, 90)
	_ws.get_renderer().ticks_per_frame = 2
	_ws.get_renderer().transparent_background = false
	var c: SFCinematic = await _ws.render_scene("user://render_test")
	expect(c != null and c.frame_paths.size() == 20, "40 ticks on 2s render 20 frames")
	if c == null:
		return
	var f0 := Image.load_from_file(c.frame_path(0))
	var f9 := Image.load_from_file(c.frame_path(9))
	var f10 := Image.load_from_file(c.frame_path(10))
	expect(f0 != null and f0.get_size() == Vector2i(160, 90), "frames have the asked size")
	expect(f0.get_data() == f9.get_data() and f9.get_data() != f10.get_data(), "the picture holds within a shot and changes at the cut")
	var palette_ok := _has_colour_besides(f0, _ws.background_colour)
	expect(palette_ok, "the fighters are in the frame")
	expect(c.end_positions.size() == 2 and absf(c.end_positions[1].x - c.end_positions[0].x) > 2.5, "the cinematic stores where the actors end")
	var again: SFCinematic = await _ws.render_scene("user://render_test_2")
	expect(Image.load_from_file(again.frame_path(10)).get_data() == f10.get_data(), "the same scene renders the same pixels")
	var loaded := SFData.load_resource("user://render_test/scene.tres") as SFCinematic
	expect(loaded != null and loaded.frame_paths.size() == 20, "the cinematic resource is written next to the frames")
	expect(not c.transparent and c.has_cameras(), "an opaque render still stores its cameras")
	# Green screen: only the actors, on a transparent background, the backdrop back afterwards.
	_ws.get_renderer().transparent_background = true
	var g: SFCinematic = await _ws.render_scene("user://render_green")
	expect(g != null and g.transparent and g.has_cameras() and g.camera_transforms[0] == c.camera_transforms[0], "a green-screen render stores the same cameras")
	var g0 := Image.load_from_file(g.frame_path(0))
	expect(g0.get_pixel(0, 0).a < 0.01 and g0.get_pixel(g0.get_width() - 1, g0.get_height() - 1).a < 0.01, "the background is transparent")
	var solid: int = 0
	for y in g0.get_height():
		for x in g0.get_width():
			if g0.get_pixel(x, y).a > 0.99:
				solid += 1
	expect(solid > 20 and solid < g0.get_width() * g0.get_height() / 3, "the fighters stay solid (%d px)" % solid)
	expect(_ws._ground.visible and _ws._environment.background_mode == Environment.BG_COLOR, "the stage gets its ground and background back")


func _has_colour_besides(img: Image, back: Color) -> bool:
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var p: Color = img.get_pixel(x, y)
			if absf(p.r - back.r) + absf(p.g - back.g) + absf(p.b - back.b) > 0.25:
				return true
	return false
