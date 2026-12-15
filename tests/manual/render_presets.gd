extends SceneTree
## Renders the four presets from the side, 3/4 and front into $OUT_DIR (needs a GPU or lavapipe):
##   OUT_DIR=/tmp xvfb-run godot --path . --rendering-driver vulkan --script res://tests/manual/render_presets.gd


func _initialize() -> void:
	var out_dir := OS.get_environment("OUT_DIR")
	var vp := root
	vp.size = Vector2i(1600, 700)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("261e2c")
	env.environment = e
	root.add_child(env)
	var x := 0.0
	var men: Array = []
	for id in ["red", "blue", "purple", "green"]:
		var s := SFStickman.new()
		s.show_eyes = OS.get_environment("SHOW_EYES") == "1"
		root.add_child(s)
		s.character = load("res://addons/stickframe/core/model/presets/%s.tres" % id)
		s.rebuild_now()
		s.position = Vector3(x, 0, 0)
		x += 1.3
		men.append(s)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.6
	root.add_child(cam)
	for view in ["side", "three_quarter", "front"]:
		if view == "side":
			cam.position = Vector3(1.95, 1.0, 6)
			cam.rotation = Vector3.ZERO
		elif view == "front":
			for i in men.size():
				men[i].position = Vector3(0, 0, -1.95 + i * 1.3)
			cam.position = Vector3(8.0, 1.0, 0)
			cam.look_at(Vector3(0, 1.0, 0))
			cam.size = 2.6
		else:
			cam.position = Vector3(1.95 + 4.0, 1.0, 4.5)
			cam.look_at(Vector3(1.95, 1.0, 0))
		cam.make_current()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png(out_dir.path_join("presets_%s.png" % view))
	quit()
