extends RefCounted
## Blue's quick movement (#231), in the manner of the attacks Dawid picked, fast and with whole turns: the run,
## the dash on the ground and in the air, the dodge on the ground and in the air. Picked by Dawid 2026-12-22,
## to the right and as "<id>_lewo" to the left with the spear in the same hand. Loops run in place, a dash travels
## and never ends in an attack or a turn (docs/animation/patterns/dash.md). In the air the clip stays at one
## height. Lightning and ice only where they are the idea of the move. Key format: variant_kit.gd.
## In a flip the spear's angle on screen is a - flip.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")

## Down on the push leg, everything behind the first step.
const PUSH: Dictionary = {"x": -4, "h": 18, "lean": 34, "bow": -4, "r": [-12, -6], "a": 4, "f": [9, 0], "b": [-20, 0]}
## Flat over the ground or in the air behind the point.
const FLAT: Dictionary = {"lean": 70, "bow": -1, "head": -38, "r": [16, 4], "a": 0, "g": 13, "fa": [-22, 15], "ba": [-31, 6]}
## Rolled up small.
const BALL: Dictionary = {"lean": 28, "bow": -7, "head": 12, "r": [7, -8], "g": 11, "fa": [12, 9], "ba": [7, 11]}
const BRAKE_REACH: float = 21.0
## A running foot on the ground: where it lands ahead of the hips, how far it goes back, and its height
## (just over 0.5, below that the kit would lift it as a step).
const FOOT_DOWN: float = 23.0
const STANCE_PATH: float = 47.0
const ON_GROUND: float = 0.6
const FOOT_CLEAR: float = 1.5
## The legs of a run: "down" where the foot lands, "path" how far it goes back on the ground, "lift" how high it
## is carried and "split" how far it goes in the air (1 = a sprinter's).
const LEGS: Dictionary = {"down": FOOT_DOWN, "path": STANCE_PATH, "lift": 1.0, "split": 1.0}
## The body in one step of a run, at landing, mid-stance, push, early and late in the flight: pressed down (1)
## or thrown open (-1), and ahead of or behind its place.
const PRESS: Array[float] = [0.4, 1.0, 0.0, -1.0, -0.6]
const SURGE: Array[float] = [-0.4, -1.0, 0.5, 1.0, 0.5]
## Where in the flight its two poses are.
const FLIGHT_EARLY: float = 0.25
const FLIGHT_LATE: float = 0.75
## How far the body goes: pixels for x and h, degrees for the lean, the bow of the back, degrees for the head
## and for the point of the spear.
## The lean goes the other way: over the leg he is rounded and his hips stay under his shoulders, in the
## flight he dives. A level or hollow back over a bent leg only sticks his backside out (Dawid 2026-12-22).
const PUMP: Dictionary = {"x": 2.5, "h": 2.5, "lean": -4.0, "bow": 1.0, "head": 4.0, "a": 4.0}
## How many ticks each part comes after the hips. Together they would look stiff.
const LATE: Dictionary = {"lean": 0.7, "bow": 1.5, "head": 2.4, "a": 2.6, "arms": 1.2}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _runs() + _dashes() + _air_dashes() + _dodges() + _air_dodges():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## A run in place, after Dawid's references (2026-12-22): the back nearly level, a short stance and a long flight.
## Each foot is on the ground for [param stance] ticks, then both are off it for [param flight]. On the ground a
## foot goes back by its path (LEGS, [param legs]) evenly, so path / stance is the speed (pixels per tick) the
## game has to move him at. The legs are straight where a runner's are: the pushing one until it has left
## the ground and on behind him, the other thrown out ahead; they fold only while passing under him.
##
## The whole body runs, not only the legs: once per step it is pressed down over the landing leg and thrown
## open by the push ([param pump]), and once per stride the arms swing against the legs. It is one wave from
## the hips to the point of the spear, each part a little LATE, on smooth curves with a key on every tick.
## [param arms]: for "r", "l" and "a" the values [back, passing, ahead].
static func _bound(id: String, notes: String, stance: int, flight: int, base: Dictionary, arms: Dictionary, pump: Dictionary = {}, legs: Dictionary = {}) -> Dictionary:
	var step: int = stance + flight
	var leg: Dictionary = LEGS.merged(legs, true)
	var early: float = stance + flight * FLIGHT_EARLY
	var late: float = stance + flight * FLIGHT_LATE
	# One foot through both steps: [tick, x, height].
	# After the push: straight behind, the heel comes up, folded, the knee through under him, driven up
	# ahead, thrown out straight, down to the ground.
	var path: Array = [[0.0, leg["down"], ON_GROUND], [stance, leg["down"] - leg["path"], ON_GROUND], [early, -30.0, 8.0], [(early + late) * 0.5, -28.0, 16.0], [late, -21.0, 21.0], [step, -9.0, 18.0],
		[step + stance * 0.5, 4.0, 13.0], [step + stance, 15.0, 13.0], [step + early, 22.0, 16.0], [step + (early + late) * 0.5, 29.0, 15.0], [step + late, 31.0, 8.0]]
	for i in range(2, path.size()):
		path[i][1] *= leg["split"]
		path[i][2] *= leg["lift"]
	var force: Dictionary = PUMP.merged(pump, true)
	var press: Array = []
	var surge: Array = []
	var phases: Array[float] = [0.0, stance * 0.5, stance, early, late]
	for i in phases.size():
		press.append([phases[i], PRESS[i]])
		surge.append([phases[i], SURGE[i]])
	var keys: Array = []
	for at in step * 2 + 1:
		var p: Dictionary = base.duplicate(true)
		p["x"] = _round_curve(surge, step, at)[0] * force["x"]
		p["h"] = float(base["h"]) - _round_curve(press, step, at)[0] * force["h"]
		p["lean"] = float(base["lean"]) + _round_curve(press, step, at - LATE["lean"])[0] * force["lean"]
		p["bow"] = float(base["bow"]) - _round_curve(press, step, at - LATE["bow"])[0] * force["bow"]
		p["head"] = float(base["head"]) + _round_curve(press, step, at - LATE["head"])[0] * force["head"]
		# A foot in the air hangs from the hips; given as a place on the ground it would hold them down.
		for side: Array in [["f", "fa", 0], ["b", "ba", step]]:
			var foot: Array = _running_foot(path, stance, step, at + side[2])
			if foot[1] > ON_GROUND:
				p.erase(side[0])
				p[side[1]] = [foot[0] - p["x"], p["h"] - foot[1]]
			else:
				p[side[0]] = foot
		# The front leg is the left one: the right hand goes ahead with it, the left hand back.
		for name: String in arms:
			var swing: float = cos(PI * (at - (LATE["a"] if name == "a" else LATE["arms"])) / step) * (-1.0 if name == "l" else 1.0)
			var way: Array = arms[name]
			p[name] = [_bent(way[0][0], way[1][0], way[2][0], swing), _bent(way[0][1], way[1][1], way[2][1], swing)] if way[0] is Array else _bent(way[0], way[1], way[2], swing)
		p["a"] = float(p["a"]) + _round_curve(press, step, at - LATE["a"])[0] * force["a"]
		keys.append([at, p, "lin"])
	return {"id": id, "notes": "%s Travels %.1f px per tick." % [notes, leg["path"] / stance], "loop": true, "trail": false, "end_hold": 1, "keys": keys, "start": keys[0][1]}


## A foot at [param tick] of its [param path]: evenly back on the ground, a smooth curve through the air.
static func _running_foot(path: Array, stance: int, step: int, tick: float) -> Array:
	var at: float = fposmod(tick, step * 2)
	if at <= stance:
		return [lerpf(path[0][1], path[1][1], at / stance), ON_GROUND]
	var place: Array = _round_curve(path, step * 2, at)
	return [place[0], maxf(place[1], FOOT_CLEAR)]


## The values of a smooth closed curve through [param points] ([tick, value, ...]) at [param tick]; it repeats
## every [param period] ticks.
static func _round_curve(points: Array, period: float, tick: float) -> Array:
	var at: float = fposmod(tick, period)
	var n: int = points.size()
	var i: int = n - 1
	while i > 0 and float(points[i][0]) > at:
		i -= 1
	var from: Array = points[i]
	var to: Array = points[(i + 1) % n]
	var before: Array = points[(i - 1 + n) % n]
	var after: Array = points[(i + 2) % n]
	var length: float = fposmod(float(to[0]) - float(from[0]), period)
	var back: float = -fposmod(float(from[0]) - float(before[0]), period)
	var beyond: float = length + fposmod(float(after[0]) - float(to[0]), period)
	var out: Array = []
	for k in range(1, from.size()):
		out.append(cubic_interpolate_in_time(from[k], to[k], before[k], after[k], (at - float(from[0])) / length, length, back, beyond))
	return out


## A smooth way through [param back] (at -1), [param passing] (at 0) and [param ahead] (at 1).
static func _bent(back: float, passing: float, ahead: float, at: float) -> float:
	return passing + (ahead - back) * 0.5 * at + ((ahead + back) * 0.5 - passing) * at * at


## Both hands on the shaft and the point low ahead. The back is always rounded, never hollow.
static func _runs() -> Array[Dictionary]:
	return [
		_bound("run_02_nizej", "The same, lower: the hips nearer the ground, the legs bent more.", 4, 7,
			{"h": 20.5, "lean": 65, "bow": -3.2, "head": 10, "g": 13}, {"r": [[-10, -9], [-4, -11], [7, -8]], "a": [-9, -6, -2]}, {}, {"down": 25.0, "path": 50.0, "lift": 0.85}),
	]


## Brakes into the guard at [param x]: the front foot digs in, the slide shortens.
static func _dash(id: String, notes: String, phases: Array, x: float, effects: Array = [], turned: Dictionary = {}) -> Dictionary:
	var dig: Dictionary = Kit.mix({"x": x - 12, "h": 20, "lean": -4, "bow": 1, "head": 0, "r": [-6, -8], "a": 8, "g": 14, "f": [x - 12 + BRAKE_REACH, 0], "b": [x - 30, 0], "grip": true}, turned)
	return Kit.seq(id, notes, phases + [[4, dig, "out"], [6, {"x": x - 2, "f": [x - 2 + BRAKE_REACH, 0], "b": [x - 19, 0], "ring": 2.0}, "out"]],
		{"back": 8, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _dashes() -> Array[Dictionary]:
	return [
		_dash("dash_02_blysk", "Flash: gone, and a bolt hangs where he passed.", [
			[4, Kit.mix(PUSH, {"h": 16, "lean": 38}), "out"], [4, Kit.mix(FLAT, {"x": 118, "h": 24, "lean": 60}), "snap"]], 140,
			[{"k": "bolt_dash", "f": 4, "len": 5, "size": 1.0}]),
	]


## Slows down in the air and gathers himself at [param x].
static func _air_dash(id: String, notes: String, phases: Array, x: float, effects: Array = [], turned: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[5, Kit.mix(Kit.mix(Kit.AIR, {"x": x - 5, "lean": -4, "bow": 1, "a": 14, "fa": [17, 17], "ba": [3, 25], "ring": 2.0}), turned), "out"]],
		{"start": Kit.AIR, "back": 7, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _air_dashes() -> Array[Dictionary]:
	var gather: Dictionary = Kit.mix(BALL, {"x": -5, "a": 6, "r": [-10, -6]})
	return [
		_air_dash("air_dash_04_blysk", "Flash: gone, and a bolt hangs where he passed.", [
			[4, Kit.mix(gather, {"lean": 40}), "out"], [4, Kit.mix(FLAT, {"x": 112}), "snap"]], 130,
			[{"k": "bolt_dash", "f": 4, "len": 5, "size": 1.0}]),
	]


static func _dodge(id: String, notes: String, phases: Array, x: float = 0.0, effects: Array = []) -> Dictionary:
	return Kit.seq(id, notes, phases, {"back": 8, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _dodges() -> Array[Dictionary]:
	return [
		_dodge("dodge_07_blysk", "Flash: a bolt hangs where he stood, he is a step and a half back.", [
			[2, {"x": 2, "h": 22, "lean": 14, "bow": -3}, "out"], [3, {"x": -58, "h": 22, "lean": 32, "bow": -3, "head": -6, "r": [10, -5], "a": 4, "g": 12, "f": [-38, 0], "b": [-81, 0]}, "snap"], [5, {"x": -64, "f": [-44, 0], "b": [-87, 0], "ring": 2.0}, "out"]], -66,
			[{"k": "bolt_dash", "f": 2, "len": 4, "size": 0.9}]),
	]


static func _air_dodge(id: String, notes: String, phases: Array, x: float = 0.0, effects: Array = []) -> Dictionary:
	return Kit.seq(id, notes, phases, {"start": Kit.AIR, "back": 7, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _air_dodges() -> Array[Dictionary]:
	return [
		_air_dodge("air_dodge_06_blysk", "Flash: a bolt where he was, he hangs a step back.", [
			[2, Kit.mix(BALL, {"x": 2, "a": 10}), "out"], [3, {"x": -56, "lean": 30, "bow": -2, "head": -6, "r": [10, -4], "a": 4, "fa": [20, 14], "ba": [6, 24]}, "snap"], [4, {"x": -61, "ring": 2.0}, "out"]], -62,
			[{"k": "bolt_dash", "f": 2, "len": 4, "size": 0.9}]),
	]
