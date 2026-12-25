extends RefCounted
## Red into, out of and round in the run, and round in the walk (#43), joined to the run and the walk Dawid picked
## (red_moving.gd) in their own first drawings and at their speed. No. 1 of the starts and of both turns is the v44 clip
## (runStart, runTurn, walkTurn); there was no stop. A turn ends going the other way with the sword still in the same hand,
## so "<id>_lewo" goes on to the right. Once the body has turned, feet are given from the hips (fa, ba): ahead is where
## he faces. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Moving := preload("res://tools/variants/red_moving.gd")

const LICK: float = 0.5
## Ticks from LEAP to the landing in the run's first drawing, and how far he flies in them.
const INTO_RUN: int = 3
const LAST_FLIGHT: float = 29.0
## The picked run in the air: flat, both arms behind him, the legs thrown open.
const LEAP: Dictionary = {"h": 19.5, "lean": 78, "bow": -2, "head": 11, "r": [-18, -2], "a": 181, "l": [-19, 3], "fa": [23, 9], "ba": [-25, 6]}
## Down on the push leg, the sword already behind him.
const PUSH: Dictionary = {"x": 2, "h": 15, "lean": 58, "bow": -5, "head": 24, "r": [-16, -6], "a": 192, "l": [-14, -5], "f": [13, 0], "b": [-16, 0]}
## Behind the straight front leg that digs in, the back rounded, the sword still behind.
const DIG: Dictionary = {"h": 15, "lean": 14, "bow": -5, "head": 24, "r": [-14, -9], "a": 200, "l": [8, -12]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_starts() + _stops() + _turns() + _walk_turns())


static func _fire(effects: Array) -> Dictionary:
	return {"effects": effects, "fire": LICK, "trail": false}


## Out of the stance; [param phases] end in a LEAP with the hips at [param x], then he lands in the run.
static func _start(id: String, notes: String, phases: Array, x: float, effects: Array = [], leap: int = 3) -> Dictionary:
	var last: float = LEAP["a"]
	for phase: Array in phases:
		last = phase[1].get("a", last)
	return Red.seq(id, notes, phases + [[leap, Kit.mix(LEAP, {"x": x, "a": _near(LEAP["a"], last)}), "in"]],
		Kit.mix({"start": Red.IDLE, "home": Moving.stride(), "back": INTO_RUN, "end_x": x + LAST_FLIGHT}, _fire(effects)))


## Out of the run into the stance at [param x].
static func _stop(id: String, notes: String, phases: Array, x: float, effects: Array = [], back: int = 10) -> Dictionary:
	return Red.seq(id, notes, phases, Kit.mix({"start": Moving.stride(), "home": Red.IDLE, "back": back, "end_x": x}, _fire(effects)))


## Out of the run into the run the other way, turned by [param yaw] and [param flip] in all; the LEAP back is at [param x].
static func _turn(id: String, notes: String, phases: Array, x: float, effects: Array = [], yaw: float = 180.0, flip: float = 0.0, leap: int = 3) -> Dictionary:
	var into: Dictionary = Moving.stride()
	into["fa"] = [into["f"][0] - into["x"], into["h"] - into["f"][1]]
	into.erase("f")
	var round: Dictionary = {"yaw": yaw, "flip": flip}
	into = Kit.mix(into, Kit.mix(round, {"x": x - LAST_FLIGHT}))
	var last: float = LEAP["a"]
	for phase: Array in phases:
		last = phase[1].get("a", last)
	round["a"] = _near(LEAP["a"], last)
	into["a"] = _near(into["a"], last)
	return Red.seq(id, notes, phases + [[leap, Kit.mix(Kit.mix(LEAP, round), {"x": x}), "in"], [INTO_RUN, into, "lin"]],
		Kit.mix({"start": Moving.stride(), "back": false}, _fire(effects)))


## [param angle] in the turn that is nearest to [param last], so that the sword does not go round on the way.
static func _near(angle: float, last: float) -> float:
	return last + wrapf(angle - last, -180.0, 180.0)


static func _starts() -> Array[Dictionary]:
	return [
		_start("run_start_02_pada", "Falls: he tips forward with the sword until he has to run.", [
			[7, {"x": 6, "h": 25, "lean": 44, "bow": -4, "head": 20, "r": [2, -10], "a": 142, "l": [4, -14]}, "in"],
			[4, {"x": 24, "h": 18, "lean": 66, "bow": -4, "r": [-14, -8], "a": 186, "l": [-14, -6], "f": [38, 0], "b": [-6, 5]}, "in"]], 58),
		_start("run_start_03_wybuch", "Blast: down on the push leg, the ground goes off under it and he is gone.", [
			[6, PUSH, "out"], [2, {}]], 54, [Red.burst(8, 1.1, 5, [-14, 8]), Red.flames(8, -8, 0.8, 2)]),
		_start("run_start_04_zrzut", "Drop: he lets the sword fall off the shoulder behind him and goes with the pull of it.", [
			[4, {"x": -3, "h": 25, "lean": -10, "bow": 0, "head": 26, "r": [-6, 10], "a": 140, "l": [6, -10]}, "out"],
			[4, Kit.mix(PUSH, {"r": [-17, -6], "a": 199}), "in"], [2, {}]], 50, [Red.slash(4, 5, 4, 0.9)]),
		_start("run_start_05_obrot", "Turn: once round himself, the sword draws a ring and throws him into the run.", [
			[4, {"x": 0, "h": 20, "lean": 28, "bow": -4, "head": 18, "yaw": 20, "r": [-15, -5], "a": 188, "l": Red.FREE_HAND, "f": [10, 0], "b": [-9, 0]}, "out"],
			[4, {"x": 12, "h": 22, "lean": 20, "bow": -2, "yaw": 200, "r": [-19, -2], "a": 183, "fa": [8, 21], "ba": [-9, 21]}, "lin"],
			[4, {"x": 28, "h": 17, "lean": 56, "bow": -4, "yaw": 360, "r": [-17, -4], "a": 188, "fa": [-14, 16], "ba": [13, 13]}, "lin"]], 62, [Red.slash(4, 8, 3, 1.1)]),
		_start("run_start_06_salto", "Somersault: over his own head out of the stance, and he comes out of it running.", [
			[4, Kit.mix(PUSH, {"h": 17, "lean": 34, "r": [-10, 4], "a": 160}), "out"],
			[5, {"x": 26, "h": 42, "lean": 30, "bow": -5, "head": 24, "flip": 190, "r": [6, 9], "a": 140, "l": [6, 6], "fa": [14, 8], "ba": [10, 12]}, "lin"],
			[4, {"x": 54, "h": 22, "lean": 60, "bow": -4, "head": 16, "flip": 360, "r": [-15, -5], "a": 180, "l": [-14, 0], "fa": [16, 14], "ba": [-14, 14]}, "lin"]], 82, [Red.slash(4, 9, 6)]),
		_start("run_start_07_sprinter", "Sprinter: the free hand on the ground, still for a moment, then everything at once.", [
			[7, {"x": 2, "h": 17, "lean": 84, "bow": -6, "head": 30, "r": [-13, 2], "a": 170, "l": [6, -14], "f": [9, 0], "b": [-15, 0]}, "out"], [5, {"h": 18}], ], 60, [Red.burst(12, 0.7, 3, [-13, 5])]),
		_start("run_start_08_zamach", "Swing: the sword falls forward off the shoulder and through under him to the back, the body dives after it.", [
			[3, {"x": -2, "h": 27, "lean": -8, "r": [4, 12], "a": 96, "l": [3, 11]}, "out"],
			[5, {"x": 6, "h": 26, "lean": 34, "bow": -4, "head": 20, "r": [8, 0], "a": -76, "l": Red.FREE_HAND, "f": [18, 0], "b": [-9, 0]}, "in"],
			[3, {"x": 20, "h": 18, "lean": 60, "r": [-15, -5], "a": -172, "l": [-13, -4], "f": [28, 0], "b": [-3, 6]}, "out"]], 56, [Red.slash(3, 7, 4, 1.05)]),
		_start("run_start_09_kroki", "Heavy steps: two stamping steps, each longer than the last, fire under both.", [
			[4, {"x": 4, "h": 22, "lean": 40, "bow": -4, "head": 22, "r": [-8, -9], "a": 168, "l": [6, -12], "f": [16, 0], "b": [-9, 0]}, "out"],
			[4, {"x": 22, "h": 18, "lean": 54, "r": [-14, -8], "a": 188, "l": [-6, -13], "b": [34, 0]}, "in"],
			[4, {"x": 48, "h": 17, "lean": 64, "r": [-16, -6], "a": 192, "l": [-14, -5], "f": [64, 0]}, "in"]], 88, [Red.burst(4, 0.45, 2, [16, 4]), Red.burst(8, 0.55, 3, [34, 4]), Red.burst(12, 0.7, 5, [64, 4])]),
		_start("run_start_10_smuga", "Streak: a breath down and he is gone, a line of fire burns where he passed.", [
			[5, Kit.mix(PUSH, {"x": -4, "h": 14, "lean": 64}), "out"]], 112, [Red.burst(5, 0.8, 4, [-10, 12]), Red.flames(6, 6, 0.8, 2), Red.flames(7, 46, 1.0, 5)], 4),
	]


static func _stops() -> Array[Dictionary]:
	return [
		_stop("run_stop_01_poslizg", "Slide: the front foot digs in, he sinks behind it and slides out low.", [
			[4, Kit.mix(DIG, {"x": 34, "f": [56, 0], "ba": [-14, 13]}), "lin"],
			[8, {"x": 72, "h": 12, "lean": 20, "f": [94, 0], "b": [54, 0]}, "out"], [3, {}]], 78, [Red.flames(5, 58, 0.5, 2)]),
		_stop("run_stop_02_kotwica", "Anchor: the sword goes into the ground behind him and ploughs a burning furrow until he stands.", [
			[4, Kit.mix(DIG, {"x": 34, "h": 16, "lean": 6, "r": [-15, -4], "a": 214, "l": [-11, -7], "f": [54, 0], "ba": [-13, 14]}), "lin"],
			[8, {"x": 68, "h": 13, "lean": 2, "r": [-16, -1], "a": 218, "f": [88, 0], "b": [52, 0]}, "out"], [3, {}]], 70, [Red.flames(4, 10, 0.6, 3), Red.flames(7, 30, 0.8, 4), Red.burst(11, 0.6, 2, [30, 6])]),
		_stop("run_stop_03_wbija", "Driven in: the sword comes over and into the ground ahead, he runs up against it and stands.", [
			[4, {"x": 32, "h": 21, "lean": 20, "bow": -3, "head": 22, "r": [2, 16], "a": 110, "l": [3, 15], "fa": [-12, 19], "ba": [14, 14]}, "lin"],
			[3, {"x": 54, "h": 16, "lean": 28, "bow": -5, "head": 24, "r": [16, 4], "a": -74, "l": [13, 6], "f": [64, 0], "b": [36, 0]}, "hit"],
			[4, {"x": 60, "h": 14, "lean": 38, "r": [13, 5], "a": -84, "l": [10, 7]}, "out"], [5, {}]], 58, [Red.slash(4, 4, 4), Red.burst(7, 0.9, 4, [84, 6])], 12),
		_stop("run_stop_04_obrot", "Turn: the speed goes into one turn, the sword mows a ring and he stands.", [
			[4, {"x": 36, "h": 17, "lean": 36, "bow": -4, "head": 18, "yaw": 20, "r": [-17, -5], "a": 188, "l": Red.FREE_HAND, "f": [46, 0], "ba": [-12, 14]}, "lin"],
			[4, {"x": 58, "h": 18, "lean": 18, "bow": -3, "yaw": 200, "r": [-19, -2], "a": 184, "fa": [13, 18], "ba": [-14, 17]}, "lin"],
			[5, {"x": 70, "h": 16, "lean": 26, "bow": -4, "yaw": 360, "r": [-15, -6], "a": 196, "fa": [15, 16], "ba": [-12, 16]}, "out"], [3, {}]], 70, [Red.slash(4, 8, 3, 1.15)]),
		_stop("run_stop_05_salto", "Somersault: over in the air and down on both feet, the sword over his shoulder.", [
			[4, {"x": 34, "h": 24, "lean": 34, "bow": -4, "head": 20, "r": [-8, 6], "a": 160, "l": [4, 4], "f": [36, 4], "ba": [12, 14]}, "lin"],
			[5, {"x": 62, "h": 46, "lean": 30, "bow": -5, "head": 24, "flip": 200, "r": [6, 9], "a": 134, "l": [6, 6], "fa": [14, 8], "ba": [10, 12]}, "lin"],
			[4, {"x": 80, "h": 13, "lean": 40, "bow": -5, "head": 26, "flip": 360, "r": [4, 6], "a": 126, "l": [6, 0], "f": [92, 0], "b": [68, 0]}, "in", "land"], [4, {"h": 14}]], 80, [Red.slash(5, 8, 6), Red.flames(13, 82, 0.6, 2)]),
		_stop("run_stop_06_kolano", "Knee: he goes down on one knee and slides on it, the sword behind him.", [
			[4, Kit.mix(DIG, {"x": 34, "h": 14, "lean": 20, "f": [54, 0], "ba": [-12, 12]}), "lin"],
			[9, {"x": 78, "h": 11.5, "lean": 8, "bow": -4, "head": 28, "r": [-14, -7], "a": 191, "l": [6, -14], "f": [94, 0], "b": [56, 1]}, "out"], [5, {}]], 80, [Red.flames(5, 24, 0.6, 3), Red.flames(8, 44, 0.6, 4)], 12),
		_stop("run_stop_07_tupniecie", "Stamp: one great step into the ground, fire goes out from under the boot and he does not move an inch further.", [
			[4, {"x": 34, "h": 22, "lean": 24, "bow": -3, "head": 20, "r": [-14, -4], "a": 176, "l": [-12, 2], "fa": [-14, 18], "ba": [18, 8]}, "lin"],
			[3, {"x": 52, "h": 15, "lean": 30, "bow": -5, "head": 26, "r": [-12, -9], "a": 196, "l": [8, -12], "b": [68, 0], "f": [36, 0]}, "hit"], [6, {"x": 55, "h": 14}, "out"]], 60, [Red.burst(7, 0.9, 5, [70, 5]), Red.flames(8, 72, 0.9, 2)]),
		_stop("run_stop_08_bezwlad", "Momentum: he stands, the sword does not: it flies on over his head to the front and he has to hold it back.", [
			[4, Kit.mix(DIG, {"x": 34, "f": [54, 0], "ba": [-13, 14]}), "lin"],
			[4, {"x": 50, "h": 18, "lean": 26, "bow": -4, "head": 20, "r": [15, 6], "a": 22, "l": [12, 6], "f": [66, 0], "b": [34, 0]}, "in"],
			[4, {"x": 54, "h": 16, "lean": 38, "r": [18, -3], "a": -14, "l": [14, -4], "ring": 2.0}, "out"], [3, {}]], 54, [Red.slash(4, 6, 4, 1.1)], 12),
		_stop("run_stop_09_hop", "Hop: a flat jump, down on both feet with the knees up to the chest, up again.", [
			[4, {"x": 36, "h": 24, "lean": 30, "bow": -4, "head": 22, "r": [-15, -3], "a": 178, "l": [-10, 2], "fa": [14, 14], "ba": [6, 16]}, "lin"],
			[4, {"x": 64, "h": 14, "lean": 32, "bow": -5, "head": 28, "r": [-12, -8], "a": 194, "l": [10, -8], "f": [80, 0], "b": [62, 0]}, "in", "land"],
			[4, {"x": 74, "h": 12, "f": [88, 0], "b": [70, 0]}, "out"]], 76, [Red.flames(8, 70, 0.4, 2)], 9),
		_stop("run_stop_10_reka", "Hand down: he slides sideways on his feet and one hand, the sword held high behind, and looks up.", [
			[4, Kit.mix(DIG, {"x": 34, "lean": 40, "r": [-14, 2], "a": 160, "f": [52, 0], "ba": [-13, 13]}), "lin"],
			[8, {"x": 72, "h": 13, "lean": 58, "bow": -6, "head": -2, "r": [-10, 12], "a": 146, "l": [10, -14], "f": [88, 0], "b": [48, 0]}, "out"], [6, {"head": -8}]], 74, [Red.flames(6, 40, 0.6, 3)], 12),
	]


static func _turns() -> Array[Dictionary]:
	return [
		_turn("run_turn_02_poslizg", "Slide: a short hard slide, he is round before it ends and pushes off again.", [
			[3, Kit.mix(DIG, {"x": 32, "fa": [21, 15], "ba": [-14, 13]}), "lin"],
			[5, {"x": 52, "h": 13, "lean": 46, "bow": -5.5, "head": 24, "yaw": 180, "r": [-16, -6], "a": 192, "l": [-12, -8], "fa": [14, 13], "ba": [-20, 13]}, "out"], [2, {}]], 8, [Red.flames(4, 54, 0.5, 2)]),
		_turn("run_turn_03_wokol_miecza", "Round the sword: he drives it into the ground and swings himself round it.", [
			[4, {"x": 34, "h": 20, "lean": 20, "bow": -3, "head": 22, "r": [6, 15], "a": 100, "l": [6, 14], "fa": [-10, 18], "ba": [13, 14]}, "lin"],
			[3, {"x": 52, "h": 19, "lean": 18, "bow": -4, "r": [16, 3], "a": -80, "l": [13, 5], "fa": [14, 15], "ba": [-12, 15]}, "hit"],
			[5, {"x": 66, "h": 22, "lean": 20, "yaw": 120, "r": [14, 2], "a": -92, "l": [12, 4], "fa": [16, 8], "ba": [-12, 17]}, "lin"],
			[4, {"x": 54, "h": 15, "lean": 52, "bow": -5, "yaw": 180, "r": [-14, -6], "a": -166, "l": [-10, -8], "fa": [13, 15], "ba": [-18, 15]}, "out"]], 14, [Red.burst(7, 0.8, 4, [80, 6]), Red.slash(12, 5, 5)]),
		_turn("run_turn_04_obrot", "One and a half turns: he spins through the turn, the sword mows a full ring round him.", [
			[3, Kit.mix(DIG, {"x": 32, "h": 17, "lean": 28, "l": Red.FREE_HAND, "fa": [19, 17], "ba": [-12, 15]}), "lin"],
			[4, {"x": 50, "h": 19, "lean": 18, "bow": -3, "yaw": 200, "r": [-19, -2], "a": 184, "fa": [12, 19], "ba": [-13, 18]}, "lin"],
			[4, {"x": 50, "h": 18, "lean": 24, "yaw": 390, "a": 186}, "lin"],
			[4, {"x": 36, "h": 16, "lean": 54, "bow": -5, "head": 22, "yaw": 540, "r": [-16, -5], "a": 190, "fa": [13, 15], "ba": [-18, 15]}, "out"]], -4, [Red.slash(3, 11, 3, 1.2)], 540),
		_turn("run_turn_05_salto", "Backflip: he kicks off his own speed over backwards and lands running back.", [
			[4, Kit.mix(DIG, {"x": 34, "h": 19, "lean": -6, "bow": -2, "a": 168, "fa": [20, 19], "ba": [-10, 16]}), "lin"],
			[5, {"x": 42, "h": 46, "lean": 26, "bow": -5, "head": 24, "yaw": 90, "flip": -150, "r": [-6, -8], "a": 170, "l": [6, -6], "fa": [14, 8], "ba": [10, 12]}, "lin"],
			[5, {"x": 18, "h": 24, "lean": 54, "bow": -4, "head": 18, "yaw": 180, "flip": -360, "r": [-15, -4], "a": 186, "l": [-12, -2], "fa": [14, 17], "ba": [-14, 16]}, "lin"]], -14, [Red.slash(4, 10, 6)], 180, -360),
		_turn("run_turn_06_wybuch", "Blast: he brakes on one foot, the ground goes off under it and throws him back.", [
			[4, Kit.mix(DIG, {"x": 34, "h": 13, "lean": 24, "fa": [20, 13], "ba": [-14, 11]}), "lin"],
			[4, {"x": 46, "h": 12, "lean": 50, "bow": -6, "yaw": 180, "r": [-16, -6], "a": 193, "l": [-13, -6], "fa": [12, 12], "ba": [-17, 12]}, "out"], [2, {}]], -12, [Red.burst(10, 1.1, 5, [62, 8]), Red.flames(10, 54, 0.7, 2)]),
		_turn("run_turn_07_bezwlad", "Momentum: the sword flies on over his head, he turns under it and drags it off the other way.", [
			[4, Kit.mix(DIG, {"x": 34, "h": 16, "fa": [19, 16], "ba": [-13, 14]}), "lin"],
			[4, {"x": 48, "h": 18, "lean": 24, "r": [16, 3], "a": 4, "l": [13, 3], "fa": [16, 16], "ba": [-14, 16]}, "in"],
			[4, {"x": 50, "h": 16, "lean": 44, "bow": -5, "yaw": 180, "r": [-17, -3], "a": 186, "l": [-13, -4], "fa": [14, 16], "ba": [-17, 15]}, "out"], [2, {}]], 8, [Red.slash(4, 5, 4, 1.15)]),
		_turn("run_turn_08_nisko", "Sweep: down to one hand, the straight leg sweeps round over the ground and he shoots out from below.", [
			[4, Kit.mix(DIG, {"x": 34, "h": 11, "lean": 48, "bow": -6, "l": [8, -12], "r": [-14, 0], "a": 172, "fa": [22, 11], "ba": [-8, 9]}), "lin"],
			[4, {"x": 48, "h": 10, "lean": 42, "yaw": 110, "fa": [26, 9], "ba": [-6, 9]}, "lin"],
			[3, {"x": 46, "h": 12, "lean": 62, "yaw": 180, "r": [-16, -3], "a": 184, "l": [6, -12], "fa": [11, 11], "ba": [-22, 11]}, "out"]], 2, [Red.flames(4, 58, 0.6, 3)]),
		_turn("run_turn_09_skok", "Jump turn: he goes on in the air, turns there and is running back when he lands.", [
			[4, {"x": 36, "h": 26, "lean": 26, "bow": -3, "head": 20, "r": [-15, -4], "a": 180, "l": [-10, 0], "fa": [-14, 18], "ba": [14, 14]}, "lin"],
			[5, {"x": 58, "h": 36, "lean": 24, "bow": -5, "head": 24, "yaw": 150, "r": [-17, -4], "a": 184, "fa": [14, 11], "ba": [8, 14]}, "out"],
			[4, {"x": 46, "h": 16, "lean": 52, "bow": -5, "yaw": 180, "r": [-16, -6], "a": 194, "l": [-12, -6], "fa": [14, 16], "ba": [-17, 15]}, "in", "land"]], 6, [Red.slash(4, 8, 5), Red.flames(13, 52, 0.5, 2)]),
		_turn("run_turn_10_smuga", "Streak: one hard stop, he is round, and only a line of fire shows where he went.", [
			[3, Kit.mix(DIG, {"x": 32, "fa": [21, 15], "ba": [-14, 13]}), "lin"],
			[5, {"x": 50, "h": 12, "lean": 60, "bow": -6, "head": 26, "yaw": 180, "r": [-16, -5], "a": 190, "l": [-14, -4], "fa": [13, 12], "ba": [-19, 12]}, "out"], [2, {}]], -56, [Red.burst(10, 0.8, 4, [58, 10]), Red.flames(11, 40, 0.8, 2), Red.flames(12, -4, 1.0, 5)], 180, 0, 4),
	]


## Out of the walk into the walk the other way with the hips at [param x], in [param ticks].
static func _walk_turn(id: String, notes: String, phases: Array, ticks: int, x: float = 6.0, yaw: float = 180.0, a: float = 0.0, effects: Array = []) -> Dictionary:
	var into: Dictionary = Moving.step()
	for foot: Array in [["f", "fa"], ["b", "ba"]]:
		into[foot[1]] = [into[foot[0]][0] - into["x"], into["h"] - into[foot[0]][1]]
		into.erase(foot[0])
	into = Kit.mix(into, {"x": x, "yaw": yaw, "a": float(into["a"]) + a})
	var more: Dictionary = {"start": Moving.step(), "back": false, "effects": effects, "fire": Moving.WALK_FIRE, "trail": false}
	return Red.seq(id, notes, phases + [[ticks, into, "io"]], more)


static func _walk_turns() -> Array[Dictionary]:
	return [
		_walk_turn("walk_turn_02_na_piecie", "On the heel: he stops, a beat, and snaps round.", [
			[7, {"x": 5, "h": 26, "lean": 3, "f": [12, 0], "b": [-3, 0]}, "out"], [7, {"head": 28}],
			[5, {"x": 6, "h": 24, "lean": 12, "yaw": 180, "a": 180, "fa": [8, 24], "ba": [-8, 24]}, "snap"], [4, {"ring": 1.5}, "out"]], 9),
		_walk_turn("walk_turn_03_powoli", "Slow: the head first, then the shoulders with the sword, the feet last.", [
			[8, {"x": 4, "h": 26.5, "f": [12, 0], "b": [-4, 0], "head": 12}, "out"],
			[10, {"x": 6, "h": 27, "lean": 2, "yaw": 70, "a": 176, "fa": [6, 27], "ba": [-8, 27]}, "io"],
			[10, {"x": 7, "h": 26, "yaw": 160, "lean": 8, "fa": [5, 26], "ba": [-9, 26]}, "io"]], 9),
		_walk_turn("walk_turn_04_zarzuca", "Over the head: the sword swings from one shoulder over his head, he turns under it and it comes down on the neck again. The free arm stays down.", [
			[6, {"x": 4, "h": 24, "lean": 12, "bow": -4, "r": [2, 8], "a": 150, "l": [2, -19], "f": [12, 0], "b": [-4, 0]}, "out"],
			[7, {"x": 6, "h": 28, "lean": -4, "bow": -1, "yaw": 90, "r": [4, 18], "a": 80, "l": [-3, -19], "fa": [5, 28], "ba": [-6, 28]}, "in"],
			[6, {"x": 7, "h": 24, "lean": 12, "bow": -4, "yaw": 180, "r": [7, 6], "a": 178, "l": [3, -19], "fa": [9, 24], "ba": [-9, 24]}, "out"]], 9, 7.0, 180.0, 0.0, [Red.slash(8, 9, 4, 0.8)]),
		_walk_turn("walk_turn_05_przez_plecy", "Back to us: he turns the other way round, his back to the viewer, the sword sweeps past behind him.", [
			[6, {"x": 5, "h": 26, "lean": 8, "f": [12, 0], "b": [-4, 0]}, "out"],
			[12, {"x": 7, "h": 25, "lean": 6, "yaw": -165, "a": 177, "fa": [7, 25], "ba": [-9, 25]}, "io"]], 9, 7.0, -180.0),
		_walk_turn("walk_turn_06_kreci", "Spin: the sword goes once round in his hand while he turns.", [
			[5, {"x": 4, "h": 25, "lean": 10, "r": [12, 2], "a": 120, "l": [-4, -17], "f": [12, 0], "b": [-4, 0]}, "out"],
			[8, {"x": 6, "h": 27, "lean": 2, "yaw": 100, "r": [14, 5], "a": -40, "fa": [6, 27], "ba": [-6, 27]}, "in"],
			[6, {"x": 7, "h": 25, "lean": 9, "yaw": 180, "r": [9, 6], "a": -170, "l": [-6, 2], "fa": [8, 25], "ba": [-9, 25]}, "out"]], 9, 7.0, 180.0, -360.0, [Red.slash(6, 11, 5, 0.8)]),
	]
