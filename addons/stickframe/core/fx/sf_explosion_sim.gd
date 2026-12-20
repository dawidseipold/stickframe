@tool
class_name SFExplosionSim
extends RefCounted
## A simulated explosion (docs/FX.md §4, issue #34): a 2D fluid on a grid in the picture plane
## (stable fluids: semi-Lagrangian advection, a pressure projection, buoyancy and vorticity
## confinement), carrying fuel, heat and soot. Fuel poured at the source burns where it is hot,
## heats and expands the gas (the blast) and leaves soot; hot gas rises and curls like real fire,
## soot drifts and thins out. [method render] shades heat and soot into the flat colour bands of
## the pixel look. Runtime-safe and deterministic: one step per tick, seeded randomness.
##
## Grid coordinates: x across (0 = left edge of [member SFExplosionSettings.area]), y up from the
## ground (row 0). The source is at the bottom centre.

var settings: SFExplosionSettings
var tick: int = -1
var size: Vector2i

## Velocity (cells per tick), heat, fuel and soot per cell, row-major from the ground up.
var vel_x := PackedFloat32Array()
var vel_y := PackedFloat32Array()
var heat := PackedFloat32Array()
var fuel := PackedFloat32Array()
var soot := PackedFloat32Array()

var _pressure := PackedFloat32Array()
var _divergence := PackedFloat32Array()
var _expand := PackedFloat32Array()
var _scratch := PackedFloat32Array()
var _scratch2 := PackedFloat32Array()
var _lumps := PackedFloat32Array()


func _init(s: SFExplosionSettings = null) -> void:
	settings = s if s != null else SFExplosionSettings.new()
	reset()


## Starts again from still air.
func reset() -> void:
	var s: SFExplosionSettings = settings
	size = Vector2i(maxi(ceili(s.area.x / s.cell_size), 8), maxi(ceili(s.area.y / s.cell_size), 8))
	var n: int = size.x * size.y
	for f: PackedFloat32Array in [vel_x, vel_y, heat, fuel, soot, _pressure, _divergence, _expand, _scratch, _scratch2]:
		f.resize(n)
		f.fill(0.0)
	# Pockets of fuel in the source, fixed by the seed.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "lumps"])
	_lumps.resize(n)
	for i in n:
		_lumps[i] = rng.randf()
	for pass_i in 3:
		_blur(_lumps)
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
	_expand.fill(0.0)
	if tick < s.burst_ticks:
		_pour(rng)
	_burn()
	_forces(rng)
	_project()
	_advect_velocity()
	_project()
	_advect(heat)
	_advect(fuel)
	_advect(soot)
	var keep_heat: float = 1.0 - s.cooling
	var keep_soot: float = 1.0 - s.soot_fade
	for i in heat.size():
		heat[i] *= keep_heat
		soot[i] *= keep_soot


## Whether anything is left to draw.
func is_alive() -> bool:
	if tick < settings.burst_ticks:
		return true
	for i in heat.size():
		if heat[i] >= settings.heat_stops[0] or soot[i] >= settings.smoke_threshold:
			return true
	return false


## The explosion now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the source on the ground at [param origin] (pixels). [param facing] -1 turns it round.
## Draw it on twos by running to [method shown_tick] of the tick on screen.
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1) -> Image:
	var s: SFExplosionSettings = settings
	var image := Image.create_empty(image_size.x, image_size.y, false, Image.FORMAT_RGBA8)
	var cells_per_px: float = pixel_size / s.cell_size
	var stops: int = mini(s.heat_stops.size(), s.colours.size())
	# Only the pixels over cells with something in them are looked at.
	var live: Rect2i = _live_cells()
	if live.size == Vector2i.ZERO:
		return image
	var px_per_cell: float = 1.0 / cells_per_px
	var left: float = origin.x + (float(live.position.x) - size.x * 0.5 - 1.0) * px_per_cell * facing
	var right: float = origin.x + (float(live.end.x) - size.x * 0.5 + 1.0) * px_per_cell * facing
	var x0: int = clampi(floori(minf(left, right)), 0, image_size.x)
	var x1: int = clampi(ceili(maxf(left, right)), 0, image_size.x)
	var y0: int = clampi(floori(origin.y - float(live.end.y + 1) * px_per_cell), 0, image_size.y)
	var y1: int = clampi(ceili(origin.y - float(live.position.y - 1) * px_per_cell), 0, image_size.y)
	for py in range(y0, y1):
		var gy: float = (origin.y - (float(py) + 0.5)) * cells_per_px - 0.5
		if gy < -0.5 or gy > size.y - 1:
			continue
		for px in range(x0, x1):
			var gx: float = (float(px) + 0.5 - origin.x) * cells_per_px * facing + size.x * 0.5 - 0.5
			if gx < -0.5 or gx > size.x - 1:
				continue
			var h: float = _sample(heat, gx, gy)
			var colour := Color(0, 0, 0, 0)
			if h >= s.heat_stops[0]:
				for j in range(stops - 1, -1, -1):
					if h >= s.heat_stops[j]:
						colour = s.colours[j]
						break
			else:
				var d: float = _sample(soot, gx, gy)
				if d >= s.smoke_threshold:
					colour = s.smoke_colour if d >= s.rim_threshold else s.smoke_rim
			if colour.a > 0.0:
				image.set_pixel(px, py, colour)
	return image


## The simulation tick shown at [param t] when drawn on twos ([member SFExplosionSettings.step_ticks]).
static func shown_tick(t: int, s: SFExplosionSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## Cells holding visible heat or soot (empty when nothing shows).
func _live_cells() -> Rect2i:
	var s: SFExplosionSettings = settings
	var lo := Vector2i(size.x, size.y)
	var hi := Vector2i(-1, -1)
	var h0: float = s.heat_stops[0] * 0.8
	var s0: float = s.smoke_threshold * 0.8
	for y in size.y:
		for x in size.x:
			var i: int = y * size.x + x
			if heat[i] >= h0 or soot[i] >= s0:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if hi.x < 0:
		return Rect2i()
	return Rect2i(lo, hi - lo + Vector2i.ONE)


## The area the whole simulation can cover, in pixels relative to the source on the ground
## (y down, like images): a bake canvas this big clips nothing (docs/FX.md §4).
static func get_bounds(s: SFExplosionSettings, pixel_size: float) -> Rect2:
	var w: float = s.area.x / pixel_size
	var h: float = s.area.y / pixel_size
	return Rect2(-w * 0.5, -h, w, h)


# --- Inside ---------------------------------------------------------------------------------------

func _index(x: int, y: int) -> int:
	return y * size.x + x


## Fuel, heat and an outward push in the source.
func _pour(rng: RandomNumberGenerator) -> void:
	var s: SFExplosionSettings = settings
	var r: float = s.source_radius / s.cell_size
	var cx: float = size.x * 0.5
	var speed: float = s.burst_speed / s.cell_size
	for y in range(0, mini(ceili(r) + 1, size.y)):
		for x in range(maxi(floori(cx - r), 0), mini(ceili(cx + r) + 1, size.x)):
			var d := Vector2(float(x) + 0.5 - cx, float(y) + 0.5)
			var t: float = d.length() / r
			if t >= 1.0:
				continue
			var i: int = _index(x, y)
			var lump: float = lerpf(1.0, clampf((_lumps[i] - 0.5) * 6.0 + 1.0, 0.0, 2.0), s.lumpiness)
			fuel[i] += s.fuel_rate * (1.0 - t * t) * lump
			heat[i] = maxf(heat[i], 1.0 + rng.randf() * 0.5)
			var out: Vector2 = d.normalized() if d.length() > 0.01 else Vector2.UP
			out.y = absf(out.y) + 0.25
			out = out.normalized() * speed * (1.0 - 0.6 * t) * (0.7 + 0.6 * lump * 0.5)
			vel_x[i] += out.x
			vel_y[i] += out.y
			_expand[i] += s.expansion * 0.5 * (1.0 - t)


## Hot fuel burns: heat, soot and expansion.
func _burn() -> void:
	var s: SFExplosionSettings = settings
	for i in fuel.size():
		var f: float = fuel[i]
		if f <= 0.0 or heat[i] < 0.4:
			continue
		var b: float = minf(f, s.burn_rate * (1.0 + f))
		fuel[i] = f - b
		heat[i] = minf(heat[i] + b * s.heat, 6.0)
		soot[i] += b * s.soot
		_expand[i] += b * s.expansion


## Buoyancy, soot weight, flicker and vorticity confinement.
func _forces(rng: RandomNumberGenerator) -> void:
	var s: SFExplosionSettings = settings
	var lift: float = s.buoyancy / s.cell_size
	var weight: float = s.soot_weight / s.cell_size
	var jitter: float = s.flicker / s.cell_size
	var wind: Vector2 = s.wind / s.cell_size
	for i in heat.size():
		var h: float = heat[i]
		vel_y[i] += lift * minf(h, 3.0) - weight * soot[i]
		if h > 0.3:
			vel_x[i] += rng.randf_range(-jitter, jitter) * minf(h, 2.0)
			vel_y[i] += rng.randf_range(-jitter, jitter) * minf(h, 2.0)
		elif soot[i] > 0.05:
			vel_x[i] += wind.x * 0.05
			vel_y[i] += wind.y * 0.05
	if s.curl <= 0.0:
		return
	var w: PackedFloat32Array = _scratch
	w.fill(0.0)
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var i: int = _index(x, y)
			w[i] = (vel_y[i + 1] - vel_y[i - 1] - vel_x[i + size.x] + vel_x[i - size.x]) * 0.5
	for y in range(2, size.y - 2):
		for x in range(2, size.x - 2):
			var i: int = _index(x, y)
			var gx: float = (absf(w[i + 1]) - absf(w[i - 1])) * 0.5
			var gy: float = (absf(w[i + size.x]) - absf(w[i - size.x])) * 0.5
			var len: float = sqrt(gx * gx + gy * gy) + 1e-5
			vel_x[i] += s.curl * (gy / len) * w[i]
			vel_y[i] -= s.curl * (gx / len) * w[i]


## Makes the flow keep its volume except where burning gas expands (Gauss-Seidel on the pressure).
func _project() -> void:
	var s: SFExplosionSettings = settings
	var sx: int = size.x
	for y in size.y:
		for x in sx:
			var i: int = _index(x, y)
			var r: float = vel_x[i + 1] if x + 1 < sx else vel_x[i]
			var l: float = vel_x[i - 1] if x > 0 else vel_x[i]
			var u: float = vel_y[i + sx] if y + 1 < size.y else vel_y[i]
			var d: float = vel_y[i - sx] if y > 0 else -vel_y[i]  # the ground reflects
			_divergence[i] = (r - l + u - d) * 0.5 - _expand[i]
	_pressure.fill(0.0)
	for k in s.pressure_passes:
		for y in size.y:
			for x in sx:
				var i: int = _index(x, y)
				var p_r: float = _pressure[i + 1] if x + 1 < sx else 0.0
				var p_l: float = _pressure[i - 1] if x > 0 else 0.0
				var p_u: float = _pressure[i + sx] if y + 1 < size.y else 0.0
				var p_d: float = _pressure[i - sx] if y > 0 else _pressure[i]
				_pressure[i] = (p_r + p_l + p_u + p_d - _divergence[i]) * 0.25
	for y in size.y:
		for x in sx:
			var i: int = _index(x, y)
			var p_r: float = _pressure[i + 1] if x + 1 < sx else 0.0
			var p_l: float = _pressure[i - 1] if x > 0 else 0.0
			var p_u: float = _pressure[i + sx] if y + 1 < size.y else 0.0
			var p_d: float = _pressure[i - sx] if y > 0 else _pressure[i]
			vel_x[i] -= (p_r - p_l) * 0.5
			vel_y[i] -= (p_u - p_d) * 0.5
		# Nothing goes into the ground.
	for x in sx:
		vel_y[x] = maxf(vel_y[x], 0.0)


func _advect_velocity() -> void:
	var nx: PackedFloat32Array = _scratch
	var ny: PackedFloat32Array = _scratch2
	for y in size.y:
		for x in size.x:
			var i: int = _index(x, y)
			var bx: float = float(x) - vel_x[i]
			var by: float = float(y) - vel_y[i]
			nx[i] = _sample(vel_x, bx, by)
			ny[i] = _sample(vel_y, bx, by)
	for i in vel_x.size():
		vel_x[i] = nx[i]
		vel_y[i] = ny[i]


func _advect(field: PackedFloat32Array) -> void:
	var out: PackedFloat32Array = _scratch
	for y in size.y:
		for x in size.x:
			var i: int = _index(x, y)
			out[i] = _sample(field, float(x) - vel_x[i], float(y) - vel_y[i])
	for i in field.size():
		field[i] = out[i]


## Bilinear sample at cell coordinates (outside the grid: the nearest edge, nothing below ground).
func _sample(field: PackedFloat32Array, x: float, y: float) -> float:
	x = clampf(x, 0.0, size.x - 1.001)
	y = clampf(y, 0.0, size.y - 1.001)
	var x0: int = int(x)
	var y0: int = int(y)
	var fx: float = x - x0
	var fy: float = y - y0
	var i: int = y0 * size.x + x0
	var a: float = lerpf(field[i], field[i + 1], fx)
	var b: float = lerpf(field[i + size.x], field[i + size.x + 1], fx)
	return lerpf(a, b, fy)


func _blur(field: PackedFloat32Array) -> void:
	var out: PackedFloat32Array = _scratch
	for y in size.y:
		for x in size.x:
			var sum: float = 0.0
			var count: int = 0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var xx: int = x + ox
					var yy: int = y + oy
					if xx >= 0 and xx < size.x and yy >= 0 and yy < size.y:
						sum += field[yy * size.x + xx]
						count += 1
			out[_index(x, y)] = sum / count
	for i in field.size():
		field[i] = out[i]
