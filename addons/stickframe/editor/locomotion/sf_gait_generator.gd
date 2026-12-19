@tool
class_name SFGaitGenerator
extends RefCounted
## Makes one walk or run cycle of a character from [SFGaitParams] (#105, docs/ANIMATION_SYSTEM.md
## "Locomotion").
##
## The body travels forward along +X at a constant speed. Each foot stands on its footprint for
## [member SFGaitParams.duty] of the cycle and swings to the next one on an arc; the hips bob, the
## pelvis and the chest twist against each other, the torso leans and free arms swing against the
## legs. Every drawing is a key (contact, down, passing and up of each step are KEYs, the rest
## BREAKDOWNs), with the standing feet pinned, so a planted foot never slides and the clip can be
## measured exactly. The rig solves the legs, so joint limits and bend sides are the editor's own.

const UP := Vector3.UP
## Sideways axis of the body (the side view looks along it).
const SIDE := Vector3(0, 0, 1)
const FEET: Array[StringName] = [&"RightFoot", &"LeftFoot"]
## Leg reach kept when choosing the hip height: a leg never fully straight.
const REACH: float = 0.985
## Highest heel lift (degrees) a trailing foot may need to stay on the ground; the hips ride lower
## when a gait would need more.
const MAX_ROLL: float = 60.0


## A new cycle for [param character] made from [param params], measured.
static func generate(character: SFCharacter, params: SFGaitParams) -> SFGaitCycle:
	var model: Node3D = character.model.instantiate() as Node3D
	var rig: SFPoseRig = SFPoseRig.for_model(model, character.body)
	var cycle := SFGaitCycle.new()
	cycle.gait = params.gait
	cycle.params = params
	cycle.clip = make_clip(rig, character, params)
	SFGaitMeasure.measure(cycle, rig)
	model.free()
	return cycle


## Leg length of the rig's body: hip joint to ankle with the leg straight (rest), metres.
static func leg_length(rig: SFPoseRig) -> float:
	var saved: SFPose = rig.capture()
	rig.reset_all()
	var leg: float = rig.get_bone_transform(&"LeftUpperLeg").origin.distance_to(rig.get_bone_transform(&"LeftFoot").origin)
	rig.apply(saved)
	return leg


## Height of the ankle above the ground when the foot stands flat (the rest's ankle).
static func ground_ankle(rig: SFPoseRig) -> float:
	var saved: SFPose = rig.capture()
	rig.reset_all()
	var y: float = rig.get_bone_transform(&"LeftFoot").origin.y
	rig.apply(saved)
	return y


## The pose the cycle is built on: the character's rest pose (#75) without its pins, else the
## body's rest (arms hanging, legs straight).
static func base_pose(character: SFCharacter) -> SFPose:
	var pose: SFPose
	if character.rest_pose != null and character.rest_pose.pose != null:
		pose = character.rest_pose.pose.duplicate(true) as SFPose
	else:
		pose = SFPose.new()
	pose.pins.clear()
	pose.character = character.id
	return pose


static func make_clip(rig: SFPoseRig, character: SFCharacter, params: SFGaitParams) -> SFAnimation:
	var leg: float = leg_length(rig)
	var ankle_y: float = ground_ankle(rig)
	var base: SFPose = base_pose(character)
	rig.apply(base)
	var hips0: Vector3 = rig.get_bone_transform(&"Hips").origin
	var foot_z: Dictionary = {}
	var thigh_offset: Dictionary = {}
	var ball: Dictionary = {}
	for foot in FEET:
		var side: String = String(foot).replace("Foot", "")
		foot_z[foot] = rig.get_bone_transform(foot).origin.z * params.width
		thigh_offset[foot] = rig.get_bone_transform(StringName(side + "UpperLeg")).origin - hips0
	rig.reset_all()
	for foot in FEET:
		var side: String = String(foot).replace("Foot", "")
		var toes: Vector3 = rig.get_bone_transform(StringName(side + "Toes")).origin - rig.get_bone_transform(foot).origin
		ball[foot] = Vector3(toes.x, toes.y, 0.0)

	var step: float = params.step_length * leg
	var frames: int = maxi(roundi(params.get_cycle_time(leg) * params.rate), 4)
	var cycle_time: float = float(frames) / params.rate
	var speed: float = 2.0 * step / cycle_time
	var stance_travel: float = speed * params.duty * cycle_time
	var ahead: float = stance_travel * params.front_share
	var reach: float = REACH * leg
	var dz: float = absf(foot_z[&"LeftFoot"] - (hips0.z + thigh_offset[&"LeftFoot"].z))
	var top: float = hips0.y - params.crouch * leg
	var limit: float = ankle_y + sqrt(maxf(reach * reach - ahead * ahead - dz * dz, 0.0)) - thigh_offset[&"LeftFoot"].y
	var bob: float = params.hip_bob * leg
	# The leading leg reaches furthest at the contact; the hips may only be that high there.
	top = minf(top, limit + bob * 0.5 * (1.0 + cos(TAU * params.low_at)))
	# The trailing leg reaches furthest at the lift-off, with the heel up at most [constant MAX_ROLL].
	var behind: Vector3 = _rolled(Vector3(-(stance_travel - ahead), ankle_y, 0.0), ball[&"LeftFoot"], deg_to_rad(MAX_ROLL))
	var back_limit: float = behind.y + sqrt(maxf(reach * reach - behind.x * behind.x - dz * dz, 0.0)) - thigh_offset[&"LeftFoot"].y
	top = minf(top, back_limit + bob * 0.5 * (1.0 + cos(TAU * (fposmod(2.0 * params.duty, 1.0) - params.low_at))))
	var lift: float = params.foot_lift * leg
	var hip_at := func(t: float) -> Vector3:
		var step_phase: float = fposmod(2.0 * t / cycle_time, 1.0)
		return Vector3(hips0.x + speed * t, top - bob * 0.5 * (1.0 + cos(TAU * (step_phase - params.low_at))), hips0.z)
	# Where a standing foot is and how far its heel is up, [param since] seconds after its contact.
	var stance_at := func(foot: StringName, t: float, since: float) -> Array:
		var flat: Vector3 = Vector3((hip_at.call(t - since) as Vector3).x + ahead, ankle_y, foot_z[foot])
		var share: float = since / (params.duty * cycle_time)
		var angle: float = deg_to_rad(params.heel_off) * smoothstep(0.55, 1.0, share)
		var hip_joint: Vector3 = (hip_at.call(t) as Vector3) + thigh_offset[foot]
		angle = maxf(angle, _heel_for_reach(flat, ball[foot], hip_joint, reach))
		var toe: float = deg_to_rad(params.toe_up) * (1.0 - smoothstep(0.0, 0.15, share))
		return [_rolled(flat, ball[foot], angle), toe - angle]

	var anim := SFAnimation.new()
	anim.id = StringName("%s_%s" % [character.id, params.gait])
	anim.character = character.id
	anim.authoring_rate = params.rate
	anim.notes = "Generated %s cycle (#105): one cycle of two steps, starts at the right foot's contact." % params.gait
	var main: Dictionary = {}
	var half: float = frames / 2.0
	for s in [0.0, params.low_at, 0.5, 0.75]:
		main[roundi(s * half) % frames] = true
		main[roundi(half + s * half) % frames] = true
	for i in frames:
		var t: float = float(i) / params.rate
		var phase: float = t / cycle_time
		rig.apply(base)
		var hips: Vector3 = rig.get_bone_transform(&"Hips").origin
		rig.move_figure((hip_at.call(t) as Vector3) - hips)
		var swing: float = cos(TAU * phase)
		var tw: float = deg_to_rad(params.twist) * swing
		rig.rotate_bone_global(&"Hips", UP, tw)
		rig.rotate_bone_global(&"Spine", UP, -2.0 * tw)
		rig.rotate_bone_global(&"Spine", SIDE, -deg_to_rad(params.lean))
		_swing_arm(rig, &"Right", params.right_arm, params, -swing)
		_swing_arm(rig, &"Left", params.left_arm, params, swing)
		var targets: Dictionary = {}
		var standing: Array[StringName] = []
		for f in FEET.size():
			var foot: StringName = FEET[f]
			var psi: float = fposmod(phase - 0.5 * f, 1.0)
			var since: float = psi * cycle_time
			var placed: Array
			if psi < params.duty:
				placed = stance_at.call(foot, t, since)
				standing.append(foot)
			else:
				var stance_time: float = params.duty * cycle_time
				var lifted: float = since - stance_time
				var from: Array = stance_at.call(foot, t - lifted, stance_time)
				var to: Array = stance_at.call(foot, t + (cycle_time - since), 0.0)
				var s: float = lifted / ((1.0 - params.duty) * cycle_time)
				var along: float = 0.5 - 0.5 * cos(PI * s)
				var up: float = sin(PI * _warp(s, params.lift_peak_at))
				var p: Vector3 = (from[0] as Vector3).lerp(to[0], along)
				p.y += lift * up
				placed = [p, lerpf(from[1], to[1], along)]
			targets[foot] = placed
			rig.skeleton.set_bone_pose_rotation(rig.skeleton.find_bone(foot), Quaternion.IDENTITY)
		var pose: SFPose = rig.capture()
		pose.pins.clear()
		for foot in FEET:
			# Pitch the foot in the body's side plane; the pin keeps that orientation.
			var idx: int = rig.skeleton.find_bone(foot)
			var parent: Basis = rig.get_bone_transform(rig.skeleton.get_bone_name(rig.skeleton.get_bone_parent(idx))).basis.orthonormalized()
			var want: Basis = Basis(SIDE, targets[foot][1])
			pose.bone_rotations[foot] = (parent.inverse() * want).get_rotation_quaternion()
			pose.pins[foot] = targets[foot][0]
		rig.apply(pose)
		var key_pose: SFPose = rig.capture()
		for foot in FEET:
			if not standing.has(foot):
				key_pose.pins.erase(foot)
		key_pose.character = character.id
		var key := SFKey.new()
		key.frame = i
		key.pose = key_pose
		key.kind = SFKey.Kind.KEY if main.has(i) else SFKey.Kind.BREAKDOWN
		key.airborne = standing.is_empty()
		anim.add_key(key)
	var loop := SFMarker.new()
	loop.kind = &"loop"
	loop.frame = 0
	loop.end_frame = frames - 1
	anim.markers.append(loop)
	return anim


## Ankle of a foot standing flat at [param flat] after its heel lifts by [param angle] (radians),
## rolling over the ball ([param ball] = ball minus ankle, standing flat).
static func _rolled(flat: Vector3, ball: Vector3, angle: float) -> Vector3:
	if angle <= 0.0:
		return flat
	var pivot: Vector3 = flat + ball
	return pivot + Basis(SIDE, -angle) * (flat - pivot)


## Smallest heel lift (radians) that brings the ankle within [param reach] of [param hip_joint].
static func _heel_for_reach(flat: Vector3, ball: Vector3, hip_joint: Vector3, reach: float) -> float:
	if hip_joint.distance_to(flat) <= reach:
		return 0.0
	var lo: float = 0.0
	var hi: float = deg_to_rad(MAX_ROLL + 20.0)
	if hip_joint.distance_to(_rolled(flat, ball, hi)) > reach:
		return hi
	for _i in 24:
		var mid: float = 0.5 * (lo + hi)
		if hip_joint.distance_to(_rolled(flat, ball, mid)) > reach:
			lo = mid
		else:
			hi = mid
	return hi


## Turns a swinging arm [param amount] (-1 back .. 1 forward) of the swing about the shoulder and
## bends its elbow. A held arm keeps the base pose.
static func _swing_arm(rig: SFPoseRig, side: StringName, mode: SFGaitParams.Arm, params: SFGaitParams, amount: float) -> void:
	if mode != SFGaitParams.Arm.SWING:
		return
	rig.rotate_bone_global(StringName(side + "UpperArm"), SIDE, deg_to_rad(params.arm_swing) * amount)
	rig.rotate_bone_global(StringName(side + "LowerArm"), SIDE, deg_to_rad(params.elbow_bend))


## Maps 0..1 so that [param peak] lands on 0.5 (the top of the lift arc).
static func _warp(s: float, peak: float) -> float:
	if s < peak:
		return 0.5 * s / maxf(peak, 1e-6)
	return 0.5 + 0.5 * (s - peak) / maxf(1.0 - peak, 1e-6)
