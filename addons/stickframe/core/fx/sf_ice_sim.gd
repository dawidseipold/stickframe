@tool
class_name SFIceSim
extends RefCounted
## An ice attack (docs/FX.md §4, issue #208): seeded 3D ice, simulated tick by tick and rasterised
## at art resolution into flat bands. CPU only, runtime-safe and deterministic.
##
## - Clusters of faceted blades ([SFIceCrystal]) burst out of the ground (wave, crown, wall), or
##   icicles fly in and stick (rain, barrage), or one lance assembles from pieces high above the
##   head while frost flows round it, then shoots and shatters (lance).
## - Breaking is real 3D fracture: the crystals split into Voronoi pieces, a crack front starts at
##   the bottom and spreads ever faster (r = r0 e^(t/tau)) opening hairline gaps that show white
##   fracture faces, then the pieces fall, tumble and land; a hard landing shatters a piece into
##   tiny shards and powder.
## - Cold surroundings: frost patches, ground cracks, rubble and chips, mist rolling along the
##   ground, drifting powder and glints; the ground clears soon after the break.
## - [method render] draws each triangle with a depth buffer, shading every pixel into one of six
##   bands from a light fixed to the camera (plus a glint band and white fracture faces), then the
##   particles, then the mist in two flat tones, then a one-pixel outline round the big pieces.
##
## Space: metres from the anchor's ground point, x forward (mirrored for a left-facing character
## by [method render]), y up, z towards the camera of a side view.

const _DT: float = 1.0 / 60.0
## Metres per art pixel the particle sizes were designed at (1 = one pixel there).
const _ART_PIXEL: float = 0.0256
const _GRAVITY: float = 9.8
## Fastest a piece leaves a breaking hanging cluster (m/s).
const _BURST_MAX: float = 4.5
## Ticks a missile flies.
const _FLIGHT_TICKS: int = 5
## Particle kinds.
const _SHARD: int = 0
const _POWDER: int = 1
const _GLINT: int = 2
## Shading bias of the charging core (bright) and of ground frost and cracks.
const _CORE_BIAS: float = 0.45
const _FROST_BIAS: float = -0.12
const _CRACK_BIAS: float = -0.45
## Solid areas smaller than this many pixels get no outline (dust stays dust).
const _OUTLINE_MIN_PIXELS: int = 40

var settings: SFIceSettings
var tick: int = -1

var _plan: Dictionary = {}
var _rng := RandomNumberGenerator.new()
# {desc, body, rubble, xf, visible, broken, ...} for clusters and missiles alike
var _clusters: Array[Dictionary] = []
# ground decals: {body, pos, start, bias, kind}
var _decals: Array[Dictionary] = []
# {body, start, pos, vel, scale}
var _chips: Array[Dictionary] = []
# rigid fracture pieces
var _pieces: Array[Dictionary] = []
# {p, v, kind, born, life, size, tone, fl, drift?, path?, landed?}
var _parts: Array[Dictionary] = []
# {p, v, born, life, size, flat, seed}
var _puffs: Array[Dictionary] = []
var _chip_body: Dictionary = {}
# The same grains and drawing in C++ (SFFast), or null: then all of it runs here. New grains wait in
# _parts until the next tick or picture.
var _fast: RefCounted


func _init(s: SFIceSettings = null) -> void:
	settings = s if s != null else SFIceSettings.new()
	reset()


## Starts again from no ice, everything fixed by the seed.
func reset() -> void:
	tick = -1
	_fast = SFFast.make() if SFFast.is_available() else null
	_plan = plan(settings)
	_rng.seed = hash([settings.rng_seed, "ice build"])
	_clusters.clear()
	_decals.clear()
	_chips.clear()
	_pieces.clear()
	_parts.clear()
	_puffs.clear()
	_chip_body = SFIceCrystal.rock(_rng, Vector3.ZERO, 0.05)
	for d: Dictionary in _plan[&"clusters"]:
		_build_cluster(d)
	for d: Dictionary in _plan[&"missiles"]:
		_build_missile(d)
	_plan_surroundings()


## Runs up to [param to_tick] (from the start when time goes back).
func run_to(to_tick: int) -> void:
	if to_tick < tick:
		reset()
	while tick < to_tick:
		step()


## One tick.
func step() -> void:
	tick += 1
	for c in _clusters:
		if c.has(&"missile"):
			_update_missile(c)
		else:
			_update_cluster(c)
	_sim_pieces()
	_sim_parts()
	for m in _puffs:
		if tick >= int(m[&"born"]):
			m[&"p"] = (m[&"p"] as Vector3) + (m[&"v"] as Vector3) * _DT
			m[&"v"] = (m[&"v"] as Vector3) * 0.985
	if _fast != null:
		return
	# Forget what is over (planned ones not yet born stay).
	var keep: Array[Dictionary] = []
	for q in _parts:
		if tick <= int(q[&"born"]) + int(q[&"life"]):
			keep.append(q)
	_parts = keep


## No effect: ice is not pushed (same call as [SFExplosionSim]).
func set_body(_capsules: Array) -> void:
	pass


## Nothing to free (same call as [SFExplosionSim]).
func free_gpu() -> void:
	pass


func is_alive() -> bool:
	return tick < int(_plan[&"total"]) - 1


static func shown_tick(t: int, s: SFIceSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## The area the ice can cover, in pixels relative to the anchor's ground point (y down).
static func get_bounds(s: SFIceSettings, pixel_size: float) -> Rect2:
	var p: Dictionary = plan(s)
	var side: float = 3.0
	var up: float = 2.0
	for d: Dictionary in p[&"clusters"]:
		var size: float = d[&"size"]
		side = maxf(side, absf(float(d[&"x"])) + size * 0.9)
		side = maxf(side, absf(float(d[&"z"])) + size * 0.9)
		up = maxf(up, size * 1.1 + float(d.get(&"y", 0.0)))
		if d.has(&"ball"):
			# Its pieces fly outwards for as long as they fall.
			var flight: float = sqrt(2.0 * float(d[&"y"]) / _GRAVITY)
			if s.air_fade_ticks > 0:
				flight = minf(flight, s.air_fade_ticks * _DT)
			side = maxf(side, absf(float(d[&"x"])) + size * 0.7 + flight * _BURST_MAX)
	for d: Dictionary in p[&"missiles"]:
		var from: Vector3 = d[&"from"]
		var impact: Vector3 = d[&"impact"]
		var length: float = d[&"length"]
		side = maxf(side, maxf(absf(from.x), absf(impact.x)) + length)
		# Icicles falling from far above enter from outside the picture.
		up = maxf(up, (from.y if d[&"hover"] else minf(from.y, 6.0)) + length)
	side = (side + 2.5) * s.world_scale
	up = (up + 1.5) * s.world_scale
	return Rect2(-side / pixel_size, -up / pixel_size, side * 2.0 / pixel_size, (up + 0.6) / pixel_size)


# --- Plan: where and when (cheap, also gives the length) -----------------------------------------

## Where and when every cluster and icicle appears and breaks: {clusters, missiles, last,
## hold_end, total}. Only the layout, no geometry, so [member SFIceSettings.length_ticks] can ask.
static func plan(s: SFIceSettings) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "ice plan"])
	var clusters: Array[Dictionary] = []
	var missiles: Array[Dictionary] = []
	var last: int = 0
	var k_size: float = s.size
	var k_reach: float = s.reach
	var k_count: float = s.density
	var stepped: bool = s.rhythm == SFIceSettings.Rhythm.STEPPED
	match s.attack:
		SFIceSettings.Attack.CROWN:
			# Rings of blades round the caster, the biggest nearest, all leaning out.
			var radii: Array[float] = [1.9, 3.0, 4.1]
			var sizes: Array[float] = [7.5, 5.0, 2.6]
			for k in 3:
				var r: float = radii[k] * k_reach
				var size: float = sizes[k] * k_size
				var n: int = maxi(5, int(TAU * r / (size * 0.55) * k_count))
				var t0: int = k * 6
				for j in n:
					var a: float = (float(j) + rng.randf_range(-0.25, 0.25)) / n * TAU
					var p := Vector2(cos(a), sin(a)) * (r + rng.randf_range(-0.2, 0.2))
					var lean := Vector3(sin(a), 0, -cos(a)) * deg_to_rad(s.lean_degrees)
					clusters.append(_cluster(rng, s, p.x, p.y, size * rng.randf_range(0.8, 1.05), t0 + rng.randi_range(0, 2), 7, true, -1, -1.0, lean))
					var b: float = a + rng.randf_range(-0.4, 0.4)
					var q := Vector2(cos(b), sin(b)) * (r + rng.randf_range(-0.5, 0.3))
					clusters.append(_cluster(rng, s, q.x, q.y, size * rng.randf_range(0.3, 0.45), t0 + rng.randi_range(0, 3), 5, false))
				last = t0 + 8
		SFIceSettings.Attack.WALL:
			# One huge fan of blades bursting up in front.
			var x: float = 4.6 * k_reach
			var lean_w: float = 10.0
			clusters.append(_cluster(rng, s, x, 0.0, 8.0 * k_size, 0, 9, true, 30, 48.0, Vector3.INF, lean_w))
			for k in int(5 * k_count):
				clusters.append(_cluster(rng, s, x + rng.randf_range(-1.6, 1.4) * k_reach, rng.randf_range(-1.2, 1.2), rng.randf_range(2.5, 4.5) * k_size, 1 + k, 8, true, -1, -1.0, Vector3.INF, lean_w))
			for k in int(14 * k_count):
				clusters.append(_cluster(rng, s, x + rng.randf_range(-2.6, 2.4) * k_reach, rng.randf_range(-1.8, 1.8), rng.randf_range(0.4, 1.2) * k_size, 2 + k / 3, 6, false, -1, -1.0, Vector3.INF, lean_w))
			last = 14
		SFIceSettings.Attack.RAIN:
			# A dense, fast rain of icicles ahead of the caster.
			var tl: int = 0
			for k in int(36 * k_count):
				var impact := Vector3(rng.randf_range(2.0, 10.0) * k_reach, 0.0, rng.randf_range(-1.5, 1.5))
				var dir := Vector3(rng.randf_range(0.1, 0.45), -1.0, rng.randf_range(-0.15, 0.15)).normalized()
				var length: float = rng.randf_range(0.8, 1.6) * k_size
				tl += rng.randi_range(0, 2)
				if stepped and k > 0 and k % 6 == 0:
					tl += 12
				missiles.append(_missile(impact, dir, length, impact - dir * 12.0, tl, tl, tl + _FLIGHT_TICKS, false, true))
				last = tl + 14
		SFIceSettings.Attack.LANCE:
			var impact := Vector3(s.lance_distance * k_reach, 0.0, 0.0)
			var start := Vector3(1.4, s.lance_height, 0.0)
			var dir: Vector3 = (impact - start).normalized()
			var m: Dictionary = _missile(impact, dir, s.lance_length * k_size, start, 0, s.charge_ticks, s.charge_ticks + _FLIGHT_TICKS, true, true, true)
			m[&"charge"] = true
			missiles.append(m)
			last = s.charge_ticks + 10
		SFIceSettings.Attack.BARRAGE:
			# Many small icicles form round the caster, then fire one after another.
			var n: int = int(30 * k_count)
			var pause: int = 0
			for k in n:
				var start := Vector3(rng.randf_range(-0.6, 1.4), rng.randf_range(2.6, 4.6), rng.randf_range(-1.0, 1.0))
				var impact := Vector3(rng.randf_range(4.0, 9.0) * k_reach, 0.0, rng.randf_range(-1.2, 1.2))
				var dir: Vector3 = (impact - start).normalized()
				if stepped and k > 0 and k % 6 == 0:
					pause += 12
				var appear: int = int(float(k) * 0.6)
				var launch: int = 24 + k + pause + rng.randi_range(0, 1)
				missiles.append(_missile(impact, dir, rng.randf_range(0.6, 1.0) * k_size, start, appear, launch, launch + 4, true, true))
				last = launch + 10
		SFIceSettings.Attack.CLUSTER:
			# One great star of blades in the air, smaller ones grown onto it all round.
			var core: float = 4.4 * k_size
			clusters.append(_ball(_cluster(rng, s, 0.0, 0.0, core, 0, 8, true, 40), s.air_height))
			var n: int = maxi(4, int(8 * k_count))
			for k in n:
				var up: float = 1.0 - 2.0 * (k + 0.5) / n
				var a: float = k * 2.39996 + rng.randf_range(-0.3, 0.3)
				var out := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up)) * core * 0.3 * rng.randf_range(0.7, 1.15) * k_reach
				clusters.append(_ball(_cluster(rng, s, out.x, out.z, core * rng.randf_range(0.35, 0.6), 2 + k / 2, 6, k % 3 == 0, rng.randi_range(9, 15)), s.air_height + out.y))
			last = 12
		SFIceSettings.Attack.SPIKES:
			# A few great spikes out of one root, small ones round it.
			var lean_s := Vector3(0, 0, -1) * deg_to_rad(s.lean_degrees)
			clusters.append(_cluster(rng, s, 0.0, 0.0, 8.0 * k_size, 0, 5, true, maxi(3, roundi(5 * k_count)), 36.0, lean_s))
			for k in int(6 * k_count):
				clusters.append(_cluster(rng, s, rng.randf_range(-1.7, 1.7) * k_size * k_reach, rng.randf_range(-1.2, 1.2) * k_size, rng.randf_range(1.4, 3.2) * k_size, 1 + k / 2, 4, false, 3, 30.0, lean_s))
			last = 8
		_:
			# Wave: the trend grows, but each step varies in size, spacing, depth, count and timing.
			var steps: int = maxi(s.steps, 1)
			var x: float = 1.0 * k_reach
			var t0: int = 0
			for k in steps:
				var f: float = float(k) / (steps - 1) if steps > 1 else 1.0
				var trend: float = lerpf(1.6, 8.0, f * f * 0.5 + f * 0.5) * k_size
				var size: float = trend * rng.randf_range(0.55, 1.2)
				var width: float = lerpf(0.4, 1.8, f)
				var bigs: int = 2 if rng.randf() < 0.3 else 1
				for b in bigs:
					var bs: float = size * (1.0 if b == 0 else rng.randf_range(0.5, 0.8))
					clusters.append(_cluster(rng, s, x + rng.randf_range(-0.3, 0.3) * trend, rng.randf_range(-0.5, 0.5) * width, bs, t0 + rng.randi_range(0, 3), rng.randi_range(5, 9), true, -1, -1.0, Vector3.INF, s.lean_degrees))
				for m in int(rng.randi_range(1, 4) * k_count):
					clusters.append(_cluster(rng, s, x + rng.randf_range(-0.5, 0.35) * trend, rng.randf_range(-width, width) * 0.7, size * rng.randf_range(0.3, 0.65), t0 + rng.randi_range(0, 4), rng.randi_range(4, 7), false, -1, -1.0, Vector3.INF, s.lean_degrees))
				for m in int(rng.randi_range(3, 8 + k) * k_count):
					clusters.append(_cluster(rng, s, x + rng.randf_range(-0.7, 0.5) * trend, rng.randf_range(-width, width), size * rng.randf_range(0.12, 0.32), t0 + rng.randi_range(0, 5), rng.randi_range(3, 6), false, -1, -1.0, Vector3.INF, s.lean_degrees))
				last = t0 + 10
				x += (0.4 + trend / k_size * rng.randf_range(0.08, 0.18)) * k_reach
				t0 += (2 if k % 2 == 0 else rng.randi_range(9, 13)) if stepped else rng.randi_range(2, 5)
	var hold_end: int = last + s.hold_ticks
	# Breaks run along the formation in the order it grew, or with the shock front (side push).
	for c in clusters:
		c[&"brk"] = hold_end + int(float(c[&"start"]) / maxf(1.0, float(last)) * 24.0) + rng.randi_range(0, 8)
		if s.push == SFIceSettings.Push.SIDE:
			c[&"brk"] = hold_end + int(maxf(0.0, float(c[&"x"]) - 0.4) / s.front_speed * 60.0) + rng.randi_range(0, 4)
	for m in missiles:
		m[&"brk"] = hold_end + int(float(m[&"hit"]) / maxf(1.0, float(last)) * 24.0) + rng.randi_range(0, 8)
		if s.push == SFIceSettings.Push.SIDE:
			m[&"brk"] = hold_end + int(maxf(0.0, (m[&"impact"] as Vector3).x - 0.4) / s.front_speed * 60.0) + rng.randi_range(0, 4)
		if m[&"shatter"]:
			m[&"brk"] = int(m[&"hit"]) + 2
	var tail: int = s.tail_ticks
	if s.attack == SFIceSettings.Attack.CLUSTER and s.air_fade_ticks > 0:
		tail = mini(tail, s.air_fade_ticks + 24)
	return {&"clusters": clusters, &"missiles": missiles, &"last": last, &"hold_end": hold_end, &"total": hold_end + tail}


static func _cluster(rng: RandomNumberGenerator, s: SFIceSettings, x: float, z: float, size: float, start: int, grow: int, big: bool,
		count: int = -1, spread: float = -1.0, lean: Vector3 = Vector3.INF, forward_lean: float = 0.0) -> Dictionary:
	if count < 0:
		count = rng.randi_range(10, 18) if big else (rng.randi_range(5, 10) if size > 0.4 else rng.randi_range(2, 5))
	if spread < 0.0:
		spread = rng.randf_range(12.0, 34.0)
	var yaw: float = rng.randf() * TAU
	if lean == Vector3.INF:
		lean = Vector3.ZERO
		if forward_lean > 0.0:
			lean = Vector3(rng.randf_range(-0.15, 0.15), 0, -1).normalized() * deg_to_rad(forward_lean + rng.randf_range(-10.0, 8.0))
	return {&"x": x, &"z": z, &"size": size, &"start": start, &"grow": grow, &"big": big, &"count": count, &"spread": spread, &"yaw": yaw, &"lean": lean}


## Cluster [param c] as a ball of blades with its centre [param height] metres up.
static func _ball(c: Dictionary, height: float) -> Dictionary:
	c[&"ball"] = true
	c[&"y"] = height
	return c


static func _missile(impact: Vector3, dir: Vector3, length: float, from: Vector3, appear: int, launch: int, hit: int,
		hover: bool, fast: bool, shatter: bool = false) -> Dictionary:
	return {&"impact": impact, &"dir": dir, &"length": length, &"from": from, &"appear": appear, &"launch": launch, &"hit": hit,
		&"hover": hover, &"fast": fast, &"shatter": shatter, &"charge": false, &"x": impact.x, &"start": hit}


# --- Build: geometry -----------------------------------------------------------------------------

## A cluster of faceted blades fanning out of one root, its rubble, frost, cracks and chips.
func _build_cluster(d: Dictionary) -> void:
	var s: SFIceSettings = settings
	var size: float = d[&"size"]
	var crystals: Array[Dictionary] = []
	var bodies: Array[Dictionary] = []
	var ball: bool = d.has(&"ball")
	for k in int(d[&"count"]):
		var u: float = sqrt(_rng.randf()) if k > 0 else 0.0
		var a: float = _rng.randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		var at: Vector3 = out * u * size * 0.22
		var lean: float = deg_to_rad(lerpf(4.0, float(d[&"spread"]), u) + _rng.randf_range(-6.0, 6.0))
		var axis: Vector3 = (Vector3.UP * cos(lean) + out * sin(lean)).normalized()
		var length: float = size * lerpf(1.0, 0.45, u) * _rng.randf_range(0.75, 1.05)
		if ball:
			# Evenly every way (a sunflower on a sphere), a few long blades among short ones.
			var h: float = 1.0 - 2.0 * (k + 0.5) / float(d[&"count"])
			var turn: float = k * 2.39996
			axis = (Vector3(cos(turn) * sqrt(1.0 - h * h), h, sin(turn) * sqrt(1.0 - h * h)) + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2))).normalized()
			at = -axis * size * 0.03
			length = size * (_rng.randf_range(0.5, 0.72) if k % 3 == 0 else _rng.randf_range(0.26, 0.46))
		var radius: float = length * _rng.randf_range(0.1, 0.17) / s.sharpness
		var flat: float = _rng.randf_range(0.55, 0.95)
		var basis: Basis = SFIceCrystal.basis_from(axis, _rng.randf() * TAU) * Basis.from_scale(Vector3(1.0, 1.0, flat))
		var planes: Array[Plane] = SFIceCrystal.transform_planes(SFIceCrystal.blade(_rng, length, radius, 0.0, s.sharpness), Transform3D(basis, at))
		var b: Dictionary = SFIceCrystal.body(planes)
		if (b[&"tris"] as PackedVector3Array).is_empty():
			continue
		bodies.append(b)
		crystals.append({&"planes": planes, &"length": length})
	var rocks: Array[Dictionary] = []
	if s.rubble and not ball:
		for k in int(int(d[&"count"]) * 0.6):
			var a: float = _rng.randf() * TAU
			var r: float = size * _rng.randf_range(0.2, 0.45)
			rocks.append(SFIceCrystal.rock(_rng, Vector3(cos(a) * r, 0.0, sin(a) * r), size * _rng.randf_range(0.03, 0.07)))
	var pos := Vector3(float(d[&"x"]), float(d.get(&"y", 0.0)), float(d[&"z"]))
	_clusters.append({&"desc": d, &"body": SFIceCrystal.merge(bodies), &"crystals": crystals, &"rubble": SFIceCrystal.merge(rocks),
		&"pos": pos, &"xf": Transform3D(), &"shown": false, &"rub_shown": false, &"fade": 1.0, &"broken": false, &"brk": int(d[&"brk"])})
	if s.frost and not ball:
		_decals.append({&"body": _frost_body(size * 0.45 + 0.08), &"pos": pos, &"start": int(d[&"start"]) - 2, &"bias": _FROST_BIAS})
	if s.ground_cracks and d[&"big"] and not ball:
		_decals.append({&"body": _crack_body(size * 0.9 + 0.2), &"pos": pos, &"start": int(d[&"start"]), &"bias": _CRACK_BIAS})
	if s.rubble:
		for k in (4 if d[&"big"] else 2):
			var a: float = _rng.randf() * TAU
			_chips.append({&"start": int(d[&"start"]) + _rng.randi_range(1, int(d[&"grow"])), &"pos": pos + Vector3(0, 0.0 if ball else size * 0.3, 0),
				&"vel": Vector3(cos(a) * _rng.randf_range(0.8, 2.2), _rng.randf_range(2.0, 4.5), sin(a) * 0.8),
				&"scale": _rng.randf_range(0.5, 1.3) * clampf(size, 0.3, 1.0)})


## A flying icicle (pointed at both ends): appears at its start, waits, flies to its impact point
## and sticks in with the tip below the ground.
func _build_missile(d: Dictionary) -> void:
	var s: SFIceSettings = settings
	var length: float = d[&"length"]
	var dir: Vector3 = d[&"dir"]
	var impact: Vector3 = d[&"impact"]
	var planes: Array[Plane] = SFIceCrystal.blade(_rng, length, length * 0.12, 0.3)
	var basis: Basis = SFIceCrystal.basis_from(dir, _rng.randf() * TAU)
	var to: Vector3 = impact + dir * (0.2 * length) - dir * length
	var c: Dictionary = {&"desc": d, &"body": SFIceCrystal.body(planes), &"planes": planes, &"rubble": {}, &"pos": to,
		&"basis": basis, &"xf": Transform3D(basis, to), &"shown": false, &"rub_shown": false, &"fade": 1.0, &"broken": false,
		&"brk": int(d[&"brk"]), &"crystals": [{&"planes": planes, &"length": length}], &"missile": true, &"to": to, &"spin": 0.0}
	if d[&"shatter"]:
		c[&"kick"] = dir * (16.0 * s.impact_strength if d[&"charge"] else 6.0)
	if d[&"charge"]:
		_build_assembly(c)
	_clusters.append(c)
	if s.frost:
		_decals.append({&"body": _frost_body(length * 0.35 + 0.3), &"pos": Vector3(impact.x, 0, impact.z), &"start": int(d[&"hit"]), &"bias": _FROST_BIAS})
	if s.rubble:
		for k in 6:
			var a: float = _rng.randf() * TAU
			_chips.append({&"start": int(d[&"hit"]), &"pos": Vector3(impact.x, 0.1, impact.z),
				&"vel": Vector3(cos(a) * _rng.randf_range(0.8, 2.5), _rng.randf_range(1.5, 4.0), sin(a) * 0.8), &"scale": _rng.randf_range(0.6, 1.4)})


## The lance split into Voronoi pieces in two layers round a growing bright core; the pieces fly in
## on a spiral and snap on while the lance spins up (Dawid's pick, charge variant 8).
func _build_assembly(c: Dictionary) -> void:
	var d: Dictionary = c[&"desc"]
	var planes: Array[Plane] = c[&"planes"]
	var t0: int = d[&"appear"]
	var span: float = float(int(d[&"launch"]) - t0)
	var pieces: Array[Dictionary] = []
	for layer: Array in [[0.82, 0.08, 0.55, 14], [1.0, 0.45, 0.9, 24]]:
		var built: Array[Dictionary] = []
		for cell in SFIceCrystal.fracture(_rng, planes, int(layer[3])):
			var cen: Vector3 = _centre(SFIceCrystal.corners(cell[&"planes"]))
			var b: Dictionary = SFIceCrystal.body(cell[&"planes"], cell[&"inner"], cen)
			if (b[&"tris"] as PackedVector3Array).is_empty():
				continue
			built.append({&"body": b, &"home": cen * float(layer[0]), &"scale": float(layer[0])})
		# Shuffle with our own generator (deterministic).
		for i in range(built.size() - 1, 0, -1):
			var j: int = _rng.randi_range(0, i)
			var tmp: Dictionary = built[i]
			built[i] = built[j]
			built[j] = tmp
		var j0: int = t0 + int(span * float(layer[1]))
		var j1: int = t0 + int(span * float(layer[2]))
		for i in built.size():
			var p: Dictionary = built[i]
			var join: int = j0 + int(float(i + 1) / float(built.size()) * float(j1 - j0))
			var fly: int = int(lerpf(90.0, 30.0, float(join - t0) / span))
			p[&"join"] = join
			p[&"appear"] = maxi(t0, join - fly)
			var q := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 1), _rng.randf_range(-1, 1)).normalized()
			p[&"start"] = (p[&"home"] as Vector3) + q * _rng.randf_range(2.5, 4.5) * float(d[&"length"]) / 3.6
			p[&"swirl"] = _rng.randf_range(4.0, 9.0)
			p[&"rot"] = Basis(Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized(), _rng.randf_range(1.0, 3.0))
			p[&"xf"] = Transform3D()
			p[&"shown"] = false
			pieces.append(p)
	c[&"asm"] = pieces
	c[&"core_scale"] = 0.0
	c[&"flow"] = []
	c[&"orbit"] = []


func _frost_body(r: float) -> Dictionary:
	var n: int = 14
	var pts: Array[Vector3] = []
	for i in n:
		var a: float = float(i) / n * TAU
		pts.append(Vector3(cos(a), 0, sin(a)) * r * _rng.randf_range(0.55, 1.15) + Vector3(0, 0.004, 0))
	var tris := PackedVector3Array()
	var normals := PackedVector3Array()
	var flags := PackedByteArray()
	for i in n:
		tris.append_array([Vector3(0, 0.004, 0), pts[(i + 1) % n], pts[i]])
		normals.append(Vector3.UP)
		flags.append(0)
	return {&"tris": tris, &"normals": normals, &"inner": flags, &"corners": PackedVector3Array(pts), &"radius": r * 1.15}


func _crack_body(r: float) -> Dictionary:
	var tris := PackedVector3Array()
	var normals := PackedVector3Array()
	var flags := PackedByteArray()
	for k in _rng.randi_range(3, 5):
		var a: float = _rng.randf() * TAU
		var p := Vector3.ZERO
		for seg in 3:
			a += _rng.randf_range(-0.6, 0.6)
			var q: Vector3 = p + Vector3(cos(a), 0, sin(a) * 0.6) * r * _rng.randf_range(0.3, 0.5)
			var side: Vector3 = Vector3(-sin(a), 0, cos(a)) * 0.012
			var lift := Vector3(0, 0.008, 0)
			tris.append_array([p - side + lift, q - side + lift, q + side + lift, p - side + lift, q + side + lift, p + side + lift])
			normals.append_array([Vector3.UP, Vector3.UP])
			flags.append_array([0, 0])
			p = q
	return {&"tris": tris, &"normals": normals, &"inner": flags, &"corners": PackedVector3Array([Vector3.ZERO]), &"radius": r}


## Mist rolling out as each cluster grows and pouring off it while it stands, drifting powder,
## glints, and the shock front of a side push. Planned up front with their birth ticks.
func _plan_surroundings() -> void:
	var s: SFIceSettings = settings
	var hold_end: int = _plan[&"hold_end"]
	_plan_surroundings_inner(s, hold_end)
	# Everything planned is over before the effect ends.
	var total: int = _plan[&"total"]
	for q in _parts:
		q[&"life"] = mini(int(q[&"life"]), total - 2 - int(q[&"born"]))
	for m in _puffs:
		m[&"life"] = mini(int(m[&"life"]), total - 2 - int(m[&"born"]))


func _plan_surroundings_inner(s: SFIceSettings, hold_end: int) -> void:
	for c in _clusters:
		var d: Dictionary = c[&"desc"]
		var size: float = float(d[&"size"]) if not c.has(&"missile") else float(d[&"length"]) * 0.8
		var ball: bool = d.has(&"ball")
		# Dust and glints lie around a hanging ball, not above it.
		var low: float = float(d.get(&"y", 0.0)) - (size * 0.6 if ball else 0.0)
		var at := Vector3(float(d[&"x"]), low, float(d.get(&"z", (d.get(&"impact", Vector3.ZERO) as Vector3).z)))
		var start: int = d[&"start"]
		if s.mist > 0.0 and not ball:
			for k in int(clampf(size * 3.0, 1.0, 14.0) * s.mist):
				var a: float = _rng.randf() * TAU
				var r: float = size * _rng.randf_range(0.1, 0.45)
				_puffs.append({&"p": at + Vector3(cos(a) * r, _rng.randf_range(0.02, 0.12), sin(a) * r), &"flat": 0.35,
					&"v": Vector3(cos(a), 0.05, sin(a)) * _rng.randf_range(0.3, 1.0), &"born": start + _rng.randi_range(0, 8),
					&"life": _rng.randi_range(90, 160), &"size": clampf(size, 0.6, 3.0) * _rng.randf_range(0.5, 0.9), &"seed": Vector2(_rng.randf(), _rng.randf())})
			if size > 0.9:
				var every: int = maxi(int(5.0 / s.mist), 1)
				for t in range(start + 10, hold_end + 20, every):
					var a: float = _rng.randf() * TAU
					_puffs.append({&"p": at + Vector3(cos(a) * size * 0.3, _rng.randf_range(0.02, 0.2), sin(a) * size * 0.3), &"flat": 0.35,
						&"v": Vector3(cos(a) * _rng.randf_range(0.2, 0.6), 0.0, sin(a) * 0.3), &"born": t, &"life": _rng.randi_range(80, 140),
						&"size": clampf(size, 0.6, 3.0) * _rng.randf_range(0.4, 0.8), &"seed": Vector2(_rng.randf(), _rng.randf())})
		if s.powder:
			for k in int(clampf(size * 6.0, 2.0, 30.0)):
				_parts.append({&"p": at + Vector3(_rng.randf_range(-1.0, 1.0) * size, size * _rng.randf_range(0.2, 1.4), _rng.randf_range(-0.6, 0.6) * size),
					&"v": Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.25, -0.05), 0), &"kind": _POWDER, &"born": start + _rng.randi_range(0, 60),
					&"life": _rng.randi_range(80, 200), &"size": _ART_PIXEL, &"tone": 1, &"fl": true, &"drift": true})
		if s.glints:
			for k in int(clampf(size * 4.0, 1.0, 20.0)):
				_parts.append({&"p": at + Vector3(_rng.randf_range(-0.5, 0.5) * size, size * _rng.randf_range(0.0, 1.0), _rng.randf_range(-0.4, 0.4) * size),
					&"v": Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.1, 0.05), 0), &"kind": _GLINT, &"born": start + _rng.randi_range(4, 50),
					&"life": _rng.randi_range(4, 10), &"size": _ART_PIXEL, &"tone": 1, &"fl": true})
	if s.push == SFIceSettings.Push.SIDE and s.ending == SFIceSettings.Ending.SHATTER:
		var far: float = 0.0
		for c in _clusters:
			# The sweep runs along the ground, so ice that hangs in the air doesn't raise it.
			if not (c[&"desc"] as Dictionary).has(&"ball"):
				far = maxf(far, float((c[&"desc"] as Dictionary)[&"x"]) + 2.0)
		var x: float = 0.4
		while x < far:
			var t: int = hold_end + int((x - 0.4) / s.front_speed * 60.0)
			if s.mist > 0.0:
				for k in 3:
					_puffs.append({&"p": Vector3(x, 0.05, _rng.randf_range(-1.5, 1.5)), &"flat": 0.35, &"v": Vector3(_rng.randf_range(2.0, 4.0), 0.1, 0),
						&"born": t, &"life": _rng.randi_range(30, 50), &"size": _rng.randf_range(0.8, 1.4), &"seed": Vector2(_rng.randf(), _rng.randf())})
			for k in 25:
				_parts.append({&"p": Vector3(x + _rng.randf_range(-0.2, 0.2), 0.02, _rng.randf_range(-1.5, 1.5)), &"v": Vector3(_rng.randf_range(2.0, 6.0), _rng.randf_range(0.5, 2.5), 0),
					&"kind": _POWDER, &"born": t, &"life": _rng.randi_range(25, 50), &"size": _ART_PIXEL, &"tone": 1, &"fl": true})
			x += 0.35


# --- Step: clusters and missiles ------------------------------------------------------------------

## Ease-out with a little overshoot: bursts out, settles.
static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	var c: float = 1.4
	return 1.0 + (c + 1.0) * pow(t - 1.0, 3) + c * pow(t - 1.0, 2)


## Frost and rubble clear away after the ice has come down, nearest the caster first.
func _ground_fade(x: float) -> float:
	var s: SFIceSettings = settings
	return 1.0 - clampf(float(tick - (int(_plan[&"hold_end"]) + s.clear_ticks + int(absf(x) * 1.5))) / float(s.clear_ticks), 0.0, 1.0)


func _update_cluster(c: Dictionary) -> void:
	var s: SFIceSettings = settings
	var d: Dictionary = c[&"desc"]
	var t: float = float(tick - int(d[&"start"])) / float(d[&"grow"])
	var g: float = _ease(t) if t > 0.0 else 0.0
	var brk: int = c[&"brk"]
	# The crack cannot start before the cluster has grown.
	var crack: int = clampi(brk - (int(d[&"start"]) + int(d[&"grow"])), 2, s.crack_ticks)
	var cracking: int = brk - crack
	var pos: Vector3 = c[&"pos"]
	if tick >= brk - 10 and tick < brk:
		var shake: float = 0.015 * (1.0 + float(10 - (brk - tick)) * 0.3)
		pos += Vector3(sin(tick * 2.7 + pos.x) * shake, 0, cos(tick * 3.1 + pos.z) * shake * 0.5)
	var lean: Vector3 = d[&"lean"]
	var basis := Basis(Vector3.UP, float(d[&"yaw"]))
	if lean.length() > 0.0001:
		basis = Basis(lean.normalized(), lean.length()) * basis
	var sxz: float = lerpf(0.6, 1.0, minf(g, 1.0))
	var scale := Vector3(sxz, g, sxz) if not d.has(&"ball") else Vector3.ONE * maxf(g, 0.01)
	if s.ending == SFIceSettings.Ending.MELT and tick >= brk:
		var m: float = clampf(float(tick - brk) / 40.0, 0.0, 1.0)
		pos.y -= float(d[&"size"]) * 0.7 * m
		scale *= 1.0 - 0.4 * m
		c[&"shown"] = g > 0.01 and m < 1.0
	else:
		c[&"shown"] = g > 0.01 and tick < cracking
	c[&"xf"] = Transform3D(basis * Basis.from_scale(scale), pos)
	c[&"rub_shown"] = g > 0.01 and tick < int(_plan[&"total"]) - 4
	c[&"fade"] = _ground_fade(pos.x)
	if s.ending == SFIceSettings.Ending.SHATTER and tick == cracking and not c[&"broken"]:
		if g > 0.01:
			_fracture(c, crack)
		else:
			c[&"broken"] = true  # cracked before it ever grew: it simply never shows


func _update_missile(c: Dictionary) -> void:
	var s: SFIceSettings = settings
	var d: Dictionary = c[&"desc"]
	var brk: int = c[&"brk"]
	var cl: int = 2 if d[&"shatter"] else clampi(int(c[&"brk"]) - int(d[&"hit"]), 2, s.crack_ticks)
	var appear: int = d[&"appear"]
	var launch: int = d[&"launch"]
	var hit: int = d[&"hit"]
	var from: Vector3 = d[&"from"]
	var to: Vector3 = c[&"to"]
	var dir: Vector3 = d[&"dir"]
	var basis: Basis = c[&"basis"]
	var pos: Vector3 = to
	var scale: float = 1.0
	c[&"shown"] = tick >= appear and tick < brk - cl
	if s.ending == SFIceSettings.Ending.MELT and not d[&"shatter"]:
		c[&"shown"] = tick >= appear and tick < brk + 40
	if tick < launch:
		scale = maxf(clampf(float(tick - appear) / 10.0, 0.0, 1.0), 0.01) if d[&"hover"] else 1.0
		pos = from + (Vector3(0, sin(tick * 0.25) * 0.05, 0) if d[&"hover"] else Vector3.ZERO)
		if d[&"charge"]:
			var r: Array = _charge(c, pos)
			pos = r[0]
			basis = r[1]
			scale = r[2]
		# Pull back slightly just before it fires (anticipation).
		if d[&"hover"] and tick > launch - 6:
			pos -= dir * 0.25 * float(6 - (launch - tick)) / 6.0
	elif tick < hit:
		var u: float = float(tick - launch) / float(hit - launch)
		var prev: Vector3 = (c[&"xf"] as Transform3D).origin
		pos = from.lerp(to, u if d[&"fast"] else u * u)
		if d[&"charge"]:
			basis = Basis(dir, float(c[&"spin"])) * basis
		for k in (10 if d[&"fast"] else 4):
			var q: Vector3 = prev.lerp(pos, _rng.randf())
			_parts.append({&"p": q + Vector3(_rng.randf_range(-0.03, 0.03), _rng.randf_range(-0.03, 0.03), 0), &"v": Vector3.ZERO,
				&"kind": _POWDER, &"born": tick, &"life": _rng.randi_range(3, 8), &"size": _ART_PIXEL, &"tone": 1, &"fl": true})
	else:
		if d[&"charge"]:
			basis = Basis(dir, float(c[&"spin"])) * basis
		if s.ending == SFIceSettings.Ending.MELT and not d[&"shatter"] and tick >= brk:
			pos -= Vector3(0, float(d[&"length"]) * 0.6 * clampf(float(tick - brk) / 40.0, 0.0, 1.0), 0)
		if tick == hit and d[&"charge"]:
			_big_impact(c)
	c[&"xf"] = Transform3D(basis * Basis.from_scale(Vector3.ONE * scale), pos)
	if s.ending == SFIceSettings.Ending.SHATTER or d[&"shatter"]:
		if tick == brk - cl and not c[&"broken"]:
			_fracture(c, cl)


## One tick of the lance's charge; returns [position, basis, scale].
func _charge(c: Dictionary, pos: Vector3) -> Array:
	var d: Dictionary = c[&"desc"]
	var dir: Vector3 = d[&"dir"]
	var side: Vector3 = dir.cross(Vector3.BACK).normalized()
	var up: Vector3 = side.cross(dir).normalized()
	var length: float = d[&"length"]
	var span: float = float(int(d[&"launch"]) - int(d[&"appear"]))
	var f: float = clampf(float(tick - int(d[&"appear"])) / span, 0.0, 1.0)
	c[&"spin"] = float(c[&"spin"]) + lerpf(0.3, 45.0, pow(f, 2.2)) / 60.0
	var basis: Basis = Basis(dir, float(c[&"spin"])) * (c[&"basis"] as Basis)
	var scale: float = lerpf(0.55, 1.0, smoothstep(0.0, 0.9, f))
	pos += (side * sin(tick * 3.3) + up * cos(tick * 4.1)) * 0.06 * pow(f, 4.0)
	var xf := Transform3D(basis * Basis.from_scale(Vector3.ONE * scale), pos)
	c[&"charging"] = tick < int(d[&"launch"]) - 1
	var tipp: Vector3 = xf * Vector3(0, length, 0)
	# Pieces flying in and snapping on.
	for p: Dictionary in c[&"asm"]:
		var u: float = clampf(float(tick - int(p[&"appear"])) / float(int(p[&"join"]) - int(p[&"appear"])), 0.0, 1.0)
		p[&"shown"] = tick >= int(p[&"appear"]) and c[&"charging"]
		var e: float = 1.0 - pow(1.0 - u, 3.0)
		var rel: Vector3 = (p[&"start"] as Vector3) - (p[&"home"] as Vector3)
		rel = rel.rotated(Vector3.UP, (1.0 - e) * float(p[&"swirl"]))
		var local := Transform3D((p[&"rot"] as Basis).slerp(Basis(), e).scaled(Vector3.ONE * float(p[&"scale"])), (p[&"home"] as Vector3) + rel * (1.0 - e))
		p[&"xf"] = xf * local
		if tick == int(p[&"join"]):
			var at: Vector3 = (p[&"xf"] as Transform3D).origin
			for k in 8:
				var q := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
				_parts.append({&"p": at, &"v": q * _rng.randf_range(1.0, 3.0), &"kind": _GLINT if k % 2 else _POWDER, &"born": tick,
					&"life": _rng.randi_range(3, 7), &"size": _ART_PIXEL, &"tone": 1, &"fl": true})
	c[&"core_scale"] = lerpf(0.2, 0.92, smoothstep(0.05, 0.8, f)) if f > 0.05 and c[&"charging"] else 0.0
	c[&"charge_xf"] = xf
	# Frost gathering in front of the tip from all around.
	var rate: int = int(4 + 34 * f * f + 40 * pow(f, 4.0))
	var shrink: float = lerpf(1.0, 0.35, f * f)
	for k in rate:
		if _rng.randi() % 3 != 0:
			continue
		var q := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
		var start: Vector3 = tipp + q * _rng.randf_range(2.0, 5.0) * shrink
		var life: int = int(lerpf(32.0, 8.0, f)) + _rng.randi_range(-3, 3)
		_parts.append({&"p": start, &"v": Vector3.ZERO, &"kind": _GLINT if _rng.randf() < 0.25 else _POWDER, &"born": tick, &"life": life,
			&"size": _ART_PIXEL * (2.0 if _rng.randf() < 0.25 else 1.0), &"tone": 1, &"fl": true,
			&"path": {&"from": start, &"to": tipp, &"axis": dir, &"spin": _rng.randf_range(-1.0, 1.0)}})
	_charge_flow(c, xf, dir, side, up, length * scale, f)
	_charge_orbit(c, xf, dir, side, up, length, scale, f)
	# A bright knot of light gathering at the tip.
	for k in int(1 + 6 * f):
		_parts.append({&"p": tipp + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * 0.08 * f, &"v": Vector3.ZERO, &"kind": _GLINT,
			&"born": tick, &"life": 1, &"size": _ART_PIXEL * (1.0 + 2.0 * f), &"tone": 1, &"fl": true})
	if tick == int(d[&"launch"]) - 1:
		_boom(xf, dir, side, up)
	return [pos, basis, scale]


## Radius of the lance at axial position [param sa] (share of its length; 0 = root, 1 = tip,
## -0.4 = the back point).
static func _profile(sa: float, radius: float) -> float:
	if sa >= 1.0 or sa <= -0.4:
		return 0.0
	if sa >= 0.0:
		return radius * pow(1.0 - sa, 0.8)
	return radius * (1.0 + sa / 0.4)


## Frost flowing round the lance: motes appear just in front of the tip, slide back along it in a
## slow spiral and leave the back in a trail that narrows to a point (Dawid's pick, flow 4).
func _charge_flow(c: Dictionary, xf: Transform3D, dir: Vector3, side: Vector3, up: Vector3, scaled_length: float, f: float) -> void:
	var radius: float = scaled_length * 0.12
	var flow: Array = c[&"flow"]
	for k in int(6 + 40 * f + 60 * pow(f, 3.0)):
		flow.append({&"s": _rng.randf_range(1.02, 1.25), &"a": _rng.randf() * TAU, &"r0": radius * _rng.randf_range(0.05, 0.45),
			&"sp": _rng.randf_range(0.7, 1.3), &"kind": _GLINT if _rng.randf() < 0.3 else _POWDER})
	var wake_len: float = 1.8 * pow(smoothstep(0.08, 1.0, f), 1.6) + 0.05
	var keep: Array = []
	var root: Vector3 = xf.origin
	for o: Dictionary in flow:
		var sa: float = o[&"s"]
		o[&"s"] = sa - (0.012 + 0.05 * f) * float(o[&"sp"]) * (1.0 + 0.6 * clampf((-0.4 - sa) / wake_len, 0.0, 1.0))
		o[&"a"] = float(o[&"a"]) + 0.35 * f
		if float(o[&"s"]) < -0.4 - wake_len:
			continue
		keep.append(o)
		var pr: float = _profile(float(o[&"s"]), radius)
		var r: float = sqrt(float(o[&"r0"]) * float(o[&"r0"]) + pr * pr) + (0.03 if pr > 0.0 else 0.0)
		if float(o[&"s"]) < -0.4:
			r = float(o[&"r0"]) * maxf(0.04, 1.0 - (-0.4 - float(o[&"s"])) / wake_len)
		var ang: float = o[&"a"]
		_parts.append({&"p": root + dir * float(o[&"s"]) * scaled_length + (side * cos(ang) + up * sin(ang)) * r, &"v": Vector3.ZERO,
			&"kind": o[&"kind"], &"born": tick, &"life": 1, &"size": _ART_PIXEL, &"tone": 1, &"fl": true})
	c[&"flow"] = keep


## Near the end the gathered frost condenses into a dense cloak hugging the lance and spinning
## with it.
func _charge_orbit(c: Dictionary, xf: Transform3D, dir: Vector3, side: Vector3, up: Vector3, length: float, scale: float, f: float) -> void:
	var orbit: Array = c[&"orbit"]
	var want: int = int(pow(clampf((f - 0.35) / 0.65, 0.0, 1.0), 1.5) * 1200.0)
	while orbit.size() < want:
		orbit.append({&"along": _rng.randf_range(-0.45, 1.05), &"r": _rng.randf_range(0.6, 1.0), &"ph": _rng.randf() * TAU,
			&"kind": _GLINT if _rng.randf() < 0.35 else _POWDER, &"lag": _rng.randf_range(0.6, 1.0)})
	var radius: float = length * 0.12 * scale
	for o: Dictionary in orbit:
		var ang: float = float(o[&"ph"]) + float(c[&"spin"]) * float(o[&"lag"])
		var rr: float = _profile(float(o[&"along"]), radius) * lerpf(1.1, 1.5, float(o[&"r"]) - 0.6) + 0.04
		var pos: Vector3 = xf.origin + dir * float(o[&"along"]) * length * scale + (side * cos(ang) + up * sin(ang) * 0.6) * rr
		_parts.append({&"p": pos, &"v": Vector3.ZERO, &"kind": o[&"kind"], &"born": tick, &"life": 1, &"size": _ART_PIXEL, &"tone": 1, &"fl": true})


## The boom as the lance fires: powder and mist blown backwards off it.
func _boom(xf: Transform3D, dir: Vector3, side: Vector3, up: Vector3) -> void:
	var at: Vector3 = xf.origin
	for k in 160:
		var a: float = float(k) / 160.0 * TAU
		var ring: Vector3 = side * cos(a) + up * sin(a)
		_parts.append({&"p": at + ring * 0.3, &"v": ring * _rng.randf_range(1.0, 2.5) - dir * _rng.randf_range(6.0, 12.0),
			&"kind": _POWDER if k % 3 else _GLINT, &"born": tick + 1, &"life": _rng.randi_range(8, 16), &"size": _ART_PIXEL, &"tone": 1, &"fl": true})
	for k in 200:
		var q := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
		_parts.append({&"p": at + q * 0.4, &"v": q * _rng.randf_range(0.5, 2.0) - dir * _rng.randf_range(3.0, 10.0), &"kind": _POWDER, &"born": tick + 1,
			&"life": _rng.randi_range(8, 18), &"size": _ART_PIXEL * (2.0 if _rng.randf() < 0.3 else 1.0), &"tone": 1, &"fl": true})
	if settings.mist > 0.0:
		for k in 16:
			var a: float = float(k) / 16.0 * TAU
			var ring: Vector3 = side * cos(a) + up * sin(a) + dir * _rng.randf_range(-0.3, 0.1)
			_puffs.append({&"p": at + ring * 0.5, &"flat": 0.6, &"v": ring * 1.2 - dir * 4.0, &"born": tick + 1, &"life": 26,
				&"size": _rng.randf_range(1.0, 1.6), &"seed": Vector2(_rng.randf(), _rng.randf())})


## The lance's impact with huge momentum: a flash, a ground shockwave of powder and mist racing
## out (mostly forward), and chunks thrown ahead.
func _big_impact(c: Dictionary) -> void:
	var s: SFIceSettings = settings
	var d: Dictionary = c[&"desc"]
	var k_hit: float = s.impact_strength
	var dir: Vector3 = d[&"dir"]
	var fwd: Vector3 = Vector3(dir.x, 0, dir.z).normalized()
	var at := Vector3((c[&"to"] as Vector3).x, 0.05, 0) + fwd * 1.2
	for k in 30:
		_parts.append({&"p": at + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.0, 0.6), 0), &"v": Vector3.ZERO, &"kind": _GLINT,
			&"born": tick, &"life": _rng.randi_range(2, 4), &"size": _ART_PIXEL * _rng.randf_range(3.0, 6.0), &"tone": 1, &"fl": true})
	for k in int(700 * k_hit):
		var a: float = _rng.randf() * TAU
		var radial := Vector3(cos(a), 0, sin(a) * 0.6)
		var v: Vector3 = radial * _rng.randf_range(3.0, 12.0) + fwd * _rng.randf_range(2.0, 9.0) + Vector3(0, _rng.randf_range(1.0, 9.0), 0)
		_parts.append({&"p": at + radial * 0.2, &"v": v * sqrt(k_hit), &"kind": _SHARD if k % 3 == 0 else _POWDER, &"born": tick, &"life": _rng.randi_range(18, 45),
			&"size": _ART_PIXEL * (2.0 if _rng.randf() < 0.2 else 1.0), &"tone": _rng.randi() % 2, &"fl": false})
	if s.mist > 0.0:
		for k in int(28 * k_hit * s.mist):
			var a: float = _rng.randf() * TAU
			var radial := Vector3(cos(a), 0, sin(a) * 0.5)
			_puffs.append({&"p": at + radial * 0.4 + Vector3(0, _rng.randf_range(0.1, 0.6), 0), &"flat": 0.4,
				&"v": radial * _rng.randf_range(2.0, 5.0) + fwd * _rng.randf_range(1.5, 4.5) + Vector3(0, _rng.randf_range(0.3, 1.5), 0), &"born": tick,
				&"life": _rng.randi_range(30, 50), &"size": _rng.randf_range(1.2, 2.2), &"seed": Vector2(_rng.randf(), _rng.randf())})
	if s.rubble:
		for k in int(18 * k_hit):
			_chips.append({&"start": tick, &"pos": at + Vector3(0, 0.2, 0), &"scale": _rng.randf_range(0.8, 2.0),
				&"vel": fwd * _rng.randf_range(2.0, 7.0) + Vector3(_rng.randf_range(-2, 2), _rng.randf_range(2.0, 6.0), _rng.randf_range(-1, 1))})


# --- Fracture and pieces --------------------------------------------------------------------------

static func _centre(pts: PackedVector3Array) -> Vector3:
	var cen := Vector3.ZERO
	for p in pts:
		cen += p
	return cen / maxf(1.0, float(pts.size()))


## Splits every crystal into real 3D Voronoi pieces. The crack starts at the bottom of the main
## crystal and spreads ever faster (a small scratch, then suddenly everywhere): each piece opens a
## hairline gap when the front reaches it, then the base gives way and the rest comes down.
func _fracture(c: Dictionary, crack: int) -> void:
	c[&"broken"] = true
	var xf: Transform3D = c[&"xf"]
	var crystals: Array = c[&"crystals"]
	if crystals.is_empty():
		return
	var brk: int = c[&"brk"]
	var main_pts: PackedVector3Array = SFIceCrystal.corners(SFIceCrystal.transform_planes((crystals[0] as Dictionary)[&"planes"], xf))
	if main_pts.is_empty():
		return
	var lowest: Vector3 = main_pts[0]
	for p in main_pts:
		if p.y < lowest.y:
			lowest = p
	var origin: Vector3 = lowest + Vector3(_rng.randf_range(-0.1, 0.1), 0.05, _rng.randf_range(-0.1, 0.1))
	origin.y = maxf(origin.y, 0.05)
	if (c[&"desc"] as Dictionary).has(&"ball"):
		origin = xf.origin  # A hanging ball cracks from its heart.
	var made: Array[Dictionary] = []
	var dmax: float = 0.1
	for cr: Dictionary in crystals:
		var wp: Array[Plane] = SFIceCrystal.transform_planes(cr[&"planes"], xf)
		var cells: Array[Dictionary] = []
		if float(cr[&"length"]) * xf.basis.get_scale().y > 0.45:
			cells = SFIceCrystal.fracture(_rng, wp, clampi(int(float(cr[&"length"]) * 3.0), 3, 11))
		else:
			cells = [{&"planes": wp, &"inner": PackedByteArray(), &"seed": Vector3.ZERO}]
		var ccen: Vector3 = _centre(SFIceCrystal.corners(wp))
		for cell in cells:
			var pts: PackedVector3Array = SFIceCrystal.corners(cell[&"planes"])
			if pts.size() < 4:
				continue
			var cen: Vector3 = _centre(pts)
			var b: Dictionary = SFIceCrystal.body(cell[&"planes"], cell[&"inner"], cen)
			if (b[&"tris"] as PackedVector3Array).is_empty():
				continue
			var dist: float = cen.distance_to(origin)
			dmax = maxf(dmax, dist)
			var outdir := Vector3(cen.x - ccen.x, (cen.y - ccen.y) * 0.3, cen.z - ccen.z)
			made.append({&"body": b, &"home": cen, &"pos": cen, &"basis": Basis(), &"vel": Vector3.ZERO, &"ang": Vector3.ZERO,
				&"rad": float(b[&"radius"]), &"d": dist, &"out": outdir.normalized() if outdir.length() > 0.001 else Vector3.UP,
				&"axis": (ccen - xf.origin).normalized(), &"state": 0, &"fade": 1.0})
	# Crack front r(t) = r0 e^(t/tau) reaches the farthest piece at 85% of the crack time.
	var r0: float = 0.06
	var span: float = float(crack) * 0.85
	var tau: float = span / log(maxf(dmax / r0, 1.5))
	for p in made:
		p[&"opens"] = tick + int(tau * log(maxf(float(p[&"d"]), r0) / r0))
		var hfac: float = clampf((p[&"home"] as Vector3).y / 5.0, 0.0, 1.0)
		p[&"fall"] = brk + int(hfac * 7.0) + _rng.randi_range(0, 2)
		if c.has(&"kick"):
			p[&"kick"] = c[&"kick"]
			p[&"fall"] = brk + _rng.randi_range(0, 1)
		if (c[&"desc"] as Dictionary).has(&"ball"):
			# It bursts from its heart, up and down as well as sideways.
			p[&"burst"] = ((p[&"home"] as Vector3) - origin).normalized()
			p[&"fall"] = brk + _rng.randi_range(0, 2)
		_pieces.append(p)


## Rigid pieces: hairline gap while cracking, then fall with gravity and a slow tumble; a hard
## landing shatters a piece into tiny shards and powder, a soft one leaves it lying, then fading.
func _sim_pieces() -> void:
	var side_push: bool = settings.push == SFIceSettings.Push.SIDE
	var total: int = _plan[&"total"]
	for p in _pieces:
		if int(p[&"state"]) == 2:
			continue
		if tick >= total - 6:
			p[&"state"] = 2
			continue
		if tick < int(p[&"fall"]):
			var gap: float = 0.0
			if tick >= int(p[&"opens"]):
				gap = minf(0.012 + float(tick - int(p[&"opens"])) * 0.002, 0.045)
			p[&"pos"] = (p[&"home"] as Vector3) + (p[&"out"] as Vector3) * gap
			continue
		if int(p[&"state"]) == 0:
			p[&"state"] = 1
			var push := Vector3.ZERO
			if side_push:
				push = Vector3(_rng.randf_range(1.2, 2.6), _rng.randf_range(0.0, 0.6), 0.0)
			var axis: Vector3 = p[&"axis"]
			var lean: Vector3 = Vector3(axis.x, 0.0, axis.z) * (p[&"home"] as Vector3).y * 0.5
			var vel: Vector3 = (p[&"out"] as Vector3) * _rng.randf_range(0.15, 0.7) + lean + push
			if p.has(&"kick"):
				vel += (p[&"kick"] as Vector3) * _rng.randf_range(0.4, 1.1) + (p[&"out"] as Vector3) * _rng.randf_range(1.0, 3.0) + Vector3(0, _rng.randf_range(0.5, 2.5), 0)
			if p.has(&"burst"):
				vel = (p[&"burst"] as Vector3) * _rng.randf_range(0.8, _BURST_MAX) + (p[&"out"] as Vector3) * _rng.randf_range(0.0, 0.6)
			p[&"vel"] = vel
			p[&"ang"] = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized() * _rng.randf_range(0.8, 3.5)
		var v: Vector3 = p[&"vel"]
		v.y -= _GRAVITY * _DT
		var pos: Vector3 = (p[&"pos"] as Vector3) + v * _DT
		var basis: Basis = p[&"basis"]
		var low: float = 1e9
		for lv in ((p[&"body"] as Dictionary)[&"corners"] as PackedVector3Array):
			low = minf(low, (basis * lv).y)
		var floor_y: float = -low
		if pos.y < floor_y:
			if absf(v.y) > 1.4 and float(p[&"rad"]) > 0.04:
				_shatter_piece(p, v)
				p[&"state"] = 2
				continue
			pos.y = floor_y
			v = Vector3(v.x * 0.3, 0.0, v.z * 0.3)
			if not p.has(&"rest"):
				p[&"rest"] = tick
			p[&"ang"] = (p[&"ang"] as Vector3) * 0.4
		p[&"vel"] = v
		p[&"pos"] = pos
		if p.has(&"rest"):
			p[&"fade"] = 1.0 - clampf(float(tick - int(p[&"rest"]) - 12) / 18.0, 0.0, 1.0)
			if float(p[&"fade"]) <= 0.0:
				p[&"state"] = 2
				continue
		if p.has(&"burst") and settings.air_fade_ticks > 0:
			p[&"fade"] = 1.0 - clampf(float(tick - int(p[&"fall"])) / settings.air_fade_ticks, 0.0, 1.0)
			if float(p[&"fade"]) <= 0.0:
				p[&"state"] = 2
				continue
		var ang: Vector3 = p[&"ang"]
		if ang.length() > 0.01:
			p[&"basis"] = Basis(ang.normalized(), ang.length() * _DT) * basis


## A hard landing: the piece bursts into tiny shards and powder sampled over its surface.
func _shatter_piece(p: Dictionary, v: Vector3) -> void:
	var b: Dictionary = p[&"body"]
	var tris: PackedVector3Array = b[&"tris"]
	var n: int = tris.size() / 3
	if n == 0:
		return
	var xf := Transform3D(p[&"basis"], p[&"pos"])
	var count: int = int(clampf(pow(float(p[&"rad"]), 2.0) * 900.0, 4.0, 220.0))
	if _fast != null:
		_hand_over()
		_fast.call(&"parts_shatter", tris, PackedFloat64Array([n, count, tick, _ART_PIXEL]), _numbers_of(xf), PackedFloat64Array([v.x, v.z]), _rng)
		return
	for k in count:
		var t: int = _rng.randi() % n
		var u: float = _rng.randf()
		var w: float = _rng.randf()
		if u + w > 1.0:
			u = 1.0 - u
			w = 1.0 - w
		var pt: Vector3 = xf * (tris[t * 3] + (tris[t * 3 + 1] - tris[t * 3]) * u + (tris[t * 3 + 2] - tris[t * 3]) * w)
		pt.y = maxf(pt.y, 0.01)
		var powder: bool = _rng.randf() < 0.3
		var a: float = _rng.randf() * TAU
		var spread: Vector3 = Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.2, 1.4) * (0.5 if powder else 1.0)
		var vel: Vector3 = Vector3(v.x * 0.4, _rng.randf_range(0.4, 1.8) * (0.5 if powder else 1.0), v.z * 0.4) + spread
		_parts.append({&"p": pt, &"v": vel, &"kind": _POWDER if powder else _SHARD, &"born": tick,
			&"life": _rng.randi_range(30, 60) if powder else _rng.randi_range(40, 80),
			&"size": _ART_PIXEL * (1.0 if powder else _rng.randf_range(1.2, 2.6)), &"tone": _rng.randi() % 2, &"fl": powder})


## Fixed-step motion: shards fly with drag and gravity and settle (then melt soon); powder floats
## and slows; dust drifts; charge motes follow their spiral path.
func _sim_parts() -> void:
	if _fast != null:
		_hand_over()
		_fast.call(&"parts_step", tick, _rng)
		return
	for q in _parts:
		var born: int = q[&"born"]
		if tick < born:
			continue
		if q.has(&"path"):
			var pa: Dictionary = q[&"path"]
			var u: float = clampf(float(tick - born) / float(q[&"life"]), 0.0, 1.0)
			var rel: Vector3 = (pa[&"from"] as Vector3) - (pa[&"to"] as Vector3)
			if absf(float(pa[&"spin"])) > 0.0:
				rel = rel.rotated(pa[&"axis"], float(pa[&"spin"]) * u * u * TAU * 0.5)
			q[&"p"] = (pa[&"to"] as Vector3) + rel * (1.0 - u * u * u)
			continue
		var v: Vector3 = q[&"v"]
		var p: Vector3 = q[&"p"]
		if q.get(&"drift", false):
			v.x += sin(float(tick) * 0.05 + p.z * 3.0) * 0.01
		elif q[&"fl"]:
			v *= 0.93
			v.y -= 0.6 * _DT
		else:
			v *= 0.985
			v.y -= _GRAVITY * _DT
		p += v * _DT
		if p.y < 0.0:
			p.y = 0.0
			v = Vector3(v.x * 0.4, 0.0, v.z * 0.4)
			if not q.has(&"landed"):
				q[&"landed"] = tick
				q[&"life"] = mini(int(q[&"life"]), tick - born + _rng.randi_range(12, 30))
		q[&"p"] = p
		q[&"v"] = v


## Gives new grains to the C++ side.
func _hand_over() -> void:
	if _parts.is_empty():
		return
	var rows := PackedFloat64Array()
	rows.resize(_parts.size() * 25)
	var i: int = 0
	for q in _parts:
		var p: Vector3 = q[&"p"]
		var v: Vector3 = q[&"v"]
		rows[i] = p.x
		rows[i + 1] = p.y
		rows[i + 2] = p.z
		rows[i + 3] = v.x
		rows[i + 4] = v.y
		rows[i + 5] = v.z
		rows[i + 6] = q[&"kind"]
		rows[i + 7] = q[&"born"]
		rows[i + 8] = q[&"life"]
		rows[i + 9] = q[&"size"]
		rows[i + 10] = q[&"tone"]
		rows[i + 11] = float(q[&"fl"])
		rows[i + 12] = float(q.get(&"drift", false))
		if q.has(&"path"):
			var pa: Dictionary = q[&"path"]
			rows[i + 14] = 1.0
			for k in 3:
				rows[i + 15 + k] = (pa[&"from"] as Vector3)[k]
				rows[i + 18 + k] = (pa[&"to"] as Vector3)[k]
				rows[i + 21 + k] = (pa[&"axis"] as Vector3)[k]
			rows[i + 24] = pa[&"spin"]
		i += 25
	_fast.call(&"parts_add", rows, _parts.size())
	_parts.clear()


static func _numbers_of(xf: Transform3D) -> PackedFloat64Array:
	var b: Basis = xf.basis
	return PackedFloat64Array([b.x.x, b.y.x, b.z.x, b.x.y, b.y.y, b.z.y, b.x.z, b.y.z, b.z.z, xf.origin.x, xf.origin.y, xf.origin.z])


## The whole picture by the C++ side: the bodies are only listed here (see _draw_body).
func _render_fast() -> void:
	_hand_over()
	_shapes.clear()
	_shape_rows.clear()
	_draw_scene()
	var mist := PackedFloat64Array()
	for m in _puffs:
		var age: int = tick - int(m[&"born"])
		if age >= 0 and age <= int(m[&"life"]):
			var p: Vector3 = m[&"p"]
			var seed: Vector2 = m[&"seed"]
			mist.append_array(PackedFloat64Array([p.x, p.y, p.z, m[&"size"], m[&"flat"], seed.x, seed.y, m[&"born"], m[&"life"]]))
	var colours := PackedByteArray()
	for c in _pal:
		colours.append_array(c)
	var numbers := PackedFloat64Array([_w, _h, _px, _origin.x, _origin.y, _facing, _view.x.x, _view.x.y, _view.x.z, _view.y.x, _view.y.y, _view.y.z,
		_view.z.x, _view.z.y, _view.z.z, _light.x, _light.y, _light.z, tick, _OUTLINE_MIN_PIXELS if settings.outline else 0, _shapes.size() / 3])
	_buf = _fast.call(&"ice_draw", _buf, numbers, colours, _shapes, _shape_rows, mist, mist.size() / 9)


# --- Render ---------------------------------------------------------------------------------------

var _w: int = 0
var _h: int = 0
var _buf := PackedByteArray()
var _depth := PackedFloat32Array()
var _solid := PackedByteArray()
var _pal: Array[PackedByteArray] = []
var _px: float = 1.0
var _origin := Vector2.ZERO
var _facing: float = 1.0
var _view := Basis()
var _light := Vector3.UP
# Bodies of this picture for the C++ side: [triangles, normals, inner, ...] and 16 numbers each.
var _shapes: Array = []
var _shape_rows := PackedFloat64Array()


## The ice now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the anchor's ground point at [param origin] (pixels). [param facing] -1 turns it round;
## [param view] is the camera's basis (side view by default).
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1, view: Basis = Basis()) -> Image:
	var s: SFIceSettings = settings
	_w = maxi(image_size.x, 1)
	_h = maxi(image_size.y, 1)
	_px = maxf(pixel_size, 1e-5) / maxf(s.world_scale, 1e-3)  # design metres per pixel
	_origin = origin
	_facing = -1.0 if facing < 0 else 1.0
	_view = view.orthonormalized()
	var l: Vector3 = s.light_direction if s.light_direction != Vector3.ZERO else Vector3.UP
	_light = (_view.x * l.x + _view.y * l.y + _view.z * l.z).normalized()
	_buf = PackedByteArray()
	_buf.resize(_w * _h * 4)
	if _fast == null:
		_depth = PackedFloat32Array()
		_depth.resize(_w * _h)
		_depth.fill(-INF)
		_solid = PackedByteArray()
		_solid.resize(_w * _h)
	_pal.clear()
	for c in s.get_colours():
		_pal.append(PackedByteArray([c.r8, c.g8, c.b8, 255]))
	if tick >= 0 and tick < int(_plan[&"total"]) - 1 and _fast != null:
		_render_fast()
	elif tick >= 0 and tick < int(_plan[&"total"]) - 1:
		_draw_scene()
		_draw_parts()
		_draw_mist()
		if s.outline:
			_draw_outline()
	return Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _buf)


func _draw_scene() -> void:
	var total: int = _plan[&"total"]
	for dc in _decals:
		var t: float = clampf(float(tick - int(dc[&"start"])) / 6.0, 0.0, 1.0)
		if t <= 0.0 or tick >= total - 6:
			continue
		var grow2: float = clampf(float(tick - int(dc[&"start"]) - 6) / 60.0, 0.0, 1.0)
		var pos: Vector3 = dc[&"pos"]
		var xf := Transform3D(Basis.from_scale(Vector3.ONE * (0.3 + 0.7 * t + 0.25 * grow2)), pos)
		_draw_body(dc[&"body"], xf, float(dc[&"bias"]), true, _ground_fade(pos.x))
	for c in _clusters:
		if c[&"rub_shown"] and not (c[&"rubble"] as Dictionary).is_empty():
			_draw_body(c[&"rubble"], c[&"xf"], 0.0, false, float(c[&"fade"]))
		if c.has(&"asm") and c.get(&"charging", false):
			for p: Dictionary in c[&"asm"]:
				if p[&"shown"]:
					_draw_body(p[&"body"], p[&"xf"], 0.0, false, 1.0)
			if float(c[&"core_scale"]) > 0.0:
				var cx: Transform3D = c[&"charge_xf"]
				_draw_body(c[&"body"], Transform3D(cx.basis * Basis.from_scale(Vector3.ONE * float(c[&"core_scale"])), cx.origin), _CORE_BIAS, false, 1.0)
			continue
		if c[&"shown"]:
			_draw_body(c[&"body"], c[&"xf"], 0.0, false, 1.0)
	for p in _pieces:
		if int(p[&"state"]) == 2 or tick >= total - 6:
			continue
		_draw_body(p[&"body"], Transform3D(p[&"basis"], p[&"pos"]), 0.0, false, float(p[&"fade"]))
	for ch in _chips:
		var dt: float = float(tick - int(ch[&"start"])) / 60.0
		if dt < 0.0 or tick >= int(ch[&"start"]) + 70:
			continue
		var p0: Vector3 = ch[&"pos"]
		var v0: Vector3 = ch[&"vel"]
		var p: Vector3 = p0 + v0 * dt + Vector3(0, -12.0, 0) * dt * dt * 0.5
		var spin := Vector3(dt * 9.0, dt * 6.0, 0)
		if p.y < 0.02:
			var land: float = (v0.y + sqrt(v0.y * v0.y + 24.0 * p0.y)) / 12.0
			p = p0 + v0 * land + Vector3(0, -6.0, 0) * land * land
			p += Vector3(v0.x, 0, v0.z) * minf(dt - land, 0.15) * 0.3
			p.y = 0.02
			spin = Vector3(land * 9.0, land * 6.0, 0)
		_draw_body(_chip_body, Transform3D(Basis.from_euler(spin) * Basis.from_scale(Vector3.ONE * float(ch[&"scale"])), p), 0.0, false, 1.0)


## Rasterises a body moved by [param xf]: every pixel gets one of six bands from the light fixed to
## the camera, a glint band where the face mirrors the light, and white on fresh fracture faces.
func _draw_body(b: Dictionary, xf: Transform3D, bias: float, ground: bool, fade: float) -> void:
	if fade <= 0.0:
		return
	var tris: PackedVector3Array = b[&"tris"]
	var normals: PackedVector3Array = b[&"normals"]
	var inner: PackedByteArray = b[&"inner"]
	if _fast != null:
		_shapes.append_array([tris, normals, inner])
		_shape_rows.append_array(_numbers_of(xf))
		_shape_rows.append_array(PackedFloat64Array([bias, float(ground), fade, normals.size()]))
		return
	var nb: Basis = xf.basis.inverse().transposed()
	var vz: Vector3 = _view.z
	var half: Vector3 = (_light + vz).normalized()
	for i in normals.size():
		var n: Vector3 = (nb * normals[i]).normalized()
		if n.dot(vz) < 0.0:
			if not ground:
				continue  # convex bodies: a face turned away is hidden by the near side
			n = -n
		var a: Vector3 = xf * tris[i * 3]
		var bb: Vector3 = xf * tris[i * 3 + 1]
		var c: Vector3 = xf * tris[i * 3 + 2]
		var diff: float = clampf(n.dot(_light), 0.0, 1.0)
		var fres: float = pow(1.0 - clampf(n.dot(vz), 0.0, 1.0), 3.0)
		var spec: float = pow(clampf(n.dot(half), 0.0, 1.0), 70.0)
		var face: float = 0.04 + 0.85 * diff + 0.28 * fres
		_fill(a, bb, c, face, bias, ground, fade, spec > 0.55, inner[i] != 0)


func _project(p: Vector3) -> Vector3:
	return Vector3(_origin.x + _view.x.dot(p) * _facing / _px, _origin.y - _view.y.dot(p) / _px, _view.z.dot(p))


func _fill(wa: Vector3, wb: Vector3, wc: Vector3, face: float, bias: float, ground: bool, fade: float, glint: bool, fracture_face: bool) -> void:
	var p0: Vector3 = _project(wa)
	var p1: Vector3 = _project(wb)
	var p2: Vector3 = _project(wc)
	var x0: int = maxi(floori(minf(p0.x, minf(p1.x, p2.x))), 0)
	var x1: int = mini(ceili(maxf(p0.x, maxf(p1.x, p2.x))), _w - 1)
	var y0: int = maxi(floori(minf(p0.y, minf(p1.y, p2.y))), 0)
	var y1: int = mini(ceili(maxf(p0.y, maxf(p1.y, p2.y))), _h - 1)
	if x0 > x1 or y0 > y1:
		return
	var area: float = (p1.x - p0.x) * (p2.y - p0.y) - (p2.x - p0.x) * (p1.y - p0.y)
	if absf(area) < 1e-6:
		return
	var inv: float = 1.0 / area
	# Barycentric weights step by a constant per pixel (edge functions).
	var dw0x: float = -(p2.y - p1.y) * inv
	var dw1x: float = -(p0.y - p2.y) * inv
	var flat_band: int = -1
	if not ground and glint:
		flat_band = 6
	for y in range(y0, y1 + 1):
		var py: float = y + 0.5
		var px0: float = x0 + 0.5
		var w0: float = ((p1.x - px0) * (p2.y - py) - (p2.x - px0) * (p1.y - py)) * inv
		var w1: float = ((p2.x - px0) * (p0.y - py) - (p0.x - px0) * (p2.y - py)) * inv
		var row: int = y * _w
		# Only the span of this row inside all three edges.
		var lo: float = 0.0
		var hi: float = float(x1 - x0)
		var w2s: float = 1.0 - w0 - w1
		var dw2x: float = -dw0x - dw1x
		for e: Vector2 in [Vector2(w0, dw0x), Vector2(w1, dw1x), Vector2(w2s, dw2x)]:
			if absf(e.y) < 1e-9:
				if e.x < -1e-6:
					hi = -1.0
			elif e.y > 0.0:
				lo = maxf(lo, ceilf(-e.x / e.y - 1e-4))
			else:
				hi = minf(hi, floorf(-e.x / e.y + 1e-4))
		if hi < lo:
			continue
		var xs: int = x0 + int(lo)
		var xe: int = x0 + int(hi)
		w0 += dw0x * lo
		w1 += dw1x * lo
		for x in range(xs, xe + 1):
			var w2: float = 1.0 - w0 - w1
			if w0 >= -1e-5 and w1 >= -1e-5 and w2 >= -1e-5:
				var i: int = row + x
				var z: float = w0 * p0.z + w1 * p1.z + w2 * p2.z
				if z > _depth[i]:
					var wx: float = wa.x * w0 + wb.x * w1 + wc.x * w2
					var wy: float = wa.y * w0 + wb.y * w1 + wc.y * w2
					var wz: float = wa.z * w0 + wb.z * w1 + wc.z * w2
					var ok: bool = true
					if fade < 1.0 and _noise(wx * 6.0 + wy * 3.0, wz * 6.0 + wy * 3.0) > fade:
						ok = false
					var band: int = flat_band
					if ok and band < 0:
						if ground:
							band = clampi(floori((0.66 + 0.25 * _noise(wx * 5.0, wz * 5.0) + bias) * 6.0), 0, 5)
						elif wy < -0.01:
							ok = false  # nothing shows below the ground
						else:
							var sh: float = face * (0.6 + 0.4 * smoothstep(0.0, 0.8, wy))
							sh += 0.18 * smoothstep(0.74, 0.92, _noise(wx * 9.0 + wz * 7.0, wy * 1.5))
							if wy < 0.12:
								sh += 0.5 * (1.0 - smoothstep(0.0, 0.12, wy))
							band = clampi(floori((sh + bias) * 6.0), 0, 5)
					elif ok and not ground and wy < -0.01:
						ok = false
					if ok:
						if fracture_face and band < 5:
							band = 5
						_depth[i] = z
						_solid[i] = 1
						var col: PackedByteArray = _pal[band]
						var o: int = i * 4
						_buf[o] = col[0]
						_buf[o + 1] = col[1]
						_buf[o + 2] = col[2]
						_buf[o + 3] = 255
			w0 += dw0x
			w1 += dw1x


## Smooth value noise from a periodic lattice table (no per-pixel trigonometry).
static var _lattice := PackedFloat32Array()


static func _noise(x: float, y: float) -> float:
	if _lattice.is_empty():
		_lattice.resize(256 * 256)
		for k in 256 * 256:
			_lattice[k] = _hash(float(k % 256), float(k / 256))
	var ix: int = floori(x)
	var iy: int = floori(y)
	var fx: float = x - ix
	var fy: float = y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var x0: int = ix & 255
	var x1: int = (ix + 1) & 255
	var r0: int = (iy & 255) * 256
	var r1: int = ((iy + 1) & 255) * 256
	var a: float = _lattice[r0 + x0] + (_lattice[r0 + x1] - _lattice[r0 + x0]) * fx
	var b: float = _lattice[r1 + x0] + (_lattice[r1 + x1] - _lattice[r1 + x0]) * fx
	return a + (b - a) * fy


static func _hash(x: float, y: float) -> float:
	var h: float = sin(x * 127.1 + y * 311.7) * 43758.5453
	return h - floorf(h)


## Shards, powder and glints as camera-facing squares in flat colours, hidden behind the ice.
func _draw_parts() -> void:
	var idx: int = 0
	for q in _parts:
		var age: int = tick - int(q[&"born"])
		var life: int = q[&"life"]
		if age < 0 or age > life:
			continue
		idx += 1
		var kind: int = q[&"kind"]
		if kind == _GLINT and (age / 2) % 2 == 1:
			continue
		if kind == _POWDER and float(age) > float(life) * 0.6 and (age + idx) % 3 == 0:
			continue
		var band: int = 6
		if kind == _SHARD:
			band = 3 if int(q[&"tone"]) == 1 else 1
		elif kind == _POWDER:
			band = 5
		var sp: Vector3 = _project(q[&"p"])
		var n: int = maxi(1, roundi(float(q[&"size"]) / _px))
		var cx: int = floori(sp.x - (n - 1) * 0.5)
		var cy: int = floori(sp.y - (n - 1) * 0.5)
		var col: PackedByteArray = _pal[band]
		for yy in range(cy, cy + n):
			if yy < 0 or yy >= _h:
				continue
			for xx in range(cx, cx + n):
				if xx < 0 or xx >= _w:
					continue
				var i: int = yy * _w + xx
				if sp.z < _depth[i]:
					continue
				var o: int = i * 4
				_buf[o] = col[0]
				_buf[o + 1] = col[1]
				_buf[o + 2] = col[2]
				_buf[o + 3] = 255


## Cold mist: ragged camera-facing puffs in two flat tones (no dither), hidden behind the ice.
## Overlaps thicken it in steps.
func _draw_mist() -> void:
	if _puffs.is_empty():
		return
	var thin_n := PackedByteArray()
	thin_n.resize(_w * _h)
	var core_n := PackedByteArray()
	core_n.resize(_w * _h)
	var any := false
	for m in _puffs:
		var age: int = tick - int(m[&"born"])
		var life_t: int = m[&"life"]
		if age < 0 or age > life_t:
			continue
		var life: float = float(age) / float(life_t)
		var grow: float = 0.5 + 0.8 * minf(life * 3.0, 1.0)
		var fl: float = m[&"flat"]
		var size: float = m[&"size"]
		var centre: Vector3 = (m[&"p"] as Vector3) + (Vector3(0, fl * size * grow * 0.4, 0) if fl < 0.5 else Vector3.ZERO)
		var sp: Vector3 = _project(centre)
		var hw: float = size * grow * 0.5 / _px
		var hh: float = fl * size * grow * 0.5 / _px
		if hw < 0.5 or hh < 0.5:
			continue
		var seed: Vector2 = (m[&"seed"] as Vector2) * 50.0
		var edge: float = 1.0 - clampf(maxf(0.0, life - 0.2) * 1.25, 0.0, 1.0) * 0.8
		var x0: int = maxi(floori(sp.x - hw), 0)
		var x1: int = mini(ceili(sp.x + hw), _w - 1)
		var y0: int = maxi(floori(sp.y - hh), 0)
		var y1: int = mini(ceili(sp.y + hh), _h - 1)
		for y in range(y0, y1 + 1):
			var v: float = ((y + 0.5) - (sp.y - hh)) / (2.0 * hh)
			for x in range(x0, x1 + 1):
				var u: float = ((x + 0.5) - (sp.x - hw)) / (2.0 * hw)
				var pu: float = u * 2.0 - 1.0
				var pv: float = v * 2.0 - 1.0
				var dd: float = sqrt(pu * pu + pv * pv)
				if dd > edge:
					continue  # the noise only pulls the edge in
				var i: int = y * _w + x
				if sp.z < _depth[i]:
					continue
				var r: float = dd
				if dd + 0.45 >= edge * 0.55:
					var nz: float = _noise(u * 5.0 + seed.x, v * 5.0 + seed.y) * 0.5 + _noise(u * 11.0 + seed.x * 1.7, v * 11.0 + seed.y * 1.7) * 0.25
					r = dd + nz * 0.6
				if r > edge:
					continue
				any = true
				if r < edge * 0.55:
					core_n[i] = mini(core_n[i] + 1, 255)
				else:
					thin_n[i] = mini(thin_n[i] + 1, 255)
	if not any:
		return
	var thin_c: Color = _colour(5)
	var thick_c: Color = thin_c.lerp(_colour(6), 0.6)
	for i in _w * _h:
		var cores: int = core_n[i]
		var thins: int = thin_n[i]
		if cores == 0 and thins == 0:
			continue
		var col: Color = thick_c if cores > 0 else thin_c
		var a: float = 0.42
		if cores >= 2 or (cores >= 1 and thins >= 2):
			a = 0.8
		elif cores >= 1 or thins >= 2:
			a = 0.6
		var o: int = i * 4
		var da: float = _buf[o + 3] / 255.0
		var out_a: float = a + da * (1.0 - a)
		for k in 3:
			var dc: float = _buf[o + k] / 255.0
			var mc: float = col[k]
			_buf[o + k] = clampi(roundi((mc * a + dc * da * (1.0 - a)) / maxf(out_a, 1e-4) * 255.0), 0, 255)
		_buf[o + 3] = clampi(roundi(out_a * 255.0), 0, 255)


func _colour(band: int) -> Color:
	var c: PackedByteArray = _pal[band]
	return Color8(c[0], c[1], c[2])


## A one-pixel outline in the darkest colour round solid areas big enough to be ice, not dust.
func _draw_outline() -> void:
	var label := PackedInt32Array()
	label.resize(_w * _h)
	var big := PackedByteArray()
	big.resize(_w * _h)
	var next: int = 0
	var stack := PackedInt32Array()
	for start in _w * _h:
		if _solid[start] == 0 or label[start] != 0:
			continue
		next += 1
		var members := PackedInt32Array()
		stack.clear()
		stack.append(start)
		label[start] = next
		while not stack.is_empty():
			var i: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			members.append(i)
			var x: int = i % _w
			var y: int = i / _w
			for nb: int in [i - 1 if x > 0 else -1, i + 1 if x < _w - 1 else -1, i - _w if y > 0 else -1, i + _w if y < _h - 1 else -1]:
				if nb >= 0 and _solid[nb] != 0 and label[nb] == 0:
					label[nb] = next
					stack.append(nb)
		if members.size() > _OUTLINE_MIN_PIXELS:
			for i in members:
				big[i] = 1
	var dark: PackedByteArray = _pal[0]
	var edge := PackedInt32Array()
	for i in _w * _h:
		if _buf[i * 4 + 3] > 128:
			continue
		var x: int = i % _w
		var y: int = i / _w
		if (x > 0 and big[i - 1] != 0) or (x < _w - 1 and big[i + 1] != 0) or (y > 0 and big[i - _w] != 0) or (y < _h - 1 and big[i + _w] != 0):
			edge.append(i)
	for i in edge:
		var o: int = i * 4
		_buf[o] = dark[0]
		_buf[o + 1] = dark[1]
		_buf[o + 2] = dark[2]
		_buf[o + 3] = 255
