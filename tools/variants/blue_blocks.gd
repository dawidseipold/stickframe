extends RefCounted
## Blue's block, fast (#231), picked by Dawid (2026-12-22), in every direction of the game: on the ground ahead, diagonally up
## and up, in the air also diagonally down and down (the game turns him round for the directions behind him).
## The shaft stands across the blow; the whole body takes it, the back stays rounded. Both sides
## ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")

## Where the blow comes from (degrees, 0 = ahead, 90 = above).
const GROUND_WAYS: Dictionary = {"side": 0.0, "diag": 45.0, "up": 90.0}
const AIR_WAYS: Dictionary = {"side": 0.0, "diag_up": 45.0, "up": 90.0, "diag_down": -45.0, "down": -90.0}
## Between the hands on the shaft.
const HANDS: float = 16.0
## How far a hard blow pushes him on the ground and in the air.
const SLIDE: float = 15.0
const FLOAT: float = 13.0
const AIR_H: float = 84.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for way: String in GROUND_WAYS:
		out.append(_block("block_%s" % way, GROUND_WAYS[way], false))
	for way: String in AIR_WAYS:
		out.append(_block("block_air_%s" % way, AIR_WAYS[way], true))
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


static func _block(id: String, way: float, air: bool) -> Dictionary:
	var from := Vector2.from_angle(deg_to_rad(way))
	var into: float = 13.0 * from.x + (14.0 if way < 0.0 else 6.0 * from.y)
	var look: float = -16.0 * from.y
	var far: float = 14.0 + 5.0 * maxf(from.y, 0.0) + 5.0 * maxf(-from.y, 0.0)
	var push: float = -(FLOAT if air else SLIDE) * from.x
	var drop: float = -from.y * (8.0 if air else 5.0)
	var opts: Dictionary = {"back": false}
	if air:
		opts["start"] = Kit.AIR
	var end_x: float = 4 + push * 1.3
	var home: Dictionary = Kit.mix(Kit.AIR, {"x": end_x, "h": AIR_H + drop * 0.5}) if air else Kit.guard(end_x)
	var tuck: Array = [14, 14, 3, 20]
	return Kit.seq("%s_01_twardy" % id, "Hard: the shaft across the blow, it drives him back low on both feet, and he shoves it away with the whole body.", [
		[3, Kit.mix(_body(air, 4, 25, 13, 17, tuck, {"lean": into, "bow": -3, "head": look}), _across(way, far)), "snap"],
		[2, Kit.mix(_body(air, 4 + push * 0.5, 22 + drop * 0.6, 14, 16, [15, 10, 6, 15], {"lean": into - 8, "bow": -5, "head": look + 6, "ring": 2.5}), _across(way, far - 5)), "hit"],
		[7, Kit.mix(_body(air, 4 + push * 1.3, 21 + drop, 15, 17, [14, 12, 3, 18], {"lean": into + 4, "bow": -5}), _across(way, far - 4)), "out"],
		[2, {}],
		[3, Kit.mix(_body(air, 8 + push * 1.3, 27 + drop * 0.5, 11, 21, [6, 27, -14, 28], {"lean": into + 9, "bow": -2, "head": look}), _across(way, far + 5)), "snap"],
		[8, home, "out"]], opts)
