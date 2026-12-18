extends SceneTree
## Plays a MuJoCo prototype simulation on the character's MakeHuman body and renders every frame in
## the pixel look (SFPixelView), so physics previews show the real body instead of the old
## stick renderer. Driven by mh_render.py, which writes the job file:
##   {"character": "red", "out": "<dir>", "cell": [w, h], "camera": [x, y],
##    "view": "side" | "front", "body0": {body: [x, y, z, qw, qx, qy, qz]}, "frames": [{"B": {body: [...]}}, ...]}
## (MuJoCo frame: x forward, y his left, z up.)
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/physics_proto/mh_render.gd -- <job.json>

## MuJoCo body -> the bone it carries. Bones not listed follow their parent rigidly.
const BONES := {
	"pelvis": &"Hips", "abdomen": &"Spine", "chest": &"UpperChest", "head": &"Neck",
	"uarm_l": &"LeftUpperArm", "farm_l": &"LeftLowerArm", "hand_l": &"LeftHand",
	"uarm_r": &"RightUpperArm", "farm_r": &"RightLowerArm", "hand_r": &"RightHand",
	"thigh_l": &"LeftUpperLeg", "shin_l": &"LeftLowerLeg", "foot_l": &"LeftFoot",
	"thigh_r": &"RightUpperLeg", "shin_r": &"RightLowerLeg", "foot_r": &"RightFoot",
}
## MuJoCo (x forward, y left, z up) -> Godot body frame (x forward, y up, z his right).
const C := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))


func _initialize() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var cell := Vector2i(int(job.cell[0]), int(job.cell[1]))
	var look := SFPixelLook.new()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(float(job.camera[0]), float(job.camera[1]), 10)
	if job.get("view", "side") == "front":  # facing him: camera in front (+x), looking back along -x
		camera.position = Vector3(10, float(job.camera[1]), float(job.camera[0]))
		camera.rotation_degrees = Vector3(0, 90, 0)
	camera.far = 50
	camera.size = cell.y / look.pixels_per_metre
	root.add_child(camera)
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = load("res://addons/stickframe/core/model/presets/%s.tres" % job.character) as SFCharacter
	stickman.rebuild_now()
	var sk: Skeleton3D = stickman.get_skeleton()
	var view := SFPixelView.new()
	view.look = look
	view.resolution = cell
	view.follow_camera = camera
	root.add_child(view)
	view.subject = stickman
	await process_frame
	await process_frame
	var rest := {}
	for i in sk.get_bone_count():
		rest[i] = sk.get_bone_global_rest(i)
	var mapped := {}
	for body: String in BONES:
		var b: int = sk.find_bone(BONES[body])
		if b >= 0:
			mapped[b] = body
	var order := _order(sk)
	var body0: Dictionary = job.body0
	var frames: Array = job.frames
	for n in frames.size():
		var B: Dictionary = frames[n].B
		var g := {}
		for i: int in order:
			var p: int = sk.get_bone_parent(i)
			if mapped.has(i):
				var now: Transform3D = _godot(B[mapped[i]])
				var then: Transform3D = _godot(body0[mapped[i]])
				g[i] = now * then.affine_inverse() * (rest[i] as Transform3D)
			elif p >= 0:
				g[i] = (g[p] as Transform3D) * (rest[p] as Transform3D).affine_inverse() * (rest[i] as Transform3D)
			else:
				g[i] = rest[i]
			var local: Transform3D = g[i] if p < 0 else (g[p] as Transform3D).affine_inverse() * (g[i] as Transform3D)
			sk.set_bone_pose_position(i, local.origin)
			sk.set_bone_pose_rotation(i, local.basis.get_rotation_quaternion())
		await process_frame
		var image: Image = await view.render_image()
		image.convert(Image.FORMAT_RGBA8)
		image.save_png("%s/f%04d.png" % [job.out, n])
	print("rendered ", frames.size(), " frames")
	quit()


## A MuJoCo body pose [x, y, z, qw, qx, qy, qz] as a Godot transform in the skeleton's space.
func _godot(v: Array) -> Transform3D:
	var q := Quaternion(float(v[4]), float(v[5]), float(v[6]), float(v[3]))
	var r := C * Basis(q) * C.transposed()
	return Transform3D(r, C * Vector3(float(v[0]), float(v[1]), float(v[2])))


## Bones with every parent before its children.
func _order(sk: Skeleton3D) -> Array:
	var out: Array = []
	var seen := {}
	for i in sk.get_bone_count():
		_visit(sk, i, seen, out)
	return out


func _visit(sk: Skeleton3D, i: int, seen: Dictionary, out: Array) -> void:
	if seen.has(i):
		return
	var p: int = sk.get_bone_parent(i)
	if p >= 0:
		_visit(sk, p, seen, out)
	seen[i] = true
	out.append(i)
