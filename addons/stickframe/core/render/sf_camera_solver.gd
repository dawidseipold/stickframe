@tool
class_name SFCameraSolver
extends RefCounted
## Turns an [SFCameraData] into one [SFCameraState] per game tick (docs/CAMERA_DIRECTOR.md §2).
##
## Order per tick: the keys give position, turn and lens (smooth, linear or held between keys); a
## rail replaces the position; a follow target adds its (damped) point to the position, except on
## locked axes; a look-at target turns the camera to its (damped) point, keeping the keyed roll;
## shakes add a decaying wobble. Damping is a lag simulated tick by tick from tick 0, so the whole
## range is solved at once and the same scene always gives the same states (deterministic, no
## randomness outside the shakes' seeds).

## Seconds of one tick.
const TICK: float = 1.0 / SFClock.TICKS_PER_SECOND


## States for ticks 0..[param length] - 1. [param point_of] gives a target's point on a tick:
## (SFCameraTarget, int) -> Vector3, without the target's offset. Without it targets are ignored.
static func solve(camera: SFCameraData, length: int, point_of: Callable = Callable()) -> Array[SFCameraState]:
	var out: Array[SFCameraState] = []
	var follow_on: bool = point_of.is_valid() and camera.follow != null and camera.follow.enabled
	var look_on: bool = point_of.is_valid() and camera.look_at != null and camera.look_at.enabled
	var follow_point := Vector3.ZERO
	var look_point := Vector3.ZERO
	for tick in maxi(length, 1):
		var state: SFCameraState = sample_keys(camera, tick)
		var origin: Vector3 = state.transform.origin
		var basis: Basis = state.transform.basis
		if follow_on:
			var raw: Vector3 = point_of.call(camera.follow, tick) + camera.follow.offset
			follow_point = raw if tick == 0 else _damp(follow_point, raw, camera.follow.damping)
			var followed: Vector3 = follow_point + origin
			origin = Vector3(
				origin.x if camera.follow.lock_x else followed.x,
				origin.y if camera.follow.lock_y else followed.y,
				origin.z if camera.follow.lock_z else followed.z)
		if look_on:
			var raw_aim: Vector3 = point_of.call(camera.look_at, tick) + camera.look_at.offset
			look_point = raw_aim if tick == 0 else _damp(look_point, raw_aim, camera.look_at.damping)
			basis = aim(origin, look_point, roll_of(basis))
		state.transform = Transform3D(basis, origin)
		_add_shakes(camera, tick, state)
		out.append(state)
	return out


## The state the keys alone give on [param tick] (no targets, no shakes).
static func sample_keys(camera: SFCameraData, tick: float) -> SFCameraState:
	var state := SFCameraState.new()
	state.projection = camera.projection
	var keys: Array[SFCameraKey] = []
	for key in camera.keys:
		if key != null:
			keys.append(key)
	if keys.is_empty():
		return state
	var i: int = 0
	while i + 1 < keys.size() and keys[i + 1].tick <= tick:
		i += 1
	var a: SFCameraKey = keys[i]
	if tick <= keys[0].tick or i + 1 >= keys.size() or a.ease == SFCameraKey.Ease.HOLD:
		if tick < keys[0].tick:
			a = keys[0]
		_copy_key(a, state, camera)
		return state
	var b: SFCameraKey = keys[i + 1]
	var t: float = (tick - a.tick) / float(maxi(b.tick - a.tick, 1))
	var smooth: bool = a.ease == SFCameraKey.Ease.SMOOTH
	var u: float = t * t * (3.0 - 2.0 * t) if smooth else t
	var origin: Vector3
	if smooth:
		# Catmull-Rom through the neighbours, so a path of keys has no corners.
		var p0: Vector3 = keys[i - 1].transform.origin if i > 0 else a.transform.origin
		var p3: Vector3 = keys[i + 2].transform.origin if i + 2 < keys.size() else b.transform.origin
		origin = _catmull(p0, a.transform.origin, b.transform.origin, p3, u)
	else:
		origin = a.transform.origin.lerp(b.transform.origin, u)
	var qa: Quaternion = a.transform.basis.orthonormalized().get_rotation_quaternion()
	var qb: Quaternion = b.transform.basis.orthonormalized().get_rotation_quaternion()
	state.transform = Transform3D(Basis(qa.slerp(qb, u)), origin)
	state.fov = lerpf(a.fov, b.fov, u)
	state.size = lerpf(a.size, b.size, u)
	state.fisheye = lerpf(a.fisheye, b.fisheye, u)
	state.letterbox = lerpf(a.letterbox, b.letterbox, u)
	if camera.uses_rail():
		state.transform.origin = rail_point(camera, lerpf(a.rail_t, b.rail_t, u))
	return state


static func _copy_key(key: SFCameraKey, state: SFCameraState, camera: SFCameraData) -> void:
	state.transform = Transform3D(key.transform.basis.orthonormalized(), key.transform.origin)
	state.fov = key.fov
	state.size = key.size
	state.fisheye = key.fisheye
	state.letterbox = key.letterbox
	if camera.uses_rail():
		state.transform.origin = rail_point(camera, key.rail_t)


## The point [param t] (0..1) along the camera's rail.
static func rail_point(camera: SFCameraData, t: float) -> Vector3:
	var length: float = camera.rail.get_baked_length()
	return camera.rail.sample_baked(clampf(t, 0.0, 1.0) * length, true)


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


## One tick of lag towards [param target]: [param damping] seconds is the time constant.
static func _damp(current: Vector3, target: Vector3, damping: float) -> Vector3:
	if damping <= 0.0:
		return target
	return current.lerp(target, 1.0 - exp(-TICK / damping))


## A turn at [param from] looking at [param at], rolled by [param roll] radians about the view.
static func aim(from: Vector3, at: Vector3, roll: float = 0.0) -> Basis:
	var forward: Vector3 = at - from
	if forward.length_squared() < 1e-10:
		return Basis()
	forward = forward.normalized()
	var up: Vector3 = Vector3.UP if absf(forward.dot(Vector3.UP)) < 0.999 else Vector3(0, 0, -1)
	var b := Basis.looking_at(forward, up)
	return b.rotated(forward, roll) if absf(roll) > 1e-6 else b


## Roll of [param basis] about its view direction, radians (0 = horizon level).
static func roll_of(basis: Basis) -> float:
	var forward: Vector3 = -basis.z.normalized()
	var up: Vector3 = Vector3.UP if absf(forward.dot(Vector3.UP)) < 0.999 else Vector3(0, 0, -1)
	var level: Basis = Basis.looking_at(forward, up)
	return atan2(basis.y.dot(level.x), basis.y.dot(level.y))


## Shake offset on [param tick]: {position: Vector3, angles: Vector3 (radians)}.
static func shake_at(camera: SFCameraData, tick: int) -> Dictionary:
	var move := Vector3.ZERO
	var angles := Vector3.ZERO
	for shake in camera.shakes:
		if shake == null or tick < shake.tick or tick > shake.tick + shake.get_length_ticks():
			continue
		var t: float = (tick - shake.tick) * TICK
		var envelope: float = pow(0.5, t * shake.decay)
		var w: Vector3 = _wobble(shake, t)
		move += w * shake.amplitude * envelope
		angles += Vector3(w.y, w.x, w.z * 0.5) * deg_to_rad(shake.turn) * envelope
	return {&"position": move, &"angles": angles}


## Three smooth -1..1 wobbles from two sines each, phases from the seed.
static func _wobble(shake: SFCameraShake, t: float) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = shake.rng_seed
	var out := Vector3.ZERO
	for axis in 3:
		var p1: float = rng.randf() * TAU
		var p2: float = rng.randf() * TAU
		var f2: float = 1.7 + rng.randf() * 0.6
		out[axis] = 0.6 * sin(TAU * shake.frequency * t + p1) + 0.4 * sin(TAU * shake.frequency * f2 * t + p2)
	return out


static func _add_shakes(camera: SFCameraData, tick: int, state: SFCameraState) -> void:
	if camera.shakes.is_empty():
		return
	var s: Dictionary = shake_at(camera, tick)
	var b: Basis = state.transform.basis
	var angles: Vector3 = s[&"angles"]
	b = b * Basis.from_euler(angles)
	state.transform = Transform3D(b, state.transform.origin + state.transform.basis * (s[&"position"] as Vector3))
