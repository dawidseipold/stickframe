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
## 50, green's claws 0.5 each).
const WEAPON_MASS: Dictionary = {
	"red": {"RightHand": 5.0}, "blue": {"RightHand": 7.0}, "purple": {"RightHand": 50.0},
	"green": {"LeftHand": 0.5, "RightHand": 0.5},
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
## Ball of the foot (where the toes bend) as a share of the way from the heel to the toe tip, and
## its height as a share of the ankle's height.
const BALL_SHARE: float = 0.72
const BALL_HEIGHT_SHARE: float = 0.35
## Half-width (metres) of the band where the skin turns from the foot to the toes.
const TOE_BLEND: float = 0.02
## Half-width (metres) of the band where the skin turns from the forearm to the hand, like an elbow.
const WRIST_BLEND: float = 0.035
## How far from the wrist joint (metres) the open end of the forearm is looked for.
const WRIST_SEARCH: float = 0.1
## Rings of the grown hand: along its straight part, and over its round end.
const HAND_RINGS: int = 4
const HAND_CAP_RINGS: int = 6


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

	# Skin: vertices, triangles and one weight table per vertex (humanoid bone → weight).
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
	var table: Array[Dictionary] = []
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
		table.append(w)
	var mesh_data := {&"verts": verts, &"faces": faces, &"weights": table}
	_drop_stumps(mesh_data)
	for side: String in ["Left", "Right"]:
		var hand: String = side + "Hand"
		_grow_hand(mesh_data, heads[hand], vec(ends["wrist." + side.left(1)]), side)
		var toes: Array = _split_toes(mesh_data, heads[side + "Foot"], vec(ends["foot." + side.left(1)]), side)
		heads[side + "Toes"] = toes[0]
		heads[side + "ToeTip"] = toes[1]
	verts = mesh_data[&"verts"]
	faces = mesh_data[&"faces"]
	table = mesh_data[&"weights"]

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

	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for w: Dictionary in table:
		var pairs: Array = []
		for bone: String in w:
			if w[bone] > 0.0:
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
		&"LeftToeTip": [&"LeftToes", heads["LeftToeTip"] - heads["LeftToes"]],
		&"RightToeTip": [&"RightToes", heads["RightToeTip"] - heads["RightToes"]],
	})
	root.set_meta(&"sole_height", heads["LeftFoot"].y)
	root.set_meta(&"height", float(data["height"]))
	root.set_meta(&"source", "MakeHuman level 2 via the pose sketch exporter (stickframe-preview/pose_editor_v3/%s.json)" % name)
	return root


## Removes the separate stump shells the exporter put over the open forearm ends: a shell whose
## every vertex belongs mostly to a hand bone. The hand is grown from the forearm instead.
static func _drop_stumps(skin: Dictionary) -> void:
	var verts: PackedVector3Array = skin[&"verts"]
	var faces: PackedInt32Array = skin[&"faces"]
	var table: Array[Dictionary] = skin[&"weights"]
	var parent: Array[int] = []  # an Array, not a packed one: the lambda below must share it
	parent.resize(verts.size())
	for i in verts.size():
		parent[i] = i
	var find := func(a: int) -> int:
		while parent[a] != a:
			parent[a] = parent[parent[a]]
			a = parent[a]
		return a
	for f in range(0, faces.size(), 3):
		for k in 2:
			var ra: int = find.call(faces[f + k])
			var rb: int = find.call(faces[f + k + 1])
			if ra != rb:
				parent[ra] = rb
	var hand_only: Dictionary = {}  # shell root → true while every vertex is a hand vertex
	for i in verts.size():
		var r: int = find.call(i)
		var top: String = _top_bone(table[i])
		var is_hand: bool = top == "LeftHand" or top == "RightHand"
		hand_only[r] = hand_only.get(r, true) and is_hand
	var remap := PackedInt32Array()
	remap.resize(verts.size())
	var out_verts := PackedVector3Array()
	var out_table: Array[Dictionary] = []
	for i in verts.size():
		if hand_only[find.call(i)]:
			remap[i] = -1
			continue
		remap[i] = out_verts.size()
		out_verts.append(verts[i])
		out_table.append(table[i])
	var out_faces := PackedInt32Array()
	for f in range(0, faces.size(), 3):
		if remap[faces[f]] < 0 or remap[faces[f + 1]] < 0 or remap[faces[f + 2]] < 0:
			continue
		out_faces.append_array([remap[faces[f]], remap[faces[f + 1]], remap[faces[f + 2]]])
	skin[&"verts"] = out_verts
	skin[&"faces"] = out_faces
	skin[&"weights"] = out_table


static func _top_bone(w: Dictionary) -> String:
	var best: String = ""
	for bone: String in w:
		if best.is_empty() or w[bone] > w[best]:
			best = bone
	return best


## Closes the open end of the forearm with a round stump hand of the forearm's own width, made of
## rings that continue the forearm's skin, so arm and hand are one surface. The skin turns from the
## forearm to the hand over [constant WRIST_BLEND] on both sides of the wrist, like an elbow, so the
## hand bends at the wrist without leaving the arm's outline.
static func _grow_hand(skin: Dictionary, wrist: Vector3, tip: Vector3, side: String) -> void:
	var verts: PackedVector3Array = skin[&"verts"]
	var faces: PackedInt32Array = skin[&"faces"]
	var table: Array[Dictionary] = skin[&"weights"]
	var hand: String = side + "Hand"
	var lower: String = side + "LowerArm"
	var axis: Vector3 = (tip - wrist).normalized()
	var length: float = (tip - wrist).dot(axis)
	# Open edges (used by one triangle) near the wrist: the forearm's end loop.
	var uses: Dictionary = {}
	for f in range(0, faces.size(), 3):
		for k in 3:
			var a: int = faces[f + k]
			var b: int = faces[f + (k + 1) % 3]
			var key := Vector2i(mini(a, b), maxi(a, b))
			uses[key] = uses.get(key, 0) + 1
	var next: Dictionary = {}  # loop vertex → its neighbours along the open edges
	for key: Vector2i in uses:
		if uses[key] == 1 and verts[key.x].distance_to(wrist) < WRIST_SEARCH and verts[key.y].distance_to(wrist) < WRIST_SEARCH:
			next[key.x] = next.get(key.x, []) + [key.y]
			next[key.y] = next.get(key.y, []) + [key.x]
	if next.size() < 3:
		printerr("no open forearm end near the ", side, " wrist; hand left as it is")
		return
	# Walk the loop along its edges.
	var loop: Array = [next.keys()[0]]
	var came: int = -1
	while loop.size() < next.size():
		var here: int = loop[loop.size() - 1]
		var step: int = -1
		for v: int in next[here]:
			if v != came and not loop.has(v):
				step = v
				break
		if step < 0:
			break
		came = here
		loop.append(step)
	if loop.size() != next.size():
		printerr("the open end of the ", side, " forearm is not one simple loop; hand left as it is")
		return
	var n: int = loop.size()
	var ts := PackedFloat32Array()
	var dirs := PackedVector3Array()
	var radii := PackedFloat32Array()
	var mean_r: float = 0.0
	var far_t: float = -INF
	for i in loop:
		var d: Vector3 = verts[i] - wrist
		var t: float = d.dot(axis)
		var radial: Vector3 = d - axis * t
		ts.append(t)
		dirs.append(radial.normalized())
		radii.append(radial.length())
		mean_r += radial.length() / n
		far_t = maxf(far_t, t)
	var cap: float = clampf(mean_r, 0.01, maxf(length - far_t, 0.01))
	var cap_t: float = length - cap
	var prev: Array = loop.duplicate()
	var centre_of := func(t: float) -> Vector3: return wrist + axis * t
	for k in range(1, HAND_RINGS + HAND_CAP_RINGS):
		var ring: Array = []
		for j in n:
			var p: Vector3
			if k <= HAND_RINGS:
				var s: float = float(k) / HAND_RINGS
				p = centre_of.call(lerpf(ts[j], cap_t, s)) + dirs[j] * lerpf(radii[j], mean_r, s)
			else:
				var angle: float = float(k - HAND_RINGS) / HAND_CAP_RINGS * PI * 0.5
				p = centre_of.call(cap_t + cap * sin(angle)) + dirs[j] * mean_r * cos(angle)
			ring.append(verts.size())
			verts.append(p)
			table.append({hand: 1.0})
		_bridge(verts, faces, prev, ring, wrist, axis)
		prev = ring
	var apex: int = verts.size()
	verts.append(centre_of.call(length))
	table.append({hand: 1.0})
	for j in n:
		_add_outward(verts, faces, prev[j], prev[(j + 1) % n], apex, wrist, axis)
	# Forearm → hand over the wrist band, for the forearm's skin and the new rings alike.
	for i in verts.size():
		var w: Dictionary = table[i]
		var arm: float = w.get(lower, 0.0) + w.get(hand, 0.0)
		if arm <= 0.0:
			continue
		var h: float = smoothstep(-WRIST_BLEND, WRIST_BLEND, (verts[i] - wrist).dot(axis))
		w[hand] = arm * h
		w[lower] = arm * (1.0 - h)
	skin[&"verts"] = verts
	skin[&"faces"] = faces
	skin[&"weights"] = table


## Triangles between two rings of the same size, facing away from the axis.
static func _bridge(verts: PackedVector3Array, faces: PackedInt32Array, a: Array, b: Array, origin: Vector3, axis: Vector3) -> void:
	var n: int = a.size()
	for j in n:
		var j2: int = (j + 1) % n
		_add_outward(verts, faces, a[j], a[j2], b[j2], origin, axis)
		_add_outward(verts, faces, a[j], b[j2], b[j], origin, axis)


## One triangle, wound so its front faces away from the axis (three.js winding, flipped later).
static func _add_outward(verts: PackedVector3Array, faces: PackedInt32Array, a: int, b: int, c: int, origin: Vector3, axis: Vector3) -> void:
	var centre: Vector3 = (verts[a] + verts[b] + verts[c]) / 3.0
	var t: float = (centre - origin).dot(axis)
	var out: Vector3 = centre - (origin + axis * t)
	if out.length() < 1e-6:
		out = axis
	var normal: Vector3 = (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if normal.dot(out) >= 0.0:
		faces.append_array([a, b, c])
	else:
		faces.append_array([a, c, b])


## Gives the foot a toe joint at the ball (#67): the skin in front of the ball goes to the Toes bone,
## blended over [constant TOE_BLEND]. Returns [ball joint, toe tip] in plugin space.
static func _split_toes(skin: Dictionary, ankle: Vector3, end: Vector3, side: String) -> Array:
	var verts: PackedVector3Array = skin[&"verts"]
	var table: Array[Dictionary] = skin[&"weights"]
	var foot: String = side + "Foot"
	var toes: String = side + "Toes"
	var forward := Vector3(end.x - ankle.x, 0.0, end.z - ankle.z).normalized()
	var heel_s: float = INF
	var tip_s: float = -INF
	for i in verts.size():
		if table[i].get(foot, 0.0) > 0.5:
			var s: float = (verts[i] - ankle).dot(forward)
			heel_s = minf(heel_s, s)
			tip_s = maxf(tip_s, s)
	var ball_s: float = lerpf(heel_s, tip_s, BALL_SHARE)
	var flat := Vector3(ankle.x, 0.0, ankle.z)
	var ball: Vector3 = flat + forward * ball_s + Vector3(0, ankle.y * BALL_HEIGHT_SHARE, 0)
	var toe_tip: Vector3 = flat + forward * tip_s + Vector3(0, end.y, 0)
	for i in verts.size():
		var w: Dictionary = table[i]
		var f: float = w.get(foot, 0.0) + w.get(toes, 0.0)
		if f <= 0.0:
			continue
		var h: float = smoothstep(ball_s - TOE_BLEND, ball_s + TOE_BLEND, (verts[i] - ankle).dot(forward))
		w[toes] = f * h
		w[foot] = f * (1.0 - h)
	return [ball, toe_tip]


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
