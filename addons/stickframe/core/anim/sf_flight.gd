@tool
class_name SFFlight
extends RefCounted
## Flights: the body in the air keeps its momentum (docs/ANIMATION_SYSTEM.md "Flight", #89).
##
## A flight starts at the first [member SFKey.airborne] key and ends at the next key on the ground
## (the landing). Air keys in between shape the body; the arc moves it. The point that flies is the
## centre of mass when the caller can measure it ([param point_of] below), else the root.
##
## Take-off velocity is the velocity of that point over the segment into the first air key. The
## flight's mode ([member SFKey.flight_mode] of its first key) picks the arc:
## - MOMENTUM: constant horizontal speed, game gravity. The arc lands when the point comes down to
##   the landing key's height; [method get_landing_fix] says how far the landing key is off.
## - LANDING_SPOT: same take-off direction, speed scaled so the arc hits the landing key's spot;
##   the landing frame follows.
## - FIT_KEYS (default): the landing key stays where and when it is. The arc leaves in the take-off
##   direction (same angle up), moves at a constant horizontal speed so it reaches the landing spot
##   on the landing frame, and its gravity is whatever makes it come down there (anime cheat).
##   Reports the gravity and the speed change against the take-off. When the take-off direction
##   can't come down there (e.g. aimed below the landing), a constant-acceleration arc that leaves
##   with the take-off velocity is used instead.
##
## [param point_of] is a Callable (SFPose) -> Vector3 in the same space as [member SFPose.root]
## (the editor passes the centre of mass). The correction moves the root and the pins together, so
## limbs keep what the keys say relative to the body.

## Below this horizontal speed (m/s) a jump counts as straight up for LANDING_SPOT.
const MIN_HORIZONTAL_SPEED: float = 0.05

static var _default_gravity: float = -1.0


## Game gravity from a default [SFPhysicsTuning] (m/s², positive).
static func default_gravity() -> float:
	if _default_gravity < 0.0:
		_default_gravity = SFPhysicsTuning.new().get_gravity()
	return _default_gravity


## Every flight of [param anim], in order: {prev, first, last_air, landing, mode}. "prev" is the
## key before take-off (null when the clip starts in the air), "landing" the first key on the
## ground after it (null when the clip ends in the air).
static func find_flights(anim: SFAnimation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var prev: SFKey = null
	var current: Dictionary = {}
	for key in anim.keys:
		if key == null or key.pose == null:
			continue
		if key.airborne:
			if current.is_empty():
				current = {&"prev": prev, &"first": key, &"last_air": key, &"landing": null, &"mode": key.flight_mode}
			else:
				current[&"last_air"] = key
		elif not current.is_empty():
			current[&"landing"] = key
			out.append(current)
			current = {}
		prev = key
	if not current.is_empty():
		out.append(current)
	return out


## The flight [param frame] is in (from its first air key up to, not including, its landing), or {}.
static func flight_at(anim: SFAnimation, frame: float) -> Dictionary:
	for flight in find_flights(anim):
		var first: SFKey = flight[&"first"]
		var landing: SFKey = flight[&"landing"]
		if frame >= first.frame and (landing == null or frame < landing.frame):
			return flight
	return {}


## Solves [param flight]: {mode, p0, v0, acc, duration (s, INF without a landing), land_frame
## (float), land_point, keyed_frame, keyed_point, takeoff_speed, speed_scale (arc speed / take-off
## speed), exaggeration {side (m/s², sideways push in the air), gravity (× game gravity)}, fallback
## (true when the chosen mode had no solution and FIT_KEYS was used)}.
static func solve(anim: SFAnimation, flight: Dictionary, point_of: Callable = Callable(), gravity: float = -1.0) -> Dictionary:
	var g: float = gravity if gravity > 0.0 else default_gravity()
	var rate: float = maxf(anim.authoring_rate, 1)
	var first: SFKey = flight[&"first"]
	var prev: SFKey = flight[&"prev"]
	var landing: SFKey = flight[&"landing"]
	var p0: Vector3 = _point(first.pose, point_of)
	var v0 := Vector3.ZERO
	if prev != null and first.frame > prev.frame:
		v0 = (p0 - _point(prev.pose, point_of)) * rate / float(first.frame - prev.frame)
	var gvec := Vector3(0, -g, 0)
	var out: Dictionary = {&"mode": flight[&"mode"], &"p0": p0, &"v0": v0, &"acc": gvec, &"duration": INF,
		&"land_frame": INF, &"land_point": Vector3.INF, &"keyed_frame": INF, &"keyed_point": Vector3.INF,
		&"takeoff_speed": v0.length(), &"speed_scale": 1.0, &"exaggeration": {}, &"fallback": false, &"first_frame": first.frame}
	if landing == null:
		return out
	var p1: Vector3 = _point(landing.pose, point_of)
	out[&"keyed_frame"] = float(landing.frame)
	out[&"keyed_point"] = p1
	var mode: SFKey.FlightMode = flight[&"mode"]
	if mode == SFKey.FlightMode.MOMENTUM:
		var t: float = _fall_time(p0.y, v0.y, p1.y, g)
		if is_finite(t):
			out[&"duration"] = t
			out[&"land_point"] = p0 + v0 * t + 0.5 * gvec * t * t
		else:
			mode = SFKey.FlightMode.FIT_KEYS
	elif mode == SFKey.FlightMode.LANDING_SPOT:
		var d := Vector2(p1.x - p0.x, p1.z - p0.z)
		var h := Vector2(v0.x, v0.z)
		var dy: float = p1.y - p0.y
		if h.length() < MIN_HORIZONTAL_SPEED or d.length() < 1e-4:
			# Straight up (or no distance): only the timing follows from the fall.
			var t2: float = _fall_time(p0.y, v0.y, p1.y, g)
			if is_finite(t2):
				out[&"duration"] = t2
				out[&"land_point"] = p0 + Vector3(0, v0.y * t2 - 0.5 * g * t2 * t2, 0)
			else:
				mode = SFKey.FlightMode.FIT_KEYS
		else:
			# Same elevation angle, aimed at the spot: x = s·c·t, y = s·sn·t − g t²/2.
			var dist: float = d.length()
			var elev: float = atan2(v0.y, h.length())
			var c: float = cos(elev)
			var denom: float = 2.0 * c * c * (dist * tan(elev) - dy)
			if denom > 1e-6:
				var s: float = sqrt(g * dist * dist / denom)
				var t3: float = dist / (s * c)
				var dir: Vector2 = d / dist
				var v: Vector3 = Vector3(dir.x * s * c, s * sin(elev), dir.y * s * c)
				out[&"v0"] = v
				out[&"speed_scale"] = s / maxf(v0.length(), 1e-6)
				out[&"duration"] = t3
				out[&"land_point"] = p1
			else:
				mode = SFKey.FlightMode.FIT_KEYS
	if mode == SFKey.FlightMode.FIT_KEYS:
		out[&"fallback"] = flight[&"mode"] != SFKey.FlightMode.FIT_KEYS
		var tk: float = maxf((landing.frame - first.frame) / rate, 1e-3)
		var dh := Vector2(p1.x - p0.x, p1.z - p0.z)
		var h0 := Vector2(v0.x, v0.z)
		# Take-off direction kept: same angle up; horizontal speed fixed by distance and time.
		var vy: float = v0.y if h0.length() < MIN_HORIZONTAL_SPEED else dh.length() / tk * v0.y / h0.length()
		var g_fit: float = 2.0 * (vy * tk - (p1.y - p0.y)) / (tk * tk)
		var v: Vector3
		var acc: Vector3
		if g_fit > 0.0:
			v = Vector3(dh.x / tk, vy, dh.y / tk)
			acc = Vector3(0, -g_fit, 0)
		else:
			v = v0
			acc = 2.0 * (p1 - p0 - v0 * tk) / (tk * tk)
		out[&"v0"] = v
		out[&"acc"] = acc
		out[&"speed_scale"] = v.length() / maxf(v0.length(), 1e-6)
		out[&"duration"] = tk
		out[&"land_point"] = p1
		out[&"exaggeration"] = {&"side": Vector2(acc.x, acc.z).length(), &"gravity": -acc.y / g}
	out[&"mode"] = mode
	out[&"land_frame"] = first.frame + float(out[&"duration"]) * rate
	return out


## Where the flying point is [param seconds] after the first air key. Stops at the landing.
static func point_at(solution: Dictionary, seconds: float) -> Vector3:
	var t: float = clampf(seconds, 0.0, solution[&"duration"])
	return solution[&"p0"] + solution[&"v0"] * t + 0.5 * solution[&"acc"] * t * t


## Moves [param pose] (sampled at [param frame] of a flight) so its flying point is on the arc.
## The root and every pin move by the same amount. Returns [param pose].
static func place(pose: SFPose, anim: SFAnimation, frame: float, solution: Dictionary, point_of: Callable = Callable()) -> SFPose:
	var seconds: float = (frame - float(solution[&"first_frame"])) / maxf(anim.authoring_rate, 1)
	var shift: Vector3 = point_at(solution, seconds) - _point(pose, point_of)
	if not shift.is_finite() or shift.is_zero_approx():
		return pose
	pose.root.origin += shift
	for end: StringName in pose.pins:
		pose.pins[end] += shift
	return pose


## How far the landing key is from where the arc lands: {frames (int, + = later), offset (Vector3,
## where the key's point must move), frame (int, the frame it should be on)}. Empty without a
## landing, in FIT_KEYS, or when the key already matches.
static func get_landing_fix(solution: Dictionary, flight: Dictionary) -> Dictionary:
	var landing: SFKey = flight[&"landing"]
	if landing == null or solution[&"mode"] == SFKey.FlightMode.FIT_KEYS:
		return {}
	var last_air: SFKey = flight[&"last_air"]
	var want: int = maxi(roundi(solution[&"land_frame"]), last_air.frame + 1)
	var offset: Vector3 = solution[&"land_point"] - solution[&"keyed_point"]
	offset.y = 0.0  # the arc lands at the key's own height
	if want == landing.frame and offset.length() < 0.01:
		return {}
	return {&"frames": want - landing.frame, &"offset": offset, &"frame": want}


## Moves the landing key, and every key after it, to where the arc lands: [param fix] from
## [method get_landing_fix]. Later keys move by the same frames and distance, so the rest of the
## clip stays as keyed. False (nothing changed) when keys would collide.
static func apply_landing_fix(anim: SFAnimation, flight: Dictionary, fix: Dictionary) -> bool:
	var landing: SFKey = flight[&"landing"]
	if landing == null or fix.is_empty():
		return false
	var frames: int = fix[&"frames"]
	var ok: bool = anim.shift_frames(landing.frame, frames) if frames > 0 else anim.shift_frames(landing.frame + frames, frames)
	if not ok:
		return false
	var offset: Vector3 = fix[&"offset"]
	for key in anim.keys:
		if key == null or key.pose == null or key.frame < landing.frame:
			continue
		key.pose.root.origin += offset
		for end: StringName in key.pose.pins:
			key.pose.pins[end] += offset
	return true


## Seconds until a point at height [param y0] moving up at [param vy] comes down to [param y1]
## (the falling branch); INF when it never gets there.
static func _fall_time(y0: float, vy: float, y1: float, g: float) -> float:
	var disc: float = vy * vy + 2.0 * g * (y0 - y1)
	if disc < 0.0:
		return INF
	var t: float = (vy + sqrt(disc)) / g
	return t if t > 0.0 else INF


static func _point(pose: SFPose, point_of: Callable) -> Vector3:
	if point_of.is_valid():
		var p: Vector3 = point_of.call(pose)
		if p.is_finite():
			return p
	return pose.root.origin
