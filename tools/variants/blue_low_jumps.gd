extends RefCounted
## Blue's jump to the side out of the guard and his jump out of the walk (#231, picked by Dawid 2026-12-22), both sides.
## The one out of the walk starts and ends in the picked walk, the spear on his shoulder. The markers
## takeoff, apex and land are where the game cuts them into state clips. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")
const Steps := preload("res://tools/variants/blue_steps.gd")
const Jumps := preload("res://tools/variants/blue_jumps.gd")

## How far the hips go: to the side, out of the walk.
const SIDE: float = 112.0
const WALK: float = 96.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _walking():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Coil, both legs straight, flat through the air, low on both legs, back up into the guard. Current runs over him
## and the spear all the way (Dawid 2026-12-22).
static func _side() -> Array[Dictionary]:
	return [
		Kit.seq("jump_side_02_sus", "Leap: long and flat, the back level, the legs straight behind him; then they come through under him. Current runs over him and the spear.", [
			[4, Kit.mix(Jumps.COIL, {"x": 3, "lean": 42}), "out"],
			[2, {"x": 17, "h": 29, "lean": 46, "bow": -2, "head": -6, "r": [2, -4], "a": 4, "f": [13, 0.6], "b": [2, 0.6]}, "snap", "takeoff"],
			[7, {"x": 56, "h": 58, "lean": 62, "bow": -3, "head": -12, "r": [13, -3], "a": 2, "fa": [-27, 16], "ba": [-29, 9]}, "up", "apex"],
			[4, {"x": 76, "h": 57, "lean": 46, "bow": -6, "head": 0, "r": [4, -7], "fa": [12, 13], "ba": [-10, 18]}, "lin"],
			[6, Kit.mix(Jumps.REACH, {"x": SIDE - 14, "h": 34, "lean": 28, "a": 6, "fa": [20, 23], "ba": [-6, 29]}), "down"],
			[1, {"x": SIDE - 6, "h": 27, "lean": 20, "bow": -4, "f": [SIDE + 9, 0], "b": [SIDE - 14, 0]}, "lin", "land"],
			[3, {"x": SIDE, "h": 16, "lean": 32, "bow": -5.5, "head": 8, "r": [-7, -8], "a": 4, "g": 14, "f": [SIDE + 13, 0], "b": [SIDE - 12, 0]}, "out"], [2, {}]],
			{"back": 7, "end_x": SIDE, "effects": [{"k": "bolt_weapon", "f": 3, "len": 23}, {"k": "bolt_aura", "f": 4, "len": 20}]}),
	]


## Out of the picked walk: onto the front foot, off it in a flash (Dawid 2026-12-22), down on the other foot and on
## into the walk.
static func _walking() -> Array[Dictionary]:
	return [
		Kit.seq("jump_walk_02_dlugi_krok", "Long step: a step that goes on through the air in a flash, the legs straight and wide apart, the spear stays on his shoulder.", [
			[5, {"x": 11, "h": 22, "lean": 24, "bow": -4, "head": 10, "f": [12, 0], "b": [-9, 2]}, "io"],
			[2, {"x": 18, "h": 32, "lean": 14, "bow": -2, "head": 4, "f": [12, 0.6], "ba": [15, 14]}, "snap", "takeoff"],
			[4, {"x": 52, "h": 57, "lean": 12, "bow": -3, "head": 8, "ba": [23, 21], "fa": [-22, 23], "l": [-8, -18]}, "out", "apex"],
			[5, {"x": 62, "h": 56}, "lin"],
			[6, Kit.mix(Stance.ON_SHOULDER, {"x": WALK - 24, "h": 35, "lean": 10, "bow": -3, "head": 12, "ba": [15, 27], "fa": [-14, 25]}), "down"],
			[1, {"x": WALK - 16, "h": 29, "head": 10, "fa": [-9, 27], "b": [WALK - 8, 0]}, "lin", "land"],
			[4, {"x": WALK - 10, "h": 22, "lean": 17, "bow": -4.5, "head": 14, "fa": [-9, 17]}, "out"],
			[5, {"x": WALK - 5, "h": 27, "lean": 11, "fa": [9, 23]}, "io"], [5, Steps._walking(WALK), "io"]],
			{"start": Steps._walking(), "back": false, "effects": [{"k": "bolt_dash", "f": 5, "len": 7, "size": 1.0}]}),
	]
