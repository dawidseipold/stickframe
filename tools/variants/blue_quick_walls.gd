extends RefCounted
## Blue at walls and ledges, fast (#231, Dawid 2026-12-22). He can't slide down a wall: he drives the spear into it
## and leans on the wall, standing on the shaft; the shaft gives under him and throws him off it (four versions), and the spear flies after him. At a ledge he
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
## He leans there as if it were nothing: the shoulders on the wall, the hips off it, one long leg out towards
## the free end of the shaft, the other foot on it a little off the wall, arms folded, the chin down at the opponent (Dawid 2026-12-22). Bent knees close together, a
## level seat or a hand at the hip look dainty. Hips, their height over the shaft, and where the far foot is.
const LEAN_X: float = -1.0
const LEAN_UP: float = 23.2
const FEET: float = -20.0
const LEAN: Dictionary = {"yaw": 150, "lean": -30, "bow": -1, "head": 34, "wide": 1, "r": [7, -8], "l": [6, -11], "rz": -5, "lz": 5}
## How far ahead of the hips that foot stands, and how far behind them the near one.
const FRONT: float = 23.0
const NEAR: float = 7.0
## How far the shaft gives under him when he lands (degrees), and his knees then: hardly at all.
const BEND: float = 5.0
const DIP: float = 4.0
## How far he presses the shaft down before a jump and how far it springs over then (degrees).
const PRESS: float = 11.0
const THROW: float = 6.0
## Where the jump off leaves him.
const AWAY: float = -118.0
const AWAY_UP: float = 132.0
## Hanging by the left hand from the edge, one sole on the wall, the other leg long, the spear upright at his side.
const HANG: Dictionary = {"x": -3, "h": 78, "lean": 10, "bow": -2.5, "head": 0, "fa": [16.5, 7], "ba": [-1, 32], "r": [-9, -17], "a": 91, "L": [17, 112], "grip": false}
const FLASH: Dictionary = {"k": "bolt_dash", "len": 5, "size": 1.0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in [_spear_stand()] + _spear_jumps():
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


## Leaning on the wall on the stuck spear, sunk by [param dip], the shaft pressed down by [param bend] degrees.
static func _leaning(dip: float = 0.0, bend: float = 0.0, more: Dictionary = {}) -> Dictionary:
	var up: float = LEAN_UP - dip
	var under: float = POINT.y + SHAFT - (POINT.x - FEET) * tan(deg_to_rad(bend))
	var pose: Dictionary = Kit.mix(LEAN, {"x": LEAN_X, "h": under + up, "fa": [FRONT, up], "ba": [-NEAR, up]})
	return Kit.mix(Kit.mix(pose, _stuck(bend)), more)


## The stab, a half turn up over the shaft, it gives and springs back, and he leans there.
static func _spear_stand() -> Dictionary:
	var from: Dictionary = {"x": -62, "h": 66, "lean": 14, "bow": -2, "fa": [12, 21], "ba": [-9, 27], "r": [-3, -8], "a": 10}
	var still: Dictionary = _leaning()
	return Kit.seq("wall_stand_02_oparty", "Leaning: the spear into the wall, a half turn over the shaft, and he leans with his shoulders on the wall, one leg out towards the end of the shaft, the other foot on it near the wall, arms folded, the head down, as if he had been waiting there.", [
		[3, {"x": -56, "h": 60, "lean": 20, "bow": -4, "r": [-14, 0], "a": 0, "fa": [14, 16], "ba": [-12, 24]}, "out"],
		[2, {"x": -44, "h": 54, "lean": 40, "bow": -2, "R": [44 + POINT.x - TO_HAND, POINT.y], "a": 0, "g": -10, "fa": [4, 26], "ba": [-22, 22]}, "hit"],
		[6, Kit.mix({"x": -20, "h": 100, "yaw": 90, "lean": 12, "bow": -4, "r": [10, -8], "l": [-10, -8], "fa": [8, 20], "ba": [-6, 24]}, _stuck()), "out"],
		[2, _leaning(DIP, BEND, {"lean": -22}), "out", "land"], [5, _leaning(0.0, -BEND * 0.3), "out"], [4, still],
		[12, _leaning(0.3, 0.0, {"lean": -28.5})], [12, still]], {"start": from, "back": false})


## How high the soles stand at [param x] on the shaft pressed down by [param bend] degrees.
static func _shaft_at(x: float, bend: float) -> float:
	return POINT.y + SHAFT - (POINT.x - x) * tan(deg_to_rad(bend))


## Facing away from the wall with the hips at [param x], [param up] over the shaft, the feet on it at the places
## [param front] and [param back].
static func _on_shaft(x: float, up: float, front: float, back: float, bend: float, more: Dictionary) -> Dictionary:
	var h: float = _shaft_at(x, bend) + up
	var pose: Dictionary = {"x": x, "h": h, "yaw": 180, "wide": 0, "rz": 0, "lz": 0, "fa": [x - front, h - _shaft_at(front, bend)], "ba": [x - back, h - _shaft_at(back, bend)]}
	return Kit.mix(Kit.mix(pose, _stuck(bend)), more)


## A jump off the shaft out of the lean; the spear stays in the wall until he calls it.
static func _spear_jump(name: String, notes: String, phases: Array, flash_at: int) -> Dictionary:
	return Kit.seq("wall_jump_%s" % name, notes, phases, {"start": _leaning(), "back": false, "effects": [Kit.mix(FLASH, {"f": flash_at})]})


static func _spear_jumps() -> Array[Dictionary]:
	# He drops onto the shaft, it gives under both feet; the back stays long, only the legs fold.
	var load_shaft: Array = [4, _on_shaft(-24, 15, -30, -19, PRESS, {"lean": 32, "bow": -2, "head": -6, "r": [-10, -16], "l": [-6, -18]}), "out"]
	var guard: Dictionary = {"x": AWAY, "h": AWAY_UP - 6, "lean": 10, "bow": -1, "head": 0, "grip": true, "r": [-3, -8], "a": 10, "g": 14, "fa": [11, 21], "ba": [-9, 27]}
	var out: Array[Dictionary] = []
	out.append(_spear_jump("01_strzala", "Arrow: the shaft throws him off like a bowstring, the whole body one line with the arms along it; high up he comes upright, holds a hand back without looking and the spear flies into it.", [
		load_shaft,
		[2, _on_shaft(-45, 25, -28, -25, -THROW, {"lean": 52, "bow": 0, "head": -16, "r": [-15, -14], "l": [-13, -16]}), "snap", "takeoff"],
		[4, Kit.mix({"x": AWAY + 34, "h": AWAY_UP, "lean": 66, "fa": [-29, 12], "ba": [-28, 17]}, _stuck(2.0)), "out", "apex"],
		[6, Kit.mix({"x": AWAY + 12, "h": AWAY_UP + 4, "lean": 14, "bow": -1, "head": 0, "r": [-21, -7.5], "l": [4, -20], "fa": [7, 27], "ba": [-9, 30]}, _stuck()), "io", "call"],
		[3, {"x": AWAY + 9, "h": AWAY_UP + 3, "lean": 10, "r": [-21, -7], "W": [-52, 88], "stuck": 60}, "in"],
		[3, {"x": AWAY + 6, "h": AWAY_UP + 1, "W": [-88, 128], "stuck": 150}, "lin"],
		[2, {"x": AWAY + 4, "h": AWAY_UP - 1, "hold": true, "r": [-18, -8], "a": 14}, "lin", "catch"],
		[5, guard, "out"]], 6))
	out.append(_spear_jump("02_salto", "Somersault: the shaft throws him up, tucked once over forwards; he opens out of it with his hand up and the spear flies into it.", [
		load_shaft,
		[2, _on_shaft(-33, 31, -28, -24, -THROW, {"lean": 14, "bow": 0, "head": -8, "r": [6, 16], "l": [8, 15]}), "snap", "takeoff"],
		[4, Kit.mix({"x": AWAY + 58, "h": AWAY_UP + 10, "lean": 30, "bow": -5, "head": 10, "flip": 120, "r": [10, -14], "l": [10, -14], "fa": [13, 9], "ba": [9, 12]}, _stuck(2.0)), "lin", "apex"],
		[4, Kit.mix({"x": AWAY + 26, "h": AWAY_UP + 10, "flip": 280}, _stuck()), "lin"],
		[3, Kit.mix({"x": AWAY + 14, "h": AWAY_UP + 5, "lean": 6, "bow": -1, "head": 0, "flip": 360, "r": [-10, 18], "l": [13, -10], "fa": [8, 27], "ba": [-8, 30]}, _stuck()), "out", "call"],
		[3, {"x": AWAY + 10, "h": AWAY_UP + 3, "W": [-50, 96], "stuck": 70}, "in"],
		[3, {"x": AWAY + 6, "h": AWAY_UP + 1, "W": [-92, 158], "stuck": 160}, "lin"],
		[2, {"x": AWAY + 4, "h": AWAY_UP - 1, "hold": true, "r": [-8, 18], "a": 6}, "lin", "catch"],
		[5, guard, "out"]], 6))
	out.append(_spear_jump("03_sruba", "Screw: off the shaft straight as a post, spinning about himself; the spear flies into the spin, he takes it and it goes round with him once more.", [
		load_shaft,
		[2, _on_shaft(-37, 30, -28, -25, -THROW, {"yaw": 230, "lean": 22, "bow": 0, "head": -6, "r": [2, -14], "l": [3, -13]}), "snap", "takeoff"],
		[4, Kit.mix({"x": AWAY + 50, "h": AWAY_UP + 6, "yaw": 360, "lean": 12, "head": 0, "r": [5, -10], "l": [5, -9], "fa": [2, 32], "ba": [-3, 32]}, _stuck(2.0)), "lin", "apex"],
		[4, Kit.mix({"x": AWAY + 24, "h": AWAY_UP + 6, "yaw": 540, "lean": 4, "r": [-22, 2], "l": [16, 2]}, _stuck()), "lin", "call"],
		[4, {"x": AWAY + 14, "h": AWAY_UP + 4, "yaw": 550, "W": [-62, 108], "stuck": 80}, "in"],
		[3, {"x": AWAY + 10, "h": AWAY_UP + 3, "yaw": 600, "hold": true, "a": 0}, "lin", "catch"],
		[5, {"x": AWAY + 4, "h": AWAY_UP, "yaw": 860, "r": [-17, 0], "a": 0, "fa": [5, 31], "ba": [-6, 31]}, "lin"],
		[4, Kit.mix(guard, {"yaw": 900}), "out"]], 6))
	out.append(_spear_jump("04_blysk", "Flash: he straightens up, one lazy step off the shaft and he is gone; he hangs upright and still in the air, an open hand at his side, the spear comes to it like a shot and turns once in his fingers.", [
		[4, _on_shaft(-20, 31, -26, -14, PRESS * 0.4, {"lean": 4, "bow": -1, "head": 8, "r": [-3, -21], "l": [3, -21]}), "out"],
		[2, _on_shaft(-36, 30, -28, -25, -THROW * 0.5, {"lean": 16, "bow": 0, "head": 4, "r": [-7, -20], "l": [-3, -21], "fa": [9, 17]}), "snap", "takeoff"],
		[2, Kit.mix({"x": AWAY + 10, "h": AWAY_UP + 4, "lean": 8, "head": 8, "r": [-5, -21], "l": [1, -22], "fa": [4, 31], "ba": [-6, 32]}, _stuck(2.0)), "out", "apex"],
		[8, Kit.mix({"x": AWAY + 6, "h": AWAY_UP + 2, "lean": 2, "head": 12, "r": [-15.5, -16], "l": [2, -22], "fa": [2, 32], "ba": [-5, 32]}, _stuck()), "out", "call"],
		[3, {"x": AWAY + 5, "h": AWAY_UP + 1, "W": [-76, 112], "stuck": 160}, "in"],
		[1, {"x": AWAY + 4, "h": AWAY_UP + 1, "hold": true, "r": [-13, -16], "a": 20}, "lin", "catch"],
		[6, {"x": AWAY + 2, "h": AWAY_UP - 2, "r": [-8, -14], "a": 370}, "lin"],
		[4, Kit.mix(guard, {"a": 370}), "out"]], 6))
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
