extends RefCounted
## Red's dashes on the ground and in the air (#43): far and fast, never ending in an attack or a turn
## (docs/animation/patterns/dash.md). No. 1 of the ground pool is the v44 clip (dash), the new ones start at 2; v44 had
## no dash in the air. On the ground out of the stance and braking back into it, in the air at one height, the game moves
## him. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

## The flames on the blade while he only moves.
const LICK: float = 0.55
const REACH: float = 150.0
const AIR_REACH: float = 122.0
## The brake: how far ahead of the hips the front foot digs in, how far behind them the other one drags.
const DIG: float = 19.0
const DRAG: float = 17.0
## The dip before the push, the sword already off the shoulder.
const DIP: Dictionary = {"x": 3, "h": 15, "lean": 54, "bow": -4, "head": 20, "r": [-15, -7], "a": 196, "l": [-9, -13], "f": [16, 0], "b": [-13, 0]}
## Off the straight back leg.
const PUSH: Dictionary = {"x": 26, "h": 20, "lean": 66, "bow": -3, "head": 14, "r": [-17, -5], "a": 188, "l": [-15, -4], "fa": [18, 7], "b": [-1, 0.6]}
## Flat over the ground, both arms behind him.
const FLAT: Dictionary = {"h": 20, "lean": 80, "bow": -2, "head": 10, "r": [-18, -2], "a": 181, "l": [-18, 2], "fa": [25, 9], "ba": [-26, 5]}
## Gathered small for a turn over the head.
const BALL: Dictionary = {"lean": 40, "bow": -5.5, "head": 26, "r": [3, 8], "a": 140, "l": [4, 6], "fa": [13, 8], "ba": [9, 11]}
## In the air: gathered before it, and slowed down after it.
const GATHER: Dictionary = {"x": -5, "lean": 36, "bow": -5, "head": 20, "r": [-14, -6], "a": 192, "l": [-10, -8], "fa": [11, 10], "ba": [3, 13]}
const SLOWED: Dictionary = {"lean": 4, "bow": -3, "head": 24, "r": [-15, 0], "l": [12, 0], "fa": [16, 16], "ba": [3, 22]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_ground() + _air())


## Digs the front foot in, slides to [param x] with the sword coming after him, and stands. [param dig]: what is
## different while he brakes.
static func _dash(id: String, notes: String, phases: Array, effects: Array = [], x: float = REACH, dig: Dictionary = {}) -> Dictionary:
	var round: Dictionary = _round(phases, 190.0)
	var brake: Dictionary = Kit.mix(Kit.mix({"x": x - 20, "h": 17, "lean": 18, "bow": -4, "head": 26, "r": [-16, -7], "l": [11, -4], "f": [x - 20 + DIG, 0], "b": [x - 20 - DRAG, 0]}, round), dig)
	return Red.seq(id, notes, phases + [[3, brake, "out", "brake"], [6, {"x": x - 3, "h": 19, "lean": 12, "a": round["a"] - 8.0, "f": [x - 3 + DIG, 0], "b": [x - 3 - DRAG, 0]}, "out"]],
		{"start": Red.IDLE, "home": Red.IDLE, "back": 8, "end_x": x, "effects": effects, "fire": LICK, "trail": false})


## Where [param phases] leave him turned, and the sword at [param a] by the shortest way.
static func _round(phases: Array, a: float) -> Dictionary:
	var out: Dictionary = {"yaw": Red.last(phases, "yaw", 0.0), "flip": Red.last(phases, "flip", 0.0), "roll": Red.last(phases, "roll", 0.0)}
	out["a"] = Red.near(a + out["flip"], Red.last(phases, "a", a))
	return out


static func _ground() -> Array[Dictionary]:
	return [
		_dash("dash_02_nisko", "Low: like a thrown stone, flat over the ground, the ground goes off under the push.", [
			[3, DIP, "out"], [2, PUSH, "snap", "takeoff"], [3, Kit.mix(FLAT, {"x": 76, "h": 17}), "lin"], [3, {"x": 116, "fa": [21, 12]}, "lin"]],
			[Red.burst(4, 0.55, 3, [-6, 4])]),
		_dash("dash_03_obrot", "Turn: once flat round himself on the way, the sword draws a ring about him.", [
			[3, DIP, "out"], [2, Kit.mix(PUSH, {"yaw": 40}), "snap", "takeoff"],
			[3, {"x": 72, "h": 22, "lean": 44, "bow": -4, "yaw": 200, "r": [-19, 0], "a": 183, "l": Red.FREE_HAND, "fa": [16, 14], "ba": [-16, 13]}, "lin"], [3, {"x": 112, "yaw": 345}, "lin"], [1, {"x": 121, "yaw": 360}, "lin"]],
			[Red.slash(4, 9, 3, 1.2)]),
		_dash("dash_04_salto", "Wheel: low over his own head, he and the sword one burning wheel.", [
			[3, DIP, "out"], [2, Kit.mix(PUSH, {"h": 24, "r": [-10, 4], "a": 170}), "snap", "takeoff"], [3, Kit.mix(BALL, {"x": 66, "h": 36, "flip": 130}), "lin"], [4, {"x": 108, "h": 30, "flip": 335}, "lin"], [1, {"x": 118, "h": 23, "flip": 360}, "lin"]],
			[Red.slash(4, 11, 6, 1.05)]),
		_dash("dash_05_slizg", "Slide: down on the hip, one leg out ahead, the point ploughs a burning furrow, and up off the bent leg.", [
			[3, DIP, "out"], [2, Kit.mix(PUSH, {"h": 16, "lean": 40}), "snap", "takeoff"],
			[3, {"x": 72, "h": 6.5, "lean": -30, "bow": -5, "head": 46, "r": [-13, 4], "a": 186, "l": [8, 3], "fa": [27, 5], "ba": [9, 6]}, "out"], [5, {"x": 118, "h": 6.5}, "lin"], [2, {"x": 128, "h": 14, "lean": 6, "bow": -4, "fa": [22, 12], "ba": [2, 13]}, "in"]],
			[Red.flames(6, 40, 0.75, 2), Red.flames(10, 78, 0.7, 4)], REACH + 6),
		_dash("dash_06_rakieta", "Rocket: the sword behind him goes off and drives him, he only holds on.", [
			[4, Kit.mix(DIP, {"h": 13, "a": 184, "r": [-16, 0], "l": [-14, 2]}), "out"], [3, Kit.mix(FLAT, {"x": 72, "h": 21, "lean": 84, "a": 180, "fa": [-21, 9], "ba": [-26, 4]}), "snap", "takeoff"], [4, {"x": 126, "h": 22}, "lin"], [1, {"x": 136, "h": 20, "lean": 50, "bow": -4, "fa": [19, 12], "ba": [-8, 14]}, "lin"]],
			[Red.burst(4, 0.95, 5, [-20, 15]), {"k": "blaze_lance", "f": 5, "len": 8, "angle": 180, "size": 1.1}], REACH + 18),
		_dash("dash_07_bark", "Shoulder: behind the shoulder like through a door, three hard steps.", [
			[3, Kit.mix(DIP, {"yaw": -20}), "out"], [2, Kit.mix(PUSH, {"lean": 50, "bow": -5, "yaw": 35, "r": [-16, -7], "l": [-8, -14]}), "snap", "takeoff"],
			[3, {"x": 62, "h": 18, "lean": 54, "yaw": 40, "head": 24, "fa": [2, 9], "b": [38, 0.6]}, "lin"], [3, {"x": 100, "f": [79, 0.6], "ba": [20, 9]}, "lin"], [2, {"x": 122, "yaw": 0, "fa": [20, 13], "ba": [-22, 8]}, "lin"]],
			[Red.burst(4, 0.4, 3, [-6, 3]), Red.burst(8, 0.4, 5, [38, 3]), Red.burst(11, 0.4, 2, [79, 3])]),
		_dash("dash_08_sruba", "Screw: flat like an arrow he turns twice about his own length.", [
			[3, DIP, "out"], [2, PUSH, "snap", "takeoff"], [3, {"x": 72, "h": 26, "lean": 84, "bow": -1, "head": 8, "r": [-17, 0], "a": 178, "l": [-17, 2], "roll": 300, "fa": [-22, 9], "ba": [-26, 5]}, "lin"], [4, {"x": 122, "h": 25, "roll": 720}, "lin"], [1, {"x": 131, "h": 21, "lean": 50, "bow": -4, "fa": [19, 12], "ba": [-8, 14]}, "lin"]],
			[Red.burst(4, 0.5, 4, [-6, 4]), Red.slash(5, 9, 5, 0.9)], REACH + 8),
		_dash("dash_09_kosa", "Drag: the blade lies on the ground behind him and leaves a burning line all the way.", [
			[3, Kit.mix(DIP, {"a": 200}), "out"], [2, Kit.mix(PUSH, {"h": 18, "r": [-17, -9], "a": 192}), "snap", "takeoff"], [3, Kit.mix(FLAT, {"x": 74, "h": 16.5, "lean": 72, "bow": -4, "r": [-17, -11], "a": 192, "l": [16, -6]}), "lin"], [3, {"x": 114, "fa": [18, 11], "ba": [-22, 9]}, "lin"]],
			[Red.flames(5, 10, 0.7, 2), Red.flames(7, 48, 0.7, 3), Red.flames(9, 86, 0.7, 5)]),
		_dash("dash_10_smuga", "Streak: a dip, a flash, and he brakes over there; a line of fire hangs between.", [
			[4, Kit.mix(DIP, {"h": 13, "lean": 62}), "out"], [3, Kit.mix(FLAT, {"x": 140, "h": 20}), "snap", "takeoff"]],
			[Red.burst(4, 0.75, 4, [0, 12]), {"k": "blaze_lance", "f": 5, "len": 7, "angle": 0, "size": 1.5, "spot": [14, 20]}], REACH + 24),
	]


## Gathers, [param phases], slows down hanging at [param x].
static func _through(id: String, notes: String, phases: Array, effects: Array = [], x: float = AIR_REACH) -> Dictionary:
	var h: float = Red.AIR["h"]
	return Red.seq(id, notes, phases + [[5, Kit.mix(Kit.mix(SLOWED, _round(phases, 166.0)), {"x": x - 5, "h": h}), "out", "brake"]],
		{"start": Red.AIR, "back": 6, "end_x": x, "effects": effects, "fire": LICK, "trail": false})


static func _air() -> Array[Dictionary]:
	var h: float = Red.AIR["h"]
	var arrow: Dictionary = Kit.mix(FLAT, {"h": h, "fa": [22, 11], "ba": [-26, 6]})
	return [
		_through("air_dash_01_strzala", "Arrow: gathered small, then long and flat.", [
			[3, GATHER, "out"], [3, Kit.mix(arrow, {"x": 48}), "snap"], [4, {"x": 98, "fa": [18, 14]}, "lin"]], [Red.burst(3, 0.55, 3, [-22, h - 12])]),
		_through("air_dash_02_obrot", "Turn: once flat round himself, the sword draws a ring.", [
			[3, GATHER, "out"], [3, {"x": 42, "lean": 34, "bow": -4, "yaw": 150, "r": [-19, 0], "a": 183, "l": Red.FREE_HAND, "fa": [14, 15], "ba": [-14, 14]}, "lin"], [4, {"x": 98, "yaw": 360}, "lin"]], [Red.slash(3, 9, 3, 1.2)]),
		_through("air_dash_03_salto", "Wheel: over his own head, he and the sword one burning wheel.", [
			[3, Kit.mix(GATHER, {"r": [-10, 4], "a": 170}), "out"], [3, Kit.mix(BALL, {"x": 44, "flip": 140}), "lin"], [4, {"x": 98, "flip": 360}, "lin"]], [Red.slash(3, 9, 6, 1.1)]),
		_through("air_dash_04_rakieta", "Rocket: the sword behind him goes off and drives him.", [
			[4, Kit.mix(GATHER, {"r": [-16, 0], "a": 184, "l": [-14, 2]}), "out"], [3, Kit.mix(arrow, {"x": 60, "lean": 86, "a": 180, "fa": [-21, 9], "ba": [-26, 4]}), "snap"], [4, {"x": 116}, "lin"]],
			[Red.burst(4, 0.9, 5, [-34, h + 4]), {"k": "blaze_lance", "f": 5, "len": 8, "angle": 180, "size": 1.1}], AIR_REACH + 18),
		_through("air_dash_05_sruba", "Screw: straight like an arrow, twice about his own length.", [
			[3, GATHER, "out"], [3, {"x": 48, "lean": 84, "bow": -1, "head": 8, "r": [-17, 0], "a": 178, "l": [-17, 2], "roll": 300, "fa": [-22, 9], "ba": [-26, 5]}, "lin"], [4, {"x": 102, "roll": 720}, "lin"]], [Red.burst(3, 0.5, 4, [-22, h - 12]), Red.slash(4, 9, 5, 0.9)]),
		_through("air_dash_06_wybicie", "Kick: the air goes off under his soles, he shoots off it with both legs straight.", [
			[4, Kit.mix(GATHER, {"lean": 52, "fa": [-4, 12], "ba": [-8, 11]}), "out"], [2, Kit.mix(arrow, {"x": 34, "lean": 82, "l": [17, 3], "fa": [-26, 10], "ba": [-27, 6]}), "snap"], [5, {"x": 104, "ba": [-20, 2], "fa": [8, 12]}, "lin"]], [Red.burst(4, 1.0, 2, [-20, h - 10])], AIR_REACH + 6),
		_through("air_dash_07_kolano", "Knee: the knee goes in ahead of him, the sword trails over the shoulder.", [
			[3, GATHER, "out"], [3, {"x": 46, "lean": 34, "bow": -5, "head": 24, "r": [-14, 2], "a": 170, "l": [-14, -4], "fa": [17, 3], "ba": [-20, 18]}, "snap"], [4, {"x": 98, "lean": 28}, "lin"]], [Red.burst(3, 0.5, 5, [-14, h - 18])]),
		_through("air_dash_08_smuga", "Streak: a flash, and he is over there; a line of fire hangs between.", [
			[3, GATHER, "out"], [3, Kit.mix(arrow, {"x": 122}), "snap"]], [Red.burst(3, 0.7, 4, [0, h]), {"k": "blaze_lance", "f": 4, "len": 7, "angle": 0, "size": 1.5, "spot": [14, h]}], AIR_REACH + 20),
	]
