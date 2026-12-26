extends RefCounted
## Red's block ahead, on the ground and in the air (#43): up in three ticks, the blow lands on the wide blade, the whole
## body takes it, and out. No. 1 of both pools is the v44 clip (groundBlock, airBlock), the new ones start at 2. Dawid
## picked no. 2 of both (2026-12-26), so that one is there in every direction of the game: on the ground ahead, diagonally
## up and up, in the air also diagonally down and down; the game turns him round for the ones behind him. The game holds the guard before the marker impact. Both sides.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

const LICK: float = 0.55
const RAISE: int = 3
const HELD: int = 5
## The blade upright ahead of him, both hands at the handle, the shoulder behind it.
const WALL: Dictionary = {"h": 18, "lean": 30, "bow": -5, "head": 16, "r": [13, -12], "a": 88, "l": [13, -8]}
const FEET: Dictionary = {"f": [13, 0], "b": [-21, 0]}
## The picked block for the other directions: the blade across a blow from up ahead, from above, from below ahead and from
## below. "guard" is how he holds it, "taken" the blow landing, "thrown" him shoving it away.
const WAYS: Dictionary = {
	"diag": {
		"guard": {"lean": 18, "head": 4, "r": [16, -2], "a": 128, "l": [14, 1]},
		"taken": {"lean": 16, "head": 14, "r": [11, -4], "a": 134, "l": [9, 0]},
		"thrown": {"lean": 24, "head": 0, "r": [17, 5], "a": 118, "l": [15, 8]}},
	"up": {
		"guard": {"lean": 10, "head": -8, "r": [14, 11], "a": 172, "l": [10, 14]},
		"taken": {"lean": 18, "head": 6, "r": [13, 5], "a": 176, "l": [9, 9]},
		"thrown": {"lean": 4, "head": -10, "r": [11, 16], "a": 164, "l": [7, 18]}},
	"diag_down": {
		"guard": {"lean": 40, "head": 26, "r": [17, -4], "a": 44, "l": [14, -6]},
		"taken": {"lean": 34, "head": 30, "r": [12, -4], "a": 50, "l": [9, -6]},
		"thrown": {"lean": 52, "head": 22, "r": [17, -10], "a": 34, "l": [14, -11]}},
	"down": {
		"guard": {"lean": 52, "head": 28, "r": [-7, -18], "a": 6, "l": [0, -19]},
		"taken": {"lean": 46, "head": 32, "r": [-7, -13], "a": 2, "l": [0, -14]},
		"thrown": {"lean": 56, "head": 26, "r": [-6, -20], "a": 8, "l": [1, -20]}},
}
const LEGS: Dictionary = {"fa": [15, 13], "ba": [-5, 19]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_ground() + _air() + _other_ways())


## Both feet on the ground round [param x], shoved there by the blow.
static func _shoved(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "f": [x + 13, 0], "b": [x - 21, 0]}, more)


## Guard up, held for a moment, [param blow], and back into the stance at [param x].
static func _block(id: String, notes: String, guard: Dictionary, blow: Array, x: float, effects: Array = [], back: int = 9) -> Dictionary:
	return Red.seq(id, notes, [[RAISE, Kit.mix(Kit.mix(WALL, FEET), guard), "snap", "guard"], [HELD, {}]] + blow,
		{"start": Red.IDLE, "home": Red.IDLE, "back": back, "end_x": x, "effects": effects, "fire": LICK, "trail": false})


static func _ground() -> Array[Dictionary]:
	var at: int = RAISE + HELD
	return [
		_block("block_side_02_twardy", "Hard: the shoulder behind the blade, driven back low on both feet, then he shoves the blow away with his whole body.", {}, [
			[2, _shoved(-9, {"h": 15, "lean": 24, "bow": -6, "head": 24, "r": [8, -11], "a": 94, "l": [8, -7], "ring": 2.5}), "hit"], [7, _shoved(-19, {"h": 15, "lean": 36}), "out"],
			[3, {"x": -8, "h": 21, "lean": 42, "bow": -3, "r": [17, -10], "a": 74, "l": [17, -6]}, "snap"], [3, {}]], -12),
		_block("block_side_03_zwis", "Hanging: the hand high, the point down ahead of him, the blow slides off the blade past him.", {"h": 20, "lean": 14, "r": [10, 13], "a": -68, "l": [-9, -10]}, [
			[2, {"x": -4, "h": 17, "lean": 22, "bow": -6, "r": [7, 9], "a": -82, "ring": 3.0}, "hit"], [5, {"x": -7, "h": 17, "yaw": -35, "a": -112, "r": [2, 9]}, "out"], [3, {"h": 21, "yaw": 0, "r": [-8, 2], "a": -190}, "in"]], -3, [Red.slash(at + 2, 8, 3, 0.8)]),
		_block("block_side_04_jedna_reka", "One hand: he holds it out in one hand as if it weighed nothing, the other arm hangs, he hardly gives.", {"h": 25, "lean": 2, "bow": -3, "head": 20, "r": [16, -4], "a": 98, "l": [-3, -18], "f": [10, 0], "b": [-10, 0]}, [
			[2, {"x": -2, "h": 23, "lean": 4, "bow": -4, "r": [11, -5], "a": 108, "l": [-6, -17], "ring": 3.0}, "hit"], [6, {"x": -4, "h": 24, "r": [13, -4], "a": 100, "l": [-2, -18]}, "out"], [4, {}]], 0.0),
		_block("block_side_05_wbity", "Stuck: the blade goes into the ground like a wall, he leans on it with his shoulder, it does not move.", {"x": 1, "h": 15, "lean": 34, "bow": -6, "head": 20, "R": [16, 34], "a": 270, "L": [14, 36]}, [
			[2, {"x": -2, "h": 14, "lean": 30, "R": [17, 34], "L": [15, 36], "a": 274, "ring": 2.0}, "hit"], [6, {"x": 0, "h": 15, "lean": 38, "a": 270}, "out"], [3, {}],
			[4, {"x": -1, "h": 22, "lean": 16, "r": [8, 2], "l": [8, 3], "a": 182}, "in"]], 0.0, [Red.burst(RAISE - 1, 0.45, 3, [17, 2])]),
		_block("block_side_06_ogien", "Fire: the blade takes the blow and goes off in the other one's face.", {}, [
			[2, _shoved(-5, {"h": 15, "lean": 26, "bow": -6, "head": 26, "r": [8, -11], "a": 94, "l": [8, -7], "ring": 2.5}), "hit"], [3, _shoved(-9, {"h": 14, "lean": 34}), "out"],
			[2, {"x": -2, "h": 18, "lean": 46, "bow": -4, "r": [16, -10], "a": 66, "l": [16, -6]}, "snap"], [5, {}]], -8, [Red.burst(at + 4, 1.1, 5, [30, 28])]),
		_block("block_side_07_plaz", "Flat: the blade lies across his forearm at face height, elbows high, he sinks under the blow and pushes it up.", {"h": 19, "lean": 18, "bow": -5, "r": [14, 1], "a": 142, "l": [15, 6]}, [
			[2, _shoved(-6, {"h": 13, "lean": 26, "bow": -6, "head": 24, "r": [9, 0], "a": 150, "l": [11, 6], "ring": 2.5}), "hit"], [6, _shoved(-12, {"h": 12.5, "lean": 30}), "out"], [3, {"x": -7, "h": 23, "lean": 14, "bow": -3, "r": [13, 11], "a": 132, "l": [14, 15]}, "snap"], [2, {}]], -8),
		_block("block_side_08_obrot", "Turn: the blow spins him, he goes with it once round and stands there again.", {}, [
			[2, {"x": -4, "h": 17, "lean": 20, "yaw": -50, "r": [4, -8], "a": 110, "l": [6, -10]}, "hit"], [4, {"x": -14, "h": 18, "lean": 26, "yaw": -210, "r": [-17, -3], "a": 184, "l": Red.FREE_HAND, "f": [-24, 0], "ba": [8, 13]}, "lin"], [3, {"x": -22, "h": 17, "yaw": -345, "f": [-9, 0], "b": [-40, 0]}, "lin"], [3, {"x": -24, "yaw": -360, "lean": 32}, "out"]], -24, [Red.slash(at + 2, 9, 3, 1.05)]),
	]


static func _in_air(id: String, notes: String, guard: Dictionary, blow: Array, x: float, effects: Array = []) -> Dictionary:
	var h: float = Red.AIR["h"]
	return Red.seq(id, notes, [[RAISE, Kit.mix(Kit.mix(Kit.mix(WALL, LEGS), {"h": h}), guard), "snap", "guard"], [HELD, {}]] + blow,
		{"start": Red.AIR, "back": 7, "end_x": x, "effects": effects, "fire": LICK, "trail": false})


static func _air() -> Array[Dictionary]:
	var h: float = Red.AIR["h"]
	var at: int = RAISE + HELD
	return [
		_in_air("block_air_side_02_twardy", "Hard: small behind the blade, shoved back through the air, then he throws the blow off him.", {}, [
			[2, {"x": -9, "h": h + 2, "lean": 26, "bow": -6, "head": 24, "r": [8, -11], "a": 94, "l": [8, -7], "fa": [17, 8], "ba": [8, 13], "ring": 2.5}, "hit"], [6, {"x": -22, "h": h}, "out"],
			[3, {"x": -20, "lean": 42, "bow": -3, "r": [17, -10], "a": 74, "l": [17, -6], "fa": [6, 21], "ba": [-15, 18]}, "snap"], [2, {}]], -20),
		_in_air("block_air_side_03_zwis", "Hanging: the hand high, the point down, the blow slides off under him.", {"lean": 14, "r": [10, 13], "a": -68, "l": [-9, -10]}, [
			[2, {"x": -4, "lean": 22, "bow": -6, "r": [7, 9], "a": -82, "fa": [17, 9], "ba": [9, 13], "ring": 3.0}, "hit"], [5, {"x": -10, "yaw": -35, "a": -112, "r": [2, 9]}, "out"], [3, {"yaw": 0, "r": [-8, 2], "a": -190}, "in"]], -10, [Red.slash(at + 2, 8, 3, 0.8)]),
		_in_air("block_air_side_04_jedna_reka", "One hand: the sword held out in one hand, the other arm and the legs hang loose.", {"lean": 4, "bow": -3, "head": 20, "r": [16, -4], "a": 98, "l": [-3, -18], "fa": [7, 24], "ba": [-6, 25]}, [
			[2, {"x": -4, "lean": 8, "bow": -4, "r": [11, -5], "a": 108, "l": [-7, -16], "fa": [12, 21], "ba": [1, 25], "ring": 3.0}, "hit"], [6, {"x": -11, "r": [13, -4], "a": 100, "l": [-2, -18]}, "out"], [3, {}]], -12),
		_in_air("block_air_side_05_ogien", "Fire: the blade takes the blow and goes off, the blast throws him back.", {}, [
			[2, {"x": -4, "lean": 28, "bow": -6, "head": 26, "r": [8, -11], "a": 94, "l": [8, -7], "fa": [17, 9], "ba": [8, 13], "ring": 2.5}, "hit"],
			[2, {"x": -2, "lean": 44, "bow": -4, "r": [16, -10], "a": 66, "l": [16, -6]}, "snap"], [6, {"x": -26, "h": h + 3, "lean": 34, "bow": -5, "fa": [20, 8], "ba": [12, 13]}, "out"]], -28, [Red.burst(at + 4, 1.1, 5, [32, h + 10])]),
		_in_air("block_air_side_06_obrot", "Turn: the blow spins him, once round with it and he has the sword back.", {}, [
			[2, {"x": -4, "lean": 20, "yaw": -50, "r": [4, -8], "a": 110, "l": [6, -10]}, "hit"], [4, {"x": -14, "yaw": -210, "r": [-17, -3], "a": 184, "l": Red.FREE_HAND, "fa": [10, 17], "ba": [-9, 18]}, "lin"], [3, {"x": -22, "yaw": -360}, "lin"]], -24, [Red.slash(at + 2, 8, 3, 1.05)]),
		_in_air("block_air_side_07_skulony", "Shell: knees and all behind the flat of the blade, the blow rolls him back.", {"lean": 40, "bow": -6, "head": 18, "r": [17, -8], "a": 92, "l": [16, -4], "fa": [14, 6], "ba": [10, 9]}, [
			[2, {"x": -8, "h": h + 1, "lean": 30, "r": [12, -8], "a": 98, "l": [12, -4], "ring": 2.5}, "hit"], [7, {"x": -28, "h": h + 3, "lean": 24}, "out"]], -30),
	]


## The picked block against blows from the other directions.
static func _other_ways() -> Array[Dictionary]:
	var h: float = Red.AIR["h"]
	var out: Array[Dictionary] = []
	for way: String in ["diag", "up"]:
		var on: Dictionary = WAYS[way]
		# A blow from above drives him into the ground more than back.
		var push: float = 0.6 if way == "diag" else 0.2
		out.append(_block("block_%s_02_twardy" % way, "Hard, the blow from %s: the blade across it, he goes down under it on both feet and throws it off with his whole body." % ("up ahead" if way == "diag" else "above"), Kit.mix({"h": 20}, on["guard"]), [
			[2, _shoved(-9 * push, Kit.mix({"h": 14, "bow": -6, "ring": 2.5}, on["taken"])), "hit"], [7, _shoved(-19 * push, Kit.mix({"h": 12.5}, on["taken"])), "out"],
			[3, Kit.mix({"x": -8 * push, "h": 24, "bow": -3}, on["thrown"]), "snap"], [3, {}]], -12 * push))
	for way: String in ["diag", "up", "diag_down", "down"]:
		var on: Dictionary = WAYS[way]
		var from := Vector2.from_angle(deg_to_rad({"diag": 45.0, "up": 90.0, "diag_down": -45.0, "down": -90.0}[way]))
		var tucked: Dictionary = {"fa": [16, 8], "ba": [8, 12]} if from.y > 0.0 else {"fa": [10, 7], "ba": [-15, 7]}
		var open: Dictionary = {"fa": [8, 21], "ba": [-13, 19]} if from.y > 0.0 else {"fa": [14, 10], "ba": [-19, 8]}
		out.append(_in_air("block_air_%s_02_twardy" % {"diag": "diag_up"}.get(way, way), "Hard, the blow from %s: small behind the blade, thrown the other way through the air, then he throws it off." % {"diag": "up ahead", "up": "above", "diag_down": "below ahead", "down": "below"}[way], Kit.mix(on["guard"], tucked), [
			[2, Kit.mix(Kit.mix({"x": -9 * from.x, "h": h - 5 * from.y, "bow": -6, "ring": 2.5}, on["taken"]), tucked), "hit"], [6, {"x": -22 * from.x, "h": h - 13 * from.y}, "out"],
			[3, Kit.mix(Kit.mix({"x": -20 * from.x, "h": h - 8 * from.y, "bow": -3}, on["thrown"]), open), "snap"], [2, {}]], -20 * from.x))
	return out
