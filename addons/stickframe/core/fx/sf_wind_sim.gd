@tool
class_name SFWindSim
extends RefCounted
## Air / wind (docs/FX.md §4, issue #186): seeded streaks of moving air (speed lines) flying as a
## gust, spinning up a tornado funnel or spreading as a shockwave ring, plus dust puffs kicked up
## from the ground. Every streak follows a closed-form path in 3D, so any tick can be drawn
## directly; [method render] draws each as a one-pixel line along its last ticks of motion, in the
## near, middle or far colour by its depth, and the dust as small two-tone puffs. CPU only,
## runtime-safe and deterministic.
##
## Space: metres from the anchor, x forward (mirrored for a left-facing character by
## [method render]), y up, z towards the camera of a side view.

const _FIXED_DT: float = 1.0 / 60.0
## A gust or ring kicks up dust only when the ground is at most this far below what it reaches, metres.
const DUST_REACH: float = 0.6
## How far below a point-anchored effect the bounds reach for its dust, metres.
const MAX_DROP_BELOW: float = 2.5
## Samples per tick along a tornado streak (it curves), and along a ring arc per degree.
const _CURVE_SAMPLES: int = 2
const _ARC_SAMPLES_PER_DEGREE: float = 0.5

var settings: SFWindSettings
var tick: int = -1
## Height of the ground relative to the anchor, metres (dust starts there).
var ground: float = -100.0

# Per streak: a share in [0, 1) that decides when it appears and fades, a phase, a speed factor,
# and its place (meaning depends on the shape).
var _share := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _rate := PackedFloat32Array()
var _place := PackedVector3Array()
# Per dust puff: birth tick, life, start point, velocity, size factor.
var _dust_born := PackedInt32Array()
var _dust_life := PackedInt32Array()
var _dust_from := PackedVector3Array()
var _dust_vel := PackedVector3Array()
var _dust_size := PackedFloat32Array()


## [param ground_below] is how far the ground is under the anchor (0 for a tornado).
func _init(s: SFWindSettings = null, ground_below: float = 100.0) -> void:
	settings = s if s != null else SFWindSettings.new()
	ground = -absf(ground_below)
	reset()


## Starts again, fixed by the seed.
func reset() -> void:
	tick = -1
	var s: SFWindSettings = settings
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "wind"])
	_share.clear()
	_phase.clear()
	_rate.clear()
	_place.clear()
	for k in s.count:
		_share.append(rng.randf())
		_phase.append(rng.randf() * TAU)
		_rate.append(rng.randf_range(0.8, 1.2))
		match s.shape:
			SFWindSettings.Shape.GUST:
				# Height in the blade, depth, and how far it lags behind the front.
				_place.append(Vector3((rng.randf() - 0.5) * s.gust_height, rng.randf_range(-0.3, 0.3), rng.randf() * 0.35))
			SFWindSettings.Shape.TORNADO:
				# Starting height share, and a small in/out offset from the funnel wall.
				_place.append(Vector3(rng.randf(), rng.randf_range(-0.12, 0.12), 0.0))
			SFWindSettings.Shape.RING:
				# Angle round the point, half the arc, and a radius factor.
				_place.append(Vector3(rng.randf() * TAU, deg_to_rad(s.arc_degrees) * 0.5 * rng.randf_range(0.6, 1.2), rng.randf_range(0.8, 1.0)))
	_dust_born.clear()
	_dust_life.clear()
	_dust_from.clear()
	_dust_vel.clear()
	_dust_size.clear()
	if not _kicks_dust():
		return
	for k in s.dust_count:
		var born: int = int(rng.randf() * s.active_ticks)
		var x: float = 0.0
		match s.shape:
			SFWindSettings.Shape.GUST:
				x = _gust_front(float(born)) - rng.randf() * 0.4
			SFWindSettings.Shape.TORNADO:
				x = _tornado_centre(float(born)) + rng.randf_range(-2.5, 2.5) * maxf(s.base_radius, 0.05)
			SFWindSettings.Shape.RING:
				x = s.start_distance + _ring_radius(float(born)) * (1.0 if rng.randf() < 0.5 else -1.0)
		_dust_born.append(born)
		_dust_life.append(maxi(2, int(s.dust_life * rng.randf_range(0.6, 1.0))))
		_dust_from.append(Vector3(x, ground, rng.randf_range(-0.3, 0.3)))
		_dust_vel.append(Vector3(rng.randf_range(-0.6, 0.6) + (s.drift if s.shape == SFWindSettings.Shape.TORNADO else 0.0), s.dust_rise * rng.randf_range(0.5, 1.0), 0.0))
		_dust_size.append(rng.randf_range(0.7, 1.3))


## Runs up to [param to_tick] (every tick has a closed form, so this only moves the clock).
func run_to(to_tick: int) -> void:
	tick = to_tick


## One tick.
func step() -> void:
	tick += 1


## No effect: wind is not pushed by the character (same call as [SFExplosionSim]).
func set_body(_capsules: Array) -> void:
	pass


## Nothing to free (same call as [SFExplosionSim]).
func free_gpu() -> void:
	pass


## Whether any wind or dust is still there (or yet to come).
func is_alive() -> bool:
	return tick < settings.length_ticks - 1


## How much of the wind is there at [param t]: 0..1, building up, then dying away.
func strength(t: float) -> float:
	var s: SFWindSettings = settings
	if t < 0.0:
		return 0.0
	var up: float = 1.0 if s.grow_ticks <= 0 else minf(1.0, (t + 1.0) / float(s.grow_ticks))
	var down: float = 1.0
	if t >= s.active_ticks:
		down = 0.0 if s.fade_ticks <= 0 else maxf(0.0, 1.0 - (t - s.active_ticks) / float(s.fade_ticks))
	return up * down


## The wind now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the anchor at [param origin] (pixels). [param facing] -1 turns it round; [param view]
## is the camera's basis (side view by default).
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1, view: Basis = Basis()) -> Image:
	var image := Image.create_empty(maxi(image_size.x, 1), maxi(image_size.y, 1), false, Image.FORMAT_RGBA8)
	var s: SFWindSettings = settings
	var colours: PackedColorArray = s.get_colours()
	if colours.size() < 5 or tick < 0:
		return image
	var to_px := func(p: Vector3) -> Vector2:
		return origin + Vector2(view.x.dot(p) * facing, -view.y.dot(p)) / pixel_size
	_draw_dust(image, to_px, pixel_size, colours)
	var t: float = float(tick)
	var power: float = strength(t)
	for k in _share.size():
		if _share[k] >= power:
			continue
		var points: PackedVector3Array = _streak(k, t)
		if points.size() < 2:
			continue
		var depth: float = view.z.dot(points[points.size() - 1])
		var band: int = _band(k, depth)
		var pixels := PackedVector2Array()
		for p in points:
			pixels.append(to_px.call(p))
		for i in pixels.size() - 1:
			_line(image, pixels[i], pixels[i + 1], colours[band], s.width)
	return image


## The ticks shown at [param t] when drawn every [member SFWindSettings.step_ticks].
static func shown_tick(t: int, s: SFWindSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## The area the wind can reach, in pixels relative to the anchor (y down, like images).
static func get_bounds(s: SFWindSettings, pixel_size: float) -> Rect2:
	var time: float = float(s.active_ticks + s.fade_ticks) * _FIXED_DT
	var back: float = 0.5
	var ahead: float = 1.0
	var up: float = 1.0
	var down: float = MAX_DROP_BELOW
	match s.shape:
		SFWindSettings.Shape.GUST:
			ahead = s.start_distance + s.speed * time + s.crescent
			back = maxf(0.5, -s.start_distance)
			up = s.gust_height * 0.5 + 0.2 + s.dust_rise * float(s.dust_life) * _FIXED_DT
		SFWindSettings.Shape.TORNADO:
			var travel: float = s.drift * time
			ahead = s.start_distance + maxf(travel, 0.0) + s.top_radius + 0.4
			back = maxf(0.0, -(s.start_distance + minf(travel, 0.0))) + s.top_radius + 0.4
			up = s.tornado_height + 0.3
			down = 0.1
		SFWindSettings.Shape.RING:
			ahead = s.start_distance + s.ring_radius + 0.2
			back = maxf(0.0, s.ring_radius - s.start_distance) + 0.2
			up = s.ring_radius + 0.2
	var pad: float = s.dust_size * 2.0 + pixel_size * 4.0
	return Rect2(Vector2(-back - pad, -up - pad) / pixel_size, Vector2(back + ahead + pad * 2.0, up + down + pad * 2.0) / pixel_size)


# --- Paths ----------------------------------------------------------------------------------------

## Points along streak [param k] from [member SFWindSettings.trail_ticks] ago to [param t].
func _streak(k: int, t: float) -> PackedVector3Array:
	var s: SFWindSettings = settings
	var out := PackedVector3Array()
	var place: Vector3 = _place[k]
	match s.shape:
		SFWindSettings.Shape.GUST:
			var y_share: float = place.x / maxf(s.gust_height * 0.5, 0.001)
			var lead: float = s.crescent * (1.0 - y_share * y_share) - place.z
			for i in s.trail_ticks + 1:
				var at: float = maxf(t - s.trail_ticks + i, 0.0)
				var y: float = place.x + s.wobble * sin(at * 0.35 * _rate[k] + _phase[k])
				out.append(Vector3(_gust_front(at) + lead, y, place.y))
		SFWindSettings.Shape.TORNADO:
			# Only the part on the head's lap shows: a streak that wraps to the bottom starts anew.
			var samples: int = s.trail_ticks * _CURVE_SAMPLES
			var head: float = place.x + s.rise * t * _FIXED_DT * _rate[k] / s.tornado_height
			var head_lap: int = floori(head)
			for i in samples + 1:
				var at: float = maxf(t - s.trail_ticks + float(i) / _CURVE_SAMPLES, 0.0)
				var climbed: float = place.x + s.rise * at * _FIXED_DT * _rate[k] / s.tornado_height
				if floori(climbed) == head_lap:
					out.append(_tornado_point(k, at, climbed - head_lap))
		SFWindSettings.Shape.RING:
			var radius: float = _ring_radius(t) * place.z
			if radius <= 0.0:
				return out
			var half: float = place.y
			var n: int = maxi(2, ceili(rad_to_deg(half * 2.0) * _ARC_SAMPLES_PER_DEGREE))
			for i in n + 1:
				var a: float = place.x - half + half * 2.0 * float(i) / n
				var p := Vector3(s.start_distance + cos(a) * radius, sin(a) * radius, 0.0)
				if p.y >= ground:
					out.append(p)
	return out


func _tornado_point(k: int, at: float, height_share: float) -> Vector3:
	var s: SFWindSettings = settings
	var grown: float = 1.0 if s.grow_ticks <= 0 else minf(1.0, (at + 1.0) / float(s.grow_ticks))
	var h: float = height_share * s.tornado_height * grown
	var r: float = (s.base_radius + (s.top_radius - s.base_radius) * pow(height_share, 1.5)) * (1.0 + _place[k].y)
	var a: float = _phase[k] + s.spin * _rate[k] * at
	var sway: float = 0.08 * s.tornado_height * sin(height_share * 2.2 + at * 0.06)
	return Vector3(_tornado_centre(at) + sway + cos(a) * r, h, sin(a) * r)


func _gust_front(at: float) -> float:
	return settings.start_distance + settings.speed * at * _FIXED_DT


func _tornado_centre(at: float) -> float:
	return settings.start_distance + settings.drift * at * _FIXED_DT


## The ring's radius at [param at]: fast at first, easing out at [member SFWindSettings.ring_radius].
func _ring_radius(at: float) -> float:
	var f: float = clampf(at / float(maxi(settings.active_ticks, 1)), 0.0, 1.0)
	return settings.ring_radius * (1.0 - (1.0 - f) * (1.0 - f))


func _kicks_dust() -> bool:
	var s: SFWindSettings = settings
	if s.dust_count <= 0:
		return false
	match s.shape:
		SFWindSettings.Shape.GUST:
			return -ground <= s.gust_height * 0.5 + DUST_REACH
		SFWindSettings.Shape.RING:
			return -ground <= s.ring_radius + DUST_REACH
	return true


## Near, middle or far colour: by depth for a tornado, a fixed pick per streak otherwise.
func _band(k: int, depth: float) -> int:
	if settings.shape == SFWindSettings.Shape.TORNADO:
		var r: float = maxf(settings.top_radius, 0.05) * 0.3
		return 0 if depth > r else (1 if depth > -r else 2)
	var u: float = fposmod(_phase[k] * 7.31, 1.0)
	return 0 if u < 0.45 else (1 if u < 0.8 else 2)


# --- Drawing --------------------------------------------------------------------------------------

func _draw_dust(image: Image, to_px: Callable, pixel_size: float, colours: PackedColorArray) -> void:
	var s: SFWindSettings = settings
	for k in _dust_born.size():
		var age: int = tick - _dust_born[k]
		if age < 0 or age >= _dust_life[k]:
			continue
		var f: float = float(age) / float(_dust_life[k])
		var sec: float = float(age) * _FIXED_DT
		var p: Vector3 = _dust_from[k] + _dust_vel[k] * sec
		var grow: float = (0.6 + f * 1.2) if f < 0.66 else (1.4 * (1.0 - f) / 0.34)
		var r: float = s.dust_size * _dust_size[k] * grow / pixel_size
		if r < 0.5:
			continue
		var c: Vector2 = to_px.call(p)
		var ri: int = ceili(r)
		for y in range(-ri, ri + 1):
			for x in range(-ri, ri + 1):
				if x * x + y * y > r * r:
					continue
				var px := Vector2i(c.floor()) + Vector2i(x, y)
				if px.x < 0 or px.y < 0 or px.x >= image.get_width() or px.y >= image.get_height():
					continue
				image.set_pixelv(px, colours[3] if float(x + y) > r * 0.3 else colours[4])


## A line from [param a] to [param b], [param width] pixels wide. Nearest pixels, no anti-aliasing.
static func _line(image: Image, a: Vector2, b: Vector2, colour: Color, width: int) -> void:
	var pa := Vector2i(a.floor())
	var pb := Vector2i(b.floor())
	var n: int = maxi(absi(pb.x - pa.x), absi(pb.y - pa.y))
	var lo: int = -(width - 1) / 2
	for i in n + 1:
		var t: float = 0.0 if n == 0 else float(i) / n
		var p := Vector2i(Vector2(pa).lerp(Vector2(pb), t).round())
		for dy in range(lo, lo + width):
			for dx in range(lo, lo + width):
				var q := p + Vector2i(dx, dy)
				if q.x >= 0 and q.y >= 0 and q.x < image.get_width() and q.y < image.get_height():
					image.set_pixelv(q, colour)
