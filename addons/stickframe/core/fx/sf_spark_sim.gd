@tool
class_name SFSparkSim
extends RefCounted
## A spark burst (docs/FX.md §4, issue #180): seeded ballistic sparks from a point, with gravity,
## air drag and a bounce on the ground, cooling through flat colours. [method render] draws each
## spark as a pixel streak along its motion (the head in its colour, the tail one step cooler) and
## a flat flash at the point for the first ticks. CPU only, runtime-safe and deterministic.
##
## Space: metres from the burst point, x forward (mirrored for a left-facing character by
## [method render]), y up, z towards the camera of a side view.

const _FIXED_DT: float = 1.0 / 60.0

var settings: SFSparkSettings
var tick: int = -1
## Height of the ground below the burst point, metres (sparks bounce there).
var ground: float = -100.0

var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _born := PackedInt32Array()
var _life := PackedInt32Array()
var _streak := PackedFloat32Array()
## Direction the sparks fly, in the side view (x forward, y up); zero = use the settings' angle.
var _aim := Vector2.ZERO


## [param aim] is the striking edge's motion at the clash (x forward, y up); zero or too slow uses
## [member SFSparkSettings.direction_degrees].
func _init(s: SFSparkSettings = null, ground_below: float = 100.0, aim: Vector2 = Vector2.ZERO) -> void:
	settings = s if s != null else SFSparkSettings.new()
	ground = -absf(ground_below)
	_aim = aim
	reset()


## Starts again: every spark back at the point, fixed by the seed.
func reset() -> void:
	tick = -1
	var s: SFSparkSettings = settings
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "sparks"])
	_pos.clear()
	_vel.clear()
	_born.clear()
	_life.clear()
	_streak.clear()
	var angle: float = deg_to_rad(s.direction_degrees)
	if s.follow_motion and _aim.length() > 0.001:
		angle = atan2(_aim.x, _aim.y)
	var normal := Vector3.ZERO
	if s.reflect:
		# The spray bounces off the struck surface: the incoming motion mirrored on it.
		var n2 := Vector2(sin(deg_to_rad(s.surface_degrees)), cos(deg_to_rad(s.surface_degrees)))
		var incoming := Vector2(sin(angle), cos(angle))
		if incoming.dot(n2) < 0.0:
			incoming = incoming - 2.0 * incoming.dot(n2) * n2
		angle = atan2(incoming.x, incoming.y)
		normal = Vector3(n2.x, n2.y, 0.0)
	var fan: float = deg_to_rad(s.cone_degrees) * 0.5
	var depth: float = deg_to_rad(s.depth_degrees)
	for k in s.count:
		# A share of the sparks leaves the other way: the second blade's spray in a clash.
		var second: bool = rng.randf() < s.second_spray
		var speed_factor: float = s.second_speed if second else 1.0
		# In the side view: across the whole fan for a hit, bunched along the slide for a scrape.
		var across: float = rng.randf_range(-1.0, 1.0)
		if s.mode == SFSparkSettings.Mode.SCRAPE:
			across = clampf(rng.randfn(0.0, 0.35), -1.0, 1.0)
		var a: float = angle + (PI if second else 0.0) + across * fan
		var out: float = rng.randfn(0.0, 0.5) * depth
		var d := Vector3(sin(a) * cos(out), cos(a) * cos(out), sin(out))
		if normal != Vector3.ZERO and d.dot(normal) < 0.0:
			d -= 2.0 * d.dot(normal) * normal  # nothing flies into the surface
		_pos.append(Vector3.ZERO)
		_vel.append(d * s.speed * speed_factor * (1.0 - s.speed_spread * rng.randf()))
		_born.append(int(rng.randf() * s.burst_ticks))
		_life.append(maxi(2, int(s.life * (1.0 - s.life_spread * rng.randf()))))
		_streak.append(1.0 - s.streak_spread * rng.randf())


## Runs up to [param to_tick] (from the start when time goes back).
func run_to(to_tick: int) -> void:
	if to_tick < tick:
		reset()
	while tick < to_tick:
		step()


## One tick.
func step() -> void:
	tick += 1
	var s: SFSparkSettings = settings
	var g := Vector3(0.0, -s.gravity * _FIXED_DT, 0.0)
	var keep: float = 1.0 - s.drag
	for k in _pos.size():
		if tick < _born[k] or tick >= _born[k] + _life[k]:
			continue
		if tick > _born[k]:
			_vel[k] = (_vel[k] + g) * keep
			_pos[k] += _vel[k] * _FIXED_DT
		if _pos[k].y < ground:
			if s.bounce <= 0.0:
				_life[k] = 0
				continue
			_pos[k].y = ground
			_vel[k] = Vector3(_vel[k].x * 0.6, absf(_vel[k].y) * s.bounce, _vel[k].z * 0.6)


## No effect: sparks are not pushed by the character (same call as [SFExplosionSim]).
func set_body(_capsules: Array) -> void:
	pass


## Nothing to free (same call as [SFExplosionSim]).
func free_gpu() -> void:
	pass


## Whether a spark is still flying (or yet to leave).
func is_alive() -> bool:
	for k in _pos.size():
		if tick < _born[k] + _life[k]:
			return true
	return false


## The sparks now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the burst point at [param origin] (pixels). [param facing] -1 turns it round; [param view]
## is the camera's basis (side view by default).
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1, view: Basis = Basis()) -> Image:
	var image := Image.create_empty(maxi(image_size.x, 1), maxi(image_size.y, 1), false, Image.FORMAT_RGBA8)
	var s: SFSparkSettings = settings
	var colours: PackedColorArray = s.get_colours()
	var bands: int = mini(colours.size(), s.colour_stops.size())
	if bands == 0:
		return image
	if tick >= 0 and tick < s.flash_ticks and s.flash_radius > 0.0:
		var radius: float = s.flash_radius / pixel_size * (1.0 - float(tick) / s.flash_ticks * 0.5)
		if s.flash_star:
			_flash(image, origin, radius, colours[0])
		else:
			_glow(image, origin, radius, colours[0], colours[1], hash([s.rng_seed, tick]))
	var to_px := func(p: Vector3) -> Vector2:
		return origin + Vector2(view.x.dot(p) * facing, -view.y.dot(p)) / pixel_size
	for k in _pos.size():
		var age: int = tick - _born[k]
		if age < 0 or age >= _life[k]:
			continue
		var f: float = float(age) / float(_life[k])
		if s.cool_distance > 0.0:
			# Sparks also cool with the distance flown: white near the point, red far out.
			f = maxf(f, _pos[k].length() / s.cool_distance)
		var band: int = 0
		for j in bands:
			if f >= s.colour_stops[j]:
				band = j
		var head: Vector2 = to_px.call(_pos[k])
		# The streak starts as a dot at the point and stretches as it flies (never back past the point).
		var trail: Vector3 = _vel[k] * _FIXED_DT * s.streak_ticks * _streak[k]
		var travelled: float = _pos[k].length()
		if trail.length() > travelled:
			trail = trail.normalized() * travelled if trail.length() > 0.0 else trail
		var back: Vector3 = _pos[k] - trail
		back.y = maxf(back.y, ground)  # a bounced spark's streak stays above the ground
		var tail: Vector2 = to_px.call(back)
		_line(image, head, tail, colours[band], colours[mini(band + 1, bands - 1)])
	return image


## The ticks shown at [param t] when drawn every [member SFSparkSettings.step_ticks].
static func shown_tick(t: int, s: SFSparkSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## The area the sparks can reach, in pixels relative to the burst point (y down, like images):
## the farthest a spark can fly (ignoring drag), up and to every side.
static func get_bounds(s: SFSparkSettings, pixel_size: float) -> Rect2:
	var reach: float = s.speed * float(s.life) * _FIXED_DT / pixel_size + s.flash_radius * 2.0 / pixel_size + 2.0
	return Rect2(-reach, -reach, reach * 2.0, reach * 2.0)


# --- Drawing --------------------------------------------------------------------------------------

## A streak from [param head] to [param tail], one pixel wide: the head half in [param hot], the
## tail half in [param cool]. Nearest pixels, no anti-aliasing.
static func _line(image: Image, head: Vector2, tail: Vector2, hot: Color, cool: Color) -> void:
	var a := Vector2i(head.floor())
	var b := Vector2i(tail.floor())
	var n: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		var t: float = 0.0 if n == 0 else float(i) / n
		var p := Vector2i(Vector2(a).lerp(Vector2(b), t).round())
		if p.x >= 0 and p.y >= 0 and p.x < image.get_width() and p.y < image.get_height():
			image.set_pixelv(p, hot if t <= 0.5 else cool)


## A small ragged glow at [param at], [param radius] pixels: a hot core with a ring, its edge
## jagged by [param seed] so no two clashes look alike.
static func _glow(image: Image, at: Vector2, radius: float, core: Color, rim: Color, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lobes: PackedFloat32Array = []
	for i in 6:
		lobes.append(rng.randf_range(0.55, 1.15))
	var r: float = maxf(radius, 1.0)
	var ri: int = ceili(r * 1.2)
	var c := Vector2i(at.floor())
	for y in range(-ri, ri + 1):
		for x in range(-ri, ri + 1):
			var p := c + Vector2i(x, y)
			if p.x < 0 or p.y < 0 or p.x >= image.get_width() or p.y >= image.get_height():
				continue
			var f: float = fposmod(atan2(y, x) / TAU, 1.0) * lobes.size()
			var i: int = int(f) % lobes.size()
			var edge: float = r * lerpf(lobes[i], lobes[(i + 1) % lobes.size()], f - floorf(f))
			var d: float = Vector2(x, y).length()
			if d <= edge:
				image.set_pixelv(p, core if d <= edge * 0.55 else rim)


## A flat four-pointed star at [param at], [param radius] pixels.
static func _flash(image: Image, at: Vector2, radius: float, colour: Color) -> void:
	var r: int = maxi(1, roundi(radius))
	var c := Vector2i(at.floor())
	for y in range(-r * 2, r * 2 + 1):
		for x in range(-r * 2, r * 2 + 1):
			var inside: bool = absi(x) + absi(y) <= r or (x == 0 and absi(y) <= r * 2) or (y == 0 and absi(x) <= r * 2)
			var p := c + Vector2i(x, y)
			if inside and p.x >= 0 and p.y >= 0 and p.x < image.get_width() and p.y < image.get_height():
				image.set_pixelv(p, colour)
