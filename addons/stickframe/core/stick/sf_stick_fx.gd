@tool
class_name SFStickFx
extends RefCounted
## The stick model's motion effects, the old v44 way (#228): the steel trail behind a moving weapon
## (v44 `fieldInput` ribbons + `cpuFlow` + `filter18`) and the jagged body smears of fast limbs
## (v44 `edge17`). Ported from the prototype's code; drawn on top of SFStickRaster's figure, in the
## view's screen space, so they work from any side. Played by the Simple workspace and the bake.

## v44 `physicsDefaults` (curve = tangent smoothing %, life = trail life in ms, width %, pulse %).
const CURVE: float = 0.88
## v44's trail life (ms) when the effect doesn't set one.
const TRAIL_LIFE_MS: float = 125.0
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
## How far around its joints the body can have pixels (line radius and the head), stick pixels.
const SMEAR_MARGIN: float = 8.0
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
	var fires: Array[SFStickEffect] = []
	var waves: Array[SFStickEffect] = []
	var skills: Array[SFStickEffect] = []
	for e in clip.effects:
		if SFStickSkills.is_skill(e.kind):
			# Skills burn and flicker on for a moment after they stop.
			if frame >= e.frame and frame < e.end_frame(length) + SFStickSkills.after_frames(e, clip.rate):
				skills.append(e)
		# A fire wave's flames burn on for a moment after its front stops.
		elif e.kind == &"fire_wave" and frame >= e.frame and frame < e.end_frame(length) + ceili(WAVE_AFTER_MS * clip.rate / 1000.0):
			waves.append(e)
		elif e.is_on(frame, length):
			if e.kind == &"weapon_trail":
				trails.append(e)
			elif e.kind == &"body_smear":
				smears.append(e)
			elif e.kind == &"fire_trail":
				fires.append(e)
	if trails.is_empty() and smears.is_empty() and fires.is_empty() and waves.is_empty() and skills.is_empty():
		return
	var figure: Image = image.duplicate() if not fires.is_empty() or not waves.is_empty() or not skills.is_empty() else null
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
		trail(image, hist, elapsed_ms, view, e, frame)
	for e in fires:
		fire(image, figure, hist, elapsed_ms, (start * 1000.0 / clip.rate + elapsed_ms) * 0.001, view, e, frame)
	for e in waves:
		fire_wave(image, figure, clip, frame, extra_ms, view, e)
	for e in skills:
		SFStickSkills.draw(image, figure, clip, frame, extra_ms, view, e)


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


## v44 `curve18`: Hermite path of the emitter from drawing m+1 to drawing m (newest first), as numbers:
## start, way, tangent at both ends (four each: x, y, angle, reach), then its time.
static func _path_numbers(hist: Array, m: int, view: SFStickView, amount: float) -> PackedFloat64Array:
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
	var out := PackedFloat64Array()
	for part: PackedFloat32Array in [a, d, l, r]:
		for v in part:
			out.append(v)
	out.append(dt)
	return out


static func _path(hist: Array, m: int, view: SFStickView, amount: float) -> Callable:
	var numbers: PackedFloat64Array = _path_numbers(hist, m, view, amount)
	var a: PackedFloat64Array = numbers.slice(0, 4)
	var d: PackedFloat64Array = numbers.slice(4, 8)
	var l: PackedFloat64Array = numbers.slice(8, 12)
	var r: PackedFloat64Array = numbers.slice(12, 16)
	var dt: float = numbers[16]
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
		return {&"x": x, &"y": y, &"dx": dx, &"dy": dy, &"c": c, &"s": s, &"r": rr, &"vx": vx, &"vy": vy, &"speed": Vector2(vx, vy).length(), &"tx": x + c * rr, &"ty": y + s * rr}


## [the weapon's paths back in time as numbers, each with the age it starts at; how many], while the
## weapon stays the same and younger than [param window_ms].
static func _segments(hist: Array, view: SFStickView, elapsed_ms: float, window_ms: float) -> Array:
	var out := PackedFloat64Array()
	var count: int = 0
	var age: float = elapsed_ms
	while count + 1 < hist.size() and age < window_ms:
		if (hist[count + 1][0] as SFStickPose).weapon != (hist[0][0] as SFStickPose).weapon:
			break
		out.append_array(_path_numbers(hist, count, view, CURVE))
		out.append(age)
		age += hist[count + 1][1]
		count += 1
	return [out, count]


static func trail(image: Image, hist: Array, elapsed_ms: float, view: SFStickView, e: SFStickEffect, at: int = 0) -> void:
	if hist.size() < 2:
		return
	var w: int = (hist[0][0] as SFStickPose).weapon
	var threshold: float = e.threshold if e.threshold > 0.0 else THRESHOLD[w]
	var life: float = e.life_ms if e.life_ms > 0.0 else TRAIL_LIFE_MS
	var width: float = 100.0 * e.size_at(at)
	var ink: Array = CLEAVER_INK if w == SFStickPose.Weapon.CLEAVER else STEEL_INK
	if e.color.a > 0.0:
		ink = [_rgb(e.color.darkened(0.6)), _rgb(e.color.darkened(0.3)), _rgb(e.color)]
	if SFFast.is_available():
		var numbers := PackedFloat64Array([life, threshold, RADIUS[w], SPAN[w], width, float(w == SFStickPose.Weapon.CLEAVER), CURVE])
		var segments: Array = _segments(hist, view, elapsed_ms, life)
		if segments[1] > 0:
			SFFast.put(image, SFFast.kernels().call(&"trail", image.get_data(), image.get_width(), image.get_height(), segments[0], segments[1], numbers, SFFast.bytes(ink)))
		return
	var data: Array = []  # [x, y, dx, dy, speed, age_s, radius]
	var age: float = elapsed_ms
	var m: int = 0
	while m + 1 < hist.size() and age < life:
		if (hist[m + 1][0] as SFStickPose).weapon != w:
			break
		var dt: float = hist[m + 1][1]
		var path: Callable = _path(hist, m, view, CURVE)
		var speed: float = maxf(maxf(path.call(0.0)[&"speed"], path.call(0.5)[&"speed"]), path.call(1.0)[&"speed"])
		var steps: int = mini(520, ceili(speed * dt / 410.0) + 1)
		if speed > threshold and age < life:
			for k in steps + 1:
				var t: float = 1.0 - float(k) / steps
				var a: float = age + dt * (1.0 - t)
				if a >= life:
					break
				var q: Dictionary = path.call(t)
				if q[&"speed"] <= threshold:
					continue
				var power: float = clampf((q[&"speed"] - threshold) / (threshold * 0.95), 0.0, 1.0)
				var cross: float = absf(q[&"vx"] * q[&"s"] - q[&"vy"] * q[&"c"]) / maxf(q[&"speed"], 1.0)
				var radius: float = RADIUS[w] * width / 100.0
				var span: float = q[&"r"] * cross * SPAN[w] * width / 100.0
				var intensity: float = 1.0 - a / life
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
		var value: float = (1.0 - s[5] * 1000.0 / life) * sqrt(clampf((s[4] - threshold) / (0.95 * threshold), 0.0, 1.0))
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


# --- Fire trail (v44 fieldInput flames / cpuFlow heat / firePalette) ------------------------------

## v44's flame colours, coolest first.
const FIRE_PALETTE: Array = [[180, 28, 8], [240, 49, 7], [255, 91, 9], [255, 145, 8], [255, 197, 17], [255, 228, 70], [255, 249, 163]]
## How long flames live behind the blade (ms), as in v44.
const FIRE_WINDOW_MS: float = 360.0
## Flame strength at size 1: red's skills in v44 (fire 0.82 × flames 62 %).
const FIRE_ENERGY: float = 0.51


## A still blade: the emitter where it is, not moving.
static func _still_path(pose: SFStickPose, view: SFStickView) -> Callable:
	var e: PackedFloat32Array = _emitter(pose, view)
	var c: float = cos(e[2])
	var sn: float = sin(e[2])
	return func(_t: float) -> Dictionary:
		return {&"x": e[0], &"y": e[1], &"dx": 0.0, &"dy": 0.0, &"c": c, &"s": sn, &"r": e[3], &"vx": 0.0, &"vy": 0.0, &"speed": 0.0, &"tx": e[0] + c * e[3], &"ty": e[1] + sn * e[3]}


## v44 fieldInput's flames along the blade between [param age_start] and its end, born at clip
## time [param seconds] minus their age. Appends [x, y, speed, age, radius, vx, vy, life, turb].
static func _emit_flames(out: Array, path: Callable, age_start: float, dt: float, seconds: float, energy: float, quick: bool) -> void:
	if energy <= 0.0:
		return
	var speed: float = maxf(maxf(path.call(0.0)[&"speed"], path.call(0.5)[&"speed"]), path.call(1.0)[&"speed"])
	var end: float = minf(FIRE_WINDOW_MS, age_start + dt)
	var sampling: float = clampf(750.0 / maxf(1.0, speed), 0.17, 10.0)
	var ms: float = age_start
	while ms < end:
		var q: Dictionary = path.call(1.0 - (ms - age_start) / dt)
		var birth: float = seconds - ms * 0.001
		for l in 14:
			var u: float = 0.23 + 0.77 * l / 13.0
			var sd: float = l * 37.18 + birth * 13.0
			var x: float = q[&"x"] + q[&"c"] * q[&"r"] * u
			var y: float = q[&"y"] + q[&"s"] * q[&"r"] * u
			var vx: float = q[&"dx"] * (1.0 - u) + q[&"vx"] * u
			var vy: float = q[&"dy"] * (1.0 - u) + q[&"vy"] * u
			var heat: float = energy
			var wave: float = sin(sd + sin(birth * 10.0 + l * 0.9)) + cos(birth * 18.0 - l * 0.73)
			var turbulence: float = sin(sd * 0.35 + birth * 4.0) * 0.68 + sin(birth * 11.0 - l * 0.87) * 0.32
			var life_s: float = clampf((0.165 + 0.054 * wave) * (0.72 + 0.36 * heat) / (1.0 + 0.00052 * minf(1800.0, speed)), 0.072, 0.35)
			if quick:
				life_s *= 0.32
			if ms * 0.001 >= life_s:
				continue
			var r: float = (2.65 + heat * 1.39 + wave * 0.48) * (0.78 if l == 13 else 1.0) * (0.64 + 0.36 * minf(1.0, heat))
			out.append([x, y, Vector2(vx, vy).length(), ms * 0.001, r, vx, vy, life_s, turbulence])
		ms += sampling


## Flames licking along the weapon and streaming off it when it swings (v44's fire on red's
## cleaver). [param size] of the effect scales the fire's strength (1 = red's skills in v44);
## its colour, when set, replaces the flame colours (dark to light).
static func fire(image: Image, figure: Image, hist: Array, elapsed_ms: float, seconds: float, view: SFStickView, e: SFStickEffect, at: int = 0) -> void:
	if hist.is_empty():
		return
	var energy: float = FIRE_ENERGY * e.size_at(at)
	if SFFast.is_available():
		# The blade as it is now, then its path back in time.
		var still: PackedFloat32Array = _emitter(hist[0][0], view)
		var numbers := PackedFloat64Array([still[0], still[1], still[2], still[3], 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, maxf(1.0, elapsed_ms), 0.0])
		var segments: Array = _segments(hist, view, elapsed_ms, FIRE_WINDOW_MS)
		numbers.append_array(segments[0])
		var palette: Array = _palette(e)
		SFFast.put(image, SFFast.kernels().call(&"fire", image.get_data(), figure.get_data(), image.get_width(), image.get_height(), numbers, int(segments[1]) + 1,
			PackedFloat64Array([energy, seconds, FIRE_WINDOW_MS, CURVE]), SFFast.bytes(palette), palette.size()))
		return
	var flames: Array = []
	var w: int = (hist[0][0] as SFStickPose).weapon
	# Licks on the blade as it is now.
	_emit_flames(flames, _still_path(hist[0][0], view), 0.0, maxf(1.0, elapsed_ms), seconds, energy, false)
	var age: float = elapsed_ms
	var m: int = 0
	while m + 1 < hist.size() and age < FIRE_WINDOW_MS:
		if (hist[m + 1][0] as SFStickPose).weapon != w:
			break
		var dt: float = hist[m + 1][1]
		_emit_flames(flames, _path(hist, m, view, CURVE), age, dt, seconds, energy, false)
		age += dt
		m += 1
	_raster_flames(image, figure, flames, _palette(e))


## The flame colours of [param e]: v44's, or dark to white through the effect's own colour.
static func _palette(e: SFStickEffect) -> Array:
	if e.color.a <= 0.0:
		return FIRE_PALETTE
	var out: Array = []
	for k in FIRE_PALETTE.size():
		var t: float = float(k) / (FIRE_PALETTE.size() - 1)
		out.append(_rgb(e.color.darkened(0.55 * (1.0 - t * 2.0)) if t < 0.5 else e.color.lerp(Color.WHITE, (t - 0.5) * 1.5)))
	return out


## v44 cpuFlow's heat for [param flames] ([x, y, speed, age, radius, vx, vy, life, turb]: they
## drift, rise and shrink as they cool), softened by filter18 and drawn in [param palette] on
## pixels the figure doesn't cover (steel ink stays unless the fire is at its hottest).
static func _raster_flames(image: Image, figure: Image, flames: Array, palette: Array) -> void:
	if flames.is_empty():
		return
	if SFFast.is_available():
		var rows := PackedFloat64Array()
		for f: Array in flames:
			rows.append_array(PackedFloat64Array(f))
		SFFast.put(image, SFFast.kernels().call(&"flames", image.get_data(), figure.get_data(), image.get_width(), image.get_height(), rows, flames.size(),
			CURVE, SFFast.bytes(palette), palette.size()))
		return
	var iw: int = image.get_width()
	var ih: int = image.get_height()
	var field := PackedByteArray()
	field.resize(iw * ih)
	var box := Rect2i()
	var lift: float = 1.0
	for f: Array in flames:
		var a: float = f[3]
		var drag: float = (1.0 - exp(-a * 12.0)) / 12.0
		var u: float = a / f[7]
		var turb: float = f[8]
		var boost: float = minf(1.0, 380.0 / maxf(1.0, f[2])) * 0.29 * drag
		var x: float = f[0] + f[5] * boost + a * (20.0 * turb) + sin(a * 29.0 + turb * 3.0) * u * 2.7
		var y: float = f[1] + f[6] * boost - lift * (41.0 * a + 117.0 * a * a)
		var r: float = f[4] * (1.0 - 0.82 * u)
		var value: float = (1.0 - u) * (0.92 + minf(f[2] / 1800.0, 0.28))
		if r <= 0.0 or value <= 0.0:
			continue
		var x0: int = maxi(0, floori(x - r))
		var x1: int = mini(iw - 1, ceili(x + r))
		var y0: int = maxi(0, floori(y - r))
		var y1: int = mini(ih - 1, ceili(y + r))
		if x0 > x1 or y0 > y1:
			continue
		var piece := Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
		box = piece if box.size == Vector2i.ZERO else box.merge(piece)
		for yy in range(y0, y1 + 1):
			for xx in range(x0, x1 + 1):
				var v: float = value * (1.0 - ((xx - x) * (xx - x) + (yy - y) * (yy - y)) / (r * r))
				if v > 0.0:
					var z: int = yy * iw + xx
					field[z] = maxi(field[z], mini(255, roundi(v * 255.0)))
	if box.size == Vector2i.ZERO:
		return
	_filter(field, iw, ih, CURVE, box.grow(1))
	var area: Rect2i = box.grow(1).intersection(Rect2i(0, 0, iw, ih))
	for yy in range(area.position.y, area.end.y):
		for xx in range(area.position.x, area.end.x):
			var heat: int = field[yy * iw + xx]
			if heat <= 21 or figure.get_pixel(xx, yy).a > 0.0:
				continue
			if image.get_pixel(xx, yy).a > 0.0 and heat <= 226:
				continue
			var col: Array = palette[mini(palette.size() - 1, floori(heat / 37.0))]
			image.set_pixel(xx, yy, Color8(col[0], col[1], col[2]))


# --- Fire wave (a skill built on v44's flames) -----------------------------------------------------

## How fast the wave's front flies (screen pixels per second at size 1) and how tall it is.
const WAVE_SPEED: float = 260.0
const WAVE_HALF_HEIGHT: float = 15.0
const WAVE_FLAMES_ACROSS: int = 17
## A new row of flames every this many ms while the front flies.
const WAVE_ROW_MS: float = 6.0
## How long flames burn on after the front stops (ms).
const WAVE_AFTER_MS: float = 450.0


## A straight wave of v44 fire: its front leaves the anchor (where it was on the effect's first
## frame) along the strike (or the fixed angle), flies for the effect's length, and leaves rows
## of flames across its path that rise, drift and cool exactly like v44's flames. Seen through
## [param view], so it flies in depth when the strike does.
static func fire_wave(image: Image, figure: Image, clip: SFStickClip, frame: int, extra_ms: float, view: SFStickView, e: SFStickEffect) -> void:
	var t: float = (frame - e.frame) * 1000.0 / clip.rate + extra_ms
	if t < 0.0:
		return
	var size: float = e.size_at(frame)
	var start: Vector2 = view.to_screen(SFStickEffect.start_point(clip, e))
	var dir3: Vector3 = SFStickEffect.direction(clip, e, e.frame)
	var dir: Vector2 = view.direction_on_screen(dir3)
	if dir.length_squared() < 1e-6:
		dir = Vector2.RIGHT
	var flat: float = dir.length()
	dir = dir.normalized()
	var across := Vector2(-dir.y, dir.x)
	var speed: float = WAVE_SPEED * size * flat
	var travel_ms: float = e.length * 1000.0 / clip.rate if e.length > 0 else INF
	var flames: Array = []
	var b: float = 0.0
	var energy: float = FIRE_ENERGY * size
	while b <= minf(t, travel_ms):
		var age: float = (t - b) * 0.001
		var front: Vector2 = start + dir * speed * b * 0.001
		# The band grows a little as the wave flies.
		var half: float = WAVE_HALF_HEIGHT * size * (0.55 + 0.45 * minf(1.0, b / 120.0))
		for l in WAVE_FLAMES_ACROSS:
			var u: float = (float(l) / (WAVE_FLAMES_ACROSS - 1)) * 2.0 - 1.0
			var sd: float = l * 37.18 + b * 0.013 + float(e.rng_seed) * 7.31
			var wave: float = sin(sd + sin(b * 0.01 + l * 0.9)) + cos(b * 0.018 - l * 0.73)
			var turb: float = sin(sd * 0.35 + b * 0.004) * 0.68 + sin(b * 0.011 - l * 0.87) * 0.32
			var life_s: float = clampf((0.2 + 0.06 * wave) * (0.72 + 0.36 * energy) * (1.0 - 0.35 * absf(u)), 0.08, 0.42)
			if age >= life_s:
				continue
			var p: Vector2 = front + across * half * u * (0.85 + 0.15 * sin(sd))
			var v: Vector2 = dir * speed * 0.35
			var r: float = (2.65 + energy * 1.39 + wave * 0.48) * (1.25 - 0.45 * absf(u)) * size
			flames.append([p.x, p.y, v.length(), age, r, v.x, v.y, life_s, turb])
		b += WAVE_ROW_MS
	_raster_flames(image, figure, flames, _palette(e))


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
	if SFFast.is_available():
		var joints := PackedFloat64Array()
		for g: Array in stations:
			joints.append_array(PackedFloat64Array(g))
		var tones: Array[PackedByteArray] = SFStickRaster.shades(color)
		SFFast.put(image, SFFast.kernels().call(&"smear", image.get_data(), image.get_width(), image.get_height(), joints, stations.size(),
			PackedFloat64Array([PULSE * e.size, time_ms, SMEAR_OUT, SMEAR_IN, SMEAR_MARGIN]), tones[0] + tones[1]))
		return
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
	# Only the body's pixels smear: look around the figure, not the whole canvas (a zoomed-out
	# stage is a big canvas).
	var reach := Rect2(Vector2(stations[0][0], stations[0][1]), Vector2.ZERO)
	for g: Array in stations:
		reach = reach.expand(Vector2(g[0], g[1]))
	var area: Rect2i = Rect2i(reach.grow(SMEAR_MARGIN)).intersection(Rect2i(0, 0, w, h))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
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
