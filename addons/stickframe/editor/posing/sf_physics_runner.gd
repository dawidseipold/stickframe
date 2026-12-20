@tool
class_name SFPhysicsRunner
extends RefCounted
## Builds and runs a clip's physics layer ([SFPhysicsPass], #21) on a posed figure, so the Pose
## workspace and the sprite bake (#173) simulate it the same way: weapon inertia and arm strength
## from the figure, the floor and plane contacts stopping a weapon (#53), balance from the centre of
## mass (#20).


## A pass for [param clip] run to its end, or null when the clip has no physics to do.
## [param sample] gives the keyed pose (no holds) at a fractional frame: (float) -> SFPose.
## The rig is left in some pose of the clip.
static func run(clip: SFAnimation, rig: SFPoseRig, grips: SFGripRig, statics: SFPoseStatics,
		sample: Callable, surface_depth: float) -> SFPhysicsPass:
	if clip == null or clip.physics == null or rig == null:
		return null
	var pass_ := SFPhysicsPass.new(clip.physics)
	if statics != null:
		for hand: StringName in statics.weapon_mass:
			pass_.weapons[hand] = statics.get_weapon_inertia(hand)
		# The wrist's weaker (radial) side and the elbow, with the character's strength multiplier.
		pass_.weapon_strength[&"Hand"] = statics.tuning.get_strength(&"wrist")
		pass_.weapon_strength[&"LowerArm"] = statics.tuning.get_strength(&"elbow")
	if grips != null and not grips.get_hands().is_empty():
		pass_.weapon_low = func(pose: SFPose) -> Dictionary:
			rig.apply(pose)
			grips.apply_from(pose)
			var out: Dictionary = {}
			for hand: StringName in grips.get_hands():
				var ends: Array[Vector3] = grips.get_weapon_ends(hand)
				var clear: float = minf(ends[0].y, ends[1].y)
				# Walls and other planes placed as contacts (#118) stop it too.
				for end in ends:
					clear = minf(clear, plane_clearance(clip, end, surface_depth))
				out[hand] = clear
			return out
	var balance_of := Callable()
	if statics != null:
		var margin: float = clip.physics.balance_margin
		balance_of = func(pose: SFPose) -> Dictionary:
			rig.apply(pose)
			if grips != null:
				grips.apply_from(pose)
			return statics.balance_shift(margin)
	pass_.run(clip, sample, balance_of)
	return pass_


## Distance of [param p] in front of the nearest plane contact of [param clip] (INF when none);
## points less than [param surface_depth] behind count, so the far side of a thin wall is free.
static func plane_clearance(clip: SFAnimation, p: Vector3, surface_depth: float) -> float:
	var clear: float = INF
	if clip == null:
		return clear
	for c in clip.contacts:
		if c == null or c.kind != SFContact.Kind.PLANE:
			continue
		var local: Vector3 = c.transform.affine_inverse() * p
		if c.size.x > 0.0 and absf(local.x) > c.size.x * 0.5:
			continue
		if c.size.y > 0.0 and absf(local.z) > c.size.y * 0.5:
			continue
		var d: float = (p - c.transform.origin).dot(c.normal_at(p))
		if d > -surface_depth:
			clear = minf(clear, d)
	return clear
