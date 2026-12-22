extends RefCounted
## Blue's quick movement (#231), in the manner of the attacks Dawid picked, fast and with whole turns: the run,
## the dash on the ground and in the air, the dodge on the ground and in the air. Four runs, ten of the
## others, to the right
## and as "<id>_lewo" to the left with the spear in the same hand. Loops run in place, a dash travels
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
		_bound("run_01_szybki", "Quick bounds: a short stance, the back rounded over the spear, the legs through every phase.", 4, 7,
			{"h": 24, "lean": 62, "bow": -3.2, "head": 11, "g": 13}, {"r": [[-10, -10], [-4, -12], [7, -9]], "a": [-12, -8, -3]}),
		_bound("run_02_nizej", "The same, lower: the hips nearer the ground, the legs bent more.", 4, 7,
			{"h": 20.5, "lean": 65, "bow": -3.2, "head": 10, "g": 13}, {"r": [[-10, -9], [-4, -11], [7, -8]], "a": [-9, -6, -2]}, {}, {"down": 25.0, "path": 50.0, "lift": 0.85}),
		_bound("run_03_wlocznia_wyzej", "The same with the spear up at the chest, level, aimed at the opponent.", 4, 7,
			{"h": 24, "lean": 60, "bow": -3.2, "head": 10, "g": 13}, {"r": [[-9, -3], [-1, -5], [8, -2]], "a": [-5, -1, 3]}),
		_bound("run_04_dlugie_kroki", "Long low steps, each like the last but one before a jump: the foot far out ahead, the hips sink through and drive on, the feet close over the ground.", 5, 10,
			{"h": 18.5, "lean": 60, "bow": -3.2, "head": 12, "g": 13}, {"r": [[-10, -6], [-3, -9], [8, -6]], "a": [-8, -5, -1]}, {"h": 2.0, "x": 3.0}, {"down": 26.0, "path": 51.0, "lift": 0.55, "split": 1.06}),
	]


## Brakes into the guard at [param x]: the front foot digs in, the slide shortens.
static func _dash(id: String, notes: String, phases: Array, x: float, effects: Array = [], turned: Dictionary = {}) -> Dictionary:
	var dig: Dictionary = Kit.mix({"x": x - 12, "h": 20, "lean": -4, "bow": 1, "head": 0, "r": [-6, -8], "a": 8, "g": 14, "f": [x - 12 + BRAKE_REACH, 0], "b": [x - 30, 0], "grip": true}, turned)
	return Kit.seq(id, notes, phases + [[4, dig, "out"], [6, {"x": x - 2, "f": [x - 2 + BRAKE_REACH, 0], "b": [x - 19, 0], "ring": 2.0}, "out"]],
		{"back": 8, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _dashes() -> Array[Dictionary]:
	return [
		_dash("dash_01_strzala", "Arrow: one push and he flies flat over the ground behind the point.", [
			[4, PUSH, "out"], [2, Kit.mix(FLAT, {"x": 28, "h": 26}), "snap"], [6, {"x": 104, "h": 27}, "lin"]], 132),
		_dash("dash_02_blysk", "Flash: gone, and a bolt hangs where he passed.", [
			[4, Kit.mix(PUSH, {"h": 16, "lean": 38}), "out"], [4, Kit.mix(FLAT, {"x": 118, "h": 24, "lean": 60}), "snap"]], 140,
			[{"k": "bolt_dash", "f": 4, "len": 5, "size": 1.0}]),
		_dash("dash_03_wir", "Whirl: a full turn in the flight, the spear held close round him.", [
			[4, Kit.mix(PUSH, {"yaw": -40, "r": [6, -6], "a": 6, "g": 10}), "out"],
			[3, {"x": 30, "h": 30, "lean": 34, "bow": -3, "r": [10, -6], "a": 4, "yaw": 130, "fa": [6, 25], "ba": [-18, 22]}, "snap"], [6, {"x": 96, "h": 29, "yaw": 360}, "lin"]], 124),
		_dash("dash_04_salto", "Somersault: he dives and rolls over in the air, low.", [
			[4, PUSH, "out"], [3, Kit.mix(BALL, {"x": 28, "h": 36, "flip": 80, "a": 110}), "snap"], [5, {"x": 74, "h": 41, "flip": 260, "a": 280}, "lin"], [3, {"x": 100, "h": 28, "flip": 345, "lean": 16, "bow": -3, "a": 356}, "lin"]], 126, [], {"flip": 360, "a": 368}),
		_dash("dash_05_slizg", "Slide: down on one hip and through underneath, ice left on the way.", [
			[3, PUSH, "out"], [3, {"x": 28, "h": 13, "lean": -28, "bow": 2, "head": 14, "r": [2, -8], "a": 12, "f": [59, 0], "b": [18, 0]}, "snap"],
			[8, {"x": 104, "h": 13, "lean": -32, "f": [135, 0], "b": [94, 0]}, "out"]], 132,
			[Light._ice("ice_wave", 5, {"to": [30, 0], "reach": 0.9, "s": {"steps": 8}}, 0.24, 3)]),
		_dash("dash_06_przewrot", "Roll: over the shoulder along the ground and straight up out of it.", [
			[3, Kit.mix(PUSH, {"lean": 50, "h": 20}), "out"], [3, Kit.mix(BALL, {"x": 22, "h": 25, "lean": 40, "bow": -9, "flip": 70, "a": 84}), "snap"],
			[4, {"x": 52, "h": 28, "flip": 190, "a": 204}, "lin"], [4, {"x": 82, "h": 18, "flip": 320, "a": 330}, "lin"]], 112, [], {"flip": 360, "a": 368}),
		_dash("dash_07_tyczka", "Pole: the butt end bites, he swings past the spear feet first and pulls it after him.", [
			[4, {"x": 4, "h": 24, "lean": 16, "bow": -3, "R": [16, 30], "a": 100, "g": 13, "f": [14, 0], "b": [-13, 0]}, "out"],
			[4, {"x": 34, "h": 40, "lean": -34, "bow": 3, "R": [-6, 48], "a": 118, "fa": [28, 10], "ba": [25, 16]}, "snap"],
			[5, {"x": 88, "h": 36, "lean": -38, "head": 12, "r": [-10, 4], "a": 150, "fa": [30, 10], "ba": [24, 19]}, "lin"]], 126),
		_dash("dash_08_trzy_kroki", "Three steps: each as long as a leap, too quick to count.", [
			[3, Kit.mix(PUSH, {"h": 21}), "out"],
			[3, {"x": 30, "h": 27, "lean": 42, "head": -14, "r": [-12, -5], "a": 186, "g": -11, "b": [44, 0], "f": [4, 12]}, "snap"], [3, {"x": 64, "h": 25, "f": [80, 0], "b": [40, 13]}, "snap"],
			[3, {"x": 98, "h": 26, "b": [112, 0], "f": [74, 12]}, "snap"]], 124, [], {"a": 80, "g": 11, "r": [0, 0]}),
		_dash("dash_09_od_drzewca", "Off the shaft: the butt end kicks the ground behind him and throws him forward.", [
			[4, Kit.mix(PUSH, {"h": 21, "lean": 20, "r": [-10, -13], "a": 34, "g": 13}), "out"],
			[2, {"x": 26, "h": 32, "lean": 48, "bow": -1, "head": -18, "r": [-17, -6], "a": 24, "fa": [18, 16], "ba": [-29, 12]}, "snap"],
			[7, {"x": 104, "h": 30, "lean": 44, "r": [-10, -6], "a": 6}, "lin"]], 132),
		_dash("dash_10_zygzak", "Zigzag: a low flash, a breath on the ground, and a high one; two bolts.", [
			[3, PUSH, "out"], [3, Kit.mix(FLAT, {"x": 56, "h": 22, "lean": 62}), "snap"],
			[4, Kit.mix(PUSH, {"x": 66, "h": 17, "f": [80, 0], "b": [48, 0], "head": 0}), "out"], [3, Kit.mix(FLAT, {"x": 124, "h": 40, "lean": 56}), "snap"]], 146,
			[{"k": "bolt_dash", "f": 3, "len": 4, "size": 0.8}, {"k": "bolt_dash", "f": 10, "len": 4, "size": 0.9, "seed": 4}]),
	]


## Slows down in the air and gathers himself at [param x].
static func _air_dash(id: String, notes: String, phases: Array, x: float, effects: Array = [], turned: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[5, Kit.mix(Kit.mix(Kit.AIR, {"x": x - 5, "lean": -4, "bow": 1, "a": 14, "fa": [17, 17], "ba": [3, 25], "ring": 2.0}), turned), "out"]],
		{"start": Kit.AIR, "back": 7, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _air_dashes() -> Array[Dictionary]:
	var gather: Dictionary = Kit.mix(BALL, {"x": -5, "a": 6, "r": [-10, -6]})
	return [
		_air_dash("air_dash_01_strzala", "Arrow: rolled up for a moment, then one flat line behind the point.", [
			[4, gather, "out"], [2, Kit.mix(FLAT, {"x": 26}), "snap"], [6, {"x": 100}, "lin"]], 120),
		_air_dash("air_dash_02_wir", "Whirl: a full turn on the way, knees in, the spear close round him.", [
			[4, Kit.mix(gather, {"yaw": -45, "r": [8, -6], "a": 4}), "out"], [2, {"x": 24, "yaw": 60, "lean": 30, "bow": -4}, "snap"],
			[7, {"x": 96, "yaw": 360, "lean": 22, "r": [11, -5], "fa": [6, 22], "ba": [-14, 20]}, "lin"]], 114),
		_air_dash("air_dash_03_salto", "Somersault: over forwards in one tight ball.", [
			[4, gather, "out"], [2, Kit.mix(BALL, {"x": 22, "flip": 60, "a": 72}), "snap"], [6, {"x": 88, "flip": 320, "a": 332}, "lin"]], 112, [], {"flip": 360, "a": 374}),
		_air_dash("air_dash_04_blysk", "Flash: gone, and a bolt hangs where he passed.", [
			[4, Kit.mix(gather, {"lean": 40}), "out"], [4, Kit.mix(FLAT, {"x": 112}), "snap"]], 130,
			[{"k": "bolt_dash", "f": 4, "len": 5, "size": 1.0}]),
		_air_dash("air_dash_05_smiglo", "Propeller: the spear spins behind him and drives him on.", [
			[4, Kit.mix(gather, {"r": [-9, 0], "a": 60, "g": 8}), "out"], [3, {"x": 26, "lean": 56, "bow": -1, "head": -24, "r": [-14, 6], "a": -120, "l": [16, 2], "fa": [-12, 26], "ba": [-28, 15]}, "snap"],
			[4, {"x": 64, "a": -480}, "lin"], [4, {"x": 98, "a": -700}, "lin"]], 118),
		_air_dash("air_dash_06_od_drzewca", "Off the shaft: he sets both feet against his own spear and kicks away from it.", [
			[4, {"x": -4, "lean": -6, "bow": -4, "r": [-9, -8], "a": 82, "g": 10, "fa": [-8, 13], "ba": [-10, 17]}, "out"],
			[2, {"x": 26, "lean": 52, "bow": 0, "head": -20, "r": [-15, -5], "a": 30, "fa": [-20, 26], "ba": [-26, 20]}, "snap"], [6, {"x": 98, "lean": 46, "a": 8}, "lin"]], 116),
		_air_dash("air_dash_07_nogami_naprzod", "Feet first: thrown out long, the spear drawn along behind.", [
			[4, Kit.mix(gather, {"lean": 10}), "out"], [2, {"x": 26, "lean": -54, "bow": 3, "head": 22, "r": [-8, 10], "a": 164, "fa": [31, 7], "ba": [27, 13]}, "snap"],
			[6, {"x": 98, "lean": -60}, "lin"]], 116),
		_air_dash("air_dash_08_dwa_obroty", "Twice round: two turns like a drill, the spear stands along him.", [
			[4, Kit.mix(gather, {"yaw": -45, "r": [4, 0], "a": 50}), "out"], [2, {"x": 22, "lean": 44, "bow": -1, "head": -10, "r": [9, 9], "a": 42, "yaw": 90, "fa": [-14, 28], "ba": [-20, 24]}, "snap"],
			[8, {"x": 104, "yaw": 720}, "lin"]], 122),
		_air_dash("air_dash_09_od_lodu", "Off the ice: a crystal opens under his feet and he kicks off it.", [
			[4, Kit.mix(gather, {"lean": 34, "bow": -5, "fa": [-14, 14], "ba": [-18, 18]}), "out"], [2, Kit.mix(FLAT, {"x": 26}), "snap"], [6, {"x": 104}, "lin"]], 122,
			[Light._ice("ice_crystal", 2, {"air": [-28, 68]}, 0.32, 5)]),
		_air_dash("air_dash_10_beczka", "Backwards over: he leans away, rolls over backwards and still goes forward.", [
			[4, {"x": -4, "lean": -14, "bow": 3, "r": [4, 2], "a": 60, "g": 10, "fa": [18, 12], "ba": [8, 18]}, "out"], [2, Kit.mix(BALL, {"x": 22, "flip": -80, "a": -60}), "snap"],
			[6, {"x": 86, "h": 88, "flip": -320, "a": -306}, "lin"]], 110, [], {"flip": -360, "a": -346}),
	]


static func _dodge(id: String, notes: String, phases: Array, x: float = 0.0, effects: Array = []) -> Dictionary:
	return Kit.seq(id, notes, phases, {"back": 8, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _dodges() -> Array[Dictionary]:
	return [
		_dodge("dodge_01_odchylenie", "Leaning away: bent back almost flat over his knees, the blow passes above his chest.", [
			[3, {"x": 2, "h": 21, "lean": -66, "bow": 5, "head": -14, "r": [2, -9], "a": 6, "g": 12, "f": [18, 0], "b": [-9, 0]}, "snap"], [6, {"lean": -72, "h": 20}, "out"], [4, {"lean": -10, "bow": 0, "head": 0, "h": 25}, "in"]]),
		_dodge("dodge_02_obrot", "Turn: he spins off the line and back, the spear upright against him.", [
			[2, {"x": -4, "h": 25, "lean": 6, "r": [6, -2], "a": 84, "g": 11, "yaw": -40}, "out"], [6, {"x": -28, "h": 28, "yaw": -300, "f": [-18, 0], "b": [-40, 0]}, "lin"], [3, {"x": -34, "h": 23, "yaw": -360, "f": [-22, 0], "b": [-49, 0], "a": 50}, "out"]], -36),
		_dodge("dodge_03_pod_cios", "Under the blow: he drops, slips forward beneath it and is up on the other side.", [
			[3, {"x": 6, "h": 14, "lean": 58, "bow": -5, "head": -12, "r": [2, -8], "a": 3, "g": 13, "f": [24, 0], "b": [-14, 0]}, "snap"], [5, {"x": 30, "h": 14, "f": [48, 0], "b": [10, 0]}, "lin"], [4, {"x": 40, "h": 24, "lean": 20, "head": 0, "f": [52, 0], "b": [28, 0], "a": 8}, "out"]], 42),
		_dodge("dodge_04_salto_w_tyl", "Backflip: off both feet, over backwards in a ball and down again out of reach.", [
			[3, {"x": -2, "h": 18, "lean": 20, "bow": -4, "r": [2, -4], "a": 40, "g": 11}, "out"], [3, Kit.mix(BALL, {"x": -14, "h": 48, "lean": 0, "bow": 2, "flip": -90, "a": -60}), "up"],
			[4, Kit.mix(BALL, {"x": -30, "h": 50, "flip": -250, "a": -230}), "lin"], [3, {"x": -42, "h": 26, "lean": 14, "bow": -3, "head": 0, "flip": -360, "a": -346, "f": [-31, 0], "b": [-53, 0]}, "in"], [3, {"h": 20}, "out"]], -42),
		_dodge("dodge_05_przewrot", "Back roll: he sits down out of the blow, rolls over his back and stands up from it.", [
			[3, {"x": -10, "h": 17, "lean": -12, "bow": -4, "r": [6, -6], "a": 20, "g": 11, "f": [6, 0], "b": [-13, 0]}, "snap"], [4, Kit.mix(BALL, {"x": -30, "h": 24, "bow": -9, "flip": -130, "a": -110}), "lin"],
			[4, {"x": -48, "h": 27, "flip": -270, "a": -250}, "lin"], [3, {"x": -58, "h": 19, "lean": 18, "bow": -4, "head": 0, "flip": -360, "a": -346, "f": [-45, 0], "b": [-71, 0]}, "lin"]], -58),
		_dodge("dodge_06_na_wloczni", "On the spear: the butt end down, up he goes, and the blow passes under his feet.", [
			[3, {"x": 2, "h": 22, "lean": 14, "R": [11, 22], "a": 88, "g": 13}, "out"], [4, {"x": 6, "h": 54, "lean": 26, "bow": -5, "R": [6, 42], "a": 92, "fa": [6, 8], "ba": [-6, 10]}, "up"], [4, {"h": 56, "x": 7}, "out"],
			[4, {"x": 6, "h": 24, "lean": 10, "bow": -2, "R": [6, 30], "a": 80, "f": [16, 0], "b": [-5, 0]}, "down"]], 6),
		_dodge("dodge_07_blysk", "Flash: a bolt hangs where he stood, he is a step and a half back.", [
			[2, {"x": 2, "h": 22, "lean": 14, "bow": -3}, "out"], [3, {"x": -58, "h": 22, "lean": 32, "bow": -3, "head": -6, "r": [10, -5], "a": 4, "g": 12, "f": [-38, 0], "b": [-81, 0]}, "snap"], [5, {"x": -64, "f": [-44, 0], "b": [-87, 0], "ring": 2.0}, "out"]], -66,
			[{"k": "bolt_dash", "f": 2, "len": 4, "size": 0.9}]),
		_dodge("dodge_08_na_plask", "Flat: he falls into a split under the blow, one hand on the ground, and springs up.", [
			[3, {"x": -2, "h": 9, "lean": 52, "bow": -4, "head": -6, "r": [-6, 6], "a": 4, "f": [29, 0], "b": [-33, 0], "L": [21, 1]}, "snap"], [6, {"h": 8}, "out"], [4, {"h": 24, "lean": 16, "grip": true, "r": [-4, -7], "a": 12, "g": 13, "f": [14, 0], "b": [-14, 0]}, "in"]]),
		_dodge("dodge_09_sruba", "Screw: straight up in a turn over a low blow, the spear held along him.", [
			[3, {"x": -1, "h": 18, "lean": 14, "bow": -4, "r": [6, -4], "a": 70, "g": 11, "yaw": -45}, "out"], [5, {"x": -6, "h": 58, "lean": 6, "bow": -4, "r": [5, -2], "a": 86, "yaw": 250, "fa": [10, 10], "ba": [2, 13]}, "up"],
			[5, {"x": -12, "h": 27, "yaw": 660, "lean": 8, "fa": [8, 26], "ba": [-8, 26]}, "down"], [3, {"x": -13, "h": 20, "yaw": 720, "f": [-2, 0], "b": [-24, 0], "a": 50}, "out"]], -14),
		_dodge("dodge_10_lodowa_zaslona", "Ice screen: he hops back and leaves ice standing where he was.", [
			[2, {"x": 2, "h": 22, "lean": 24, "bow": -4, "r": [8, -10], "a": -10, "g": 11}, "out"], [3, {"x": -22, "h": 33, "lean": -8, "bow": 2, "r": [4, 4], "a": 50, "fa": [16, 20], "ba": [4, 26]}, "snap"],
			[4, {"x": -46, "h": 24, "lean": 10, "bow": -2, "a": 30, "f": [-32, 0], "b": [-58, 0]}, "in"], [4, {"x": -50, "h": 20, "f": [-34, 0], "b": [-64, 0], "r": [-4, -8], "a": 12}, "out"]], -52,
			[Light._ice("ice_spike", 3, {"to": [14, 0]}, 0.42, 6)]),
	]


static func _air_dodge(id: String, notes: String, phases: Array, x: float = 0.0, effects: Array = []) -> Dictionary:
	return Kit.seq(id, notes, phases, {"start": Kit.AIR, "back": 7, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _air_dodges() -> Array[Dictionary]:
	return [
		_air_dodge("air_dodge_01_obrot", "Turn: one quick turn out of the line, the spear close.", [
			[2, Kit.mix(BALL, {"yaw": -40, "a": 40, "bow": -4}), "out"], [7, {"x": -14, "yaw": -320, "a": 60, "lean": 10, "fa": [8, 18], "ba": [-4, 22]}, "lin"], [3, {"yaw": -360, "a": 24}, "out"]], -16),
		_air_dodge("air_dodge_02_salto_w_tyl", "Backflip: over backwards and away.", [
			[2, {"lean": -14, "bow": 3, "r": [4, 0], "a": 40, "fa": [18, 14], "ba": [8, 20]}, "out"], [7, Kit.mix(BALL, {"x": -24, "h": 90, "flip": -270, "a": -250}), "lin"], [4, {"x": -30, "h": 84, "lean": 0, "bow": 0, "head": 0, "flip": -360, "a": -340, "fa": [12, 20], "ba": [-2, 26]}, "out"]], -32),
		_air_dodge("air_dodge_03_salto_w_przod", "Front flip: over the top of the blow.", [
			[2, Kit.mix(BALL, {"a": 40, "h": 80}), "out"], [7, {"x": 16, "h": 96, "flip": 280, "a": 296}, "lin"], [4, {"x": 22, "h": 84, "lean": 4, "bow": -1, "head": 0, "flip": 360, "a": 376, "fa": [14, 18], "ba": [-2, 24]}, "out"]], 22),
		_air_dodge("air_dodge_04_odchylenie", "Leaning away: he lies back on the air and the blow passes over his chest.", [
			[3, {"lean": -78, "bow": 5, "head": -10, "r": [4, -9], "a": 4, "g": 12, "fa": [29, 8], "ba": [22, 18]}, "snap"], [6, {"lean": -86, "h": 81}, "out"], [3, {"lean": -14, "bow": 0, "head": 0, "h": 84}, "in"]]),
		_air_dodge("air_dodge_05_wokol_drzewca", "Round the shaft: the spear upright, he whips round it twice.", [
			[2, {"lean": 4, "r": [8, 2], "a": 88, "g": 11, "yaw": -40, "fa": [8, 20], "ba": [2, 24]}, "out"], [9, {"yaw": 660, "lean": -10, "fa": [18, 18], "ba": [10, 26]}, "lin"], [3, {"yaw": 720, "a": 50, "lean": 4}, "out"]]),
		_air_dodge("air_dodge_06_blysk", "Flash: a bolt where he was, he hangs a step back.", [
			[2, Kit.mix(BALL, {"x": 2, "a": 10}), "out"], [3, {"x": -56, "lean": 30, "bow": -2, "head": -6, "r": [10, -4], "a": 4, "fa": [20, 14], "ba": [6, 24]}, "snap"], [4, {"x": -61, "ring": 2.0}, "out"]], -62,
			[{"k": "bolt_dash", "f": 2, "len": 4, "size": 0.9}]),
		_air_dodge("air_dodge_07_kula", "Ball: everything pulled in at once, the blow finds nothing; one roll and he opens again.", [
			[2, Kit.mix(BALL, {"lean": 40, "bow": -9, "a": 14}), "snap"], [7, {"flip": 330, "a": 344, "h": 83}, "lin"], [3, {"flip": 360, "a": 374, "lean": 10, "bow": -2, "head": 0, "fa": [16, 16], "ba": [-6, 24]}, "out"]]),
		_air_dodge("air_dodge_08_smiglo", "Propeller: he leans back behind a spear that spins in front of him.", [
			[2, {"x": -4, "lean": -18, "bow": 2, "r": [12, 2], "a": 80, "g": 8, "fa": [16, 14], "ba": [6, 20]}, "out"], [4, {"x": -10, "lean": -26, "a": -160}, "lin"], [4, {"x": -14, "a": -400}, "lin"], [4, {"x": -16, "lean": -4, "bow": 0, "r": [2, -4], "a": -700, "g": 13}, "out"]], -18),
		_air_dodge("air_dodge_09_glowa_w_dol", "Upside down: he tips over backwards, hangs head down over the blow for a moment, and swings back up.", [
			[3, Kit.mix(BALL, {"x": -4, "h": 94, "lean": 8, "bow": 0, "flip": -165, "a": -160}), "snap"], [6, {"x": -8, "h": 98, "flip": -195, "a": -192, "fa": [8, 24], "ba": [-6, 28]}, "out"],
			[4, Kit.mix(BALL, {"x": -14, "h": 88, "flip": -340, "a": -326, "bow": -4}), "in"], [2, {"flip": -360, "a": -346, "lean": 10, "bow": -1, "head": 0}, "out"]], -16),
		_air_dodge("air_dodge_10_od_lodu", "Off the ice: a crystal opens in front of him, he kicks off it and is out of reach.", [
			[3, {"x": 4, "lean": -8, "bow": -3, "r": [-8, -6], "a": 20, "fa": [20, 12], "ba": [17, 17]}, "out"], [2, {"x": -22, "lean": -30, "bow": 2, "head": 6, "fa": [30, 10], "ba": [26, 16]}, "snap"], [5, {"x": -52, "lean": -20}, "lin"], [3, {"x": -57, "lean": 4, "bow": -1, "head": 0, "fa": [14, 18], "ba": [-2, 25]}, "out"]], -58,
			[Light._ice("ice_crystal", 2, {"air": [40, 74]}, 0.36, 8)]),
	]
