extends SceneTree
## Measures the characters' MakeHuman bodies (core/model/bodies) for the MuJoCo prototype: joint
## positions, segment radii and volumes from the skinned mesh, the weapon, in the MuJoCo frame
## (x forward, y his left, z up; metres). Writes tools/physics_proto/bodies/<id>.json.
##   godot --headless --path . --script res://tools/physics_proto/export_bodies.gd

const IDS: PackedStringArray = ["red", "blue", "purple", "green"]


static func mj(v: Vector3) -> Array:
	return [v.x, -v.z, v.y]


func _initialize() -> void:
	for id in IDS:
		var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
		var model: Node3D = c.model.instantiate() as Node3D
		var out := _measure(model, c)
		var f := FileAccess.open("res://tools/physics_proto/bodies/%s.json" % id, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, " ", false))
		f.close()
		print(id, " mass ", out.mass, " volume ", out.volume)
		model.free()
	quit()


func _measure(model: Node3D, c: SFCharacter) -> Dictionary:
	var sk: Skeleton3D = model.get_node("Skeleton") as Skeleton3D
	var joints := {}
	for i in sk.get_bone_count():
		joints[sk.get_bone_name(i)] = mj(sk.get_bone_global_rest(i).origin)
	var tips: Dictionary = model.get_meta(&"pose_tips", {})
	for k in tips:
		var t: Array = tips[k]
		var b: int = sk.find_bone(t[0])
		joints[k] = mj(sk.get_bone_global_rest(b) * (t[1] as Vector3))
	# skinned body mesh: every triangle belongs to the bone with the largest summed weight
	var mi: MeshInstance3D = sk.get_node("Body") as MeshInstance3D
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bones.size() / verts.size()
	var skin: Skin = mi.skin
	var bind_bone := PackedInt32Array()
	for i in skin.get_bind_count():
		var n: StringName = skin.get_bind_name(i)
		bind_bone.append(sk.find_bone(n) if n != &"" else skin.get_bind_bone(i))
	var owner := PackedInt32Array()
	owner.resize(verts.size())
	for v in verts.size():
		var best := -1
		var bw := -1.0
		for k in per:
			if weights[v * per + k] > bw:
				bw = weights[v * per + k]
				best = bind_bone[bones[v * per + k]]
		owner[v] = best
	var vol := {}
	var pts := {}
	var total := 0.0
	for t in idx.size() / 3:
		var a := verts[idx[t * 3]]
		var b := verts[idx[t * 3 + 1]]
		var cc := verts[idx[t * 3 + 2]]
		var tv := a.dot(b.cross(cc)) / 6.0
		var o: String = sk.get_bone_name(owner[idx[t * 3]])
		vol[o] = vol.get(o, 0.0) + tv
		total += tv
	for v in verts.size():
		var o: String = sk.get_bone_name(owner[v])
		if not pts.has(o):
			pts[o] = []
		pts[o].append(mj(verts[v]))
	var segs := {}
	for o in pts:
		segs[o] = {"volume": vol.get(o, 0.0), "points": pts[o].size(), "bbox": _bbox(pts[o]), "radius": _radius(o, pts[o], joints, sk)}
	var weapon := {}
	for hand: StringName in model.get_meta(&"weapon_mass", {}):
		var g: Node3D = sk.get_node_or_null(NodePath("%s/Grip" % hand)) as Node3D
		var w: MeshInstance3D = g.get_node_or_null(^"Weapon") as MeshInstance3D if g != null else null
		var hand_rest: Transform3D = sk.get_bone_global_rest(sk.find_bone(hand))
		var att: Node3D = sk.get_node(NodePath(String(hand))) as Node3D
		var gx: Transform3D = hand_rest * g.transform
		var wv := []
		if w != null:
			for p: Vector3 in w.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				wv.append(mj(gx * w.transform * p))
		var info: Dictionary = model.get_meta(&"grips", {}).get(hand, {})
		weapon[String(hand)] = {"mass": float(model.get_meta(&"weapon_mass")[hand]), "grip": mj(gx.origin),
				"axis": mj(gx.basis * (info.get(&"axis", Vector3.RIGHT) as Vector3)), "points": wv}
	return {"id": String(c.id), "mass": c.body.mass if c.body != null else 80.0, "volume": total,
			"sole_height": float(model.get_meta(&"sole_height", 0.0)), "joints": joints, "segments": segs, "weapons": weapon}


func _bbox(p: Array) -> Array:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for q in p:
		var v := Vector3(q[0], q[1], q[2])
		lo = lo.min(v)
		hi = hi.max(v)
	return [[lo.x, lo.y, lo.z], [hi.x, hi.y, hi.z]]


## Median distance of the segment's vertices from the line to its child joint (limbs).
func _radius(bone: String, p: Array, joints: Dictionary, sk: Skeleton3D) -> float:
	var b := sk.find_bone(bone)
	var kids := sk.get_bone_children(b)
	if kids.is_empty():
		return 0.0
	var a := Vector3(joints[bone][0], joints[bone][1], joints[bone][2])
	var e: Array = joints[sk.get_bone_name(kids[0])]
	var z := Vector3(e[0], e[1], e[2])
	var ax := z - a
	var d := PackedFloat32Array()
	for q in p:
		var v := Vector3(q[0], q[1], q[2])
		var t := clampf((v - a).dot(ax) / ax.length_squared(), 0.0, 1.0)
		if t > 0.15 and t < 0.85:
			d.append(v.distance_to(a + ax * t))
	if d.is_empty():
		return 0.0
	d.sort()
	return d[d.size() / 2]
