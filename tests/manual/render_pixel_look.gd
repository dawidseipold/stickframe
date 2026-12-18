extends SceneTree
## Renders the four presets in the pixel look (#23) from eight angles, in the guard stance of
## render_pose_workspace.gd, as one sheet (art pixels scaled up 4× with nearest filtering).
## Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_pixel_look.gd -- <out.png> [negative]

const SIDE := Vector3(0, 0, 1)
const IDS: PackedStringArray = ["red", "blue", "purple", "green"]
const ANGLES: PackedFloat32Array = [0, 45, 90, 135, 180, 225, 270, 315]
const CELL := Vector2i(80, 100)
const SCALE: int = 4
const BACKGROUND := Color8(38, 30, 44)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else "user://pixel_look.png"
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0, 1.2, 10)
	camera.far = 50
	root.add_child(camera)
	var look := SFPixelLook.new()
	camera.size = CELL.y / look.pixels_per_metre
	var sheet := Image.create(CELL.x * ANGLES.size() * SCALE, CELL.y * IDS.size() * SCALE, false, Image.FORMAT_RGBA8)
	sheet.fill(BACKGROUND)
	for row in IDS.size():
		var stickman := SFStickman.new()
		root.add_child(stickman)
		stickman.character = load("res://addons/stickframe/core/model/presets/%s.tres" % IDS[row]) as SFCharacter
		stickman.rebuild_now()
		_pose(stickman)
		var view := SFPixelView.new()
		view.look = look
		view.resolution = CELL
		view.follow_camera = camera
		view.negative = args.size() > 1 and args[1] == "negative"
		root.add_child(view)
		view.subject = stickman
		await process_frame
		await process_frame
		for col in ANGLES.size():
			stickman.rotation_degrees = Vector3(0, ANGLES[col], 0)
			var image: Image = await view.render_image()
			image.convert(Image.FORMAT_RGBA8)
			var cell := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			cell.fill(BACKGROUND)
			cell.blend_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
			cell.resize(CELL.x * SCALE, CELL.y * SCALE, Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(col * CELL.x * SCALE, row * CELL.y * SCALE))
		view.free()
		stickman.free()
	sheet.save_png(out)
	print("wrote ", ProjectSettings.globalize_path(out))
	quit()


## Guard stance: front foot forward, hips down with both feet pinned, torso leaning in.
func _pose(stickman: SFStickman) -> void:
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), stickman.character.body)
	rig.drag_handle(&"RightLowerLeg", rig.get_handle_position(&"RightUpperLeg") + Vector3(0.25, -0.35, 0), SIDE)
	rig.drag_handle(&"LeftLowerLeg", rig.get_handle_position(&"LeftUpperLeg") + Vector3(-0.15, -0.4, 0), SIDE)
	rig.put_on_ground()
	rig.pin(&"LeftFoot")
	rig.pin(&"RightFoot")
	rig.drag_handle(&"Hips", rig.get_handle_position(&"Hips") + Vector3(0.0, -0.12, 0), SIDE)
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(0.12, 0, 0), SIDE)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.2, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.05, 0.25, 0), SIDE)
	rig.drag_handle(&"LeftLowerArm", rig.get_handle_position(&"LeftUpperArm") + Vector3(0.15, -0.25, 0), SIDE)
	rig.drag_handle(&"LeftHand", rig.get_handle_position(&"LeftLowerArm") + Vector3(0.25, 0.05, 0), SIDE)
