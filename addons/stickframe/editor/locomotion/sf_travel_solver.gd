@tool
class_name SFTravelSolver
extends RefCounted
## Fills the way from one key to the next with a walk or a run (#105 part 3, docs/ANIMATION_SYSTEM.md
## "Locomotion"). Writes proposed drawings into an [SFTravel]; never touches the keys.
##
## 1. Speed = the hips' distance / the time between the keys. The gait comes from the leg: below the
##    walk/run threshold (Froude [constant WALK_RUN_FROUDE]) a walk, above it a run, unless the
##    travel names one. Its numbers come from the character's locomotion library (the cycle's
##    parameters, else what was measured on a hand-made cycle).
## 2. Too much time for a walk: the travel's [member SFTravel.slack] (slower walk, walk then stand,
##    stand then walk). Too little for the run: longer, faster steps (anime cheat) and a warning.
## 3. Footsteps: the step count and which foot goes first are chosen so the steps come closest to
##    the gait's step length at that speed (longer when faster). The last two steps land exactly on
##    the goal key's feet; the ones before are spaced evenly along the way, each foot in its own
##    lane. A standing foot never moves (its heel may roll up over the ball, the ball stays).
## 4. Timing: the steps share the time evenly, each foot in the air for the gait's swing share.
## 5. Body: the keys' poses blend along the way (slow out of the start, slow into the goal); the hips
##    follow with the gait's bob and crouch, the pelvis and chest twist, the torso leans and free arms
##    swing against the legs, all fading in over the first step and out over the last. The hips
##    ride lower where a leg could not reach its foot otherwise. Legs are solved by the rig on the
##    planned footprints, so joint limits and bend sides are the editor's own.

const UP := Vector3.UP
const FEET: Array[StringName] = [&"RightFoot", &"LeftFoot"]
## Froude number where people switch from a walk to a run (about 0.5 on any leg).
const WALK_RUN_FROUDE: float = 0.5
## Gravity for the Froude number and the cadence (real gravity, like the cycles: Dawid 2026-12-19).
const GRAVITY: float = 9.81
## Faster than the run cycle by this much = anime cheat (warned).
const CHEAT_OVER: float = 1.15
## A walk slower than this Froude number looks like slow motion (warned).
const SLOW_FROUDE: float = 0.05
## A foot that moves less than this between the keys stays where it is (metres).
const MIN_STEP: float = 0.03
const MAX_STEPS: int = 64
## Leg reach kept: a leg is never fully straight.
const REACH: float = 0.985
## Facing that changes more than this between the keys is a turn (part 4), warned.
const TURN_WARN: float = 30.0
## How far the step length follows the speed: step ∝ speed^this (cadence takes the rest).
const STEP_SPEED_POWER: float = 0.5
## Longest time a foot stays in the air on a slow walk, as a share of the cycle's own swing.
const SLOW_SWING: float = 1.3
const MAX_ROLL: float = 60.0
## The last foot lands this long before the goal key at most (seconds).
const SETTLE: float = 0.12


## Solves [param travel] in [param anim] for [param character] using [param rig] (a rig of that
## character; left in some pose). [param feet_of] (SFPose) -> {foot: ankle} says which feet stand,
## like [method SFClipTiming.sample]; without it, pinned feet. Returns true when it made proposals.
static func solve(anim: SFAnimation, travel: SFTravel, character: SFCharacter, rig: SFPoseRig, feet_of: Callable = Callable()) -> bool:
	travel.proposed.clear()
	travel.swinging.clear()
	travel.warnings = PackedStringArray()
	travel.used_gait = &""
	travel.speed = 0.0
	travel.steps = 0
	var a: SFKey = anim.find_key(travel.from_key)
	var b: SFKey = _next_key(anim, a)
	if a == null or b == null:
		return _fail(travel, "Needs a key after this one to walk to.")
	travel.to_key = b.id
	travel.signature = SFTravel.signature_of(a, b)
	var gap: int = b.frame - a.frame
	if gap < 2:
		return _fail(travel, "Needs at least one frame between the keys.")
	if a.airborne or b.airborne:
		return _fail(travel, "Both keys must stand on the ground (a jump comes later).")
	var fa: Dictionary = SFFootStep.grounded_feet(a.pose, feet_of)
	var fb: Dictionary = SFFootStep.grounded_feet(b.pose, feet_of)
	for foot in FEET:
		if not fa.has(foot) or not fb.has(foot):
			return _fail(travel, "Both feet must stand on the ground in both keys.")

	var leg: float = SFGaitGenerator.leg_length(rig)
	var basis_a: Dictionary = _foot_bases(rig, a.pose)
	var hips_a: Vector3 = rig.get_bone_transform(&"Hips").origin
	# Ball of each foot (toe joint) in the foot's own space: the point a rising heel rolls over.
	var ball_local: Dictionary = {}
	for foot in FEET:
		ball_local[foot] = (basis_a[foot] as Basis).inverse() * (rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin - rig.get_bone_transform(foot).origin)
	var fwd_a: Vector3 = _facing(rig)
	var key_reach: Dictionary = _leg_reach(rig, leg)
	var basis_b: Dictionary = _foot_bases(rig, b.pose)
	var hips_b: Vector3 = rig.get_bone_transform(&"Hips").origin
	var reach_b: Dictionary = _leg_reach(rig, leg)
	for foot in FEET:
		key_reach[foot] = maxf(key_reach[foot], reach_b[foot])
	var fwd_b: Vector3 = _facing(rig)

	var way: Vector3 = _flat(hips_b - hips_a)
	var dist: float = way.length()
	var feet_move: float = maxf(_flat(fb[&"LeftFoot"] - fa[&"LeftFoot"]).length(), _flat(fb[&"RightFoot"] - fa[&"RightFoot"]).length())
	if feet_move < MIN_STEP:
		return _fail(travel, "The feet stay where they are: the plain inbetweens do this.")
	var dir: Vector3 = way / dist if dist > 1e-4 else _flat((fb[&"LeftFoot"] + fb[&"RightFoot"]) - (fa[&"LeftFoot"] + fa[&"RightFoot"])).normalized()
	var fwd: Vector3 = fwd_a
	if dir.dot(fwd_a) < -0.3:
		travel.warnings.append("Walks backwards: back steps and turns come later; the feet still land on the goal.")
	if rad_to_deg(fwd_a.angle_to(fwd_b)) > TURN_WARN:
		travel.warnings.append("Turns %d° on the way: turning steps come later." % roundi(rad_to_deg(fwd_a.angle_to(fwd_b))))
	var side: Vector3 = fwd.cross(UP).normalized()

	var seconds: float = gap / float(maxi(anim.authoring_rate, 1))
	var need: float = maxf(dist, feet_move * 0.5) / seconds
	var froude: float = need * need / (GRAVITY * leg)
	var gait: StringName = travel.gait if not travel.gait.is_empty() else (&"walk" if froude < WALK_RUN_FROUDE else &"run")
	var params: SFGaitParams = _params(character, gait, leg)
	var comfort: float = _comfort_speed(character, gait, params, leg)
	travel.used_gait = gait

	# The time window the body moves in.
	var t0: float = 0.0
	var t1: float = seconds
	if gait == &"walk" and need < comfort * 0.9:
		match travel.slack:
			SFTravel.Slack.WALK_THEN_STAND:
				t1 = minf(seconds, maxf(dist, feet_move * 0.5) / comfort)
				travel.warnings.append("More time than the walk needs: walks, then stands for %.2f s." % (seconds - t1))
			SFTravel.Slack.STAND_THEN_WALK:
				t0 = maxf(0.0, seconds - maxf(dist, feet_move * 0.5) / comfort)
				travel.warnings.append("More time than the walk needs: stands for %.2f s, then walks." % t0)
			_:
				if froude < SLOW_FROUDE:
					travel.warnings.append("Very slow walk (%.2f m/s): pick walk then stand, or stand then walk?" % need)
	if gait == &"walk" and froude > WALK_RUN_FROUDE * 1.2:
		travel.warnings.append("Too fast for a walk (%.2f m/s): steps get long and quick." % need)
	var fastest: float = _comfort_speed(character, &"run", _params(character, &"run", leg), leg)
	if need > fastest * CHEAT_OVER:
		travel.warnings.append("Faster than %s runs (%.1f m/s, run %.1f m/s): anime cheat with longer, faster steps." % [character.id if character != null else "the character", need, fastest])
	var window: float = maxf(t1 - t0, 1e-3)
	var moving: float = maxf(dist, feet_move * 0.5) / window
	travel.speed = moving

	# Footsteps.
	var base_step: float = params.step_length * leg
	var want: float = clampf(base_step * pow(maxf(moving, 0.01) / maxf(comfort, 0.01), STEP_SPEED_POWER), 0.2 * leg, 2.4 * leg)
	var plan: Dictionary = _plan_steps(fa, fb, hips_a, dir, want)
	if plan.is_empty():
		return _fail(travel, "No way to place the steps.")
	var steps: Array[Dictionary] = plan[&"steps"]
	var n: int = steps.size()
	travel.steps = n

	# Timing: n steps, each foot in the air for the gait's swing share of a cycle.
	var share: float = clampf(2.0 * (1.0 - params.duty), 0.3, 1.6)
	# The last foot lands a moment before the goal key, so the goal pose is reached standing.
	var settle: float = minf(SETTLE, window * 0.15)
	var step_window: float = window - settle
	var period: float = step_window / (n - 1 + share)
	var swing: float = share * period
	var natural_swing: float = (1.0 - params.duty) * 2.0 * base_step / maxf(comfort, 0.01)
	if swing > natural_swing * SLOW_SWING:
		swing = minf(natural_swing * SLOW_SWING, step_window)
		period = (step_window - swing) / (n - 1) if n > 1 else step_window
	for k in n:
		var lift: float = t0 + k * period
		if n == 1:
			lift = t0 + (step_window - swing) * 0.5
		steps[k][&"lift"] = lift
		steps[k][&"land"] = lift + swing
	var lift_h: float = params.foot_lift * leg

	var bob: float = params.hip_bob * leg
	var crouch: float = params.crouch * leg
	var arm_l: SFGaitParams.Arm = _arm(travel.left_arm, params.left_arm)
	var arm_r: SFGaitParams.Arm = _arm(travel.right_arm, params.right_arm)
	var progress: Callable = _support_progress(steps, fa, basis_a, basis_b, params, lift_h, 2.0 * want, hips_a, dir, seconds, period)

	for i in range(1, gap):
		var t: float = i / float(maxi(anim.authoring_rate, 1))
		var prog: float = progress.call(t)
		var ramp: float = minf(smoothstep(t0, t0 + period, t), 1.0 - smoothstep(t1 - period, t1, t))
		var pose: SFPose = SFPoseBlend.blend(a.pose, b.pose, prog, rig.skeleton)
		pose.pins.clear()
		rig.apply(pose)
		# Hips: along the way with the keys, lower by the crouch and the bob while walking.
		var last_land: float = -INF
		for s in steps:
			if s[&"land"] <= t:
				last_land = maxf(last_land, s[&"land"])
		var phase: float = clampf((t - last_land) / maxf(period, 1e-3), 0.0, 1.0) if last_land > -INF else 0.5
		var target: Vector3 = hips_a.lerp(hips_b, prog)
		target.y -= ramp * (crouch + bob * 0.5 * (1.0 + cos(TAU * (phase - params.low_at))))
		rig.move_figure(target - rig.get_bone_transform(&"Hips").origin)
		# Feet first (the arms and the twist follow the legs).
		var feet: Dictionary = {}
		var standing: Array[StringName] = []
		for foot in FEET:
			var state: Dictionary = _foot_at(foot, t, steps, fa, basis_a, basis_b, params, lift_h, 2.0 * want, ramp)
			feet[foot] = state
			if not state[&"swing"]:
				standing.append(foot)
		var swing_amount: float = clampf((_along(feet[&"RightFoot"][&"pos"], hips_a, dir) - _along(feet[&"LeftFoot"][&"pos"], hips_a, dir)) / maxf(want, 0.05), -1.0, 1.0) * ramp
		var tw: float = deg_to_rad(params.twist) * swing_amount
		rig.rotate_bone_global(&"Hips", UP, tw)
		rig.rotate_bone_global(&"Spine", UP, -2.0 * tw)
		rig.rotate_bone_global(&"Spine", side, -deg_to_rad(params.lean) * ramp)
		_swing_arm(rig, &"Right", arm_r, params, -swing_amount, side, ramp)
		_swing_arm(rig, &"Left", arm_l, params, swing_amount, side, ramp)
		# A standing foot rolls up over the ball when its leg can't reach it flat; then the hips
		# ride lower for any foot still out of reach.
		var drop: float = 0.0
		for foot in FEET:
			var state: Dictionary = feet[foot]
			var hip_joint: Vector3 = rig.get_bone_transform(StringName(String(foot).replace("Foot", "UpperLeg"))).origin
			var ball: Vector3 = (state[&"basis"] as Basis) * (ball_local[foot] as Vector3)
			var reach: float = key_reach[foot]
			# Only a foot behind the hips rolls up; one in front lands on its heel and the hips drop.
			if not state[&"swing"] and _flat(state[&"flat"] - hip_joint).dot(fwd) < 0.0:
				var roll: float = maxf(state[&"roll"], _heel_for_reach(state[&"flat"], ball, hip_joint, reach, side))
				state[&"roll"] = roll
				state[&"pos"] = _rolled(state[&"flat"], ball, roll, side)
			elif not state[&"swing"]:
				state[&"pos"] = _rolled(state[&"flat"], ball, state[&"roll"], side)
			var p: Vector3 = state[&"pos"]
			if state[&"swing"]:
				# A swinging foot out of reach goes as far as the leg allows (the rig never
				# over-stretches towards it).
				if p.distance_to(hip_joint) > reach:
					state[&"pos"] = hip_joint + (p - hip_joint).normalized() * reach
				continue
			var horiz: float = Vector2(hip_joint.x - p.x, hip_joint.z - p.z).length()
			if horiz < reach:
				drop = maxf(drop, (hip_joint.y - p.y) - sqrt(reach * reach - horiz * horiz))
			else:
				drop = maxf(drop, hip_joint.y - p.y)
		if drop > 0.0:
			rig.move_figure(Vector3(0, -drop, 0))
		for foot in FEET:
			rig.skeleton.set_bone_pose_rotation(rig.skeleton.find_bone(foot), rig.skeleton.get_bone_rest(rig.skeleton.find_bone(foot)).basis.get_rotation_quaternion())
		var out: SFPose = rig.capture()
		out.pins.clear()
		for foot in FEET:
			var state: Dictionary = feet[foot]
			var idx: int = rig.skeleton.find_bone(foot)
			var parent: Basis = rig.get_bone_transform(rig.skeleton.get_bone_name(rig.skeleton.get_bone_parent(idx))).basis.orthonormalized()
			var goal: Basis = Basis(side, state[&"pitch"] - state[&"roll"]) * (state[&"basis"] as Basis)
			var local: Quaternion = (parent.inverse() * goal).get_rotation_quaternion()
			out.bone_rotations[foot] = (rig.skeleton.get_bone_rest(idx).basis.get_rotation_quaternion().inverse() * local).normalized()
			out.pins[foot] = state[&"pos"]
		rig.apply(out)
		var key := SFKey.new()
		key.frame = a.frame + i
		key.kind = SFKey.Kind.BREAKDOWN
		key.hold = a.hold
		key.pose = rig.capture()
		key.pose.character = a.pose.character
		key.airborne = standing.is_empty()
		travel.proposed.append(key)
		var up := PackedStringArray()
		for foot in FEET:
			if feet[foot][&"swing"]:
				up.append(String(foot))
		travel.swinging.append(up)
	return true


## The keys a travel's proposals become: breakdowns, feet in the air unpinned.
static func accepted_keys(travel: SFTravel) -> Array[SFKey]:
	var out: Array[SFKey] = []
	for i in travel.proposed.size():
		var key: SFKey = travel.proposed[i].duplicate(true) as SFKey
		if i < travel.swinging.size():
			for foot in travel.swinging[i]:
				key.pose.pins.erase(StringName(foot))
		out.append(key)
	return out


# --- Plan -----------------------------------------------------------------------------------------

## Steps from feet [param fa] to [param fb]: {steps: [{foot, from, to}]}. Tries both feet first and
## every step count, keeps the one whose steps come closest to [param want] metres apart.
static func _plan_steps(fa: Dictionary, fb: Dictionary, origin: Vector3, dir: Vector3, want: float) -> Dictionary:
	var rear: StringName = FEET[0] if _along(fa[FEET[0]], origin, dir) < _along(fa[FEET[1]], origin, dir) else FEET[1]
	var best: Dictionary = {}
	var best_cost: float = INF
	for first: StringName in [rear, _other(rear)]:
		for n in range(1, MAX_STEPS + 1):
			var plan: Dictionary = _plan(first, n, fa, fb, origin, dir)
			if plan.is_empty():
				continue
			var cost: float = 0.0
			for s: float in plan[&"spacing"]:
				cost += (s - want) * (s - want)
			cost /= maxf(plan[&"spacing"].size(), 1)
			if first != rear:
				cost += 1e-4
			if cost < best_cost:
				best_cost = cost
				best = plan
	return best


static func _plan(first: StringName, n: int, fa: Dictionary, fb: Dictionary, origin: Vector3, dir: Vector3) -> Dictionary:
	var second: StringName = _other(first)
	var seq: Array[StringName] = []
	for k in n:
		seq.append(first if k % 2 == 0 else second)
	var count: Dictionary = {first: 0, second: 0}
	for f in seq:
		count[f] += 1
	for f: StringName in [first, second]:
		if count[f] == 0 and _flat(fb[f] - fa[f]).length() >= MIN_STEP:
			return {}
	# Contacts along the way: the second foot where it starts, then each step's landing. The last
	# two landings are the goal's feet; the ones before are spaced evenly from the start.
	var c0: float = _along(fa[second], origin, dir)
	var along: Array[float] = []
	for k in n:
		if k >= n - 2:
			along.append(_along(fb[seq[k]], origin, dir))
		else:
			var end: float = _along(fb[seq[n - 2]], origin, dir)
			along.append(lerpf(c0, end, (k + 1) / float(n - 1)))
	var spacing: Array[float] = []
	var prev: float = c0
	var last_counted: int = n - 1 if n >= 2 else n
	for k in n:
		if k < last_counted:
			spacing.append(along[k] - prev)
		prev = along[k]
	var steps: Array[Dictionary] = []
	var done: Dictionary = {first: 0, second: 0}
	var at: Dictionary = {first: fa[first], second: fa[second]}
	for k in n:
		var f: StringName = seq[k]
		done[f] += 1
		var u: float = done[f] / float(count[f])
		var rest_a: Vector3 = _rest(fa[f], origin, dir)
		var rest_b: Vector3 = _rest(fb[f], origin, dir)
		var to: Vector3 = fb[f] if done[f] == count[f] else origin + dir * along[k] + rest_a.lerp(rest_b, u)
		# Never a step backwards along the way.
		if _along(to, origin, dir) < _along(at[f], origin, dir) - MIN_STEP:
			return {}
		steps.append({&"foot": f, &"from": at[f], &"to": to, &"index": done[f], &"count": count[f]})
		at[f] = to
	return {&"steps": steps, &"spacing": spacing}


# --- Feet -----------------------------------------------------------------------------------------

## Where [param foot] is at [param t]: {pos, flat (its spot standing flat), basis (flat
## orientation), pitch (toes up), roll (heel up), swing}. [param stride] = how far a foot moves in
## one of its steps at the planned step length (two step lengths).
static func _foot_at(foot: StringName, t: float, steps: Array[Dictionary], fa: Dictionary, basis_a: Dictionary,
		basis_b: Dictionary, params: SFGaitParams, lift_h: float, stride: float, ramp: float) -> Dictionary:
	var own: Array[Dictionary] = []
	for s in steps:
		if s[&"foot"] == foot:
			own.append(s)
	var spot: Vector3 = fa[foot]
	var done: int = 0
	var landed_at: float = -INF
	for j in own.size():
		var s: Dictionary = own[j]
		var qa: Quaternion = (basis_a[foot] as Basis).get_rotation_quaternion()
		var qb: Quaternion = (basis_b[foot] as Basis).get_rotation_quaternion()
		if t < s[&"lift"]:
			# Standing on [param spot] until this lift: the heel rolls up before it leaves.
			var stand: float = s[&"lift"] - maxf(landed_at, s[&"lift"] - (s[&"land"] - s[&"lift"]) * 1.5)
			var share: float = clampf(1.0 - (s[&"lift"] - t) / maxf(stand, 1e-3), 0.0, 1.0)
			var roll: float = deg_to_rad(params.heel_off) * smoothstep(0.55, 1.0, share) * ramp
			return {&"pos": spot, &"flat": spot, &"basis": Basis(qa.slerp(qb, done / float(own.size()))), &"pitch": _toe(params, t, landed_at, s[&"lift"], ramp), &"roll": roll, &"swing": false}
		if t < s[&"land"]:
			var raw: float = (t - s[&"lift"]) / maxf(s[&"land"] - s[&"lift"], 1e-4)
			var along: float = 0.5 - 0.5 * cos(PI * raw)
			var p: Vector3 = (s[&"from"] as Vector3).lerp(s[&"to"], along)
			# A shorter step lifts the foot less, a longer one more.
			var height: float = lift_h * clampf(_flat((s[&"to"] as Vector3) - s[&"from"]).length() / maxf(stride, 1e-3), 0.5, 1.5)
			p.y += height * SFFootStep.arc(raw, params.lift_peak_at)
			var q: Quaternion = qa.slerp(qb, (done + along) / float(own.size()))
			return {&"pos": p, &"flat": p, &"basis": Basis(q), &"pitch": 0.0, &"roll": 0.0, &"swing": true}
		spot = s[&"to"]
		done += 1
		landed_at = s[&"land"]
	return {&"pos": spot, &"flat": spot, &"basis": basis_b[foot], &"pitch": _toe(params, t, landed_at, INF, ramp), &"roll": 0.0, &"swing": false}


## Toes up just after a heel strike, settling flat.
static func _toe(params: SFGaitParams, t: float, landed_at: float, next_lift: float, ramp: float) -> float:
	if landed_at == -INF:
		return 0.0
	var stance: float = minf(next_lift - landed_at, 0.6) if next_lift < INF else 0.6
	return deg_to_rad(params.toe_up) * (1.0 - smoothstep(0.0, 0.15, (t - landed_at) / maxf(stance, 1e-3))) * ramp


## How far each leg may reach on the rig as it is: [constant REACH] of the leg, or more when the key
## itself has the leg straighter.
static func _leg_reach(rig: SFPoseRig, leg: float) -> Dictionary:
	var out: Dictionary = {}
	for foot in FEET:
		var hip: Vector3 = rig.get_bone_transform(StringName(String(foot).replace("Foot", "UpperLeg"))).origin
		out[foot] = maxf(REACH * leg, hip.distance_to(rig.get_bone_transform(foot).origin) + 1e-4)
	return out


## Global orientation of each foot in [param pose] (left applied on the rig).
static func _foot_bases(rig: SFPoseRig, pose: SFPose) -> Dictionary:
	rig.apply(pose)
	var out: Dictionary = {}
	for foot in FEET:
		out[foot] = rig.get_bone_transform(foot).basis.orthonormalized()
	return out


## Way the feet point on the rig as it is (flat, normalised).
static func _facing(rig: SFPoseRig) -> Vector3:
	var sum := Vector3.ZERO
	for foot in FEET:
		sum += _flat(rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin - rig.get_bone_transform(foot).origin)
	return sum.normalized() if sum.length() > 1e-4 else Vector3.RIGHT


## Ankle of a foot standing flat at [param flat] after its heel lifts by [param angle] (radians),
## rolling over the ball ([param ball] = ball minus ankle standing flat).
static func _rolled(flat: Vector3, ball: Vector3, angle: float, side: Vector3) -> Vector3:
	if angle <= 0.0:
		return flat
	var pivot: Vector3 = flat + ball
	return pivot + Basis(side, -angle) * (flat - pivot)


static func _heel_for_reach(flat: Vector3, ball: Vector3, hip_joint: Vector3, reach: float, side: Vector3) -> float:
	if hip_joint.distance_to(flat) <= reach:
		return 0.0
	var lo: float = 0.0
	var hi: float = deg_to_rad(MAX_ROLL)
	if hip_joint.distance_to(_rolled(flat, ball, hi, side)) > reach:
		return hi
	for _i in 24:
		var mid: float = 0.5 * (lo + hi)
		if hip_joint.distance_to(_rolled(flat, ball, mid, side)) > reach:
			lo = mid
		else:
			hi = mid
	return hi


# --- Body -----------------------------------------------------------------------------------------

static func _swing_arm(rig: SFPoseRig, arm: StringName, mode: SFGaitParams.Arm, params: SFGaitParams, amount: float, side: Vector3, ramp: float) -> void:
	if mode != SFGaitParams.Arm.SWING:
		return
	rig.rotate_bone_global(StringName(arm + "UpperArm"), side, deg_to_rad(params.arm_swing) * amount)
	rig.rotate_bone_global(StringName(arm + "LowerArm"), side, deg_to_rad(params.elbow_bend) * ramp)


static func _arm(choice: SFTravel.Arm, cycle: SFGaitParams.Arm) -> SFGaitParams.Arm:
	match choice:
		SFTravel.Arm.SWING:
			return SFGaitParams.Arm.SWING
		SFTravel.Arm.HOLD:
			return SFGaitParams.Arm.HOLD
	return cycle


## How far along the way the body is at a time (0..1): it follows the middle of the feet, smoothed
## over one step ([param period]), so the hips stay over the support and speed up and slow down with
## the first and the last steps.
static func _support_progress(steps: Array[Dictionary], fa: Dictionary, basis_a: Dictionary, basis_b: Dictionary,
		params: SFGaitParams, lift_h: float, stride: float, origin: Vector3, dir: Vector3, seconds: float, period: float) -> Callable:
	var dt: float = 1.0 / 240.0
	var count: int = ceili(seconds / dt) + 1
	var mid := PackedFloat32Array()
	mid.resize(count)
	for i in count:
		var t: float = minf(i * dt, seconds)
		var sum: float = 0.0
		for foot in FEET:
			sum += _along(_foot_at(foot, t, steps, fa, basis_a, basis_b, params, lift_h, stride, 0.0)[&"pos"], origin, dir)
		mid[i] = sum * 0.5
	var half: int = maxi(roundi(period * 0.5 / dt), 1)
	var smooth := PackedFloat32Array()
	smooth.resize(count)
	for i in count:
		var sum: float = 0.0
		for j in range(i - half, i + half + 1):
			sum += mid[clampi(j, 0, count - 1)]
		smooth[i] = sum / (2 * half + 1)
	var lo: float = smooth[0]
	var span: float = smooth[count - 1] - lo
	return func(t: float) -> float:
		if absf(span) < 1e-5:
			return clampf(t / seconds, 0.0, 1.0)
		var x: float = clampf(t / dt, 0.0, count - 1.0)
		var i: int = mini(floori(x), count - 2)
		return clampf((lerpf(smooth[i], smooth[i + 1], x - i) - lo) / span, 0.0, 1.0)


# --- Library --------------------------------------------------------------------------------------

## Parameters of [param gait] for [param character]: the cycle's own, or ones rebuilt from a
## hand-made cycle's measurements, or the default preset.
static func _params(character: SFCharacter, gait: StringName, leg: float) -> SFGaitParams:
	var cycle: SFGaitCycle = character.locomotion.find(gait) if character != null and character.locomotion != null else null
	if cycle != null and cycle.params != null:
		return cycle.params
	var p: SFGaitParams = SFGaitParams.make_run() if gait == &"run" else SFGaitParams.make_walk()
	if cycle != null and cycle.leg_length > 0.0:
		var l: float = cycle.leg_length
		p.step_length = cycle.step_length / l
		p.duty = cycle.duty
		p.foot_lift = cycle.foot_lift / l
		p.hip_bob = cycle.hip_bob / l
		p.froude = cycle.speed * cycle.speed / (GRAVITY * l)
	return p


static func _comfort_speed(character: SFCharacter, gait: StringName, params: SFGaitParams, leg: float) -> float:
	var cycle: SFGaitCycle = character.locomotion.find(gait) if character != null and character.locomotion != null else null
	if cycle != null and cycle.speed > 0.0 and cycle.leg_length > 0.0:
		return cycle.speed * sqrt(leg / cycle.leg_length)
	return params.get_speed(leg)


# --- Helpers --------------------------------------------------------------------------------------

static func _next_key(anim: SFAnimation, a: SFKey) -> SFKey:
	if a == null:
		return null
	for key in anim.keys:
		if key != null and key.pose != null and key.frame > a.frame:
			return key
	return null


static func _fail(travel: SFTravel, text: String) -> bool:
	travel.proposed.clear()
	travel.swinging.clear()
	travel.warnings.append(text)
	return false


static func _other(foot: StringName) -> StringName:
	return FEET[1] if foot == FEET[0] else FEET[0]


static func _along(p: Vector3, origin: Vector3, dir: Vector3) -> float:
	return _flat(p - origin).dot(dir)


static func _rest(p: Vector3, origin: Vector3, dir: Vector3) -> Vector3:
	return p - origin - dir * _along(p, origin, dir)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
