@tool
class_name SFStickFx
extends RefCounted
## The stick model's motion effects, the old v44 way (#228): the steel trail behind a moving weapon
## (v44 `fieldInput` ribbons + `cpuFlow` + `filter18`) and the jagged body smears of fast limbs
## (v44 `edge17`). Ported from the prototype's code; drawn on top of SFStickRaster's figure, in the
## view's screen space, so they work from any side. Played by the Simple workspace and the bake.

## v44 `physicsDefaults` (curve = tangent smoothing %, life = trail life in ms, width %, pulse %).
const CURVE: float = 0.88
const LIFE_MS: float = 125.0
const PULSE: float = 0.9
## Per weapon kind (v44 `w`): speed threshold (px/s), tip distance, ribbon radius, ribbon span.
const THRESHOLD: PackedFloat32Array = [270.0, 390.0, 535.0, 325.0, 310.0, 470.0]
const TIP: PackedFloat32Array = [0.0, 26.0, 34.0, 56.0, 13.0, 6.0]
const RADIUS: PackedFloat32Array = [3.35, 2.4, 2.7, 3.8, 6.1, 2.9]
const SPAN: PackedFloat32Array = [0.0, 0.52, 0.56, 0.22, 0.37, 0.45]
## Trail ink: cleaver levels (darkest first) and the other weapons'.
const CLEAVER_INK: Array = [[14, 11, 20], [42, 22, 32], [86, 34, 32]]
const STEEL_INK: Array = [[0, 0, 0], [0, 0, 0], [19, 19, 24]]
## Body smears: how far edges stretch back and bite in (v44 `edgeOut`, `edgeIn`).
const SMEAR_OUT: float = 7.0
const SMEAR_IN: float = 2.0
## How far back in time the history is read (ms).
const HISTORY_MS: float = 400.0


## Draws the clip's effects that are on at [param frame] into [param image] (the figure drawn
## through [param view]). [param elapsed_ms] = time since the drawing on screen appeared.
static func apply(image: Image, clip: SFStickClip, frame: int, view: SFStickView, extra_ms: float = 0.0) -> void:
	if clip == null or clip.effects.is_empty():
		return
	var length: int = clip.get_length_frames()
	var trails: Array[SFStickEffect] = []
	var smears: Array[SFStickEffect] = []
	for e in clip.effects:
		if e.is_on(frame, length):
			if e.kind == &"weapon_trail":
				trails.append(e)
			elif e.kind == &"body_smear":
				smears.append(e)
	if trails.is_empty() and smears.is_empty():
		return
	var hist: Array = history(clip, frame)
	# Time since the drawing on screen appeared: trails fade during a hold.
	var start: int = frame
	var shown: SFStickPose = SFStickTiming.pose_at(clip, frame)
	while start > 0 and SFStickTiming.pose_at(clip, start - 1) == shown:
		start -= 1
	var elapsed_ms: float = (frame - start) * 1000.0 / clip.rate + extra_ms
	for e in smears:
		smear(image, hist, frame * 1000.0 / clip.rate + elapsed_ms, view, clip.color, e)
	for e in trails:
		trail(image, hist, elapsed_ms, view, e)


## The drawings up to [param frame], newest first: [pose, duration ms]. Holds are one drawing.
static func history(clip: SFStickClip, frame: int) -> Array:
	var out: Array = []
	var ms_per_frame: float = 1000.0 / clip.rate
	var f: int = frame
	var total: float = 0.0
	while f >= 0 and total < HISTORY_MS:
		var pose: SFStickPose = SFStickTiming.pose_at(clip, f)
		var start: int = f
		while start > 0 and SFStickTiming.pose_at(clip, start - 1) == pose:
			start -= 1
		var end: int = f + 1
		if out.is_empty():
			end = start + 1
			while end < length_of(clip) and SFStickTiming.pose_at(clip, end) == pose:
				end += 1
		var ms: float = maxf((end - start) * ms_per_frame, 1.0)
		out.append([pose, ms])
		if out.size() > 1:
			total += ms
		f = start - 1
	return out


static func length_of(clip: SFStickClip) -> int:
	return clip.get_length_frames()


# --- Weapon trail (v44 fieldInput / cpuFlow / filter18) ------------------------------------------

## The weapon as v44's emitter on the screen: [x, y, angle (rad), tip distance].
static func _emitter(pose: SFStickPose, view: SFStickView) -> PackedFloat32Array:
	var w: int = pose.weapon
	if w == SFStickPose.Weapon.NONE:
		var hand: Vector2 = view.to_screen(pose.points[6])
		return PackedFloat32Array([hand.x, hand.y, 0.0, 0.0])
	var root: Vector2 = view.to_screen(pose.weapon_root())
	var dir: Vector2 = view.direction_on_screen(pose.weapon_direction())
	var angle: float = atan2(dir.y, dir.x) if dir.length_squared() > 1e-8 else deg_to_rad(pose.weapon_angle)
	return PackedFloat32Array([root.x, root.y, angle, TIP[w] * pose.weapon_size * dir.length()])


## v44 `curve18`: Hermite path of the emitter from drawing m+1 to drawing m (newest first).
static func _path(hist: Array, m: int, view: SFStickView, amount: float) -> Callable:
	var point := func(i: int) -> PackedFloat32Array: return _emitter(hist[i][0], view)
	var same := func(i: int, k: int) -> bool: return (hist[i][0] as SFStickPose).weapon == (hist[k][0] as SFStickPose).weapon
	var a: PackedFloat32Array = point.call(m + 1)
	var b: PackedFloat32Array = point.call(m)
	var has_p: bool = m + 2 < hist.size() and same.call(m + 2, m + 1)
	var has_n: bool = m >= 1 and same.call(m - 1, m)
	var dt: float = hist[m + 1][1]
	var diff := func(x: float, y: float, i: int) -> float: return atan2(sin(x - y), cos(x - y)) if i == 2 else x - y
	var tangent := func(v: float, u: float) -> float:
		if v == 0.0 or v * u <= 0.0:
			return v * (1.0 - amount)
		return v + amount * (2.0 * v * u / (v + u) - v)
	var d := PackedFloat32Array()
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	var pp: PackedFloat32Array = point.call(m + 2) if has_p else PackedFloat32Array()
	var nn: PackedFloat32Array = point.call(m - 1) if has_n else PackedFloat32Array()
	for i in 4:
		var v: float = diff.call(b[i], a[i], i)
		d.append(v)
		l.append(tangent.call(v, diff.call(a[i], pp[i], i) * dt / hist[m + 2][1]) if has_p else v)
		r.append(tangent.call(v, diff.call(nn[i], b[i], i) * dt / hist[m][1]) if has_n else v)
	return func(t: float) -> Dictionary:
		var u: float = 1.0 - t
		var at := func(i: int) -> float: return a[i] + d[i] * t * t * (3.0 - 2.0 * t) + l[i] * t * u * u - r[i] * t * t * u
		var vel := func(i: int) -> float: return (6.0 * t * u * d[i] + u * (1.0 - 3.0 * t) * l[i] + t * (3.0 * t - 2.0) * r[i]) * 1000.0 / dt
		var x: float = at.call(0)
		var y: float = at.call(1)
		var c: float = cos(at.call(2))
		var s: float = sin(at.call(2))
		var rr: float = at.call(3)
		var dx: float = vel.call(0)
		var dy: float = vel.call(1)
		var vx: float = dx + vel.call(3) * c - rr * vel.call(2) * s
		var vy: float = dy + vel.call(3) * s + rr * vel.call(2) * c
		return {&"c": c, &"s": s, &"r": rr, &"vx": vx, &"vy": vy, &"speed": Vector2(vx, vy).length(), &"tx": x + c * rr, &"ty": y + s * rr}


static func trail(image: Image, hist: Array, elapsed_ms: float, view: SFStickView, e: SFStickEffect) -> void:
	if hist.size() < 2:
		return
	var w: int = (hist[0][0] as SFStickPose).weapon
	var threshold: float = THRESHOLD[w]
	var width: float = 100.0 * e.size
	var data: Array = []  # [x, y, dx, dy, speed, age_s, radius]
	var age: float = elapsed_ms
	var m: int = 0
	while m + 1 < hist.size() and age < LIFE_MS:
		if (hist[m + 1][0] as SFStickPose).weapon != w:
			break
		var dt: float = hist[m + 1][1]
		var path: Callable = _path(hist, m, view, CURVE)
		var speed: float = maxf(maxf(path.call(0.0)[&"speed"], path.call(0.5)[&"speed"]), path.call(1.0)[&"speed"])
		var steps: int = mini(520, ceili(speed * dt / 410.0) + 1)
		if speed > threshold and age < LIFE_MS:
			for k in steps + 1:
				var t: float = 1.0 - float(k) / steps
				var a: float = age + dt * (1.0 - t)
				if a >= LIFE_MS:
					break
				var q: Dictionary = path.call(t)
				if q[&"speed"] <= threshold:
					continue
				var power: float = clampf((q[&"speed"] - threshold) / (threshold * 0.95), 0.0, 1.0)
				var cross: float = absf(q[&"vx"] * q[&"s"] - q[&"vy"] * q[&"c"]) / maxf(q[&"speed"], 1.0)
				var radius: float = RADIUS[w] * width / 100.0
				var span: float = q[&"r"] * cross * SPAN[w] * width / 100.0
				var intensity: float = 1.0 - a / LIFE_MS
				var pulse: float = 1.0 + 0.22 * sin(16.0 * intensity + q[&"c"] * 2.0) + 0.18 * cos(8.0 * intensity + q[&"s"] * 3.0)
				if w == SFStickPose.Weapon.CLEAVER:
					var ww: float = span * (0.15 + 0.34 * intensity) * pulse
					data.append([q[&"tx"], q[&"ty"], q[&"c"] * ww, q[&"s"] * ww, q[&"speed"], a / 1000.0, radius * 0.68])
					if cross > 0.38 and power > 0.15:
						var off: float = (ww + 4.4) * (0.18 + 0.82 * intensity * sqrt(power))
						data.append([q[&"tx"] - off * q[&"c"], q[&"ty"] - off * q[&"s"], q[&"c"] * 1.6, q[&"s"] * 1.6, q[&"speed"], a / 1000.0, 1.08])
				else:
					data.append([q[&"tx"], q[&"ty"], q[&"c"] * span, q[&"s"] * span, q[&"speed"], a / 1000.0, radius])
		age += dt
		m += 1
	if data.is_empty():
		return
	var iw: int = image.get_width()
	var ih: int = image.get_height()
	var field := PackedByteArray()
	field.resize(iw * ih)
	var box := Rect2i()
	for s: Array in data:
		var value: float = (1.0 - s[5] * 1000.0 / LIFE_MS) * sqrt(clampf((s[4] - threshold) / (0.95 * threshold), 0.0, 1.0))
		var r: float = s[6] * (0.23 + 0.82 * value)
		var dx: float = -s[2] * (0.18 + 0.82 * value)
		var dy: float = -s[3] * (0.18 + 0.82 * value)
		var x: float = s[0]
		var y: float = s[1]
		var dd: float = maxf(0.0001, dx * dx + dy * dy)
		var x0: int = maxi(0, floori(minf(x, x + dx) - r))
		var x1: int = mini(iw - 1, ceili(maxf(x, x + dx) + r))
		var y0: int = maxi(0, floori(minf(y, y + dy) - r))
		var y1: int = mini(ih - 1, ceili(maxf(y, y + dy) + r))
		if x0 > x1 or y0 > y1 or r <= 0.0:
			continue
		var piece := Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
		box = piece if box.size == Vector2i.ZERO else box.merge(piece)
		for yy in range(y0, y1 + 1):
			for xx in range(x0, x1 + 1):
				var t: float = clampf(((xx - x) * dx + (yy - y) * dy) / dd, 0.0, 1.0)
				var ex: float = xx - x - dx * t
				var ey: float = yy - y - dy * t
				var v: float = value * (1.0 - (ex * ex + ey * ey) / (r * r))
				if v > 0.0:
					var z: int = yy * iw + xx
					field[z] = maxi(field[z], mini(255, roundi(v * 255.0)))
	_filter(field, iw, ih, CURVE, box.grow(1))
	var ink: Array = CLEAVER_INK if w == SFStickPose.Weapon.CLEAVER else STEEL_INK
	if e.color.a > 0.0:
		ink = [_rgb(e.color.darkened(0.6)), _rgb(e.color.darkened(0.3)), _rgb(e.color)]
	var area: Rect2i = box.grow(1).intersection(Rect2i(0, 0, iw, ih))
	for yy in range(area.position.y, area.end.y):
		for xx in range(area.position.x, area.end.x):
			var v: int = field[yy * iw + xx]
			if v <= 18 or image.get_pixel(xx, yy).a > 0.0:
				continue
			var col: Array = []
			if w == SFStickPose.Weapon.CLEAVER:
				if v > 148:
					col = ink[0]
				elif v > 78:
					col = ink[1]
				elif v > 36:
					col = ink[2]
			else:
				col = ink[0] if v > 166 else (ink[1] if v > 74 else ink[2])
			if not col.is_empty():
				image.set_pixel(xx, yy, Color8(col[0], col[1], col[2]))


static func _rgb(c: Color) -> Array:
	return [c.r8, c.g8, c.b8]


## v44 `filter18`: a 3x3 blur blended in by [param amount], inside [param area].
static func _filter(field: PackedByteArray, w: int, h: int, amount: float, area: Rect2i) -> void:
	var src: PackedByteArray = field.duplicate()
	var a: Rect2i = area.intersection(Rect2i(1, 1, w - 2, h - 2))
	for y in range(a.position.y, a.end.y):
		for x in range(a.position.x, a.end.x):
			var z: int = y * w + x
			var b: float = (4 * src[z] + 2 * (src[z - w] + src[z + w] + src[z - 1] + src[z + 1]) + src[z - w - 1] + src[z + w + 1] + src[z - w + 1] + src[z + w - 1]) / 16.0
			field[z] = roundi(src[z] + amount * (b - src[z]))


# --- Body smear (v44 edge17) ---------------------------------------------------------------------

static func smear(image: Image, hist: Array, time_ms: float, view: SFStickView, color: Color, e: SFStickEffect) -> void:
	if hist.size() < 2:
		return
	var f: SFStickPose = hist[0][0]
	var a: SFStickPose = hist[1][0]
	var b: SFStickPose = hist[2][0] if hist.size() > 2 else a
	var dt: float = hist[1][1]
	var last: float = hist[2][1] if hist.size() > 2 else dt
	var stations: Array = []
	for i in SFStickRig.COUNT:
		var p: Vector2 = view.to_screen(f.points[i])
		var pa: Vector2 = view.to_screen(a.points[i])
		var pb: Vector2 = view.to_screen(b.points[i])
		stations.append([p.x, p.y, (p.x - pa.x) * 1000.0 / dt, (p.y - pa.y) * 1000.0 / dt, (pa.x - pb.x) * 1000.0 / last, (pa.y - pb.y) * 1000.0 / last])
	var w: int = image.get_width()
	var h: int = image.get_height()
	var src: PackedByteArray = image.get_data()
	var out: PackedByteArray = src.duplicate()
	var shades: Array[PackedByteArray] = SFStickRaster.shades(color)
	var c: PackedByteArray = shades[0]
	var d: PackedByteArray = shades[1]
	var strength: float = PULSE * e.size
	var pos := func(x: int, y: int) -> int: return 4 * (y * w + x)
	var ok := func(x: int, y: int) -> bool: return x >= 0 and x < w and y >= 0 and y < h
	var body := func(z: int) -> bool:
		return src[z + 3] > 0 and ((src[z] == c[0] and src[z + 1] == c[1] and src[z + 2] == c[2]) or (src[z] == d[0] and src[z + 1] == d[1] and src[z + 2] == d[2]))
	var filled := func(x: int, y: int) -> bool: return ok.call(x, y) and src[pos.call(x, y) + 3] > 0
	for y in h:
		for x in w:
			var z: int = 4 * (y * w + x)
			if not body.call(z):
				continue
			if filled.call(x - 1, y) and filled.call(x + 1, y) and filled.call(x, y - 1) and filled.call(x, y + 1):
				continue
			var dist: float = INF
			var st: Array = []
			var index: int = 0
			for i in stations.size():
				var g: Array = stations[i]
				var q: float = (g[0] - x) * (g[0] - x) + (g[1] - y) * (g[1] - y)
				if q < dist:
					dist = q
					st = g
					index = i
			var vx: float = st[2]
			var vy: float = st[3]
			var ux: float = st[4]
			var uy: float = st[5]
			var speed: float = Vector2(vx, vy).length()
			var power: float = clampf((speed - 120.0) / 380.0, 0.0, 1.0)
			if power == 0.0:
				continue
			var horizontal: bool = absf(vx) >= absf(vy)
			var sx: int = int(signf(vx)) if horizontal else 0
			var sy: int = 0 if horizontal else int(signf(vy))
			if not ok.call(x - sx, y - sy) or src[pos.call(x - sx, y - sy) + 3] > 0:
				continue
			var len: int = 1
			while len < 28 and ok.call(x + sx * len, y + sy * len) and body.call(pos.call(x + sx * len, y + sy * len)):
				len += 1
			if len < 3:
				continue
			var acc: float = clampf((speed - Vector2(ux, uy).length()) / 500.0, -1.0, 1.0)
			var phase: float = time_ms * 0.037 + index * 0.93
			var transverse: float = (y - st[1]) if horizontal else (x - st[0])
			var u: float = transverse + strength * (2.5 * sin(phase) + 1.4 * sin(phase * 0.61 + acc))
			var wave: float = 0.64 * cos(u * 2.31) + 0.36 * cos(u * 1.12 + phase * 0.47)
			var width: float = -0.43 - strength * (0.12 * sin(phase * 1.27) + 0.06 * acc)
			var inner: int = roundi(SMEAR_IN * power * clampf((-wave - 0.37) * 1.85, 0.0, 1.0))
			for t in mini(inner, floori(len * 0.45)):
				var qz: int = pos.call(x + t * sx, y + t * sy)
				for k in 4:
					out[qz + k] = 0
			if wave < width:
				continue
			var tail: int = roundi(SMEAR_OUT * power * clampf(0.19 + 0.79 * pow((wave - width) / (1.0 - width), 1.4) + 0.12 * acc, 0.0, 1.0))
			var slope: float = (vy if horizontal else vx) / speed
			var curve: float = clampf(((uy - vy) if horizontal else (ux - vx)) / speed, -0.65, 0.65)
			for t in range(1, tail + 1):
				var shift: int = roundi(t * (slope + 0.35 * curve * t / tail))
				var xx: int = x - t * sx - (0 if horizontal else shift)
				var yy: int = y - t * sy - (shift if horizontal else 0)
				if not ok.call(xx, yy):
					break
				var qz: int = pos.call(xx, yy)
				if src[qz + 3] > 0:
					break
				var col: PackedByteArray = d if t > tail * 0.81 else PackedByteArray([src[z], src[z + 1], src[z + 2]])
				out[qz] = col[0]
				out[qz + 1] = col[1]
				out[qz + 2] = col[2]
				out[qz + 3] = 255
	image.set_data(w, h, false, Image.FORMAT_RGBA8, out)
