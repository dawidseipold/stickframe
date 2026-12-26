extends RefCounted
## Red losing his balance and standing tired (#43). No. 1 of both pools is the v44 clip (misc405, misc404), the new ones
## start at 2. Tired is a loop of one heavy breath, nothing burns. He keeps hold of the sword (Dawid 2026-12-26); a free
## arm hangs or carries weight, it never rests on the blade; the back is never hollow. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

const LICK: float = 0.55
## One heavy breath (ticks).
const PANT: int = 72
const PANT_STEP: int = 2


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_off_balance() + _tired())


static func _feet(x: float, front: float, back: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "f": [x + front, 0], "b": [x - back, 0]}, more)


static func _off_balance() -> Array[Dictionary]:
	var lost := func(id: String, notes: String, phases: Array, x: float, effects: Array = []) -> Dictionary:
		return Red.seq(id, notes, phases, {"start": Red.IDLE, "home": Red.IDLE, "back": 9, "end_x": x, "effects": effects, "fire": LICK, "trail": false})
	return [
		lost.call("off_balance_02_do_tylu", "Back: he tips over his heels with the sword still held on his shoulder in both hands, the back foot stamps down far behind him and stops it.", [
			[6, {"x": -6, "h": 28, "lean": -19, "bow": -3, "head": 18, "r": [9, -13], "a": 124, "l": [10, -12], "fa": [14, 20], "b": [-7, 0]}, "in"], [4, _feet(-19, 13, 17, {"h": 18, "lean": 16, "bow": -6, "head": 28, "r": [11, -13], "a": 112, "l": [12, -12]}), "in", "land"], [6, {"h": 16.5, "lean": 20, "head": 32, "a": 104}, "out"]], -18),
		lost.call("off_balance_03_do_przodu", "Forward: the sword falls off the shoulder ahead of him and drags him two steps after it.", [
			[5, {"x": 6, "h": 26, "lean": 34, "bow": -5, "head": 20, "r": [17, -4], "a": 24, "l": [-10, -4], "ba": [4, 17]}, "in"], [4, {"x": 18, "h": 20, "lean": 52, "r": [16, -10], "a": -18, "f": [30, 0], "b": [8, 0]}, "in"], [4, _feet(28, 14, 16, {"h": 17, "lean": 46, "bow": -6, "head": 26, "r": [15, -8], "a": -30, "l": [-12, -6], "ring": 2.0}), "out", "land"], [5, {}], [4, {"x": 26, "h": 22, "lean": 24, "r": [10, -4], "a": 70, "l": [6, -14]}, "in"]], 25, [Red.burst(10, 0.35, 2, [66, 3])]),
		lost.call("off_balance_04_na_jednej", "One leg: he hops back on one foot, the arm rowing, until the other one finds the ground.", [
			[4, {"x": -5, "h": 28, "lean": -10, "bow": -3, "head": 20, "l": [14, 6], "r": [-2, -4], "a": 142, "fa": [15, 15]}, "out"], [4, {"x": -14, "h": 26, "lean": 12, "l": [2, 17], "ba": [-2, 25], "fa": [18, 12]}, "lin"], [4, {"x": -20, "h": 22, "lean": -6, "l": [-12, 6], "b": [-24, 0]}, "lin"], [4, _feet(-24, 13, 11, {"h": 17, "lean": 30, "bow": -6, "head": 28, "l": [10, -13], "r": [-6, -2], "a": 150}), "in", "land"], [5, {}]], -23),
		lost.call("off_balance_05_obrot", "Round: the sword's weight swings him once round and he plants himself behind it.", [
			[4, {"x": -3, "h": 24, "lean": 10, "bow": -4, "yaw": -70, "r": [-14, -3], "a": 184, "l": [12, 0], "ba": [-8, 18]}, "in"], [5, {"x": -10, "h": 22, "lean": 20, "yaw": -240, "r": [-18, -4], "a": 188, "l": [-10, 4], "f": [-14, 0], "ba": [8, 14]}, "lin"], [5, _feet(-16, 14, 16, {"h": 16, "lean": 34, "bow": -6, "head": 28, "yaw": -360, "l": [12, -12]}), "out", "land"], [5, {}]], -15, [Red.slash(3, 11, 3, 0.95)]),
	]


## A loop of one heavy breath in [param base], [param sway] as in Stance.
static func _pant(id: String, notes: String, base: Dictionary, sway: Dictionary) -> Dictionary:
	var keys: Array = []
	for at in range(0, PANT + 1, PANT_STEP):
		keys.append([at, Stance._swayed(Kit.mix(Red.IDLE, base), sway, PANT, at), "lin"])
	return Stance._loop(id, notes, keys)


static func _tired() -> Array[Dictionary]:
	return [
		_pant("tired_02_na_mieczu", "On the sword: the point in the ground, both hands on the handle, his head hangs over them.",
			{"x": -4, "h": 22, "lean": 32, "bow": -6, "head": 30, "R": [14, 34], "a": 270, "L": [12, 36], "f": [10, 0], "b": [-17, 0]}, {"h": [1.2, 1], "lean": [3.5, 1], "head": [7.0, 1], "bow": [0.6, 1]}),
		_pant("tired_03_reka_na_kolanie", "Hand on the knee: bent over, one hand on the knee, the sword dropped behind him on the ground.",
			{"x": -3, "h": 21, "lean": 46, "bow": -6, "head": 28, "r": [-10, -13], "a": 206, "L": [12, 14], "f": [12, 0], "b": [-13, 0]}, {"h": [1.0, 1], "lean": [4.0, 1], "head": [7.0, 1], "bow": [0.6, 1]}),
		_pant("tired_04_zwieszony", "Hanging: he stands, both arms and the head hang, the point drags on the ground, only the shoulders go up and down.",
			{"x": 0, "h": 25.5, "lean": 20, "bow": -5, "head": 40, "r": [-3, -18], "a": 222, "l": [2, -19], "f": [9, 0], "b": [-8, 0]}, {"h": [1.0, 1], "lean": [4.0, 1], "head": [6.0, 1], "bow": [0.8, 1], "r": [[0.0, 0.8], 1], "l": [[0.8, 0.8], 1]}),
		_pant("tired_05_kolano", "Knee: down on one knee, the sword stands beside him, the free arm lies over the other knee.",
			{"x": -4, "h": 13, "lean": 32, "bow": -6, "head": 34, "R": [17, 32], "a": 270, "l": [13, -15], "f": [9, 0], "b": [-23, 0]}, {"h": [0.8, 1], "lean": [4.0, 1], "head": [7.0, 1], "bow": [0.6, 1]}),
	]
