@tool
class_name SFSpacing
extends RefCounted
## Spacing charts (#15): where each drawn inbetween sits between two keys, as a share of the way
## (0 = this key, 1 = the next one), like the chart an animator marks on a key drawing (ツメ指示,
## Richard Williams' charts). A key with [member SFKey.spacing] = [constant SFEasing.CHART] keeps
## its chart in [member SFKey.spacing_chart]; the presets fill that chart:
## - halves towards the next key (1/2, 1/4, 1/8...): the inbetweens close to the next key sit at
##   1/2, 3/4, 7/8 of the way, the rest evenly before them (slows into the next key);
## - halves towards this key: the mirror (leaves this key slowly);
## - halves at both ends: slow out of this key and slow into the next;
## - snap: almost all the motion in the last drawing.
## A chart made for one number of inbetweens is resampled when the keys move (the hand-made shape
## is kept as well as the new count allows).

const FAVOUR_START: StringName = &"start"
const FAVOUR_END: StringName = &"end"
const FAVOUR_BOTH: StringName = &"both"
## Deepest halving offered (1/16).
const MAX_DEPTH: int = 4


## Drawn inbetweens between a key and the next [param span] frames later, on [param hold]s.
static func inbetween_count(span: int, hold: int) -> int:
	return maxi(ceili(float(span) / float(maxi(hold, 1))) - 1, 0)


## Share of the way (raw, by frames) of drawn inbetween [param k] (1-based).
static func raw_time(k: int, span: int, hold: int) -> float:
	return clampf(float(k * maxi(hold, 1)) / float(maxi(span, 1)), 0.0, 1.0)


## The chart of a halving preset for [param n] inbetweens: [param favour] which key the drawings
## crowd towards, [param depth] how many halvings (1 = 1/2, 2 = 1/4, 3 = 1/8, 4 = 1/16).
static func halves(favour: StringName, depth: int, n: int) -> PackedFloat32Array:
	depth = clampi(depth, 1, MAX_DEPTH)
	if n <= 0:
		return PackedFloat32Array()
	if favour == FAVOUR_BOTH:
		var left: int = n / 2
		var right: int = n / 2
		var out := PackedFloat32Array()
		for p: float in halves(FAVOUR_START, depth, left):
			out.append(p * 0.5)
		if n % 2 == 1:
			out.append(0.5)
		for p: float in halves(FAVOUR_END, depth, right):
			out.append(0.5 + p * 0.5)
		return out
	# Towards the end: the last m drawings at 1 - 1/2, 1 - 1/4 ..., the rest evenly before them.
	var m: int = mini(depth, n)
	var first: float = 1.0 - pow(0.5, 1)
	var rest: int = n - m
	var chart := PackedFloat32Array()
	for k in range(1, rest + 1):
		chart.append(first * float(k) / float(rest + 1))
	for j in range(1, m + 1):
		chart.append(1.0 - pow(0.5, j))
	if favour == FAVOUR_START:
		var mirrored := PackedFloat32Array()
		for i in range(chart.size() - 1, -1, -1):
			mirrored.append(1.0 - chart[i])
		return mirrored
	return chart


## Almost all the motion in the last drawing: the inbetweens creep (1/32, 1/16, 1/8, 1/4 of the way).
static func snap(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in range(1, n + 1):
		out.append(pow(0.5, n + 2 - k))
	return out


## The chart of an inbetween mode of [SFEasing] (even, smooth, ease in/out) for [param n]
## inbetweens on [param hold]s over [param span] frames.
static func of_mode(mode: StringName, n: int, span: int, hold: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in range(1, n + 1):
		out.append(SFEasing.apply(mode, raw_time(k, span, hold)))
	return out


## The chart [param key] uses to the next key [param span] frames later: its own chart (resampled
## to the current number of inbetweens) or the one of its inbetween mode.
static func chart_of(key: SFKey, span: int) -> PackedFloat32Array:
	var n: int = inbetween_count(span, key.hold)
	if key.spacing == SFEasing.CHART:
		return resample(key.spacing_chart, n)
	return of_mode(SFEasing.mode_of(key, &""), n, span, key.hold)


## [param chart] for [param n] inbetweens: the same when the count matches, else read off the
## curve the chart draws (so a hand-made shape survives keys moving).
static func resample(chart: PackedFloat32Array, n: int) -> PackedFloat32Array:
	if chart.size() == n:
		return chart.duplicate()
	var out := PackedFloat32Array()
	for k in range(1, n + 1):
		out.append(_curve(chart, float(k) / float(n + 1)))
	return out


## Share of the way at raw time [param t] (by frames) with [param chart] on [param hold]s over
## [param span] frames: exactly the chart on the drawn inbetweens, a straight line between them.
static func map(chart: PackedFloat32Array, t: float, span: int, hold: int) -> float:
	t = clampf(t, 0.0, 1.0)
	var prev_t: float = 0.0
	var prev_p: float = 0.0
	for k in range(1, chart.size() + 1):
		var kt: float = raw_time(k, span, hold)
		var kp: float = chart[k - 1]
		if t <= kt:
			return lerpf(prev_p, kp, (t - prev_t) / maxf(kt - prev_t, 1e-9))
		prev_t = kt
		prev_p = kp
	return lerpf(prev_p, 1.0, (t - prev_t) / maxf(1.0 - prev_t, 1e-9))


## A chart cleaned up: inside 0..1 and in order (a dragged tick can't pass its neighbours).
static func tidy(chart: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var last: float = 0.0
	for p: float in chart:
		last = clampf(maxf(p, last), 0.0, 1.0)
		out.append(last)
	return out


## The chart read as a curve over evenly spread times (endpoints 0 and 1).
static func _curve(chart: PackedFloat32Array, t: float) -> float:
	var m: int = chart.size()
	if m == 0:
		return t
	var x: float = t * float(m + 1)
	var i: int = clampi(floori(x), 0, m)
	var a: float = 0.0 if i == 0 else chart[i - 1]
	var b: float = 1.0 if i >= m else chart[i]
	return lerpf(a, b, x - float(i))
