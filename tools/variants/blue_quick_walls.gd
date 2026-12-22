extends RefCounted
## Blue at walls and ledges, fast (#231, Dawid 2026-12-22). He can't slide down a wall: he drives the spear into it
## and leans on the wall, standing on the shaft; the jump off is a kick off the wall and the spear flies after him. At a ledge he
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
## the free end of the shaft, the other sole on the wall, arms folded, the chin down at the opponent (Dawid 2026-12-22). Bent knees close together, a
## level seat or a hand at the hip look dainty. Hips, their height over the shaft, and where the foot on it is.
const LEAN_X: float = -1.0
const LEAN_UP: float = 23.2
const FEET: float = -20.0
const LEAN: Dictionary = {"yaw": 150, "lean": -30, "bow": -1, "head": 34, "wide": 1, "r": [7, -8], "l": [6, -11], "rz": -5, "lz": 5}
## How far ahead of the hips that foot stands, and where the sole on the wall is from them [ahead, down].
const FRONT: float = 23.0
const SOLE: Vector2 = Vector2(-15.5, 12)
## How far the shaft gives under him when he lands (degrees), and his knees then: hardly at all.
const BEND: float = 5.0
const DIP: float = 4.0
## How long he hangs in the air with his hand out before the spear comes (ticks).
const CALL: int = 7
## Where the jump off leaves him.
const AWAY: float = -118.0
const AWAY_UP: float = 132.0
## Hanging by the left hand from the edge, one sole on the wall, the other leg long, the spear upright at his side.
const HANG: Dictionary = {"x": -3, "h": 78, "lean": 10, "bow": -2.5, "head": 0, "fa": [16.5, 7], "ba": [-1, 32], "r": [-9, -17], "a": 91, "L": [17, 112], "grip": false}
const FLASH: Dictionary = {"k": "bolt_dash", "len": 5, "size": 1.0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in [_spear_stand(), _spear_jump()]:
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
	var pose: Dictionary = Kit.mix(LEAN, {"x": LEAN_X, "h": under + up, "fa": [FRONT, up], "ba": [SOLE.x, SOLE.y - dip]})
	return Kit.mix(Kit.mix(pose, _stuck(bend)), more)


## The stab, a half turn up over the shaft, it gives and springs back, and he leans there.
static func _spear_stand() -> Dictionary:
	var from: Dictionary = {"x": -62, "h": 66, "lean": 14, "bow": -2, "fa": [12, 21], "ba": [-9, 27], "r": [-3, -8], "a": 10}
	var still: Dictionary = _leaning()
	return Kit.seq("wall_stand_02_oparty", "Leaning: the spear into the wall, a half turn over the shaft, and he leans with his shoulders on the wall, one leg out towards the end of the shaft, the other sole on the wall, arms folded, the head down, as if he had been waiting there.", [
		[3, {"x": -56, "h": 60, "lean": 20, "bow": -4, "r": [-14, 0], "a": 0, "fa": [14, 16], "ba": [-12, 24]}, "out"],
		[2, {"x": -44, "h": 54, "lean": 40, "bow": -2, "R": [44 + POINT.x - TO_HAND, POINT.y], "a": 0, "g": -10, "fa": [4, 26], "ba": [-22, 22]}, "hit"],
		[6, Kit.mix({"x": -20, "h": 100, "yaw": 90, "lean": 12, "bow": -4, "r": [10, -8], "l": [-10, -8], "fa": [8, 20], "ba": [-6, 24]}, _stuck()), "out"],
		[2, _leaning(DIP, BEND, {"lean": -22}), "out", "land"], [5, _leaning(0.0, -BEND * 0.3), "out"], [4, still],
		[12, _leaning(0.3, 0.0, {"lean": -28.5})], [12, still]], {"start": from, "back": false})


## Out of the lean: both soles up on the wall, legs straight off it, and he is gone; in the air he holds his hand out,
## and only then the spear tears itself out, turns over and flies into it.
static func _spear_jump() -> Dictionary:
	return Kit.seq("wall_jump_02_oparty", "Off the wall: he folds both soles onto it and kicks off, a bolt hangs where he went; high up he holds his hand out, and only then the spear tears itself out of the wall, turns over and flies into it.", [
		[4, Kit.mix({"x": -3, "h": 92, "yaw": 180, "lean": 48, "bow": -6, "head": -8, "wide": 0, "rz": 0, "lz": 0, "r": [-4, -14], "l": [10, -10], "fa": [-16, 2], "ba": [-16, 13]}, _stuck()), "out"],
		[2, Kit.mix({"x": -17, "h": 97, "lean": 62, "bow": -1, "head": -14, "r": [-14, -10], "l": [16, 6], "fa": [-30, 6], "ba": [-29, 14]}, _stuck(-3.0)), "snap", "takeoff"],
		[3, Kit.mix({"x": AWAY + 26, "h": AWAY_UP - 2, "lean": 44, "bow": -2, "head": -8, "r": [-12, -8], "l": [15, 4], "fa": [-26, 18], "ba": [-18, 26]}, _stuck(2.0)), "out", "apex"],
		[CALL, Kit.mix({"x": AWAY + 14, "h": AWAY_UP + 3, "lean": 28, "bow": -3, "r": [-20, 8], "l": [13, -4], "fa": [4, 24], "ba": [-22, 21]}, _stuck()), "out", "call"],
		[3, {"x": AWAY + 11, "h": AWAY_UP + 2, "lean": 25, "r": [-20, 9], "W": [-46, 84], "stuck": 50}, "in"],
		[3, {"x": AWAY + 8, "h": AWAY_UP + 1, "lean": 21, "r": [-19, 9], "fa": [7, 22], "W": [-84, 126], "stuck": 130}, "lin"],
		[2, {"x": AWAY + 6, "h": AWAY_UP, "lean": 18, "bow": -3, "hold": true, "r": [-18, 8], "a": 24, "fa": [10, 20], "ba": [-18, 23]}, "lin", "catch"],
		[6, {"x": AWAY, "h": AWAY_UP - 6, "lean": 14, "bow": -2, "head": 0, "grip": true, "r": [-3, -8], "a": 10, "g": 14, "fa": [11, 21], "ba": [-9, 27]}, "out"]],
		{"start": _leaning(), "back": false, "effects": [Kit.mix(FLASH, {"f": 6})]})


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
