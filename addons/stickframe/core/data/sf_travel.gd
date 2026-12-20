@tool
class_name SFTravel
extends SFVersionedResource
## A walk or run that fills the way from one key to the next (#105 part 3, docs/ANIMATION_SYSTEM.md
## "Locomotion").
##
## The animator keys the start and the goal; the travel solver ([code]SFTravelSolver[/code], editor)
## picks the gait from the speed the two keys ask for, plans the footsteps so the last one lands on
## the goal key's feet and writes one proposed drawing per frame between the keys into
## [member proposed]. Proposals never replace keys: they play (and bake) in place of the plain
## inbetweens while they match the keys, and the animator keeps them as breakdowns or removes them.

## What happens when there is more time than the gait needs (Dawid 2026-12-19: the animator
## chooses).
enum Slack {
	## Walk slower so the whole time is used.
	SLOWER,
	## Walk at the comfortable speed, then stand in the goal pose.
	WALK_THEN_STAND,
	## Stand in the start pose, then walk at the comfortable speed.
	STAND_THEN_WALK,
}

## How an arm moves on the way (Dawid 2026-12-19: per character, overridable per segment).
enum Arm {
	## As the character's walk cycle says (a hand that holds something doesn't swing).
	CHARACTER,
	SWING,
	HOLD,
}

## Id of the key the travel starts from ([member SFKey.id]).
@export var from_key: int = 0
## Id of the key it goes to (the next key when it was solved). A travel whose next key is another
## one no longer applies until it is recomputed.
@export var to_key: int = 0
## Gait to use: empty = chosen by speed (walk below the leg's walk/run threshold, run above).
@export var gait: StringName = &""
@export var slack: Slack = Slack.SLOWER
@export var left_arm: Arm = Arm.CHARACTER
@export var right_arm: Arm = Arm.CHARACTER
## The hips move so the balance point stays over the standing feet (#105 part 6): sway over the
## standing foot, no tipping.
@export var balance: bool = true

@export_group("Result")
## One proposed drawing per frame strictly between the two keys, in order (kind BREAKDOWN).
@export var proposed: Array[SFKey] = []
## Feet in the air on each proposed drawing (parallel to [member proposed]); kept as breakdowns
## their pins are taken away, like in the walk cycles.
@export var swinging: Array[PackedStringArray] = []
## The gait used.
@export var used_gait: StringName = &""
## Speed along the way, m/s, and how many steps.
@export var speed: float = 0.0
@export var steps: int = 0
## Problems and choices to show (too fast, too slow, turning, feet not on the ground...).
@export var warnings: PackedStringArray = PackedStringArray()
## Fingerprint of the two keys when solved ([method signature_of]); different = the keys changed.
@export var signature: int = 0
@export_group("")


func get_current_version() -> int:
	return 1


## Whether the proposals fit keys [param a] → [param b] as they are now.
func is_current(a: SFKey, b: SFKey) -> bool:
	return a != null and b != null and a.id == from_key and b.id == to_key \
		and proposed.size() == b.frame - a.frame - 1 and signature == signature_of(a, b)


## A number that changes when the frames or the poses of keys [param a] and [param b] change.
## Values are rounded to 0.01 mm / 0.001°, so saving and loading the clip keeps it.
static func signature_of(a: SFKey, b: SFKey) -> int:
	var parts: Array = [a.frame, b.frame]
	for pose: SFPose in [a.pose, b.pose]:
		if pose == null:
			parts.append(null)
			continue
		parts.append(_snap(pose.root.origin))
		parts.append(_snap(pose.root.basis.get_rotation_quaternion()))
		for dict: Dictionary in [pose.bone_rotations, pose.pins, pose.grip_rotations, pose.grip_supports]:
			var names: Array = dict.keys()
			names.sort()
			for n: Variant in names:
				parts.append(n)
				parts.append(_snap(dict[n]))
	return hash(var_to_str(parts))


static func _snap(v: Variant) -> Variant:
	if v is Vector3:
		return Vector3((v as Vector3).x, (v as Vector3).y, (v as Vector3).z).snappedf(1e-5)
	if v is Quaternion:
		var q: Quaternion = v
		if q.w < 0.0:
			q = -q
		return Vector4(q.x, q.y, q.z, q.w).snappedf(1e-5)
	if v is float:
		return snappedf(v, 1e-5)
	return v
