extends RefCounted
## Red's blow from over the head (#43; down + attack, wanted for red only, Dawid 2026-12-15). No v44 clip exists, so all
## ten of each pool are new. The sword is seen over his head for a moment before it falls: that is what the opponent
## reads. Light ones land in 9-12 ticks, heavy ones in 14-20. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

## The sword over the head in both hands, the body stretched under it.
const TOP: Dictionary = {"h": 29, "lean": -10, "bow": 1, "head": 28, "r": [-1, 19], "a": 118, "l": [-2, 18]}
## The blow has fallen: hips low, back round, the point at the ground just ahead.
const DOWN: Dictionary = {"h": 15, "lean": 54, "bow": -5, "head": 14, "r": [16, -7], "a": -10, "l": [11, -8]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_light() + _heavy())


static func _quick(id: String, notes: String, phases: Array, effects: Array, x: float = 0.0) -> Dictionary:
	return Red.stand(id, notes, phases, x, 13, {"effects": effects, "fire": 0.55, "trail": false})


static func _slow(id: String, notes: String, phases: Array, effects: Array, x: float = 0.0) -> Dictionary:
	return Red.stand(id, notes, phases, x, 15, {"effects": effects, "fire": 0.7, "trail": false})


static func _light() -> Array[Dictionary]:
	return [
		_quick("attack_over_light_01_topor", "Axe: the sword goes up in both hands and comes down like an axe on a block, one step into it.", [
			[5, Kit.mix(TOP, {"x": 0, "f": [9, 0], "b": [-8, 0]}), "out"], [2, {"a": 124, "h": 30}],
			[3, Kit.mix(DOWN, {"x": 9, "f": [24, 0], "b": [-9, 0]}), "hit"], [5, {"h": 14}, "out"], [2, {}]], [Red.slash(7, 4, 4)]),
		_quick("attack_over_light_02_odchyl", "Bow: he bends back until the sword hangs down behind him, and the whole body whips it over.", [
			[6, {"x": -4, "h": 22, "lean": -32, "bow": 2, "head": 34, "r": [-7, 16], "a": 182, "l": [-5, 16], "f": [9, 0], "b": [-13, 0]}, "out"],
			[4, Kit.mix(DOWN, {"x": 11, "f": [25, 0], "b": [-13, 0]}), "hit"], [5, {"h": 14}, "out"], [2, {}]], [Red.slash(6, 5, 5, 1.15)]),
		_quick("attack_over_light_03_obrot", "Turn: he spins on the spot, the sword climbs through the turn and falls out of it.", [
			[4, {"x": 0, "h": 21, "lean": 12, "bow": -2, "head": 20, "yaw": 100, "r": [-13, 4], "a": 160, "l": Red.FREE_HAND, "f": [9, 0], "b": [-7, 0]}, "in"],
			[4, Kit.mix(TOP, {"x": 4, "yaw": 345, "r": [-2, 19], "a": 112, "f": [12, 0], "b": [-5, 3]}), "lin"],
			[3, Kit.mix(DOWN, {"x": 13, "yaw": 360, "f": [28, 0], "b": [-8, 0]}), "hit"], [5, {"h": 14}, "out"], [2, {}]], [Red.slash(1, 6, 3, 0.8), Red.slash(8, 4, 5, 1.1)]),
		_quick("attack_over_light_04_podskok", "Hop: a short hop onto the opponent, he and the sword land together.", [
			[3, {"x": 0, "h": 19, "lean": 18, "bow": -3, "head": 26, "r": [2, 10], "a": 120, "l": [1, 9], "f": [9, 0], "b": [-8, 0]}, "out"],
			[4, Kit.mix(TOP, {"x": 10, "h": 41, "a": 136, "fa": [10, 17], "ba": [-9, 21]}), "out"],
			[3, Kit.mix(DOWN, {"x": 22, "f": [36, 0], "b": [4, 0]}), "hit"], [6, {"h": 14}, "out"], [2, {}]], [Red.slash(7, 4, 6, 1.1), Red.burst(10, 0.5, 3, [66, 5])], 8),
		_quick("attack_over_light_05_tupniecie", "Stamp: the knee goes up with the sword, the foot and the blade hit the ground at once.", [
			[5, Kit.mix(TOP, {"x": -2, "h": 28, "lean": -16, "a": 128, "fa": [13, 9], "b": [-6, 0]}), "out"], [2, {"h": 29, "a": 134}],
			[3, Kit.mix(DOWN, {"x": 12, "h": 14, "f": [28, 0], "b": [-10, 0]}), "hit"], [5, {}, "out"], [2, {}]], [Red.slash(7, 4, 7), Red.flames(10, 26, 0.55, 2)]),
		_quick("attack_over_light_06_mlynek", "Mill: once round from the wrist beside him, and out of that swing over the top.", [
			[2, {"x": 0, "h": 25, "lean": 2, "r": [6, 9], "a": 60, "l": Red.FREE_HAND, "f": [9, 0], "b": [-8, 0]}],
			[4, {"x": 2, "h": 24, "lean": 6, "r": [4, 10], "a": -150}, "lin"],
			[2, Kit.mix(TOP, {"x": 4, "a": -238, "f": [12, 0]}), "out"],
			[3, Kit.mix(DOWN, {"x": 13, "a": -370, "f": [28, 0], "b": [-7, 0]}), "hit"], [5, {"h": 14}, "out"], [2, {}]], [Red.slash(1, 5, 7, 0.85), Red.slash(8, 4, 8, 1.15)]),
		_quick("attack_over_light_07_dobicie", "Stab down: the sword turned over, both hands on the handle, the point straight down into someone on the ground.", [
			[5, {"x": 2, "h": 30, "lean": -4, "bow": 1, "head": 34, "r": [9, 19], "a": 268, "l": [6, 19], "f": [10, 0], "b": [-6, 3]}, "out"], [2, {"h": 31}],
			[2, {"x": 8, "h": 14, "lean": 36, "bow": -5, "head": 20, "r": [15, 7], "a": 270, "l": [12, 9], "f": [16, 0], "b": [-14, 0]}, "hit"], [6, {"h": 13}, "out"], [2, {}]], [Red.burst(9, 0.85, 5, [36, 6])]),
		_quick("attack_over_light_08_w_tyl", "Back step: he hops away from the opponent and chops down at the place where he has just stood.", [
			[3, {"x": -3, "h": 19, "lean": 10, "bow": -3, "head": 24, "r": [2, 10], "a": 118, "l": [1, 9], "f": [8, 0], "b": [-10, 0]}, "out"],
			[4, Kit.mix(TOP, {"x": -17, "h": 35, "lean": -4, "a": 128, "fa": [13, 19], "ba": [-6, 25]}), "out"],
			[3, Kit.mix(DOWN, {"x": -20, "f": [-3, 0], "b": [-41, 0]}), "hit"], [6, {"h": 14}, "out"], [2, {}]], [Red.slash(7, 4, 4, 1.15)], -24),
		_quick("attack_over_light_09_fala", "Wave: the chop throws the burning crescent off the blade, low over the ground.", [
			[5, Kit.mix(TOP, {"x": -2, "a": 142, "lean": -16, "f": [8, 0], "b": [-11, 0]}), "out"], [2, {"a": 150}],
			[3, Kit.mix(DOWN, {"x": 10, "f": [25, 0], "b": [-10, 0]}), "hit"], [6, {"h": 14}, "out"], [2, {}]], [{"k": "blaze_wave", "f": 7, "len": 4, "angle": 0, "seed": 6}]),
		_quick("attack_over_light_10_przyklek", "Down on the knee: from his toes straight down onto one knee, all his weight on the blade.", [
			[5, Kit.mix(TOP, {"x": 1, "h": 31, "lean": -6, "a": 98, "f": [6, 3], "b": [-4, 3]}), "out"], [2, {"h": 32}],
			[3, Kit.mix(DOWN, {"x": 5, "h": 12, "lean": 48, "f": [18, 0], "b": [-13, 0]}), "hit"], [6, {"h": 11}, "out"], [2, {}]], [Red.slash(7, 4, 9, 1.05), Red.pillar(10, 52, 0.55, 3)]),
	]


static func _heavy() -> Array[Dictionary]:
	return [
		_slow("attack_over_heavy_01_gilotyna", "Guillotine: a high jump, a moment still in the air with the sword behind his back, then everything falls at once.", [
			[5, {"x": -2, "h": 13, "lean": 34, "bow": -4, "head": 26, "r": [-4, 6], "a": 148, "l": [4, 6], "f": [9, 0], "b": [-10, 0]}, "out"],
			[6, {"x": 14, "h": 66, "lean": -20, "bow": 3, "head": 26, "r": [-6, 17], "a": 172, "l": [-4, 17], "fa": [14, 14], "ba": [-13, 18]}, "out"], [2, {"h": 67, "x": 17}],
			[3, Kit.mix(DOWN, {"x": 27, "h": 13, "f": [42, 0], "b": [6, 0]}), "hit"], [8, {"ring": 3.0}, "out"], [3, {}]], [Red.slash(13, 5, 4, 1.4), Red.flames(16, 62, 1.1, 2), Red.burst(16, 0.9, 3, [74, 6])], 14),
		_slow("attack_over_heavy_02_salto_w_tyl", "Backflip first: he goes over backwards to make room, and out of the landing leaps in with the blow.", [
			[4, {"x": 0, "h": 14, "lean": 22, "bow": -4, "head": 26, "r": [-4, 4], "a": 130, "l": [6, 2], "f": [8, 0], "b": [-8, 0]}, "out"],
			[5, {"x": -14, "h": 62, "lean": 10, "bow": -4, "head": 22, "flip": -215, "r": [6, 13], "a": 118, "fa": [14, 9], "ba": [9, 14]}, "lin"],
			[4, {"x": -26, "h": 15, "lean": 28, "bow": -4, "flip": -360, "r": [-4, 10], "a": 150, "l": [2, 10], "f": [-14, 0], "b": [-39, 0]}, "down"],
			[4, Kit.mix(TOP, {"x": -8, "h": 40, "lean": -14, "a": 160, "fa": [12, 16], "ba": [-12, 20]}), "out"],
			[3, Kit.mix(DOWN, {"x": 12, "h": 14, "f": [28, 0], "b": [-9, 0]}), "hit"], [7, {"ring": 3.0}, "out"], [2, {}]], [Red.slash(4, 8, 3, 0.9), Red.slash(17, 5, 5, 1.35), Red.pillar(20, 60, 1.0, 4)], 4),
		_slow("attack_over_heavy_03_dwa_razy", "Twice: the first blow bounces off the ground in a burst of fire, he rides it up and brings the second down harder.", [
			[5, Kit.mix(TOP, {"x": 0, "a": 126, "f": [9, 0], "b": [-8, 0]}), "out"],
			[3, Kit.mix(DOWN, {"x": 9, "f": [24, 0], "b": [-9, 0]}), "hit"],
			[5, Kit.mix(TOP, {"x": 18, "h": 44, "lean": -16, "a": 156, "fa": [12, 16], "ba": [-11, 20]}), "out"], [1, {}],
			[3, Kit.mix(DOWN, {"x": 32, "h": 13, "f": [47, 0], "b": [12, 0]}), "hit"], [8, {"ring": 3.0}, "out"], [3, {}]], [Red.slash(5, 4, 4), Red.burst(8, 0.8, 2, [54, 6]), Red.slash(14, 5, 6, 1.4), Red.pillar(17, 78, 1.1, 5)], 18),
		_slow("attack_over_heavy_04_meteor", "Meteor: high up, the sword turned over, and he comes down on its point; the fire is thrown out both ways.", [
			[5, {"x": 0, "h": 12, "lean": 28, "bow": -4, "head": 28, "r": [2, 6], "a": 104, "l": [4, 5], "f": [9, 0], "b": [-9, 0]}, "out"],
			[7, {"x": 12, "h": 70, "lean": 4, "bow": -2, "head": 26, "r": [8, 18], "a": 268, "l": [5, 18], "fa": [6, 14], "ba": [-9, 15]}, "out"], [2, {"h": 71}],
			[3, {"x": 16, "h": 17, "lean": 40, "bow": -5, "head": 20, "r": [13, 6], "a": 270, "l": [10, 8], "f": [27, 0], "b": [-3, 0]}, "hit"], [8, {"h": 14, "ring": 2.0}, "out"], [4, {}]],
			[Red.burst(17, 1.2, 5, [42, 6]), Red.pillar(17, 42, 1.0, 4), Red.pillar(20, 74, 0.8, 2), Red.pillar(20, 8, 0.8, 7)], 14),
		_slow("attack_over_heavy_05_sruba", "Screw: he turns once round himself on the way up and the sword falls out of the turn.", [
			[5, {"x": -1, "h": 14, "lean": 32, "bow": -4, "head": 24, "yaw": -20, "r": [-13, -2], "a": 180, "l": [8, -8], "f": [9, 0], "b": [-10, 0]}, "out"],
			[5, {"x": 12, "h": 48, "lean": 4, "bow": 0, "head": 22, "yaw": 230, "r": [-13, 12], "a": 142, "l": Red.FREE_HAND, "fa": [7, 22], "ba": [-8, 23]}, "out"],
			[3, Kit.mix(TOP, {"x": 18, "h": 54, "lean": -14, "yaw": 360, "a": 156, "fa": [12, 15], "ba": [-10, 20]})],
			[3, Kit.mix(DOWN, {"x": 30, "h": 13, "f": [45, 0], "b": [9, 0]}), "hit"], [8, {"ring": 3.0}, "out"], [3, {}]], [Red.slash(5, 7, 3, 1.1), Red.slash(13, 5, 5, 1.4), Red.flames(16, 66, 0.9, 4)], 16),
		_slow("attack_over_heavy_06_wielkie_kolo", "Great circle: he lets the sword swing down past his legs and right round behind him, and steps in under it as it comes over.", [
			[3, {"x": 0, "h": 25, "lean": 6, "r": [12, 4], "a": 40, "l": Red.FREE_HAND, "f": [9, 0], "b": [-9, 0]}],
			[4, {"x": 2, "h": 24, "lean": 20, "bow": -3, "head": 20, "r": [2, -4], "a": -112, "f": [13, 0]}, "in"],
			[4, {"x": 6, "h": 28, "lean": -14, "bow": 1, "head": 26, "r": [-9, 15], "a": -206, "f": [18, 3], "b": [-9, 0]}, "lin"],
			[4, Kit.mix(DOWN, {"x": 22, "h": 13, "a": -370, "f": [38, 0], "b": [-2, 0]}), "hit"], [8, {"ring": 3.0}, "out"], [3, {}]], [Red.slash(2, 9, 3, 1.1), Red.slash(11, 5, 7, 1.5), Red.pillar(15, 70, 1.0, 5)], 10),
		_slow("attack_over_heavy_07_pozoga", "Blaze: a plain great blow, and the ground burns far ahead of the blade.", [
			[7, Kit.mix(TOP, {"x": -3, "h": 27, "lean": -18, "a": 150, "f": [8, 0], "b": [-13, 0]}), "out"], [4, {"a": 156, "h": 28}],
			[3, Kit.mix(DOWN, {"x": 13, "h": 13, "f": [30, 0], "b": [-13, 0]}), "hit"], [10, {"ring": 3.0}, "out"], [4, {}]], [Red.slash(11, 4, 4, 1.35), Red.flames(14, 54, 1.6, 2), Red.burst(14, 0.8, 3, [60, 6])]),
		_slow("attack_over_heavy_08_na_kolana", "To his knees: he falls onto both knees with the sword, three columns of fire go up one behind the other.", [
			[7, Kit.mix(TOP, {"x": 0, "h": 31, "lean": -14, "a": 134, "f": [6, 3], "b": [-6, 3]}), "out"], [3, {"h": 32, "a": 140}],
			[3, Kit.mix(DOWN, {"x": 8, "h": 10, "lean": 46, "a": -8, "f": [3, 0], "b": [-12, 0]}), "hit"], [12, {"ring": 3.0}, "out"], [3, {}]], [Red.slash(10, 4, 6, 1.3), Red.pillar(13, 48, 0.9, 2), Red.pillar(16, 78, 1.2, 3), Red.pillar(19, 114, 1.5, 5)], 2),
		_slow("attack_over_heavy_09_z_buta", "Boot: the sword sticks in the ground, he stamps on its back and the fire shoots out from under it.", [
			[5, Kit.mix(TOP, {"x": 0, "a": 130, "f": [9, 0], "b": [-8, 0]}), "out"],
			[3, Kit.mix(DOWN, {"x": 8, "f": [20, 0], "b": [-10, 0]}), "hit"],
			[4, {"x": 11, "h": 25, "lean": 26, "bow": -4, "head": 24, "r": [15, -13], "a": -16, "l": [-10, 6], "fa": [16, 8], "b": [-3, 0]}, "out"],
			[2, {"x": 16, "h": 18, "lean": 34, "r": [13, -9], "a": -12, "fa": [21, 14], "b": [-3, 0]}, "hit"], [10, {"ring": 2.0}, "out"], [2, {}]], [Red.slash(5, 4, 4, 1.2), Red.flames(14, 58, 1.2, 6), Red.pillar(14, 62, 1.3, 4)], 4),
		_slow("attack_over_heavy_10_wyrok", "Sentence: the sword stands over his head, catches fire up there, and only then comes down.", [
			[5, Kit.mix(TOP, {"x": -1, "h": 28, "lean": -8, "a": 96, "f": [9, 0], "b": [-9, 0]}), "out"], [6, {"h": 30, "a": 100, "ring": 2.0}],
			[3, {"h": 28, "lean": -20, "a": 148, "r": [-5, 18], "l": [-4, 18]}, "out"],
			[3, Kit.mix(DOWN, {"x": 15, "h": 12, "f": [32, 0], "b": [-10, 0]}), "hit"], [10, {"ring": 3.0}, "out"], [3, {}]], [Red.burst(6, 1.0, 4, [-2, 98]), Red.slash(14, 5, 5, 1.6), Red.pillar(17, 66, 1.7, 5)], 4),
	]
