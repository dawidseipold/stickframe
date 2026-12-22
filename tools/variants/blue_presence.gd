extends RefCounted
## Blue's taunt and his entrance (#231, picked by Dawid 2026-12-22) and his victory. Still,
## straight, heavy, looking down at the opponent; the power shows around him (lightning from the sky, sharp ice).
## The taunt and the entrance end in the picked standing pose, the spear on his shoulder; victories start in the guard and
## stay in their last pose. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

## The spear stuck upright in the ground: how high the hand holds it then, its angle, and the end of its shaft.
const STUCK_HAND: float = 48.0
const STUCK: float = -90.0
const SHAFT_END: float = 65.0
## Out of the picture.
const SKY: float = 420.0
## Both arms folded on the chest, the chin down.
const FOLDED: Dictionary = {"r": [7, -8], "l": [6, -11], "rz": -5, "lz": 5}
const UNFOLDED: Dictionary = {"rz": 0, "lz": 0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _taunts() + _intros() + _victories():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Both feet on the ground round [param x].
static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


## The spear left standing in the ground at [param x].
static func _planted(x: float) -> Dictionary:
	return {"W": [x, STUCK_HAND], "stuck": STUCK}


## Point in the ground (Dawid 2026-12-22: "he should lean on the spear too"): it goes in, a bolt strikes it, he leans.
static func _taunts() -> Array[Dictionary]:
	var home: Dictionary = Stance.standing(UNFOLDED)
	var behind: float = -13.0
	return [
		Kit.seq("taunt_01_oparty_plecami", "Point in the ground behind him: straight off the shoulder, a bolt strikes it; he leans back on the shaft, arms folded, and looks down at him.", [
			[5, {"h": 31.5, "lean": 3, "head": 2, "r": [2, 14], "a": 168}, "out"], [3, {"x": -3, "h": 25, "lean": -3, "bow": -3, "head": 14, "f": [10, 0], "b": [-8, 0], "R": [-10, STUCK_HAND], "a": 270, "l": [4, -18], "wl": -1.0, "ring": 2.0}, "snap", "impact"], [6, {}],
			[1, _planted(behind)], [10, Kit.mix(FOLDED, {"x": -3, "h": 29, "lean": -19, "bow": -1.5, "head": 27, "f": [15, 0], "b": [8, 0], "stuck": -88.0}), "out"], [26, {"head": 31, "h": 28.7}], [26, {"head": 27, "h": 29}],
			[8, Kit.mix(UNFOLDED, {"x": -3, "h": 29, "lean": -4, "head": 10, "R": [-10, STUCK_HAND], "l": [-1, -21], "f": [9, 0], "b": [-5, 0], "stuck": STUCK})], [1, {"hold": true, "a": 270}], [9, Kit.mix(home, {"wl": NAN, "ring": 2.0}), "io"]],
			{"start": Stance.standing(), "back": false, "effects": [{"k": "bolt_strike", "f": 6, "to": [behind, 0], "size": 1.4, "seed": 3}]}),
	]


static func _intros() -> Array[Dictionary]:
	var low: Dictionary = {"x": -5, "h": 14, "lean": 14, "bow": -3, "head": 18, "f": [6, 0], "b": [-11, 0], "r": [11, 17], "a": -88, "g": -11}
	return [
		Kit.seq("intro_01_piorun", "Bolt: lightning strikes and he comes down with it onto the point, low, and gets up slowly.", [
			[14, {}], [3, {"h": 40}, "lin", "impact"], [3, Kit.mix(low, {"ring": 3.0}), "out"], [26, {"h": 13.5}], [14, {"h": 28, "lean": 4, "bow": -2, "head": 10, "r": [9, 9], "a": -40, "l": [2, -20]}, "io"],
			[14, Stance.standing(Kit.mix(UNFOLDED, {"ring": 2.0})), "io"], [10, {}]],
			{"start": {"x": 0, "h": SKY, "lean": 26, "bow": -6, "head": 10, "r": [5, -3], "a": -89, "g": -11, "fa": [13, 19], "ba": [11, 22]}, "back": false, "effects": [
				{"k": "bolt_strike", "f": 13, "to": [8, 0], "size": 2.0, "seed": 3}, {"k": "bolt_ground", "f": 18, "spot": [6, 0], "len": 26, "size": 1.2}]}),
	]


## On the end of the shaft of the spear standing at [param x], arms folded, half turned to the viewer.
static func _on_top(x: float) -> Dictionary:
	return Kit.mix(FOLDED, {"x": x, "h": SHAFT_END + 32.6, "lean": 0, "bow": -1, "head": 27, "f": [x + 3, SHAFT_END], "b": [x - 2, SHAFT_END]})


## Great spikes out of the ground from [param x] on, [param way] 1 to his right or -1 to his left.
static func _spikes(at: int, x: float, way: float, size: float, seed: int, stand: int = 40) -> Dictionary:
	return {"k": "ice_great_spikes", "f": at, "to": [x, 0], "turn": 0.0 if way > 0.0 else 180.0, "size": size, "seed": seed, "s": {"hold_ticks": stand}}


static func _bolt(at: int, x: float, size: float, seed: int) -> Dictionary:
	return {"k": "bolt_strike", "f": at, "to": [x, 0], "turn": 0.0, "size": size, "seed": seed}


## It ends on the spear (Dawid 2026-12-22: the first ones were weak, only the one on the spear was interesting).
static func _victories() -> Array[Dictionary]:
	var x: float = 16.0
	var sway: Array = [[30, {"lean": 1.2, "head": 30}], [30, {"lean": 0, "head": 27}]]
	return [
		Kit.seq("victory_03_z_nieba", "Out of the sky: gone upwards in a flash, a silence, and he comes down with a great bolt, standing on the end of the spear; it goes into the ground, spikes burst out on both sides and he folds his arms.", [
			[5, Kit.mix(Kit.GUARD, {"h": 14, "lean": 40, "bow": -5, "head": 6, "r": [-8, -8], "a": 20}), "out"], [2, {"x": 4, "h": 60, "lean": 6, "bow": -1, "head": -8, "r": [7, 14], "a": 82, "fa": [2, 32], "ba": [-5, 32]}, "in", "takeoff"], [3, {"x": 10, "h": SKY}, "lin"],
			[1, Kit.mix(_riding(x, SKY), {})], [28, {}], [3, _riding(x, SHAFT_END), "lin", "impact"],
			[3, {"h": SHAFT_END + 17, "lean": 24, "bow": -5, "head": 14, "l": [-10, -12], "r": [10, -13]}, "out"], [16, {"h": SHAFT_END + 16.5}], [14, _on_top(x), "io"]] + sway,
			{"back": false, "effects": [{"k": "bolt_dash", "f": 5, "len": 7, "size": 1.2}, _bolt(38, x, 2.4, 4), _spikes(43, x + 24, 1.0, 1.1, 4, 50), _spikes(43, x - 24, -1.0, 1.1, 3, 50)]}),
	]


## Standing on the end of the spear as it falls point first, the end of its shaft at [param end].
static func _riding(x: float, end: float) -> Dictionary:
	return {"x": x, "h": end + 27, "lean": 10, "bow": -4, "head": 14, "f": [x + 3, end], "b": [x - 2, end], "l": [-9, -8], "r": [9, -9], "W": [x, end - SHAFT_END + STUCK_HAND], "stuck": STUCK}
