@tool
class_name SFWaterSim
extends RefCounted
## Water (docs/FX.md §4, issue #184): seeded 3D drops thrown as a stream, a geyser, a breaking
## wave, a splash or an orb, with gravity, air drag and a splash on the ground. [method render]
## joins the drops into one smooth body of water (a metaball surface at art resolution), shades it
## in flat bands from its normal, adds a highlight, white foam where the water is fast and a
## one-pixel outline. CPU only, runtime-safe and deterministic.
##
## Space: metres from the anchor, x forward (mirrored for a left-facing character by
## [method render]), y up, z towards the camera of a side view.

const _FIXED_DT: float = 1.0 / 60.0
## How far below a point-anchored effect the bounds reach (the ground is usually closer), metres.
const MAX_DROP_BELOW: float = 2.5
## How flat the middle of the water looks: bigger keeps the normals facing the camera longer.
const _NORMAL_DEPTH: float = 0.35
## Lambert limits between shade / body / light.
const _BAND_LIMITS: Vector2 = Vector2(0.25, 0.62)
## How fast the orb's water swirls while it holds, radians per tick.
const _ORB_SPIN: float = 0.12
## How much of the blurred field decides where the surface is (the rest is the raw drops).
const _SMOOTH_MIX: float = 0.7

var settings: SFWaterSettings
var tick: int = -1
## Height of the ground relative to the anchor, metres (water splashes there).
var ground: float = -100.0

var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _born := PackedInt32Array()
var _die := PackedInt32Array()
## ORB only: each drop's offset from the centre and its swirl axis while held.
var _orbit := PackedVector3Array()
var _axis := PackedVector3Array()


## [param ground_below] is how far the ground is under the anchor (0 for water that starts on it).
func _init(s: SFWaterSettings = null, ground_below: float = 100.0) -> void:
	settings = s if s != null else SFWaterSettings.new()
	ground = -absf(ground_below)
	reset()


## Starts again from nothing, fixed by the seed.
func reset() -> void:
	tick = -1
	var s: SFWaterSettings = settings
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "water"])
	_pos.clear()
	_vel.clear()
	_born.clear()
	_die.clear()
	_orbit.clear()
	_axis.clear()
	var aim := Basis(Vector3.BACK, -deg_to_rad(s.direction_degrees))
	var spread: float = deg_to_rad(s.spread_degrees)
	var hold_end: int = s.emit_ticks + s.orb_hold_ticks
	for k in s.count:
		var born: int = int(rng.randf() * s.emit_ticks)
		var life: int = maxi(2, int(s.life * (1.0 - s.life_spread * rng.randf())))
		var v: float = s.speed * (1.0 - s.speed_spread * rng.randf())
		var p := Vector3.ZERO
		var vel := Vector3.ZERO
		var orbit := Vector3.ZERO
		var axis := Vector3.UP
		match s.shape:
			SFWaterSettings.Shape.STREAM:
				p = Vector3(s.start_distance, 0.0, 0.0)
				vel = aim * _cone(rng, spread) * v
			SFWaterSettings.Shape.GEYSER:
				var a: float = rng.randf() * TAU
				var r: float = sqrt(rng.randf()) * s.drop_radius * 2.0
				p = Vector3(s.start_distance + cos(a) * r, ground, sin(a) * r)
				vel = _cone(rng, spread) * v
			SFWaterSettings.Shape.WAVE:
				var front: float = s.start_distance + s.wave_speed * born * _FIXED_DT
				var u: float = rng.randf()
				p = Vector3(front + rng.randf() * s.drop_radius * 2.0, ground, (rng.randf() - 0.5) * s.wave_depth)
				# Higher drops also run further forward, so the crest curls over the front.
				var up: float = sqrt(2.0 * s.gravity * s.wave_height) * sqrt(u)
				vel = Vector3(s.wave_speed * (0.6 + 0.8 * u), up, 0.0)
			SFWaterSettings.Shape.SPLASH:
				p = Vector3(s.start_distance, 0.0, 0.0)
				vel = aim * _cone(rng, PI) * v
			SFWaterSettings.Shape.ORB:
				p = Vector3(s.start_distance, 0.0, 0.0)
				orbit = _cone(rng, PI) * s.orb_radius * pow(rng.randf(), 1.0 / 3.0)
				axis = Vector3(rng.randf() - 0.5, 1.0, rng.randf() - 0.5).normalized()
				life += hold_end - born
		_pos.append(p)
		_vel.append(vel)
		_born.append(born)
		_die.append(born + life)
		_orbit.append(orbit)
		_axis.append(axis)


## Runs up to [param to_tick] (from the start when time goes back).
func run_to(to_tick: int) -> void:
	if to_tick < tick:
		reset()
	while tick < to_tick:
		step()


## One tick.
func step() -> void:
	tick += 1
	var s: SFWaterSettings = settings
	var g := Vector3(0.0, -s.gravity * _FIXED_DT, 0.0)
	var keep: float = 1.0 - s.drag
	var orb: bool = s.shape == SFWaterSettings.Shape.ORB
	var hold_end: int = s.emit_ticks + s.orb_hold_ticks
	var centre := Vector3(s.start_distance, 0.0, 0.0)
	for k in _pos.size():
		if tick < _born[k] or tick >= _die[k]:
			continue
		if orb and tick <= hold_end:
			# Swirling in the orb; at the end of the hold each drop leaves along its swirl and outwards.
			var grow: float = minf(1.0, float(tick - _born[k] + 1) / 6.0)
			var off: Vector3 = _orbit[k].rotated(_axis[k], _ORB_SPIN * tick) * grow
			var ahead: Vector3 = _orbit[k].rotated(_axis[k], _ORB_SPIN * (tick + 1)) * grow
			_pos[k] = centre + off
			if tick == hold_end:
				var out: Vector3 = off.normalized() if off.length() > 0.001 else Vector3.UP
				_vel[k] = (ahead - off) / _FIXED_DT + out * s.burst_speed
			continue
		if tick > _born[k]:
			_vel[k] = (_vel[k] + g) * keep
			_pos[k] += _vel[k] * _FIXED_DT
		if _pos[k].y < ground:
			_pos[k].y = ground
			_vel[k] = Vector3(_vel[k].x * s.ground_slide, absf(_vel[k].y) * s.bounce, _vel[k].z * s.ground_slide)


## No effect: water is not pushed by the character (same call as [SFExplosionSim]).
func set_body(_capsules: Array) -> void:
	pass


## Nothing to free (same call as [SFExplosionSim]).
func free_gpu() -> void:
	pass


## Whether any water is still there (or yet to come).
func is_alive() -> bool:
	for k in _pos.size():
		if tick < _die[k]:
			return true
	return false


## The water now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the anchor at [param origin] (pixels). [param facing] -1 turns it round; [param view]
## is the camera's basis (side view by default).
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1, view: Basis = Basis()) -> Image:
	var w: int = maxi(image_size.x, 1)
	var h: int = maxi(image_size.y, 1)
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var s: SFWaterSettings = settings
	var colours: PackedColorArray = s.get_colours()
	if colours.size() < 6 or tick < 0:
		return image
	var r: float = maxf(s.drop_radius / pixel_size, 1.0)
	var ri: int = ceili(r)
	var r2: float = r * r
	var density := PackedFloat32Array()
	density.resize(w * h)
	var speed := PackedFloat32Array()
	speed.resize(w * h)
	var lo := Vector2i(w, h)
	var hi := Vector2i(-1, -1)
	for k in _pos.size():
		if tick < _born[k] or tick >= _die[k]:
			continue
		var p: Vector3 = _pos[k]
		var c: Vector2 = origin + Vector2(view.x.dot(p) * facing, -view.y.dot(p)) / pixel_size
		var v: float = _vel[k].length()
		var x0: int = maxi(floori(c.x) - ri, 0)
		var x1: int = mini(floori(c.x) + ri, w - 1)
		var y0: int = maxi(floori(c.y) - ri, 0)
		var y1: int = mini(floori(c.y) + ri, h - 1)
		if x0 > x1 or y0 > y1:
			continue
		lo = Vector2i(mini(lo.x, x0), mini(lo.y, y0))
		hi = Vector2i(maxi(hi.x, x1), maxi(hi.y, y1))
		for y in range(y0, y1 + 1):
			var dy: float = y + 0.5 - c.y
			for x in range(x0, x1 + 1):
				var dx: float = x + 0.5 - c.x
				var d2: float = dx * dx + dy * dy
				if d2 >= r2:
					continue
				var f: float = 1.0 - d2 / r2
				f *= f
				density[y * w + x] += f
				speed[y * w + x] += f * v
	if hi.x < 0:
		return image
	# A blurred copy gives smooth normals and a calm outline; the raw field keeps lone drops visible.
	var blur_r: int = maxi(1, ri / 2)
	lo = Vector2i(maxi(lo.x - blur_r, 0), maxi(lo.y - blur_r, 0))
	hi = Vector2i(mini(hi.x + blur_r, w - 1), mini(hi.y + blur_r, h - 1))
	var smooth: PackedFloat32Array = _blur(density, w, lo, hi, blur_r)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var j: int = y * w + x
			density[j] = lerpf(density[j], smooth[j], _SMOOTH_MIX)
	var light := Vector3(s.light_direction.x * facing, s.light_direction.y, s.light_direction.z).normalized()
	var half := (light + Vector3.BACK).normalized()
	var limit: float = s.surface
	var foam: float = s.foam_speed
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var i: int = y * w + x
			var d: float = density[i]
			if d < limit:
				continue
			# Slope of the density, in density per pixel; the surface faces away from where it is thicker.
			var gx: float = _at(smooth, w, h, x + 1, y) - _at(smooth, w, h, x - 1, y)
			var gy: float = _at(smooth, w, h, x, y + 1) - _at(smooth, w, h, x, y - 1)
			var n := Vector3(-gx, gy, _NORMAL_DEPTH * maxf(d, limit)).normalized()
			var lit: float = n.dot(light)
			var colour: Color = colours[1] if lit < _BAND_LIMITS.x else (colours[2] if lit < _BAND_LIMITS.y else colours[3])
			if s.highlight > 0.0 and n.dot(half) > s.highlight:
				colour = colours[4]
			if foam > 0.0 and speed[i] / d > foam:
				colour = colours[5]
			image.set_pixel(x, y, colour)
	if s.outline:
		for y in range(maxi(lo.y - 1, 0), mini(hi.y + 2, h)):
			for x in range(maxi(lo.x - 1, 0), mini(hi.x + 2, w)):
				if density[y * w + x] >= limit:
					continue
				if _at(density, w, h, x + 1, y) >= limit or _at(density, w, h, x - 1, y) >= limit \
						or _at(density, w, h, x, y + 1) >= limit or _at(density, w, h, x, y - 1) >= limit:
					image.set_pixel(x, y, colours[0])
	return image


## The ticks shown at [param t] when drawn every [member SFWaterSettings.step_ticks].
static func shown_tick(t: int, s: SFWaterSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## The area the water can reach, in pixels relative to the anchor (y down, like images): ballistic
## reach without drag, the wave's run and the orb, plus a drop.
static func get_bounds(s: SFWaterSettings, pixel_size: float) -> Rect2:
	var t: float = float(s.life) * _FIXED_DT
	var v: float = s.speed
	if s.shape == SFWaterSettings.Shape.ORB:
		v = s.burst_speed + s.orb_radius * _ORB_SPIN / _FIXED_DT
	var side: float = v * t + absf(s.start_distance) + s.orb_radius
	var up: float = minf(v * v / (2.0 * maxf(s.gravity, 0.01)), v * t) + s.orb_radius
	var down: float = MAX_DROP_BELOW
	if s.starts_on_ground():
		down = 0.0
	if s.shape == SFWaterSettings.Shape.WAVE:
		side = absf(s.start_distance) + s.wave_speed * float(s.emit_ticks + s.life) * _FIXED_DT * 1.4
		up = s.wave_height * 1.2
	var pad: float = s.drop_radius * 2.0 + pixel_size * 2.0
	return Rect2(Vector2(-side - pad, -up - pad) / pixel_size, Vector2(side * 2.0 + pad * 2.0, up + down + pad * 2.0) / pixel_size)


# --- Helpers --------------------------------------------------------------------------------------

## A direction within [param angle] radians of straight up, uniform over that spherical cap.
static func _cone(rng: RandomNumberGenerator, angle: float) -> Vector3:
	var th: float = acos(1.0 - rng.randf() * (1.0 - cos(angle)))
	var ph: float = rng.randf() * TAU
	return Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))


## [param field] box-blurred by [param radius] pixels inside [param lo]..[param hi] (two passes).
static func _blur(field: PackedFloat32Array, w: int, lo: Vector2i, hi: Vector2i, radius: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(field.size())
	var out := PackedFloat32Array()
	out.resize(field.size())
	var norm: float = 1.0 / float(radius * 2 + 1)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var sum: float = 0.0
			for d in range(-radius, radius + 1):
				var xx: int = clampi(x + d, lo.x, hi.x)
				sum += field[y * w + xx]
			tmp[y * w + x] = sum * norm
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var sum: float = 0.0
			for d in range(-radius, radius + 1):
				var yy: int = clampi(y + d, lo.y, hi.y)
				sum += tmp[yy * w + x]
			out[y * w + x] = sum * norm
	return out


static func _at(field: PackedFloat32Array, w: int, h: int, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= w or y >= h:
		return 0.0
	return field[y * w + x]
