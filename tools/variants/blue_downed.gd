extends RefCounted
## Blue thrown at a wall behind him, and knocked out (#231, picked by Dawid 2026-12-22), both sides. The blow comes
## from the right; the back is never hollow. The wall's face stands at [constant WALL] (saved in the clip as wall_x). A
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
		Kit.seq("wall_bounce_02_kolano", "Knee: off the wall straight down onto one knee, held up by the spear.", [
			[4, Kit.mix(FLY, {"x": BACK + 9, "lean": 22, "bow": -3}), "lin"], [1, FLAT, "lin", "impact"], [3, {"head": 16}, "out"],
			[6, {"x": BACK + 18, "h": 24, "lean": 22, "bow": -4, "head": 16, "fa": [13, 21], "ba": [-12, 20], "r": [12, 6], "a": -80, "grip": true, "g": -11}, "in"],
			[2, Kit.mix(_feet(BACK + 20, 13, 17), {"h": 17.5, "lean": 20, "bow": -4, "head": 24, "r": [9, 12], "a": -86, "ring": 2.0}), "out", "land"], [12, {"h": 17, "head": 27}],
			[5, {"h": 26, "lean": 10, "head": 6, "r": [6, 5], "a": -55}, "in"], [7, Kit.guard(BACK + 22), "out"]], opts),
	]


static func _knockouts() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "end_hold": 30}
	return [
		Kit.seq("knockout_03_na_plecy", "On his back: the blow lifts him off his feet, the spear flies out of his hand, he hits the ground and bounces once.", [
			[2, Kit.mix(Broken.OPEN, {"x": -9, "h": 33, "fa": [18, 22], "ba": [10, 26], "r": [6, 14], "a": 100}), "hit"],
			[2, {"x": -20, "h": 38, "lean": -34, "W": [6, 66], "stuck": 130}, "lin"],
			[7, {"x": -48, "h": 14, "lean": -76, "head": 0, "fa": [26, -8], "ba": [20, -14], "l": [4, 16], "r": [0, 17], "W": [24, 60], "stuck": 250}, "in"],
			[1, Broken._lie(-51), "lin", "land"], [4, Broken._lie(-57, {"h": 9, "lean": -78, "bow": -3, "head": -30, "fa": [31, 5], "ba": [30, 5], "W": [30, 30], "stuck": 330}), "out"], [4, Broken._lie(-62, {"W": [33, 1.5], "stuck": 360}), "in"], [30, {}]], opts),
	]
