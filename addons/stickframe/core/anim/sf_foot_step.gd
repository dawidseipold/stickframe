@tool
class_name SFFootStep
extends RefCounted
## Steps between keys (docs/ANIMATION_SYSTEM.md "Steps between keys", #102): people lift a foot to
## move it, they don't slide it along the floor.
##
## A foot that is on the ground in two keys in a row (neither of them airborne) but at different
## places steps: between the keys it leaves the ground, travels on an arc above the straight line
## and lands on its spot in the next key. A foot that stays where it is stays planted. When both
## feet change place they step one after the other (the rear one first, measured along the way the
## feet travel), so one foot is always down.
##
## Height and timing come from [SFStepSettings]: the foot leaves at [member SFStepSettings.lift_at]
## and lands at [member SFStepSettings.land_at] of the way; the arc is higher for a longer and a
## faster step. A key overrides them with [member SFKey.step_mode]. The foot moves along its path
## with the leg's own inbetween mode when the key sets one ([member SFKey.part_spacing]), else with
## [member SFStepSettings.swing_spacing].
##
## Steps work on the feet's pins ([member SFPose.pins], ankle positions in the figure's space): the
## editor's rig puts the ankle on its pin and bends the knee to reach it, with the foot turned as
## the blended pose says. Which feet are on the ground comes from [param feet_of], a Callable
## (SFPose) -> Dictionary (foot bone → ankle position, grounded feet only) that the editor measures
## on its rig; without it, a foot pinned in both keys counts as on the ground.

const FEET: Array[StringName] = [&"LeftFoot", &"RightFoot"]
const LEGS: Dictionary[StringName, StringName] = {&"LeftFoot": &"left_leg", &"RightFoot": &"right_leg"}

static var _default_settings: SFStepSettings


## Settings used when none are given.
static func default_settings() -> SFStepSettings:
	if _default_settings == null:
		_default_settings = SFStepSettings.new()
	return _default_settings


## Feet on the ground in [param pose]: foot → ankle position. See the class notes for
## [param feet_of].
static func grounded_feet(pose: SFPose, feet_of: Callable = Callable()) -> Dictionary:
	if feet_of.is_valid():
		return feet_of.call(pose)
	var out: Dictionary = {}
	for foot in FEET:
		if pose.pins.has(foot):
			out[foot] = pose.pins[foot]
	return out


## The steps from key [param a] to key [param b] in a clip drawn at [param rate] frames per second.
## Each step: {foot, from, to, lift_at, land_at, height, peak_at, planted (true = the foot stays
## where it is: it glides the little way it moves, kept on the ground)}. Empty when either key is in the air or [param a] slides.
static func plan(a: SFKey, b: SFKey, rate: int, feet_of: Callable = Callable(), settings: SFStepSettings = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if a == null or b == null or a.pose == null or b.pose == null or a.airborne or b.airborne:
		return out
	if a.step_mode == SFKey.StepMode.SLIDE:
		return out
	var s: SFStepSettings = settings if settings != null else default_settings()
	var fa: Dictionary = grounded_feet(a.pose, feet_of)
	var fb: Dictionary = grounded_feet(b.pose, feet_of)
	var moving: Array[StringName] = []
	for foot in FEET:
		if not fa.has(foot) or not fb.has(foot):
			continue
		var from: Vector3 = fa[foot]
		var to: Vector3 = fb[foot]
		if _ground_distance(from, to) < s.min_step:
			out.append({&"foot": foot, &"from": from, &"to": to, &"planted": true})
		else:
			moving.append(foot)
	if moving.is_empty():
		return out
	var custom: bool = a.step_mode == SFKey.StepMode.CUSTOM
	var lift: float = a.step_lift_at if custom else s.lift_at
	var land: float = a.step_land_at if custom else s.land_at
	if land < lift:
		var swap: float = lift
		lift = land
		land = swap
	if moving.size() == 2:
		# The rear foot along the way the feet travel goes first.
		var travel := Vector3.ZERO
		for foot in moving:
			travel += _flat(fb[foot] - fa[foot])
		if _flat(fa[moving[1]]).dot(travel) < _flat(fa[moving[0]]).dot(travel):
			moving.reverse()
	var seconds: float = (b.frame - a.frame) / maxf(rate, 1)
	var share: float = (land - lift) / moving.size()
	for i in moving.size():
		var foot: StringName = moving[i]
		var from: Vector3 = fa[foot]
		var to: Vector3 = fb[foot]
		var start: float = lift + share * i
		var step := {&"foot": foot, &"from": from, &"to": to, &"planted": false,
			&"lift_at": start, &"land_at": start + share,
			&"peak_at": a.step_peak_at if custom else s.peak_at}
		step[&"height"] = a.step_height if custom else auto_height(_ground_distance(from, to), seconds * share, s)
		out.append(step)
	return out


## Height of an automatic step [param distance] metres long with the foot [param seconds] in the air.
static func auto_height(distance: float, seconds: float, settings: SFStepSettings = null) -> float:
	var s: SFStepSettings = settings if settings != null else default_settings()
	var speed: float = distance / maxf(seconds, 1e-3)
	var run: float = clampf(inverse_lerp(s.walk_speed, s.run_speed, speed), 0.0, 1.0) if s.run_speed > s.walk_speed else 0.0
	return clampf(distance * lerpf(s.walk_lift, s.run_lift, run), s.min_height, maxf(s.max_height, s.min_height))


## Puts the feet of [param pose] (the inbetween at raw share [param t] of the way from [param a])
## where [param steps] say: planted feet on their spot, stepping feet on their arc.
static func apply(pose: SFPose, steps: Array[Dictionary], t: float, a: SFKey, settings: SFStepSettings = null) -> void:
	var s: SFStepSettings = settings if settings != null else default_settings()
	for step in steps:
		var foot: StringName = step[&"foot"]
		if step[&"planted"]:
			if not pose.pins.has(foot):
				var from: Vector3 = step[&"from"]
				pose.pins[foot] = from.lerp(step[&"to"], SFEasing.apply(SFEasing.mode_of(a, LEGS[foot]), t))
			continue
		var raw: float = clampf(inverse_lerp(step[&"lift_at"], step[&"land_at"], t), 0.0, 1.0) if step[&"land_at"] > step[&"lift_at"] else (1.0 if t >= step[&"land_at"] else 0.0)
		var mode: StringName = a.part_spacing.get(LEGS[foot], s.swing_spacing)
		var p: float = SFEasing.apply(mode, raw)
		pose.pins[foot] = point_on_arc(step, p)


## Where a step's ankle is [param p] of the way along its path (0 = lift-off, 1 = landing).
static func point_on_arc(step: Dictionary, p: float) -> Vector3:
	var from: Vector3 = step[&"from"]
	var to: Vector3 = step[&"to"]
	var at: Vector3 = from.lerp(to, p)
	at.y += step[&"height"] * arc(p, step[&"peak_at"])
	return at


## Shape of the arc: 0 at both ends, 1 at [param peak_at] of the way.
static func arc(p: float, peak_at: float) -> float:
	if p <= 0.0 or p >= 1.0:
		return 0.0
	var k: float = log(0.5) / log(clampf(peak_at, 0.05, 0.95))
	return sin(PI * pow(p, k))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _ground_distance(from: Vector3, to: Vector3) -> float:
	return _flat(to - from).length()
