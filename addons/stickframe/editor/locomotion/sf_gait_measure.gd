@tool
class_name SFGaitMeasure
extends RefCounted
## Measures a locomotion cycle from its clip (#105): speed, step length, cadence, how long each
## foot stands, foot lift, hip bob, whether it flies, and how far a standing foot slides. Works
## the same on generated and hand-made cycles.

const FEET: Array[StringName] = [&"RightFoot", &"LeftFoot"]
## An ankle this close to its standing height counts as on the ground (metres).
const GROUND_TOLERANCE: float = 0.005


## Fills the measured fields of [param cycle] using [param rig] (a rig of the cycle's character).
## Returns the full readout, including "slide" (largest drift of a standing foot, metres) and
## per-tick "grounded" lists.
static func measure(cycle: SFGaitCycle, rig: SFPoseRig) -> Dictionary:
	var out: Dictionary = analyse(cycle.clip, rig)
	if out.is_empty():
		return out
	cycle.leg_length = out[&"leg"]
	cycle.speed = out[&"speed"]
	cycle.step_length = out[&"step_length"]
	cycle.cycle_ticks = out[&"cycle_ticks"]
	cycle.travel = out[&"travel"]
	cycle.duty = out[&"duty"]
	cycle.foot_lift = out[&"foot_lift"]
	cycle.hip_bob = out[&"hip_bob"]
	cycle.airborne = out[&"airborne"]
	return out


static func analyse(clip: SFAnimation, rig: SFPoseRig) -> Dictionary:
	if clip == null or clip.keys.size() < 2:
		return {}
	var frames: int = SFClipTiming.get_length_frames(clip)
	var ticks: int = SFClipTiming.get_length_ticks(clip)
	var leg: float = SFGaitGenerator.leg_length(rig)
	var ankle_y: float = SFGaitGenerator.ground_ankle(rig)
	rig.reset_all()
	var ball_y: float = rig.get_bone_transform(&"LeftToes").origin.y
	var first: SFPose = clip.keys[0].pose
	var last: SFPose = clip.keys[clip.keys.size() - 1].pose
	rig.apply(first)
	var hips_first: Vector3 = rig.get_bone_transform(&"Hips").origin
	rig.apply(last)
	var hips_last: Vector3 = rig.get_bone_transform(&"Hips").origin
	var last_frame: int = clip.keys[clip.keys.size() - 1].frame
	var travel: float = (hips_last.x - hips_first.x) * frames / maxf(last_frame, 1)
	var low: float = INF
	var high: float = -INF
	var lift: float = 0.0
	var down_ticks: Dictionary = {&"RightFoot": 0, &"LeftFoot": 0}
	var airborne: bool = false
	var slide: float = 0.0
	var planted: Dictionary = {}
	var grounded: Array = []
	for tick in ticks:
		var frame: float = SFClipTiming.tick_to_frame(tick, clip.authoring_rate)
		# What the viewer sees: the drawing on screen at this tick.
		rig.apply(SFClipTiming.sample(clip, frame, true, rig.skeleton))
		var y: float = rig.get_bone_transform(&"Hips").origin.y
		low = minf(low, y)
		high = maxf(high, y)
		var down: Array[StringName] = []
		for foot in FEET:
			var p: Vector3 = rig.get_bone_transform(foot).origin
			var ball: Vector3 = rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin
			lift = maxf(lift, p.y - ankle_y)
			# On the ground: flat (ankle at its standing height) or rolling over the ball.
			var contact: Vector3
			var kind: StringName
			if p.y - ankle_y <= GROUND_TOLERANCE:
				contact = p
				kind = &"flat"
			elif ball.y - ball_y <= GROUND_TOLERANCE:
				contact = ball
				kind = &"ball"
			else:
				planted.erase(foot)
				continue
			down.append(foot)
			down_ticks[foot] += 1
			if planted.has(foot) and planted[foot][0] == kind:
				var d: Vector3 = contact - planted[foot][1]
				slide = maxf(slide, Vector2(d.x, d.z).length())
			else:
				planted[foot] = [kind, contact]
		if down.is_empty():
			airborne = true
		grounded.append(down)
	var seconds: float = ticks / float(SFClock.TICKS_PER_SECOND)
	return {
		&"leg": leg,
		&"speed": travel / maxf(seconds, 1e-6),
		&"step_length": travel / 2.0,
		&"cycle_ticks": float(ticks),
		&"travel": travel,
		&"duty": (down_ticks[&"RightFoot"] + down_ticks[&"LeftFoot"]) / (2.0 * ticks),
		&"foot_lift": lift,
		&"hip_bob": high - low,
		&"airborne": airborne,
		&"slide": slide,
		&"grounded": grounded,
	}
