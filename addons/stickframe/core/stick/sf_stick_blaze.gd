@tool
class_name SFStickBlaze
extends RefCounted
## Fire with a drawn shape for the stick model (#43, Dawid 2026-12-22: "new cool fire effects"): a
## burning crescent along the blade's path, the same crescent cut loose and flying, a burst, a lance,
## flames running over the ground and an eruption. Not blobs: every shape is one field of heat that is
## bent by rising noise, eaten away from its cold side until only tongues are left, and painted in hard
## bands of the fire palette. It throws embers and lights the edge of the figure next to it.
##
## A kind's preset (SFStickEffect.KINDS) holds [code]blaze[/code] (the shape) and its numbers, in clip
## pixels and milliseconds. Seeded and time-based only: a bake is always the same.

## Heat from which a pixel burns, the step of one palette band, and from which it is seen as smoke.
const BURNS: float = 0.13
const BAND: float = 0.125
const SMOKES: float = 0.06
const SMOKE: Color = Color8(42, 22, 32)
## The noise that bends and eats the flames: features per pixel, and how fast it climbs (px/s).
const NOISE_FREQUENCY: float = 0.055
const CLIMB: float = 95.0
## The blade's part that burns: from this share of its length to a little past the tip.
const BLADE_FROM: float = 0.12
## Where the crescent starts it is only this much of that wide; it is full at the end of the swing.
const THIN: float = 0.12
const BLADE_TO: float = 1.16
## Tip speed (pixels a tick) from which a swing leaves fire.
const MIN_SWING: float = 3.0
## Firelight on the figure: how far it reaches (pixels), from which heat, how strong.
const LIGHT_REACH: int = 3
const LIGHT_HEAT: float = 0.45
const LIGHT: float = 0.5
const EMBER_GRAVITY: float = 210.0
const ROOM: int = 14

## The shapes in the order the C++ loop knows them.
const SHAPES: Array[String] = ["slash", "burst", "jet", "ground", "pillar"]

static var _noise: FastNoiseLite


static func draw(image: Image, figure: Image, clip: SFStickClip, view: SFStickView, e: SFStickEffect, p: Dictionary, ctx: Dictionary) -> void:
	if SFFast.is_available():
		_draw_fast(image, figure, clip, view, e, p, ctx)
		return
	_noise = _make_noise(int(ctx[&"seed"]))
	var iw: int = image.get_width()
	var ih: int = image.get_height()
	var t: float = ctx[&"t"]
	var life: float = float(p.get(&"life", 260.0))
	var warp: float = float(p.get(&"warp", 7.0)) * float(ctx[&"size"])
	var origin: Vector2 = view.to_screen(ctx[&"o"])
	var floor_y: float = view.to_screen(Vector3((ctx[&"o"] as Vector3).x, 0.0, 0.0)).y
	var shape: String = p[&"blaze"]
	var swing: Dictionary = {}
	var shift := Vector2.ZERO
	var area: Rect2i
	var frame := Transform2D.IDENTITY
	if shape == "slash":
		swing = _swing(clip, view, ctx, p, iw, ih)
		if swing.is_empty():
			return
		# Cut loose, it flies on along the aim once the swing is over, wherever the blade goes.
		var flown: float = maxf(0.0, t - float(swing[&"end"]))
		shift = view.direction_on_screen(ctx[&"f"]) * float(p.get(&"fly", 0.0)) * flown * 0.001
		area = Rect2i((swing[&"box"] as Rect2i).position + Vector2i(shift.floor()), (swing[&"box"] as Rect2i).size)
	else:
		var along: Vector2 = view.direction_on_screen(ctx[&"h"] if shape == "ground" else ctx[&"f"])
		along = along.normalized() if along.length_squared() > 1e-6 else Vector2.RIGHT
		if shape == "pillar":
			along = Vector2.RIGHT
		frame = Transform2D(along, -along.orthogonal() if along.x < 0.0 else along.orthogonal(), origin)
		area = _area(shape, p, ctx, frame)
	area = area.grow(ROOM).intersection(Rect2i(0, 0, iw, ih))
	if area.size.x <= 0 or area.size.y <= 0:
		return

	var heat := PackedFloat32Array()
	var w: int = area.size.x
	heat.resize(w * area.size.y)
	var climb: float = CLIMB * t * 0.001
	var palette: Array = SFStickFx._palette(e)
	var back: Transform2D = frame.affine_inverse()
	var smoke: bool = bool(p.get(&"smoke", true))
	var loose: float = clampf(t / life, 0.0, 1.6)
	var over: bool = bool(p.get(&"in_front", false))
	for yy in range(area.position.y, area.end.y):
		if yy > floor_y + 1.0:
			break
		for xx in range(area.position.x, area.end.x):
			var nx: float = xx - shift.x * 0.7
			var n1: float = _noise.get_noise_3d(nx, yy + climb, t * 0.06)
			var n2: float = _noise.get_noise_3d(nx + 91.0, yy + climb * 1.3, t * 0.05 + 40.0)
			var bend: float = warp * (0.35 + loose)
			var at := Vector2(xx - shift.x + n1 * bend, yy - shift.y + (n2 * 0.9 + 0.35 * loose) * bend)
			var got: Vector2 = _lookup(swing, at, t, life, iw, ih) if shape == "slash" else _shape(shape, p, ctx, back * at, t, life)
			if got.x <= 0.0:
				continue
			var a: float = got.y
			var eat: float = 0.5 + 0.75 * n2
			var v: float = got.x - 0.55 * a * a - 0.4 * a - eat * (0.12 + 0.8 * a)
			if v < SMOKES:
				continue
			heat[(yy - area.position.y) * w + xx - area.position.x] = v
			if figure.get_pixel(xx, yy).a > 0.0 and not over:
				continue
			if v >= BURNS:
				var col: Array = palette[clampi(floori((v - BURNS) / BAND), 0, palette.size() - 1)]
				image.set_pixel(xx, yy, Color8(col[0], col[1], col[2]))
			elif smoke and a > 0.35 and image.get_pixel(xx, yy).a <= 0.0:
				image.set_pixel(xx, yy, SMOKE)
	if not over:
		_light(image, figure, area, heat, palette)
	_embers(image, figure, view, p, ctx, swing, origin, floor_y, palette)


static func _make_noise(seed: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 2
	noise.fractal_gain = 0.35
	noise.frequency = NOISE_FREQUENCY
	noise.seed = seed
	return noise


## The same with the C++ loop. Its own noise each time, so several can draw at once on other threads.
static func _draw_fast(image: Image, figure: Image, clip: SFStickClip, view: SFStickView, e: SFStickEffect, p: Dictionary, ctx: Dictionary) -> void:
	var t: float = ctx[&"t"]
	var size: float = ctx[&"size"]
	var origin: Vector2 = view.to_screen(ctx[&"o"])
	var floor_y: float = view.to_screen(Vector3((ctx[&"o"] as Vector3).x, 0.0, 0.0)).y
	var shape: String = p[&"blaze"] if SHAPES.has(p[&"blaze"]) else "jet"
	var swing: Dictionary = {}
	var shift := Vector2.ZERO
	var area := Rect2i()
	var frame := Transform2D.IDENTITY
	if shape == "slash":
		swing = _swing_lines(clip, view, ctx)
		if swing.is_empty():
			return
		var flown: float = maxf(0.0, t - float(swing[&"end"]))
		shift = view.direction_on_screen(ctx[&"f"]) * float(p.get(&"fly", 0.0)) * flown * 0.001
	else:
		var along: Vector2 = view.direction_on_screen(ctx[&"h"] if shape == "ground" else ctx[&"f"])
		along = along.normalized() if along.length_squared() > 1e-6 else Vector2.RIGHT
		if shape == "pillar":
			along = Vector2.RIGHT
		frame = Transform2D(along, -along.orthogonal() if along.x < 0.0 else along.orthogonal(), origin)
		area = _area(shape, p, ctx, frame)
	var back: Transform2D = frame.affine_inverse()
	var emit: float = minf(float(ctx[&"emit"]), 1e12)
	var numbers := PackedFloat64Array([SHAPES.find(shape), t, float(p.get(&"life", 260.0)), float(p.get(&"warp", 7.0)) * size, shift.x, shift.y, floor_y,
		float(bool(p.get(&"smoke", true))), float(bool(p.get(&"in_front", false))), size, float(p.get(&"reach", 40.0)) * size, float(p.get(&"width", 20.0)) * size,
		float(p.get(&"grow_ms", 60.0)), emit, float(swing.get(&"end", 0.0)), back.x.x, back.x.y, back.y.x, back.y.y, back.origin.x, back.origin.y,
		area.position.x, area.position.y, area.size.x, area.size.y])
	var palette: Array = SFStickFx._palette(e)
	var lines: PackedFloat64Array = swing.get(&"lines", PackedFloat64Array())
	var drawn: Variant = SFFast.kernels().call(&"blaze", image.get_data(), figure.get_data(), image.get_width(), image.get_height(), numbers,
		_make_noise(int(ctx[&"seed"])), lines, lines.size() / 5, SFFast.bytes(palette), palette.size())
	if drawn == null:
		return
	SFFast.put(image, drawn)
	_embers(image, figure, view, p, ctx, swing, origin, floor_y, palette)


## The figure's edge towards the fire takes its colour.
static func _light(image: Image, figure: Image, area: Rect2i, heat: PackedFloat32Array, palette: Array) -> void:
	var w: int = area.size.x
	var bright: Array = palette[palette.size() - 2]
	var glow := Color8(bright[0], bright[1], bright[2])
	for yy in range(LIGHT_REACH, area.size.y - LIGHT_REACH):
		for xx in range(LIGHT_REACH, w - LIGHT_REACH):
			var x: int = xx + area.position.x
			var y: int = yy + area.position.y
			var own: Color = figure.get_pixel(x, y)
			if own.a <= 0.0 or own.v < 0.3:
				continue
			var z: int = yy * w + xx
			for step: Vector2i in [Vector2i(LIGHT_REACH, 0), Vector2i(-LIGHT_REACH, 0), Vector2i(0, LIGHT_REACH), Vector2i(0, -LIGHT_REACH)]:
				if heat[z + step.x + step.y * w] >= LIGHT_HEAT and figure.get_pixel(x + step.x, y + step.y).a <= 0.0:
					image.set_pixel(x, y, own.lerp(glow, LIGHT))
					break


# --- The blade's path --------------------------------------------------------------------------------

## The band the blade swept: for every pixel when it passed (ms, -1 = never) and how far out on the blade
## (0 the inner edge, 1 the tip). {} when it did not swing.
static func _swing(clip: SFStickClip, view: SFStickView, ctx: Dictionary, _p: Dictionary, iw: int, ih: int) -> Dictionary:
	var swing: Dictionary = _swing_lines(clip, view, ctx)
	if swing.is_empty():
		return {}
	var when := PackedFloat32Array()
	when.resize(iw * ih)
	when.fill(-1.0)
	var out := PackedFloat32Array()
	out.resize(iw * ih)
	var box := Rect2i()
	var lines: PackedFloat64Array = swing[&"lines"]
	for i in range(0, lines.size(), 5):
		var from := Vector2(lines[i], lines[i + 1])
		var to := Vector2(lines[i + 2], lines[i + 3])
		var dots: int = ceili(from.distance_to(to) * 1.4)
		for d in dots + 1:
			var share: float = float(d) / dots
			var at := Vector2i(from.lerp(to, share).round())
			if at.x < 0 or at.y < 0 or at.x >= iw or at.y >= ih:
				continue
			when[at.y * iw + at.x] = lines[i + 4]
			out[at.y * iw + at.x] = share
			box = Rect2i(at, Vector2i.ONE) if box.size == Vector2i.ZERO else box.expand(at)
	if box.size == Vector2i.ZERO:
		return {}
	swing.merge({&"when": when, &"out": out, &"box": box})
	return swing


## Where the burning part of the blade passed: lines (from, to, when, five numbers each), where embers
## are born, and when the swing ended. {} when it did not swing.
static func _swing_lines(clip: SFStickClip, view: SFStickView, ctx: Dictionary) -> Dictionary:
	var ms: float = 1000.0 / float(ctx[&"rate"])
	var last: float = minf(float(ctx[&"t"]), float(ctx[&"emit"]))
	var size: float = ctx[&"size"]
	var lines := PackedFloat64Array()
	var births: Array = []
	var end: float = 0.0
	var before: Array = _blade(clip, ctx, view, 0.0)
	var i: int = 1
	while (i - 1) * ms < last:
		var now: Array = _blade(clip, ctx, view, i * ms)
		var turn: float = wrapf((now[1] as Vector2).angle() - (before[1] as Vector2).angle(), -PI, PI)
		var tip0: Vector2 = before[0] + before[1]
		var tip1: Vector2 = now[0] + now[1]
		var travel: float = maxf(tip0.distance_to(tip1), absf(turn) * (now[1] as Vector2).length())
		if travel >= MIN_SWING:
			var steps: int = ceili(travel * 1.4)
			for s in steps:
				var u: float = float(s) / steps
				var born: float = (i - 1 + u) * ms
				if born > last:
					break
				var root: Vector2 = (before[0] as Vector2).lerp(now[0], u)
				var arm: Vector2 = (before[1] as Vector2).rotated(turn * u) * lerpf(1.0, (now[1] as Vector2).length() / maxf(1.0, (before[1] as Vector2).length()), u)
				var from: Vector2 = root + arm * BLADE_FROM
				var to: Vector2 = root + arm * (1.0 + (BLADE_TO - 1.0) * size)
				lines.append_array(PackedFloat64Array([from.x, from.y, to.x, to.y, born]))
				if s % 6 == 0:
					births.append([to, (tip1 - tip0) / ms * 1000.0, born])
			end = i * ms
		before = now
		i += 1
	if lines.is_empty():
		return {}
	return {&"lines": lines, &"births": births, &"end": end}


## The blade on the screen [param ms] after the start: [hand, from the hand to the tip].
static func _blade(clip: SFStickClip, ctx: Dictionary, view: SFStickView, ms: float) -> Array:
	var pose: SFStickPose = SFStickSkills._pose(clip, ctx, ms)
	var root: Vector2 = view.to_screen(pose.weapon_root())
	var reach: float = SFStickFx.TIP[clampi(int(pose.weapon), 0, SFStickFx.TIP.size() - 1)] * pose.weapon_size
	return [root, view.to_screen(pose.weapon_root() + pose.weapon_direction() * reach) - root]


## [heat, age 0-1] of the swept band at [param at].
static func _lookup(swing: Dictionary, at: Vector2, t: float, life: float, iw: int, ih: int) -> Vector2:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if x < 0 or y < 0 or x >= iw or y >= ih:
		return Vector2.ZERO
	var born: float = (swing[&"when"] as PackedFloat32Array)[y * iw + x]
	if born < 0.0:
		return Vector2.ZERO
	var u: float = (swing[&"out"] as PackedFloat32Array)[y * iw + x]
	var a: float = (t - born) / life
	# Hottest at the outer edge; the inner side is eaten first, so a crescent is left.
	var edge: float = minf(1.0, (1.0 - u) * 9.0 + 0.55)
	# Thin where the swing began, full where it ended.
	var full: float = lerpf(THIN, 1.0, pow(clampf(born / maxf(1.0, float(swing[&"end"])), 0.0, 1.0), 1.3))
	var inside: float = 1.0 - (1.0 - u) / full
	if inside <= 0.0:
		return Vector2.ZERO
	return Vector2((0.3 + 1.0 * pow(inside, 0.7)) * edge - (1.0 - inside) * a * 0.55, a)


# --- Shapes standing on their own --------------------------------------------------------------------

## Local axes: x along the aim, y up from it.
static func _area(shape: String, p: Dictionary, ctx: Dictionary, frame: Transform2D) -> Rect2i:
	var size: float = ctx[&"size"]
	var reach: float = float(p.get(&"reach", 40.0)) * size
	var wide: float = float(p.get(&"width", 20.0)) * size
	var r: Rect2
	match shape:
		"burst":
			r = Rect2(-reach * 1.4, -reach * 1.4, reach * 2.8, reach * 2.8)
		"ground":
			r = Rect2(-4.0, -2.0, reach + 8.0, wide * 1.6)
		"pillar":
			r = Rect2(-wide * 1.6, -2.0, wide * 3.2, reach * 1.2)
		_:
			r = Rect2(-4.0, -wide, reach * 1.1 + 4.0, wide * 2.0)
	return Rect2i(frame * r)


## [heat, age 0-1] of [param shape] at local point [param q].
static func _shape(shape: String, p: Dictionary, ctx: Dictionary, q: Vector2, t: float, life: float) -> Vector2:
	var size: float = ctx[&"size"]
	var reach: float = float(p.get(&"reach", 40.0)) * size
	var wide: float = float(p.get(&"width", 20.0)) * size
	var grow: float = float(p.get(&"grow_ms", 60.0))
	match shape:
		"burst":
			# Spikes of uneven length round a white core that opens into a ring.
			var angle: float = q.angle()
			var spike: float = 0.62 + 0.75 * absf(_noise.get_noise_2d(cos(angle) * 34.0, sin(angle) * 34.0)) + 0.25 * _noise.get_noise_2d(cos(angle) * 90.0 + 50.0, sin(angle) * 90.0)
			var open: float = 1.0 - exp(-t / grow)
			var u: float = q.length() / maxf(1.0, reach * spike * open)
			if u >= 1.0:
				return Vector2.ZERO
			var a: float = t / life
			var hole: float = clampf((a * 1.5 - u) * 1.6, 0.0, 1.0)
			return Vector2(1.45 * (1.0 - u * u * u) - hole, a)
		"jet":
			# A lance: thin at the hand, thickest behind its point, let go from the hand on.
			var tip: float = reach * (1.0 - exp(-t / grow))
			var s: float = q.x / maxf(1.0, tip)
			if s <= 0.0 or s >= 1.0:
				return Vector2.ZERO
			var half: float = wide * 0.5 * (0.22 + 0.78 * s) * sqrt(1.0 - pow(s, 5.0)) * (0.85 + 0.3 * sin(q.x * 0.35 - t * 0.05))
			var u: float = absf(q.y) / maxf(0.5, half)
			if u >= 1.0:
				return Vector2.ZERO
			return Vector2(1.4 * (1.0 - u * u), t / life * (1.35 - 0.6 * s))
		"ground":
			# A front running over the floor, its tongues higher and higher, each burning on where it stood up.
			var speed: float = reach / maxf(1.0, grow)
			var since: float = t - q.x / speed
			if q.x < 0.0 or q.x > reach or since < 0.0 or q.y < -1.0:
				return Vector2.ZERO
			var far: float = q.x / reach
			var tongue: float = 0.35 + 1.1 * absf(_noise.get_noise_2d(q.x * 1.7, 300.0)) + 0.35 * far
			var up: float = minf(1.0, since / 50.0) * (1.0 - 0.35 * clampf(since / life, 0.0, 1.0))
			var u: float = q.y / maxf(1.0, wide * tongue * up)
			if u >= 1.0:
				return Vector2.ZERO
			return Vector2(1.4 * (1.0 - u * u), since / life)
		"pillar":
			var emit: float = minf(float(ctx[&"emit"]), life)
			var tall: float = reach * (1.0 - exp(-t / grow))
			var v: float = q.y / maxf(1.0, tall)
			if v >= 1.0 or q.y < -1.0:
				return Vector2.ZERO
			var half: float = wide * 0.5 * (0.7 + 0.5 * exp(-q.y / 7.0) - 0.4 * v) * sqrt(1.0 - v * v)
			var u: float = absf(q.x + sin(q.y * 0.11 - t * 0.02) * 3.0 * size) / maxf(0.5, half)
			if u >= 1.0:
				return Vector2.ZERO
			# Cut off at the foot when it stops: the rest flies up.
			var off: float = maxf(0.0, t - emit) / 160.0
			return Vector2(1.45 * (1.0 - u * u) * (1.0 - 0.35 * v), t / life * 0.45 + off * (1.4 - v))
	return Vector2.ZERO


# --- Embers ------------------------------------------------------------------------------------------

## Single glowing pixels thrown off the fire: they fly on, fall, cool and go out.
static func _embers(image: Image, figure: Image, view: SFStickView, p: Dictionary, ctx: Dictionary, swing: Dictionary, origin: Vector2, floor_y: float, palette: Array) -> void:
	var seed: int = ctx[&"seed"]
	var size: float = ctx[&"size"]
	var births: Array = swing.get(&"births", [])
	var f: Vector2 = view.direction_on_screen(ctx[&"f"])
	for i in int(p.get(&"count", 16)):
		var born: float = SFStickSkills._hr(seed, i + 0.2, 0.0, 70.0)
		var at: Vector2 = origin
		var a: float = SFStickSkills._hr(seed, i + 0.4, 0.0, TAU)
		var v: Vector2 = Vector2.from_angle(a) * SFStickSkills._hr(seed, i + 0.6, 40.0, 190.0) * size
		if not births.is_empty():
			var from: Array = births[int(SFStickSkills._h(seed, i + 0.1) * births.size()) % births.size()]
			at = from[0]
			born = from[2]
			v = (from[1] as Vector2) * SFStickSkills._hr(seed, i + 0.3, 0.06, 0.16) + v * 0.3
		elif String(p[&"blaze"]) == "jet":
			v = f * SFStickSkills._hr(seed, i + 0.3, 80.0, 420.0) * size + v * 0.35
		elif String(p[&"blaze"]) in ["ground", "pillar"]:
			var reach: float = float(p.get(&"reach", 40.0)) * size
			if String(p[&"blaze"]) == "ground":
				var share: float = SFStickSkills._h(seed, i + 0.5)
				at += view.direction_on_screen(ctx[&"h"]) * reach * share
				born = share * float(p.get(&"grow_ms", 60.0))
			v = Vector2(v.x * 0.4, -absf(v.y) - 60.0 * size)
		var age: float = (float(ctx[&"t"]) - born) * 0.001
		var life: float = SFStickSkills._hr(seed, i + 0.8, 0.18, 0.5)
		if age < 0.0 or age > life:
			continue
		var slow: float = (1.0 - exp(-age * 3.0)) / 3.0
		var spot: Vector2 = at + v * slow + Vector2(0.0, EMBER_GRAVITY * age * age * 0.5)
		var px := Vector2i(spot.round())
		if spot.y > floor_y or not Rect2i(Vector2i.ZERO, image.get_size()).has_point(px) or figure.get_pixelv(px).a > 0.0:
			continue
		var col: Array = palette[clampi(roundi((1.0 - age / life) * 5.0) + 1, 0, palette.size() - 1)]
		image.set_pixelv(px, Color8(col[0], col[1], col[2]))
