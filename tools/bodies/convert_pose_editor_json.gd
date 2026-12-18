extends SceneTree
## Converts the MakeHuman level-2 characters exported for the browser pose sketch (one JSON per
## character: skinned mesh, 19 MakeHuman bones, weapon, grips, end points) into Godot scenes the
## plugin can pose: a Skeleton3D with SkeletonProfileHumanoid names, rests without rotation, the
## fighter facing +X with its right side on +Z (docs/ARCHITECTURE.md).
##
## The spine gets three segments (Spine, Chest, UpperChest) instead of the two in the JSON, so the
## torso can bend and twist naturally (#20): the weights of the upper MakeHuman spine bone are
## split by height between Chest and UpperChest.
##
## Run (writes addons/stickframe/core/model/bodies/<name>.scn):
##   godot --headless --path . --script res://tools/bodies/convert_pose_editor_json.gd -- <json dir> [names]
## The JSON files live in the project files (stickframe-preview/pose_editor_v3/); they are made by
## the Python tools of the base body thread (#66), outside this repository.

const OUT_DIR: String = "res://addons/stickframe/core/model/bodies"
const NAMES: PackedStringArray = ["red", "blue", "purple", "green"]
## Which weapon variant to attach when a character has several (green: A = one wide fin).
const VARIANT: Dictionary = {"green": "A"}
const WEAPON_COLOUR: Color = Color(0.35, 0.36, 0.4)
## Weapon mass per hand in kg (Dawid 2026-12-18: red's sword 5, blue's spear 6-8, purple's hammer
## 50). Green's claws are not decided yet: 1.5 kg each is a placeholder.
const WEAPON_MASS: Dictionary = {
	"red": {"RightHand": 5.0}, "blue": {"RightHand": 7.0}, "purple": {"RightHand": 50.0},
	"green": {"LeftHand": 1.5, "RightHand": 1.5},
}

## MakeHuman bone (JSON) → humanoid bone. spine02 is split into Chest + UpperChest.
const MAP: Dictionary = {
	"root": "Hips", "spine04": "Spine", "spine02": "Chest", "neck01": "Neck", "head": "Head",
	"clavicle.L": "LeftShoulder", "upperarm01.L": "LeftUpperArm", "lowerarm01.L": "LeftLowerArm", "wrist.L": "LeftHand",
	"upperleg01.L": "LeftUpperLeg", "lowerleg01.L": "LeftLowerLeg", "foot.L": "LeftFoot",
	"clavicle.R": "RightShoulder", "upperarm01.R": "RightUpperArm", "lowerarm01.R": "RightLowerArm", "wrist.R": "RightHand",
	"upperleg01.R": "RightUpperLeg", "lowerleg01.R": "RightLowerLeg", "foot.R": "RightFoot",
}
## Order of the humanoid bones (parents first) and their parents.
const BONES: Array = [
	["Root", ""], ["Hips", "Root"], ["Spine", "Hips"], ["Chest", "Spine"], ["UpperChest", "Chest"],
	["Neck", "UpperChest"], ["Head", "Neck"],
	["LeftShoulder", "UpperChest"], ["LeftUpperArm", "LeftShoulder"], ["LeftLowerArm", "LeftUpperArm"], ["LeftHand", "LeftLowerArm"],
	["RightShoulder", "UpperChest"], ["RightUpperArm", "RightShoulder"], ["RightLowerArm", "RightUpperArm"], ["RightHand", "RightLowerArm"],
	["LeftUpperLeg", "Hips"], ["LeftLowerLeg", "LeftUpperLeg"], ["LeftFoot", "LeftLowerLeg"], ["LeftToes", "LeftFoot"],
	["RightUpperLeg", "Hips"], ["RightLowerLeg", "RightUpperLeg"], ["RightFoot", "RightLowerLeg"], ["RightToes", "RightFoot"],
]
## Where UpperChest starts, as a share from the Chest joint to the neck.
const UPPER_CHEST_SHARE: float = 0.5


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <json dir> [red,blue,...]")
		quit(1)
		return
	var names: PackedStringArray = args[1].split(",") if args.size() > 1 else NAMES
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var failed: bool = false
	for name in names:
		var path: String = args[0].path_join(name + ".json")
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			printerr("cannot read ", path)
			failed = true
			continue
		var scene: Node3D = build_body(data, name)
		var packed := PackedScene.new()
		packed.pack(scene)
		var out: String = OUT_DIR.path_join(name + ".scn")
		var err: Error = ResourceSaver.save(packed, out, ResourceSaver.FLAG_COMPRESS)
		print("%s -> %s (%s)" % [path, out, error_string(err)])
		failed = failed or err != OK
		scene.free()
	quit(1 if failed else 0)


## MakeHuman / three.js space (faces +Z, left on +X) → plugin space (faces +X, right on +Z).
static func to_plugin(v: Vector3) -> Vector3:
	return Vector3(v.z, v.y, -v.x)


static func vec(a: Array) -> Vector3:
	return to_plugin(Vector3(a[0], a[1], a[2]))


func build_body(data: Dictionary, name: String) -> Node3D:
	# Joint positions.
	var heads: Dictionary = {}
	for b: Dictionary in data["bones"]:
		heads[MAP[b["n"]]] = vec(b["h"])
	var neck: Vector3 = heads["Neck"]
	var chest: Vector3 = heads["Chest"]
	heads["UpperChest"] = chest.lerp(neck, UPPER_CHEST_SHARE)
	heads["Root"] = Vector3(heads["Hips"].x, 0.0, heads["Hips"].z)
	var ends: Dictionary = data["ends"]
	heads["LeftToes"] = vec(ends["foot.L"])
	heads["RightToes"] = vec(ends["foot.R"])

	var root := Node3D.new()
	root.name = "Stickman"
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton"
	root.add_child(skeleton)
	for entry: Array in BONES:
		var idx: int = skeleton.add_bone(entry[0])
		var parent: int = skeleton.find_bone(entry[1]) if not String(entry[1]).is_empty() else -1
		skeleton.set_bone_parent(idx, parent)
		var local: Vector3 = heads[entry[0]] - (heads[entry[1]] if parent >= 0 else Vector3.ZERO)
		skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, local))
	skeleton.reset_bone_poses()

	# Skinned body.
	var json_bones: Array = data["bones"]
	var count: int = int(data["n"])
	var pos: PackedFloat32Array = Marshalls.base64_to_raw(data["pos"]).to_float32_array()
	var faces: PackedInt32Array = Marshalls.base64_to_raw(data["faces"]).to_int32_array()
	var si: PackedByteArray = Marshalls.base64_to_raw(data["si"])
	var sw: PackedFloat32Array = Marshalls.base64_to_raw(data["sw"]).to_float32_array()
	var verts := PackedVector3Array()
	verts.resize(count)
	for i in count:
		verts[i] = to_plugin(Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]))
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var chest_y: float = chest.y
	var upper_y: float = heads["UpperChest"].y
	for i in count:
		var w: Dictionary = {}
		for k in 4:
			var weight: float = sw[i * 4 + k]
			if weight <= 0.0:
				continue
			var bone: String = MAP[json_bones[si[i * 4 + k]]["n"]]
			if bone == "Chest":
				var up: float = clampf((verts[i].y - chest_y) / maxf(upper_y - chest_y, 1e-4), 0.0, 1.0)
				w["UpperChest"] = w.get("UpperChest", 0.0) + weight * up
				weight *= 1.0 - up
			w[bone] = w.get(bone, 0.0) + weight
		var pairs: Array = []
		for bone: String in w:
			pairs.append([w[bone], skeleton.find_bone(bone)])
		pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		pairs.resize(4)
		var total: float = 0.0
		for p in pairs:
			total += p[0] if p != null else 0.0
		for p in pairs:
			bones.append(p[1] if p != null else 0)
			weights.append(p[0] / total if p != null and total > 0.0 else 0.0)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _mesh(verts, _flip_winding(faces), bones, weights)
	var skin := Skin.new()
	for i in skeleton.get_bone_count():
		skin.add_named_bind(skeleton.get_bone_name(i), skeleton.get_bone_global_rest(i).affine_inverse())
	body.skin = skin
	skeleton.add_child(body)
	body.skeleton = NodePath("..")

	# Weapons: hand bone → "Grip" frame at the fist centre (rotatable, #10) → "Weapon" mesh, which
	# slides along its handle axis inside the grip zone. Green's claws have no zone: fixed.
	var weapons: Dictionary = data["weapons"]
	var grips_json: Dictionary = data["grips"]
	var grips: Dictionary = {}
	var variant: String = VARIANT.get(name, "main")
	if weapons.has(variant):
		for side: String in weapons[variant]:
			var hand: String = "LeftHand" if side == "L" else "RightHand"
			var part: Dictionary = weapons[variant][side]
			var g: Dictionary = grips_json.get(side, {})
			var centre: Vector3 = vec(g["p"]) if g.has("p") else heads[hand]
			var wp: PackedFloat32Array = Marshalls.base64_to_raw(part["pos"]).to_float32_array()
			var wf: PackedInt32Array = Marshalls.base64_to_raw(part["faces"]).to_int32_array()
			var wv := PackedVector3Array()
			for i in wp.size() / 3:
				wv.append(to_plugin(Vector3(wp[i * 3], wp[i * 3 + 1], wp[i * 3 + 2])) - centre)
			var attach := BoneAttachment3D.new()
			attach.name = hand
			attach.bone_name = hand
			skeleton.add_child(attach)
			var grip := Node3D.new()
			grip.name = "Grip"
			grip.position = centre - heads[hand]
			attach.add_child(grip)
			var weapon := MeshInstance3D.new()
			weapon.name = "Weapon"
			weapon.mesh = _mesh(wv, _flip_winding(wf), PackedInt32Array(), PackedFloat32Array())
			var mat := StandardMaterial3D.new()
			mat.albedo_color = WEAPON_COLOUR
			weapon.material_override = mat
			grip.add_child(weapon)
			weapon.owner = root
			grip.owner = root
			attach.owner = root
			if g.has("zone"):
				var zone: Array = g["zone"]
				grips[StringName(hand)] = {
					&"axis": vec(g["axis"]).normalized(),
					&"zone": Vector2(zone[0], zone[1]),
					&"support": float(g.get("two", 0.0)),
					&"radius": float(g.get("hr", 0.0)),
				}
	root.set_meta(&"grips", grips)
	var masses: Dictionary = {}
	for hand: String in WEAPON_MASS.get(name, {}):
		masses[StringName(hand)] = WEAPON_MASS[name][hand]
	root.set_meta(&"weapon_mass", masses)
	# Fist centre of each hand in its bone's frame: where a hand holds a handle.
	var fists: Dictionary = {}
	for side: String in grips_json:
		var hand: StringName = &"LeftHand" if side == "L" else &"RightHand"
		fists[hand] = vec(grips_json[side]["p"]) - heads[hand]
	root.set_meta(&"fists", fists)
	skeleton.owner = root
	body.owner = root

	# Handles for the pose rig: stump ends, top of the head, sole height.
	root.set_meta(&"pose_tips", {
		&"LeftHandTip": [&"LeftHand", vec(ends["wrist.L"]) - heads["LeftHand"]],
		&"RightHandTip": [&"RightHand", vec(ends["wrist.R"]) - heads["RightHand"]],
		&"HeadTop": [&"Head", vec(ends["head"]) - heads["Head"]],
	})
	root.set_meta(&"sole_height", heads["LeftFoot"].y)
	root.set_meta(&"height", float(data["height"]))
	root.set_meta(&"source", "MakeHuman level 2 via the pose sketch exporter (stickframe-preview/pose_editor_v3/%s.json)" % name)
	return root


## The axis change (x, z) → (z, -x) is a rotation, so winding stays; three.js and Godot differ in
## front-face convention (counter-clockwise vs clockwise), so triangles are flipped.
static func _flip_winding(faces: PackedInt32Array) -> PackedInt32Array:
	var out := faces.duplicate()
	for i in range(0, out.size(), 3):
		var t: int = out[i + 1]
		out[i + 1] = out[i + 2]
		out[i + 2] = t
	return out


static func _mesh(verts: PackedVector3Array, faces: PackedInt32Array, bones: PackedInt32Array, weights: PackedFloat32Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, faces.size(), 3):
		var a: Vector3 = verts[faces[i]]
		var n: Vector3 = (verts[faces[i + 2]] - a).cross(verts[faces[i + 1]] - a)
		for k in 3:
			normals[faces[i + k]] += n
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 0.0 else Vector3.UP
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	if not bones.is_empty():
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
