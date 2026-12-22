extends RefCounted
## Blue's light attacks in the air (#231), in the manner of the ground attacks Dawid picked (Młynek, Kolec,
## Kolano, Wir): the butt end and the blade taking turns, knees driven into the blow, whole turns. The ones
## he picked: straight ahead, diagonally up, up, diagonally down and down, to the right and as
## "<id>_lewo" to the left with the spear in the same hand. The clip stays at one height, the game moves
## him, so the legs carry the motion: gathered for the wind-up, thrown open by the blow. No
## ice on the ground (the clip can't know how far down it is), only crystals in the air at the point.
## Key format: variant_kit.gd. In a flip the spear's angle on screen is a - flip.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")

## Ticks from the last pose back to the pose in the air.
const BACK: int = 8
## Both knees up, body rolled in.
const TUCK: Dictionary = {"lean": 20, "bow": -5, "fa": [14, 7], "ba": [7, 10]}
## Drawn back for a thrust ahead, legs gathered.
const COIL: Dictionary = {"x": -4, "lean": -6, "bow": 2, "head": 0, "r": [-16, -6], "a": 2, "g": 15, "fa": [15, 12], "ba": [6, 17]}
## Thrown open behind a thrust ahead: front knee up, back leg kicked away.
const FLAT: Dictionary = {"x": 6, "lean": 36, "bow": -2, "head": -14, "r": [19, 1], "a": 0, "g": 12, "fa": [15, 13], "ba": [-28, 15]}
## One line at forty-five degrees up.
const RISE: Dictionary = {"x": 3, "h": 87, "lean": 24, "bow": 1, "head": -14, "r": [16, 13], "a": 46, "g": 12, "fa": [-5, 32], "ba": [-19, 25]}
## Wound up under the spear, point up.
const UNDER: Dictionary = {"h": 82, "lean": 18, "bow": -5, "head": -6, "r": [8, -9], "a": 86, "g": 12, "fa": [14, 7], "ba": [7, 10]}
## Stretched from the toes to a point straight up.
const REACH: Dictionary = {"h": 88, "lean": -4, "bow": 2, "head": -10, "r": [5, 21], "a": 90, "g": 12, "fa": [4, 32], "ba": [-6, 30]}
## Drawn back up along a slope that points down.
const OVER: Dictionary = {"x": -3, "h": 87, "lean": -10, "bow": 3, "head": 4, "r": [-9, 9], "a": -38, "g": 14, "fa": [15, 9], "ba": [6, 13]}
## Body and spear down the slope, legs thrown up behind.
const DIVE: Dictionary = {"x": 5, "h": 82, "lean": 50, "bow": -3, "head": -12, "r": [18, -10], "a": -44, "g": 12, "fa": [-9, 25], "ba": [-29, 11]}
## High over a spear that points straight down.
const PERCH: Dictionary = {"h": 88, "lean": -4, "bow": 3, "head": 6, "r": [8, 17], "a": -88, "g": -11, "fa": [14, 8], "ba": [6, 11]}
## Driven straight down, the legs split over it.
const STAB: Dictionary = {"h": 81, "lean": 22, "bow": -4, "head": 6, "r": [11, -6], "a": -90, "g": -11, "fa": [16, 13], "ba": [-24, 17]}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _diagonal_up() + _up() + _diagonal_down() + _down():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## The phases, then the blow rings out ([param past] on top) and he gathers himself again.
static func _move(id: String, notes: String, phases: Array, effects: Array = [], past: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[5, Kit.mix(past, {"ring": 2.0}), "out"]],
		{"start": Kit.AIR, "back": BACK, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _crystal(at: int, x: float, height: float, size: float = 0.32, seed: int = 1) -> Dictionary:
	return Light._ice("ice_crystal", at, {"air": [x, height]}, size, seed)


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_air_side_light_04_wir", "Whirl: one level turn with the knees in, the blade cuts all the way round and stops on the point, where ice breaks out.", [
			[3, Kit.mix(COIL, {"yaw": -45}), "out"],
			[6, Kit.mix(TUCK, {"lean": 10, "r": [16, -3], "a": 2, "yaw": 300}), "in"],
			[3, Kit.mix(FLAT, {"yaw": 360}), "hit"]],
			[Light._charge(3, 10), _crystal(11, 88, 98, 0.34, 4)]),
	]


static func _diagonal_up() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_up_light_05_wir", "Whirl: a tucked turn that opens upwards.", [
			[3, Kit.mix(TUCK, {"r": [10, -6], "a": 6, "g": 11, "yaw": -45}), "out"],
			[6, {"r": [15, -2], "a": 14, "yaw": 300, "lean": 10}, "in"],
			[3, Kit.mix(RISE, {"yaw": 360}), "hit"]],
			[Light._charge(3, 10)]),
	]


static func _up() -> Array[Dictionary]:
	return [
		_move("attack_air_up_light_05_luk", "Arc: the blade starts under his feet, passes in front and is thrown overhead, his back bends after it.", [
			[4, Kit.mix(UNDER, {"lean": 30, "r": [10, -11], "a": -40, "g": 10}), "out"],
			[4, Kit.mix(REACH, {"lean": -12, "bow": 5, "r": [3, 21], "a": 96, "fa": [14, 26], "ba": [-14, 27]}), "hit"]], [], {"a": 114, "lean": -16}),
	]


static func _diagonal_down() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_down_light_10_smiglo", "Propeller: the spear spins in front of him, stops on the slope and goes in.", [
			[3, {"h": 86, "lean": -4, "r": [4, 6], "a": 90, "g": 8, "fa": [14, 11], "ba": [4, 16]}, "out"],
			[4, {"x": 2, "lean": 14, "r": [15, 0], "a": -150, "fa": [6, 20], "ba": [-12, 23]}, "hit"],
			[4, Kit.mix(OVER, {"x": 0, "a": -396, "g": 12}), "lin"],
			[2, Kit.mix(DIVE, {"a": -404}), "hit"]],
			[Light._bolt(13, 0.6, 6)]),
	]


static func _down() -> Array[Dictionary]:
	return [
		_move("attack_air_down_light_05_salto", "Somersault: a roll forward that ends in the stab.", [
			[3, Kit.mix(TUCK, {"r": [6, 6], "a": 40, "g": 10}), "out"],
			[4, Kit.mix(TUCK, {"h": 88, "flip": 150, "r": [7, 6], "a": 140, "g": 0}), "in"],
			[3, {"flip": 300, "r": [8, 14], "a": 220, "g": -10}, "lin"],
			[2, Kit.mix(STAB, {"flip": 360, "a": 270}), "hit"]]),
	]
