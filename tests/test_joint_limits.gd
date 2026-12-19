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
	_model.free()
	finish()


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
