extends "res://tests/sf_test_suite.gd"
## Joint limits and movable hips (#93) on red's MakeHuman body: no joint turns past its range
## (no twisted-round knees or feet), pinned limbs bend at their hinge, the hips move and tilt on
## their own while the chest stays.
## Run: godot --headless --path . --script res://tests/test_joint_limits.gd

const SIDE := Vector3(0, 0, 1)
const FRONT := Vector3(1, 0, 0)

var _model: Node3D
var _rig: SFPoseRig


func _initialize() -> void:
	_check_decompose_round_trip()
	_check_signs()
	_check_twist_stops()
	_check_knee_never_bends_forward()
	_check_left_side_mirrors()
	_check_pinned_squat_stays_inside()
	_check_fix_old_pose()
	_check_back_bends_forward()
	_check_move_hips()
	_check_tilt_hips()
	_check_side_view_keeps_plane()
	_check_knee_bends_in_its_plane()
	_check_dawid_air_pose()
	_check_fixed_joints_still_move()
	_check_lay_down()
	_check_hips_twist_never_wraps()
	_check_hips_drag_follows()
	_check_limit_readout()
	_model.free()
	finish()


## #110: the limit view's numbers are the limits' own decomposition, the fan spans the range, and an
## edit stopped by a limit names the joint and axis.
func _check_limit_readout() -> void:
	_fresh()
	_rig.rotate_bone(&"RightUpperLeg", Vector3(0, 0, 1), deg_to_rad(40))
	_rig.rotate_bone(&"LeftLowerArm", Vector3(0, 0, 1), deg_to_rad(-60))
	_rig.rotate_bone(&"LeftUpperLeg", Vector3(1, 0, 0), deg_to_rad(25))
	for bone: StringName in [&"RightUpperLeg", &"LeftLowerArm", &"LeftUpperLeg", &"RightLowerLeg"]:
		var a: Dictionary = _rig.get_joint_angles(bone)
		var p: Array = _parts(bone)
		expect(absf(a[&"bend"] - p[0]) < 1e-3 and absf(a[&"side"] - p[1]) < 1e-3 and absf(a[&"twist"] - p[2]) < 1e-3,
				"%s: the angles shown are the limits' own (%.1f / %.1f / %.1f)" % [bone, a[&"bend"], a[&"side"], a[&"twist"]])
		expect(a[&"limit"] == _rig.limits.get_limit(bone)[0], "%s: with its own limit" % bone)
	expect(_rig.get_joint_angles(&"Root").is_empty(), "a bone without a limit has no readout")
	var fan: PackedVector3Array = _rig.get_limit_fan(&"RightLowerLeg", 0, 10)
	var knee: Vector3 = _rig.get_bone_transform(&"RightLowerLeg").origin
	var ankle: Vector3 = _rig.get_bone_transform(&"RightFoot").origin
	expect(fan.size() == 11, "the fan has one point per step")
	expect(absf(fan[0].distance_to(knee) - ankle.distance_to(knee)) < 1e-3, "the fan is as long as the shin")
	var limit: SFJointLimit = _rig.limits.get_limit(&"RightLowerLeg")[0]
	var span: float = rad_to_deg((fan[0] - knee).angle_to(fan[10] - knee))
	expect(absf(span - minf(limit.bend.y - limit.bend.x, 360.0 - (limit.bend.y - limit.bend.x))) < 1.0, "the bend fan spans the knee's bend range (%.1f°)" % span)
	_rig.rotate_bone(&"RightLowerLeg", Vector3(0, 0, 1), deg_to_rad(50))
	var stop: Dictionary = _rig.last_stop
	expect(stop.get(&"bone") == &"RightLowerLeg" and stop.get(&"axis") == &"bend", "a knee turned forward says the knee's bend stopped it (%s)" % str(stop))
	expect(is_equal_approx(stop.get(&"value", INF), limit.bend.y), "at the end of its range")
	_rig.rotate_bone(&"RightLowerLeg", Vector3(0, 0, 1), deg_to_rad(-20))
	expect(_rig.last_stop.is_empty(), "a turn inside the range reports no stop")


func _fresh(limits: bool = true) -> void:
	if _model != null:
		_model.free()
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	_model = red.model.instantiate() as Node3D
	_rig = SFPoseRig.for_model(_model, red.body)
	_rig.use_limits = limits
	_rig.put_on_ground()


func _pos(bone: StringName) -> Vector3:
	return _rig.get_bone_transform(bone).origin


func _parts(bone: StringName) -> Array:
	var skeleton: Skeleton3D = _rig.skeleton
	var i: int = skeleton.find_bone(bone)
	var q: Quaternion = skeleton.get_bone_pose_rotation(i)
	var d: Vector3 = _rig._bone_direction(i)
	if String(bone).begins_with("Left"):
		q = SFJointLimits.mirror_rotation(q)
		d = Vector3(d.x, d.y, -d.z)
	return SFJointLimits.decompose(q, d)


func _check_decompose_round_trip() -> void:
	var d := Vector3(0.1, -1, 0.05).normalized()
	var q: Quaternion = SFJointLimits.compose(-40, 12, 25, d)
	var p: Array = SFJointLimits.decompose(q, d)
	expect(absf(p[0] + 40) < 0.01 and absf(p[1] - 12) < 0.01 and absf(p[2] - 25) < 0.01, "bend, side and twist come back from a composed turn (%s)" % [p])


func _check_signs() -> void:
	_fresh(false)
	var knee: Vector3 = _pos(&"RightLowerLeg")
	_rig.rotate_bone(&"RightUpperLeg", Vector3(0, 0, 1), deg_to_rad(40))
	expect(_pos(&"RightLowerLeg").x > knee.x + 0.1 and _parts(&"RightUpperLeg")[0] > 39.0, "a thigh lifting forward is a positive bend")
	_rig.rotate_bone(&"RightFoot", Vector3(0, 0, 1), deg_to_rad(-30))
	expect(_parts(&"RightFoot")[0] < -29.0, "pointing the foot is a negative bend")


func _check_twist_stops() -> void:
	_fresh()
	var axis: Vector3 = _rig._bone_direction(_rig.skeleton.find_bone(&"RightLowerLeg"))
	for i in 12:
		_rig.rotate_bone(&"RightLowerLeg", axis, deg_to_rad(30))  # a full turn in steps
	var p: Array = _parts(&"RightLowerLeg")
	expect(absf(p[2]) <= 15.01, "the shin can't be twisted round: twist stops at %.1f°" % p[2])
	_rig.rotate_bone(&"RightFoot", _rig._bone_direction(_rig.skeleton.find_bone(&"RightFoot")), deg_to_rad(200))
	expect(absf(_parts(&"RightFoot")[2]) <= 15.01, "the foot can't be twisted round (%.1f°)" % _parts(&"RightFoot")[2])
	expect(_rig.get_joints_outside_limits().is_empty(), "no joint is outside its limits after the twists")


func _check_knee_never_bends_forward() -> void:
	_fresh()
	_rig.rotate_bone(&"RightLowerLeg", Vector3(0, 0, 1), deg_to_rad(50))
	expect(_parts(&"RightLowerLeg")[0] <= 3.01, "the knee doesn't bend forward (%.1f°)" % _parts(&"RightLowerLeg")[0])
	_rig.rotate_bone(&"RightLowerLeg", Vector3(0, 0, 1), deg_to_rad(-120))
	expect(absf(_parts(&"RightLowerLeg")[0] + 117) < 1.0, "the knee bends backwards freely (%.1f°)" % _parts(&"RightLowerLeg")[0])
	_rig.drag_handle(&"RightFoot", _pos(&"RightLowerLeg") + Vector3(0, -0.2, 0.3), FRONT)
	expect(absf(_parts(&"RightLowerLeg")[1]) <= 4.01, "a sideways drag on the shin in the front view doesn't bend the knee sideways (%.1f°)" % _parts(&"RightLowerLeg")[1])


func _check_left_side_mirrors() -> void:
	_fresh()
	_rig.rotate_bone(&"LeftLowerLeg", Vector3(0, 0, 1), deg_to_rad(50))
	expect(_parts(&"LeftLowerLeg")[0] <= 3.01, "the left knee doesn't bend forward either")
	var foot: Vector3 = _pos(&"LeftFoot")
	_rig.rotate_bone(&"LeftLowerLeg", Vector3(0, 0, 1), deg_to_rad(-90))
	expect(_pos(&"LeftFoot").x < foot.x - 0.2, "the left knee bends backwards")


func _check_pinned_squat_stays_inside() -> void:
	_fresh()
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	var lf: Vector3 = _rig.get_handle_position(&"LeftFoot")
	_rig.move_figure(Vector3(0.05, -0.25, 0))
	expect(_rig.get_handle_position(&"LeftFoot").distance_to(lf) < 0.005, "pinned feet hold in a deep squat with limits on")
	expect(_pos(&"LeftLowerLeg").x > _pos(&"LeftUpperLeg").x, "knees go forward in the squat")
	var outside: Dictionary = _rig.get_joints_outside_limits()
	expect(outside.is_empty(), "the squat keeps every joint inside its limits (%s)" % [outside])
	expect(absf(_parts(&"LeftLowerLeg")[1]) < 1.0 and absf(_parts(&"LeftLowerLeg")[2]) < 1.0, "the pinned knee only bends: no side bend, no twist (%s)" % [_parts(&"LeftLowerLeg")])
	# Swing the pinned foot out to the side: the thigh turns, the knee still only bends.
	_rig.drag_handle(&"RightFoot", _rig.get_handle_position(&"RightFoot") + Vector3(0, 0, 0.25), FRONT)
	expect(absf(_parts(&"RightLowerLeg")[1]) < 1.0, "moving a pinned foot out keeps the knee a hinge (%s)" % [_parts(&"RightLowerLeg")])


func _check_fix_old_pose() -> void:
	_fresh(false)
	_rig.rotate_bone(&"RightLowerLeg", Vector3(0, -1, 0), deg_to_rad(170))
	_rig.rotate_bone(&"LeftHand", Vector3(0, -1, 0), deg_to_rad(120))
	expect(_rig.get_joints_outside_limits().has(&"RightLowerLeg"), "with limits off a knee can be twisted round")
	_rig.limit_pose()
	expect(_rig.get_joints_outside_limits().is_empty(), "Fix joints brings every joint back inside")


func _check_back_bends_forward() -> void:
	_fresh()
	var neck: Vector3 = _pos(&"Neck")
	_rig.drag_handle(&"Neck", neck + Vector3(0.5, -0.4, 0), SIDE)
	expect(_pos(&"Neck").x > neck.x + 0.3, "the back bends well forward with limits on")
	expect(_rig.get_joints_outside_limits().is_empty(), "and stays inside its limits")


func _check_move_hips() -> void:
	_fresh()
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	var neck: Vector3 = _pos(&"Neck")
	var head_basis: Basis = _rig.get_bone_transform(&"Neck").basis
	var hips: Vector3 = _pos(&"Hips")
	var lf: Vector3 = _rig.get_handle_position(&"LeftFoot")
	_rig.move_hips(Vector3(0.12, -0.03, 0))
	expect(_pos(&"Hips").distance_to(hips + Vector3(0.12, -0.03, 0)) < 1e-3, "the hips move forward on their own")
	# The back can't stretch, so the neck keeps its direction from the hips' new place, not its exact spot.
	expect(_pos(&"Neck").distance_to(neck) < 0.06 and absf(_pos(&"Neck").x - neck.x) < 0.02, "the chest stays where it was, give or take the back's length (neck moved %.3f m)" % _pos(&"Neck").distance_to(neck))
	expect(_rig.get_bone_transform(&"Neck").basis.is_equal_approx(head_basis) or _rig.get_bone_transform(&"Neck").basis.get_rotation_quaternion().angle_to(head_basis.get_rotation_quaternion()) < 0.01, "the neck keeps its direction")
	expect(_rig.get_handle_position(&"LeftFoot").distance_to(lf) < 0.005, "pinned feet stay")


func _check_tilt_hips() -> void:
	_fresh()
	var chest: Quaternion = _rig.get_bone_transform(&"Spine").basis.get_rotation_quaternion()
	var knee: Vector3 = _pos(&"RightLowerLeg")
	_rig.tilt_hips(Vector3(0, 0, 1), deg_to_rad(20))
	expect(_rig.get_bone_transform(&"Spine").basis.get_rotation_quaternion().angle_to(chest) < 0.01, "tilting the pelvis keeps the chest's orientation")
	expect(_pos(&"RightLowerLeg").distance_to(knee) > 0.05, "the free legs go with the pelvis")


## Dawid 2026-12-19: in a 2D view nothing may move out of the view plane. 300 random side-view
## drags on every handle, feet and a hand pinned on the way: no joint changes depth. (Dragging the
## knee or elbow of a pinned limb is left out: it swings the bend round the line from hip to foot,
## which is the point of it and can't stay in a plane.)
func _check_side_view_keeps_plane() -> void:
	_fresh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var worst: float = 0.0
	var culprit: StringName = &""
	for step in 300:
		if step == 50:
			_rig.pin(&"LeftFoot")
			_rig.pin(&"RightFoot")
		if step == 150:
			_rig.pin(&"RightHand")
		var handles: Array[StringName] = _rig.get_handles()
		var h: StringName = handles[rng.randi() % handles.size()]
		if not _rig._pinned_limb_with_mid(h).is_empty():
			continue
		var before: Dictionary = {}
		for k in handles:
			before[k] = _rig.get_handle_position(k).z
		var p: Vector3 = _rig.get_handle_position(h)
		_rig.drag_handle(h, p + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2), 0), SIDE)
		for k in handles:
			var dz: float = absf(_rig.get_handle_position(k).z - before[k])
			if dz > worst:
				worst = dz
				culprit = h
	expect(worst < 0.002, "side-view drags keep every joint in its depth (worst %.4f m, dragging %s)" % [worst, culprit])
	expect(_rig.get_joints_outside_limits().is_empty(), "and every joint inside its limits")


## Puts [param bone] at [param bend], [param side], [param twist] (its own limit axes, degrees),
## left bones mirrored like the limits read them.
func _set_parts(bone: StringName, bend: float, side: float, twist: float) -> void:
	var i: int = _rig.skeleton.find_bone(bone)
	var d: Vector3 = _rig._bone_direction(i)
	var left: bool = String(bone).begins_with("Left")
	if left:
		d = Vector3(d.x, d.y, -d.z)
	var q: Quaternion = SFJointLimits.compose(bend, side, twist, d)
	_rig.skeleton.set_bone_pose_rotation(i, SFJointLimits.mirror_rotation(q) if left else q)


## Side-view drag of [param side]'s foot turning it [param degrees] about the knee.
func _drag_foot(side: String, degrees: float) -> void:
	var knee: Vector3 = _rig.get_handle_position(StringName(side + "LowerLeg"))
	var foot: Vector3 = _rig.get_handle_position(StringName(side + "Foot"))
	_rig.drag_handle(StringName(side + "Foot"), knee + Basis(SIDE, deg_to_rad(degrees)) * (foot - knee), SIDE)


## #107: a leg turned out (thigh twisted, the knee's bend plane not the view plane), foot in the
## air: dragging the foot down in the side view bends the knee about its own hinge, in the air and
## with the other foot on the ground, left and right. It used to stop after a few degrees, when the
## view-plane turn reached the knee's ±4° of side play, and then stay stuck there.
func _check_knee_bends_in_its_plane() -> void:
	for side in ["Left", "Right"]:
		for grounded in [false, true]:
			_fresh(false)
			var other: StringName = &"RightFoot" if side == "Left" else &"LeftFoot"
			if grounded:
				_rig.pin(other)
			else:
				_rig.move_figure(Vector3(0, 0.6, 0))
			_set_parts(StringName(side + "UpperLeg"), 70, 15, 40)
			_set_parts(StringName(side + "LowerLeg"), -8, 0, 0)
			_rig.solve_pins()
			_rig.use_limits = true
			var depth: float = _rig.get_handle_position(StringName(side + "Foot")).z
			_drag_foot(side, -30.0)
			var knee: Array = _parts(StringName(side + "LowerLeg"))
			var where: String = "%s, %s" % [side, "other foot on the ground" if grounded else "in the air"]
			expect(knee[0] < -30.0 and absf(knee[1]) < 1.0, "a turned-out knee bends down in its own plane (%s: %s)" % [where, knee])
			expect(absf(_rig.get_handle_position(StringName(side + "Foot")).z - depth) < 0.002, "the foot stays in the view plane (%s)" % where)
			_drag_foot(side, -30.0)
			expect(_parts(StringName(side + "LowerLeg"))[0] < -55.0, "and keeps bending on the next drag (%s: %.1f°)" % [where, _parts(StringName(side + "LowerLeg"))[0]])
			expect(_rig.get_joints_outside_limits().is_empty(), "every joint stays inside (%s)" % where)


## #107, Dawid's case: the first key of his red-fall clip, lifted into the air. Each knee bends
## further down and straightens, before and after Fix joints.
func _check_dawid_air_pose() -> void:
	var clip: SFAnimation = SFData.load_resource("res://tests/data/red_fall_v3.tres") as SFAnimation
	var pose: SFPose = clip.keys[0].pose.duplicate(true) as SFPose
	pose.pins.clear()
	pose.root.origin.y += 0.5
	for fixed in [false, true]:
		for side in ["Left", "Right"]:
			_fresh(false)
			_rig.apply(pose)
			if fixed:
				_rig.limit_pose()
			_rig.use_limits = true
			var start: float = _parts(StringName(side + "LowerLeg"))[0]
			_drag_foot(side, -20.0)
			var down: float = _parts(StringName(side + "LowerLeg"))[0]
			_drag_foot(side, 30.0)
			var up: float = _parts(StringName(side + "LowerLeg"))[0]
			var tag: String = "%s knee%s" % [side, " after Fix joints" if fixed else ""]
			expect(down < start - 15.0, "%s bends further down (%.1f° → %.1f°)" % [tag, start, down])
			expect(up > down + 15.0, "%s straightens again (%.1f° → %.1f°)" % [tag, down, up])


## #107: after Fix joints a joint sits on its limit; it must still move back inside on every axis
## (it used to count as outside from float noise and refuse every edit), and its neighbours move.
func _check_fixed_joints_still_move() -> void:
	var limits := SFJointLimits.make_default()
	var stuck: PackedStringArray = []
	var tried: int = 0
	for right: StringName in limits.limits:
		var limit: SFJointLimit = limits.limits[right]
		for bone: StringName in [right, StringName(String(right).replace("Right", "Left"))]:
			if _rig == null or _rig.skeleton.find_bone(bone) < 0:
				continue
			var ranges: Array[Vector2] = [limit.bend, limit.side, limit.twist]
			for axis in 3:
				if ranges[axis].y - ranges[axis].x >= 300.0:
					continue  # turns freely on this axis
				for end in 2:
					_fresh(false)
					var parts: Array[float] = [0.0, 0.0, 0.0]
					parts[axis] = ranges[axis][end] + (10.0 if end == 1 else -10.0)
					_set_parts(bone, parts[0], parts[1], parts[2])
					_rig.limit_pose()
					_rig.use_limits = true
					tried += 1
					var i: int = _rig.skeleton.find_bone(bone)
					var d: Vector3 = _rig._bone_direction(i)
					var axes: Array[Vector3] = SFJointLimits.swing_axes(d)
					var local: Vector3 = [axes[0], axes[1], d][axis]
					var before: float = _parts(bone)[axis]
					var moved: bool = false
					for sign_ in [1.0, -1.0]:
						var snap: Quaternion = _rig.skeleton.get_bone_pose_rotation(i)
						_rig.rotate_bone(bone, local, deg_to_rad(5.0) * sign_)
						if absf(_parts(bone)[axis] - before) > 3.0 and _rig.get_joints_outside_limits().is_empty():
							moved = true
						_rig.skeleton.set_bone_pose_rotation(i, snap)
					if not moved:
						stuck.append("%s %s %s" % [bone, ["bend", "side", "twist"][axis], ["min", "max"][end]])
	expect(tried > 40 and stuck.is_empty(), "every joint clamped onto each of its limits moves back inside (%d tried, stuck: %s)" % [tried, ", ".join(stuck)])
	# A pointed foot fixed onto its limit still moves its toes.
	for side in ["Left", "Right"]:
		_fresh(false)
		_set_parts(StringName(side + "Foot"), -80, 0, 0)
		_rig.limit_pose()
		_rig.use_limits = true
		var toes: StringName = StringName(side + "Toes")
		var t0: float = _parts(toes)[0]
		_rig.rotate_bone(toes, Vector3(0, 0, 1), deg_to_rad(20.0))
		var t1: float = _parts(toes)[0]
		_rig.rotate_bone(toes, Vector3(0, 0, 1), deg_to_rad(-40.0))
		expect(absf(t1 - t0) > 15.0 and absf(_parts(toes)[0] - t1) > 15.0, "%s toes move with the foot pointed on its limit (%.1f° → %.1f° → %.1f°)" % [side, t0, t1, _parts(toes)[0]])


## #108: the whole figure turns about the hips (Root bone, pins along) and lies on its back, side
## and front with limits on and both feet pinned; no joint changes, and turning back restores it.
func _check_lay_down() -> void:
	var cases: Array = [["back", SIDE, 90.0, Vector3(-1, 0, 0)], ["front", SIDE, -90.0, Vector3(1, 0, 0)], ["side", FRONT, 90.0, Vector3(0, 0, 1)]]
	for c in cases:
		_fresh()
		_rig.pin(&"LeftFoot")
		_rig.pin(&"RightFoot")
		var start: SFPose = _rig.capture()
		for _i in 9:
			_rig.rotate_figure(c[1], deg_to_rad(float(c[2]) / 9.0))  # a ring drag comes in small steps
		var up: Vector3 = (_pos(&"Neck") - _pos(&"Hips")).normalized()
		expect(up.dot(c[3]) > 0.98, "red lies on his %s (spine along %s)" % [c[0], up])
		var after: SFPose = _rig.capture()
		var same: bool = after.bone_rotations.size() == start.bone_rotations.size()
		for bone in start.bone_rotations:
			if absf(start.bone_rotations[bone].dot(after.bone_rotations.get(bone, Quaternion.IDENTITY))) < 0.9999:
				same = false
		expect(same and _rig.get_joints_outside_limits().is_empty(), "lying on his %s changes no joint" % c[0])
		expect(_rig.get_handle_position(&"LeftFoot").distance_to(_rig.get_pin_position(&"LeftFoot")) < 0.002, "the pinned feet go along (%s)" % c[0])
		_rig.rotate_figure(c[1], deg_to_rad(-float(c[2])))
		var back: SFPose = _rig.capture()
		expect(back.root.is_equal_approx(start.root) and back.pins[&"LeftFoot"].is_equal_approx(start.pins[&"LeftFoot"]), "turning back stands him up as before (%s)" % c[0])


## #108: twisting the pelvis on its own (Hips only) many times round never takes the back past its
## limits or round a full turn.
func _check_hips_twist_never_wraps() -> void:
	_fresh()
	for _i in 24:
		_rig.tilt_hips(Vector3.UP, deg_to_rad(30.0))
	var worst: float = 0.0
	for bone: StringName in [&"Spine", &"Chest", &"UpperChest"]:
		worst = maxf(worst, absf(_parts(bone)[2]))
	expect(worst <= 25.0 + SFPoseRig.LIMIT_TOLERANCE, "the back's twist stays inside its limit (worst %.1f°)" % worst)
	expect(_rig.get_joints_outside_limits().is_empty(), "and no joint ends up outside")


## #108: with limits on and both feet pinned, dragging the hips around in small steps (like the
## mouse) follows the cursor instead of sticking until it jumps.
func _check_hips_drag_follows() -> void:
	_fresh()
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	var h0: Vector3 = _rig.get_handle_position(&"Hips")
	var off: int = 0
	for i in 120:
		var a: float = TAU * i / 60.0
		var target: Vector3 = h0 + Vector3(0.2 * sin(a), -0.15 - 0.12 * cos(a), 0)
		_rig.drag_handle(&"Hips", target, SIDE)
		if _rig.get_handle_position(&"Hips").distance_to(target) > 0.02:
			off += 1
	expect(off == 0, "the hips follow the cursor with pinned feet and limits on (%d of 120 steps off)" % off)
	# Dawid's kneeling pose (made with limits off: knees bent sideways too), feet pinned: the hips
	# rise 30 cm and come back. It used to not move at all: the first solve lined the knees up with
	# their hinges, which turned the pinned feet past the ankle's limits.
	var clip: SFAnimation = SFData.load_resource("res://tests/data/red_fall_v3.tres") as SFAnimation
	_fresh(false)
	_rig.apply(clip.keys[0].pose)
	_rig.use_limits = true
	var k0: Vector3 = _rig.get_handle_position(&"Hips")
	var worst: float = 0.0
	for i in 61:
		var target: Vector3 = k0 + Vector3(0, 0.3 - absf(0.01 * (i - 30)), 0)
		_rig.drag_handle(&"Hips", target, SIDE)
		worst = maxf(worst, _rig.get_handle_position(&"Hips").distance_to(target))
	expect(worst < 0.01, "from Dawid's kneeling pose the hips rise and come back down with the cursor (worst %.3f m)" % worst)
	expect(_rig.get_handle_position(&"LeftFoot").distance_to(_rig.get_pin_position(&"LeftFoot")) < 0.005, "and the pinned feet stay")
