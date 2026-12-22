extends RefCounted
## Blue's heavy attacks in the air (#231), in the manner of the light ones Dawid picked (blue_light_air.gd:
## Wir, Łuk, Śmigło, Salto): turns, long arcs, spinning spears and rolls. A heavy one gathers deeper and
## hangs for a moment, turns twice where a light one turns once, then the blow is just as fast,
## carries on further and takes longer to come back from. Ice and lightning are bigger than in the light
## ones, still not in every move; lightning that strikes comes from the sky onto the point. The ones he picked
## in five directions, to the right and as "<id>_lewo" to the left with the spear in the same
## hand. Key format: variant_kit.gd. In a flip the spear's angle on screen is a - flip.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Air := preload("res://tools/variants/blue_light_air.gd")
const Heavy := preload("res://tools/variants/blue_heavy_ground.gd")

## Ticks from the last pose back to the pose in the air.
const BACK: int = 12
const TUCK: Dictionary = Air.TUCK
const COIL: Dictionary = Air.COIL
const FLAT: Dictionary = Air.FLAT
const RISE: Dictionary = Air.RISE
const UNDER: Dictionary = Air.UNDER
const REACH: Dictionary = Air.REACH
const OVER: Dictionary = Air.OVER
const DIVE: Dictionary = Air.DIVE
const PERCH: Dictionary = Air.PERCH
const STAB: Dictionary = Air.STAB


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _diagonal_up() + _up() + _diagonal_down() + _down():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## The phases, then the blow rings out ([param past] on top), he hangs in it for a moment and gathers himself.
static func _move(id: String, notes: String, phases: Array, effects: Array = [], past: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[6, Kit.mix(past, {"ring": 3.0}), "out"], [4, {}]],
		{"start": Kit.AIR, "back": BACK, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _crystal(at: int, x: float, height: float, size: float = 0.55, seed: int = 1) -> Dictionary:
	return Heavy._ice("ice_crystal", at, {"air": [x, height]}, size, seed)


## A bolt from the sky onto the point at [[param x], [param height]], landing on tick [param at].
static func _sky(at: int, x: float, height: float, size: float = 1.1, seed: int = 1) -> Dictionary:
	return {"k": "bolt_point", "f": at - 2, "to": [x, height], "turn": 0.0, "size": size, "seed": seed}


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_air_side_heavy_01_wielki_wir", "Great whirl: two level turns, the second faster with the spear at full length, and it stops dead on the point; ice bursts there.", [
			[7, Kit.mix(COIL, {"yaw": -60, "lean": 4, "bow": -3}), "out"], [3, {}],
			[7, Kit.mix(TUCK, {"lean": 10, "r": [14, -3], "a": 2, "yaw": 300}), "in"],
			[5, {"x": 3, "r": [18, -1], "yaw": 640, "fa": [12, 16], "ba": [-14, 20]}, "hit"],
			[3, Kit.mix(FLAT, {"x": 8, "yaw": 720}), "hit"]],
			[Heavy._charge(6, 18), _crystal(24, 92, 98, 0.58, 3)]),
	]


static func _diagonal_up() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_up_heavy_06_rozdarcie", "Rip: from behind his feet the blade tears a half circle up past the target, hangs, and stabs back into it.", [
			[8, Kit.mix(TUCK, {"h": 83, "lean": 32, "r": [4, -13], "a": -96, "g": 10}), "out"], [4, {"a": -102}],
			[5, {"x": 3, "h": 89, "lean": -14, "bow": 5, "r": [13, 13], "a": 80, "fa": [15, 18], "ba": [-19, 25]}, "hit"], [3, {"a": 90}, "out"],
			[4, {"x": -1, "h": 84, "lean": 8, "bow": -3, "r": [-10, -7], "a": 44, "fa": [14, 9], "ba": [6, 13]}, "out"], [2, {}],
			[3, Kit.mix(RISE, {"x": 6, "h": 90}), "hit"]]),
	]


static func _up() -> Array[Dictionary]:
	return [
		_move("attack_air_up_heavy_05_korona", "Crown: the spear draws two circles over his head, sparks along it, and stands up out of them.", [
			[7, {"h": 84, "lean": 0, "r": [4, 16], "a": 40, "g": 7, "fa": [14, 11], "ba": [4, 16]}, "out"], [2, {}],
			[6, {"h": 85, "r": [3, 18], "a": 330, "fa": [8, 20], "ba": [-10, 24]}, "hit"],
			[5, {"h": 86, "a": 620, "fa": [-8, 24], "ba": [10, 18]}, "hit"],
			[4, Kit.mix(UNDER, {"r": [7, 0], "a": 804, "g": 11}), "out"], [2, {}],
			[3, Kit.mix(REACH, {"h": 91, "a": 810}), "hit"]],
			[Heavy._charge(6, 24), Light._bolt(29, 1.0, 5)]),
	]


static func _diagonal_down() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_down_heavy_07_grad", "Hail: three quick stabs down the slope, a breath, and the fourth goes all the way.", [
			[7, OVER, "out"], [3, {}],
			[2, Kit.mix(DIVE, {"x": 1, "h": 86, "lean": 26, "r": [18, -2], "a": -26, "fa": [15, 14], "ba": [-20, 20]}), "hit"], [3, {"lean": 8, "r": [-4, 5], "a": -36}],
			[2, {"x": 2, "h": 85, "lean": 32, "r": [17, -8], "a": -46, "fa": [-16, 22], "ba": [14, 15]}, "hit"], [3, {"lean": 8, "r": [-4, 7], "a": -46}],
			[2, {"x": 4, "h": 84, "lean": 34, "r": [15, -12], "a": -58, "fa": [15, 14], "ba": [-20, 19]}, "hit"], [6, Kit.mix(OVER, {"x": 0, "h": 89}), "out"], [2, {}],
			[3, Kit.mix(DIVE, {"x": 9, "h": 80}), "hit"]]),
	]


static func _down() -> Array[Dictionary]:
	return [
		_move("attack_air_down_heavy_02_grom", "Thunder: he hangs high over the spear, everything drops into the point and the sky drops with it.", [
			[8, Kit.mix(PERCH, {"h": 91}), "out"], [6, {"h": 92}],
			[3, Kit.mix(STAB, {"h": 80}), "hit"], [3, {"h": 78}, "out"]],
			[_sky(17, 18, 38, 1.3, 2)]),
	]
