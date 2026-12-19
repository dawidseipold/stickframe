extends "res://tests/sf_test_suite.gd"
## Ready-made MakeHuman bodies (#12, #66) used by the presets: humanoid bones with a three-segment
## spine, rests without rotation, facing +X with the right side on +Z, standing on the ground,
## skin weights that add up, and posing that works on them.
## Run: godot --headless --path . --script res://tests/test_bodies.gd

const PRESETS: PackedStringArray = ["red", "blue", "purple", "green"]


func _initialize() -> void:
	for id in PRESETS:
		_check_body(id)
	_check_posing_on_body()
	finish()


func _check_body(id: String) -> void:
	var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
	expect(c != null and c.model != null, "%s preset uses a ready-made body" % id)
	var model := c.model.instantiate() as Node3D
	var skeleton := model.get_node_or_null("Skeleton") as Skeleton3D
	expect(skeleton != null, "%s body has a Skeleton" % id)
	var profile := SkeletonProfileHumanoid.new()
	var unknown := PackedStringArray()
	var rotated := PackedStringArray()
	for i in skeleton.get_bone_count():
		if profile.find_bone(skeleton.get_bone_name(i)) < 0:
			unknown.append(skeleton.get_bone_name(i))
		if not skeleton.get_bone_rest(i).basis.is_equal_approx(Basis.IDENTITY):
			rotated.append(skeleton.get_bone_name(i))
	expect(unknown.is_empty() and rotated.is_empty(), "%s bones are humanoid names with unrotated rests (unknown %s, rotated %s)" % [id, unknown, rotated])
	var spine_ok: bool = true
	for bone in ["Spine", "Chest", "UpperChest"]:
		spine_ok = spine_ok and skeleton.find_bone(bone) >= 0
	expect(spine_ok and skeleton.get_bone_parent(skeleton.find_bone("Neck")) == skeleton.find_bone("UpperChest"), "%s spine has three segments" % id)
	var pos := func(b: String) -> Vector3: return skeleton.get_bone_global_rest(skeleton.find_bone(b)).origin
	expect(pos.call("RightHand").z > 0.1 and pos.call("LeftHand").z < -0.1 and pos.call("RightToes").x > pos.call("RightFoot").x, "%s faces +X with the right side on +Z" % id)
	var body := skeleton.get_node("Body") as MeshInstance3D
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var lowest: float = INF
	var top: float = -INF
	for v in verts:
		lowest = minf(lowest, v.y)
		top = maxf(top, v.y)
	expect(absf(lowest) < 0.005, "%s stands on the ground (lowest point %.3f m)" % [id, lowest])
	expect(absf(top - float(model.get_meta(&"height"))) < 0.02, "%s is %.2f m tall" % [id, top])
	var bad: int = 0
	for i in verts.size():
		var sum: float = weights[i * 4] + weights[i * 4 + 1] + weights[i * 4 + 2] + weights[i * 4 + 3]
		if absf(sum - 1.0) > 1e-3:
			bad += 1
	expect(bad == 0, "%s skin weights add up to 1 (%d bad)" % [id, bad])
	var tips: Dictionary = model.get_meta(&"pose_tips", {})
	expect(tips.has(&"RightHandTip") and tips.has(&"HeadTop") and float(model.get_meta(&"sole_height")) > 0.03, "%s carries stump and head tips and the sole height" % id)
	_check_hands_and_toes(id, model, skeleton, verts, arrays)
	expect(skeleton.get_node_or_null("RightHand/Grip/Weapon") != null or skeleton.get_node_or_null("LeftHand/Grip/Weapon") != null, "%s holds its weapon" % id)
	model.free()


## The hand is grown from the forearm (one surface, no separate stump shell) and turns over the
## wrist like an elbow; the toes have their own joint at the ball of the foot (#67).
func _check_hands_and_toes(id: String, model: Node3D, skeleton: Skeleton3D, verts: PackedVector3Array, arrays: Array) -> void:
	var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var hand: int = skeleton.find_bone("RightHand")
	var toes: int = skeleton.find_bone("RightToes")
	var weight_of := func(i: int, bone: int) -> float:
		var w: float = 0.0
		for k in 4:
			if bones[i * 4 + k] == bone:
				w += weights[i * 4 + k]
		return w
	# Every vertex that is mostly hand shares a triangle with a vertex that is partly forearm, or
	# with one that does: walk from the forearm and reach them all.
	var neighbours: Dictionary = {}
	for f in range(0, faces.size(), 3):
		for k in 3:
			var a: int = faces[f + k]
			var b: int = faces[f + (k + 1) % 3]
			neighbours[a] = neighbours.get(a, []) + [b]
			neighbours[b] = neighbours.get(b, []) + [a]
	var lower: int = skeleton.find_bone("RightLowerArm")
	var seen: Dictionary = {}
	var todo: Array = []
	for i in verts.size():
		if weight_of.call(i, lower) > 0.5:
			todo.append(i)
			seen[i] = true
	while not todo.is_empty():
		var i: int = todo.pop_back()
		for j: int in neighbours.get(i, []):
			if not seen.has(j) and (weight_of.call(j, hand) > 0.0 or weight_of.call(j, lower) > 0.0):
				seen[j] = true
				todo.append(j)
	var cut_off: int = 0
	var blended: int = 0
	for i in verts.size():
		var w: float = weight_of.call(i, hand)
		if w > 0.5 and not seen.has(i):
			cut_off += 1
		if w > 0.2 and w < 0.8:
			blended += 1
	expect(cut_off == 0, "%s hand is one surface with the forearm (%d hand vertices apart)" % [id, cut_off])
	expect(blended > 20, "%s skin turns from forearm to hand over the wrist (%d blended vertices)" % [id, blended])
	var ankle: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("RightFoot")).origin
	var ball: Vector3 = skeleton.get_bone_global_rest(toes).origin
	var tips: Dictionary = model.get_meta(&"pose_tips", {})
	expect(tips.has(&"RightToeTip") and tips[&"RightToeTip"][0] == &"RightToes", "%s has a toe tip handle that bends the toes" % id)
	var tip: Vector3 = ball + (tips[&"RightToeTip"][1] as Vector3) if tips.has(&"RightToeTip") else ball
	expect(ball.x > ankle.x + 0.05 and tip.x > ball.x + 0.03 and ball.y < ankle.y, "%s ball of the foot sits between the ankle and the toe tip" % id)
	var toe_verts: int = 0
	for i in verts.size():
		if weight_of.call(i, toes) > 0.5:
			toe_verts += 1
			if verts[i].x < ball.x - 0.03:
				toe_verts = -100000
	expect(toe_verts > 20, "%s skin in front of the ball follows the toes (%d vertices)" % [id, toe_verts])


func _check_posing_on_body() -> void:
	var c: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var model := c.model.instantiate() as Node3D
	var rig: SFPoseRig = SFPoseRig.for_model(model, c.body)
	expect(rig != null and rig.get_handles().has(&"RightHandTip"), "the pose rig works on the MakeHuman body")
	rig.put_on_ground()
	rig.pin(&"LeftFoot")
	rig.pin(&"RightFoot")
	var lf: Vector3 = rig.get_handle_position(&"LeftFoot")
	rig.move_figure(Vector3(0.03, -0.2, 0))
	expect(rig.get_handle_position(&"LeftFoot").distance_to(lf) < 1e-3, "pinned feet hold while red squats")
	var knee: Vector3 = rig.get_handle_position(&"LeftLowerLeg")
	var hip: Vector3 = rig.get_handle_position(&"LeftUpperLeg")
	expect(knee.x > (hip.x + lf.x) * 0.5, "red's knees bend forward")
	var tip: Vector3 = rig.get_handle_position(&"HeadTop")
	expect(tip.y > rig.get_handle_position(&"Head").y + 0.15, "the head top handle sits on top of the head")
	var toe_before: Vector3 = rig.get_handle_position(&"RightToeTip")
	var ball: Vector3 = rig.get_handle_position(&"RightToes")
	rig.drag_handle(&"RightToeTip", ball + Vector3(0.02, 0.06, 0), Vector3(0, 0, 1))
	expect(rig.get_handle_position(&"RightToeTip").y > toe_before.y + 0.03 and rig.get_handle_position(&"RightToes").distance_to(ball) < 1e-4, "dragging the toe tip bends the toes up at the ball")
	model.free()
