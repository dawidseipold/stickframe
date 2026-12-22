extends RefCounted
## Blue at walls and ledges, fast (#231, Dawid 2026-12-22). He can't slide down a wall: he drives the spear into it
## and stands on the shaft (four versions, each with its jump off, which takes the spear along). At a ledge he
## hangs by one hand, one sole on the wall and the spear upright; the climb and the jump off are flashes and start
## in that very pose. Both sides. The wall stands to his right (wall_x, wall_top are saved in the clip). On the
## spear he faces away from the wall, as in the game; there feet and hands are given from the hips and the
## chest and ahead is away from the wall. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")

const WALL: float = 14.0
const TOP: float = 112.0
## Where the point of the stuck spear is, how far the hand's place is from it, and how high the soles stand over
## the middle of the shaft.
const POINT: Vector2 = Vector2(27, 62)
const TO_HAND: float = 51.3
const SHAFT: float = 1.5
## Where he stands on it.
const STAND: float = -27.0
## How far the shaft gives under him when he lands (degrees).
const BEND: float = 5.0
## Where the jump off leaves him.
const AWAY: float = -118.0
const AWAY_UP: float = 132.0
## Hanging by the left hand from the edge, one sole on the wall, the other leg long, the spear upright at his side.
const HANG: Dictionary = {"x": -3, "h": 78, "lean": 10, "bow": -2.5, "head": 0, "fa": [16.5, 7], "ba": [-1, 32], "r": [-9, -17], "a": 91, "L": [17, 112], "grip": false}
const FLASH: Dictionary = {"k": "bolt_dash", "len": 5, "size": 1.0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _stands():
		spec["wall_x"] = WALL
		out.append(spec)
	for spec: Dictionary in [_grab(), _climb(), _ledge_jump()]:
		spec["wall_x"] = WALL
		spec["wall_top"] = TOP
		out.append(spec)
	for spec: Dictionary in out.duplicate():
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -WALL
		out.append(left)
	return out


## The spear stuck in the wall, its free end pressed down by [param bend] degrees.
static func _stuck(bend: float = 0.0) -> Dictionary:
	var hand: Vector2 = POINT - Vector2.from_angle(deg_to_rad(bend)) * TO_HAND
	return {"W": [hand.x, hand.y], "stuck": bend}


## Standing on the stuck spear: hips [param up] over the shaft, feet [param front] ahead and [param back] behind.
static func _on_shaft(up: float, front: float, back: float, more: Dictionary, bend: float = 0.0) -> Dictionary:
	var slope: float = tan(deg_to_rad(bend))
	var under: float = POINT.y + SHAFT - (POINT.x - STAND) * slope
	var pose: Dictionary = {"x": STAND, "h": under + up, "yaw": 180, "fa": [front, up + front * slope], "ba": [-back, up - back * slope]}
	return Kit.mix(Kit.mix(pose, _stuck(bend)), more)


## The stab, [param way] up onto the shaft, the shaft gives and springs back, and he stands in [param rest] (hips
## rest[0] over it, feet rest[1] ahead and rest[2] behind, and the rest of the pose). Then the jump off out of that pose.
static func _stand(name: String, notes: String, way: Array, rest: Array, turned: Dictionary = {}, effects: Array = []) -> Array[Dictionary]:
	var from: Dictionary = {"x": -62, "h": 66, "lean": 14, "bow": -2, "fa": [12, 21], "ba": [-9, 27], "r": [-3, -8], "a": 10}
	var land: Dictionary = _on_shaft(minf(rest[0], 17.0) - 3.0, 11, 11, Kit.mix({"lean": 36, "bow": -5.5, "head": 0, "r": [6, -12], "l": [-12, -6]}, turned), BEND)
	var still: Dictionary = _on_shaft(rest[0], rest[1], rest[2], Kit.mix(rest[3], turned))
	var breath: Dictionary = Kit.mix(still, {"h": float(still["h"]) - 0.8, "lean": float(rest[3]["lean"]) + 1.5, "fa": [still["fa"][0], still["fa"][1] - 0.8], "ba": [still["ba"][0], still["ba"][1] - 0.8]})
	var up := Kit.seq("wall_stand_%s" % name, notes, [
		[3, {"x": -56, "h": 60, "lean": 20, "bow": -4, "r": [-14, 0], "a": 0, "fa": [14, 16], "ba": [-12, 24]}, "out"],
		[2, {"x": -44, "h": 54, "lean": 40, "bow": -2, "R": [44 + POINT.x - TO_HAND, POINT.y], "a": 0, "g": -10, "fa": [4, 26], "ba": [-22, 22]}, "hit"]]
		+ way + [[2, land, "out", "land"], [5, _on_shaft(rest[0], rest[1], rest[2], Kit.mix(rest[3], turned), -BEND * 0.3), "out"], [4, still], [12, breath], [12, still]], {"start": from, "back": false, "effects": effects})
	var start: Dictionary = _on_shaft(rest[0], rest[1], rest[2], rest[3])
	start["yaw"] = 180
	var off := Kit.seq("wall_jump_%s" % name, "Off the spear: he drops onto it, a hand on the shaft, it throws him up and he takes it along; a bolt hangs where he went.", [
		[4, _on_shaft(11, 11, 11, {"lean": 58, "bow": -6, "head": -6, "hold": true, "a": 180, "r": [-8, -20], "l": [4, -14]}, BEND), "out"],
		[2, {"x": STAND - 8, "h": POINT.y + 31, "lean": 34, "bow": -1.5, "head": -8, "r": [-4, -8], "a": 160, "g": 13, "grip": true, "fa": [-5, 31], "ba": [-14, 28]}, "snap", "takeoff"],
		[3, {"x": AWAY + 10, "h": AWAY_UP, "lean": 50, "bow": -2, "head": -6, "r": [12, 6], "a": 30, "fa": [-29, 14], "ba": [-22, 22]}, "out", "apex"],
		[3, {"x": AWAY + 4, "h": AWAY_UP + 1, "lean": 32, "bow": -4, "r": [4, -2], "a": 16, "fa": [8, 18], "ba": [-22, 19]}, "out"],
		[5, {"x": AWAY, "h": AWAY_UP - 6, "lean": 14, "bow": -2, "head": 0, "r": [-3, -8], "a": 10, "g": 14, "fa": [11, 21], "ba": [-9, 27]}, "in"]],
		{"start": start, "back": false, "effects": [Kit.mix(FLASH, {"f": 6})]})
	for name_of: String in ["W", "stuck"]:
		off["keys"][1][1].erase(name_of)
	return [up, off]


static func _stands() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(_stand("01_przykuc", "Crouched: he drives the spear into the wall, swings up over it with a half turn and crouches on the shaft, one hand on it, his eyes on the opponent.", [
		[5, Kit.mix({"x": -42, "h": 92, "yaw": 100, "lean": 24, "bow": -5, "r": [8, -8], "l": [4, -12], "fa": [10, 12], "ba": [4, 15]}, _stuck()), "out"]],
		[13, 11, 11, {"lean": 56, "bow": -6, "head": -10, "r": [-7, -21], "l": [6, -13]}]))
	out.append_array(_stand("02_spokojny", "Calm: he drives the spear in, steps up onto it as if it were a stair, turns round and stands there straight, his arms folded.", [
		[4, Kit.mix({"x": -44, "h": 84, "yaw": 20, "lean": 24, "bow": -4, "r": [10, -10], "l": [-8, -12], "fa": [12, 19], "ba": [-10, 30]}, _stuck()), "out"],
		[3, {"x": -32, "h": 97, "yaw": 110, "lean": 6, "bow": -2, "fa": [6, 28], "ba": [-4, 30]}, "lin"]],
		[31.5, 6, 6, {"lean": 0, "bow": -1.5, "head": 6, "r": [9, -9], "l": [6, -12]}]))
	out.append_array(_stand("03_salto", "Somersault: the stab throws his legs up, he rolls over the shaft and lands on it wide and low, his arms out for balance.", [
		[3, Kit.mix({"x": -44, "h": 84, "lean": 34, "bow": -4, "r": [10, -12], "l": [6, -14], "flip": 90, "fa": [6, 28], "ba": [-6, 30]}, _stuck()), "out"],
		[6, {"x": -34, "h": 108, "yaw": 180, "flip": 300, "lean": 28, "bow": -7, "head": 12, "r": [8, -8], "l": [6, -10], "fa": [12, 9], "ba": [7, 11]}, "lin"]],
		[17, 12, 13, {"lean": 30, "bow": -5, "head": -2, "r": [15, -4], "l": [-15, -2]}], {"flip": 360}))
	out.append_array(_stand("04_blysk", "Flash: the spear is in the wall and he is already standing on it on one leg, the other knee drawn up; a bolt hangs on the way up.", [
		[2, _stuck(), "lin"],
		[2, {"x": -30, "h": 98, "yaw": 180, "lean": 20, "bow": -3, "r": [8, -6], "l": [-8, -6], "fa": [8, 24], "ba": [-8, 26]}, "out"]],
		[31, 7, 2, {"lean": 10, "bow": -3.5, "head": 2, "r": [13, -9], "l": [-12, -10], "fa": [6, 16]}], {}, [Kit.mix(FLASH, {"f": 7})]))
	return out


## Out of the air onto the edge: the hand catches, the body swings in under it, one sole stops it on the wall.
static func _grab() -> Dictionary:
	var from: Dictionary = {"x": -26, "h": 72, "lean": 12, "bow": -2, "fa": [12, 21], "ba": [-9, 27], "r": [-3, -8], "a": 10, "grip": true}
	return Kit.seq("ledge_grab_01_reka", "By one hand: it catches, the long body swings in under it, one sole stops it on the wall and the spear settles upright at his side.", [
		[3, {"x": -9, "h": 79, "lean": 16, "bow": -2, "L": [23, 112], "r": [-12, -10], "a": 116, "g": 14, "grip": false, "fa": [-6, 31], "ba": [-14, 28]}, "snap", "impact"],
		[4, {"x": -5, "h": 74, "lean": 2, "bow": -5, "L": [19, 112], "r": [-8, -17], "a": 84, "fa": [18.5, 2], "ba": [8, 30]}, "out"],
		[5, HANG], [12, {"h": 77.2, "lean": 11.5, "a": 90, "fa": [16.5, 6.2]}], [12, HANG]], {"start": from, "back": false})


## Out of the hang: drawn together under the edge, a flash, and he stands on it.
static func _climb() -> Dictionary:
	var x: float = 32.0
	return Kit.seq("ledge_climb_04_blysk", "Flash: out of the hang he draws himself together under the edge, and he is standing on it; a bolt hangs up the wall.", [
		[4, {"x": -7, "h": 73, "lean": 14, "bow": -5, "head": -4, "L": [21, 112], "r": [-9, -15], "a": 96, "fa": [20.5, 4], "ba": [20.5, 16]}, "out"],
		[2, {"x": -10, "h": 126, "lean": 14, "bow": -2, "l": [4, 12], "r": [4, 10], "a": 74, "fa": [2, 32], "ba": [-6, 32]}, "in"],
		[3, {"x": 24, "h": 146, "lean": 26, "bow": -4, "grip": true, "r": [-2, 2], "a": 34, "fa": [12, 22], "ba": [-10, 26]}, "out"],
		[3, {"x": x, "h": TOP + 16, "lean": 34, "bow": -5.5, "head": 6, "r": [-7, -8], "a": 4, "g": 14, "f": [x + 13, TOP], "b": [x - 12, TOP]}, "out", "land"],
		[7, Kit.guard(x, {"h": TOP + 30, "f": [x + 9, TOP], "b": [x - 9, TOP]})]], {"start": HANG, "back": false, "effects": [Kit.mix(FLASH, {"f": 4})]})


## Out of the hang: folded up under the edge, both legs straight off the wall, and gone up over it.
static func _ledge_jump() -> Dictionary:
	return Kit.seq("ledge_jump_04_blysk", "Flash: out of the hang he folds up under the edge, kicks off the wall and is gone up over it; a bolt hangs where he went.", [
		[4, {"x": -7, "h": 77, "lean": 20, "bow": -6, "head": -6, "L": [21, 112], "r": [-9, -14], "a": 98, "fa": [20.5, 2], "ba": [20.5, 13]}, "out"],
		[2, {"x": -13, "h": 98, "lean": -14, "bow": -1, "head": -6, "l": [4, 14], "r": [2, 8], "a": 100, "fa": [27, 16], "ba": [25, 20]}, "snap", "takeoff"],
		[3, {"x": -58, "h": 164, "yaw": 180, "lean": 16, "bow": -2, "head": -4, "r": [6, 12], "a": 66, "grip": true, "fa": [2, 32], "ba": [-10, 31]}, "out", "apex"],
		[4, {"x": -66, "h": 166, "lean": 20, "bow": -5, "r": [2, 4], "a": 40, "fa": [14, 14], "ba": [-5, 23]}, "out"],
		[5, {"x": -78, "h": 158, "lean": 14, "bow": -2, "head": 0, "r": [-3, -8], "a": 10, "g": 14, "fa": [11, 21], "ba": [-9, 27]}, "in"]], {"start": HANG, "back": false, "effects": [Kit.mix(FLASH, {"f": 6})]})
