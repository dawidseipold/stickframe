extends RefCounted
## Blue's jump to the side out of the guard and his jump out of the walk (#231), four ways each, both sides, for Dawid
## to pick from. The one out of the walk starts and ends in the picked walk, the spear on his shoulder. The markers
## takeoff, apex and land are where the game cuts them into state clips. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")
const Steps := preload("res://tools/variants/blue_steps.gd")
const Jumps := preload("res://tools/variants/blue_jumps.gd")

## How far the hips go: to the side, out of the walk.
const SIDE: float = 112.0
const WALK: float = 96.0
## Vaulting: where the point stands in the ground, and the hand from it along the shaft.
const VAULT: float = 40.0
const VAULT_HAND: float = 47.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _walking():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Coil, both legs straight, [param air], low on both legs, back up into the guard. [param turned]: whole turns made.
static func _aside(id: String, notes: String, coil: Dictionary, push: Dictionary, air: Array, turned: Dictionary = {}, effects: Array = []) -> Dictionary:
	var spun: float = turned.get("flip", 0.0)
	var touch: Dictionary = Kit.mix({"x": SIDE - 6, "h": 27, "lean": 20, "bow": -4, "f": [SIDE + 9, 0], "b": [SIDE - 14, 0]}, turned)
	var sink: Dictionary = Kit.mix({"x": SIDE, "h": 16, "lean": 32, "bow": -5.5, "head": 8, "r": [-7, -8], "a": 4.0 + spun, "g": 14, "f": [SIDE + 13, 0], "b": [SIDE - 12, 0]}, turned)
	return Kit.seq(id, notes, [
		[4, Kit.mix(Jumps.COIL, Kit.mix({"x": 3, "lean": 42}, coil)), "out"],
		[2, Kit.mix({"x": 17, "h": 29, "lean": 36, "bow": -2, "head": -6, "r": [2, -4], "a": 14, "f": [13, 0.6], "b": [2, 0.6]}, push), "snap", "takeoff"]]
		+ air + [[1, touch, "lin", "land"], [3, sink, "out"], [2, {}]], {"back": 7, "end_x": SIDE, "effects": effects})


static func _side() -> Array[Dictionary]:
	var reach: Dictionary = Kit.mix(Jumps.REACH, {"x": SIDE - 14, "h": 37, "lean": 22, "a": 20, "fa": [16, 26], "ba": [-6, 29]})
	return [
		_aside("jump_side_01_blysk", "Flash: down, and he is already at the top of the arc; a bolt draws the way there.", {"h": 14}, {"r": [8, 6], "a": 40, "g": 12}, [
			[3, {"x": 52, "h": 78, "lean": 38, "bow": -3, "head": -4, "r": [12, 5], "a": 30, "fa": [-15, 27], "ba": [-23, 22]}, "out", "apex"],
			[5, {"x": 74, "h": 80, "lean": 28, "bow": -5, "head": 6, "r": [4, -3], "a": 24, "fa": [15, 13], "ba": [-8, 22]}, "out"],
			[8, reach, "down"]], {}, [{"k": "bolt_dash", "f": 4, "len": 6, "size": 1.0}]),
		_aside("jump_side_02_sus", "Leap: long and flat, the back level, the legs straight behind him; then they come through under him.", {}, {"lean": 46, "a": 4}, [
			[7, {"x": 56, "h": 58, "lean": 62, "bow": -3, "head": -12, "r": [13, -3], "a": 2, "fa": [-27, 16], "ba": [-29, 9]}, "up", "apex"],
			[4, {"x": 76, "h": 57, "lean": 46, "bow": -6, "head": 0, "r": [4, -7], "fa": [12, 13], "ba": [-10, 18]}, "lin"],
			[6, Kit.mix(reach, {"h": 34, "lean": 28, "a": 6, "fa": [20, 23]}), "down"]]),
		_aside("jump_side_03_wiertlo", "Drill: laid out behind the point, one whole turn about his own spear.", {"a": 6}, {"lean": 48, "r": [10, 0], "a": 8}, [
			[5, {"x": 46, "h": 60, "lean": 66, "bow": -2, "head": -10, "r": [15, -2], "a": 6, "roll": 120, "fa": [-26, 18], "ba": [-29, 12]}, "out"],
			[6, {"x": 72, "h": 62, "lean": 60, "bow": -4, "a": 0, "roll": 300, "fa": [-14, 19], "ba": [-20, 16]}, "lin", "apex"],
			[6, Kit.mix(reach, {"roll": 360, "h": 34, "lean": 28, "a": 2, "fa": [18, 24]}), "down"]], {"roll": 360}),
		_aside("jump_side_04_salto", "Somersault: rolled up tight round the shaft, once over, and he opens for the ground.", {}, {"r": [6, 0], "a": 30}, [
			[5, {"x": 42, "h": 74, "flip": 110, "lean": 40, "bow": -7, "head": 14, "r": [8, -7], "a": 60, "fa": [15, 7], "ba": [11, 10]}, "out"],
			[6, {"x": 72, "h": 78, "flip": 275, "a": 180}, "lin", "apex"],
			[7, Kit.mix(reach, {"flip": 360, "a": 380}), "down"]], {"flip": 360}),
	]


## Out of the picked walk: onto the front foot, off it, [param air], down on the other foot and on into the walk.
static func _step_off(id: String, notes: String, push: Dictionary, air: Array, turned: Dictionary = {}, effects: Array = []) -> Dictionary:
	var held: Dictionary = Kit.mix(Stance.ON_SHOULDER, turned)
	var home: Dictionary = Steps._walking(WALK, turned)
	return Kit.seq(id, notes, [
		[5, Kit.mix({"x": 11, "h": 24, "lean": 20, "bow": -4, "head": 10, "f": [12, 0], "b": [-9, 2]}, push.get("load", {})), "io"],
		[3, Kit.mix({"x": 17, "h": 32, "lean": 12, "bow": -2, "head": 4, "f": [12, 0.6], "ba": [15, 14]}, push.get("off", {})), "snap", "takeoff"]]
		+ air + [
		[1, Kit.mix(held, {"x": WALK - 16, "h": 29, "lean": 10, "bow": -3, "head": 10, "fa": [-9, 27], "b": [WALK - 8, 0]}), "lin", "land"],
		[4, {"x": WALK - 10, "h": 22, "lean": 17, "bow": -4.5, "head": 14, "fa": [-9, 17]}, "out"],
		[5, {"x": WALK - 5, "h": 27, "lean": 11, "fa": [9, 23]}, "io"], [5, home, "io"]], {"start": Steps._walking(), "back": false, "effects": effects})


## The hand on the shaft at [param angle] over the point in the ground, for hips at [param x].
static func _vaulting(x: float, angle: float) -> Dictionary:
	var hand := Vector2(VAULT, 0.0) + Vector2.from_angle(deg_to_rad(angle)) * VAULT_HAND
	return {"x": x, "R": [hand.x - x, hand.y], "a": angle - 180.0}


static func _walking() -> Array[Dictionary]:
	var down: Dictionary = Kit.mix(Stance.ON_SHOULDER, {"x": WALK - 24, "h": 38, "lean": 10, "bow": -3, "head": 12, "ba": [11, 29], "fa": [-9, 28]})
	return [
		_step_off("jump_walk_01_blysk", "Flash: one step, gone, and he is up there, the spear still on his shoulder; he glides down into the walk.", {"load": {"h": 22, "lean": 26}}, [
			[3, {"x": 44, "h": 74, "lean": 14, "bow": -2, "head": 4, "fa": [-9, 30], "ba": [-3, 32], "l": [-6, -19]}, "out", "apex"],
			[5, {"x": 58, "h": 76, "lean": 10, "bow": -4, "head": 14, "ba": [13, 15], "fa": [-7, 27]}, "out"],
			[8, down, "down"]], {}, [{"k": "bolt_dash", "f": 5, "len": 6, "size": 1.0}]),
		_step_off("jump_walk_02_dlugi_krok", "Long step: a step that goes on through the air, the legs straight and wide apart, the spear stays on his shoulder.", {}, [
			[8, {"x": 50, "h": 57, "lean": 12, "bow": -3, "head": 8, "ba": [23, 21], "fa": [-22, 23], "l": [-8, -18]}, "up", "apex"],
			[3, {"x": 60, "h": 56}, "lin"], [6, Kit.mix(down, {"h": 35, "ba": [15, 27], "fa": [-14, 25]}), "down"]]),
		_step_off("jump_walk_03_tyczka", "Vault: the point goes into the ground ahead and he swings over the spear, pulls it out behind him and shoulders it.", {
			"load": Kit.mix({"x": 9, "h": 25}, {"r": [12, 2], "a": -30, "g": -11, "l": [6, -14]}), "off": Kit.mix({"h": 32, "lean": 8}, _vaulting(19, 122))}, [
			[4, Kit.mix(_vaulting(31, 104), {"h": 46, "lean": 0, "bow": -4, "head": 8, "fa": [12, 22], "ba": [20, 8]}), "out"],
			[4, Kit.mix(_vaulting(46, 86), {"h": 51, "lean": -10, "bow": -5, "head": 14, "fa": [23, 6], "ba": [25, 1]}), "lin"],
			[4, {"x": 60, "h": 58, "lean": 6, "bow": -4, "r": [-4, -4], "a": -128, "fa": [15, 20], "ba": [18, 14]}, "out", "apex"],
			[8, Kit.mix(down, {"a": -208}), "down"]], {"a": -208}),
		_step_off("jump_walk_04_obrot", "Turn: once round on the way up, the spear swings out wide and lands back on his shoulder.", {"load": {"yaw": -25}}, [
			[5, {"x": 40, "h": 62, "yaw": 150, "lean": 8, "bow": -3, "r": [13, 2], "a": 20, "l": [-8, -12], "ba": [9, 22], "fa": [-3, 30]}, "out"],
			[5, {"x": 58, "h": 68, "yaw": 300, "r": [12, 3], "a": 40, "ba": [11, 18], "fa": [-6, 27]}, "lin", "apex"],
			[7, Kit.mix(down, {"yaw": 360}), "down"]], {"yaw": 360}),
	]
