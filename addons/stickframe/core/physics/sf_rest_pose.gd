@tool
class_name SFRestPose
extends SFVersionedResource
## The pose a character returns to and can hold indefinitely: after a get-up, after a hit, between
## moves (docs/PHYSICS.md §4.1, issue #75). Dawid 2026-12-15: knees slightly bent, never locked or
## deeply bent; arms and wrists slightly bent and loose; the neck holds the head 24/7.
## Joint names and conventions are those of SFMujocoModelBuilder (degrees, zero = standing straight,
## arms hanging). Values come from the MuJoCo prototype (tools/physics_proto/tuning.json "rest").

## The rest pose on the character's real body (core/model/bodies, MakeHuman), as posed in the Pose
## workspace: what the editor shows and what the physics will use once it runs on these bodies.
@export var pose: SFPose
## Upper body (spine, neck, arms, wrists) in degrees per joint of the MuJoCo prototype's generic
## body (SFMujocoModelBuilder). Joints left out stay at 0.
@export var upper: Dictionary[StringName, float] = {}
## Front (left) foot this far ahead of the back foot, m.
@export_range(0.0, 1.0, 0.01, "suffix:m") var stance_front: float = 0.1
## Feet this far apart sideways, m.
@export_range(0.0, 1.0, 0.01, "suffix:m") var stance_width: float = 0.24
## Knee bend the pelvis height is solved for, degrees.
@export_range(0.0, 90.0, 0.1) var knee_bend: float = 15.0
## Share of the full leg length the stance legs may stretch to while resting (the balance controller
## lowers the pelvis below this). 0.995 keeps the knees soft without sinking.
@export_range(0.8, 1.0, 0.001) var leg_reach: float = 0.995
## Joints whose load rests on a support instead of a muscle (red's sword lies on his shoulder, so
## the wrist gets no gravity feed-forward and the shoulder carries the blade).
@export var resting_on: Array[StringName] = []


func get_current_version() -> int:
	return 1


## Degrees for every joint in [param joint_names]: the upper body from [member upper], 0 elsewhere.
func get_upper(joint_names: PackedStringArray) -> Dictionary:
	var out := {}
	for n in joint_names:
		out[n] = upper.get(StringName(n), 0.0)
	return out


## Names of pose rules this rest pose breaks (empty = fine), from the limits in [param tuning].
## [param actual] is the held pose in degrees per joint (e.g. the last pose of an SFStabiliser run).
func check_pose(tuning: SFPhysicsTuning, actual: Dictionary) -> PackedStringArray:
	var bad := PackedStringArray()
	for s in ["l", "r"]:
		var k: float = actual.get("knee_%s" % s, 0.0)
		if k < tuning.rest_knee_min or k > tuning.rest_knee_max:
			bad.append("knee_%s %.1f deg outside %.0f-%.0f" % [s, k, tuning.rest_knee_min, tuning.rest_knee_max])
		var e: float = actual.get("el_" + s, 0.0)
		if e < tuning.rest_elbow_min:
			bad.append("el_%s %.1f deg: elbow locked straight" % [s, e])
		var w: String = "wr_y_" + s
		if not resting_on.has(StringName(w)) and absf(actual.get(w, 0.0)) > tuning.rest_wrist_max:
			bad.append("%s %.1f deg: wrist bent too far" % [w, actual.get(w, 0.0)])
	if absf(actual.get("nk_y", 0.0)) > tuning.rest_neck_max:
		bad.append("nk_y %.1f deg: head not neutral" % actual.get("nk_y", 0.0))
	return bad
