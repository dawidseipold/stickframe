@tool
class_name SFStickSkills
extends RefCounted
## Fire and lightning skills on the stick model (#228, Dawid 2026-12-21: "new skills built on the
## effects we already have"). Fire is v44's own flames (SFStickFx: the same birth, rise, drift,
## cooling, filter and palette as red's cleaver fire), emitted by a skill's shape: flying balls,
## columns, rings, cones, auras, paths. Lightning is drawn the same way from jagged bolts: a white
## core in a glow of the effect's colour, re-jagged and flickering every few ticks like the 3D
## strike (white core, colour glow, re-strikes), at the stick model's pixel scale.
##
## A skill kind's preset (SFStickEffect.KINDS) holds [code]skill[/code] (the shape) and its
## numbers. Everything is in clip pixels (X forward, Y down, Z to the side viewer), measured on
## red, who is about 48 px tall. Time-based and seeded only: a bake is always the same.

## Lightning colour when the effect has none: light violet-blue, like the plugin's strike.
const BOLT_COLOUR: Color = Color(0.32, 0.44, 1.0)
## How long a skill's fire or light lasts after its emission ends (ms), unless its preset says.
const AFTER_MS: float = 450.0
## A flame's radius at radius 1 (v44: 2.65 + heat × 1.39 at red's skill heat), pixels.
const FLAME_RADIUS: float = 3.4
## Field levels where the lightning palette changes (glow, colour, light, core).
const BOLT_LEVELS: PackedInt32Array = [34, 80, 150, 215]


## Whether [param kind] is drawn here.
static func is_skill(kind: StringName) -> bool:
	return SFStickEffect.KINDS.has(kind) and (SFStickEffect.KINDS[kind][7] as Dictionary).has(&"skill")


static func params(kind: StringName) -> Dictionary:
	return SFStickEffect.KINDS[kind][7]


## Numbers of a skill's shape that are distances (scaled by the effect's reach) and counts (by
## its amount).
const DISTANCE_KEYS: Array[StringName] = [&"reach", &"length", &"hop", &"speed", &"throw", &"ahead", &"spacing", &"area", &"ring", &"travel", &"lean", &"drop", &"half"]
const COUNT_KEYS: Array[StringName] = [&"count", &"arcs", &"throws", &"ground_arcs", &"per_row", &"burst_per_row"]


## The skill's numbers with the effect's reach and amount applied.
static func tuned(e: SFStickEffect) -> Dictionary:
	var p: Dictionary = params(e.kind).duplicate()
	if is_equal_approx(e.reach, 1.0) and is_equal_approx(e.amount, 1.0):
		return p
	for key: StringName in DISTANCE_KEYS:
		if p.has(key):
			p[key] = float(p[key]) * e.reach
	# Defaults that weren't written in the preset still stretch.
	for key: StringName in [&"reach", &"length", &"hop", &"speed", &"throw", &"spacing"]:
		if not p.has(key) and not is_equal_approx(e.reach, 1.0):
			p[key] = _DEFAULTS.get(key, 0.0) * e.reach
	for key: StringName in COUNT_KEYS:
		var base: int = int(p.get(key, _COUNT_DEFAULTS.get(key, 0)))
		if base > 0:
			p[key] = maxi(1, roundi(base * e.amount))
	return p


## Strikes start this many stick pixels above the ground, above any stage view.
const SKY_HEIGHT: float = 700.0
## Defaults the shapes use when a preset doesn't say (kept in step with the code below).
const _DEFAULTS: Dictionary = {&"reach": 30.0, &"length": 90.0, &"hop": 34.0, &"speed": 120.0, &"throw": 26.0, &"spacing": 30.0}
const _COUNT_DEFAULTS: Dictionary = {&"count": 1, &"arcs": 4, &"throws": 2, &"ground_arcs": 3}


## Frames after its end that [param e] still draws (fire burning out, lightning fading).
static func after_frames(e: SFStickEffect, rate: float) -> int:
	return ceili(float(params(e.kind).get(&"after", AFTER_MS)) * rate / 1000.0)


## Draws skill [param e] at clip [param frame] into [param image]; [param figure] is the figure
## alone (fire never covers it).
static func draw(image: Image, figure: Image, clip: SFStickClip, frame: int, extra_ms: float, view: SFStickView, e: SFStickEffect) -> void:
	var p: Dictionary = tuned(e)
	var t: float = (frame - e.frame) * 1000.0 / clip.rate + extra_ms
	if t < 0.0:
		return
	var ctx: Dictionary = _context(clip, e, p, frame, t)
	if SFStickEffect.category_of(e.kind) == &"lightning":
		_lightning(image, figure, clip, view, e, p, ctx)
	elif p.has(&"blaze"):
		SFStickBlaze.draw(image, figure, clip, view, e, p, ctx)
	else:
		_fire(image, figure, clip, view, e, p, ctx)


## Where and how a skill runs: start point, aim, flat forward, size, seed, time.
static func _context(clip: SFStickClip, e: SFStickEffect, p: Dictionary, frame: int, t: float) -> Dictionary:
	var ground: bool = bool(p.get(&"ground", false))
	var o: Vector3 = SFStickEffect.start_point(clip, e, ground)
	var f: Vector3 = SFStickEffect.direction(clip, e, e.frame)
	if not e.moves.is_empty():
		# On a path: where it is and how it aims now.
		o = SFStickEffect.point_at(clip, e, frame)
		f = SFStickEffect.direction(clip, e, frame)
	if f.length_squared() < 1e-6:
		f = Vector3.RIGHT
	f = f.normalized()
	var h := Vector3(f.x, 0.0, f.z)
	h = h.normalized() if h.length_squared() > 0.04 else Vector3(1.0 if f.x >= 0.0 else -1.0, 0.0, 0.0)
	if bool(p.get(&"flat", false)):
		f = h
	if bool(p.get(&"facing", false)) and e.aim == SFStickEffect.Aim.FOLLOW_MOTION:
		# Where the figure faces (clip space forward), not where the anchor moves.
		f = Vector3.RIGHT
		h = Vector3.RIGHT
	return {
		&"o": o, &"f": f, &"h": h, &"size": e.size_at(frame), &"seed": e.rng_seed, &"t": t,
		&"emit": e.length * 1000.0 / clip.rate if e.length > 0 else INF, &"frame": frame, &"rate": clip.rate,
		&"start_frame": e.frame,
	}


# --- Small helpers -----------------------------------------------------------------------------------

## A seeded number in [0, 1).
static func _h(seed: int, i: float) -> float:
	var x: float = sin(float(seed) * 12.9898 + i * 78.233) * 43758.5453
	return x - floorf(x)


static func _hr(seed: int, i: float, lo: float, hi: float) -> float:
	return lo + (hi - lo) * _h(seed, i)


## A seeded unit vector (any direction in 3D).
static func _sphere(seed: int, i: float) -> Vector3:
	var z: float = _hr(seed, i, -1.0, 1.0)
	var a: float = _hr(seed, i + 0.5, 0.0, TAU)
	var r: float = sqrt(maxf(0.0, 1.0 - z * z))
	return Vector3(r * cos(a), r * sin(a), z)


## [param dir] turned by up to [param spread] radians, seeded.
static func _spread(dir: Vector3, spread: float, seed: int, i: float) -> Vector3:
	return (dir + _sphere(seed, i) * tan(spread) * _h(seed, i + 0.25)).normalized()


## Turns [param dir] about the vertical by [param a] radians.
static func _yaw(dir: Vector3, a: float) -> Vector3:
	return dir.rotated(Vector3.UP, a)


## Turns [param dir] up (towards -Y) by [param a] radians in its own vertical plane.
static func _pitch(dir: Vector3, a: float) -> Vector3:
	var axis: Vector3 = dir.cross(Vector3.DOWN)
	if axis.length_squared() < 1e-6:
		return dir
	return dir.rotated(axis.normalized(), a)


## The pose at [param ms] after the skill started.
static func _pose(clip: SFStickClip, ctx: Dictionary, ms: float) -> SFStickPose:
	var f: float = float(ctx[&"start_frame"]) + ms * float(ctx[&"rate"]) / 1000.0
	return SFStickTiming.pose_at(clip, minf(f, clip.get_length_frames() - 1))


# --- Fire --------------------------------------------------------------------------------------------

## v44 flames born every row_ms while the skill emits; each shape says where they are born, how
## they fly and how long they live. They are drawn exactly like the cleaver's fire.
static func _fire(image: Image, figure: Image, clip: SFStickClip, view: SFStickView, e: SFStickEffect, p: Dictionary, ctx: Dictionary) -> void:
	var t: float = ctx[&"t"]
	var step: float = float(p.get(&"row_ms", 8.0))
	var longest: float = float(p.get(&"life", 0.3)) * 1600.0
	var stop: float = minf(t, _fire_emit_end(p, ctx))
	var b: float = maxf(0.0, ceilf((t - longest) / step) * step)
	var size: float = ctx[&"size"]
	var drag_k: float = float(p.get(&"drag", 3.0))
	var flames: Array = []
	var row: int = 0
	while b <= stop:
		var age: float = (t - b) * 0.001
		var born: Array = _fire_spawn(clip, ctx, p, b)
		for i in born.size():
			var s: Array = born[i]
			var life: float = s[3]
			if age >= life:
				continue
			var vel: Vector3 = s[1]
			var d: float = (1.0 - exp(-age * drag_k)) / drag_k
			var sp: Vector2 = view.to_screen(s[0] + vel * d)
			flames.append([sp.x, sp.y, vel.length(), age, float(s[2]) * FLAME_RADIUS * size, 0.0, 0.0, life, s[4]])
		b += step
		row += 1
	SFStickFx._raster_flames(image, figure, flames, SFStickFx._palette(e))


## When the skill stops making flames (ms after it starts).
static func _fire_emit_end(p: Dictionary, ctx: Dictionary) -> float:
	var emit: float = ctx[&"emit"]
	match String(p[&"skill"]):
		"balls":
			return _balls_end(p, ctx)
		"nova", "flare":
			return minf(emit, float(p.get(&"burst_ms", 90.0)))
	return emit


## Flames born at [param b] ms: [position, velocity (px/s), radius, life (s), turbulence].
static func _fire_spawn(clip: SFStickClip, ctx: Dictionary, p: Dictionary, b: float) -> Array:
	match String(p[&"skill"]):
		"balls":
			return _spawn_balls(ctx, p, b)
		"columns":
			return _spawn_columns(ctx, p, b)
		"ring":
			return _spawn_ring(ctx, p, b)
		"nova", "flare":
			return _spawn_nova(clip, ctx, p, b)
		"cone":
			return _spawn_cone(clip, ctx, p, b)
		"aura":
			return _spawn_aura(clip, ctx, p, b)
		"path":
			return _spawn_path(clip, ctx, p, b)
		"wave":
			return _spawn_wave(ctx, p, b)
	return []


static func _flame(pos: Vector3, vel: Vector3, r: float, life: float, seed: int, i: float) -> Array:
	return [pos, vel, r, life, _hr(seed, i + 9.1, -1.0, 1.0)]


## The balls of a "balls" skill: [start, direction, speed, delay ms, flight ms, helix phase].
static func _balls(p: Dictionary, ctx: Dictionary) -> Array:
	var o: Vector3 = ctx[&"o"]
	var f: Vector3 = ctx[&"f"]
	var h: Vector3 = ctx[&"h"]
	var size: float = ctx[&"size"]
	var seed: int = ctx[&"seed"]
	var n: int = int(p.get(&"count", 1))
	var speed: float = float(p.get(&"speed", 220.0)) * size
	var reach: float = float(p.get(&"reach", 160.0)) * size
	var gap: float = float(p.get(&"gap", 0.0))
	var fan: float = deg_to_rad(float(p.get(&"fan", 0.0)))
	var drop: float = float(p.get(&"drop", 0.0)) * size
	var area: float = float(p.get(&"area", 0.0)) * size
	var out: Array = []
	for i in n:
		var start: Vector3 = o
		var dir: Vector3 = f
		if drop > 0.0:
			# Falling from the sky onto a spot ahead (meteor, rain).
			var target: Vector3 = Vector3(o.x, 0.0, o.z) + h * (float(p.get(&"ahead", 50.0)) * size + _hr(seed, i, 0.0, area))
			target += Vector3(0.0, 0.0, _hr(seed, i + 0.3, -0.5, 0.5) * area * 0.6)
			start = target + Vector3(0.0, -drop, 0.0) - h * drop * float(p.get(&"slant", 0.0))
			dir = (target - start).normalized()
			out.append([start, dir, speed, gap * i, (target - start).length() / speed * 1000.0, float(i)])
			continue
		if n > 1 and fan > 0.0:
			dir = _pitch(f, lerpf(-fan, fan, float(i) / (n - 1)))
		out.append([start, dir, speed, gap * i, reach / speed * 1000.0, float(i) * TAU / maxf(1.0, n)])
	return out


static func _balls_end(p: Dictionary, ctx: Dictionary) -> float:
	var end: float = 0.0
	for ball: Array in _balls(p, ctx):
		end = maxf(end, float(ball[3]) + float(ball[4]) + float(p.get(&"burst_ms", 0.0)))
	return end


static func _spawn_balls(ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var spread: float = float(p.get(&"spread", 4.0)) * size
	var per: int = int(p.get(&"per_row", 5))
	var helix: float = float(p.get(&"helix", 0.0)) * size
	var turns: float = float(p.get(&"turns", 2.0))
	var burst_ms: float = float(p.get(&"burst_ms", 0.0))
	var burst_speed: float = float(p.get(&"burst_speed", 120.0)) * size
	var life: float = float(p.get(&"life", 0.2))
	var k: int = 0
	for ball: Array in _balls(p, ctx):
		k += 1
		var local: float = b - float(ball[3])
		var flight: float = ball[4]
		if local < 0.0:
			continue
		var dir: Vector3 = ball[1]
		var speed: float = ball[2]
		if local <= flight:
			var at: Vector3 = ball[0] + dir * speed * local * 0.001
			if helix > 0.0:
				var side: Vector3 = dir.cross(Vector3.DOWN).normalized() if absf(dir.y) < 0.95 else Vector3.BACK
				var up: Vector3 = side.cross(dir).normalized()
				var a: float = float(ball[5]) + local * 0.001 * TAU * turns
				at += (side * cos(a) + up * sin(a)) * helix
			for j in per:
				var q: float = b * 0.37 + k * 101.0 + j * 7.0
				var off: Vector3 = _sphere(seed, q) * spread * _h(seed, q + 2.0)
				var vel: Vector3 = -dir * speed * 0.15 + _sphere(seed, q + 4.0) * 18.0
				out.append(_flame(at + off, vel, _hr(seed, q + 6.0, 0.75, 1.25) * float(p.get(&"radius", 1.0)), life * _hr(seed, q + 8.0, 0.6, 1.0), seed, q))
		elif local <= flight + burst_ms:
			# Bursting where it lands or ends.
			var end: Vector3 = ball[0] + dir * speed * flight * 0.001
			for j in int(p.get(&"burst_per_row", 10)):
				var q: float = b * 0.53 + k * 131.0 + j * 5.0
				var v: Vector3 = _sphere(seed, q)
				if end.y >= -1.0 and v.y > 0.0:
					v.y = -v.y * 0.4
				out.append(_flame(end + v * 2.0, v * burst_speed * _hr(seed, q + 1.0, 0.4, 1.0), _hr(seed, q + 3.0, 0.8, 1.3) * float(p.get(&"radius", 1.0)), life * 1.6 * _hr(seed, q + 5.0, 0.6, 1.0), seed, q))
	return out


## Columns of fire standing on the ground: pillars, walls, eruptions, cages, tornadoes, geysers.
static func _spawn_columns(ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var o: Vector3 = ctx[&"o"]
	var h: Vector3 = ctx[&"h"]
	var n: int = int(p.get(&"count", 1))
	var height: float = float(p.get(&"height", 60.0)) * size
	var width: float = float(p.get(&"width", 6.0)) * size
	var depth: float = float(p.get(&"depth", 6.0)) * size
	var ahead: float = float(p.get(&"ahead", 30.0)) * size
	var spacing: float = float(p.get(&"spacing", 22.0)) * size
	var gap: float = float(p.get(&"gap", 60.0))
	var ring: float = float(p.get(&"ring", 0.0)) * size
	var rise: float = float(p.get(&"rise", 90.0)) * size
	var grow_ms: float = float(p.get(&"grow_ms", 120.0))
	var last_ms: float = float(p.get(&"last_ms", INF))
	var per: int = int(p.get(&"per_row", 6))
	var swirl: float = float(p.get(&"swirl", 0.0))
	var travel: float = float(p.get(&"travel", 0.0)) * size
	var life: float = float(p.get(&"life", 0.25))
	var base0 := Vector3(o.x, 0.0, o.z) + h * ahead
	var side: Vector3 = h.cross(Vector3.DOWN).normalized()
	for i in n:
		var base: Vector3 = base0 + h * spacing * i
		if ring > 0.0:
			var a: float = TAU * i / n
			base = Vector3(o.x, 0.0, o.z) + (h * cos(a) + side * sin(a)) * ring
		var local: float = b - gap * i
		if local < 0.0 or local > last_ms:
			continue
		base += h * travel * local * 0.001
		var grown: float = minf(1.0, local / maxf(1.0, grow_ms))
		for j in per:
			var q: float = b * 0.41 + i * 97.0 + j * 11.0
			var u: float = _h(seed, q)
			var y: float = -height * grown * u
			var pos: Vector3
			if swirl > 0.0:
				# A turning funnel: wider as it goes up.
				var a2: float = local * 0.001 * TAU * swirl + j * TAU / per
				var r: float = width * (0.35 + 0.65 * u)
				pos = base + Vector3(0.0, y, 0.0) + (h * cos(a2) + side * sin(a2)) * r
			else:
				pos = base + Vector3(0.0, y, 0.0) + h * _hr(seed, q + 1.0, -0.5, 0.5) * width + side * _hr(seed, q + 2.0, -0.5, 0.5) * depth
			var vel := Vector3(_hr(seed, q + 3.0, -10.0, 10.0), -rise * _hr(seed, q + 4.0, 0.6, 1.0), 0.0)
			out.append(_flame(pos, vel, _hr(seed, q + 5.0, 0.8, 1.3) * float(p.get(&"radius", 1.0)) * (1.15 - 0.4 * u), life * _hr(seed, q + 6.0, 0.6, 1.0), seed, q))
	return out


## A ring of fire running out along the ground from the start, in every direction (3D).
static func _spawn_ring(ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var o: Vector3 = ctx[&"o"]
	var centre := Vector3(o.x, 0.0, o.z)
	var r: float = float(p.get(&"speed", 180.0)) * size * b * 0.001
	var n: int = int(p.get(&"per_row", 18))
	var life: float = float(p.get(&"life", 0.25))
	for j in n:
		var q: float = b * 0.29 + j * 13.0
		var a: float = TAU * (j + _h(seed, q)) / n
		var pos: Vector3 = centre + Vector3(cos(a), 0.0, sin(a)) * r
		out.append(_flame(pos, Vector3(cos(a) * 30.0, -float(p.get(&"rise", 60.0)) * size, sin(a) * 30.0), _hr(seed, q + 1.0, 0.8, 1.3) * float(p.get(&"radius", 1.0)), life * _hr(seed, q + 2.0, 0.6, 1.0), seed, q))
	return out


## A burst of fire flying out in every direction from the anchor (a nova, or a small flare).
static func _spawn_nova(clip: SFStickClip, ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var at: Vector3 = ctx[&"o"]
	var speed: float = float(p.get(&"speed", 160.0)) * size
	var life: float = float(p.get(&"life", 0.3))
	for j in int(p.get(&"per_row", 16)):
		var q: float = b * 0.61 + j * 17.0
		var v: Vector3 = _sphere(seed, q)
		out.append(_flame(at + v * 2.0 * size, v * speed * _hr(seed, q + 1.0, 0.5, 1.0), _hr(seed, q + 2.0, 0.9, 1.4) * float(p.get(&"radius", 1.0)), life * _hr(seed, q + 3.0, 0.6, 1.0), seed, q))
	return out


## Fire sprayed from the anchor along the aim, wider as it flies (breath, flamethrower).
static func _spawn_cone(clip: SFStickClip, ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var e_anchor: int = int(p.get(&"from", SFStickEffect.WEAPON_TIP))
	var at: Vector3 = SFStickEffect.anchor_point(_pose(clip, ctx, b), e_anchor)
	var f: Vector3 = ctx[&"f"]
	var speed: float = float(p.get(&"speed", 260.0)) * size
	var spread: float = deg_to_rad(float(p.get(&"spread", 14.0)))
	var life: float = float(p.get(&"life", 0.35))
	for j in int(p.get(&"per_row", 5)):
		var q: float = b * 0.47 + j * 19.0
		var dir: Vector3 = _spread(f, spread, seed, q)
		out.append(_flame(at, dir * speed * _hr(seed, q + 1.0, 0.7, 1.0), _hr(seed, q + 2.0, 0.8, 1.2) * float(p.get(&"radius", 1.0)), life * _hr(seed, q + 3.0, 0.7, 1.0), seed, q))
	return out


## Bones of the stick figure, as point pairs, for auras.
const BONES: Array = [[0, 1], [1, 2], [1, 3], [3, 4], [1, 5], [5, 6], [2, 7], [7, 8], [2, 9], [9, 10]]


## Flames licking up from the whole body (or only the hands, feet...) as it moves.
static func _spawn_aura(clip: SFStickClip, ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var pose: SFStickPose = _pose(clip, ctx, b)
	var bones: Array = p.get(&"bones", BONES)
	var life: float = float(p.get(&"life", 0.2))
	for j in int(p.get(&"per_row", 6)):
		var q: float = b * 0.53 + j * 23.0
		var bone: Array = bones[int(_h(seed, q) * bones.size()) % bones.size()]
		var pos: Vector3 = pose.points[bone[0]].lerp(pose.points[bone[1]], _h(seed, q + 1.0))
		var out_px: float = float(p.get(&"out", 1.5))
		pos += _sphere(seed, q + 2.0) * out_px + Vector3(0.0, -out_px, 0.0)
		out.append(_flame(pos, Vector3(_hr(seed, q + 3.0, -8.0, 8.0), -20.0, 0.0), _hr(seed, q + 4.0, 0.6, 1.0) * float(p.get(&"radius", 0.8)), life * _hr(seed, q + 5.0, 0.6, 1.0), seed, q))
	return out


## Fire left burning on the ground where a point passes (a burning dash or footsteps).
static func _spawn_path(clip: SFStickClip, ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var pose: SFStickPose = _pose(clip, ctx, b)
	var at: Vector3 = pose.points[int(p.get(&"from", SFStickRig.HIPS))]
	if bool(p.get(&"on_ground", true)):
		at.y = 0.0
	var life: float = float(p.get(&"life", 0.45))
	for j in int(p.get(&"per_row", 4)):
		var q: float = b * 0.39 + j * 29.0
		var pos: Vector3 = at + Vector3(_hr(seed, q, -4.0, 4.0), 0.0, _hr(seed, q + 1.0, -4.0, 4.0))
		out.append(_flame(pos, Vector3(0.0, -40.0, 0.0), _hr(seed, q + 2.0, 0.8, 1.2) * float(p.get(&"radius", 1.0)), life * _hr(seed, q + 3.0, 0.6, 1.0), seed, q))
	return out


## The fire wave as a shape (straight band flying along the aim).
static func _spawn_wave(ctx: Dictionary, p: Dictionary, b: float) -> Array:
	var out: Array = []
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var f: Vector3 = ctx[&"f"]
	var across: Vector3 = f.cross(Vector3.BACK).normalized() if absf(f.z) < 0.95 else Vector3.UP
	if bool(p.get(&"sideways", false)):
		across = f.cross(Vector3.DOWN).normalized()
	var speed: float = float(p.get(&"speed", 260.0)) * size
	var front: Vector3 = ctx[&"o"] + f * speed * b * 0.001
	var half: float = float(p.get(&"half", 15.0)) * size * (0.55 + 0.45 * minf(1.0, b / 120.0))
	var n: int = int(p.get(&"per_row", 15))
	var life: float = float(p.get(&"life", 0.3))
	var grounded: bool = bool(p.get(&"on_ground", false))
	if grounded:
		front.y = 0.0
	for j in n:
		var u: float = float(j) / (n - 1) * 2.0 - 1.0
		var q: float = b * 0.31 + j * 37.0
		# Rolling along the ground: the band stands up from the floor instead of across the aim.
		var at: Vector3 = front + Vector3(0.0, -half * (u + 1.0), 0.0) if grounded else front + across * half * u
		out.append(_flame(at, f * speed * 0.35, (1.25 - 0.45 * absf(u)) * float(p.get(&"radius", 1.0)), life * (1.0 - 0.35 * absf(u)) * _hr(seed, q, 0.7, 1.0), seed, q))
	return out


# --- Lightning ---------------------------------------------------------------------------------------

## Lightning: every bolt of the skill drawn into one light field (core bright, glow around), then
## painted in the colour's bands, behind the figure.
static func _lightning(image: Image, figure: Image, clip: SFStickClip, view: SFStickView, e: SFStickEffect, p: Dictionary, ctx: Dictionary) -> void:
	var iw: int = image.get_width()
	var ih: int = image.get_height()
	var bolts: Array = _bolts(clip, view, ctx, p)
	if SFFast.is_available():
		_lightning_fast(image, figure, e, p, bolts, ctx[&"size"])
		return
	var field := PackedByteArray()
	field.resize(iw * ih)
	var box: Array = [Rect2i()]
	for bolt: Array in bolts:
		_draw_bolt(field, iw, ih, box, bolt, ctx)
	if (box[0] as Rect2i).size == Vector2i.ZERO:
		return
	var area: Rect2i = (box[0] as Rect2i).grow(1).intersection(Rect2i(0, 0, iw, ih))
	SFStickFx._filter(field, iw, ih, 0.6, area)
	var colour: Color = e.color if e.color.a > 0.0 else BOLT_COLOUR
	var bands: Array = [colour.darkened(0.3), colour, colour.lerp(Color.WHITE, 0.6), Color.WHITE]
	# Auras and blows crackle over the figure; the rest stays behind it.
	var over: bool = bool(p.get(&"in_front", false))
	for yy in range(area.position.y, area.end.y):
		for xx in range(area.position.x, area.end.x):
			var v: int = field[yy * iw + xx]
			if v < BOLT_LEVELS[0] or (not over and figure.get_pixel(xx, yy).a > 0.0):
				continue
			var band: int = 0
			for k in BOLT_LEVELS.size():
				if v >= BOLT_LEVELS[k]:
					band = k
			image.set_pixel(xx, yy, bands[band])


static func _lightning_fast(image: Image, figure: Image, e: SFStickEffect, p: Dictionary, bolts: Array, size: float) -> void:
	var rows := PackedFloat64Array()
	for bolt: Array in bolts:
		var a: Vector2 = bolt[0]
		if bolt.size() == 3:
			rows.append_array(PackedFloat64Array([1, a.x, a.y, bolt[1], 0, bolt[2], 0, 0, 0, 0]))
		else:
			var b: Vector2 = bolt[1]
			rows.append_array(PackedFloat64Array([0, a.x, a.y, b.x, b.y, bolt[2], int(bolt[3]), bolt[4], int(bolt[5]), bolt[6]]))
	if rows.is_empty():
		return
	var colour: Color = e.color if e.color.a > 0.0 else BOLT_COLOUR
	# As bytes the way an image stores them.
	var bands := Image.create_empty(4, 1, false, Image.FORMAT_RGBA8)
	for k in 4:
		bands.set_pixel(k, 0, [colour.darkened(0.3), colour, colour.lerp(Color.WHITE, 0.6), Color.WHITE][k])
	SFFast.put(image, SFFast.kernels().call(&"bolts", image.get_data(), figure.get_data(), image.get_width(), image.get_height(), rows, bolts.size(),
		size, int(bool(p.get(&"in_front", false))), PackedFloat64Array(BOLT_LEVELS), bands.get_data()))


## The bolts on screen now: [from, to, strength 0-1, seed, roughness, branches, draw fraction] in
## screen pixels, plus discs [centre, radius, strength] for flashes and orbs.
static func _bolts(clip: SFStickClip, view: SFStickView, ctx: Dictionary, p: Dictionary) -> Array:
	var t: float = ctx[&"t"]
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var flip: float = float(p.get(&"flip_ms", 50.0))
	var tick: int = floori(t / flip)
	var emit: float = ctx[&"emit"]
	var fade: float = float(p.get(&"after", 160.0))
	var out: Array = []
	match String(p[&"skill"]):
		"strikes":
			for s: Array in _strike_spots(ctx, p):
				var local: float = t - float(s[1])
				var lead: float = float(p.get(&"lead_ms", 60.0))
				var last: float = float(p.get(&"last_ms", 260.0))
				if local < 0.0 or local > lead + last + fade:
					continue
				var top: Vector3 = s[0] + Vector3(0.0, -float(p.get(&"height", 150.0)) * size, 0.0) - (ctx[&"h"] as Vector3) * float(p.get(&"lean", 0.0)) * size
				var sky: Array[Vector3] = _sky_path(s[0], top, seed + int(s[2]) * 31)
				var bb: Vector2 = view.to_screen(s[0])
				var k: int = int(s[2])
				if local < lead:
					# The leader runs down from the sky.
					var run: float = local / lead * (sky.size() - 1)
					for i in sky.size() - 1:
						if run > i:
							out.append([view.to_screen(sky[i]), view.to_screen(sky[i + 1]), 0.45, seed + k * 31 + i, 0.22, 2, minf(1.0, run - i)])
					continue
				var after: float = local - lead
				var power: float = 1.0 if after <= last else 1.0 - (after - last) / fade
				# Re-strikes: bright on most flips, dim on some.
				if after <= last and _h(seed + k, float(tick)) < 0.25:
					power *= 0.45
				for i in sky.size() - 1:
					out.append([view.to_screen(sky[i]), view.to_screen(sky[i + 1]), power, seed + k * 31 + tick * 7 + i * 211, 0.22, 3 if i == sky.size() - 2 else 2, 1.0])
				out.append([bb, 5.0 * size * power, power * 0.9])
				for g in int(p.get(&"ground_arcs", 3)):
					var ang: float = _hr(seed, tick * 3.0 + g + k * 17.0, 0.0, TAU)
					var reach: float = _hr(seed, tick * 5.0 + g + k, 6.0, 16.0) * size
					var end: Vector3 = (s[0] as Vector3) + Vector3(cos(ang), 0.0, sin(ang)) * reach
					out.append([bb, view.to_screen(end), power * 0.6, seed + tick * 13 + g, 0.35, 0, 1.0])
		"beams":
			var at: Vector3 = SFStickEffect.anchor_point(_pose(clip, ctx, minf(t, emit)), int(p.get(&"from", SFStickEffect.WEAPON_TIP)))
			var power: float = 1.0 if t <= emit else 1.0 - (t - emit) / fade
			if power <= 0.0:
				return out
			var n: int = int(p.get(&"count", 1))
			var fan: float = deg_to_rad(float(p.get(&"fan", 0.0)))
			var length: float = float(p.get(&"length", 90.0)) * size * minf(1.0, t / maxf(1.0, float(p.get(&"grow_ms", 60.0))))
			for i in n:
				var dir: Vector3 = ctx[&"f"]
				if bool(p.get(&"all_round", false)):
					dir = _sphere(seed, i * 3.7)
				elif n > 1:
					dir = _pitch(dir, lerpf(-fan, fan, float(i) / (n - 1)))
				out.append([view.to_screen(at), view.to_screen(at + dir * length * _hr(seed, i + tick * 0.1, 0.8, 1.0)), power, seed + i * 19 + tick * 5, float(p.get(&"rough", 0.18)), int(p.get(&"branches", 2)), 1.0])
			out.append([view.to_screen(at), 4.0 * size * power, power])
		"chain":
			var hop: float = float(p.get(&"hop", 34.0)) * size
			var gap: float = float(p.get(&"gap", 50.0))
			var prev: Vector3 = ctx[&"o"]
			for i in int(p.get(&"count", 5)):
				var local: float = t - gap * i
				var next: Vector3 = prev + (ctx[&"h"] as Vector3) * hop + Vector3(0.0, _hr(seed, i, -14.0, 14.0) * size, _hr(seed, i + 0.5, -8.0, 8.0) * size)
				next.y = minf(next.y, -4.0)
				if local >= 0.0 and local <= emit + fade:
					var power: float = 1.0 if t <= emit else 1.0 - (t - emit) / fade
					out.append([view.to_screen(prev), view.to_screen(next), power, seed + i * 23 + tick * 3, 0.25, 1, 1.0])
					out.append([view.to_screen(next), 3.0 * size * power, power])
				prev = next
		"orb":
			var speed: float = float(p.get(&"speed", 120.0)) * size
			var flight: float = minf(t, emit)
			var power: float = 1.0 if t <= emit else 1.0 - (t - emit) / fade
			if power <= 0.0:
				return out
			var f: Vector3 = ctx[&"f"]
			var centre: Vector3 = (ctx[&"o"] as Vector3) + f * speed * flight * 0.001
			var radius: float = float(p.get(&"radius", 7.0)) * size
			var c2: Vector2 = view.to_screen(centre)
			out.append([c2, radius * 0.75 * power, power])
			var spin: float = float(p.get(&"spin", 3.0))
			for i in int(p.get(&"arcs", 4)):
				# Arcs crawling over the orb's shell, turning with it.
				var a: float = t * 0.001 * TAU * spin + TAU * i / maxf(1.0, float(p.get(&"arcs", 4)))
				var axis: Vector3 = _sphere(seed, i * 5.0)
				var v0: Vector3 = axis.cross(Vector3.UP).normalized() if absf(axis.y) < 0.95 else Vector3.RIGHT
				var p0: Vector3 = centre + v0.rotated(axis, a) * radius
				var p1: Vector3 = centre + v0.rotated(axis, a + 1.6) * radius
				out.append([view.to_screen(p0), view.to_screen(p1), power * 0.8, seed + i * 7 + tick, 0.4, 0, 1.0])
			for i in int(p.get(&"throws", 2)):
				# Bolts thrown off the orb, to the ground or outwards.
				var dir: Vector3 = _sphere(seed, tick * 2.0 + i * 11.0)
				var reach: float = float(p.get(&"throw", 26.0)) * size * _hr(seed, tick + i * 3.0, 0.6, 1.0)
				var end: Vector3 = centre + dir * reach
				if bool(p.get(&"to_ground", true)) and i == 0:
					end = Vector3(centre.x + _hr(seed, tick + 0.7, -10.0, 10.0), 0.0, centre.z)
				out.append([c2, view.to_screen(end), power * 0.85, seed + tick * 11 + i, 0.3, 1, 1.0])
			if bool(p.get(&"spear", false)):
				out.append([c2, view.to_screen(centre - f * radius * 4.0), power, seed + tick, 0.08, 0, 1.0])
		"arcs":
			var power: float = 1.0 if t <= emit else 1.0 - (t - emit) / fade
			if power <= 0.0:
				return out
			var o: Vector3 = ctx[&"o"]
			var centre: Vector3 = Vector3(o.x, 0.0, o.z) + (ctx[&"h"] as Vector3) * float(p.get(&"ahead", 0.0)) * size
			var reach: float = float(p.get(&"reach", 30.0)) * size
			var up: float = float(p.get(&"up", 0.0)) * size
			var run: float = float(p.get(&"travel", 0.0)) * size * minf(t, emit) * 0.001
			centre += (ctx[&"h"] as Vector3) * run
			for i in int(p.get(&"count", 6)):
				var q: float = tick * 3.0 + i * 13.0
				var a: float = _hr(seed, q, 0.0, TAU)
				var r0: float = _hr(seed, q + 1.0, 0.0, reach)
				var from: Vector3 = centre + Vector3(cos(a) * r0, 0.0, sin(a) * r0)
				var to: Vector3 = from + Vector3(_hr(seed, q + 2.0, -1.0, 1.0) * 14.0 * size, -up * _hr(seed, q + 3.0, 0.5, 1.0), _hr(seed, q + 4.0, -1.0, 1.0) * 8.0 * size)
				out.append([view.to_screen(from), view.to_screen(to), power * _hr(seed, q + 5.0, 0.5, 1.0), seed + int(q), 0.35, 1, 1.0])
		"aura":
			var power: float = 1.0 if t <= emit else 1.0 - (t - emit) / fade
			if power <= 0.0:
				return out
			var pose: SFStickPose = _pose(clip, ctx, minf(t, emit))
			if bool(p.get(&"weapon", false)):
				var root: Vector3 = pose.weapon_root()
				var tip: Vector3 = SFStickEffect.anchor_point(pose, SFStickEffect.WEAPON_TIP)
				for i in int(p.get(&"count", 4)):
					var q: float = tick * 2.0 + i * 7.0
					var u0: float = _h(seed, q)
					var a3: Vector3 = root.lerp(tip, u0)
					var b3: Vector3 = root.lerp(tip, clampf(u0 + _hr(seed, q + 1.0, -0.35, 0.35), 0.0, 1.0)) + _sphere(seed, q + 2.0) * 5.0 * size
					out.append([view.to_screen(a3), view.to_screen(b3), power * 0.9, seed + int(q), 0.45, 0, 1.0])
			else:
				for i in int(p.get(&"count", 5)):
					var q: float = tick * 2.0 + i * 7.0
					var bone: Array = BONES[int(_h(seed, q) * BONES.size()) % BONES.size()]
					var a3: Vector3 = pose.points[bone[0]].lerp(pose.points[bone[1]], _h(seed, q + 1.0))
					var b3: Vector3 = a3 + _sphere(seed, q + 2.0) * _hr(seed, q + 3.0, 5.0, 11.0) * size
					out.append([view.to_screen(a3), view.to_screen(b3), power * 0.85, seed + int(q), 0.45, 0, 1.0])
		"burst":
			var at: Vector3 = SFStickEffect.anchor_point(_pose(clip, ctx, 0.0), int(p.get(&"from", SFStickEffect.WEAPON_TIP)))
			var power: float = 1.0 if t <= emit else 1.0 - (t - emit) / fade
			if power <= 0.0:
				return out
			var c2: Vector2 = view.to_screen(at)
			out.append([c2, (3.0 + 7.0 * exp(-t / 80.0)) * size * power, power])
			for i in int(p.get(&"count", 7)):
				var dir: Vector3 = _sphere(seed, i * 3.3 + tick * 0.01)
				out.append([c2, view.to_screen(at + dir * float(p.get(&"reach", 24.0)) * size * _hr(seed, i + tick * 0.3, 0.6, 1.0)), power, seed + i * 5 + tick * 3, 0.3, 1, 1.0])
		"dash":
			var power: float = 1.0 if t <= emit else 1.0 - (t - emit) / fade
			if power <= 0.0:
				return out
			var from: int = int(p.get(&"from", SFStickRig.HIPS))
			var back_ms: float = float(p.get(&"tail_ms", 220.0))
			var steps: int = 6
			for i in steps:
				var m0: float = maxf(0.0, minf(t, emit) - back_ms * i / steps)
				var m1: float = maxf(0.0, minf(t, emit) - back_ms * (i + 1) / steps)
				var a3: Vector3 = _pose(clip, ctx, m0).points[from]
				var b3: Vector3 = _pose(clip, ctx, m1).points[from]
				if a3.distance_to(b3) > 0.5:
					out.append([view.to_screen(a3), view.to_screen(b3), power * (1.0 - float(i) / steps), seed + i + tick * 9, 0.3, 1, 1.0])
		"swing":
			out.append_array(_swing_wave(clip, view, ctx, p, tick))
	return out


## A wave behind a swinging blade: the way the blade's outer part took in the last `tail_ms`, as three rows of
## bolts with spikes out of the outer one. It stays where the blade passed and spreads by `spread` of the
## blade's length before it is gone. Slow parts of the swing (under `min_speed` px per ms) leave none.
static func _swing_wave(clip: SFStickClip, view: SFStickView, ctx: Dictionary, p: Dictionary, tick: int) -> Array:
	const STEPS: int = 10
	const INNER: Array[float] = [0.84, 0.66]
	const SPIKE: float = 0.4
	var out: Array = []
	var t: float = ctx[&"t"]
	var seed: int = ctx[&"seed"]
	var tail: float = float(p.get(&"tail_ms", 170.0))
	var spread: float = float(p.get(&"spread", 0.25)) * float(ctx[&"size"])
	var slowest: float = float(p.get(&"min_speed", 1.1))
	var last: Array = []
	for i in STEPS + 1:
		var age: float = float(i) / STEPS
		var ms: float = t - tail * age
		if ms < 0.0 or ms > float(ctx[&"emit"]):
			last = []
			continue
		var blade: Array = _blade_at(clip, ctx, ms)
		var root: Vector3 = blade[0]
		var along: Vector3 = blade[1]
		var now: Array = [root + along * (1.0 + spread * age), root + along * INNER[0], root + along * INNER[1], root + along]
		if not last.is_empty() and (last[3] as Vector3).distance_to(now[3]) > slowest * tail / STEPS:
			var power: float = 1.0 - age * 0.85
			out.append([view.to_screen(last[0]), view.to_screen(now[0]), power, seed + i + tick * 9, 0.22, 1, 1.0])
			for row in INNER.size():
				out.append([view.to_screen(last[row + 1]), view.to_screen(now[row + 1]), power * (0.8 - 0.25 * row), seed + i * 7 + row * 41 + tick * 5, 0.25, 0, 1.0])
			if i % 2 == 0:
				var out_of: Vector3 = (now[0] as Vector3) + along * SPIKE * _hr(seed, i * 3.0 + tick, 0.4, 1.0) - ((last[0] as Vector3) - now[0]) * 0.5
				out.append([view.to_screen(now[0]), view.to_screen(out_of), power * 0.8, seed + i * 3 + tick * 11, 0.3, 1, 1.0])
		last = now
	return out


## The weapon between two drawings at [param ms] of the effect: [where it is held, from there to its tip].
static func _blade_at(clip: SFStickClip, ctx: Dictionary, ms: float) -> Array:
	var frame_ms: float = 1000.0 / float(ctx[&"rate"])
	var at: float = ms / frame_ms
	var a: SFStickPose = _pose(clip, ctx, floorf(at) * frame_ms + 0.01)
	var b: SFStickPose = _pose(clip, ctx, (floorf(at) + 1.0) * frame_ms + 0.01)
	var u: float = at - floorf(at)
	var from: Vector3 = a.weapon_direction()
	var to: Vector3 = b.weapon_direction()
	var dir: Vector3 = from.slerp(to, u) if from.dot(to) > -0.999 else (from if u < 0.5 else to)
	var tip: float = lerpf(float(SFStickFx.TIP[a.weapon]) * a.weapon_size, float(SFStickFx.TIP[b.weapon]) * b.weapon_size, u)
	return [a.weapon_root().lerp(b.weapon_root(), u), dir * tip]


## A strike's way down, from out of sight in the sky to the ground: joints one bolt height apart,
## the last piece from [param top] to [param spot] (Dawid 2026-12-22: bolts must never start in
## mid-air).
static func _sky_path(spot: Vector3, top: Vector3, seed: int) -> Array[Vector3]:
	var piece: Vector3 = top - spot
	var out: Array[Vector3] = [spot]
	var i: int = 0
	while absf(out[0].y - spot.y) < SKY_HEIGHT and absf(piece.y) > 1.0:
		var bend := Vector3(_hr(seed, i * 5.7, -0.12, 0.12) * absf(piece.y), 0.0, 0.0) if i > 0 else Vector3.ZERO
		out.push_front(out[0] + piece + bend)
		i += 1
	return out


## Where a strikes skill's bolts land: [point on the ground or, with `in_air`, at the effect's own
## height, delay ms, index].
static func _strike_spots(ctx: Dictionary, p: Dictionary) -> Array:
	var o: Vector3 = ctx[&"o"]
	var h: Vector3 = ctx[&"h"]
	var size: float = ctx[&"size"]
	var seed: int = ctx[&"seed"]
	var n: int = int(p.get(&"count", 1))
	var ahead: float = float(p.get(&"ahead", 0.0)) * size
	var spacing: float = float(p.get(&"spacing", 30.0)) * size
	var gap: float = float(p.get(&"gap", 0.0))
	var ring: float = float(p.get(&"ring", 0.0)) * size
	var area: float = float(p.get(&"area", 0.0)) * size
	var side: Vector3 = h.cross(Vector3.DOWN).normalized()
	var base := Vector3(o.x, o.y if bool(p.get(&"in_air", false)) else 0.0, o.z) + h * ahead
	var out: Array = []
	for i in n:
		var spot: Vector3 = base + h * spacing * i
		if ring > 0.0:
			var a: float = TAU * i / n
			spot = Vector3(o.x, 0.0, o.z) + (h * cos(a) + side * sin(a)) * ring
		elif area > 0.0:
			spot = base + h * _hr(seed, i, -0.2, 1.0) * area + side * _hr(seed, i + 0.5, -0.4, 0.4) * area
		var delay: float = gap * i if area <= 0.0 else _hr(seed, i + 0.9, 0.0, gap * n)
		out.append([spot, delay, i])
	return out


## Stamps one bolt (or a disc) into the light field.
static func _draw_bolt(field: PackedByteArray, iw: int, ih: int, box: Array, bolt: Array, ctx: Dictionary) -> void:
	var size: float = ctx[&"size"]
	if bolt.size() == 3:
		var c: Vector2 = bolt[0]
		var r: float = bolt[1]
		var power: float = bolt[2]
		if r <= 0.0 or power <= 0.0:
			return
		_stamp(field, iw, ih, box, c, r * 1.8, 110.0 * power)
		_stamp(field, iw, ih, box, c, r, 255.0 * power)
		return
	var a: Vector2 = bolt[0]
	var b: Vector2 = bolt[1]
	var power: float = bolt[2]
	if power <= 0.0:
		return
	var pts: PackedVector2Array = _jag(a, b, int(bolt[3]), float(bolt[4]))
	var shown: int = maxi(2, ceili(pts.size() * float(bolt[6])))
	var core: float = maxf(0.9, 1.1 * size) * (0.6 + 0.4 * power)
	var glow: float = 3.2 * size * power
	for i in shown - 1:
		_line(field, iw, ih, box, pts[i], pts[i + 1], glow, 95.0 * power)
		_line(field, iw, ih, box, pts[i], pts[i + 1], core, 255.0 * power)
	for k in int(bolt[5]):
		var s: int = int(_hr(int(bolt[3]), k * 3.1, 0.2, 0.8) * (shown - 1))
		if s >= shown - 1:
			continue
		var from: Vector2 = pts[s]
		var along: Vector2 = (b - a)
		var turn: float = _hr(int(bolt[3]), k * 5.3, 0.4, 0.9) * (1.0 if _h(int(bolt[3]), k * 7.7) < 0.5 else -1.0)
		var to: Vector2 = from + along.rotated(turn) * _hr(int(bolt[3]), k * 2.9, 0.15, 0.35)
		var twig: PackedVector2Array = _jag(from, to, int(bolt[3]) + 101 * (k + 1), float(bolt[4]) * 1.3)
		for i in twig.size() - 1:
			_line(field, iw, ih, box, twig[i], twig[i + 1], glow * 0.6, 70.0 * power)
			_line(field, iw, ih, box, twig[i], twig[i + 1], core * 0.75, 190.0 * power)


## A jagged path from [param a] to [param b] (midpoint displacement, seeded).
static func _jag(a: Vector2, b: Vector2, seed: int, rough: float) -> PackedVector2Array:
	var pts := PackedVector2Array([a, b])
	var length: float = a.distance_to(b)
	var depth: int = clampi(ceili(log(maxf(2.0, length / 3.0)) / log(2.0)), 1, 7)
	var amount: float = length * rough
	for level in depth:
		var next := PackedVector2Array()
		for i in pts.size() - 1:
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[i + 1]
			var n: Vector2 = (p1 - p0).orthogonal().normalized()
			next.append(p0)
			next.append((p0 + p1) * 0.5 + n * _hr(seed, level * 97.0 + i, -1.0, 1.0) * amount)
		next.append(pts[pts.size() - 1])
		pts = next
		amount *= 0.5
	return pts


static func _line(field: PackedByteArray, iw: int, ih: int, box: Array, a: Vector2, b: Vector2, r: float, value: float) -> void:
	var steps: int = maxi(1, ceili(a.distance_to(b) / maxf(0.5, r * 0.6)))
	for i in steps + 1:
		_stamp(field, iw, ih, box, a.lerp(b, float(i) / steps), r, value)


## A soft disc of light: [param value] at the centre falling to 0 at [param r].
static func _stamp(field: PackedByteArray, iw: int, ih: int, box: Array, c: Vector2, r: float, value: float) -> void:
	var x0: int = maxi(0, floori(c.x - r))
	var x1: int = mini(iw - 1, ceili(c.x + r))
	var y0: int = maxi(0, floori(c.y - r))
	var y1: int = mini(ih - 1, ceili(c.y + r))
	if x0 > x1 or y0 > y1:
		return
	var piece := Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
	box[0] = piece if (box[0] as Rect2i).size == Vector2i.ZERO else (box[0] as Rect2i).merge(piece)
	var rr: float = maxf(0.25, r * r)
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			var d: float = ((xx + 0.5 - c.x) * (xx + 0.5 - c.x) + (yy + 0.5 - c.y) * (yy + 0.5 - c.y)) / rr
			if d < 1.0:
				var z: int = yy * iw + xx
				field[z] = maxi(field[z], mini(255, roundi(value * (1.0 - d * d))))
