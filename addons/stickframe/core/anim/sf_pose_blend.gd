@tool
class_name SFPoseBlend
extends RefCounted
## Inbetween of two poses (docs/ANIMATION_SYSTEM.md "Spacing and inbetweens").
##
## Rotations go along the shorter arc (quaternion slerp), so a limb never swings through the body.
## With a skeleton, each bone takes the shorter arc of its orientation in the body (not relative to
## its parent): when the upper arm swings far but the forearm and the weapon keep pointing the same
## way, they keep pointing that way through the inbetweens instead of spinning a full turn.
## The root moves in a straight line and turns along its own arc. Pins (contacts) that both poses
## have glide from one place to the other, so a foot pinned at the same spot in both keys stays
## planted through every inbetween; a pin only one side has holds until that side takes over.
## Weapon grips blend like bones: turn by slerp, slide and second-hand point linearly. Weapon
## stretch (#94) blends linearly. Each body part can move with its own inbetween mode ([SFEasing], #96).


## The pose [param t] of the way from [param a] to [param b] (0 = a, 1 = b). Pass the
## [param skeleton] the poses are for to blend orientations in the body (see the class notes);
## without it bones blend relative to their parents.
## [param times] (optional, from [method SFEasing.part_times]) gives each body part its own eased
## t; [param t] stays the raw share of the way, which times the second hand: it lets go at
## [param release_at] when only [param a] has it on the weapon, and reaches the weapon at
## [param catch_at] when only [param b] has it there (#96).
static func blend(a: SFPose, b: SFPose, t: float, skeleton: Skeleton3D = null, times: Dictionary = {},
		release_at: float = 0.3, catch_at: float = 0.7) -> SFPose:
	if a == null:
		return b.duplicate(true) as SFPose if b != null else SFPose.new()
	if b == null or t <= 0.0:
		return a.duplicate(true) as SFPose
	if t >= 1.0:
		return b.duplicate(true) as SFPose
	var whole: float = times.get(&"", t)
	var t_of := func(bone: StringName) -> float:
		return times.get(SFEasing.part_of(bone), whole) if not times.is_empty() else t
	var out := SFPose.new()
	var tf: float = times.get(SFEasing.FIGURE, whole)
	var qa: Quaternion = a.root.basis.get_rotation_quaternion()
	var qb: Quaternion = b.root.basis.get_rotation_quaternion()
	out.root = Transform3D(Basis(qa.slerp(qb, tf)), a.root.origin.lerp(b.root.origin, tf))
	out.bone_rotations = _blend_in_body(a, b, t_of, skeleton) if skeleton != null else _blend_rotations(a.bone_rotations, b.bone_rotations, t_of)
	var tw: float = times.get(SFEasing.WEAPON, whole)
	out.grip_rotations = _blend_rotations(a.grip_rotations, b.grip_rotations, func(_n: StringName) -> float: return tw)
	out.grip_slides = _blend_floats(a.grip_slides, b.grip_slides, tw, 0.0)
	out.weapon_stretch = _blend_floats(a.weapon_stretch, b.weapon_stretch, tw, 0.0)
	# The second hand: slides along the handle while both keys hold it; lets go or grabs on the way.
	for hand: StringName in a.grip_supports:
		if b.grip_supports.has(hand):
			out.grip_supports[hand] = lerpf(a.grip_supports[hand], b.grip_supports[hand], tw)
		else:
			out.grip_supports[hand] = a.grip_supports[hand]
			var off: float = _ramp(t, release_at, 1.0)
			if off > 0.0:
				out.grip_release[hand] = off
	for hand: StringName in b.grip_supports:
		if not a.grip_supports.has(hand):
			out.grip_supports[hand] = b.grip_supports[hand]
			var off: float = 1.0 - _ramp(t, 0.0, catch_at)
			if off > 0.0:
				out.grip_release[hand] = off
	for end: StringName in a.pins:
		out.pins[end] = a.pins[end].lerp(b.pins[end], t_of.call(end)) if b.pins.has(end) else a.pins[end]
	out.item_attachments = a.item_attachments.duplicate()
	out.detached_items = a.detached_items.duplicate()
	return out


## 0 before [param from], 1 after [param to], smooth in between (a step when they are equal).
static func _ramp(t: float, from: float, to: float) -> float:
	if to <= from:
		return 1.0 if t >= to else 0.0
	return smoothstep(from, to, t)


## Bones missing on one side are at rest there (identity on top of the rest rotation).
static func _blend_rotations(a: Dictionary[StringName, Quaternion], b: Dictionary[StringName, Quaternion], t_of: Callable) -> Dictionary[StringName, Quaternion]:
	var out: Dictionary[StringName, Quaternion] = {}
	var names: Dictionary = {}
	names.merge(a)
	names.merge(b)
	for name: StringName in names:
		var from: Quaternion = a.get(name, Quaternion.IDENTITY)
		var to: Quaternion = b.get(name, Quaternion.IDENTITY)
		var q: Quaternion = from.slerp(to, t_of.call(name)).normalized()
		if not q.is_equal_approx(Quaternion.IDENTITY):
			out[name] = q
	return out


static func _blend_floats(a: Dictionary[StringName, float], b: Dictionary[StringName, float], t: float, rest: float) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	var names: Dictionary = {}
	names.merge(a)
	names.merge(b)
	for name: StringName in names:
		out[name] = lerpf(a.get(name, rest), b.get(name, rest), t)
	return out


## Slerps every bone's orientation in skeleton space, then turns the result back into rotations on
## top of the rests. The bone named "Root" takes the pose's root rotation, like [SFPoseRig].
static func _blend_in_body(a: SFPose, b: SFPose, t_of: Callable, skeleton: Skeleton3D) -> Dictionary[StringName, Quaternion]:
	var count: int = skeleton.get_bone_count()
	var ga: Array[Quaternion] = _globals(a, skeleton)
	var gb: Array[Quaternion] = _globals(b, skeleton)
	var gt: Array[Quaternion] = []
	gt.resize(count)
	for i in count:
		gt[i] = ga[i].slerp(gb[i], t_of.call(StringName(skeleton.get_bone_name(i)))).normalized()
	var out: Dictionary[StringName, Quaternion] = {}
	for i in count:
		var name := StringName(skeleton.get_bone_name(i))
		if name == &"Root":
			continue
		var parent: int = skeleton.get_bone_parent(i)
		var local: Quaternion = gt[parent].inverse() * gt[i] if parent >= 0 else gt[i]
		var delta: Quaternion = (skeleton.get_bone_rest(i).basis.get_rotation_quaternion().inverse() * local).normalized()
		if not delta.is_equal_approx(Quaternion.IDENTITY):
			out[name] = delta
	return out


static func _globals(pose: SFPose, skeleton: Skeleton3D) -> Array[Quaternion]:
	var count: int = skeleton.get_bone_count()
	var out: Array[Quaternion] = []
	out.resize(count)
	var done: Array[bool] = []
	done.resize(count)
	for i in count:
		_global_of(i, pose, skeleton, out, done)
	return out


static func _global_of(i: int, pose: SFPose, skeleton: Skeleton3D, out: Array[Quaternion], done: Array[bool]) -> Quaternion:
	if done[i]:
		return out[i]
	var name := StringName(skeleton.get_bone_name(i))
	var local: Quaternion
	if name == &"Root":
		local = pose.root.basis.get_rotation_quaternion()
	else:
		local = skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * pose.bone_rotations.get(name, Quaternion.IDENTITY)
	var parent: int = skeleton.get_bone_parent(i)
	out[i] = (_global_of(parent, pose, skeleton, out, done) * local).normalized() if parent >= 0 else local
	done[i] = true
	return out[i]
