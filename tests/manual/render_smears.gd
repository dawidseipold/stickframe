extends SceneTree
## Renders red swinging his sword with the motion smears (#32): body smear and weapon trail, once
## per tick, in the pixel look. Each row of a frame: without effects, wind trail, fire trail.
## Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_smears.gd -- <out_dir>
## Writes <out_dir>/smear_###.png (one per tick); turn them into a GIF with any tool.

const SIDE := Vector3(0, 0, 1)
const CELL := Vector2i(160, 112)
const SCALE: int = 3
const BACKGROUND := Color8(38, 30, 44)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else "user://smears"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0.3, 1.25, 10)
	camera.far = 50
	root.add_child(camera)
	var look := SFPixelLook.new()
	camera.size = CELL.y / look.pixels_per_metre

	var stickman := SFStickman.new()
	root.add_child(stickman)
	var red := (load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter).duplicate() as SFCharacter
	red.right_hand = load("res://addons/stickframe/core/model/weapons/red_slab_sword.tres") as SFWeapon
	stickman.character = red
	stickman.rebuild_now()
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), stickman.character.body)
	var clip := _make_clip(rig)

	var view := SFPixelView.new()
	view.look = look
	view.resolution = CELL
	view.follow_camera = camera
	root.add_child(view)
	view.subject = stickman
	var styles: Array = [null, SFTrailStyle.make_wind(), SFTrailStyle.make_fire()]
	var fxs: Array[SFFxView] = []
	for style in styles:
		var fx := SFFxView.new()
		fx.settings = SFSmearSettings.new()
		fx.settings.trail_style = style if style != null else SFTrailStyle.make_wind()
		fx.effects_on = style != null
		fx.fx_layer = 17 + fxs.size()
		root.add_child(fx)
		fx.pixel_view = view
		fxs.append(fx)
	await process_frame
	await process_frame

	var ticks: int = SFClipTiming.get_length_ticks(clip) + 10
	for tick in ticks:
		var frame: float = SFClipTiming.tick_to_frame(tick, clip.authoring_rate)
		var pose: SFPose = SFClipTiming.sample(clip, minf(frame, SFClipTiming.get_length_frames(clip) - 0.001), true, rig.skeleton)
		rig.apply(pose)
		var sheet := Image.create(CELL.x * SCALE, CELL.y * SCALE * fxs.size(), false, Image.FORMAT_RGBA8)
		sheet.fill(BACKGROUND)
		for row in fxs.size():
			fxs[row].record(tick, tick > 0)
			var image: Image = await fxs[row].render_image()
			image.convert(Image.FORMAT_RGBA8)
			var cell := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			cell.fill(BACKGROUND)
			cell.blend_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
			cell.resize(CELL.x * SCALE, CELL.y * SCALE, Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(0, row * CELL.y * SCALE))
		var path := "%s/smear_%03d.png" % [out_dir, tick]
		sheet.save_png(path)
	print("wrote %d frames to %s" % [ticks, ProjectSettings.globalize_path(out_dir)])
	quit()


## Guard → wind-up (sword over the shoulder) → lunge and strike on ones → follow-through → recover.
func _make_clip(rig: SFPoseRig) -> SFAnimation:
	var clip := SFAnimation.new()
	clip.authoring_rate = 24
	var guard := func(forward: float) -> void:
		rig.reset_all()
		rig.drag_handle(&"RightLowerLeg", rig.get_handle_position(&"RightUpperLeg") + Vector3(0.25, -0.35, 0), SIDE)
		rig.drag_handle(&"LeftLowerLeg", rig.get_handle_position(&"LeftUpperLeg") + Vector3(-0.15, -0.4, 0), SIDE)
		rig.put_on_ground()
		rig.put_feet_flat(0.1)
		rig.drag_handle(&"Hips", rig.get_handle_position(&"Hips") + Vector3(0.0, -0.1, 0), SIDE)
		if forward != 0.0:
			rig.move_figure(Vector3(forward, 0, 0))
	var add := func(frame: int, hold: int) -> void:
		var key := SFKey.new()
		key.frame = frame
		key.hold = hold
		key.pose = rig.capture()
		clip.add_key(key)
	# 0: guard, sword up.
	guard.call(0.0)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.2, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.05, 0.25, 0), SIDE)
	add.call(0, 2)
	# 8: wind-up, leaning back, sword over the shoulder.
	guard.call(-0.08)
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(-0.1, 0, 0), SIDE)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(-0.15, 0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(-0.05, 0.25, 0), SIDE)
	add.call(8, 2)
	# 11: strike, lunging forward, arm and sword forward.
	guard.call(0.45)
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(0.18, -0.05, 0), SIDE)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.3, 0.0, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.3, -0.02, 0), SIDE)
	add.call(11, 1)
	# 12: follow-through, sword down in front.
	guard.call(0.55)
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(0.2, -0.08, 0), SIDE)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.22, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.1, -0.28, 0), SIDE)
	add.call(12, 2)
	# 18: recover.
	guard.call(0.5)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.2, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.2, 0.1, 0), SIDE)
	add.call(18, 6)
	return clip
