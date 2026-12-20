@tool
class_name SFIceSim
extends RefCounted
## An ice effect (docs/FX.md §4, issue #182): seeded 3D crystals (pointed prisms) that grow, hold,
## then shatter into falling pieces or melt. [method render] rasterises their facets at art
## resolution with a depth buffer, one flat colour per facet from the fixed light, a glint on
## facets that mirror the light, and an optional one-pixel outline. CPU only, runtime-safe and
## deterministic.
##
## Space: metres from the anchor's ground point, x forward (mirrored for a left-facing character
## by [method render]), y up, z towards the camera of a side view.

const _FIXED_DT: float = 1.0 / 60.0

var settings: SFIceSettings
var tick: int = -1

# One entry per crystal: {base, dir, length, radius, roll, born}
var _crystals: Array[Dictionary] = []
# Shatter pieces, made when the ending starts: {crystal, f0, f1, centre, pos, vel, axis, spin, angle, rest}
var _pieces: Array[Dictionary] = []
var _end_start: int = 0


func _init(s: SFIceSettings = null) -> void:
	settings = s if s != null else SFIceSettings.new()
	reset()


## Starts again from no ice, the crystals fixed by the seed.
func reset() -> void:
	tick = -1
	_pieces.clear()
	_crystals.clear()
	var s: SFIceSettings = settings
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "ice"])
	var n: int = maxi(s.count, 1)
	for i in n:
		var f: float = 0.0 if n == 1 else float(i) / (n - 1)
		var base: Vector3
		var dir: Vector3
		var length: float = lerpf(s.length_range.x, s.length_range.y, f if s.layout == SFIceSettings.Layout.SPIKES else rng.randf()) * rng.randf_range(0.8, 1.2)
		match s.layout:
			SFIceSettings.Layout.SPIKES:
				base = Vector3(s.start_distance + f * s.reach, -0.05, rng.randf_range(-1.0, 1.0) * s.depth_scatter)
				dir = Vector3.UP.rotated(Vector3.BACK, -deg_to_rad(s.lean_degrees))
			SFIceSettings.Layout.CLUSTER:
				var centre := Vector3(s.start_distance, s.cluster_height, 0.0)
				var cone: float = PI if s.cluster_height > 0.0 else deg_to_rad(70.0)
				var th: float = acos(1.0 - rng.randf() * (1.0 - cos(cone)))
				var ph: float = rng.randf() * TAU
				dir = Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				base = centre + dir * s.radius * rng.randf() * 0.3 - Vector3(0, 0.05 if s.cluster_height <= 0.0 else 0.0, 0)
				var out := Vector3(dir.x, 0.0, dir.z)
				if out.length() > 0.01:
					dir = dir.rotated(out.cross(Vector3.UP).normalized() * -1.0, deg_to_rad(s.lean_degrees) * 0.5)
			SFIceSettings.Layout.RING:
				var a: float = TAU * float(i) / n + rng.randf_range(-0.2, 0.2)
				var radial := Vector3(cos(a), 0.0, sin(a))
				base = Vector3(s.start_distance, -0.05, 0.0) + radial * s.radius
				# lean inward: rotate up towards the centre
				dir = Vector3.UP.rotated(radial.cross(Vector3.UP).normalized(), deg_to_rad(s.lean_degrees))
		dir = _jitter(dir, deg_to_rad(s.lean_spread), rng).normalized()
		_crystals.append({&"base": base, &"dir": dir, &"length": length, &"radius": length * s.thickness, &"roll": rng.randf() * TAU, &"born": i * s.stagger_ticks})
	_end_start = (n - 1) * s.stagger_ticks + s.grow_ticks + s.hold_ticks


## Runs up to [param to_tick] (from the start when time goes back).
func run_to(to_tick: int) -> void:
	if to_tick < tick:
		reset()
	while tick < to_tick:
		step()


## One tick.
func step() -> void:
	tick += 1
	var s: SFIceSettings = settings
	if s.ending != SFIceSettings.Ending.SHATTER:
		return
	if tick == _end_start:
		_break()
	if tick <= _end_start:
		return
	var g := Vector3(0.0, -s.shatter_gravity * _FIXED_DT, 0.0)
	for p in _pieces:
		if p[&"rest"]:
			continue
		p[&"vel"] = (p[&"vel"] as Vector3) + g
		p[&"pos"] = (p[&"pos"] as Vector3) + (p[&"vel"] as Vector3) * _FIXED_DT
		p[&"angle"] = float(p[&"angle"]) + float(p[&"spin"]) * _FIXED_DT
		var rest_y: float = float(_crystals[p[&"crystal"]][&"radius"])
		if (p[&"pos"] as Vector3).y < rest_y:
			p[&"pos"] = Vector3((p[&"pos"] as Vector3).x, rest_y, (p[&"pos"] as Vector3).z)
			p[&"rest"] = true


## No effect: ice is not pushed (same call as [SFExplosionSim]).
func set_body(_capsules: Array) -> void:
	pass


## Nothing to free (same call as [SFExplosionSim]).
func free_gpu() -> void:
	pass


func is_alive() -> bool:
	return tick < settings.length_ticks - 1


## The ice now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the anchor's ground point at [param origin] (pixels). [param facing] -1 turns it round;
## [param view] is the camera's basis (side view by default).
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1, view: Basis = Basis()) -> Image:
	var w: int = maxi(image_size.x, 1)
	var h: int = maxi(image_size.y, 1)
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var s: SFIceSettings = settings
	var colours: PackedColorArray = s.get_colours()
	if colours.size() < 2:
		return image
	var tris: Array = _triangles()
	if tris.is_empty():
		return image
	var depth := PackedFloat32Array()
	depth.resize(w * h)
	depth.fill(-INF)
	var light: Vector3 = s.light_direction.normalized() if s.light_direction != Vector3.ZERO else Vector3.UP
	var half: Vector3 = (light + view.z).normalized()
	var bands: int = colours.size() - 1
	for tri: Array in tris:
		var n: Vector3 = tri[3]
		if n.dot(view.z) <= 0.0:
			continue
		var colour: Color
		if s.glint > 0.0 and n.dot(half) >= s.glint:
			colour = colours[bands]
		else:
			var lit: float = clampf(n.dot(light) * 0.5 + 0.5, 0.0, 0.999)
			colour = colours[int(lit * bands)]
		var pts: Array[Vector3] = []
		for k in 3:
			var p: Vector3 = tri[k]
			pts.append(Vector3(origin.x + view.x.dot(p) * facing / pixel_size, origin.y - view.y.dot(p) / pixel_size, view.z.dot(p)))
		_fill(image, depth, pts, colour)
	if s.outline:
		_outline(image, colours[0])
	return image


static func shown_tick(t: int, s: SFIceSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## The area the ice can cover, in pixels relative to the anchor's ground point (y down).
static func get_bounds(s: SFIceSettings, pixel_size: float) -> Rect2:
	var longest: float = s.length_range.y * 1.2
	var fly: float = s.shatter_speed * s.shatter_speed / maxf(2.0 * s.shatter_gravity, 0.1)
	var side: float = maxf(absf(s.start_distance) + s.reach, absf(s.start_distance) + s.radius) + longest + fly + 0.5
	var up: float = s.cluster_height + longest + fly + 0.5
	return Rect2(-side / pixel_size, -up / pixel_size, side * 2.0 / pixel_size, (up + 0.3) / pixel_size)


# --- Geometry -------------------------------------------------------------------------------------

func _jitter(dir: Vector3, spread: float, rng: RandomNumberGenerator) -> Vector3:
	if spread <= 0.0:
		return dir
	var axis: Vector3 = dir.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
	if axis == Vector3.ZERO:
		return dir
	return dir.rotated(axis, spread * rng.randf())


## Radius of crystal [param c] at share [param f] of its length (wider shaft, pointed tip).
func _radius_at(c: Dictionary, f: float) -> float:
	var tip_start: float = 1.0 - settings.tip
	var r: float = c[&"radius"]
	if f <= tip_start:
		return lerpf(r * 0.85, r, f / maxf(tip_start, 0.001))
	return r * (1.0 - f) / maxf(settings.tip, 0.001)


## A ring of [member SFIceSettings.sides] points around crystal [param c] at share [param f].
func _ring(c: Dictionary, f: float, length: float, radius_scale: float) -> Array[Vector3]:
	var dir: Vector3 = c[&"dir"]
	var u: Vector3 = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
	var v: Vector3 = dir.cross(u)
	var centre: Vector3 = (c[&"base"] as Vector3) + dir * length * f
	var r: float = _radius_at(c, f) * radius_scale
	var out: Array[Vector3] = []
	for k in settings.sides:
		var a: float = float(c[&"roll"]) + TAU * k / settings.sides
		out.append(centre + (u * cos(a) + v * sin(a)) * r)
	return out


## The facets of the part [param f0]..[param f1] of a crystal: [a, b, c, outward normal].
func _part(c: Dictionary, f0: float, f1: float, length: float, radius_scale: float) -> Array:
	var tris: Array = []
	var cuts: PackedFloat32Array = [f0]
	var tip_start: float = 1.0 - settings.tip
	if f0 < tip_start and f1 > tip_start:
		cuts.append(tip_start)
	cuts.append(f1)
	var centre: Vector3 = (c[&"base"] as Vector3) + (c[&"dir"] as Vector3) * length * (f0 + f1) * 0.5
	var rings: Array = []
	for f in cuts:
		rings.append(_ring(c, f, length, radius_scale))
	for j in rings.size() - 1:
		var a: Array[Vector3] = rings[j]
		var b: Array[Vector3] = rings[j + 1]
		for k in settings.sides:
			var k2: int = (k + 1) % settings.sides
			_add(tris, a[k], a[k2], b[k2], centre)
			_add(tris, a[k], b[k2], b[k], centre)
	# end caps (fans): the base and, when cut below the tip, the break face
	var dir: Vector3 = c[&"dir"]
	for end in [0, rings.size() - 1]:
		var ring: Array[Vector3] = rings[end]
		var mid: Vector3 = (c[&"base"] as Vector3) + dir * length * cuts[end]
		if _radius_at(c, cuts[end]) < 0.0005:
			continue
		for k in settings.sides:
			_add(tris, mid, ring[k], ring[(k + 1) % settings.sides], centre)
	return tris


func _add(tris: Array, a: Vector3, b: Vector3, c: Vector3, centre: Vector3) -> void:
	var n: Vector3 = (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - centre) < 0.0:
		n = -n
	tris.append([a, b, c, n])


## Every facet of the ice now, in metres.
func _triangles() -> Array:
	var s: SFIceSettings = settings
	var tris: Array = []
	var end_t: float = clampf(float(tick - _end_start) / maxf(s.end_ticks, 1), 0.0, 1.0) if tick >= _end_start else 0.0
	if s.ending == SFIceSettings.Ending.SHATTER and tick >= _end_start and not _pieces.is_empty():
		for p in _pieces:
			if end_t >= 1.0:
				break
			var c: Dictionary = _crystals[p[&"crystal"]]
			var local: Array = _part(c, p[&"f0"], p[&"f1"], c[&"length"], 1.0)
			var rot := Basis(p[&"axis"], p[&"angle"])
			var from: Vector3 = p[&"centre"]
			var to: Vector3 = p[&"pos"]
			for t: Array in local:
				var q: Array[Vector3] = []
				for k in 3:
					var v: Vector3 = to + rot * ((t[k] as Vector3) - from)
					v.y = maxf(v.y, 0.0)  # a piece lying on the ground does not sink into it
					q.append(v)
				tris.append([q[0], q[1], q[2], rot * (t[3] as Vector3)])
		return tris
	for c in _crystals:
		var age: int = tick - int(c[&"born"])
		if age < 0:
			continue
		var g: float = clampf(float(age + 1) / maxf(s.grow_ticks, 1), 0.0, 1.0)
		g = 1.0 - (1.0 - g) * (1.0 - g)  # bursts out fast, settles
		var shrink: float = 1.0
		if s.ending == SFIceSettings.Ending.MELT and end_t > 0.0:
			if end_t >= 1.0:
				continue
			shrink = 1.0 - end_t
		var length: float = float(c[&"length"]) * g * shrink
		if length < 0.01:
			continue
		var melted: Dictionary = c.duplicate()
		if shrink < 1.0:
			melted[&"base"] = (c[&"base"] as Vector3) - Vector3(0.0, float(c[&"length"]) * (1.0 - shrink) * 0.3, 0.0)
		tris.append_array(_part(melted, 0.0, 1.0, length, lerpf(0.5, 1.0, g) * lerpf(0.6, 1.0, shrink)))
	return tris


## Breaks every crystal into [member SFIceSettings.pieces] parts flying off (seeded).
func _break() -> void:
	var s: SFIceSettings = settings
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "ice shatter"])
	_pieces.clear()
	for i in _crystals.size():
		var c: Dictionary = _crystals[i]
		for k in s.pieces:
			var f0: float = float(k) / s.pieces
			var f1: float = float(k + 1) / s.pieces
			var centre: Vector3 = (c[&"base"] as Vector3) + (c[&"dir"] as Vector3) * float(c[&"length"]) * (f0 + f1) * 0.5
			var out: Vector3 = (centre - Vector3(s.start_distance, 0.0, 0.0))
			out.y = 0.0
			out = out.normalized() if out.length() > 0.01 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
			var vel: Vector3 = (out * rng.randf_range(0.3, 1.0) + Vector3.UP * rng.randf_range(0.4, 1.0)) * s.shatter_speed
			var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
			_pieces.append({&"crystal": i, &"f0": f0, &"f1": f1, &"centre": centre, &"pos": centre, &"vel": vel,
				&"axis": axis if axis != Vector3.ZERO else Vector3.UP, &"spin": rng.randf_range(-12.0, 12.0), &"angle": 0.0, &"rest": false})


# --- Raster ---------------------------------------------------------------------------------------

## Fills a triangle (pixel x, pixel y, depth) with a flat colour, nearer pixels winning.
static func _fill(image: Image, depth: PackedFloat32Array, p: Array[Vector3], colour: Color) -> void:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var x0: int = maxi(floori(minf(p[0].x, minf(p[1].x, p[2].x))), 0)
	var x1: int = mini(ceili(maxf(p[0].x, maxf(p[1].x, p[2].x))), w - 1)
	var y0: int = maxi(floori(minf(p[0].y, minf(p[1].y, p[2].y))), 0)
	var y1: int = mini(ceili(maxf(p[0].y, maxf(p[1].y, p[2].y))), h - 1)
	var area: float = (p[1].x - p[0].x) * (p[2].y - p[0].y) - (p[2].x - p[0].x) * (p[1].y - p[0].y)
	if absf(area) < 1e-6:
		return
	for y in range(y0, y1 + 1):
		var py: float = y + 0.5
		for x in range(x0, x1 + 1):
			var px: float = x + 0.5
			var w0: float = ((p[1].x - px) * (p[2].y - py) - (p[2].x - px) * (p[1].y - py)) / area
			var w1: float = ((p[2].x - px) * (p[0].y - py) - (p[0].x - px) * (p[2].y - py)) / area
			var w2: float = 1.0 - w0 - w1
			if w0 < 0.0 or w1 < 0.0 or w2 < 0.0:
				continue
			var z: float = w0 * p[0].z + w1 * p[1].z + w2 * p[2].z
			var i: int = y * w + x
			if z > depth[i]:
				depth[i] = z
				image.set_pixel(x, y, colour)


## Empty pixels next to the ice take [param colour] (a one-pixel outline).
static func _outline(image: Image, colour: Color) -> void:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var used: Rect2i = image.get_used_rect()
	if used.size == Vector2i.ZERO:
		return
	var edge: Array[Vector2i] = []
	for y in range(maxi(used.position.y - 1, 0), mini(used.end.y + 1, h)):
		for x in range(maxi(used.position.x - 1, 0), mini(used.end.x + 1, w)):
			if image.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and image.get_pixelv(q).a > 0.0:
					edge.append(Vector2i(x, y))
					break
	for e in edge:
		image.set_pixelv(e, colour)
