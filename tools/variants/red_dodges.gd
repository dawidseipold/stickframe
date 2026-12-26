extends RefCounted
## Red gets out of the way (#43): the dodge on the ground and in the air, and the step back. No. 1 of the dodge and of
## the step back is the v44 clip (misc403, misc402), the new ones start at 2; v44 had no dodge in the air. Out of the
## stance and back into it, in the air at one height. No attack in any of them. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Dashes := preload("res://tools/variants/red_dashes.gd")

const LICK: float = 0.55
const BACK: float = -52.0
const STEP: float = -40.0
const AIR_BACK: float = -52.0
## Down on both legs with the sword still over the shoulder.
const DUCK: Dictionary = {"h": 11, "lean": 58, "bow": -6, "head": 22, "r": [-9, -2], "a": 164, "l": [12, -13], "f": [16, 0], "b": [-14, 0]}
const BALL: Dictionary = {"lean": 40, "bow": -5.5, "head": 26, "r": [3, 8], "a": 140, "l": [4, 6], "fa": [13, 8], "ba": [9, 11]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_dodges() + _air_dodges() + _steps_back())


static func _move(id: String, notes: String, phases: Array, x: float = 0.0, effects: Array = [], back: int = 8) -> Dictionary:
	return Red.seq(id, notes, phases, {"start": Red.IDLE, "home": Red.IDLE, "back": back, "end_x": x, "effects": effects, "fire": LICK, "trail": false})


## Lands low on both feet at [param x] facing the enemy, with [param phases] behind him.
static func _landed(phases: Array, x: float, more: Dictionary = {}) -> Array:
	var round: Dictionary = Dashes._round(phases, 176.0)
	return [4, Kit.mix(Kit.mix({"x": x, "h": 17, "lean": 38, "bow": -5, "head": 24, "r": [-13, -4], "l": [10, -13], "f": [x + 15, 0], "b": [x - 15, 0]}, round), more), "out"]


static func _dodges() -> Array[Dictionary]:
	var flip: Array = [[2, {"x": -3, "h": 17, "lean": 20, "bow": -4, "r": [-4, 2], "a": 140, "l": [8, -4]}, "out"],
		[2, {"x": -16, "h": 34, "lean": 6, "bow": -2, "head": 26, "r": [3, 12], "l": [3, 11], "f": [6, 0.6], "b": [-9, 0.6]}, "snap", "takeoff"],
		[4, Kit.mix(BALL, {"x": -34, "h": 50, "flip": -180}), "lin"], [4, {"x": -50, "h": 32, "flip": -345, "fa": [14, 20], "ba": [-2, 21]}, "lin"], [1, {"x": BACK, "h": 24, "flip": -360}, "lin"]]
	var roll_back: Array = [[2, Kit.mix(DUCK, {"x": -4, "h": 10, "lean": 30}), "out"], [2, Kit.mix(BALL, {"x": -18, "h": 12, "lean": 34, "flip": -80, "a": 80}), "lin"],
		[3, {"x": -36, "h": 24, "flip": -190, "a": -30}, "lin"], [2, {"x": -48, "h": 20, "flip": -290, "a": -120}, "lin"], [1, {"x": -54, "h": 16, "flip": -360, "a": -184}, "lin"]]
	var through: Array = [[2, Kit.mix(DUCK, {"x": 4, "h": 14}), "out"], [2, {"x": 20, "h": 17, "lean": 74, "r": [-8, 5], "a": 150, "l": [14, 4], "f": [14, 0.6], "ba": [-22, 4]}, "snap", "takeoff"],
		[2, Kit.mix(BALL, {"x": 40, "h": 25, "flip": 110, "a": 276}), "lin"], [2, {"x": 58, "h": 23, "flip": 200, "a": 366}, "lin"], [3, {"x": 76, "h": 12, "flip": 325, "a": 496}, "lin"], [1, {"x": 80, "h": 15, "flip": 360, "a": 536}, "lin"]]
	var spun: Array = [[2, {"x": 0, "h": 20, "lean": 26, "bow": -4, "r": [-14, -4], "a": 186, "l": [8, -12], "yaw": 25}, "out"],
		[4, {"x": -22, "h": 19, "lean": 30, "yaw": -150, "r": [-18, -2], "a": 183, "l": Red.FREE_HAND, "f": [-34, 0], "ba": [8, 14]}, "lin"], [4, {"x": -46, "h": 18, "yaw": -345, "f": [-34, 0], "b": [-62, 0]}, "lin"], [1, {"x": -48, "yaw": -360}, "lin"]]
	return [
		_move("dodge_02_kucniecie", "Duck: straight down under it, the sword flat over his back, and up.", [
			[3, DUCK, "snap"], [6, {"h": 10, "head": 26}, "out"]], 0.0),
		_move("dodge_03_odchyl", "Sway: the feet stay, the chest goes back out of its way, chin down, the arm hangs.", [
			[3, {"x": -9, "h": 19, "lean": -42, "bow": -4, "head": 52, "r": [-9, 1], "a": 176, "l": [-3, -17], "f": [15, 0], "b": [-16, 0]}, "snap"], [6, {"x": -11, "h": 18, "lean": -46}, "out"]], 0.0),
		_move("dodge_04_obrot", "Turn: round over the back foot and out, the sword sweeps between them.", spun + [_landed(spun, BACK)], BACK, [Red.slash(2, 10, 3, 1.1)]),
		_move("dodge_05_salto", "Back flip: off both feet over his own head, down low.", flip + [_landed(flip, BACK - 3)], BACK - 3, [Red.slash(4, 9, 6, 1.0)]),
		_move("dodge_06_przewrot", "Roll back: over the shoulder on the ground and straight up onto his feet.", roll_back + [_landed(roll_back, -60)], -60, [Red.flames(5, -20, 0.5, 2)]),
		_move("dodge_07_przewrot_w_przod", "Roll through: under it and past, over the shoulder, up on the other side.", through + [_landed(through, 86)], 86, [Red.slash(4, 9, 4, 0.9)]),
		_move("dodge_08_wybuch", "Blast: the point into the ground ahead of him, it goes off and throws him back.", [
			[3, {"x": 2, "h": 17, "lean": 34, "bow": -5, "r": [15, -6], "a": -48, "l": [-12, -4], "f": [12, 0], "b": [-13, 0]}, "snap"],
			[4, {"x": -40, "h": 30, "lean": 34, "bow": -6, "head": 28, "r": [12, 2], "a": 10, "l": [-12, 4], "fa": [21, 9], "ba": [14, 14]}, "snap", "takeoff"],
			[3, {"x": -62, "h": 22, "lean": 30, "fa": [17, 18], "ba": [-7, 20]}, "lin"], [4, {"x": -72, "h": 16, "lean": 40, "r": [4, 2], "a": 100, "l": [10, -13], "f": [-56, 0], "b": [-87, 0]}, "out"]], -72, [Red.burst(3, 1.05, 5, [30, 5])]),
		_move("dodge_09_pod_mieczem", "Under the sword: he drops onto one knee, the wide blade lies over him like a roof.", [
			[3, {"x": -4, "h": 14, "lean": 30, "bow": -5.5, "head": 24, "r": [12, 12], "a": 172, "l": [6, -13], "f": [11, 0], "b": [-19, 0]}, "snap"], [6, {"h": 13, "a": 176}, "out"]], 0.0, [Red.slash(1, 5, 4, 0.8)]),
		_move("dodge_10_smuga", "Streak: a flash where he stood, he is a step and a half back.", [
			[2, {"x": 2, "h": 18, "lean": 34, "bow": -5, "r": [-13, -5], "a": 188, "l": [9, -10]}, "out"], [3, {"x": -62, "h": 18, "lean": 42, "bow": -5, "head": 24, "f": [-42, 0], "b": [-83, 0]}, "snap"], [5, {"x": -69, "f": [-51, 0], "b": [-88, 0]}, "out"]], -70,
			[Red.burst(2, 0.7, 4, [0, 18]), {"k": "blaze_lance", "f": 3, "len": 6, "angle": 180, "size": 1.1, "spot": [-4, 22]}]),
	]


static func _in_air(id: String, notes: String, phases: Array, x: float = AIR_BACK, effects: Array = []) -> Dictionary:
	return Red.seq(id, notes, phases, {"start": Red.AIR, "back": 6, "end_x": x, "effects": effects, "fire": LICK, "trail": false})


static func _air_dodges() -> Array[Dictionary]:
	var h: float = Red.AIR["h"]
	var small: Dictionary = {"lean": 42, "bow": -6, "head": 26, "r": [-9, -3], "a": 168, "l": [8, -9], "fa": [12, 7], "ba": [8, 10]}
	return [
		_in_air("air_dodge_01_skulony", "Tuck: small behind his knees for a moment, on the spot.", [[3, small, "snap"], [6, {"head": 30}, "out"]], 0.0),
		_in_air("air_dodge_02_salto", "Back flip: over his own head and away.", [
			[2, Kit.mix(small, {"lean": 20}), "out"], [4, Kit.mix(BALL, {"x": -22, "h": h + 5, "flip": -170}), "lin"], [4, {"x": -46, "h": h, "flip": -360}, "lin"]], AIR_BACK, [Red.slash(2, 9, 6, 1.0)]),
		_in_air("air_dodge_03_obrot", "Turn: once round and away, the sword sweeps between them.", [
			[2, {"lean": 24, "bow": -4, "yaw": 25, "r": [-14, -4], "a": 186}, "out"], [4, {"x": -22, "yaw": -160, "r": [-18, -1], "a": 183, "l": Red.FREE_HAND, "fa": [11, 15], "ba": [-9, 17]}, "lin"], [4, {"x": -47, "yaw": -360}, "lin"]], AIR_BACK, [Red.slash(2, 9, 3, 1.1)]),
		_in_air("air_dodge_04_odrzut", "Recoil: the sword goes off in front of him and throws him back.", [
			[3, {"x": 2, "lean": 34, "bow": -5, "r": [14, -5], "a": -12, "l": [-11, 3], "fa": [9, 14], "ba": [-6, 17]}, "snap"], [3, {"x": -36, "lean": 34, "bow": -6, "head": 28, "r": [12, 2], "a": 14, "fa": [21, 7], "ba": [16, 12]}, "snap"], [5, {"x": -62, "lean": 24, "r": [2, 6], "a": 96, "fa": [15, 14], "ba": [0, 19]}, "out"]], AIR_BACK - 12, [Red.burst(3, 1.0, 5, [48, h + 2])]),
		_in_air("air_dodge_05_odchyl", "Sway: the chest falls back out of the way, the boots stay ahead.", [
			[3, {"x": -8, "lean": -48, "bow": -4, "head": 50, "r": [-10, 1], "a": 190, "l": [-4, -15], "fa": [23, 6], "ba": [16, 14]}, "snap"], [6, {"x": -16, "lean": -52}, "out"]], -18),
		_in_air("air_dodge_06_smuga", "Streak: a flash where he hung, he hangs a step back.", [
			[2, small, "out"], [3, {"x": -58, "lean": 36, "fa": [19, 12], "ba": [2, 18]}, "snap"], [4, {"x": -64}, "out"]], -66,
			[Red.burst(2, 0.7, 4, [0, h]), {"k": "blaze_lance", "f": 3, "len": 6, "angle": 180, "size": 1.1, "spot": [-4, h + 2]}]),
	]


static func _steps_back() -> Array[Dictionary]:
	return [
		_move("step_back_02_krok", "Step: one long step, he sinks into it and stands, his eyes never leave the enemy.", [
			[4, {"x": -10, "h": 20, "lean": 14, "bow": -4, "head": 24, "l": [6, -17], "r": [6, -8], "a": 122, "f": [8, 0], "b": [-36, 0]}, "out"], [5, {"x": -30, "h": 19, "lean": 20, "fa": [14, 17], "b": [-46, 0]}, "io"], [3, {"x": -37, "h": 20, "f": [-24, 0]}, "out"]], STEP),
		_move("step_back_03_odskok", "Hop: off the front foot, low and flat, down on both and he sits into it.", [
			[2, {"x": 1, "h": 18, "lean": 28, "bow": -5, "r": [0, -4], "a": 140, "l": [8, -13]}, "out"], [4, {"x": -24, "h": 27, "lean": 26, "bow": -5, "head": 24, "fa": [18, 14], "ba": [2, 20]}, "out", "takeoff"], [2, {"x": -36, "h": 21, "f": [-21, 0], "b": [-52, 0]}, "lin"], [4, {"x": STEP, "h": 15, "lean": 36, "l": [9, -14]}, "out"]], STEP),
		_move("step_back_04_obrot", "Turn: back over one heel, the sword comes round and lands on the shoulder.", [
			[3, {"x": -8, "h": 21, "lean": 18, "bow": -4, "yaw": -90, "r": [-15, -5], "a": 188, "l": Red.FREE_HAND, "f": [-22, 0], "ba": [6, 15]}, "lin"], [4, {"x": -30, "h": 20, "lean": 22, "yaw": -270, "f": [-22, 0], "b": [-46, 0]}, "lin"], [2, {"x": -37, "yaw": -360, "fa": [14, 17], "r": [-8, 2], "a": 150}, "lin"]], STEP, [Red.slash(1, 9, 3, 1.0)]),
		_move("step_back_05_slizg", "Slide: both feet stay down, he skids back in a low stance, a line burns where he slid.", [
			[2, {"x": 1, "h": 16, "lean": 34, "bow": -5, "r": [-12, -5], "a": 186, "l": [9, -13], "f": [16, 0], "b": [-14, 0]}, "out"], [9, {"x": -46, "h": 15, "lean": 40, "head": 22, "f": [-28, 0], "b": [-64, 0]}, "out"]], STEP - 8, [Red.flames(3, -2, 0.55, 2), Red.burst(2, 0.4, 3, [14, 3])]),
		_move("step_back_06_linia", "Line: the point draws a burning line between them as he steps away: not a step further.", [
			[3, {"x": 1, "h": 18, "lean": 38, "bow": -5, "r": [16, -4], "a": -44, "l": [-10, -8], "f": [11, 0], "b": [-14, 0]}, "snap"], [5, {"x": -22, "h": 18, "lean": 32, "r": [13, -6], "a": -40, "fa": [14, 15], "b": [-40, 0]}, "io"], [4, {"x": -39, "h": 18, "lean": 22, "r": [-2, 6], "a": 126, "l": [8, -13], "f": [-24, 0], "b": [-53, 0]}, "out"]], STEP - 2, [Red.pillar(5, 32, 0.6, 3)]),
		_move("step_back_07_smuga", "Streak: a short flash, he is a step back.", [
			[2, {"x": 1, "h": 20, "lean": 22, "bow": -5, "r": [4, -8], "a": 128, "l": [8, -13]}, "out"], [2, {"x": -36, "h": 19, "lean": 30, "f": [-21, 0], "b": [-52, 0]}, "snap"], [5, {"x": STEP, "f": [-27, 0], "b": [-55, 0]}, "out"]], STEP, [Red.burst(2, 0.45, 4, [0, 16]), {"k": "blaze_lance", "f": 2, "len": 5, "angle": 180, "size": 0.8, "spot": [2, 22]}]),
	]
