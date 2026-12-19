extends SceneTree
## Close-ups of the wrist and the ball of the foot bending on a ready-made body, to check the hand
## stays one piece with the forearm and the toes bend at the ball. Needs a GPU (or lavapipe):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_body_joints.gd -- [red] [prefix]
## Writes user://<prefix>_wrist.png and user://<prefix>_toes.png (one picture per bend angle).

const ANGLES: Array[float] = [0.0, 45.0, 80.0, -60.0]
const SIZE := Vector2i(320, 320)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var id: String = args[0] if args.size() > 0 else "red"
	var prefix: String = args[1] if args.size() > 1 else "joints_" + id
	DisplayServer.window_set_size(Vector2i(SIZE.x * ANGLES.size(), SIZE.y * 2))
	var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
	var shots: Array[Image] = []
	for part in ["wrist", "toes"]:
		for angle in ANGLES:
			shots.append(await _shot(c, part, angle))
	var sheet := Image.create(SIZE.x * ANGLES.size(), SIZE.y * 2, false, Image.FORMAT_RGBA8)
	for i in shots.size():
		shots[i].convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, SIZE), Vector2i((i % ANGLES.size()) * SIZE.x, (i / ANGLES.size()) * SIZE.y))
	var path: String = "user://%s.png" % prefix
	sheet.save_png(path)
	print("wrote ", ProjectSettings.globalize_path(path))
	quit()


func _shot(c: SFCharacter, part: String, angle: float) -> Image:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.17, 0.2)
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	vp.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	vp.add_child(light)
	var model := c.model.instantiate() as Node3D
	vp.add_child(model)
	var skeleton := model.get_node("Skeleton") as Skeleton3D
	for n in skeleton.get_children():
		if n is BoneAttachment3D:
			n.visible = false
	var rig: SFPoseRig = SFPoseRig.for_model(model, c.body)
	var bone: StringName = &"RightHand" if part == "wrist" else &"RightToes"
	# Wrist: bend the hand forward/back about the side axis; toes: curl up/down at the ball.
	rig.rotate_bone(bone, Vector3(0, 0, 1), deg_to_rad(angle))
	var focus: Vector3 = rig.get_bone_transform(bone).origin
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(OS.get_environment("SF_CAM_SIZE")) if OS.has_environment("SF_CAM_SIZE") else 0.32
	vp.add_child(cam)
	cam.look_at_from_position(focus + Vector3(0, 0, 1.0), focus)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	return img
