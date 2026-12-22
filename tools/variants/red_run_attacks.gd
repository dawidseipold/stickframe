extends RefCounted
## Red's attacks out of the run (#43), four each: a light one that runs on, a heavy one that ends in a brake.
## They start in the first drawing of his run and keep its speed (about 8 pixels a tick). Both sides.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

## The foot planted under him, the sword still dragging: every one of them pushes off from here.
const PUSH: Dictionary = {"x": 30, "h": 17, "lean": 54, "bow": -3, "head": 20, "r": [-18, -5], "a": 199, "f": [36, 0], "b": [6, 9]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_light() + _heavy())


static func _light() -> Array[Dictionary]:
	return [
		Red.run_on("attack_run_light_01_podciecie", "Rip: the dragged sword is torn up from the ground through him, its weight lifts him off his feet and swings on over his head behind him.", [
			[4, PUSH],
			[3, {"x": 58, "h": 27, "lean": 14, "bow": 1, "head": 6, "r": [13, 12], "a": 412, "f": [36, 3], "b": [76, 10]}, "hit"],
			[4, {"x": 92, "h": 31, "lean": 4, "bow": 1, "head": 14, "r": [2, 19], "a": 458, "fa": [-14, 19], "ba": [15, 17]}, "out"],
			[5, {"x": 134, "h": 17, "lean": 44, "bow": -3, "head": 22, "r": [-15, 4], "a": 530, "fa": [-22, 7], "b": [142, 0]}, "lin"]], 180),
		Red.run_on("attack_run_light_02_obrot", "Turn: he throws his back round, the sword comes after him in one flat ring and he runs on out of the turn.", [
			[4, PUSH],
			[3, {"x": 56, "h": 28, "lean": 16, "bow": -1, "head": 10, "yaw": 110, "r": [-19, -3], "a": 186, "fa": [9, 20], "ba": [-9, 22]}, "in"],
			[2, {"x": 74, "h": 29, "lean": 10, "yaw": 205, "a": 182}, "hit"],
			[5, {"x": 116, "h": 19, "lean": 40, "bow": -3, "head": 20, "yaw": 360, "r": [-18, -7], "a": 196, "fa": [-20, 10], "b": [124, 0]}, "out"]], 162),
		Red.run_on("attack_run_light_03_pchniecie", "Lunge: the sword comes over the shoulder, he throws himself flat after its point and lands running.", [
			[4, Kit.mix(PUSH, {"h": 19, "lean": 36, "r": [-9, 11], "a": 122})],
			[3, {"x": 54, "h": 20, "lean": 40, "bow": -4, "head": 22, "r": [-9, -4], "a": 8, "f": [38, 2], "b": [66, 8]}, "in"],
			[2, {"x": 84, "h": 24, "lean": 74, "bow": -1, "head": 10, "r": [19, 3], "a": 0, "fa": [-26, 8], "ba": [-19, 18]}, "hit"],
			[5, {"x": 128, "h": 22, "lean": 70, "bow": -2, "head": 14, "r": [17, 0], "a": -4, "fa": [-27, 7], "ba": [12, 16]}, "lin"]], 184, 7),
		Red.run_on("attack_run_light_04_salto", "Somersault: a low roll in the air over his own sword, which comes down in front of him with his whole weight.", [
			[4, PUSH],
			[5, {"x": 74, "h": 52, "lean": 30, "bow": -5, "head": 24, "flip": 170, "r": [10, 12], "a": 118, "fa": [15, 9], "ba": [11, 14]}, "lin"],
			[4, {"x": 110, "h": 27, "lean": 40, "bow": -4, "head": 16, "flip": 360, "r": [16, 3], "a": 6, "f": [122, 0], "ba": [-14, 16]}, "hit"],
			[3, {"x": 126, "h": 18, "lean": 58, "r": [13, -7], "a": -10, "b": [108, 6]}, "out"]], 172, 7),
	]


static func _heavy() -> Array[Dictionary]:
	var brake: Callable = func(id: String, notes: String, phases: Array, past: Dictionary, x: float, more: Dictionary = {}) -> Dictionary:
		return Red.stand(id, notes, phases + [[8, Kit.mix(past, {"ring": 3.0}), "out"], [4, {}]], x, 14, Kit.mix({"start": Red.RUN}, more))
	return [
		brake.call("attack_run_heavy_01_z_gory", "From above: he jumps with the sword drawn far back over his head, hangs, and drives it down with both hands.", [
			[5, Kit.mix(PUSH, {"x": 38, "h": 15, "f": [46, 0], "b": [30, 0]})],
			[8, {"x": 92, "h": 52, "lean": -14, "bow": 4, "head": 14, "r": [-7, 17], "a": 158, "fa": [13, 14], "ba": [-13, 18]}, "up"],
			[3, {"x": 104, "h": 53, "lean": -10, "a": 164}],
			[3, {"x": 132, "h": 15, "lean": 58, "bow": -5, "head": 8, "r": [17, -7], "a": -9, "f": [146, 0], "b": [110, 0]}, "hit"]],
			{"x": 150, "h": 15, "f": [165, 0], "b": [128, 0]}, 152),
		brake.call("attack_run_heavy_02_dwa_obroty", "Two turns: the first flat and low, the second wider and off the ground, and the sword is let down into the brake.", [
			[4, PUSH],
			[3, {"x": 54, "h": 23, "lean": 24, "bow": -2, "head": 10, "yaw": 130, "r": [-18, -7], "a": 190, "f": [40, 0], "b": [66, 5]}, "in"],
			[2, {"x": 68, "h": 25, "lean": 14, "yaw": 210, "a": 184}, "hit"],
			[5, {"x": 98, "h": 38, "lean": 12, "yaw": 440, "r": [-19, 0], "a": 180, "fa": [9, 18], "ba": [-10, 20]}, "lin"],
			[3, {"x": 118, "h": 32, "lean": 14, "yaw": 566, "a": 182}, "hit"],
			[4, {"x": 142, "h": 17, "lean": 30, "yaw": 720, "r": [-17, -6], "a": 194, "f": [160, 0], "b": [124, 0]}, "out"]],
			{"x": 160, "h": 16, "lean": 24, "f": [178, 0], "b": [140, 0]}, 162),
		brake.call("attack_run_heavy_03_wslizg", "Slide: down on his back leg under the opponent, the sword trailing, then the whole body stands up into one cut from the ground to the sky.", [
			[4, PUSH],
			[8, {"x": 92, "h": 11, "lean": -24, "bow": 2, "head": 26, "r": [-17, 3], "a": 184, "f": [117, 0], "b": [84, 0]}, "out"],
			[4, {"x": 116, "h": 17, "lean": 30, "bow": -4, "head": 14, "r": [-17, -8], "a": 203, "f": [128, 0], "b": [102, 0]}],
			[3, {"x": 130, "h": 38, "lean": -6, "bow": 3, "head": 14, "r": [7, 18], "a": 438, "fa": [6, 27], "ba": [-10, 25]}, "hit"],
			[5, {"x": 136, "h": 43, "lean": -10, "a": 456, "fa": [9, 21], "ba": [-8, 25]}, "out"],
			[4, {"x": 142, "h": 27, "lean": 2, "r": [3, 14], "a": 460, "f": [151, 0], "b": [133, 0]}, "down"]],
			{"x": 144, "h": 20, "lean": 10, "f": [153, 0], "b": [133, 0], "r": [2, 4], "a": 470}, 144),
		brake.call("attack_run_heavy_04_mlyn", "Mill: the sword comes over the shoulder into the ground, its swing pulls him on into the air and round once more, harder.", [
			[4, Kit.mix(PUSH, {"h": 20, "lean": 20, "r": [-7, 16], "a": 128})],
			[3, {"x": 58, "h": 17, "lean": 52, "bow": -4, "head": 10, "r": [18, -3], "a": -8, "f": [70, 0], "b": [38, 4]}, "hit"],
			[4, {"x": 86, "h": 42, "lean": 50, "bow": -4, "head": 16, "r": [-8, -17], "a": -140, "fa": [-14, 20], "ba": [6, 18]}, "lin"],
			[4, {"x": 112, "h": 52, "lean": -8, "bow": 3, "head": 12, "r": [-6, 18], "a": -218, "fa": [14, 14], "ba": [-11, 19]}, "out"],
			[3, {"x": 142, "h": 14, "lean": 60, "bow": -5, "head": 8, "r": [17, -8], "a": -368, "f": [156, 0], "b": [118, 0]}, "hit"]],
			{"x": 162, "h": 14, "f": [177, 0], "b": [138, 0]}, 164),
	]
