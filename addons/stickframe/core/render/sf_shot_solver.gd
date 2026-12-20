@tool
class_name SFShotSolver
extends RefCounted
## The edited picture of a scene (docs/CAMERA_DIRECTOR.md §3, #36): which shot is on, the camera
## state after its transition, and the time track that maps shown ticks to scene time.
##
## Shots live in scene ticks, so they stay with the action when the time track slows it. A shot
## runs until the next one starts. Before the first shot the first shot's camera is shown.

## Strength of the whip smear at the middle of a whip.
const WHIP_SMEAR: float = 1.0


## Index of the shot on at scene [param tick] (-1 without shots).
static func shot_index(scene: SFScene, tick: float) -> int:
	var found: int = -1
	for i in scene.shots.size():
		var shot: SFShot = scene.shots[i]
		if shot == null:
			continue
		if shot.tick <= tick:
			found = i
		elif found < 0:
			return i
	return found


## The picture at scene time [param time] (fraction allowed). [param camera_states]: camera id →
## Array[SFCameraState] per scene tick (from [method SFCameraSolver.solve]). Returns
## {state: SFCameraState, shot: int, camera: StringName, smear: float (0..1, whip), flash: float
## (0..1, smash)}; an empty state without shots or cameras.
static func picture(scene: SFScene, camera_states: Dictionary, time: float) -> Dictionary:
	var out: Dictionary = {&"state": null, &"shot": -1, &"camera": &"", &"smear": 0.0, &"flash": 0.0}
	var i: int = shot_index(scene, time)
	if i < 0:
		return out
	var shot: SFShot = scene.shots[i]
	if not camera_states.has(shot.camera):
		return out
	out[&"shot"] = i
	out[&"camera"] = shot.camera
	var state: SFCameraState = state_at(camera_states[shot.camera], time)
	out[&"state"] = state
	var into: float = time - shot.tick
	var length: float = maxf(shot.transition_ticks, 1)
	if into < 0.0 or into >= length or i == 0:
		if shot.transition == SFShot.Transition.SMASH and into >= 0.0 and into < length:
			out[&"flash"] = 1.0 - into / length
		return out
	var prev: SFShot = scene.shots[i - 1]
	var u: float = into / length
	match shot.transition:
		SFShot.Transition.BLEND:
			if camera_states.has(prev.camera):
				out[&"state"] = blend(state_at(camera_states[prev.camera], time), state, u * u * (3.0 - 2.0 * u))
		SFShot.Transition.WHIP:
			if camera_states.has(prev.camera):
				var e: float = _whip_ease(u)
				out[&"state"] = blend(state_at(camera_states[prev.camera], time), state, e)
				out[&"smear"] = WHIP_SMEAR * sin(u * PI)
		SFShot.Transition.SMASH:
			out[&"flash"] = 1.0 - u
	return out


## A state between scene ticks: positions and lenses lerp, turns slerp.
static func state_at(states: Array, time: float) -> SFCameraState:
	if states.is_empty():
		return SFCameraState.new()
	var t: float = clampf(time, 0.0, states.size() - 1)
	var a: int = floori(t)
	var b: int = mini(a + 1, states.size() - 1)
	if a == b or is_equal_approx(t, a):
		return states[a]
	return blend(states[a], states[b], t - a)


## [param a] towards [param b] by [param u] (0..1).
static func blend(a: SFCameraState, b: SFCameraState, u: float) -> SFCameraState:
	var s := SFCameraState.new()
	var qa: Quaternion = a.transform.basis.orthonormalized().get_rotation_quaternion()
	var qb: Quaternion = b.transform.basis.orthonormalized().get_rotation_quaternion()
	s.transform = Transform3D(Basis(qa.slerp(qb, u)), a.transform.origin.lerp(b.transform.origin, u))
	s.projection = a.projection if u < 0.5 else b.projection
	s.fov = lerpf(a.fov, b.fov, u)
	s.size = lerpf(a.size, b.size, u)
	s.fisheye = lerpf(a.fisheye, b.fisheye, u)
	s.letterbox = lerpf(a.letterbox, b.letterbox, u)
	return s


static func _whip_ease(u: float) -> float:
	# Quintic in-out: almost still at both ends, nearly all the move in the middle.
	return 16.0 * u * u * u * u * u if u < 0.5 else 1.0 - pow(-2.0 * u + 2.0, 5.0) * 0.5


## Speed of the scene clock at scene time [param time] (speed spans only; holds are separate).
static func speed_at(scene: SFScene, time: float) -> float:
	var speed: float = 1.0
	for span in scene.time_spans:
		if span == null or span.kind != SFTimeSpan.Kind.SPEED or time < span.tick or time >= span.end_tick:
			continue
		var ramp: float = minf(span.ramp, (span.end_tick - span.tick) * 0.5)
		var w: float = 1.0
		if ramp > 0.0:
			w = clampf(minf(time - span.tick, span.end_tick - time) / ramp, 0.0, 1.0)
			w = w * w * (3.0 - 2.0 * w)
		speed = lerpf(1.0, span.speed, w)
	return maxf(speed, 0.01)


## Scene time of every shown tick, for a scene of [param length] scene ticks: the time track
## applied (slow spans show more ticks, fast ones fewer, holds repeat their tick). Deterministic.
static func shown_times(scene: SFScene, length: int) -> PackedFloat32Array:
	var holds: Array[SFTimeSpan] = []
	for span in scene.time_spans:
		if span != null and span.kind == SFTimeSpan.Kind.HOLD:
			holds.append(span)
	holds.sort_custom(func(a: SFTimeSpan, b: SFTimeSpan) -> bool: return a.tick < b.tick)
	var out := PackedFloat32Array()
	var t: float = 0.0
	var next_hold: int = 0
	var guard: int = length * 200 + 10000
	while t < length - 1e-4 and out.size() < guard:
		while next_hold < holds.size() and holds[next_hold].tick <= t:
			var h: SFTimeSpan = holds[next_hold]
			if h.tick > t - 1.0:
				for _i in h.hold_ticks:
					out.append(float(h.tick))
			next_hold += 1
		out.append(t)
		var step: float = speed_at(scene, t)
		# Never skip over a hold's tick.
		if next_hold < holds.size() and t + step > holds[next_hold].tick and t < holds[next_hold].tick:
			t = float(holds[next_hold].tick)
		else:
			t += step
	return out
