extends SceneTree
## Renders a posed glTF (e.g. the approved red idle, project files stickframe-preview/basebody/
## test6_grip_sword/glb/mh_red_idle.glb) through SFPixelView with the camera of the look tools,
## so the result can be compared pixel for pixel with their output (basebody/tools/sheet3.py).
## The glTF faces +Z; nodes named "sword" are the item.
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/compare_pixel_look.gd -- <glb> <out_prefix> <angles,comma> <r,g,b base 0-255>


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(args[0], state) != OK:
		push_error("cannot load %s" % args[0])
		quit(1)
		return
	var scene: Node3D = doc.generate_scene(state)
	for mesh: Node in scene.find_children("*", "MeshInstance3D", true, false):
		if "sword" in (str(mesh.name) + str(mesh.get_parent().name)).to_lower():
			mesh.name = "Weapon"
	var subject := Node3D.new()
	root.add_child(subject)
	# The look tools' model faces +Z; Stickframe characters face +X.
	scene.rotation_degrees = Vector3(0, 90, 0)
	subject.add_child(scene)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.8645
	camera.position = Vector3(0, 1.394, 10)
	camera.far = 50
	root.add_child(camera)
	var rgb: PackedStringArray = args[3].split(",")
	var view := SFPixelView.new()
	view.palette = SFPalette.from_colour(Color8(int(rgb[0]), int(rgb[1]), int(rgb[2])))
	view.resolution = Vector2i(128, 112)
	view.snap_to_pixels = false
	view.follow_camera = camera
	root.add_child(view)
	view.subject = subject
	await process_frame
	await process_frame
	for angle in args[2].split(","):
		subject.rotation_degrees = Vector3(0, float(angle) - 90.0, 0)
		var image: Image = await view.render_image()
		image.save_png("%s_%s.png" % [args[1], angle])
	quit()
