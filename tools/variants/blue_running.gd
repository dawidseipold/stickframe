extends RefCounted
## Blue's attacks out of a run (#231), in the manner of the attacks Dawid picked: turns, long arcs, the
## butt end and the blade taking turns, somersaults, knees. The clip begins in the middle of a stride, so
## it can follow the run loop at once, and the run is never lost: a light attack ends in
## the next stride and he runs on, a heavy one is carried far and he brakes into the guard. Ten each, to
## the right and as "<id>_lewo" to the left with the spear in the same hand. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Heavy := preload("res://tools/variants/blue_heavy_ground.gd")
const Quick := preload("res://tools/variants/blue_quick_moves.gd")

## The run Dawid picked. The picked attacks (light 07, heavy 09) begin in its first drawing, the front foot
## just down, and go on at its speed.
const PICKED_RUN: String = "run_02_nizej"
## The stride the others start from.
const RUN: Dictionary = {"h": 29, "lean": 22, "bow": -2, "r": [-10, -8], "a": 8, "f": [14, 0], "b": [-17, 9]}
## Ticks of the last half stride of a light one, and of the brake of a heavy one.
const STRIDE: int = 5
const BRAKE: int = 13
const LUNGE: Dictionary = Light.LUNGE
const LONG: Dictionary = Heavy.LONG
const CHOP: Dictionary = Heavy.CHOP
## In flight: rolled up, stretched flat behind the point, bent back like a bow.
const ROLL: Dictionary = {"lean": 24, "bow": -5, "fa": [13, 12], "ba": [6, 16]}
const ARROW: Dictionary = {"lean": 68, "bow": -1, "head": -36, "r": [20, 6], "a": -2, "g": 12, "fa": [-26, 14], "ba": [-31, 6]}
const BOW: Dictionary = {"lean": -22, "bow": 6, "head": -8, "r": [-5, 19], "a": 138, "g": 11, "fa": [6, 25], "ba": [-22, 20]}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _light() + _heavy():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## The first pose of the picked run.
static func _picked_stride() -> Dictionary:
	for run: Dictionary in Quick._runs():
		if run["id"] == PICKED_RUN:
			return run["start"]
	return RUN


## The front foot down at [param foot], the hips over it, the back leg swinging through.
static func _on_front(x: float, foot: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "h": 28, "lean": 24, "bow": -2, "f": [foot, 0], "b": [x + 9, 12]}, more)


## The same on the back foot.
static func _on_back(x: float, foot: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "h": 28, "lean": 22, "bow": -2, "b": [foot, 0], "f": [x, 13], "r": [-4, -8], "a": 6, "g": 14}, more)


## Ends in the next stride with the hips at [param x].
static func _on(id: String, notes: String, phases: Array, x: float, effects: Array = [], start: Dictionary = RUN) -> Dictionary:
	return Kit.seq(id, notes, phases, {"start": start, "back": STRIDE, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


## Rings out sliding ([param past]: where to) and stands up into the guard at [param x].
static func _stop(id: String, notes: String, phases: Array, past: Dictionary, x: float, effects: Array = [], start: Dictionary = RUN) -> Dictionary:
	return Kit.seq(id, notes, phases + [[8, Kit.mix(past, {"ring": 3.0}), "out"], [4, {}]],
		{"start": start, "home": Kit.GUARD, "back": BRAKE, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _light() -> Array[Dictionary]:
	return [
		_on("attack_run_light_01_igla", "Needle: a flat thrust in full stride, the legs never stop.", [
			[4, {"x": 16, "h": 27, "r": [-15, -7], "a": 2, "b": [8, 12]}],
			[2, {"x": 27, "h": 29, "lean": 34, "head": -10, "r": [20, 0], "a": 0, "g": 12, "f": [12, 3], "b": [46, 5]}, "hit"],
			[5, {"x": 47, "h": 27, "b": [50, 0], "f": [30, 14], "ring": 2.0}, "lin"],
			[4, _on_back(63, 50, {"f": [68, 11]}), "lin"]], 78,
			[Light._bolt(6, 0.65)]),
		_on("attack_run_light_02_mlynek", "Windmill: the butt end hits on one step, the spear rolls over the top and the blade falls on the next.", [
			[4, {"x": 16, "h": 28, "lean": 8, "r": [-2, 1], "a": 72, "g": 10, "b": [8, 13]}],
			[3, {"x": 28, "h": 27, "lean": 28, "r": [17, -3], "a": 182, "f": [14, 2], "b": [46, 3]}, "hit"],
			[4, {"x": 44, "h": 31, "lean": 2, "r": [3, 14], "a": 96, "g": 9, "b": [48, 0], "f": [42, 14]}, "lin"],
			[3, {"x": 57, "h": 24, "lean": 36, "bow": -3, "r": [18, -4], "a": -10, "g": 13, "f": [76, 0], "b": [48, 2]}, "hit"],
			[5, _on_front(76, 76, {"a": -16, "ring": 2.0}), "lin"],
			[5, _on_back(94, 100), "lin"]], 108),
		_on("attack_run_light_03_wir", "Whirl: one level turn without slowing down, the blade cuts all the way round.", [
			[4, {"x": 14, "h": 25, "lean": 14, "r": [10, -6], "a": 4, "g": 11, "yaw": -50, "b": [8, 9]}],
			[7, {"x": 42, "h": 25, "lean": 14, "r": [18, -3], "a": 0, "yaw": 360, "f": [57, 0], "b": [27, 3]}, "hit"],
			[4, _on_front(57, 57, {"r": [18, -4], "a": -6, "ring": 2.5}), "lin"],
			[5, _on_back(75, 80), "lin"]], 90,
			[Light._charge(3, 10)]),
		_on("attack_run_light_04_slizg", "Slide: he drops under the guard, stabs up out of the slide and is back on his feet running.", [
			[4, {"x": 15, "h": 20, "lean": -4, "bow": 1, "f": [40, 0], "b": [4, 0], "r": [-12, -6], "a": 8}, "out"],
			[4, {"x": 34, "h": 14, "lean": -20, "bow": 2, "f": [63, 0], "b": [22, 0], "r": [-12, -4], "a": 14}, "lin"],
			[2, {"x": 44, "lean": 6, "r": [18, 6], "a": 20, "f": [73, 0], "b": [32, 0]}, "hit"],
			[6, {"x": 66, "f": [94, 0], "b": [54, 0], "ring": 2.0}, "out"],
			[5, _on_front(86, 94, {"h": 26, "r": [4, -4], "a": 14})],
			[5, _on_back(104, 110), "lin"]], 118,
			[Light._ice("ice_wave", 5, {"to": [34, 0], "reach": 0.5, "s": Light.SHORT_WAVE}, 0.24, 3)]),
		_on("attack_run_light_05_salto", "Somersault: off one foot, over the spear, the blade lands with him and he runs out of it.", [
			[4, {"x": 15, "h": 22, "lean": 30, "bow": -5, "r": [4, 0], "a": 70, "g": 11, "b": [14, 6]}],
			[4, Kit.mix(ROLL, {"x": 32, "h": 50, "r": [8, 4], "a": 240, "flip": 130}), "up"],
			[4, {"x": 49, "h": 47, "r": [12, 8], "a": 425, "flip": 320}, "lin"],
			[3, {"x": 62, "h": 22, "lean": 34, "bow": -4, "r": [18, -4], "a": 342, "g": 12, "flip": 360, "f": [81, 0], "b": [48, 1]}, "hit"],
			[5, _on_front(79, 81, {"h": 26, "a": 338}), "lin"],
			[5, _on_back(97, 102, {"a": 366}), "lin"]], 111,
			[Light._ice("ice_spike", 15, {"to": [120, 0]}, 0.4, 2)]),
		_on("attack_run_light_06_kolano", "Flying knee: he takes off from the front foot, the other knee drives the thrust.", [
			[4, {"x": 15, "h": 24, "lean": 22, "r": [-14, -6], "a": 2, "b": [4, 11]}],
			[3, {"x": 32, "h": 40, "lean": 18, "bow": 1, "head": -6, "r": [20, 0], "a": 0, "g": 12, "fa": [-20, 26], "ba": [21, 8]}, "hit"],
			[5, {"x": 52, "h": 43, "ring": 1.5}, "lin"],
			[4, {"x": 67, "h": 27, "lean": 24, "bow": -2, "r": [8, -5], "a": 2, "b": [77, 0], "f": [52, 14]}, "down"],
			[4, _on_back(82, 77, {"f": [90, 11]}), "lin"]], 97,
			[Light._ice("ice_crystal", 6, {"air": [114, 58]}, 0.32, 3)]),
		_on("attack_run_light_07_nozyce", "Scissors: down across on one step, back up on the next.", [
			[4, {"x": 42, "h": 25, "lean": 4, "bow": -1, "head": 4, "r": [-3, 14], "a": 118, "g": 11, "b": [50, 12]}],
			[3, {"x": 68, "h": 24, "lean": 40, "bow": -3, "r": [16, -7], "a": -22, "f": [44, 9], "b": [86, 2]}, "hit"],
			[2, {"x": 84, "a": -28, "b": [87, 0], "f": [78, 11]}, "lin"],
			[3, {"x": 106, "h": 27, "lean": 6, "bow": 0, "r": [15, 10], "a": 54, "f": [123, 10]}, "hit"],
			[5, _on_front(142, 150, {"h": 24, "lean": 42, "r": [8, 0], "a": 30}), "lin"],
			[5, _on_back(186, 192, {"h": 21, "lean": 58, "r": [-6, -10], "a": -10}), "lin"]], 230, [], _picked_stride()),
		_on("attack_run_light_08_blysk", "Flash: a stride ends in lightning and he is already behind the point, far ahead, still running.", [
			[4, {"x": 11, "h": 19, "lean": 36, "bow": -4, "r": [-16, -5], "a": 2, "b": [-4, 7]}],
			[3, Kit.mix(LUNGE, {"x": 78, "h": 20, "lean": 48, "head": -16, "r": [20, 2], "f": [99, 0], "b": [50, 3]}), "hit"],
			[5, _on_front(92, 99, {"h": 25, "lean": 30, "ring": 2.0}), "lin"],
			[5, _on_back(110, 116), "lin"]], 124,
			[{"k": "bolt_dash", "f": 4, "len": 4, "size": 0.8}, Light._bolt(7, 0.7, 5)]),
		_on("attack_run_light_09_traba", "Tornado: two turns over three steps, the spear at full length, ice where the second one ends.", [
			[4, {"x": 13, "h": 25, "lean": 14, "r": [10, -6], "a": 4, "g": 11, "yaw": -45, "b": [6, 9]}],
			[5, {"x": 32, "h": 28, "lean": 12, "r": [16, -3], "a": 6, "yaw": 340, "f": [46, 2], "b": [20, 0]}, "hit"],
			[5, {"x": 54, "h": 24, "lean": 22, "r": [19, -2], "a": -2, "yaw": 720, "f": [72, 0], "b": [40, 2]}, "hit"],
			[5, _on_front(72, 72, {"r": [18, -4], "ring": 2.5}), "lin"],
			[5, _on_back(91, 97), "lin"]], 106,
			[Light._ice("ice_crystal", 13, {"air": [130, 46]}, 0.32, 4)]),
		_on("attack_run_light_10_smiglo", "Propeller: the spear spins once in front of him as he runs, and the thrust leaves the spin.", [
			[3, {"x": 11, "h": 29, "lean": 10, "r": [6, 5], "a": 84, "g": 8, "b": [6, 13]}],
			[4, {"x": 26, "h": 30, "lean": 14, "r": [15, 4], "a": -140, "f": [14, 2], "b": [42, 5]}, "hit"],
			[4, {"x": 42, "h": 28, "lean": 14, "r": [-13, -6], "a": -358, "g": 13, "b": [46, 0], "f": [40, 14]}, "lin"],
			[2, {"x": 53, "h": 27, "lean": 36, "head": -10, "r": [20, 0], "a": -360, "f": [72, 3]}, "hit"],
			[5, _on_front(70, 74, {"ring": 2.0}), "lin"],
			[5, _on_back(88, 94, {"a": -354}), "lin"]], 103),
	]


static func _heavy() -> Array[Dictionary]:
	return [
		_stop("attack_run_heavy_01_taran", "Ram: the last step coils, he leaves the ground flat behind the point and lands in a long slide.", [
			[6, {"x": 18, "h": 18, "lean": 34, "bow": -5, "r": [-16, -5], "a": 0, "f": [28, 0], "b": [4, 0]}, "out"], [2, {"x": 21, "h": 17}],
			[3, Kit.mix(ARROW, {"x": 48, "h": 37}), "hit"], [6, {"x": 82, "h": 39}, "lin"],
			[4, Kit.mix(LONG, {"x": 104, "h": 18, "f": [125, 0], "b": [74, 0]}), "in"]],
			{"x": 124, "f": [145, 0], "b": [93, 0]}, 126,
			[Heavy._charge(3, 18), Light._bolt(11, 1.1, 3)]),
		_stop("attack_run_heavy_02_tyczka", "Pole vault: the butt end is planted, the run carries him over it, and the spear comes round after him and splits the ground.", [
			[5, {"x": 16, "h": 27, "lean": 10, "R": [15, 25], "a": 70, "g": 14, "f": [24, 0], "b": [4, 5]}],
			[7, {"x": 38, "h": 62, "lean": -16, "bow": 3, "R": [4, 40], "a": 100, "g": 14, "fa": [16, 8], "ba": [8, 13]}, "up"],
			[6, Kit.mix(BOW, {"x": 60, "h": 72, "a": 144}), "lin"],
			[4, Kit.mix(CHOP, {"x": 82, "f": [102, 0], "b": [56, 0]}), "hit"]],
			{"x": 86, "h": 15}, 84,
			[Heavy._ice("ice_spike", 21, {"to": [160, 0]}, 0.7, 7)]),
		_stop("attack_run_heavy_03_wielki_wir", "Great whirl: two turns, the second faster and wider, and all the speed stops on the point.", [
			[5, {"x": 16, "h": 23, "lean": 16, "r": [10, -6], "a": 4, "g": 10, "yaw": -60, "b": [8, 6]}],
			[7, {"x": 42, "h": 26, "lean": 12, "r": [15, -4], "a": 4, "yaw": 300, "f": [54, 0], "b": [28, 3]}, "in"],
			[5, {"x": 64, "h": 22, "r": [19, -2], "a": 0, "yaw": 640, "f": [80, 0], "b": [48, 0]}, "hit"],
			[3, Kit.mix(LONG, {"x": 84, "yaw": 720, "f": [105, 0], "b": [52, 0]}), "hit"]],
			{"x": 100, "f": [121, 0], "b": [69, 0]}, 102,
			[Heavy._charge(4, 18), Heavy._ice("ice_crystal", 19, {"air": [176, 36]}, 0.55, 3)]),
		_stop("attack_run_heavy_04_podwojne_salto", "Double somersault: two rolls through the air round the spear, and the blade is driven down with the landing.", [
			[5, {"x": 17, "h": 19, "lean": 32, "bow": -5, "r": [4, -2], "a": 84, "g": 11, "f": [22, 0], "b": [8, 0]}, "out"],
			[5, Kit.mix(ROLL, {"x": 38, "h": 60, "r": [6, 5], "a": 270, "flip": 160}), "up"],
			[4, {"x": 54, "h": 70, "a": 450, "flip": 340}, "lin"], [4, {"x": 70, "h": 68, "a": 630, "flip": 520}, "lin"],
			[3, {"x": 81, "h": 57, "r": [8, 12], "a": 762, "flip": 650}, "lin"],
			[3, Kit.mix(CHOP, {"x": 92, "a": 701, "flip": 720, "f": [111, 0], "b": [66, 0]}), "hit"]],
			{"x": 97, "h": 15}, 95,
			[Heavy._ice("ice_shards", 23, {"to": [160, 0], "reach": 0.5, "s": {"steps": 4}}, 0.6, 5)]),
		_stop("attack_run_heavy_05_grom", "Thunder: he slides in behind a thrust, it stops dead, and the sky lands on the point.", [
			[6, Kit.mix(Heavy.DEEP, {"x": 16, "f": [38, 0], "b": [2, 0]}), "out"], [3, {"x": 24, "f": [46, 0], "b": [8, 0]}, "lin"],
			[3, Kit.mix(LONG, {"x": 62, "f": [83, 0], "b": [30, 0]}), "hit"], [6, {"x": 80, "f": [101, 0], "b": [48, 0]}, "out"],
			[2, {"r": [22, 3], "x": 83}, "hit"]],
			{"x": 86, "f": [106, 0], "b": [54, 0]}, 88,
			[Heavy._charge(6, 14), Heavy._sky(20, 160, 1.3, 2)]),
		_stop("attack_run_heavy_06_wielki_mlynek", "Great windmill: butt end, blade, butt end, blade, one for every running step, the last with all of him.", [
			[4, {"x": 14, "h": 28, "lean": 6, "r": [-2, 1], "a": 72, "g": 10, "b": [6, 13]}],
			[3, {"x": 26, "h": 26, "lean": 28, "r": [17, -3], "a": 182, "f": [14, 2], "b": [44, 2]}, "hit"],
			[3, {"x": 38, "h": 30, "lean": 0, "r": [4, 13], "a": 94, "b": [45, 0], "f": [36, 13]}, "lin"],
			[3, {"x": 52, "h": 24, "lean": 32, "r": [17, -4], "a": -14, "f": [71, 0], "b": [44, 2]}, "hit"],
			[3, {"x": 64, "h": 29, "lean": 0, "r": [4, 11], "a": 82, "b": [66, 13]}, "lin"],
			[3, {"x": 78, "h": 25, "lean": 28, "r": [17, -2], "a": 184, "f": [71, 2], "b": [96, 1]}, "hit"],
			[5, {"x": 94, "h": 32, "lean": -14, "bow": 4, "r": [0, 17], "a": 110, "g": 11, "b": [97, 0], "f": [104, 12]}, "out"],
			[3, Kit.mix(CHOP, {"x": 110, "f": [129, 0], "b": [92, 0]}), "hit"]],
			{"x": 116, "h": 15, "f": [135, 0]}, 114),
		_stop("attack_run_heavy_07_z_gory", "From above: a leap off the run, he hangs bent back like a bow over the target, and folds onto it with the whole arc.", [
			[5, {"x": 16, "h": 19, "lean": 26, "bow": -5, "r": [2, 0], "a": 76, "g": 11, "f": [23, 0], "b": [8, 2]}, "out"],
			[7, Kit.mix(BOW, {"x": 44, "h": 74, "a": 128}), "up"], [5, {"x": 58, "h": 77, "a": 146, "lean": -26}, "lin"],
			[4, Kit.mix(CHOP, {"x": 80, "f": [100, 0], "b": [55, 0]}), "hit"]],
			{"x": 85, "h": 14}, 84,
			[Heavy._charge(7, 14), Heavy._sky(21, 152, 1.3, 4)]),
		_stop("attack_run_heavy_08_kolec_i_kolano", "Hook and knee: the butt end tears up on the run, the spear rolls round, and he flies in behind his knee and the blade.", [
			[5, {"x": 16, "h": 20, "lean": 28, "bow": -4, "r": [2, -11], "a": 116, "g": 10, "b": [6, 8]}],
			[3, {"x": 30, "h": 30, "lean": 4, "bow": 1, "r": [17, 9], "a": 226, "f": [16, 1], "b": [44, 2]}, "hit"],
			[6, {"x": 48, "h": 25, "lean": 14, "bow": -5, "r": [-11, -3], "a": 362, "g": 13, "b": [46, 0], "f": [60, 0]}, "in"],
			[3, {"x": 72, "h": 42, "lean": 20, "bow": 1, "head": -8, "r": [20, 1], "a": 360, "g": 12, "fa": [-20, 26], "ba": [22, 7]}, "hit"],
			[5, {"x": 94, "h": 44, "ring": 1.5}, "lin"],
			[4, {"x": 108, "h": 19, "lean": 32, "bow": -4, "f": [96, 0], "b": [127, 0], "r": [14, -4]}, "down"]],
			{"x": 114, "f": [103, 0], "b": [134, 0]}, 122,
			[Heavy._ice("ice_crystal", 16, {"air": [154, 62]}, 0.55, 9)]),
		_stop("attack_run_heavy_09_dwa_blyski", "Two flashes: gone, a stab, gone again, a deeper stab; two bolts hang where he passed.", [
			[4, {"x": 36, "h": 17, "lean": 46, "bow": -4, "r": [-16, -5], "a": 2, "b": [22, 5]}, "lin"],
			[3, Kit.mix(LUNGE, {"x": 90, "lean": 42, "r": [20, 1], "a": 4, "f": [110, 0], "b": [60, 0]}), "hit"], [2, {"ring": 2.0}, "out"],
			[5, {"x": 98, "h": 17, "lean": 24, "bow": -4, "r": [-16, -5], "a": 2, "f": [111, 0], "b": [82, 0]}, "out"],
			[3, Kit.mix(LONG, {"x": 156, "f": [177, 0], "b": [124, 0], "a": -1}), "hit"]],
			{"x": 166, "f": [187, 0], "b": [135, 0]}, 168,
			[{"k": "bolt_dash", "f": 4, "len": 4, "size": 0.9}, Light._bolt(7, 0.7, 2),
			{"k": "bolt_dash", "f": 14, "len": 4, "size": 1.0, "seed": 3}, Light._bolt(17, 1.1, 5)], _picked_stride()),
		_stop("attack_run_heavy_10_na_lodzie", "On the ice: the run throws him down on a knee over a sheet of ice, he turns once as he slides, and the slide ends in the thrust.", [
			[5, {"x": 18, "h": 16, "lean": 14, "bow": -4, "r": [11, -4], "a": 6, "g": 10, "yaw": -50, "f": [35, 0], "b": [3, 0]}, "out"],
			[8, {"x": 58, "h": 16, "r": [17, -2], "a": 6, "yaw": 340, "f": [75, 0], "b": [43, 0]}, "hit"],
			[5, {"x": 78, "h": 16, "lean": 8, "bow": -2, "r": [-15, -6], "a": 3, "g": 15, "yaw": 360, "f": [96, 0], "b": [60, 0]}, "out"],
			[3, Kit.mix(LONG, {"x": 102, "yaw": 360, "f": [122, 0], "b": [70, 0]}), "hit"]],
			{"x": 114, "f": [134, 0], "b": [82, 0]}, 116,
			[Light._ice("ice_wave", 5, {"to": [38, 0], "reach": 0.9, "s": {"steps": 8}}, 0.3, 6), Heavy._ice("ice_crystal", 20, {"air": [194, 36]}, 0.5, 4)]),
	]
