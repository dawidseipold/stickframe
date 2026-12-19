@tool
class_name SFFireSim
extends RefCounted
## Fire on one held weapon (docs/FX.md §3): flames are born on the blade, keep a little of its
## speed, rise while hot, swirl and cool. A swing lays a thick band along the tip's path that then
## breaks into embers; a blade at rest only licks. Simulated in world space at one step per tick
## with seeded randomness, so the same records always give the same fire. [method splat] turns the
## flames into a heat image on the art grid; the composite turns heat into pixel fire.

## Flames: place and speed (world, m and m/tick), heat (0-1) and heat lost per tick.
var positions := PackedVector3Array()
var velocities := PackedVector3Array()
var heats := PackedFloat32Array()
var cooling := PackedFloat32Array()
## Each flame's smear along the swing it was born in (world, m), shrinking as it slows.
var streaks := PackedVector3Array()

var _tick: int = -1
var _idle_carry: float = 0.0
var _swept_to: int = -1


## Drops every flame (a jump in time).
func reset() -> void:
	positions.clear()
	velocities.clear()
	heats.clear()
	cooling.clear()
	streaks.clear()
	_tick = -1
	_idle_carry = 0.0
	_swept_to = -1


func get_flame_count() -> int:
	return heats.size()


## Advances the fire to [param tick] for item [param item] of [param history]. [param blade] is
## [edge start, edge tip, back start, back tip] in the item frame (the back pair may repeat the
## edge). [param pixel_size] = metres per art pixel. Ticks must come one by one; anything else
## restarts the fire.
func step(tick: int, history: SFMotionHistory, item: StringName, blade: PackedVector3Array, s: SFFireSettings, pixel_size: float) -> void:
	if tick != _tick + 1:
		reset()
	_tick = tick
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, tick, String(item)])
	var samples: Array[Dictionary] = history.get_samples()
	var now: Dictionary = samples[-1] if not samples.is_empty() else {}
	var items: Dictionary = now.get(&"items", {})
	if s.enabled and items.has(item):
		_emit_idle(items[item], blade, s, rng)
		if int(now[&"tick"]) == tick and int(now[&"tick"]) != _swept_to and samples.size() >= 2:
			_swept_to = tick
			_emit_swing(history, item, blade, s, pixel_size, rng)
	_advance(tick, s)


## Heat on a grid of [param size] cells, [param cells_per_pixel] per art pixel, seen through
## [param camera] (whose viewport is [param viewport_size] px). Row-major, 0-1.
func splat(into: PackedFloat32Array, size: Vector2i, camera: Camera3D, viewport_size: Vector2, cells_per_pixel: int, s: SFFireSettings, pixel_size: float) -> void:
	var to_cell: Vector2 = Vector2(size) / viewport_size
	var radius_cells: float = s.flame_size / maxf(pixel_size, 1e-6) * float(cells_per_pixel)
	for i in heats.size():
		var h: float = heats[i]
		if h <= 0.0:
			continue
		var c: Vector2 = camera.unproject_position(positions[i]) * to_cell
		# Each flame is drawn stretched along its own motion, so a swept band reads as streaks.
		var tail: Vector2 = camera.unproject_position(positions[i] - velocities[i] * s.stretch - streaks[i]) * to_cell - c
		var run: float = tail.length()
		var dir: Vector2 = tail / tail.length() if tail.length() > 0.001 else Vector2.RIGHT
		var r: float = radius_cells * (0.55 + 0.45 * minf(h, 1.0))
		var major: float = r + run
		var x0: int = maxi(int(floor(c.x - major)), 0)
		var x1: int = mini(int(ceil(c.x + major)), size.x - 1)
		var y0: int = maxi(int(floor(c.y - major)), 0)
		var y1: int = mini(int(ceil(c.y + major)), size.y - 1)
		for y in range(y0, y1 + 1):
			var dy: float = float(y) + 0.5 - c.y
			for x in range(x0, x1 + 1):
				var dx: float = float(x) + 0.5 - c.x
				# Along the tail (behind the flame) the shape reaches r + run; elsewhere r.
				var along: float = dx * dir.x + dy * dir.y
				var across: float = -dx * dir.y + dy * dir.x
				var reach: float = r + (run if along > 0.0 else 0.0)
				var d2: float = (along * along) / (reach * reach) + (across * across) / (r * r)
				if d2 >= 1.0:
					continue
				var k: int = y * size.x + x
				into[k] = minf(into[k] + h * (1.0 - d2), 3.0)


# --- Inside ---------------------------------------------------------------------------------------

func _emit_idle(x: Transform3D, blade: PackedVector3Array, s: SFFireSettings, rng: RandomNumberGenerator) -> void:
	_idle_carry += s.idle_rate
	while _idle_carry >= 1.0:
		_idle_carry -= 1.0
		# Licks from all along the blade, a little more towards the tip.
		var along: float = 1.0 - pow(rng.randf(), 1.4)
		var p: Vector3 = x * _blade_point(blade, along, rng.randf())
		var v := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.0, 1.0), 0.0) * s.spread
		_add(p, v, rng.randf_range(0.45, 0.75), s, rng)


func _emit_swing(history: SFMotionHistory, item: StringName, blade: PackedVector3Array, s: SFFireSettings, pixel_size: float, rng: RandomNumberGenerator) -> void:
	var samples: Array[Dictionary] = history.get_samples()
	var a: Dictionary = samples[-2]
	var b: Dictionary = samples[-1]
	var ia: Dictionary = a[&"items"]
	var ib: Dictionary = b[&"items"]
	if not ia.has(item) or not ib.has(item):
		return
	var ta: float = float(int(a[&"tick"]))
	var tb: float = float(int(b[&"tick"]))
	var steps: int = 12
	var tip: Vector3 = blade[1]
	# The swing is measured against the hips (travel alone is no swing); flames are laid in world.
	var anchor_a: Vector3 = SFWeaponTrail.anchor_of(a)
	var anchor_b: Vector3 = SFWeaponTrail.anchor_of(b)
	var xa: Transform3D = ia[item]
	var xb: Transform3D = ib[item]
	var qa: Quaternion = xa.basis.get_rotation_quaternion()
	var qb: Quaternion = xb.basis.get_rotation_quaternion()
	var scale: Vector3 = xa.basis.get_scale()
	var prev_world := Transform3D()
	var prev_rel := Vector3.ZERO
	for j in steps + 1:
		var u: float = float(j) / float(steps)
		var basis := Basis(qa.slerp(qb, u)).scaled(scale)
		var anchor: Vector3 = anchor_a.lerp(anchor_b, u)
		var rel_origin: Vector3 = (xa.origin - anchor_a).lerp(xb.origin - anchor_b, u)
		var world := Transform3D(basis, rel_origin + anchor)
		var rel_tip: Vector3 = Transform3D(basis, rel_origin) * tip
		if j > 0:
			var dt: float = maxf((tb - ta) / float(steps), 0.001)
			var speed: float = rel_tip.distance_to(prev_rel) / dt / maxf(pixel_size, 1e-6)
			var strength: float = clampf((speed - s.swing_threshold) / maxf(s.swing_full_speed - s.swing_threshold, 0.001), 0.0, 1.0)
			if strength > 0.0:
				var count: float = s.swing_density * rel_tip.distance_to(prev_rel) / maxf(pixel_size, 1e-6) * strength
				var n: int = int(count) + (1 if rng.randf() < fmod(count, 1.0) else 0)
				var age: float = (tb - lerpf(ta, tb, u))
				for k in n:
					var w: float = rng.randf()
					var at: Transform3D = prev_world.interpolate_with(world, w)
					# Mostly from the tip: the band is widest there and thins towards the hilt.
					var along: float = 1.0 - s.swing_reach * lerpf(0.4, 1.0, strength) * pow(rng.randf(), s.tip_bias)
					var local: Vector3 = _blade_point(blade, along, rng.randf())
					var p: Vector3 = at * local
					var v: Vector3 = (world * local - prev_world * local) / dt * s.inherit
					v += Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), 0.0) * s.spread
					var sweep: Vector3 = (world * local - prev_world * local) / dt * s.streak_ticks
					var i: int = _add(p, v, rng.randf_range(0.8, 1.0) * lerpf(0.75, 1.0, strength), s, rng, sweep)
					# Like the smear: flames from near the hilt burn out soon, the tip's last longest.
					if i >= 0:
						cooling[i] *= lerpf(s.hilt_cooling, 1.0, along)
					# Flames laid earlier in the in-between have already burnt a little.
					if i >= 0:
						heats[i] = maxf(heats[i] - cooling[i] * age, 0.0)
		prev_world = world
		prev_rel = rel_tip


func _blade_point(blade: PackedVector3Array, along: float, across: float) -> Vector3:
	var edge: Vector3 = blade[0].lerp(blade[1], along)
	var back: Vector3 = blade[2].lerp(blade[3], along) if blade.size() >= 4 else edge
	return edge.lerp(back, across)


func _add(p: Vector3, v: Vector3, heat: float, s: SFFireSettings, rng: RandomNumberGenerator, streak: Vector3 = Vector3.ZERO) -> int:
	if heats.size() >= s.max_flames:
		# The oldest flame goes first.
		positions.remove_at(0)
		velocities.remove_at(0)
		heats.remove_at(0)
		cooling.remove_at(0)
		streaks.remove_at(0)
	positions.append(p)
	streaks.append(streak)
	velocities.append(v)
	heats.append(heat)
	cooling.append(s.cooling * (1.0 + s.cooling_jitter * rng.randf_range(-1.0, 1.0)))
	return heats.size() - 1


func _advance(tick: int, s: SFFireSettings) -> void:
	var t: float = float(tick)
	var k: float = s.swirl_scale
	var alive: int = 0
	for i in heats.size():
		var p: Vector3 = positions[i]
		var v: Vector3 = velocities[i]
		var h: float = heats[i]
		# A divergence-free swirl from a moving stream function, so flames curl instead of
		# spreading evenly.
		var ax: float = k * p.x + 0.13 * t
		var ay: float = k * 1.3 * p.y - 0.09 * t
		var bx: float = 2.1 * k * p.x - 0.07 * t + 1.7
		var by: float = 1.7 * k * p.y + 0.11 * t + 0.4
		var dpsi_dx: float = k * cos(ax) * cos(ay) + 0.5 * 2.1 * k * cos(bx) * sin(by)
		var dpsi_dy: float = -1.3 * k * sin(ax) * sin(ay) + 0.5 * 1.7 * k * sin(bx) * cos(by)
		var swirl := Vector3(dpsi_dy, -dpsi_dx, 0.0) / maxf(k, 0.001)
		v += Vector3.UP * s.buoyancy * h + swirl * s.turbulence
		v *= 1.0 - s.drag
		p += v
		h -= cooling[i]
		if h > 0.0:
			positions[alive] = p
			velocities[alive] = v
			heats[alive] = h
			cooling[alive] = cooling[i]
			streaks[alive] = streaks[i] * s.streak_decay
			alive += 1
	positions.resize(alive)
	velocities.resize(alive)
	heats.resize(alive)
	cooling.resize(alive)
	streaks.resize(alive)


## Softens a heat grid in place with [param passes] 3×3 box passes, so flames melt into tongues
## and bands instead of reading as single dots.
static func soften(heat: PackedFloat32Array, size: Vector2i, passes: int) -> void:
	var tmp := PackedFloat32Array()
	tmp.resize(heat.size())
	for _p in passes:
		for y in size.y:
			var row: int = y * size.x
			for x in size.x:
				var sum: float = heat[row + x] * 2.0
				var n: float = 2.0
				if x > 0:
					sum += heat[row + x - 1]
					n += 1.0
				if x < size.x - 1:
					sum += heat[row + x + 1]
					n += 1.0
				tmp[row + x] = sum / n
		for y in size.y:
			for x in size.x:
				var k: int = y * size.x + x
				var sum: float = tmp[k] * 2.0
				var n: float = 2.0
				if y > 0:
					sum += tmp[k - size.x]
					n += 1.0
				if y < size.y - 1:
					sum += tmp[k + size.x]
					n += 1.0
				heat[k] = sum / n

