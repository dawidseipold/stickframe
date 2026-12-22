extends RefCounted
## Blue thrown at a wall behind him, and knocked out (#231), four ways each, both sides. The blow comes from the
## right; the back is never hollow. The wall's face stands at [constant WALL] (saved in the clip as wall_x). A
## knockout ends on the ground and stays there. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Broken := preload("res://tools/variants/blue_broken.gd")

const WALL: float = -62.0
## Hips from the wall when his back is flat on it.
const BACK: float = WALL + 5.0
## Folded over the blow, on his way to the wall.
const FLY: Dictionary = {"h": 66, "lean": 46, "bow": -6, "head": 20, "fa": [23, 9], "ba": [17, 15], "r": [14, -2], "a": -4}
## Flat on the wall, everything thrown open.
const FLAT: Dictionary = {"x": BACK, "h": 64, "lean": 0, "bow": 0, "head": 10, "fa": [9, 28], "ba": [-1, 31], "r": [15, 11], "a": 58, "l": [13, 14]}
## Face down, the head towards the opponent.
const PRONE: Dictionary = {"h": 4, "lean": 86, "bow": 0, "head": 4, "fa": [-31, 2], "ba": [-29, 2], "l": [20, -4]}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _bounces():
		spec["wall_x"] = WALL
		out.append(spec)
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -WALL
		out.append(left)
	for spec: Dictionary in _knockouts():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


static func _bounces() -> Array[Dictionary]:
	var opts: Dictionary = {"start": FLY, "back": false}
	return [
		Kit.seq("wall_bounce_01_plecami", "Back: flat onto the wall, everything flies open, he drops off it onto his feet, deep, and stands up.", [
			[4, Kit.mix(FLY, {"x": BACK + 9, "lean": 22, "bow": -3}), "lin"], [1, FLAT, "lin", "impact"], [5, {"h": 63, "head": 18, "ring": 3.0}, "out"],
			[6, {"x": BACK + 12, "h": 28, "lean": 26, "bow": -5, "head": 14, "fa": [8, 26], "ba": [-6, 26], "r": [6, -8], "a": 14}, "in"],
			[3, Kit.mix(_feet(BACK + 16, 11, 14), {"h": 16, "lean": 34, "bow": -5, "head": 18, "grip": true}), "out", "land"], [6, {}], [8, Kit.guard(BACK + 18), "io"]], opts),
		Kit.seq("wall_bounce_02_kolano", "Knee: off the wall straight down onto one knee, held up by the spear.", [
			[4, Kit.mix(FLY, {"x": BACK + 9, "lean": 22, "bow": -3}), "lin"], [1, FLAT, "lin", "impact"], [3, {"head": 16}, "out"],
			[6, {"x": BACK + 18, "h": 24, "lean": 22, "bow": -4, "head": 16, "fa": [13, 21], "ba": [-12, 20], "r": [12, 6], "a": -80, "grip": true, "g": -11}, "in"],
			[2, Kit.mix(_feet(BACK + 20, 13, 17), {"h": 17.5, "lean": 20, "bow": -4, "head": 24, "r": [9, 12], "a": -86, "ring": 2.0}), "out", "land"], [12, {"h": 17, "head": 27}],
			[5, {"h": 26, "lean": 10, "head": 6, "r": [6, 5], "a": -55}, "in"], [7, Kit.guard(BACK + 22), "out"]], opts),
		Kit.seq("wall_bounce_03_przewrot", "Roll: the wall throws him back, he lands on his shoulder, rolls over and is on his feet.", [
			[4, Kit.mix(FLY, {"x": BACK + 9, "lean": 22, "bow": -3}), "lin"], [1, FLAT, "lin", "impact"], [2, {}],
			[6, {"x": BACK + 34, "h": 31, "lean": 40, "bow": -7, "head": 30, "flip": 80, "fa": [14, 14], "ba": [8, 17], "r": [8, -8], "a": 90, "grip": true}, "in"],
			[6, {"x": BACK + 62, "h": 17, "flip": 290, "lean": 36, "a": 296, "fa": [15, 10], "ba": [8, 13]}, "lin", "land"],
			[3, Kit.mix(_feet(BACK + 74, 12, 12), {"h": 16, "flip": 360, "lean": 30, "bow": -5, "head": 4, "r": [-5, -8], "a": 368}), "out"], [2, {}], [6, Kit.guard(BACK + 76, {"flip": 360, "a": 370}), "out"]], opts),
		Kit.seq("wall_bounce_04_nogami", "Feet: he turns in the air, takes the wall with both feet, and shoots back off it into a low guard.", [
			[4, {"x": BACK + 18, "h": 68, "lean": 36, "bow": -6, "flip": 40, "fa": [14, 12], "ba": [8, 16], "r": [6, -8], "a": 50, "grip": true}, "lin"],
			[3, {"x": BACK + 9, "h": 62, "lean": 14, "bow": -5, "head": 0, "flip": 78, "fa": [6, 14], "ba": [-4, 15], "r": [-4, -8], "a": 84}, "lin", "impact"], [3, {"x": BACK + 7, "h": 61}, "out"],
			[2, {"x": BACK + 28, "h": 58, "lean": 6, "bow": -1, "head": -14, "flip": 78, "fa": [3, 32], "ba": [-4, 32], "r": [3, 14], "a": 82}, "snap", "takeoff"],
			[6, {"x": BACK + 86, "h": 26, "flip": 0, "lean": 32, "bow": -4, "head": 0, "r": [2, -6], "a": 6, "fa": [14, 21], "ba": [-14, 20]}, "in"],
			[3, Kit.mix(_feet(BACK + 98, 15, 16), {"h": 17.5, "lean": 34, "bow": -5, "r": [-4, -8], "a": 4}), "out", "land"], [2, {}], [6, Kit.guard(BACK + 100), "out"]], opts),
	]


static func _knockouts() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "end_hold": 30}
	return [
		Kit.seq("knockout_01_na_wloczni", "On the spear: he drives it into the ground, sinks onto his knee and stays there, hanging on the shaft; the head drops.", [
			[2, {"x": -5, "h": 28, "lean": 22, "bow": -4, "head": -24, "r": [4, 0], "a": 30, "b": [-20, 0]}, "hit"],
			[5, Kit.mix(_feet(-10, 12, 14), {"h": 25, "lean": 12, "bow": -4, "head": 10, "r": [12, 10], "a": -78, "g": -11}), "in"], [8, {"h": 24.5, "ring": 2.5}, "out"],
			[14, {"x": -9, "h": 17.5, "lean": 14, "bow": -5, "head": 20, "f": [5, 0], "b": [-25, 0], "r": [11, 14], "a": -86}, "in", "land"],
			[8, {"h": 17, "ring": 1.0}, "out"], [10, {"lean": 20, "head": 40, "l": [2, -20]}, "in"], [20, {"head": 42}]], opts),
		Kit.seq("knockout_02_twarza", "Face down: the spear falls out of his hand, both knees go, and he falls straight onto his face.", [
			[2, {"x": -4, "h": 28.5, "lean": 24, "bow": -5, "head": -22, "r": [6, -8], "a": 0, "l": [0, -18]}, "hit"],
			[8, {"h": 29, "lean": 8, "bow": -3, "head": 26, "r": [3, -20], "a": -8}, "io"],
			[2, {"W": [4, 22], "stuck": -10}, "lin"], [6, {"W": [6, 1.5], "stuck": 0, "h": 20, "lean": 12, "fa": [-3, 19], "ba": [-12, 18], "r": [1, -21]}, "in"],
			[3, {"x": -3, "h": 16.5, "fa": [-15, 15.5], "ba": [-17, 15.5], "head": 32}, "out"], [8, {"lean": 16}],
			[8, Kit.mix(PRONE, {"x": 2, "r": [21, -3.5]}), "in", "land"], [24, {}]], opts),
		Kit.seq("knockout_03_na_plecy", "On his back: the blow lifts him off his feet, the spear flies out of his hand, he hits the ground and bounces once.", [
			[2, Kit.mix(Broken.OPEN, {"x": -9, "h": 33, "fa": [18, 22], "ba": [10, 26], "r": [6, 14], "a": 100}), "hit"],
			[2, {"x": -20, "h": 38, "lean": -34, "W": [6, 66], "stuck": 130}, "lin"],
			[7, {"x": -48, "h": 14, "lean": -76, "head": 0, "fa": [26, -8], "ba": [20, -14], "l": [4, 16], "r": [0, 17], "W": [24, 60], "stuck": 250}, "in"],
			[1, _lie(-51), "lin", "land"], [4, _lie(-57, {"h": 11, "lean": -70, "bow": -4, "head": 12, "W": [30, 30], "stuck": 330}), "out"], [4, _lie(-62, {"W": [33, 1.5], "stuck": 360}), "in"], [30, {"head": 9}]], opts),
		Kit.seq("knockout_04_obrot", "Spin: the blow turns him once round himself, he stands for a breath, and falls over like a tree.", [
			[2, {"x": -4, "h": 29, "lean": -6, "bow": -1, "head": -26, "yaw": -60, "r": [6, 4], "a": 40, "l": [-8, 4]}, "hit"],
			[8, Kit.mix(_feet(-12, 7, 7), {"h": 30, "lean": 4, "bow": -2, "head": 12, "yaw": -360, "r": [6, -16], "a": -12, "l": [1, -20]}), "out"], [9, {"h": 30.5, "lean": 1, "head": 24}],
			[3, {"x": -14, "lean": -8, "fa": [5, 31], "ba": [-1, 31], "W": [0, 24], "stuck": -10}, "in"],
			[8, _lie(-36, {"yaw": -360, "W": [4, 1.5], "stuck": 0}), "in", "land"], [2, {"h": 8, "lean": -76, "head": 14}, "out"], [3, {"h": 5, "lean": -84, "head": 5}, "in"], [24, {"head": 9}]], opts),
	]


## Flat on his back with the hips at [param x], the arms anyhow.
static func _lie(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "h": 5, "lean": -84, "bow": 0, "head": 5, "fa": [32, 3], "ba": [30.5, 1], "r": [-21, -5], "l": [20, -5]}, more)
