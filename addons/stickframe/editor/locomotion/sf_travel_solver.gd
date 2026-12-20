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
## Most a foot turns in one step (degrees); a bigger turn takes more steps.
const MAX_TURN_STEP: float = 100.0
## A foot that turns less than this between the keys doesn't need a step for it (degrees).
const MIN_TURN: float = 15.0
## Starting and stopping (#105 part 4): the first steps from standing and the last before the goal
## are shorter, as shares of a full step.
const START_STEPS: PackedFloat32Array = [0.55, 0.85]
const STOP_STEPS: PackedFloat32Array = [0.8]
## Highest a step up or down may be, in leg lengths, whatever the body allows; see
## [method step_limit].
const MAX_STEP_UP: float = 0.6
## Hip flexion used for the highest step (degrees): the thigh lifted about level.
const STEP_HIP_FLEX: float = 95.0
## A height change steeper than this (rise over run) is a step, not a slope: the feet stay level
## until the edge, half-way along the way.
const STEP_SLOPE: float = 0.1
## How far the step length follows the speed: step ∝ speed^this (cadence takes the rest).
const STEP_SPEED_POWER: float = 0.5
## Longest time a foot stays in the air on a slow walk, as a share of the cycle's own swing.
const SLOW_SWING: float = 1.3
const MAX_ROLL: float = 60.0
## Jumps (#105 part 5), lengths in leg lengths, times in seconds.
## Farthest a jump from standing goes; farther = an approach (walk or run) to the take-off first.
const STAND_JUMP: float = 1.6
## How deep the body crouches before the jump, and how long that takes.
const JUMP_CROUCH: float = 0.22
const JUMP_CROUCH_TIME: float = 0.2
## Legs straightening and the heels coming up to push off.
const JUMP_EXTEND_TIME: float = 0.1
const JUMP_HEEL: float = 40.0
## How much higher than the higher end the hips fly at the top.
const JUMP_CLEAR: float = 0.25
## Knees pulled up in the air (feet up towards the hips).
const JUMP_TUCK: float = 0.3
## Landing: how long the knees take the weight and come back up; deepest dip.
const JUMP_ABSORB_TIME: float = 0.25
const JUMP_ABSORB: float = 0.2
## Free arms swing back in the crouch and forward on the push-off (degrees).
const JUMP_ARMS: float = 55.0
## Balance pass (#105 part 6): how far inside the feet the balance point is kept (metres), the most
## the hips move for it, and the foot's footprint for it (like SFPosingSettings' contact corners).
const BALANCE_MARGIN: float = 0.02
const BALANCE_MAX_SHIFT: float = 0.15
const FOOT_HALF_WIDTH: float = 0.045
const FOOT_HEEL_BACK: float = 0.05
const FOOT_TOE: float = 0.04
## The last foot lands this long before the goal key at most (seconds).
const SETTLE: float = 0.12


## Solves [param travel] in [param anim] for [param character] using [param rig] (a rig of that
## character; left in some pose). [param feet_of] (SFPose) -> {foot: ankle} says which feet stand,
## like [method SFClipTiming.sample]; without it, pinned feet. Returns true when it made proposals.
## [param com_of] (SFPose) -> Vector3 gives the centre of mass (body and weapon) for the balance
## pass; without it the hips stand in for it.
static func solve(anim: SFAnimation, travel: SFTravel, character: SFCharacter, rig: SFPoseRig, feet_of: Callable = Callable(), com_of: Callable = Callable()) -> bool:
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
	var rate: int = maxi(anim.authoring_rate, 1)
	if _wants_jump(travel, a.pose, b.pose, rig, feet_of):
		return _jump(travel, a.pose, b.pose, a.frame, gap, rate, a.hold, character, rig, feet_of, com_of)
	return _ground(travel, a.pose, b.pose, a.frame, gap, rate, a.hold, character, rig, feet_of, com_of)


## Walks or runs from [param a_pose] to [param b_pose] over [param gap] frames, appending one
## proposed drawing per frame (frames [param frame0] + 1 .. + gap - 1) to [param travel].
static func _ground(travel: SFTravel, a_pose: SFPose, b_pose: SFPose, frame0: int, gap: int, rate: int, hold: int,
		character: SFCharacter, rig: SFPoseRig, feet_of: Callable, com_of: Callable = Callable()) -> bool:
	var fa: Dictionary = SFFootStep.grounded_feet(a_pose, feet_of)
	var fb: Dictionary = SFFootStep.grounded_feet(b_pose, feet_of)
	for foot in FEET:
		if not fa.has(foot) or not fb.has(foot):
			return _fail(travel, "Both feet must stand on the ground in both keys.")

	var leg: float = SFGaitGenerator.leg_length(rig)
	var basis_a: Dictionary = _foot_bases(rig, a_pose)
	var hips_a: Vector3 = rig.get_bone_transform(&"Hips").origin
	# Ball of each foot (toe joint) in the foot's own space: the point a rising heel rolls over.
	var ball_local: Dictionary = {}
	for foot in FEET:
		ball_local[foot] = (basis_a[foot] as Basis).inverse() * (rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin - rig.get_bone_transform(foot).origin)
	var fwd_a: Vector3 = _facing(rig)
	var key_reach: Dictionary = _leg_reach(rig, leg)
	var basis_b: Dictionary = _foot_bases(rig, b_pose)
	var hips_b: Vector3 = rig.get_bone_transform(&"Hips").origin
	var reach_b: Dictionary = _leg_reach(rig, leg)
	for foot in FEET:
		key_reach[foot] = maxf(key_reach[foot], reach_b[foot])
	var fwd_b: Vector3 = _facing(rig)

	var way: Vector3 = _flat(hips_b - hips_a)
	var dist: float = way.length()
	var feet_move: float = maxf(_flat(fb[&"LeftFoot"] - fa[&"LeftFoot"]).length(), _flat(fb[&"RightFoot"] - fa[&"RightFoot"]).length())
	var turn: float = _signed_turn(fwd_a, fwd_b)
	var feet_turn: Dictionary = {}
	for foot in FEET:
		feet_turn[foot] = rad_to_deg(absf(_signed_turn(_foot_forward(basis_a[foot], ball_local[foot]), _foot_forward(basis_b[foot], ball_local[foot]))))
	var turning: bool = feet_turn[&"LeftFoot"] >= MIN_TURN or feet_turn[&"RightFoot"] >= MIN_TURN
	if feet_move < MIN_STEP and not turning:
		return _fail(travel, "The feet stay where they are: the plain inbetweens do this.")
	var in_place: bool = dist < 4.0 * MIN_STEP
	var dir: Vector3 = way / dist if dist > 1e-4 else fwd_a
	if in_place:
		dir = fwd_a
	if not in_place and dir.dot(fwd_a) < -0.3 and dir.dot(fwd_b) < -0.3:
		travel.warnings.append("Walks backwards: back steps come later; the feet still land on the goal.")
	var rise: float = ((fb[&"LeftFoot"] + fb[&"RightFoot"]) - (fa[&"LeftFoot"] + fa[&"RightFoot"])).y * 0.5
	var limit: float = step_limit(rig)
	if absf(rise) > limit:
		travel.warnings.append("%.2f m %s is more than a step (%.2f m): pick Jump." % [absf(rise), "up" if rise > 0.0 else "down", limit])

	var seconds: float = gap / float(maxi(rate, 1))
	var need: float = maxf(dist, feet_move * 0.5) / seconds
	var froude: float = need * need / (GRAVITY * leg)
	var gait: StringName = travel.gait if not travel.gait.is_empty() else (&"walk" if froude < WALK_RUN_FROUDE else &"run")
	var params: SFGaitParams = _params(character, gait, leg)
	var comfort: float = _comfort_speed(character, gait, params, leg)
	travel.used_gait = gait

	# The time window the body moves in.
	var t0: float = 0.0
	var t1: float = seconds
	if gait == &"walk" and need < comfort * 0.9 and not in_place:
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
	if in_place and turning:
		travel.warnings.clear()
	var fastest: float = _comfort_speed(character, &"run", _params(character, &"run", leg), leg)
	if need > fastest * CHEAT_OVER:
		travel.warnings.append("Faster than %s runs (%.1f m/s, run %.1f m/s): anime cheat with longer, faster steps." % [character.id if character != null else "the character", need, fastest])
	var window: float = maxf(t1 - t0, 1e-3)
	var moving: float = maxf(dist, feet_move * 0.5) / window
	travel.speed = moving

	# Footsteps.
	var base_step: float = params.step_length * leg
	var want: float = clampf(base_step * pow(maxf(moving, 0.01) / maxf(comfort, 0.01), STEP_SPEED_POWER), 0.2 * leg, 2.4 * leg)
	var plan: Dictionary = _plan_steps(fa, fb, hips_a, dir, 0.0 if in_place else want, feet_turn, absf(rise) / maxf(dist, 1e-3) > STEP_SLOPE)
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
	var support: Dictionary = _support_progress(steps, fa, basis_a, basis_b, params, lift_h, 2.0 * want, hips_a, dir, seconds, period)
	var progress: Callable = support[&"along"]
	var lift_progress: Callable = support[&"height"]

	# Pass 1: where the hips and the feet go on every drawing.
	var frames: Array[Dictionary] = []
	for i in range(1, gap):
		var t: float = i / float(maxi(rate, 1))
		var prog: float = progress.call(t)
		var ramp: float = minf(smoothstep(t0, t0 + period, t), 1.0 - smoothstep(t1 - period, t1, t))
		# Hips: along the way with the keys, lower by the crouch and the bob while walking.
		var last_land: float = -INF
		for s in steps:
			if s[&"land"] <= t:
				last_land = maxf(last_land, s[&"land"])
		var phase: float = clampf((t - last_land) / maxf(period, 1e-3), 0.0, 1.0) if last_land > -INF else 0.5
		var target: Vector3 = hips_a.lerp(hips_b, prog)
		# Up and down a step the hips follow the feet's height, not the way.
		target.y = lerpf(hips_a.y, hips_b.y, lift_progress.call(t) if absf(hips_b.y - hips_a.y) > 0.01 else prog)
		target.y -= ramp * (crouch + bob * 0.5 * (1.0 + cos(TAU * (phase - params.low_at))))
		var feet: Dictionary = {}
		for foot in FEET:
			feet[foot] = _foot_at(foot, t, steps, fa, basis_a, basis_b, params, lift_h, 2.0 * want, ramp)
		frames.append({&"prog": prog, &"ramp": ramp, &"target": target, &"feet": feet})
	# Pass 2 (#105 part 6): the hips move so the balance point stays over the feet.
	if travel.balance:
		_balance(frames, hips_a, hips_b, _com_offset(rig, a_pose, hips_a, com_of), _com_offset(rig, b_pose, hips_b, com_of), ball_local, rate)
	# Pass 3: the drawings.
	for i in range(1, gap):
		var fr: Dictionary = frames[i - 1]
		var prog: float = fr[&"prog"]
		var ramp: float = fr[&"ramp"]
		var feet: Dictionary = fr[&"feet"]
		var pose: SFPose = SFPoseBlend.blend(a_pose, b_pose, prog, rig.skeleton)
		pose.pins.clear()
		rig.apply(pose)
		rig.move_figure((fr[&"target"] as Vector3) - rig.get_bone_transform(&"Hips").origin)
		# The body turns with the way (the keys' facing blended by the progress).
		var fwd: Vector3 = fwd_a.rotated(UP, turn * prog)
		var swing_amount: float = clampf((_along(feet[&"RightFoot"][&"pos"], hips_a, dir) - _along(feet[&"LeftFoot"][&"pos"], hips_a, dir)) / maxf(want, 0.05), -1.0, 1.0) * ramp
		var tw: float = deg_to_rad(params.twist) * swing_amount
		_finish(travel, rig, feet, fwd, tw, deg_to_rad(params.lean) * ramp, -swing_amount, swing_amount,
			arm_r, arm_l, params, ramp, ball_local, key_reach, frame0 + i, hold, a_pose.character, true)
	return true


## Centre of mass minus the hips in [param pose] (zero without [param com_of]).
static func _com_offset(rig: SFPoseRig, pose: SFPose, hips: Vector3, com_of: Callable) -> Vector3:
	if not com_of.is_valid():
		return Vector3.ZERO
	var com: Vector3 = com_of.call(pose)
	return com - hips


## The balance pass (#105 part 6): moves the hips sideways and along the way so the balance point
## (zero-moment point of a body that is a mass on the hips, cart-table model: com - h/g × its
## acceleration) stays inside the standing feet. The wanted balance point is the current one
## pushed into the feet; the hips path that makes it is solved for all frames at once (com - h/g ×
## com'' = wanted, both keys fixed), twice. Frames in the air keep their own.
static func _balance(frames: Array[Dictionary], hips_a: Vector3, hips_b: Vector3, off_a: Vector3, off_b: Vector3,
		ball_local: Dictionary, rate: int) -> void:
	var n: int = frames.size()
	if n < 2:
		return
	var g: float = SFFlight.default_gravity()
	var dt: float = 1.0 / float(maxi(rate, 1))
	for _pass in 2:
		var com := PackedVector3Array()
		com.append(hips_a + off_a)
		for fr in frames:
			com.append((fr[&"target"] as Vector3) + off_a.lerp(off_b, fr[&"prog"]))
		com.append(hips_b + off_b)
		var want: Array[Vector2] = []
		var ks := PackedFloat32Array()
		for i in range(1, n + 1):
			var feet: Dictionary = frames[i - 1][&"feet"]
			var ground: float = INF
			var hull := PackedVector2Array()
			for foot in FEET:
				var st: Dictionary = feet[foot]
				if st[&"swing"]:
					continue
				ground = minf(ground, (st[&"spot"] as Vector3).y)
				hull.append_array(_foot_support(st, ball_local[foot]))
			var h: float = maxf(com[i].y - (ground if ground < INF else 0.0), 0.2)
			var k: float = h / (g * dt * dt)
			ks.append(k)
			var acc: Vector3 = (com[i + 1] - 2.0 * com[i] + com[i - 1]) / (dt * dt)
			var z := Vector2(com[i].x - h / g * acc.x, com[i].z - h / g * acc.z)
			if hull.size() >= 3:
				z = _into_hull(Geometry2D.convex_hull(hull), z, BALANCE_MARGIN)
			want.append(z)
		# com_i - k (com_{i+1} - 2 com_i + com_{i-1}) = want_i, ends fixed: tridiagonal per axis.
		var xs: PackedFloat32Array = _tridiagonal(ks, want, com[0].x, com[n + 1].x, 0)
		var zs: PackedFloat32Array = _tridiagonal(ks, want, com[0].z, com[n + 1].z, 1)
		for i in n:
			var shift := Vector3(xs[i] - com[i + 1].x, 0.0, zs[i] - com[i + 1].z)
			frames[i][&"target"] = (frames[i][&"target"] as Vector3) + shift.limit_length(BALANCE_MAX_SHIFT)


## Corners of where a standing foot touches: heel to toe while flat, around the ball while the heel
## is up; [constant FOOT_HALF_WIDTH] to each side.
static func _foot_support(st: Dictionary, ball_local: Vector3) -> PackedVector2Array:
	var basis: Basis = st[&"basis"]
	var ball: Vector3 = basis * ball_local
	var fwd: Vector3 = _flat(ball).normalized()
	var side: Vector3 = fwd.cross(UP).normalized() * FOOT_HALF_WIDTH
	var flat: Vector3 = st[&"flat"]
	var back: Vector3 = flat - fwd * FOOT_HEEL_BACK if st[&"roll"] < deg_to_rad(5.0) else flat + ball - fwd * 0.02
	var front: Vector3 = flat + ball + fwd * FOOT_TOE
	var out := PackedVector2Array()
	for p: Vector3 in [back + side, back - side, front + side, front - side]:
		out.append(Vector2(p.x, p.z))
	return out


## [param p] moved inside the convex polygon [param hull] (shrunk by [param margin]) if outside.
static func _into_hull(hull: PackedVector2Array, p: Vector2, margin: float) -> Vector2:
	var centre := Vector2.ZERO
	for q in hull:
		centre += q
	centre /= hull.size()
	var shrunk := PackedVector2Array()
	for q in hull:
		var d: Vector2 = q - centre
		shrunk.append(centre + d.normalized() * maxf(d.length() - margin, d.length() * 0.3))
	if Geometry2D.is_point_in_polygon(p, shrunk):
		return p
	var best: Vector2 = shrunk[0]
	var best_d: float = INF
	for i in shrunk.size():
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, shrunk[i], shrunk[(i + 1) % shrunk.size()])
		if c.distance_squared_to(p) < best_d:
			best_d = c.distance_squared_to(p)
			best = c
	return best


## Solves -k_i c_{i-1} + (1 + 2 k_i) c_i - k_i c_{i+1} = w_i (axis [param axis] of [param want])
## with c_0 = [param first] and c_{n+1} = [param last] (Thomas algorithm).
static func _tridiagonal(ks: PackedFloat32Array, want: Array[Vector2], first: float, last: float, axis: int) -> PackedFloat32Array:
	var n: int = ks.size()
	var cp := PackedFloat32Array()
	var dp := PackedFloat32Array()
	cp.resize(n)
	dp.resize(n)
	for i in n:
		var k: float = ks[i]
		var a: float = -k
		var b: float = 1.0 + 2.0 * k
		var c: float = -k
		var d: float = want[i].x if axis == 0 else want[i].y
		if i == 0:
			d -= a * first
		if i == n - 1:
			d -= c * last
		if i == 0:
			cp[i] = c / b
			dp[i] = d / b
		else:
			var m: float = b - a * cp[i - 1]
			cp[i] = c / m
			dp[i] = (d - a * dp[i - 1]) / m
	var out := PackedFloat32Array()
	out.resize(n)
	out[n - 1] = dp[n - 1]
	for i in range(n - 2, -1, -1):
		out[i] = dp[i] - cp[i] * out[i + 1]
	return out


## Turns the body on the rig (twist, lean, arms), puts the feet (heel roll, reach, orientation)
## and appends the drawing to [param travel]. [param feet]: foot → state from [method _foot_at].
## [param swing_r] / [param swing_l]: arm swing -1 (back) .. 1 (forward); [param elbow]: share of
## the cycle's elbow bend. [param drop_hips]: the hips may ride lower for a standing foot out of
## reach.
static func _finish(travel: SFTravel, rig: SFPoseRig, feet: Dictionary, fwd: Vector3, tw: float, lean: float,
		swing_r: float, swing_l: float, arm_r: SFGaitParams.Arm, arm_l: SFGaitParams.Arm, params: SFGaitParams,
		elbow: float, ball_local: Dictionary, key_reach: Dictionary, frame: int, hold: int, character: StringName,
		drop_hips: bool, arm_deg: float = -1.0) -> void:
	var side: Vector3 = fwd.cross(UP).normalized()
	rig.rotate_bone_global(&"Hips", UP, tw)
	rig.rotate_bone_global(&"Spine", UP, -2.0 * tw)
	rig.rotate_bone_global(&"Spine", side, -lean)
	_swing_arm(rig, &"Right", arm_r, params, swing_r, side, elbow, arm_deg)
	_swing_arm(rig, &"Left", arm_l, params, swing_l, side, elbow, arm_deg)
	# A standing foot rolls up over the ball when its leg can't reach it flat; then the hips
	# ride lower for any foot still out of reach.
	var drop: float = 0.0
	var standing: bool = false
	for foot in FEET:
		var state: Dictionary = feet[foot]
		var hip_joint: Vector3 = rig.get_bone_transform(StringName(String(foot).replace("Foot", "UpperLeg"))).origin
		var ball: Vector3 = (state[&"basis"] as Basis) * (ball_local[foot] as Vector3)
		var foot_side: Vector3 = _flat(ball).normalized().cross(UP).normalized()
		state[&"side"] = foot_side
		var reach: float = key_reach[foot]
		# Only a foot behind the hips rolls up; one in front lands on its heel and the hips drop.
		if not state[&"swing"] and _flat(state[&"flat"] - hip_joint).dot(fwd) < 0.0:
			var roll: float = maxf(state[&"roll"], _heel_for_reach(state[&"flat"], ball, hip_joint, reach, foot_side))
			state[&"roll"] = roll
			state[&"pos"] = _rolled(state[&"flat"], ball, roll, foot_side)
		elif not state[&"swing"]:
			state[&"pos"] = _rolled(state[&"flat"], ball, state[&"roll"], foot_side)
		var p: Vector3 = state[&"pos"]
		if state[&"swing"]:
			# A swinging foot out of reach goes as far as the leg allows (the rig never
			# over-stretches towards it).
			if p.distance_to(hip_joint) > reach:
				state[&"pos"] = hip_joint + (p - hip_joint).normalized() * reach
			continue
		standing = true
		if not drop_hips:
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
		var goal: Basis = Basis(state[&"side"], state[&"pitch"] - state[&"roll"]) * (state[&"basis"] as Basis)
		var local: Quaternion = (parent.inverse() * goal).get_rotation_quaternion()
		out.bone_rotations[foot] = (rig.skeleton.get_bone_rest(idx).basis.get_rotation_quaternion().inverse() * local).normalized()
		out.pins[foot] = state[&"pos"]
	rig.apply(out)
	var key := SFKey.new()
	key.frame = frame
	key.kind = SFKey.Kind.BREAKDOWN
	key.hold = hold
	key.pose = rig.capture()
	key.pose.character = character
	key.airborne = not standing
	travel.proposed.append(key)
	var up := PackedStringArray()
	for foot in FEET:
		if feet[foot][&"swing"]:
			up.append(String(foot))
	travel.swinging.append(up)


## Whether the travel jumps: picked on the card, or (Auto) the goal is higher or lower than a step.
static func _wants_jump(travel: SFTravel, a_pose: SFPose, b_pose: SFPose, rig: SFPoseRig, feet_of: Callable) -> bool:
	if travel.gait == &"jump":
		return true
	if not travel.gait.is_empty():
		return false
	var fa: Dictionary = SFFootStep.grounded_feet(a_pose, feet_of)
	var fb: Dictionary = SFFootStep.grounded_feet(b_pose, feet_of)
	if fa.size() < 2 or fb.size() < 2:
		return false
	var rise: float = ((fb[&"LeftFoot"] + fb[&"RightFoot"]) - (fa[&"LeftFoot"] + fa[&"RightFoot"])).y * 0.5
	return absf(rise) > step_limit(rig)


## Highest step up or down the body takes (metres), from the body (#105 part 6): how high the foot
## comes with the thigh lifted to [constant STEP_HIP_FLEX] (within the hip's limit) and the shin
## hanging, at most [constant MAX_STEP_UP] of the leg. Higher = a jump.
static func step_limit(rig: SFPoseRig) -> float:
	var saved: SFPose = rig.capture()
	rig.reset_all()
	var hip: Vector3 = rig.get_bone_transform(&"LeftUpperLeg").origin
	var knee: Vector3 = rig.get_bone_transform(&"LeftLowerLeg").origin
	var leg: float = hip.distance_to(rig.get_bone_transform(&"LeftFoot").origin)
	rig.apply(saved)
	var flex: float = STEP_HIP_FLEX
	var limit: Array = rig.limits.get_limit(&"LeftUpperLeg") if rig.limits != null else [null, false]
	if limit[0] != null:
		flex = minf(flex, maxf(absf((limit[0] as SFJointLimit).bend.x), absf((limit[0] as SFJointLimit).bend.y)))
	var thigh: float = hip.distance_to(knee)
	return minf(thigh * (1.0 - cos(deg_to_rad(flex))), MAX_STEP_UP * leg)


## Jumps from [param a_pose] onto [param b_pose] (#105 part 5): when the goal is farther than a
## jump from standing, a walk or run first brings the body to the take-off; then a crouch, the legs
## straighten and the heels lift, the body flies on a ballistic arc (game gravity) high enough to
## clear the higher end, the knees come up in the air, the feet land on the goal's footprints and
## the knees take the weight. Too little time: the arc is faster (more gravity, warned); more time
## than needed for a jump from standing: stands first.
static func _jump(travel: SFTravel, a_pose: SFPose, b_pose: SFPose, frame0: int, gap: int, rate: int, hold: int,
		character: SFCharacter, rig: SFPoseRig, feet_of: Callable, com_of: Callable = Callable()) -> bool:
	var fa: Dictionary = SFFootStep.grounded_feet(a_pose, feet_of)
	var fb: Dictionary = SFFootStep.grounded_feet(b_pose, feet_of)
	for foot in FEET:
		if not fa.has(foot) or not fb.has(foot):
			return _fail(travel, "Both feet must stand on the ground in both keys.")
	var leg: float = SFGaitGenerator.leg_length(rig)
	var basis_a: Dictionary = _foot_bases(rig, a_pose)
	var hips_a: Vector3 = rig.get_bone_transform(&"Hips").origin
	var ball_local: Dictionary = {}
	for foot in FEET:
		ball_local[foot] = (basis_a[foot] as Basis).inverse() * (rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin - rig.get_bone_transform(foot).origin)
	var fwd_a: Vector3 = _facing(rig)
	var key_reach: Dictionary = _leg_reach(rig, leg)
	var basis_b: Dictionary = _foot_bases(rig, b_pose)
	var hips_b: Vector3 = rig.get_bone_transform(&"Hips").origin
	var fwd_b: Vector3 = _facing(rig)
	var reach_b: Dictionary = _leg_reach(rig, leg)
	for foot in FEET:
		key_reach[foot] = maxf(key_reach[foot], reach_b[foot])
	var turn: float = _signed_turn(fwd_a, fwd_b)
	var params: SFGaitParams = _params(character, &"walk", leg)
	var arm_l: SFGaitParams.Arm = _arm(travel.left_arm, params.left_arm)
	var arm_r: SFGaitParams.Arm = _arm(travel.right_arm, params.right_arm)

	var center_a: Vector3 = (fa[&"LeftFoot"] + fa[&"RightFoot"]) * 0.5
	var center_b: Vector3 = (fb[&"LeftFoot"] + fb[&"RightFoot"]) * 0.5
	var way: Vector3 = _flat(center_b - center_a)
	var dist: float = way.length()
	var dir: Vector3 = way / dist if dist > 1e-4 else fwd_a
	var seconds: float = gap / float(rate)
	var g: float = SFFlight.default_gravity()

	# Take-off: from where the body stands, or after an approach to a jump's length before the goal.
	var flight_len: float = minf(dist, STAND_JUMP * leg)
	var approach: bool = dist - flight_len > 2.0 * MIN_STEP
	var shift: Vector3 = _flat(center_b - dir * flight_len - center_a) if approach else Vector3.ZERO
	var take_pose: SFPose = a_pose.duplicate(true) as SFPose
	take_pose.root.origin += shift
	for end: StringName in take_pose.pins:
		take_pose.pins[end] += shift
	var hips_t: Vector3 = hips_a + shift
	var feet_t: Dictionary = {}
	for foot in FEET:
		feet_t[foot] = (fa[foot] as Vector3) + shift

	# The arc: leaves with the legs straight, lands with them nearly straight; the top clears the
	# higher end by [constant JUMP_CLEAR].
	var crouch: float = JUMP_CROUCH * leg
	var p_off: Vector3 = hips_t + UP * 0.07 * leg + dir * 0.04 * leg
	var p_land: Vector3 = hips_b + UP * 0.04 * leg
	var apex: float = maxf(p_off.y, p_land.y) + JUMP_CLEAR * leg
	var flight_time: float = sqrt(2.0 * (apex - p_off.y) / g) + sqrt(2.0 * (apex - p_land.y) / g)
	var t_comp: float = JUMP_CROUCH_TIME
	var t_ext: float = JUMP_EXTEND_TIME
	var t_abs: float = JUMP_ABSORB_TIME
	var jump_time: float = t_comp + t_ext + flight_time + t_abs
	var min_approach: float = 0.0
	if approach:
		var fastest: float = _comfort_speed(character, &"run", _params(character, &"run", leg), leg)
		min_approach = _flat(hips_t - hips_a).length() / (fastest * CHEAT_OVER)
	var k: float = 1.0
	if seconds - min_approach < jump_time:
		k = clampf((seconds - min_approach) / jump_time, 0.3, 1.0)
		travel.warnings.append("Too little time for the jump: anime cheat, the arc is %.1f× faster (gravity ×%.1f)." % [1.0 / k, 1.0 / (k * k)])
	t_comp *= k
	t_ext *= k
	t_abs *= k
	flight_time *= k
	var g_eff: float = g / (k * k)
	jump_time = t_comp + t_ext + flight_time + t_abs
	var start_frame: int = maxi(floori((seconds - jump_time) * rate), 0)
	if approach and start_frame >= 2:
		var before: int = travel.proposed.size()
		var ok: bool = _ground(travel, a_pose, take_pose, frame0, start_frame, rate, hold, character, rig, feet_of, com_of)
		if not ok:
			return false
	elif approach:
		travel.warnings.append("No time for a run-up: jumps from where it stands.")
		approach = false
		shift = Vector3.ZERO
	travel.used_gait = &"jump"
	var t_s: float = start_frame / float(rate)
	var t_b: float = t_s + t_comp
	var t_off: float = t_b + t_ext
	var t_land: float = t_off + flight_time
	t_abs = maxf(seconds - t_land, 1e-3)
	var gvec := Vector3(0, -g_eff, 0)
	var v: Vector3 = (p_land - p_off - 0.5 * gvec * flight_time * flight_time) / maxf(flight_time, 1e-3)
	var depth: float = clampf(JUMP_ABSORB * leg * absf((v + gvec * flight_time).y) / 4.0, 0.06 * leg, 0.32 * leg)
	travel.speed = _flat(v).length()
	var bottom: Vector3 = hips_t - UP * crouch
	var first: int = start_frame if approach else 1
	for i in range(first, gap):
		var t: float = i / float(rate)
		var hips: Vector3
		var prog: float = 0.0
		var lean: float = 0.0
		var arms: float = 0.0
		var feet: Dictionary = {}
		var on_ground_t: bool = t < t_off
		if t <= t_s:
			hips = hips_t
		elif t < t_b:
			var u: float = smoothstep(0.0, 1.0, (t - t_s) / t_comp)
			hips = hips_t.lerp(bottom, u)
			lean = deg_to_rad(18.0) * u
			arms = -u
		elif t < t_off:
			var u: float = (t - t_b) / t_ext
			hips = bottom.lerp(p_off, u * u)
			lean = deg_to_rad(18.0 - 12.0 * u)
			arms = -1.0 + 2.0 * u
		elif t < t_land:
			var tau: float = t - t_off
			hips = p_off + v * tau + 0.5 * gvec * tau * tau
			prog = tau / flight_time
			lean = deg_to_rad(6.0)
			arms = 1.0 - prog
		else:
			var u: float = clampf((t - t_land) / t_abs, 0.0, 1.0)
			var dip: float = depth * (smoothstep(0.0, 0.3, u) if u < 0.3 else 1.0 - smoothstep(0.3, 1.0, u))
			hips = hips_b + UP * (0.04 * leg * (1.0 - smoothstep(0.0, 0.2, u))) - UP * dip
			prog = 1.0
			lean = deg_to_rad(14.0) * dip / maxf(depth, 1e-4)
		var pose: SFPose = SFPoseBlend.blend(take_pose, b_pose, prog, rig.skeleton)
		pose.pins.clear()
		rig.apply(pose)
		rig.move_figure(hips - rig.get_bone_transform(&"Hips").origin)
		var fwd: Vector3 = fwd_a.rotated(UP, turn * prog)
		for foot in FEET:
			if on_ground_t:
				var roll: float = deg_to_rad(JUMP_HEEL) * clampf((t - t_b) / maxf(t_ext, 1e-4), 0.0, 1.0)
				feet[foot] = {&"pos": feet_t[foot], &"flat": feet_t[foot], &"basis": basis_a[foot], &"pitch": 0.0, &"roll": roll, &"swing": false}
			elif t < t_land:
				var s2: float = (t - t_off) / flight_time
				var ball: Vector3 = (basis_a[foot] as Basis) * (ball_local[foot] as Vector3)
				var side_f: Vector3 = _flat(ball).normalized().cross(UP).normalized()
				var off_pos: Vector3 = _rolled(feet_t[foot], ball, deg_to_rad(JUMP_HEEL), side_f)
				var rel: Vector3 = (off_pos - p_off).lerp((fb[foot] as Vector3) - p_land, smoothstep(0.0, 1.0, s2))
				rel += UP * JUMP_TUCK * leg * sin(PI * s2)
				var q: Quaternion = (basis_a[foot] as Basis).get_rotation_quaternion().slerp((basis_b[foot] as Basis).get_rotation_quaternion(), s2)
				feet[foot] = {&"pos": hips + rel, &"flat": hips + rel, &"basis": Basis(q), &"pitch": -deg_to_rad(JUMP_HEEL) * (1.0 - smoothstep(0.0, 0.8, s2)), &"roll": 0.0, &"swing": true}
			else:
				feet[foot] = {&"pos": fb[foot], &"flat": fb[foot], &"basis": basis_b[foot], &"pitch": 0.0, &"roll": 0.0, &"swing": false}
		_finish(travel, rig, feet, fwd, 0.0, lean, arms, arms, arm_r, arm_l, params, absf(arms), ball_local, key_reach,
			frame0 + i, hold, a_pose.character, false, JUMP_ARMS)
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
## every step count, keeps the one whose steps come closest to [param want] metres apart
## ([param want] = 0: turning on the spot, as few steps as the turn allows, in any direction).
## [param feet_turn] = how far each foot turns between the keys (degrees): no step turns a foot more
## than [constant MAX_TURN_STEP]. [param stair] = the height change is a step with an edge half-way.
static func _plan_steps(fa: Dictionary, fb: Dictionary, origin: Vector3, dir: Vector3, want: float, feet_turn: Dictionary = {}, stair: bool = false) -> Dictionary:
	var rear: StringName = FEET[0] if _along(fa[FEET[0]], origin, dir) < _along(fa[FEET[1]], origin, dir) else FEET[1]
	var best: Dictionary = {}
	var best_cost: float = INF
	for first: StringName in [rear, _other(rear)]:
		for n in range(1, MAX_STEPS + 1):
			var plan: Dictionary = _plan(first, n, fa, fb, origin, dir, feet_turn, stair, want <= 0.0)
			if plan.is_empty():
				continue
			var cost: float = 0.0
			var spacing: Array[float] = plan[&"spacing"]
			for k in spacing.size():
				var w: float = want * _step_share(k, spacing.size())
				cost += (spacing[k] - w) * (spacing[k] - w)
			cost /= maxf(spacing.size(), 1)
			# Of plans that fit about as well, fewer steps (turning on the spot: as few as the
			# turn allows).
			cost += 0.002 * maxf(want, 0.1) * maxf(want, 0.1) * n
			if first != rear:
				cost += 1e-4
			if cost < best_cost:
				best_cost = cost
				best = plan
	return best


## Share of a full step for interior step [param k] of [param count]: shorter when starting from
## standing and when stopping.
static func _step_share(k: int, count: int) -> float:
	var share: float = 1.0
	if k < START_STEPS.size():
		share = minf(share, START_STEPS[k])
	var from_end: int = count - 1 - k
	if from_end < STOP_STEPS.size():
		share = minf(share, STOP_STEPS[from_end])
	return share


static func _plan(first: StringName, n: int, fa: Dictionary, fb: Dictionary, origin: Vector3, dir: Vector3, feet_turn: Dictionary = {}, stair: bool = false, shuffle: bool = false) -> Dictionary:
	var second: StringName = _other(first)
	var seq: Array[StringName] = []
	for k in n:
		seq.append(first if k % 2 == 0 else second)
	var count: Dictionary = {first: 0, second: 0}
	for f in seq:
		count[f] += 1
	for f: StringName in [first, second]:
		var turns: float = feet_turn.get(f, 0.0)
		if count[f] == 0 and (_flat(fb[f] - fa[f]).length() >= MIN_STEP or turns >= MIN_TURN):
			return {}
		if count[f] > 0 and turns / count[f] > MAX_TURN_STEP:
			return {}
	# Contacts along the way: the second foot where it starts, then each step's landing. The last
	# two landings are the goal's feet; the ones before are spaced evenly from the start.
	var c0: float = _along(fa[second], origin, dir)
	var along: Array[float] = []
	# Shorter first and last steps: positions follow the running sum of the step shares.
	var shares: Array[float] = []
	var total: float = 0.0
	for k in maxi(n - 1, 0):
		shares.append(_step_share(k, n - 1))
		total += shares[k]
	var sum: float = 0.0
	for k in n:
		if k >= n - 2:
			along.append(_along(fb[seq[k]], origin, dir))
		else:
			var end: float = _along(fb[seq[n - 2]], origin, dir)
			sum += shares[k]
			along.append(lerpf(c0, end, sum / maxf(total, 1e-6)))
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
		if stair and done[f] < count[f]:
			# A step, not a slope: level on the near side of the edge (half-way), level beyond it.
			var mid: float = 0.5 * (_along(fa[f], origin, dir) + _along(fb[f], origin, dir))
			to.y = (fa[f] as Vector3).y if along[k] < mid else (fb[f] as Vector3).y
		# Never a step backwards along the way (turning on the spot shuffles any way).
		if not shuffle and _along(to, origin, dir) < _along(at[f], origin, dir) - MIN_STEP:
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
			return {&"pos": spot, &"flat": spot, &"basis": Basis(qa.slerp(qb, done / float(own.size()))), &"pitch": _toe(params, t, landed_at, s[&"lift"], ramp), &"roll": roll, &"swing": false, &"spot": spot}
		if t < s[&"land"]:
			var raw: float = (t - s[&"lift"]) / maxf(s[&"land"] - s[&"lift"], 1e-4)
			var along: float = 0.5 - 0.5 * cos(PI * raw)
			var from: Vector3 = s[&"from"]
			var to: Vector3 = s[&"to"]
			var p: Vector3 = from.lerp(to, along)
			# Stepping up the foot rises early to clear the edge; stepping down it stays up and
			# drops late.
			var dy: float = to.y - from.y
			var up_share: float = smoothstep(0.0, 0.55, raw) if dy > 0.0 else smoothstep(0.45, 1.0, raw)
			p.y = from.y + dy * up_share
			# A shorter step lifts the foot less, a longer one more.
			var height: float = lift_h * clampf(_flat(to - from).length() / maxf(stride, 1e-3), 0.5, 1.5)
			p.y += height * SFFootStep.arc(raw, params.lift_peak_at)
			var q: Quaternion = qa.slerp(qb, (done + along) / float(own.size()))
			return {&"pos": p, &"flat": p, &"basis": Basis(q), &"pitch": 0.0, &"roll": 0.0, &"swing": true, &"spot": from.lerp(to, smoothstep(0.3, 0.7, raw))}
		spot = s[&"to"]
		done += 1
		landed_at = s[&"land"]
	return {&"pos": spot, &"flat": spot, &"basis": basis_b[foot], &"pitch": _toe(params, t, landed_at, INF, ramp), &"roll": 0.0, &"swing": false, &"spot": spot}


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

static func _swing_arm(rig: SFPoseRig, arm: StringName, mode: SFGaitParams.Arm, params: SFGaitParams, amount: float, side: Vector3, elbow: float, swing_deg: float = -1.0) -> void:
	if mode != SFGaitParams.Arm.SWING:
		return
	rig.rotate_bone_global(StringName(arm + "UpperArm"), side, deg_to_rad(params.arm_swing if swing_deg < 0.0 else swing_deg) * amount)
	rig.rotate_bone_global(StringName(arm + "LowerArm"), side, deg_to_rad(params.elbow_bend) * elbow)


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
		params: SFGaitParams, lift_h: float, stride: float, origin: Vector3, dir: Vector3, seconds: float, period: float) -> Dictionary:
	var dt: float = 1.0 / 240.0
	var count: int = ceili(seconds / dt) + 1
	var mid := PackedFloat32Array()
	var high := PackedFloat32Array()
	mid.resize(count)
	high.resize(count)
	for i in count:
		var t: float = minf(i * dt, seconds)
		var sum: float = 0.0
		var y: float = 0.0
		for foot in FEET:
			var state: Dictionary = _foot_at(foot, t, steps, fa, basis_a, basis_b, params, lift_h, stride, 0.0)
			sum += _along(state[&"pos"], origin, dir)
			# The height the foot stands at (its last spot while it swings).
			y += (state[&"spot"] as Vector3).y
		mid[i] = sum * 0.5
		high[i] = y * 0.5
	var half: int = maxi(roundi(period * 0.5 / dt), 1)
	var mid_fn: Callable = _smoothed(mid, half, dt, seconds, count)
	var high_fn: Callable = _smoothed(high, half, dt, seconds, count)
	return {&"along": mid_fn, &"height": high_fn}


static func _smoothed(mid: PackedFloat32Array, half: int, dt: float, seconds: float, count: int) -> Callable:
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


## Turn about the up axis from [param from] to [param to] (radians, signed).
static func _signed_turn(from: Vector3, to: Vector3) -> float:
	var a: Vector3 = _flat(from).normalized()
	var b: Vector3 = _flat(to).normalized()
	if a.length() < 1e-4 or b.length() < 1e-4:
		return 0.0
	return atan2(a.cross(b).dot(UP), a.dot(b))


## Way a foot with orientation [param basis] points (flat), from its ball in foot space.
static func _foot_forward(basis: Basis, ball_local: Vector3) -> Vector3:
	return _flat(basis * ball_local).normalized()


static func _other(foot: StringName) -> StringName:
	return FEET[1] if foot == FEET[0] else FEET[0]


static func _along(p: Vector3, origin: Vector3, dir: Vector3) -> float:
	return _flat(p - origin).dot(dir)


static func _rest(p: Vector3, origin: Vector3, dir: Vector3) -> Vector3:
	return p - origin - dir * _along(p, origin, dir)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
