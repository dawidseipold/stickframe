extends RefCounted
## Red's attacks out of the run (#43), ten each: a light one that runs on, a heavy one that ends in a brake.
## They start in the first drawing of the v44 run and keep its speed (about 8 pixels a tick); the two Dawid picked, light
## no. 3 and heavy no. 5, start in the run he picked (red_moving.gd) and keep that one's speed. Both sides.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Moving := preload("res://tools/variants/red_moving.gd")

## The foot planted under him, the sword still dragging: every one of them pushes off from here.
const PUSH: Dictionary = {"x": 30, "h": 17, "lean": 54, "bow": -3, "head": 20, "r": [-18, -5], "a": 199, "f": [36, 0], "b": [6, 9]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_light() + _heavy())


## The new fire of these moves instead of the plain trail.
static func _fire(effects: Array, lick: float = 0.55) -> Dictionary:
	return {"effects": effects, "fire": lick, "trail": false}


static func _light() -> Array[Dictionary]:
	return [
		Red.run_on("attack_run_light_01_podciecie", "Rip: the dragged sword is torn up from the ground through him, its weight lifts him off his feet and swings on over his head behind him.", [
			[4, PUSH],
			[3, {"x": 58, "h": 27, "lean": 14, "bow": 1, "head": 6, "r": [13, 12], "a": 412, "f": [36, 3], "b": [76, 10]}, "hit"],
			[4, {"x": 92, "h": 31, "lean": 4, "bow": 1, "head": 14, "r": [2, 19], "a": 458, "fa": [-14, 19], "ba": [15, 17]}, "out"],
			[5, {"x": 134, "h": 17, "lean": 44, "bow": -3, "head": 22, "r": [-15, 4], "a": 530, "fa": [-22, 7], "b": [142, 0]}, "lin"]], 180, 5, _fire([Red.slash(4, 5, 4)])),
		Red.run_on("attack_run_light_02_obrot", "Turn: he throws his back round, the sword comes after him in one flat ring and he runs on out of the turn.", [
			[4, PUSH],
			[3, {"x": 56, "h": 28, "lean": 16, "bow": -1, "head": 10, "yaw": 110, "r": [-19, -3], "a": 186, "fa": [9, 20], "ba": [-9, 22]}, "in"],
			[2, {"x": 74, "h": 29, "lean": 10, "yaw": 205, "a": 182}, "hit"],
			[5, {"x": 116, "h": 19, "lean": 40, "bow": -3, "head": 20, "yaw": 360, "r": [-18, -7], "a": 196, "fa": [-20, 10], "b": [124, 0]}, "out"]], 162, 5, _fire([Red.slash(4, 8, 3)])),
		Red.run_on("attack_run_light_03_pchniecie", "Lunge: the sword comes over the shoulder, he throws himself flat after its point and lands running.", [
			[4, Kit.mix(PUSH, {"x": 38, "h": 19, "lean": 40, "r": [-9, 11], "a": 122, "grip": true, "f": [21, 0.6], "ba": [11, 9]})],
			[3, {"x": 64, "h": 20, "lean": 40, "bow": -4, "head": 22, "r": [-9, -4], "a": 8, "fa": [-20, 14], "ba": [15, 11]}, "in"],
			[2, {"x": 94, "h": 24, "lean": 74, "bow": -1, "head": 10, "r": [19, 3], "a": 0, "fa": [-26, 8], "ba": [-19, 18]}, "hit"],
			[5, {"x": 140, "h": 22, "lean": 72, "bow": -2, "head": 14, "r": [17, 0], "a": -4, "fa": [12, 13], "ba": [-27, 7]}, "lin"]], 206, 7,
			Kit.mix({"start": Moving.stride()}, _fire([{"k": "blaze_lance", "f": 9, "len": 6, "angle": 0}]))),
		Red.run_on("attack_run_light_04_salto", "Somersault: a low roll in the air over his own sword, which comes down in front of him with his whole weight.", [
			[4, PUSH],
			[5, {"x": 74, "h": 52, "lean": 30, "bow": -5, "head": 24, "flip": 170, "r": [10, 12], "a": 118, "fa": [15, 9], "ba": [11, 14]}, "lin"],
			[4, {"x": 110, "h": 27, "lean": 40, "bow": -4, "head": 16, "flip": 360, "r": [16, 3], "a": 6, "f": [122, 0], "ba": [-14, 16]}, "hit"],
			[3, {"x": 126, "h": 18, "lean": 58, "r": [13, -7], "a": -10, "b": [108, 6]}, "out"]], 172, 7, _fire([Red.slash(5, 9, 6)])),
		Red.run_on("attack_run_light_05_mlynek", "Mill: he runs on, the sword goes round twice beside him like a wheel.", [
			[4, Kit.mix(PUSH, {"h": 19, "lean": 40, "r": [-8, 6], "a": 150})],
			[4, {"x": 64, "h": 22, "lean": 36, "bow": -3, "head": 16, "r": [14, 2], "a": -60, "l": Red.FREE_HAND, "fa": [-14, 17], "b": [76, 0]}, "hit"],
			[4, {"x": 98, "h": 23, "lean": 34, "r": [6, 3], "a": -290, "f": [110, 0], "ba": [-17, 14]}, "lin"],
			[4, {"x": 130, "h": 20, "lean": 44, "r": [14, 0], "a": -420, "fa": [-15, 15], "b": [142, 0]}, "hit"]], 172, 5, _fire([Red.slash(4, 5, 7), Red.slash(11, 6, 8, 1.1)])),
		Red.run_on("attack_run_light_06_kolano", "Knee: he takes off with the knee first, the sword comes after it over the shoulder and he lands running.", [
			[4, PUSH],
			[3, {"x": 58, "h": 33, "lean": 2, "bow": -2, "head": 20, "r": [-15, -4], "a": 196, "l": [-8, 6], "fa": [16, 8], "ba": [-14, 21]}, "hit"],
			[3, {"x": 84, "h": 36, "lean": 10, "r": [-4, 17], "a": 128, "fa": [15, 12]}, "out"],
			[3, {"x": 110, "h": 20, "lean": 50, "bow": -4, "head": 14, "r": [17, -3], "a": -6, "f": [124, 0], "ba": [-19, 13]}, "hit"]], 158, 7, _fire([Red.burst(7, 0.7, 5, [92, 36]), Red.slash(10, 4, 4)])),
		Red.run_on("attack_run_light_07_fala", "Wave: the drag of the run goes into the swing, the crescent leaves the blade and flies on ahead of him.", [
			[4, PUSH],
			[3, {"x": 58, "h": 22, "lean": 26, "bow": -1, "head": 12, "r": [17, 6], "a": 396, "l": [-14, 1], "f": [70, 0], "b": [36, 4]}, "hit"],
			[4, {"x": 92, "h": 22, "lean": 24, "r": [10, 14], "a": 430, "fa": [-16, 15], "b": [104, 0]}, "out"],
			[4, {"x": 124, "h": 18, "lean": 48, "bow": -3, "r": [-10, 8], "a": 510, "f": [136, 0], "ba": [-17, 12]}, "lin"]], 166, 5, _fire([{"k": "blaze_wave", "f": 4, "len": 4, "angle": 4, "seed": 6}])),
		Red.run_on("attack_run_light_08_swider", "Drill: he throws himself flat after the point and turns round his own sword in the air.", [
			[4, Kit.mix(PUSH, {"h": 19, "lean": 40, "r": [-9, 8], "a": 120})],
			[3, {"x": 54, "h": 24, "lean": 60, "bow": -4, "head": 18, "r": [2, 0], "a": 6, "fa": [-10, 17], "ba": [-18, 14]}, "in"],
			[7, {"x": 116, "h": 27, "lean": 78, "bow": -1, "head": 8, "r": [19, 1], "a": 0, "roll": 540, "fa": [-26, 5], "ba": [-25, 9]}, "hit"],
			[4, {"x": 146, "h": 17, "lean": 62, "bow": -4, "r": [12, -2], "a": -6, "roll": 720, "f": [160, 0], "ba": [-22, 9]}, "lin"]], 192, 6, _fire([{"k": "blaze_lance", "f": 12, "len": 7, "angle": 0, "size": 1.1, "seed": 2}, Red.slash(5, 8, 5)])),
		Red.run_on("attack_run_light_09_z_barku", "Off the shoulder: one long stride, the sword falls over the shoulder in front of him and swings on past his hip.", [
			[4, Kit.mix(PUSH, {"h": 21, "lean": 26, "r": [-7, 13], "a": 142})],
			[3, {"x": 58, "h": 18, "lean": 50, "bow": -4, "head": 12, "r": [18, -2], "a": -6, "l": [-13, 2], "f": [74, 0], "b": [34, 3]}, "hit"],
			[4, {"x": 92, "h": 27, "lean": 30, "r": [0, -2], "a": -118, "fa": [-12, 17], "b": [106, 0]}, "lin"],
			[4, {"x": 126, "h": 18, "lean": 56, "r": [-16, -8], "a": -164, "f": [138, 0], "ba": [-17, 12]}, "out"]], 168, 5, _fire([Red.slash(4, 6, 4, 1.05)])),
		Red.run_on("attack_run_light_10_gwiazda", "Cartwheel: over his hands without stopping, the sword draws the whole wheel with him.", [
			[4, Kit.mix(PUSH, {"h": 18, "lean": 50, "r": [-6, 2], "a": 160})],
			[4, {"x": 66, "h": 56, "lean": 20, "bow": -2, "head": 16, "flip": 150, "r": [15, 8], "a": 95, "l": [8, 12], "fa": [15, 18], "ba": [-14, 18]}, "lin"],
			[4, {"x": 100, "h": 40, "lean": 24, "flip": 330, "r": [18, 2], "a": 30, "fa": [12, 20], "ba": [-15, 16]}, "hit"],
			[3, {"x": 124, "h": 18, "lean": 54, "bow": -3, "flip": 360, "r": [14, -5], "a": -4, "f": [138, 0]}, "out"]], 168, 6, _fire([Red.slash(4, 10, 6, 0.95)])),
	]


static func _heavy() -> Array[Dictionary]:
	var brake: Callable = func(id: String, notes: String, phases: Array, past: Dictionary, x: float, more: Dictionary = {}) -> Dictionary:
		return Red.stand(id, notes, phases + [[8, Kit.mix(past, {"ring": 3.0}), "out"], [4, {}]], x, 14, Kit.mix(Kit.mix({"start": Red.RUN}, _fire([], 0.7)), more))
	return [
		brake.call("attack_run_heavy_01_z_gory", "From above: he jumps with the sword drawn far back over his head, hangs, and drives it down with both hands.", [
			[5, Kit.mix(PUSH, {"x": 38, "h": 15, "f": [46, 0], "b": [30, 0]})],
			[8, {"x": 92, "h": 52, "lean": -14, "bow": 4, "head": 14, "r": [-7, 17], "a": 158, "fa": [13, 14], "ba": [-13, 18]}, "up"],
			[3, {"x": 104, "h": 53, "lean": -10, "a": 164}],
			[3, {"x": 132, "h": 15, "lean": 58, "bow": -5, "head": 8, "r": [17, -7], "a": -9, "f": [146, 0], "b": [110, 0]}, "hit"]],
			{"x": 150, "h": 15, "f": [165, 0], "b": [128, 0]}, 152, {"effects": [Red.slash(16, 5, 4, 1.35), Red.flames(19, 168, 1.0, 2)]}),
		brake.call("attack_run_heavy_02_dwa_obroty", "Two turns: the first flat and low, the second wider and off the ground, and the sword is let down into the brake.", [
			[4, PUSH],
			[3, {"x": 54, "h": 23, "lean": 24, "bow": -2, "head": 10, "yaw": 130, "r": [-18, -7], "a": 190, "f": [40, 0], "b": [66, 5]}, "in"],
			[2, {"x": 68, "h": 25, "lean": 14, "yaw": 210, "a": 184}, "hit"],
			[5, {"x": 98, "h": 38, "lean": 12, "yaw": 440, "r": [-19, 0], "a": 180, "fa": [9, 18], "ba": [-10, 20]}, "lin"],
			[3, {"x": 118, "h": 32, "lean": 14, "yaw": 566, "a": 182}, "hit"],
			[4, {"x": 142, "h": 17, "lean": 30, "yaw": 720, "r": [-17, -6], "a": 194, "f": [160, 0], "b": [124, 0]}, "out"]],
			{"x": 160, "h": 16, "lean": 24, "f": [178, 0], "b": [140, 0]}, 162, {"effects": [Red.slash(4, 6, 3), Red.slash(11, 9, 5, 1.3)]}),
		brake.call("attack_run_heavy_03_wslizg", "Slide: down on his back leg under the opponent, the sword trailing, then the whole body stands up into one cut from the ground to the sky.", [
			[4, PUSH],
			[8, {"x": 92, "h": 11, "lean": -24, "bow": 2, "head": 26, "r": [-17, 3], "a": 184, "f": [117, 0], "b": [84, 0]}, "out"],
			[4, {"x": 116, "h": 17, "lean": 30, "bow": -4, "head": 14, "r": [-17, -8], "a": 203, "f": [128, 0], "b": [102, 0]}],
			[3, {"x": 130, "h": 38, "lean": -6, "bow": 3, "head": 14, "r": [7, 18], "a": 438, "fa": [6, 27], "ba": [-10, 25]}, "hit"],
			[5, {"x": 136, "h": 43, "lean": -10, "a": 456, "fa": [9, 21], "ba": [-8, 25]}, "out"],
			[4, {"x": 142, "h": 27, "lean": 2, "r": [3, 14], "a": 460, "f": [151, 0], "b": [133, 0]}, "down"]],
			{"x": 144, "h": 20, "lean": 10, "f": [153, 0], "b": [133, 0], "r": [2, 4], "a": 470}, 144, {"effects": [Red.slash(12, 8, 4, 1.4), Red.pillar(18, 150, 0.9, 3)]}),
		brake.call("attack_run_heavy_04_mlyn", "Mill: the sword comes over the shoulder into the ground, its swing pulls him on into the air and round once more, harder.", [
			[4, Kit.mix(PUSH, {"h": 20, "lean": 20, "r": [-7, 16], "a": 128})],
			[3, {"x": 58, "h": 17, "lean": 52, "bow": -4, "head": 10, "r": [18, -3], "a": -8, "f": [70, 0], "b": [38, 4]}, "hit"],
			[4, {"x": 86, "h": 42, "lean": 50, "bow": -4, "head": 16, "r": [-8, -17], "a": -140, "fa": [-14, 20], "ba": [6, 18]}, "lin"],
			[4, {"x": 112, "h": 52, "lean": -8, "bow": 3, "head": 12, "r": [-6, 18], "a": -218, "fa": [14, 14], "ba": [-11, 19]}, "out"],
			[3, {"x": 142, "h": 14, "lean": 60, "bow": -5, "head": 8, "r": [17, -8], "a": -368, "f": [156, 0], "b": [118, 0]}, "hit"]],
			{"x": 162, "h": 14, "f": [177, 0], "b": [138, 0]}, 164, {"effects": [Red.slash(4, 5, 7), Red.slash(8, 7, 8, 1.1), Red.slash(15, 5, 9, 1.4), Red.pillar(18, 190, 1.0, 5)]}),
		brake.call("attack_run_heavy_05_szarza", "Charge: the run goes straight into the point, he slides behind it on both feet and the lance of fire shoots out.", [
			[5, Kit.mix(PUSH, {"x": 46, "h": 18, "lean": 44, "r": [-10, -3], "a": 164, "fa": [-20, 14], "ba": [14, 9]})],
			[4, {"x": 80, "h": 17, "lean": 50, "bow": -4, "head": 20, "r": [-9, -3], "a": 4, "grip": true, "g": -5, "fa": [16, 12], "ba": [-20, 12]}, "in"],
			[2, {"x": 104, "h": 17, "lean": 64, "bow": -4, "head": 16, "r": [19, 2], "a": 0, "f": [122, 0], "b": [76, 0]}, "hit"],
			[6, {"x": 134, "h": 15, "f": [152, 0], "b": [106, 0]}, "out"]],
			{"x": 142, "h": 15, "f": [160, 0], "b": [114, 0]}, 142, {"start": Moving.stride(), "effects": [{"k": "blaze_lance", "f": 11, "len": 9, "angle": 0, "size": 1.6, "seed": 3}, Red.burst(11, 0.9, 4, [168, 24])]}),
		brake.call("attack_run_heavy_06_taran", "Ram: the shoulder goes in with the whole run behind it, and while the opponent flies the sword is torn up under him.", [
			[4, PUSH],
			[4, {"x": 70, "h": 18, "lean": 50, "bow": -5, "head": 24, "r": [-17, -6], "a": 199, "l": [6, -10], "f": [88, 0], "b": [48, 0]}, "hit"],
			[4, {"x": 94, "h": 14, "lean": 40, "bow": -4, "r": [-17, -7], "a": 202, "f": [110, 0], "b": [76, 0]}, "out"],
			[3, {"x": 114, "h": 34, "lean": -4, "bow": 2, "head": 14, "r": [10, 16], "a": 424, "l": [-14, 0], "fa": [8, 25], "ba": [-10, 24]}, "hit"],
			[5, {"x": 126, "h": 18, "lean": 12, "bow": -2, "r": [3, 18], "a": 460, "f": [140, 0], "b": [110, 0]}, "out"]],
			{"x": 132, "h": 18, "f": [146, 0], "b": [116, 0]}, 132, {"effects": [Red.burst(8, 1.0, 9, [94, 30]), Red.slash(12, 6, 4, 1.45), Red.flames(14, 112, 0.8, 2)]}),
		brake.call("attack_run_heavy_07_smiglo", "Rotor: he jumps out of the run under the spinning sword and brings it down out of the last round.", [
			[4, Kit.mix(PUSH, {"h": 16, "r": [-8, 8], "a": 160})],
			[4, {"x": 64, "h": 42, "lean": 4, "bow": 0, "head": 26, "r": [2, 20], "a": -80, "l": Red.FREE_HAND, "fa": [10, 20], "ba": [-10, 22]}, "hit"],
			[4, {"x": 92, "h": 52, "lean": -4, "a": -440, "fa": [12, 17], "ba": [-9, 21]}, "lin"],
			[2, {"x": 104, "h": 50, "lean": -12, "r": [-4, 18], "a": -570}, "lin"],
			[3, {"x": 124, "h": 14, "lean": 58, "bow": -5, "head": 8, "r": [17, -8], "a": -729, "l": [12, -8], "f": [139, 0], "b": [102, 0]}, "hit"]],
			{"x": 142, "h": 14, "f": [157, 0], "b": [120, 0]}, 144, {"effects": [Red.slash(4, 5, 7, 1.0), Red.slash(9, 5, 8, 1.2), Red.slash(14, 5, 9, 1.4), Red.pillar(17, 172, 1.0, 5)]}),
		brake.call("attack_run_heavy_08_kosa", "Scythe: down on his knees in a slide, a whole turn with the sword flat over the ground.", [
			[4, PUSH],
			[4, {"x": 70, "h": 12, "lean": 20, "bow": -4, "head": 22, "yaw": 20, "r": [-17, -5], "a": 188, "l": [8, -9], "f": [84, 0], "b": [56, 0]}, "out"],
			[4, {"x": 100, "h": 11, "lean": 18, "yaw": 200, "r": [-19, -5], "a": 183, "l": Red.FREE_HAND, "f": [112, 0], "b": [90, 0]}, "hit"],
			[5, {"x": 130, "h": 12, "lean": 24, "yaw": 390, "a": 186, "f": [146, 0], "b": [116, 0]}, "lin"],
			[4, {"x": 148, "h": 13, "lean": 14, "yaw": 560, "a": 182, "f": [160, 0], "b": [138, 0]}, "hit"],
			[4, {"x": 158, "h": 15, "lean": 28, "yaw": 720, "a": 192, "f": [174, 0], "b": [142, 0]}, "out"]],
			{"x": 162, "h": 15, "f": [178, 0], "b": [146, 0]}, 164, {"effects": [Red.slash(8, 7, 3, 1.2), Red.slash(16, 8, 5, 1.4), Red.flames(13, 120, 0.7, 2)]}),
		brake.call("attack_run_heavy_09_fala", "Great wave: he plants the front foot, the run stops in it and everything goes into the crescent.", [
			[5, Kit.mix(PUSH, {"x": 40, "h": 16, "f": [50, 0], "b": [20, 5]})],
			[4, {"x": 72, "h": 14, "lean": 30, "bow": -4, "head": 20, "r": [-18, -5], "a": 200, "l": [9, -9], "f": [92, 0], "b": [48, 0]}, "out"],
			[3, {"x": 88, "h": 27, "lean": 6, "bow": 1, "head": 16, "r": [15, 10], "a": 400, "l": [-14, -2], "f": [102, 0], "b": [66, 0]}, "hit"],
			[5, {"x": 98, "h": 26, "lean": -6, "r": [6, 18], "a": 440, "f": [112, 0], "b": [76, 0]}, "out"]],
			{"x": 102, "h": 24, "f": [116, 0], "b": [82, 0]}, 102, {"effects": [{"k": "blaze_wave", "f": 9, "len": 4, "angle": 8, "seed": 3, "size": 1.7}, Red.flames(12, 104, 0.9, 5)]}),
		brake.call("attack_run_heavy_10_meteor", "Meteor: out of the run high into the air and down on the point, the fire runs out of the hole.", [
			[5, Kit.mix(PUSH, {"x": 38, "h": 15, "r": [-6, 4], "a": 150, "f": [46, 0], "b": [30, 0]})],
			[8, {"x": 96, "h": 66, "lean": 6, "bow": -2, "head": 24, "r": [8, 18], "a": 266, "l": [5, 18], "fa": [7, 14], "ba": [-10, 15]}, "up"],
			[2, {"x": 106, "h": 67}],
			[3, {"x": 124, "h": 17, "lean": 40, "bow": -5, "head": 20, "r": [13, 6], "a": 268, "l": [10, 8], "f": [136, 0], "b": [104, 0]}, "hit"]],
			{"x": 126, "h": 14, "f": [137, 0], "b": [105, 0]}, 126, {"effects": [Red.burst(18, 1.1, 5, [152, 6]), Red.pillar(18, 154, 0.9, 4), Red.pillar(21, 184, 1.2, 2), Red.pillar(24, 222, 1.5, 7)]}),
	]
