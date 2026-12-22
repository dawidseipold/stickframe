extends RefCounted
## Blue's taunt and his entrance (#231, picked by Dawid 2026-12-22), and four ways of his victory to pick from. Still,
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
	var ahead: float = 18.0
	return [
		Kit.seq("taunt_01_oparty_plecami", "Point in the ground behind him: straight off the shoulder, a bolt strikes it; he leans back on the shaft, arms folded, and looks down at him.", [
			[5, {"h": 31.5, "lean": 3, "head": 2, "r": [2, 14], "a": 168}, "out"], [3, {"x": -3, "h": 25, "lean": -3, "bow": -3, "head": 14, "f": [10, 0], "b": [-8, 0], "R": [-10, STUCK_HAND], "a": 270, "l": [4, -18], "wl": -1.0, "ring": 2.0}, "snap", "impact"], [6, {}],
			[1, _planted(behind)], [10, Kit.mix(FOLDED, {"x": -3, "h": 29, "lean": -19, "bow": -1.5, "head": 27, "f": [15, 0], "b": [8, 0], "stuck": -88.0}), "out"], [26, {"head": 31, "h": 28.7}], [26, {"head": 27, "h": 29}],
			[8, Kit.mix(UNFOLDED, {"x": -3, "h": 29, "lean": -4, "head": 10, "R": [-10, STUCK_HAND], "l": [-1, -21], "f": [9, 0], "b": [-5, 0], "stuck": STUCK})], [1, {"hold": true, "a": 270}], [9, Kit.mix(home, {"wl": NAN, "ring": 2.0}), "io"]],
			{"start": Stance.standing(), "back": false, "effects": [{"k": "bolt_strike", "f": 6, "to": [behind, 0], "size": 1.4, "seed": 3}]}),
		Kit.seq("taunt_02_oparty_barkiem", "Point in the ground ahead of him: a bolt strikes it; he leans his shoulder on the shaft, one hand high on it, one foot across the other, and looks down at him.", [
			[6, {"h": 31.5, "lean": -4, "head": 2, "r": [8, 16], "a": 86}, "out"], [3, {"x": 3, "h": 24, "lean": 14, "bow": -3, "head": 8, "f": [15, 0], "b": [-9, 0], "R": [ahead - 3.0, STUCK_HAND], "a": -90, "ring": 2.0}, "snap", "impact"], [6, {}],
			[1, _planted(ahead)], [10, {"x": 3, "h": 30.5, "lean": 17, "bow": -3, "head": 14, "f": [-2, 0], "b": [9, 0], "R": [ahead - 3.0, 58], "l": [2, -20], "stuck": -93.0}, "out"], [26, {"head": 18}], [26, {"head": 14}],
			[8, {"x": 1, "h": 29, "lean": 9, "bow": -2, "head": 8, "f": [9, 0], "b": [-5, 0], "R": [ahead - 1.0, STUCK_HAND], "stuck": STUCK}], [1, {"hold": true, "a": -90}], [10, Kit.mix(home, {"ring": 2.0}), "io"]],
			{"start": Stance.standing(), "back": false, "effects": [{"k": "bolt_strike", "f": 7, "to": [ahead, 0], "size": 1.4, "seed": 3}]}),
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


## All four end on the spear (Dawid 2026-12-22: the first ones were weak, only the one on the spear was interesting).
static func _victories() -> Array[Dictionary]:
	var x: float = 16.0
	var sway: Array = [[30, {"lean": 1.2, "head": 30}], [30, {"lean": 0, "head": 27}]]
	var toss: Array = [
		[5, {"h": 23, "lean": 16, "bow": -4, "head": 4, "r": [2, -14], "a": 80, "l": [-6, -16]}, "out"], [3, {"h": 32, "lean": -4, "bow": -1, "head": -14, "r": [7, 21], "a": 90}, "snap"],
		[1, {"W": [10, 72], "stuck": 90}], [4, {"W": [12, SKY], "r": [6, 20]}, "lin"]]
	var in_ground: Array = [
		[5, {"h": 31.5, "lean": -4, "r": [8, 16], "a": 86, "l": [2, -18]}, "out"], [3, {"h": 24, "lean": 14, "bow": -3, "head": 8, "f": [12, 0], "b": [-9, 0], "R": [x, STUCK_HAND], "a": -90, "ring": 2.0}, "snap", "impact"], [5, {}], [1, _planted(x)]]
	# Folded down and gone up over the shaft; the flash starts with the second key.
	var leap: Array = [
		[4, {"x": -4, "h": 16, "lean": 30, "bow": -5, "head": 0, "l": [-8, -14], "r": [-8, -14]}, "out"], [2, {"x": 4, "h": 44, "lean": 8, "bow": -1, "fa": [2, 32], "ba": [-6, 32]}, "in", "takeoff"],
		[3, {"x": x, "h": SHAFT_END + 50, "lean": 10, "bow": -4, "fa": [10, 20], "ba": [2, 25]}, "out", "apex"]]
	return [
		Kit.seq("victory_01_burza", "Storm: he throws the spear up into the sky, it comes back with a bolt and stands in the ground; in a flash he stands on the end of its shaft, arms folded, and lightning strikes on both sides of him.",
			toss + [[8, {"r": [-4, -19], "l": [2, -20], "lean": -1, "h": 31, "head": 6, "W": [x, SKY], "stuck": 0}, "io"], [8, {"stuck": STUCK, "head": 16}, "lin"], [3, _planted(x), "lin", "impact"], [14, {}]] + leap + [
			[4, {"h": SHAFT_END + 23, "lean": 16, "bow": -4, "head": 10, "f": [x + 3, SHAFT_END], "b": [x - 2, SHAFT_END], "l": [4, -17], "r": [-4, -17]}, "in", "land"], [9, _on_top(x), "out"]] + sway + sway,
			{"back": false, "effects": [_bolt(30, x, 2.0, 4), {"k": "bolt_dash", "f": 54, "len": 7, "size": 1.0}, _bolt(78, x - 70, 1.7, 5), _bolt(90, x + 74, 1.7, 7), _bolt(108, x - 46, 2.2, 9), _bolt(118, x + 50, 2.2, 11)]}),
		Kit.seq("victory_02_kuca", "Crouching: he drives the spear in, a flash, and he crouches on the end of its shaft like on a post, the arms on his knees, looking down; great spikes shoot up on both sides below him.",
			in_ground + leap + [
			[4, {"h": SHAFT_END + 12, "lean": 30, "bow": -5, "head": 12, "f": [x + 4, SHAFT_END], "b": [x - 2, SHAFT_END], "l": [8, -13], "r": [4, -15]}, "in", "land"], [8, {"x": x - 5, "h": SHAFT_END + 11, "lean": 34, "bow": -5, "head": 26, "l": [15, -10], "r": [12, -11]}, "out"],
			[30, {"head": 31}], [30, {"head": 26}], [30, {"head": 31}]],
			{"back": false, "effects": [{"k": "bolt_dash", "f": 18, "len": 7, "size": 1.0}, _spikes(34, x + 30, 1.0, 1.0, 4, 60), _spikes(37, x - 30, -1.0, 1.0, 3, 60)]}),
		Kit.seq("victory_03_z_nieba", "Out of the sky: gone upwards in a flash, a silence, and he comes down with a great bolt, standing on the end of the spear; it goes into the ground, spikes burst out on both sides and he folds his arms.", [
			[5, Kit.mix(Kit.GUARD, {"h": 14, "lean": 40, "bow": -5, "head": 6, "r": [-8, -8], "a": 20}), "out"], [2, {"x": 4, "h": 60, "lean": 6, "bow": -1, "head": -8, "r": [7, 14], "a": 82, "fa": [2, 32], "ba": [-5, 32]}, "in", "takeoff"], [3, {"x": 10, "h": SKY}, "lin"],
			[1, Kit.mix(_riding(x, SKY), {})], [28, {}], [3, _riding(x, SHAFT_END), "lin", "impact"],
			[3, {"h": SHAFT_END + 17, "lean": 24, "bow": -5, "head": 14, "l": [-10, -12], "r": [10, -13]}, "out"], [16, {"h": SHAFT_END + 16.5}], [14, _on_top(x), "io"]] + sway,
			{"back": false, "effects": [{"k": "bolt_dash", "f": 5, "len": 7, "size": 1.2}, _bolt(38, x, 2.4, 4), _spikes(43, x + 24, 1.0, 1.1, 4, 50), _spikes(43, x - 24, -1.0, 1.1, 3, 50)]}),
		Kit.seq("victory_04_siedzi", "Sitting: he drives the spear in, a flash, and he sits up on the end of its shaft, one knee drawn up, an arm over it, the other leg hanging; a bolt strikes behind him, current runs down the shaft.",
			in_ground + leap + [
			[4, {"x": x - 2, "h": SHAFT_END + 8, "lean": 14, "bow": -4, "head": 8, "fa": [12, 9], "ba": [6, 30], "l": [6, -14], "r": [-6, -17]}, "in", "land"], [8, {"x": x - 2, "h": SHAFT_END + 4, "lean": 6, "bow": -4, "head": 20, "fa": [11, 6], "ba": [5, 31], "l": [16, -5], "r": [-5, -18]}, "out"],
			[30, {"head": 25, "ba": [7, 30.6]}], [30, {"head": 20, "ba": [4, 31.2]}], [30, {"head": 25, "ba": [7, 30.6]}]],
			{"back": false, "effects": [{"k": "bolt_dash", "f": 18, "len": 7, "size": 1.0}, _bolt(46, x - 74, 2.2, 5), {"k": "bolt_weapon", "f": 48, "len": 70}]}),
	]


## Standing on the end of the spear as it falls point first, the end of its shaft at [param end].
static func _riding(x: float, end: float) -> Dictionary:
	return {"x": x, "h": end + 27, "lean": 10, "bow": -4, "head": 14, "f": [x + 3, end], "b": [x - 2, end], "l": [-9, -8], "r": [9, -9], "W": [x, end - SHAFT_END + STUCK_HAND], "stuck": STUCK}
