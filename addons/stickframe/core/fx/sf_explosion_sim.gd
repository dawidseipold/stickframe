@tool
class_name SFExplosionSim
extends RefCounted
## A simulated explosion (docs/FX.md §4, issue #34), runtime-safe and deterministic: masses of
## fire and smoke as particles in the picture plane (metres, x forward, y up, the source at 0, 0 on
## the ground), stepped once per tick with seeded randomness, then shaded into flat colour bands at
## art resolution ([method render]). Every tick changes the shapes; nothing is a scaled preset.

## Per mass: place and speed (m, m/tick), radius (m), heat (fire 0-1.5; at or below
## [member SFExplosionSettings.smoke_at] it is smoke), cooling per tick, smoke age (ticks), kind
## (0 mass, 1 tongue).
var positions := PackedVector2Array()
var velocities := PackedVector2Array()
var radii := PackedFloat32Array()
var heats := PackedFloat32Array()
var cooling := PackedFloat32Array()
var smoke_ages := PackedInt32Array()
var kinds := PackedInt32Array()

var settings: SFExplosionSettings
var tick: int = -1


func _init(s: SFExplosionSettings = null) -> void:
	settings = s if s != null else SFExplosionSettings.new()


## Starts again from nothing.
func reset() -> void:
	positions.clear()
	velocities.clear()
	radii.clear()
	heats.clear()
	cooling.clear()
	smoke_ages.clear()
	kinds.clear()
	tick = -1


## Runs the simulation up to [param to_tick] (from the start when time goes back).
func run_to(to_tick: int) -> void:
	if to_tick < tick:
		reset()
	while tick < to_tick:
		step()


## One tick.
func step() -> void:
	tick += 1
	var s: SFExplosionSettings = settings
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, tick, "explosion"])
	if tick < s.burst_ticks:
		var per_tick: int = ceili(float(s.puffs) / s.burst_ticks)
		for i in per_tick:
			if positions.size() >= s.puffs + s.tongues:
				break
			var a: float = lerpf(rng.randf_range(0.0, PI), PI / 2.0, s.up_bias * rng.randf())
			var v: Vector2 = Vector2(cos(a), sin(a)) * s.speed * (1.0 + rng.randf_range(-s.speed_jitter, s.speed_jitter)) * (1.0 - 0.5 * float(tick) / s.burst_ticks)
			_add(Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(0.0, 0.1)), v, s.radius * rng.randf_range(0.6, 1.4), rng.randf_range(0.8, 1.5), 0, rng)
		if tick == 1:
			for i in s.tongues:
				var a: float = PI / 2.0 + rng.randf_range(-1.1, 1.1)
				_add(Vector2(rng.randf_range(-0.3, 0.3), 0.05), Vector2(cos(a), sin(a)) * s.tongue_speed * rng.randf_range(0.7, 1.3), s.tongue_radius, 1.5, 1, rng)
	for i in positions.size():
		_advance(i, rng)


## The ground wave's half-width in metres now (0 when over).
func get_wave_reach() -> float:
	var s: SFExplosionSettings = settings
	if not s.wave_enabled or tick < 0 or tick >= s.wave_ticks:
		return 0.0
	return s.wave_speed * float(tick + 1)


## Whether anything is left to draw.
func is_alive() -> bool:
	if tick < settings.burst_ticks or get_wave_reach() > 0.0:
		return true
	for i in heats.size():
		if heats[i] > settings.smoke_at or smoke_ages[i] < settings.smoke_life:
			return true
	return false


## The explosion now as an image of [param size] art pixels, [param pixel_size] metres per pixel,
## the source at [param origin] (pixels). [param facing] -1 turns it round (forward = left).
## The picture changes every [member SFExplosionSettings.step_ticks] ticks (on twos).
func render(size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var s: SFExplosionSettings = settings
	var shown: int = tick - posmod(tick, maxi(s.step_ticks, 1))
	if shown != tick:
		var copy := SFExplosionSim.new(s)
		copy.run_to(shown)
		return copy.render(size, pixel_size, origin, facing)
	var fire := PackedFloat32Array()
	var smoke := PackedFloat32Array()
	fire.resize(size.x * size.y)
	smoke.resize(size.x * size.y)
	var to_px: float = 1.0 / maxf(pixel_size, 1e-6)
	for i in positions.size():
		var c := Vector2(origin.x + positions[i].x * to_px * facing, origin.y - positions[i].y * to_px)
		var r: float = radii[i] * to_px
		var h: float = heats[i]
		if h > s.smoke_at:
			_splat(fire, size, c, r * (0.6 + 0.4 * minf(h, 1.0)), h, i, true)
			_splat(smoke, size, c, r, 0.8, i)
		else:
			var life: float = 1.0 - float(smoke_ages[i]) / float(maxi(s.smoke_life, 1))
			if life > 0.0:
				_splat(smoke, size, c, r * (0.55 + 0.45 * life), 1.2 * life, i)
	for y in size.y:
		for x in size.x:
			var k: int = y * size.x + x
			var h: float = fire[k]
			var colour := Color(0, 0, 0, 0)
			if h >= s.heat_stops[0]:
				for j in range(mini(s.heat_stops.size(), s.colours.size()) - 1, -1, -1):
					if h >= s.heat_stops[j]:
						colour = s.colours[j]
						break
			elif smoke[k] >= s.smoke_threshold:
				colour = s.smoke_colour if smoke[k] >= s.rim_threshold else s.smoke_rim
			if colour.a > 0.0:
				image.set_pixel(x, y, colour)
	var reach: float = get_wave_reach() * to_px
	if reach > 0.0:
		var y0: int = roundi(origin.y)
		var thick: int = 2 if tick < settings.wave_ticks / 2 else 1
		for x in range(maxi(roundi(origin.x - reach), 0), mini(roundi(origin.x + reach) + 1, size.x)):
			var edge: bool = absf(float(x) - origin.x) > reach * 0.55
			if edge:
				for t in thick:
					if y0 - t >= 0 and y0 - t < size.y:
						image.set_pixel(x, y0 - t, s.colours[mini(2, s.colours.size() - 1)])
	return image


## The smallest rectangle (pixels) that holds the whole explosion over its life, for a bake canvas
## that clips nothing (docs/FX.md §4).
static func get_bounds(s: SFExplosionSettings, pixel_size: float) -> Rect2:
	var sim := SFExplosionSim.new(s)
	var box := Rect2()
	var first := true
	var to_px: float = 1.0 / maxf(pixel_size, 1e-6)
	for t in s.length_ticks:
		sim.step()
		for i in sim.positions.size():
			var r: float = sim.radii[i] * 1.3
			var b := Rect2((sim.positions[i] - Vector2(r, r)) * to_px, Vector2(r, r) * 2.0 * to_px)
			box = b if first else box.merge(b)
			first = false
	var wave: float = s.wave_speed * s.wave_ticks * to_px if s.wave_enabled else 0.0
	box = box.merge(Rect2(-wave, 0, wave * 2.0, 1.0))
	return Rect2(box.position.x, -box.end.y, box.size.x, box.size.y)  # y down, like images


# --- Inside ---------------------------------------------------------------------------------------

func _add(p: Vector2, v: Vector2, r: float, h: float, kind: int, rng: RandomNumberGenerator) -> void:
	positions.append(p)
	velocities.append(v)
	radii.append(r)
	heats.append(h)
	cooling.append(settings.cooling * (1.0 + rng.randf_range(-settings.cooling_jitter, settings.cooling_jitter)) * (2.2 if kind == 1 else 1.0))
	smoke_ages.append(0)
	kinds.append(kind)


func _advance(i: int, rng: RandomNumberGenerator) -> void:
	var s: SFExplosionSettings = settings
	var p: Vector2 = positions[i]
	var v: Vector2 = velocities[i]
	var h: float = heats[i]
	var fire: bool = h > s.smoke_at
	# Swirl from a smooth seeded field so neighbouring masses turn together.
	var q: Vector2 = p / maxf(s.swirl_scale, 0.01)
	var turn: float = sin(q.x * 1.7 + q.y * 2.1 + float(s.rng_seed)) + sin(q.x * -2.6 + q.y * 1.3 + tick * 0.05 - float(s.rng_seed) * 0.7)
	var swirl: Vector2 = Vector2.from_angle(turn * PI)
	v += swirl * s.turbulence * (1.0 if fire else 0.5)
	if fire:
		v.y += s.buoyancy * minf(h, 1.0)
	else:
		v.y += s.smoke_rise
		v += s.smoke_drift * 0.05
	v *= 1.0 - s.drag
	p += v
	if p.y < 0.0:
		p.y = 0.0
		v.y = absf(v.y) * 0.3
		v.x *= 1.15  # masses hitting the ground spread out along it
	positions[i] = p
	velocities[i] = v
	if fire:
		heats[i] = h - cooling[i]
		radii[i] = minf(radii[i] + s.swell * (0.4 if kinds[i] == 1 else 1.0), s.max_radius)
	else:
		smoke_ages[i] += 1
		radii[i] = minf(radii[i] + s.swell * 0.35, s.max_radius * 1.4)


## A lumpy disc of strength [param amount] into a field (added up, or the highest with
## [param peak]): the edge wobbles with a seeded pattern per
## mass, so the masses read as puffs, not circles.
func _splat(field: PackedFloat32Array, size: Vector2i, c: Vector2, r: float, amount: float, index: int, peak: bool = false) -> void:
	if r < 0.5:
		return
	var x0: int = maxi(floori(c.x - r * 1.2), 0)
	var x1: int = mini(ceili(c.x + r * 1.2), size.x - 1)
	var y0: int = maxi(floori(c.y - r * 1.2), 0)
	var y1: int = mini(ceili(c.y + r * 1.2), size.y - 1)
	var phase: float = float(hash([settings.rng_seed, index]) % 1000) * 0.0063
	var lobes: float = 2.0 + float(index % 3)
	for y in range(y0, y1 + 1):
		var dy: float = float(y) + 0.5 - c.y
		for x in range(x0, x1 + 1):
			var dx: float = float(x) + 0.5 - c.x
			var ang: float = atan2(dy, dx)
			var edge: float = r * (1.0 + 0.09 * sin(ang * lobes + phase + tick * 0.07) + 0.05 * sin(ang * (lobes + 2.0) - phase))
			var d: float = sqrt(dx * dx + dy * dy) / edge
			if d >= 1.0:
				continue
			var k: int = y * size.x + x
			if peak:
				# Fire: each mass keeps its own hot core and cooler edge (readable masses).
				field[k] = maxf(field[k], amount * (1.0 - 0.75 * d * d))
			else:
				field[k] += amount * (1.0 - d * d)
