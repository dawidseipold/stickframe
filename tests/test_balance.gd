extends "res://tests/sf_test_suite.gd"
## Balance and forces while posing (#19, #20): centre of mass with the weapon, support area, foot
## loads, joint efforts, balance assist, feet flat, torso twist, jump estimate.
## Run: godot --headless --path . --script res://tests/test_balance.gd

const SIDE := Vector3(0, 0, 1)
const FRONT := Vector3(1, 0, 0)

var _model: Node3D
var _rig: SFPoseRig
var _grips: SFGripRig
var _st: SFPoseStatics


func _initialize() -> void:
	_check_standing()
	_check_lean_and_balance()
	_check_weapon_load()
	_check_wrist_sides()
	_check_one_foot()
	_check_feet_flat()
	_check_twist()
	_check_jump()
	_model.free()
	finish()


func _load(id: String) -> void:
	if _model != null:
		_model.free()
	var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
	_model = c.model.instantiate() as Node3D
	_rig = SFPoseRig.for_model(_model, c.body)
	_grips = SFGripRig.new(_rig, _model)
	_st = SFPoseStatics.new(_rig, _grips, _model, c.body)
	_rig.put_on_ground()


func _check_standing() -> void:
	_load("red")
	expect(is_equal_approx(snappedf(_st.get_total_mass(), 0.01), 85.0), "red weighs 80 kg + 5 kg sword (%.1f)" % _st.get_total_mass())
	expect(_st.get_grounded_feet().size() == 2 and _st.get_support_polygon().size() >= 4, "standing: both feet make a support area")
	expect(_st.is_balanced(), "standing red is balanced (margin %.3f m)" % _st.get_balance_margin())
	var loads: Dictionary = _st.get_foot_loads()
	expect(absf(loads[&"LeftFoot"] + loads[&"RightFoot"] - 1.0) < 1e-4, "foot loads add up to the whole weight")
	var com: Vector3 = _st.get_com()
	expect(com.y > 0.8 and com.y < 1.1, "centre of mass is around the hips (%.2f m)" % com.y)


func _check_lean_and_balance() -> void:
	_load("red")
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	var lf: Vector3 = _rig.get_handle_position(&"LeftFoot")
	_rig.move_figure(Vector3(0.0, -0.15, 0))
	_rig.move_figure(Vector3(0.3, 0, 0))
	expect(not _st.is_balanced(), "hips pushed far forward over pinned feet: falls")
	expect(_st.balance() and _st.is_balanced(), "balance assist brings the centre of mass over the feet (margin %.3f m)" % _st.get_balance_margin())
	expect(_rig.get_handle_position(&"LeftFoot").distance_to(lf) < 1e-3, "the feet did not move")
	_rig.unpin(&"LeftFoot")
	_rig.unpin(&"RightFoot")
	_load("red")
	expect(_st.balance() and not _rig.is_pinned(&"LeftFoot"), "balance leaves unpinned feet unpinned")


func _arm_forward() -> void:
	_rig.drag_handle(&"RightLowerArm", _rig.get_handle_position(&"RightUpperArm") + Vector3(0.4, 0, 0), SIDE)
	_rig.drag_handle(&"RightHand", _rig.get_handle_position(&"RightLowerArm") + Vector3(0.4, 0, 0), SIDE)


func _check_weapon_load() -> void:
	_load("red")
	var down: float = _st.get_joint_loads()[&"LeftUpperArm"][&"torque"]
	_rig.drag_handle(&"LeftLowerArm", _rig.get_handle_position(&"LeftUpperArm") + Vector3(0.4, 0, 0), SIDE)
	_rig.drag_handle(&"LeftHand", _rig.get_handle_position(&"LeftLowerArm") + Vector3(0.4, 0, 0), SIDE)
	var up: float = _st.get_joint_loads()[&"LeftUpperArm"][&"torque"]
	expect(up > down * 3.0, "a straight arm held forward loads the shoulder much more than a hanging one (%.0f vs %.0f N·m)" % [up, down])
	_rig.reset_all()
	_rig.put_on_ground()
	_arm_forward()
	var loads: Dictionary = _st.get_joint_loads()
	expect(loads[&"RightUpperArm"][&"torque"] > loads[&"LeftUpperArm"][&"torque"], "the sword arm works harder than the free arm")
	var red_shoulder: float = loads[&"RightUpperArm"][&"torque"]
	_load("purple")
	_arm_forward()
	expect(_st.get_joint_loads()[&"RightUpperArm"][&"torque"] > red_shoulder * 3.0, "purple's 50 kg hammer forward is far heavier than red's sword")
	_grips.set_support(&"RightHand", true)
	var both: Dictionary = _st.get_joint_loads()
	expect(both[&"LeftUpperArm"][&"torque"] > 20.0, "with two hands the other arm takes part of the hammer")


## The wrist holds the blade up with its weaker radial side; a chop that speeds the blade down
## faster than gravity loads the stronger ulnar side (27 vs 15 N·m, Dawid 2026-12-18).
func _check_wrist_sides() -> void:
	_load("red")
	_arm_forward()
	var t := _st.tuning
	var held: Dictionary = _st.get_joint_loads()[&"RightHand"]
	expect(is_equal_approx(held[&"effort"], held[&"torque"] / t.get_strength(&"wrist")), "holding the sword out: the weak radial side works (%.0f N·m, %.0f %%)" % [held[&"torque"], held[&"effort"] * 100.0])
	var chop: Dictionary = _st.get_joint_loads({&"RightHandWeapon": Vector3(0, -3.0 * t.get_gravity(), 0)})[&"RightHand"]
	expect(is_equal_approx(chop[&"effort"], chop[&"torque"] / t.get_wrist_ulnar_strength()), "a chop faster than gravity: the strong ulnar side works (%.0f N·m, %.0f %%)" % [chop[&"torque"], chop[&"effort"] * 100.0])
	expect(t.get_wrist_ulnar_strength() / t.get_strength(&"wrist") > 1.79, "ulnar is 27/15 of radial")


func _check_one_foot() -> void:
	_load("red")
	_rig.drag_handle(&"LeftLowerLeg", _rig.get_handle_position(&"LeftUpperLeg") + Vector3(0.3, -0.2, 0), SIDE)
	expect(_st.get_grounded_feet() == [&"RightFoot"], "a lifted foot does not count as support")
	expect(is_equal_approx(_st.get_foot_loads()[&"RightFoot"], 1.0), "the standing foot carries everything")
	var knee: float = _st.get_joint_loads()[&"RightLowerLeg"][&"torque"]
	expect(knee >= 0.0, "knee torque is computed on the standing leg")


func _check_feet_flat() -> void:
	_load("red")
	_rig.drag_handle(&"RightToes", _rig.get_handle_position(&"RightFoot") + Vector3(0.1, 0.06, 0), SIDE)
	_rig.put_feet_flat(0.1)
	var t: Transform3D = _rig.get_bone_transform(&"RightFoot")
	expect(t.basis.y.is_equal_approx(Vector3.UP) and is_equal_approx(snappedf(t.origin.y, 0.0001), snappedf(_rig.sole_height, 0.0001)), "a tilted foot is put flat with the sole on the ground")
	expect(_rig.is_pinned(&"RightFoot") and _rig.is_pinned(&"LeftFoot"), "flat feet are pinned")
	expect(absf(_rig.get_handle_position(&"RightToes").y) < 0.03, "its toes touch the ground")


func _check_twist() -> void:
	_load("red")
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	var lf: Vector3 = _rig.get_handle_position(&"LeftFoot")
	_rig.twist_torso(0.8)
	var angles: Array[float] = []
	for b in [&"Hips", &"Spine", &"Chest", &"UpperChest"]:
		angles.append(_rig.skeleton.get_bone_pose_rotation(_rig.skeleton.find_bone(b)).get_angle())
	expect(angles[0] > 0.01 and angles[3] > angles[0], "a torso twist spreads over hips and spine, most in the chest")
	var chest_fwd: Vector3 = _rig.get_bone_transform(&"UpperChest").basis.x
	expect(absf(Vector2(chest_fwd.x, chest_fwd.z).angle() ) > 0.7, "the chest turns by the whole angle")
	expect(_rig.get_handle_position(&"LeftFoot").distance_to(lf) < 1e-3, "pinned feet stay while the torso twists")


func _check_jump() -> void:
	_load("red")
	var standing: float = _st.get_jump_estimate()[&"push"]
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	_rig.move_figure(Vector3(0.05, -0.3, 0))
	var crouch: Dictionary = _st.get_jump_estimate()
	expect(crouch[&"push"] > standing + 0.2 and crouch[&"height"] > 0.5, "a deep crouch gives a long push and a big jump (%.1f m)" % crouch[&"height"])
