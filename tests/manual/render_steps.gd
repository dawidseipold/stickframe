extends SceneTree
## Renders red taking two steps forward from three keys with both feet down (#102). Top row: feet
## sliding (Slide), bottom row: automatic steps (Auto). Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_steps.gd -- <out_dir>
## Writes <out_dir>/steps_###.png (one per tick).

const SIDE := Vector3(0, 0, 1)
const CELL := Vector2i(200, 112)
const SCALE: int = 3
const BACKGROUND := Color8(38, 30, 44)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else "user://steps"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0.45, 1.1, 10)
	camera.far = 50
	root.add_child(camera)
	var look := SFPixelLook.new()
	camera.size = CELL.y / look.pixels_per_metre
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	stickman.rebuild_now()
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), stickman.character.body)
	var statics := SFPoseStatics.new(rig, null, stickman.get_model(), stickman.character.body)
	var feet_of := func(pose: SFPose) -> Dictionary:
		rig.apply(pose)
		return statics.get_grounded_ankles()
	var clip: SFAnimation = _make_clip(rig)
	var view := SFPixelView.new()
	view.look = look
	view.resolution = CELL
	view.follow_camera = camera
	root.add_child(view)
	view.subject = stickman
	var fx := SFFxView.new()
	fx.settings = SFSmearSettings.new()
	fx.effects_on = false
	root.add_child(fx)
	fx.pixel_view = view
	await process_frame
	await process_frame
	var ticks: int = SFClipTiming.get_length_ticks(clip) + 10
	for tick in ticks:
		var frame: float = minf(SFClipTiming.tick_to_frame(tick, clip.authoring_rate), SFClipTiming.get_length_frames(clip) - 0.001)
		var sheet := Image.create(CELL.x * SCALE, CELL.y * SCALE * 2, false, Image.FORMAT_RGBA8)
		sheet.fill(BACKGROUND)
		for row in 2:
			for key in clip.keys:
				key.step_mode = SFKey.StepMode.SLIDE if row == 0 else SFKey.StepMode.AUTO
			rig.apply(SFClipTiming.sample(clip, frame, false, rig.skeleton, Callable(), -1.0, feet_of))
			fx.record(tick, tick > 0)
			var image: Image = await fx.render_image()
			image.convert(Image.FORMAT_RGBA8)
			var cell := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			cell.fill(BACKGROUND)
			cell.blend_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
			cell.resize(CELL.x * SCALE, CELL.y * SCALE, Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(0, row * CELL.y * SCALE))
		sheet.save_png("%s/steps_%03d.png" % [out_dir, tick])
	print("wrote %d frames to %s" % [ticks, ProjectSettings.globalize_path(out_dir)])
	quit()


## Stance, right foot forward (key at 12), left foot forward (key at 24), hold.
func _make_clip(rig: SFPoseRig) -> SFAnimation:
	var clip := SFAnimation.new()
	clip.authoring_rate = 24
	var stance := func(hips_x: float, front: StringName, front_x: float, back_x: float) -> void:
		rig.reset_all()
		rig.put_on_ground()
		rig.put_feet_flat(0.1)
		rig.move_figure(Vector3(hips_x, -0.08, 0))
		var back: StringName = &"LeftFoot" if front == &"RightFoot" else &"RightFoot"
		for pair in [[front, front_x], [back, back_x]]:
			var p: Vector3 = rig.get_pin_position(pair[0])
			rig.drag_handle(pair[0], Vector3(pair[1], p.y, p.z), SIDE)
	var add := func(frame: int, hold: int) -> void:
		var key := SFKey.new()
		key.frame = frame
		key.hold = hold
		key.pose = rig.capture()
		clip.add_key(key)
	stance.call(0.0, &"RightFoot", 0.1, -0.1)
	add.call(0, 1)
	stance.call(0.3, &"RightFoot", 0.55, 0.1)
	add.call(12, 1)
	stance.call(0.6, &"LeftFoot", 0.85, 0.55)
	add.call(24, 12)
	return clip
