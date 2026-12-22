extends RefCounted
## Blue worn out (#231): losing his balance, standing tired (loops) and getting up slowly after a knockdown, four
## ways each, both sides. All of it plain and heavy, the back never hollow. Getting up starts flat on his back, as
## he lies after the guard broken in the air. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")
const Broken := preload("res://tools/variants/blue_broken.gd")

## One heavy breath (ticks).
const PANT: int = 76
const PANT_STEP: int = 2
## Lying down, the heels are this far ahead of the hips.
const HEELS: float = 33.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _off_balance() + _tired() + _get_up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Both feet on the ground round [param x].
static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


static func _off_balance() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false}
	return [
		Kit.seq("off_balance_01_grot", "Point: he tips forward, the point goes into the ground in front of him and holds him; he pushes himself up on it.", [
			[4, {"x": 5, "h": 30, "lean": 26, "bow": -3, "head": 14, "ba": [-17, 26], "r": [6, 0], "a": -20}, "in"],
			[4, Kit.mix(_feet(12, 11, 21), {"h": 23, "lean": 38, "bow": -5, "head": 14, "r": [13, 11], "a": -72, "g": -11, "ring": 2.5}), "in", "land"], [8, {"h": 22, "head": 18}, "out"],
			[7, {"x": 9, "h": 27, "lean": 14, "bow": -3, "head": 6, "b": [-7, 0], "r": [11, 9], "a": -70}], [7, Kit.guard(8, {"f": [23, 0], "b": [-5, 0]}), "out"]], opts),
		Kit.seq("off_balance_02_do_tylu", "Back: he tips over his heels, the back foot stamps down far behind him and stops it.", [
			[5, {"x": -7, "h": 31, "lean": -13, "bow": 0, "head": -10, "fa": [15, 27], "b": [-9, 0], "r": [8, 5], "a": 48}, "in"],
			[4, Kit.mix(_feet(-19, 13, 18), {"h": 22, "lean": 14, "bow": -5, "head": 12, "r": [-2, -10], "a": 6, "ring": 3.0}), "in", "land"], [7, {"h": 21, "head": 17}, "out"], [9, Kit.guard(-20)]], opts),
		Kit.seq("off_balance_03_dwa_kroki", "Two steps: he staggers back, one heavy step and another, the head hanging, and gathers himself.", [
			[6, Kit.mix(_feet(-11, 20, 11), {"h": 27, "lean": 18, "bow": -4, "head": 22, "r": [3, -14], "a": -12}), "lin"], [7, {"x": -23, "h": 25, "f": [-34, 0], "lean": 6, "head": 12, "r": [4, -10], "a": 14}, "lin"],
			[5, {"x": -28, "h": 22, "b": [-46, 0], "f": [-16, 0], "lean": 28, "bow": -5, "head": 20, "r": [0, -13], "a": -4}, "out"], [8, {"h": 21.5}], [9, Kit.guard(-31)]], opts),
		Kit.seq("off_balance_04_kolysze", "Sway: his feet stay where they are, the body swings forward and back over them, the shaft held out against it.", [
			[7, {"x": 7, "h": 29, "lean": 26, "bow": -4, "head": 16, "b": [-9, 0], "r": [10, -4], "a": 24, "g": 14}], [9, {"x": -7, "h": 29.5, "lean": -9, "bow": -1, "head": 8, "r": [10, -2], "a": -14}],
			[8, {"x": 4, "h": 28, "lean": 18, "bow": -3, "head": 12, "r": [8, -6], "a": 16}], [9, Kit.guard(0.0)]], opts),
	]


## A loop of one heavy breath in [param base], [param sway] as in Stance.
static func _pant(id: String, notes: String, base: Dictionary, sway: Dictionary) -> Dictionary:
	var keys: Array = []
	for at in range(0, PANT + 1, PANT_STEP):
		keys.append([at, Stance._swayed(base, sway, PANT, at), "lin"])
	return Stance._loop(id, notes, keys)


static func _tired() -> Array[Dictionary]:
	return [
		_pant("tired_01_na_wloczni", "On the spear: the point in the ground, both hands high on the shaft, all his weight hangs on it, the head between the arms.",
			{"x": 0, "h": 26, "lean": 34, "bow": -5, "head": 20, "f": [8, 0], "b": [-15, 0], "r": [13, 9], "a": -89, "g": -11, "grip": true},
			{"h": [1.6, 1], "lean": [3.6, 1], "head": [7.0, 1], "bow": [1.0, 1], "r": [[-0.8, 0.0], 1]}),
		_pant("tired_02_kolano", "Knee: on one knee, one hand on the spear stuck in the ground, the other on the knee.",
			{"x": 0, "h": 17.5, "lean": 24, "bow": -5, "head": 24, "f": [13, 0], "b": [-17, 0], "r": [12, 14], "a": -88, "l": [7, -13]},
			{"lean": [4.0, 1], "head": [7.0, 1], "bow": [1.0, 1], "r": [[-0.8, 0.6], 1]}),
		_pant("tired_03_reka_na_udzie", "Hand on the thigh: bent over, one hand on the front leg, the spear trails with its point on the ground.",
			{"x": 0, "h": 25, "lean": 36, "bow": -5, "head": 16, "f": [12, 0], "b": [-14, 0], "r": [-9, -16], "a": 199, "l": [1, -19]},
			{"h": [1.6, 1], "lean": [4.5, 1], "head": [7.0, 1], "bow": [1.0, 1], "r": [[0.0, 1.2], 1]}),
		_pant("tired_04_zwieszony", "Hanging: he stands, the arms and the head hang, the point rests on the ground in front of him, only the shoulders go up and down.",
			{"x": 0, "h": 29, "lean": 15, "bow": -4.5, "head": 34, "f": [8, 0], "b": [-9, 0], "r": [2, -21], "a": -25, "l": [-2, -21]},
			{"h": [1.2, 1], "lean": [3.8, 1], "head": [6.0, 1], "bow": [1.2, 1], "r": [[0.0, 0.9], 1], "l": [[0.8, 0.9], 1], "a": [1.0, 1]}),
	]


## Off the ground in one stiff piece round the heels: [param from] degrees left to the upright.
static func _plank(from: float, more: Dictionary = {}) -> Dictionary:
	var a: float = deg_to_rad(from)
	return Kit.mix({"x": HEELS - (HEELS - 0.4) * sin(a), "h": maxf(3.0, (HEELS - 0.4) * cos(a)), "lean": -from, "f": [HEELS, 0], "b": [HEELS - 1.0, 0]}, more)


static func _get_up() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(Broken.LYING, {"grip": false})}
	var hands: Dictionary = {"grip": true, "g": -11}
	return [
		Kit.seq("get_up_slow_01_po_wloczni", "Up the spear: he sits up, drives the point in, pulls himself onto one knee on it, a breath, and stands up.", [
			[12, {"x": 2, "h": 6, "lean": -18, "bow": -5, "head": 14, "f": [26, 0], "b": [20, 0], "r": [10, 6], "a": 100, "l": [-9, -17]}, "io"],
			[8, Kit.mix(hands, {"x": 6, "h": 8, "lean": 14, "bow": -6, "head": 16, "f": [23, 0], "b": [4, 0], "r": [14, 17], "a": -88, "ring": 1.5}), "in", "land"],
			[11, {"x": 12, "h": 17.5, "lean": 22, "bow": -5, "head": 20, "f": [25, 0], "b": [-5, 0], "r": [12, 14]}], [9, {"h": 17, "head": 24}],
			[11, {"x": 14, "h": 28, "lean": 12, "bow": -3, "head": 8, "b": [5, 0], "r": [9, 7], "a": -74}], [8, Kit.guard(15), "out"]], opts),
		Kit.seq("get_up_slow_02_reka", "Hand: over the side onto one hand and one knee, the head hanging, he pushes the ground away and stands up.", [
			[11, {"x": 2, "h": 8, "lean": -28, "bow": -4, "head": 10, "f": [26, 0], "b": [18, 0], "r": [6, -8], "a": 176, "L": [-17, 1]}],
			[11, {"x": 8, "h": 16, "lean": 52, "bow": -6, "head": 18, "f": [18, 0], "b": [-11, 0], "r": [-6, -11], "a": 190, "L": [23, 2]}, "io", "land"], [10, {"h": 15.5, "head": 26, "L": [23, 2]}],
			[11, {"x": 11, "h": 25, "lean": 32, "bow": -5, "head": 16, "b": [-3, 0], "r": [-5, -14], "a": 180, "l": [3, -18]}], [11, Kit.guard(11, {"f": [18, 0], "b": [2, 0]}), "io"]], opts),
		Kit.seq("get_up_slow_03_siada", "Sits: he sits up and stays there, the arms on his knees, the head down; then he stands up in one go.", [
			[13, {"x": 0, "h": 5, "lean": 14, "bow": -6, "head": 26, "f": [21, 0], "b": [17, 0], "r": [14, 1], "a": 16, "l": [13, 0]}, "io"], [14, {"lean": 17, "head": 32}], [8, {"lean": 15, "head": 28}],
			[8, {"x": 9, "h": 17, "lean": 42, "bow": -5, "head": 6, "b": [4, 0], "r": [4, -10], "a": 2, "l": [2, -16]}, "in"], [9, Kit.guard(13, {"f": [21, 0], "b": [4, 0]}), "out"]], opts),
		Kit.seq("get_up_slow_04_deska", "Plank: he rises stiff as a board round his heels, without bending, as if something pulled him up, and opens the guard.", [
			[7, _plank(78, {"head": -30}), "in"], [14, _plank(14, {"head": 10, "r": [5, -21], "a": 158, "l": [4, -21]}), "io"], [6, _plank(0, {"lean": 3, "bow": -2, "head": 16, "r": [0, -21], "a": 150, "l": [0, -21]}), "out"], [12, {"head": 14}],
			[8, Kit.guard(26, {"f": [HEELS, 0], "b": [17, 0]}), "io"]], opts),
	]
