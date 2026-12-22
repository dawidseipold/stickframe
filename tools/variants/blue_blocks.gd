extends RefCounted
## Blue's block, fast (#231): four ways, each in every direction of the game: on the ground ahead, diagonally up
## and up, in the air also diagonally down and down (the game turns him round for the directions behind him).
## The shaft stands across the blow; the whole body takes it, the back stays rounded. Both sides
## ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")

## Where the blow comes from (degrees, 0 = ahead, 90 = above).
const GROUND_WAYS: Dictionary = {"side": 0.0, "diag": 45.0, "up": 90.0}
const AIR_WAYS: Dictionary = {"side": 0.0, "diag_up": 45.0, "up": 90.0, "diag_down": -45.0, "down": -90.0}
## Between the hands on the shaft.
const HANDS: float = 16.0
## How far a hard blow pushes him on the ground and in the air.
const SLIDE: float = 15.0
const FLOAT: float = 13.0
## Turned towards the viewer a spinning spear looks shorter and clears the ground.
const SPIN_TILT: float = 42.0
const AIR_H: float = 84.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for way: String in GROUND_WAYS:
		out.append_array(_blocks("block_%s" % way, GROUND_WAYS[way], false))
	for way: String in AIR_WAYS:
		out.append_array(_blocks("block_air_%s" % way, AIR_WAYS[way], true))
	for spec: Dictionary in out.duplicate():
		out.append(Kit.to_left(spec))
	return out


## The shaft across a blow from [param way], both hands on it, [param far] from the chest.
static func _across(way: float, far: float) -> Dictionary:
	var from := Vector2.from_angle(deg_to_rad(way))
	# Below him the knees are in the way: the hands go a little ahead.
	var at: Vector2 = from * far - from.rotated(PI * 0.5) * HANDS * 0.45 + Vector2(maxf(0.0, -from.y) * 8.0, 0.0)
	return {"r": [at.x, at.y], "a": way + 90.0, "g": HANDS, "grip": true}


## The body at [param x], [param h]: the feet [param front] ahead and [param back] behind on the ground, in the air
## the legs [param legs] = [front ahead, down, back ahead, down].
static func _body(air: bool, x: float, h: float, front: float, back: float, legs: Array, more: Dictionary) -> Dictionary:
	var pose: Dictionary = {"x": x, "h": AIR_H + h - 27.0 if air else h}
	if air:
		pose.merge({"fa": [legs[0], legs[1]], "ba": [legs[2], legs[3]]})
	else:
		pose.merge({"f": [x + front, 0], "b": [x - back, 0]})
	return Kit.mix(pose, more)


static func _blocks(id: String, way: float, air: bool) -> Array[Dictionary]:
	var from := Vector2.from_angle(deg_to_rad(way))
	var into: float = 13.0 * from.x + (14.0 if way < 0.0 else 6.0 * from.y)
	var look: float = -16.0 * from.y
	var far: float = 14.0 + 5.0 * maxf(from.y, 0.0) + 5.0 * maxf(-from.y, 0.0)
	var push: float = -(FLOAT if air else SLIDE) * from.x
	var drop: float = -from.y * (8.0 if air else 5.0)
	var opts: Dictionary = {"back": false}
	if air:
		opts["start"] = Kit.AIR
	var home := func(x: float, h: float, turns: float = 0.0) -> Dictionary:
		if air:
			return Kit.mix(Kit.AIR, {"x": x, "h": AIR_H + h, "a": 10.0 + turns, "tilt": 0})
		return Kit.guard(x, {"a": 10.0 + turns, "tilt": 0})
	var tuck: Array = [14, 14, 3, 20]
	var long: Array = [4, 31, -6, 31]
	var out: Array[Dictionary] = []

	out.append(Kit.seq("%s_01_twardy" % id, "Hard: the shaft across the blow, it drives him back low on both feet, and he shoves it away with the whole body.", [
		[3, Kit.mix(_body(air, 4, 25, 13, 17, tuck, {"lean": into, "bow": -3, "head": look}), _across(way, far)), "snap"],
		[2, Kit.mix(_body(air, 4 + push * 0.5, 22 + drop * 0.6, 14, 16, [15, 10, 6, 15], {"lean": into - 8, "bow": -5, "head": look + 6, "ring": 2.5}), _across(way, far - 5)), "hit"],
		[7, Kit.mix(_body(air, 4 + push * 1.3, 21 + drop, 15, 17, [14, 12, 3, 18], {"lean": into + 4, "bow": -5}), _across(way, far - 4)), "out"],
		[2, {}],
		[3, Kit.mix(_body(air, 8 + push * 1.3, 27 + drop * 0.5, 11, 21, [6, 27, -14, 28], {"lean": into + 9, "bow": -2, "head": look}), _across(way, far + 5)), "snap"],
		[8, home.call(4 + push * 1.3, drop * 0.5 if air else 0.0), "out"]], opts))

	out.append(Kit.seq("%s_02_mlynek" % id, "Windmill: the spear spins across the blow like a shield, throws it off and stops with the point at the opponent.", [
		[3, _body(air, -2, 26, 12, 14, tuck, {"lean": into * 0.4, "bow": -3, "head": look, "r": [from.x * 13 + maxf(0.0, -from.y) * 8, from.y * (far - 2)], "a": way + 90, "g": 6, "tilt": SPIN_TILT}), "snap"],
		[4, _body(air, -5 + push * 0.3, 23 + drop * 0.5, 15, 11, [13, 16, 1, 22], {"lean": into * 0.4 - 6, "bow": -4, "a": way + 90 + 270}), "hit"],
		[5, _body(air, -1 + push * 0.3, 25 + drop * 0.5, 11, 15, [10, 22, -5, 26], {"lean": into * 0.6, "a": way + 90 + 580}), "lin"],
		[2, _body(air, 4 + push * 0.3, 25 + drop * 0.5, 12, 22, [4, 29, -14, 27], {"lean": into + 8, "bow": -2, "a": way + 720, "tilt": 0, "g": 12, "r": [from.x * 17 + maxf(0.0, -from.y) * 8, from.y * 15 - 2]}), "snap"],
		[4, {"ring": 1.5}],
		[8, home.call(push * 0.3, drop * 0.5 if air else 0.0, 720.0), "out"]], opts))

	var one: float = 21.5
	out.append(Kit.seq("%s_03_jedna_reka" % id, "One hand: upright, one arm at his side, he holds the shaft into the blow and does not move; then he turns the spear once in his fingers.", [
		[3, _body(air, 0, 31, 7, 7, long, {"lean": 1 if way >= 0.0 else 10, "bow": -1, "head": 8 + look, "l": [-2, -21], "r": [from.x * one + maxf(0.0, -from.y) * 7, from.y * one], "a": way + 90}), "snap"],
		[2, _body(air, push * 0.1, 30.5 + drop * 0.2, 7, 7, long, {"lean": -1 if way >= 0.0 else 8, "r": [from.x * (one - 5) + maxf(0.0, -from.y) * 7, from.y * (one - 5)], "ring": 3.0}), "hit"],
		[3, _body(air, push * 0.1, 31, 7, 7, long, {"r": [from.x * (one - 1) + maxf(0.0, -from.y) * 7, from.y * (one - 1)]}), "out"],
		[10, {}],
		[6, {"r": [12, -4], "a": way + 90 + (370.0 - way - 90.0) * 0.55, "tilt": SPIN_TILT}, "lin"],
		[5, home.call(0.0, 0.0, 360.0), "out"]], opts))

	var braced: Dictionary = Kit.mix(_body(air, 2, 26, 13, 16, tuck, {"lean": into, "bow": -3, "head": look}), _across(way, far))
	var ice: Vector2 = Kit._chest(braced) + from * (far + 9.0)
	out.append(Kit.seq("%s_04_lod" % id, "Ice: a crystal shoots out of the shaft where the blow lands and takes it; he knocks it apart with the blade.", [
		[3, braced, "snap"],
		[2, Kit.mix(_body(air, 2 + push * 0.25, 24 + drop * 0.4, 13, 16, [15, 12, 5, 17], {"lean": into - 4, "bow": -4, "ring": 1.5}), _across(way, far - 2)), "hit"],
		[7, Kit.mix(_body(air, push * 0.4, 24 + drop * 0.4, 15, 14, tuck, {"lean": into - 2}), _across(way, far - 1)), "out"],
		[3, _body(air, 5 + push * 0.4, 27 + drop * 0.3, 11, 21, [6, 27, -14, 28], {"lean": into + 8, "bow": -2, "a": way - 25, "g": 12, "r": [from.x * 15 + maxf(0.0, -from.y) * 8, from.y * 14 - 2]}), "snap"],
		[3, {"ring": 1.5}],
		[8, home.call(push * 0.4, drop * 0.3 if air else 0.0), "out"]],
		Kit.mix(opts, {"effects": [Light._ice("ice_crystal", 2, {"air": [ice.x, ice.y]}, 0.3, 5)]})))
	return out
