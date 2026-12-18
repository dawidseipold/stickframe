extends "res://tests/sf_test_suite.gd"
## Posing core (#12): Pivot-style drags, pins without flips, mirror, pose round trip, ground.
## Run: godot --headless --path . --script res://tests/test_posing.gd

const SIDE := Vector3(0, 0, 1)  ## Game camera looks along -Z: the side view plane is XY.
const FRONT := Vector3(1, 0, 0)
const TOLERANCE: float = 1e-3

var _model: Node3D
var _skeleton: Skeleton3D
var _rig: SFPoseRig


func _initialize() -> void:
	_check_drag_keeps_length_and_depth()
	_check_tip_and_neck()
	_check_pinned_feet_squat()
	_check_bend_side_survives_full_reach()
	_check_pinned_knee_swing()
	_check_ring_axis()
	_check_mirror()
	_check_round_trip()
	_check_ground()
	_model.free()
	finish()


func _fresh() -> void:
	if _model != null:
		_model.free()
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	_model = SFStickmanBuilder.build(red)
	_skeleton = _model.get_node("Skeleton") as Skeleton3D
	_rig = SFPoseRig.for_stickman(_skeleton, red.body)


func _pos(bone: StringName) -> Vector3:
	return _rig.get_bone_transform(bone).origin


func _basis(bone: StringName) -> Basis:
	return _rig.get_bone_transform(bone).basis


func _check_drag_keeps_length_and_depth() -> void:
	_fresh()
	var hip: Vector3 = _pos(&"RightUpperLeg")
	var knee: Vector3 = _pos(&"RightLowerLeg")
	var foot: Vector3 = _pos(&"RightFoot")
	var length: float = hip.distance_to(knee)
	# Drag the knee forward and up, with a target off the plane (depth must be ignored).
	var target: Vector3 = hip + Vector3(0.3, -0.2, 0.5)
	_rig.drag_handle(&"RightLowerLeg", target, SIDE)
	var new_knee: Vector3 = _pos(&"RightLowerLeg")
	expect(absf(hip.distance_to(new_knee) - length) < TOLERANCE, "dragging the knee keeps the thigh length")
	expect(absf(new_knee.z - knee.z) < TOLERANCE, "dragging in the side view keeps the knee's depth")
	var want: Vector2 = Vector2(target.x - hip.x, target.y - hip.y).normalized()
	var got: Vector2 = Vector2(new_knee.x - hip.x, new_knee.y - hip.y).normalized()
	expect(want.dot(got) > 0.9999, "the knee points at the cursor in the view plane")
	expect(absf(_pos(&"RightFoot").distance_to(new_knee) - knee.distance_to(foot)) < TOLERANCE, "the shin follows rigidly")
	# Front view: the same drag swings the leg sideways instead, x stays.
	_fresh()
	_rig.drag_handle(&"RightLowerLeg", hip + Vector3(0.0, -0.3, 0.3), FRONT)
	expect(absf(_pos(&"RightLowerLeg").x - hip.x) < TOLERANCE, "in the front view the knee keeps its x")
	expect(_pos(&"RightLowerLeg").z > knee.z + 0.05, "in the front view the knee swings out sideways")


func _check_tip_and_neck() -> void:
	_fresh()
	var wrist: Vector3 = _pos(&"RightHand")
	var tip: Vector3 = _rig.get_handle_position(&"RightHandTip")
	_rig.drag_handle(&"RightHandTip", wrist + Vector3(0.2, 0.0, 0.0), SIDE)
	expect(_pos(&"RightHand").distance_to(wrist) < TOLERANCE, "the stump tip turns the hand about the wrist")
	expect(_rig.get_handle_position(&"RightHandTip").x > tip.x + 0.05, "the stump points forward")
	_fresh()
	var neck: Vector3 = _pos(&"Neck")
	var target: Vector3 = neck + Vector3(0.25, -0.05, 0.0)
	_rig.drag_handle(&"Neck", target, SIDE)
	var miss: float = Vector2(_pos(&"Neck").x - target.x, 0).length()
	var spine_angle: float = _skeleton.get_bone_pose_rotation(_skeleton.find_bone(&"Spine")).get_angle()
	var chest_angle: float = _skeleton.get_bone_pose_rotation(_skeleton.find_bone(&"Chest")).get_angle()
	expect(_pos(&"Neck").x > neck.x + 0.15 and miss < 0.1, "dragging the neck leans the torso forward")
	expect(spine_angle > 0.01 and absf(spine_angle - chest_angle) < 0.01, "the bend is spread evenly over the spine")


func _check_pinned_feet_squat() -> void:
	_fresh()
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	var lf: Vector3 = _pos(&"LeftFoot")
	var rf: Vector3 = _pos(&"RightFoot")
	var rf_basis: Basis = _basis(&"RightFoot")
	var thigh_rest: float = _pos(&"RightUpperLeg").distance_to(_pos(&"RightLowerLeg"))
	_rig.drag_handle(&"Hips", _pos(&"Hips") + Vector3(0.05, -0.25, 0.0), SIDE)
	expect(_pos(&"LeftFoot").distance_to(lf) < TOLERANCE and _pos(&"RightFoot").distance_to(rf) < TOLERANCE, "pinned feet stay while the hips go down")
	expect(_basis(&"RightFoot").is_equal_approx(rf_basis), "a pinned foot keeps its orientation (flat)")
	var knee: Vector3 = _pos(&"RightLowerLeg")
	var hip: Vector3 = _pos(&"RightUpperLeg")
	expect(knee.x > (hip.x + rf.x) * 0.5 + 0.05, "straight legs bend at the knees forward, not backward")
	expect(absf(hip.distance_to(knee) - thigh_rest) < TOLERANCE, "IK keeps bone lengths")


func _check_bend_side_survives_full_reach() -> void:
	_fresh()
	# Bend the elbow backward a little, pin the hand, then pull the body far away and back.
	_rig.drag_handle(&"RightHand", _pos(&"RightLowerArm") + Vector3(0.2, 0.1, 0), SIDE)
	_rig.pin(&"RightHand")
	var hand: Vector3 = _pos(&"RightHand")
	var side_before: float = _bend_sign()
	_rig.move_figure(Vector3(-0.6, 0.0, 0.0))
	var reach_ok: bool = _pos(&"RightHand").is_finite() and _pos(&"RightUpperArm").distance_to(_pos(&"RightLowerArm")) > 0.0
	_rig.move_figure(Vector3(0.6, 0.0, 0.0))
	expect(reach_ok, "a pin out of reach gives a straight arm, no NaN")
	expect(_pos(&"RightHand").distance_to(hand) < TOLERANCE, "the hand returns onto its pin")
	expect(signf(_bend_sign()) == signf(side_before), "the elbow keeps its bend side after full reach (no flip)")


func _bend_sign() -> float:
	var s: Vector3 = _pos(&"RightUpperArm")
	var m: Vector3 = _pos(&"RightLowerArm")
	var e: Vector3 = _pos(&"RightHand")
	return (m - s).cross(e - s).z


func _check_pinned_knee_swing() -> void:
	_fresh()
	_rig.pin(&"RightFoot")
	_rig.drag_handle(&"Hips", _pos(&"Hips") + Vector3(0, -0.2, 0), SIDE)
	var foot: Vector3 = _pos(&"RightFoot")
	_rig.drag_handle(&"RightLowerLeg", _pos(&"RightLowerLeg") + Vector3(0, 0, 0.4), FRONT)
	expect(_pos(&"RightFoot").distance_to(foot) < TOLERANCE, "dragging the knee of a pinned leg keeps the foot")
	expect(_pos(&"RightLowerLeg").z > foot.z + 0.05, "it swings the knee outward instead")


func _check_ring_axis() -> void:
	_fresh()
	var before: Quaternion = _skeleton.get_bone_pose_rotation(_skeleton.find_bone(&"RightUpperArm"))
	_rig.rotate_bone(&"RightUpperArm", Vector3.RIGHT, 0.7)
	_rig.rotate_bone(&"RightUpperArm", Vector3.RIGHT, -0.7)
	var after: Quaternion = _skeleton.get_bone_pose_rotation(_skeleton.find_bone(&"RightUpperArm"))
	expect(before.is_equal_approx(after), "a ring turn and its inverse cancel")
	# The ring axis is the bone's own axis: after twisting about Y, an X ring turns about the twisted X.
	_rig.rotate_bone(&"RightUpperArm", Vector3.UP, PI / 2.0)
	var x_axis: Vector3 = _basis(&"RightUpperArm").x
	var elbow: Vector3 = _pos(&"RightLowerArm") - _pos(&"RightUpperArm")
	_rig.rotate_bone(&"RightUpperArm", Vector3.RIGHT, 0.5)
	var elbow2: Vector3 = _pos(&"RightLowerArm") - _pos(&"RightUpperArm")
	expect(absf(elbow.cross(elbow2).normalized().dot(x_axis)) > 0.999, "the X ring turns about the bone's own X axis")
	expect(is_equal_approx(snappedf(rad_to_deg(_rig.snap_angle(deg_to_rad(12.6))), 0.001), 15.0), "Ctrl snapping uses 5° steps")


func _check_mirror() -> void:
	_fresh()
	_rig.drag_handle(&"RightLowerArm", _pos(&"RightUpperArm") + Vector3(0.3, 0.1, 0), SIDE)
	_rig.drag_handle(&"LeftLowerLeg", _pos(&"LeftUpperLeg") + Vector3(0.1, -0.3, -0.2), FRONT)
	_rig.move_figure(Vector3(0.1, 0, 0.05))
	var r_elbow: Vector3 = _pos(&"RightLowerArm")
	var l_knee: Vector3 = _pos(&"LeftLowerLeg")
	var pose: SFPose = _rig.capture()
	_rig.mirror()
	expect(_pos(&"LeftLowerArm").is_equal_approx(Vector3(r_elbow.x, r_elbow.y, -r_elbow.z)), "mirror moves the right elbow to the left side")
	expect(_pos(&"RightLowerLeg").is_equal_approx(Vector3(l_knee.x, l_knee.y, -l_knee.z)), "mirror moves the left knee to the right side")
	_rig.mirror()
	expect(_same_pose(_rig.capture(), pose), "mirroring twice gives the same pose")


func _check_round_trip() -> void:
	_fresh()
	_rig.drag_handle(&"Neck", _pos(&"Neck") + Vector3(0.2, 0, 0), SIDE)
	_rig.pin(&"LeftFoot")
	_rig.drag_handle(&"Hips", _pos(&"Hips") + Vector3(0, -0.1, 0), SIDE)
	var pose: SFPose = _rig.capture()
	var path: String = "user://test_pose.tres"
	expect(ResourceSaver.save(pose, path) == OK, "a pose saves as .tres")
	var loaded: SFPose = SFData.load_resource(path) as SFPose
	_rig.reset_all()
	_rig.apply(loaded)
	expect(_same_pose(_rig.capture(), pose), "a saved pose loads back the same, pins included")
	expect(_rig.is_pinned(&"LeftFoot"), "the pin comes back")


func _check_ground() -> void:
	_fresh()
	_rig.move_figure(Vector3(0, 0.4, 0))
	_rig.put_on_ground()
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	expect(is_zero_approx(snappedf(_pos(&"RightToes").y, 0.0001)), "put on ground brings the soles to y = 0")
	_rig.drag_handle(&"RightToes", _pos(&"RightFoot") + Vector3(0.1, -0.2, 0), SIDE)
	_rig.put_on_ground()
	var lowest: float = minf(_pos(&"RightToes").y, _pos(&"LeftToes").y)
	expect(is_zero_approx(snappedf(lowest, 0.0001)) and red != null, "with a pointed foot the lowest point touches the ground")


func _same_pose(a: SFPose, b: SFPose) -> bool:
	if not a.root.is_equal_approx(b.root) or a.pins.size() != b.pins.size():
		return false
	var names: Dictionary = {}
	for k in a.bone_rotations:
		names[k] = true
	for k in b.bone_rotations:
		names[k] = true
	for k in names:
		var qa: Quaternion = a.bone_rotations.get(k, Quaternion.IDENTITY)
		var qb: Quaternion = b.bone_rotations.get(k, Quaternion.IDENTITY)
		if absf(qa.dot(qb)) < 0.99999:
			return false
	for k in a.pins:
		if not b.pins.has(k) or a.pins[k].distance_to(b.pins[k]) > TOLERANCE:
			return false
	return true
