extends RefCounted
## Blue at walls and ledges, fast (#231, 2026-12-22), four versions of each: the slide down a wall, the jump off it,
## the grab of a ledge, the climb onto it and the jump off it. Both sides. The wall stands to his right
## (wall_x, wall_top are saved in the clip). On a wall he faces away from it, as in the game; there everything
## is given from the hips (fa, ba, r) and ahead is away from the wall. Key format: variant_kit.gd.
## In a flip the spear's angle on screen is a - flip.

const Kit := preload("res://tools/variants/variant_kit.gd")

const WALL: float = 14.0
const TOP: float = 112.0
## Both soles on the wall behind him, folded up small, ready to shoot off it.
const PERCH: Dictionary = {"x": -7, "h": 74, "yaw": 180, "lean": 44, "bow": -5.5, "head": 0, "r": [-4, -9], "a": -6, "g": 13, "fa": [-21, 6], "ba": [-21, 17]}
## Shot off it: both legs straight, the soles still on the wall.
const OFF: Dictionary = {"x": -15, "h": 82, "yaw": 180, "lean": 62, "bow": -1.5, "head": -8, "r": [8, 2], "a": 22, "g": 13, "fa": [-29, 11], "ba": [-29, 15]}
## Where the jump off the wall leaves him, in the pose in the air.
const AWAY: float = -112.0
const AWAY_UP: float = 128.0
## Hanging by the left hand, the spear loose in the right one behind him.
const HANG: Dictionary = {"x": 3, "h": 75, "lean": 3, "bow": 0, "head": 0, "fa": [3, 31], "ba": [-3, 32], "r": [-9, -13], "a": 112, "L": [11, 112], "grip": false}
## Rolled up small.
const BALL: Dictionary = {"lean": 28, "bow": -7, "head": 12, "r": [7, -8], "g": 11, "fa": [12, 9], "ba": [7, 11], "grip": true}
const FLASH: Dictionary = {"k": "bolt_dash", "len": 5, "size": 1.0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _slides() + _wall_jumps():
		spec["wall_x"] = WALL
		out.append(spec)
	for spec: Dictionary in _grabs() + _climbs() + _ledge_jumps():
		spec["wall_x"] = WALL
		spec["wall_top"] = TOP
		out.append(spec)
	for spec: Dictionary in out.duplicate():
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -WALL
		out.append(left)
	return out


## Down a wall: the clip stays at one height, the game moves him. The brake catches and slips.
static func _slide(id: String, notes: String, pose: Dictionary, slip: Dictionary, ticks: int = 5) -> Dictionary:
	return Kit.seq(id, notes, [[ticks, slip, "in"], [ticks + 2, pose.duplicate(true), "out"]], {"start": pose, "back": false, "loop": true, "end_hold": 1})


static func _slides() -> Array[Dictionary]:
	return [
		_slide("wall_slide_01_plecy", "Back and heel: low against the wall, one sole braking behind him, the point on the opponent.",
			{"x": 4, "h": 62, "yaw": 180, "lean": 10, "bow": -4, "head": 2, "r": [6, -8], "a": 4, "g": 13, "fa": [15, 14], "ba": [-10, 24]},
			{"h": 59, "lean": 16, "bow": -5, "a": 1, "fa": [16, 11], "ba": [-10, 20]}),
		_slide("wall_slide_02_grot", "On the point: the spear is dug into the wall over his head and he rides down hanging out from it.",
			{"x": -17, "h": 62, "yaw": 180, "lean": -12, "bow": -3, "head": 14, "r": [2, 15], "a": 128, "g": -10, "fa": [2, 27], "ba": [-29, 11]},
			{"x": -19, "h": 59, "lean": -7, "bow": -4, "r": [1, 17], "a": 126, "fa": [6, 25], "ba": [-30, 7]}),
		_slide("wall_slide_03_przykuc", "Perched: both soles on the wall behind him, folded up and ready to shoot off it.",
			Kit.mix(PERCH, {"h": 62}), {"x": -6, "h": 59, "lean": 49, "bow": -6, "a": -9, "fa": [-20, 3], "ba": [-20, 14]}),
		_slide("wall_slide_04_dlon", "By the hand: one hand and one sole brake on the wall behind him, he hangs far out over the drop and holds the spear out at the opponent.",
			{"x": -13, "h": 62, "yaw": 180, "lean": 20, "bow": -4, "head": 0, "r": [14, -3], "a": -8, "L": [-27, 82], "grip": false, "fa": [4, 26], "ba": [-27, 9]},
			{"x": -15, "h": 59, "lean": 27, "bow": -5, "r": [15, -4], "a": -12, "L": [-29, 80], "fa": [8, 24], "ba": [-29, 6]}),
	]


## Off the wall: folded up on it, both legs straight, [param air], and into the pose in the air. [param turned]: the
## whole turns he has made.
static func _wall_jump(id: String, notes: String, air: Array, turned: Dictionary = {}, off: Dictionary = {}, effects: Array = []) -> Dictionary:
	var end: Dictionary = Kit.mix({"x": AWAY, "h": AWAY_UP - 6, "yaw": 180, "lean": 14, "bow": -2, "head": 0, "r": [-3, -8], "a": 10 + float(turned.get("flip", 0.0)), "g": 14, "fa": [11, 21], "ba": [-9, 27]}, turned)
	return Kit.seq(id, notes, [[3, {"x": -5, "h": 71, "lean": 50, "bow": -6.5, "fa": [-19, 3], "ba": [-19, 14]}, "out"], [2, Kit.mix(OFF, off), "snap", "takeoff"]] + air + [[5, end, "in"]],
		{"start": PERCH, "back": false, "effects": effects})


static func _wall_jumps() -> Array[Dictionary]:
	return [
		_wall_jump("wall_jump_01_strzal", "Shot: both legs shoot straight and he flies off behind the point, one line from the soles to the tip.", [
			[8, {"x": AWAY + 14, "h": AWAY_UP, "lean": 58, "bow": -2, "head": -10, "r": [15, 3], "a": 18, "fa": [-30, 11], "ba": [-24, 20]}, "up", "apex"]]),
		_wall_jump("wall_jump_02_salto", "Somersault: off the wall and over forwards, rolled up round the spear.", [
			[8, Kit.mix(BALL, {"x": AWAY + 14, "h": AWAY_UP, "flip": 290, "a": 310}), "up", "apex"]], {"flip": 360}),
		_wall_jump("wall_jump_03_wiertlo", "Drill: flat behind the point, one turn about his own spear.", [
			[9, {"x": AWAY + 14, "h": AWAY_UP, "lean": 72, "bow": -2, "head": 2, "r": [15, -8], "a": 14, "fa": [-20, 20], "ba": [-31, 7], "roll": 360}, "lin", "apex"]], {"roll": 360}),
		_wall_jump("wall_jump_04_blysk", "Flash: folded up on the wall, and gone; a bolt hangs between the wall and him.", [
			[3, {"x": AWAY + 10, "h": AWAY_UP, "lean": 52, "bow": -2, "head": -6, "r": [14, 4], "a": 22, "fa": [-29, 14], "ba": [-22, 22]}, "out", "apex"],
			[3, {"x": AWAY + 4, "h": AWAY_UP + 1, "lean": 34, "bow": -4, "r": [4, -2], "a": 14, "fa": [8, 18], "ba": [-22, 19]}, "out"]], {}, {}, [Kit.mix(FLASH, {"f": 5})]),
	]


## Out of the air onto the edge: the hand shoots up and catches, the body swings in under it ([param swing]) and
## hangs in [param rest], breathing.
static func _grab(id: String, notes: String, reach: Dictionary, swing: Dictionary, rest: Dictionary) -> Dictionary:
	var from: Dictionary = {"x": -26, "h": 72, "lean": 12, "bow": -2, "fa": [12, 21], "ba": [-9, 27], "r": [-3, -8], "a": 10, "grip": true}
	return Kit.seq(id, notes, [[3, reach, "snap", "impact"], [4, swing, "out"], [5, rest, "io"], [10, {"h": float(rest["h"]) - 1.0, "lean": float(rest["lean"]) + 2.0}], [10, rest]], {"start": from, "back": false})


static func _grabs() -> Array[Dictionary]:
	return [
		_grab("ledge_grab_01_reka", "By one hand: it catches, the long body swings in under it and comes to rest.",
			{"x": -9, "h": 79, "lean": 16, "bow": -2, "L": [23, 112], "r": [-12, -8], "a": 130, "g": 14, "grip": false, "fa": [-6, 31], "ba": [-14, 28]},
			{"x": -3, "h": 73, "lean": -10, "bow": -4, "L": [17, 112], "r": [-6, -14], "a": 98, "fa": [16, 25], "ba": [11, 29]}, Kit.mix(HANG, {"bow": -1})),
		_grab("ledge_grab_02_stopy", "Hand and soles: both feet hit the wall under him and he hangs there folded up, ready to go.",
			{"x": -16, "h": 80, "lean": 14, "bow": -2, "L": [30, 112], "r": [-12, -8], "a": 130, "grip": false, "fa": [24, 14], "ba": [18, 24]},
			{"x": -8, "h": 74, "lean": 20, "bow": -6, "head": -6, "L": [22, 112], "r": [-10, -10], "a": 118, "fa": [22, 2], "ba": [22, 14]},
			{"x": -10, "h": 77, "lean": 14, "bow": -5, "head": -8, "L": [24, 112], "r": [-10, -10], "a": 122, "fa": [24, 6], "ba": [24, 17]}),
		_grab("ledge_grab_03_grot", "By the spear: the point bites into the top of the edge and he hangs on the shaft with both hands.",
			{"x": -30, "h": 78, "lean": 4, "bow": -2, "R": [6, 113], "a": 1, "g": -10, "fa": [8, 28], "ba": [-6, 31]},
			{"x": -20, "h": 74, "lean": -14, "bow": -4, "R": [-3, 112], "a": 2, "fa": [27, 14], "ba": [20, 24]},
			{"x": -26, "h": 76, "lean": -2, "bow": -3, "head": 4, "R": [2, 112], "a": 2, "fa": [8, 28], "ba": [-4, 32]}),
		_grab("ledge_grab_04_tylem", "Turned out: he catches it, swings round under his hand and hangs with his back to the wall, the point on the opponent.",
			{"x": -9, "h": 79, "lean": 16, "bow": -2, "L": [23, 112], "r": [-12, -8], "a": 130, "grip": false, "fa": [-6, 31], "ba": [-14, 28]},
			{"x": 0, "h": 74, "yaw": 150, "lean": 2, "bow": -4, "L": [-8, 112], "r": [6, -6], "a": 30, "fa": [16, 20], "ba": [4, 30]},
			{"x": 1, "h": 75, "yaw": 180, "lean": 6, "bow": -3, "head": 4, "L": [-9, 112], "r": [10, -9], "a": 6, "fa": [13, 17], "ba": [-12, 28]}),
	]


## Out of the hang onto the top, down on his knees there and up into the guard at [param x].
static func _climb(id: String, notes: String, phases: Array, x: float, turned: Dictionary = {}, effects: Array = []) -> Dictionary:
	var flip: float = turned.get("flip", 0.0)
	var low: Dictionary = Kit.mix({"x": x, "h": TOP + 16, "lean": 34, "bow": -5.5, "head": 6, "r": [-7, -8], "a": 4 + flip, "g": 14, "grip": true, "f": [x + 13, TOP], "b": [x - 12, TOP]}, turned)
	var up: Dictionary = Kit.mix(Kit.guard(x, {"h": TOP + 30, "a": 10 + flip, "f": [x + 9, TOP], "b": [x - 9, TOP]}), turned)
	return Kit.seq(id, notes, phases + [[3, low, "out", "land"], [7, up]], {"start": HANG, "back": false, "effects": effects})


static func _climbs() -> Array[Dictionary]:
	var load: Dictionary = {"x": -7, "h": 73, "lean": 14, "bow": -5, "head": -4, "L": [21, 112], "r": [-10, -10], "a": 116, "fa": [21, 4], "ba": [21, 16]}
	return [
		_climb("ledge_climb_01_wslizg", "Slide: one pull and he is over the edge, down on one hip and sliding along the top.", [
			[3, load, "out"], [3, {"x": 2, "h": 108, "lean": 24, "bow": -3, "L": [12, 113], "r": [-10, -6], "a": 60, "fa": [6, 30], "ba": [-2, 32]}, "snap"],
			[4, {"x": 32, "h": 127, "lean": 26, "bow": -5, "L": [-8, 113], "r": [-8, -4], "a": 20, "fa": [28, 13], "ba": [-6, 14]}, "lin"]], 58),
		_climb("ledge_climb_02_salto", "Somersault: he pulls himself up past the edge and rolls over in the air onto the top.", [
			[3, load, "out"], [3, {"x": -2, "h": 116, "lean": 14, "bow": -2, "L": [16, 113], "r": [-6, 4], "a": 80, "fa": [3, 32], "ba": [-5, 32]}, "snap", "takeoff"],
			[7, Kit.mix(BALL, {"x": 28, "h": 158, "flip": 250, "a": 270}), "up"], [4, {"x": 40, "h": 141, "flip": 350, "a": 360, "lean": 20, "bow": -4, "fa": [10, 28], "ba": [-8, 28]}, "in"]], 42, {"flip": 360}),
		_climb("ledge_climb_03_wir", "Round the hand: his legs swing wide over the edge and he turns once over the top on one hand.", [
			[4, {"x": -10, "h": 76, "lean": 16, "bow": -3, "L": [24, 112], "r": [-10, -8], "a": 118, "fa": [-14, 28], "ba": [-22, 23]}, "out"],
			[4, {"x": 6, "h": 128, "lean": 44, "bow": -3, "head": 8, "L": [10, 114], "r": [-12, 2], "a": 40, "yaw": 40, "fa": [-20, 14], "ba": [-29, 6]}, "snap"],
			[5, {"x": 30, "h": 132, "lean": 34, "bow": -4, "yaw": 300, "l": [8, -10], "r": [10, -4], "a": 2, "fa": [20, 17], "ba": [-20, 17]}, "lin"]], 40, {"yaw": 360}),
		_climb("ledge_climb_04_blysk", "Flash: he draws himself together under the edge, and he is standing on it; a bolt hangs up the wall.", [
			[4, load, "out"], [2, {"x": -10, "h": 126, "lean": 14, "bow": -2, "l": [4, 12], "r": [4, 10], "a": 74, "fa": [2, 32], "ba": [-6, 32]}, "in"],
			[3, {"x": 24, "h": 146, "lean": 26, "bow": -4, "grip": true, "r": [-2, 2], "a": 34, "fa": [12, 22], "ba": [-10, 26]}, "out"]], 32, {}, [Kit.mix(FLASH, {"f": 4})]),
	]


## Out of the hang: the soles go up on the wall, both legs straight, [param air], and into the pose in the air, facing
## away from the wall.
static func _ledge_jump(id: String, notes: String, off: Dictionary, air: Array, turned: Dictionary, effects: Array = []) -> Dictionary:
	var end: Dictionary = Kit.mix({"x": -78, "h": 158, "yaw": 180, "lean": 14, "bow": -2, "head": 0, "r": [-3, -8], "a": 10 + float(turned.get("flip", 0.0)), "g": 14, "grip": true, "fa": [11, 21], "ba": [-9, 27]}, turned)
	return Kit.seq(id, notes, [[4, {"x": -7, "h": 77, "lean": 20, "bow": -6, "head": -6, "L": [21, 112], "r": [-10, -10], "a": 118, "fa": [21, 2], "ba": [21, 13]}, "out"], [2, off, "snap", "takeoff"]] + air + [[5, end, "in"]],
		{"start": HANG, "back": false, "effects": effects})


static func _ledge_jumps() -> Array[Dictionary]:
	var kick: Dictionary = {"x": -13, "h": 98, "lean": -14, "bow": -1, "head": -6, "l": [4, 14], "r": [2, 8], "a": 100, "fa": [27, 16], "ba": [25, 20]}
	return [
		_ledge_jump("ledge_jump_01_polobrot", "Half turn: a kick up off the wall, he turns round over it and the point comes down on the opponent.", kick, [
			[8, {"x": -64, "h": 164, "yaw": 180, "lean": 20, "bow": -4, "head": 4, "r": [4, 4], "a": 44, "grip": true, "fa": [15, 13], "ba": [-10, 26]}, "up", "apex"]], {}),
		_ledge_jump("ledge_jump_02_salto", "Backward somersault: his feet go over his head, the spear close to him.", Kit.mix(kick, {"lean": -24}), [
			[8, Kit.mix(BALL, {"x": -64, "h": 164, "flip": -300, "a": -270}), "up", "apex"]], {"yaw": 0, "flip": -360}),
		_ledge_jump("ledge_jump_03_sruba", "Screw: one and a half turns straight up off the wall, the spear upright against him.", kick, [
			[8, {"x": -64, "h": 166, "yaw": 480, "lean": 8, "bow": -3, "head": 2, "r": [5, 2], "a": 86, "g": 12, "grip": true, "fa": [6, 24], "ba": [0, 28]}, "up", "apex"]], {"yaw": 540}),
		_ledge_jump("ledge_jump_04_blysk", "Flash: folded up under the edge, and gone up over it; a bolt hangs where he went.", kick, [
			[3, {"x": -58, "h": 164, "yaw": 180, "lean": 16, "bow": -2, "head": -4, "r": [6, 12], "a": 66, "grip": true, "fa": [2, 32], "ba": [-10, 31]}, "out", "apex"],
			[4, {"x": -66, "h": 166, "lean": 20, "bow": -5, "r": [2, 4], "a": 40, "fa": [14, 14], "ba": [-5, 23]}, "out"]], {}, [Kit.mix(FLASH, {"f": 6})]),
	]
