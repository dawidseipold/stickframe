extends SceneTree
## Renders imported legacy clips (#226) in the pixel look, one PNG per v44 frame, framed like the
## v44 frame (same size, same place), for side-by-side checks against the prototype.
## Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/legacy_import/render_compare.gd -- <out_dir> <source> [<source> ...]
## Writes <out_dir>/<source>/p###.png. Pair them with dump.js's c###.png (tools/doc_images).

const DATA: String = "res://tools/legacy_import/v44_red.json"
const CLIPS: String = "res://animations/legacy_import/red"
const CHARACTER: String = "res://addons/stickframe/core/model/presets/red.tres"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var red := load(CHARACTER) as SFCharacter
	var data: Dictionary = SFLegacyImporter.read_file(DATA)
	var importer := SFLegacyImporter.new(red)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 50
	root.add_child(camera)
	var look := SFPixelLook.new()
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = red
	stickman.rebuild_now()
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), red.body)
	var grip := SFGripRig.new(rig, stickman.get_model())
	var view := SFPixelView.new()
	view.look = look
	view.follow_camera = camera
	root.add_child(view)
	view.subject = stickman
	for source: String in args.slice(1):
		var clip: Dictionary = {}
		for c: Dictionary in data["clips"]:
			if c["source"] == source:
				clip = c
		var anim := load(CLIPS.path_join(source + ".tres")) as SFAnimation
		if clip.is_empty() or anim == null:
			printerr("missing ", source)
			continue
		var dir: String = out_dir.path_join(source)
		DirAccess.make_dir_recursive_absolute(dir)
		var frames: Array = clip["frames"]
		var origin: Vector2 = importer.clip_origin(frames)
		var at: PackedInt32Array = SFLegacyImporter._key_frames(frames, anim.authoring_rate)
		var step_x: float = 0.0
		for i in frames.size():
			var f: Dictionary = frames[i]
			var size := Vector2i(int(f.get("W", 128)), int(f.get("H", 64)))
			view.resolution = size
			camera.size = size.y / look.pixels_per_metre
			var centre: Vector3 = importer.to_stage(f, [size.x * 0.5, size.y * 0.5], origin, step_x)
			camera.position = Vector3(centre.x, centre.y, 10)
			var pose: SFPose = SFClipTiming.sample(anim, at[i], true, rig.skeleton)
			rig.apply(pose)
			grip.apply_from(pose)
			await process_frame
			var image: Image = await view.render_image()
			image.save_png("%s/p%03d.png" % [dir, i])
			step_x += float(f.get("step", 0.0))
		print(source, ": ", frames.size(), " frames")
	importer.free_model()
	quit()
