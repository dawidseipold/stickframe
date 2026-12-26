extends RefCounted
## Red's heavy attacks from standing on the ground (#43, Dawid 2026-12-22: about ten in a pool with the old v44 clips).
## No. 1 and 2 of a pool are the v44 clips; the new ones start at 3. A heavy one lands in 10-16 ticks, with the whole
## body thrown after the sword, and stays in its end for a moment: the weight has to be stopped. Both sides.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

const LICK: float = 0.7
const BACK: int = 15


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_side() + _diag() + _up())


static func _move(id: String, notes: String, phases: Array, effects: Array, x: float = 0.0, more: Dictionary = {}) -> Dictionary:
	return Red.stand(id, notes, phases, x, BACK, Kit.mix({"effects": effects, "fire": LICK, "trail": false}, more))


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_side_heavy_03_z_gory", "From above: a short leap with the sword far behind his back, both hands drive it into the ground and the flames run on.", [
			[4, {"x": -2, "h": 16, "lean": 26, "bow": -4, "head": 24, "r": [-6, 8], "a": 150, "l": [4, 8], "f": [10, 0], "b": [-10, 0]}, "out"],
			[5, {"x": 16, "h": 44, "lean": -16, "bow": 3, "head": 22, "r": [-6, 17], "a": 166, "l": [-4, 17], "fa": [13, 15], "ba": [-12, 19]}, "out"],
			[3, {"x": 32, "h": 15, "lean": 58, "bow": -5, "head": 10, "r": [17, -7], "a": -9, "l": [12, -7], "f": [47, 0], "b": [8, 0]}, "hit"],
			[7, {"x": 36, "h": 14, "ring": 3.0}, "out"], [4, {}]], [Red.slash(9, 5, 4, 1.25), Red.flames(12, 62, 1.0, 2)], 20),
		_move("attack_side_heavy_04_dwa_obroty", "Two turns: a low ring at the knees, then a wider one off the ground at the chest.", [
			[4, {"x": -2, "h": 20, "lean": 26, "bow": -3, "head": 16, "yaw": 24, "r": [-17, -7], "a": 192, "l": [8, -10], "f": [13, 0], "b": [-9, 0]}, "out"],
			[3, {"x": 12, "h": 20, "lean": 22, "bow": -2, "yaw": 190, "r": [-18, -6], "a": 189, "l": Red.FREE_HAND, "f": [22, 0], "b": [4, 3]}, "hit"],
			[4, {"x": 26, "h": 34, "lean": 14, "yaw": 420, "r": [-19, 0], "a": 182, "fa": [8, 20], "ba": [-9, 21]}, "lin"],
			[3, {"x": 38, "h": 32, "lean": 12, "yaw": 552, "a": 181}, "hit"],
			[5, {"x": 50, "h": 17, "lean": 30, "bow": -3, "yaw": 720, "r": [-17, -6], "a": 194, "f": [66, 0], "b": [32, 0]}, "out"],
			[4, {"x": 53, "ring": 2.0}]], [Red.slash(4, 5, 3), Red.slash(10, 7, 5, 1.3)], 34),
		_move("attack_side_heavy_05_salto", "Somersault: head over heels after his own sword, the blade splits the ground and fire comes out of the crack.", [
			[4, {"x": 0, "h": 15, "lean": 36, "bow": -4, "head": 24, "r": [-12, -4], "a": 176, "l": [8, -6], "f": [10, 0], "b": [-9, 0]}, "out"],
			[5, {"x": 20, "h": 48, "lean": 30, "bow": -5, "head": 24, "flip": 175, "r": [9, 13], "a": 126, "l": [6, 13], "fa": [14, 9], "ba": [10, 14]}, "out"],
			[4, {"x": 40, "h": 17, "lean": 54, "bow": -5, "head": 12, "flip": 360, "r": [17, -5], "a": -10, "l": [12, -6], "f": [54, 0], "b": [18, 0]}, "hit"],
			[7, {"x": 43, "h": 15, "ring": 3.0}, "out"], [4, {}]], [Red.slash(8, 6, 6, 1.2), Red.pillar(13, 86, 0.95, 4)], 28),
		_move("attack_side_heavy_06_z_ziemi", "Off the ground: the sword scrapes a furrow behind him, then the hips turn and it is torn up through everything ahead.", [
			[5, {"x": -4, "h": 15, "lean": 42, "bow": -4, "head": 24, "r": [-17, -5], "a": 197, "l": [9, -9], "f": [12, 0], "b": [-17, 0]}, "out"],
			[5, {"x": 16, "h": 15, "lean": 46, "bow": -5, "head": 18, "r": [-18, -5], "a": 198, "f": [31, 0], "b": [-9, 0]}, "in"],
			[3, {"x": 30, "h": 28, "lean": 4, "bow": 1, "head": 16, "r": [13, 13], "a": 412, "l": [-14, -2], "f": [44, 0], "b": [11, 0]}, "hit"],
			[7, {"x": 33, "h": 29, "lean": -8, "r": [4, 19], "a": 446}, "out"], [4, {}]], [{"k": "blaze_wave", "f": 10, "len": 4, "angle": 10, "seed": 3, "size": 1.35}, Red.flames(11, 34, 0.7, 5)], 18),
		_move("attack_side_heavy_07_szarza", "Charge: the point ahead, the whole body behind it, one long push over the ground and a great lance of fire at its end.", [
			[6, {"x": -8, "h": 15, "lean": 2, "bow": -2, "head": 26, "r": [-13, -3], "a": 2, "grip": true, "g": -5, "f": [10, 0], "b": [-20, 0]}, "out"],
			[4, {"x": 30, "h": 18, "lean": 58, "bow": -4, "head": 18, "r": [4, -3], "a": 0, "f": [44, 4], "b": [8, 0]}, "in"],
			[2, {"x": 48, "h": 17, "lean": 62, "bow": -4, "head": 16, "r": [19, 2], "a": 0, "f": [66, 0], "b": [20, 0]}, "hit"],
			[7, {"x": 54, "h": 16, "f": [71, 0], "b": [27, 0], "ring": 2.5}, "out"], [4, {}]], [{"k": "blaze_lance", "f": 11, "len": 8, "angle": 0, "size": 1.5, "seed": 3}, Red.burst(12, 0.8, 4, [108, 24])], 38),
		_move("attack_side_heavy_08_mlyn", "Mill: the sword goes round three times over the shoulder, a step with every turn, faster and faster, the last one into the ground.", [
			[4, {"x": 0, "h": 26, "lean": -6, "r": [2, 12], "a": 138, "l": Red.FREE_HAND}, "out"],
			[4, {"x": 10, "h": 22, "lean": 24, "bow": -2, "head": 16, "r": [17, 2], "a": -20, "f": [24, 0], "b": [-6, 0]}, "hit"],
			[4, {"x": 18, "h": 27, "lean": 0, "r": [2, 15], "a": -232, "b": [32, 0]}, "lin"],
			[3, {"x": 26, "h": 21, "lean": 26, "r": [17, 2], "a": -380, "f": [24, 0], "b": [42, 0]}, "hit"],
			[3, {"x": 36, "h": 28, "lean": -4, "bow": 1, "r": [0, 17], "a": -580, "f": [54, 5]}, "lin"],
			[3, {"x": 48, "h": 15, "lean": 58, "bow": -5, "head": 10, "r": [17, -7], "a": -729, "l": [-12, 6], "f": [64, 0], "b": [28, 0]}, "hit"],
			[6, {"x": 51, "h": 14, "ring": 3.0}, "out"], [3, {}]], [Red.slash(4, 5, 7), Red.slash(11, 5, 8, 1.15), Red.slash(18, 5, 9, 1.3), Red.burst(21, 1.0, 6, [98, 8])], 32),
		_move("attack_side_heavy_09_wbicie", "Driven in: he plants the sword in the ground in front of him, leans on it, and the fire comes up ahead in three columns.", [
			[5, {"x": 2, "h": 29, "lean": -8, "bow": 1, "head": 28, "r": [9, 18], "a": 262, "l": [6, 19], "f": [12, 0], "b": [-6, 3]}, "out"],
			[3, {"x": 9, "h": 15, "lean": 34, "bow": -4, "head": 22, "r": [15, 7], "a": 272, "l": [12, 9], "f": [18, 0], "b": [-13, 0]}, "hit"],
			[4, {"x": 9, "h": 14, "lean": 40}, "out"],
			[13, {"x": 10, "h": 14, "lean": 38, "ring": 2.0}]], [Red.burst(8, 0.7, 3), Red.pillar(9, 50, 0.8, 2), Red.pillar(13, 82, 1.15, 3), Red.pillar(17, 122, 1.55, 5)], 0),
		_move("attack_side_heavy_10_kosa", "Scythe: down to the ground, the sword mows a whole ring at the ankles, and with its swing he comes up into a second cut.", [
			[4, {"x": 0, "h": 14, "lean": 34, "bow": -4, "head": 20, "yaw": 20, "r": [-17, -5], "a": 191, "l": [9, -10], "f": [15, 0], "b": [-13, 0]}, "out"],
			[4, {"x": 12, "h": 11, "lean": 30, "bow": -3, "head": 18, "yaw": 190, "r": [-18, -5], "a": 184, "l": Red.FREE_HAND, "f": [26, 0], "b": [-4, 0]}, "hit"],
			[4, {"x": 22, "h": 14, "lean": 34, "bow": -4, "yaw": 360, "r": [-17, -5], "a": 200, "f": [38, 0], "b": [4, 0]}, "lin"],
			[3, {"x": 32, "h": 27, "lean": 6, "bow": 0, "head": 16, "r": [15, 11], "a": 402, "l": [-14, 0], "f": [46, 0], "b": [14, 0]}, "hit"],
			[6, {"x": 35, "h": 28, "lean": -4, "r": [6, 18], "a": 438}, "out"], [3, {}]], [Red.slash(4, 7, 3, 1.1), Red.slash(12, 4, 5, 1.35)], 20),
	]


## Up and ahead: heavy enough to throw an opponent out of the air.
static func _diag() -> Array[Dictionary]:
	return [
		_move("attack_diag_heavy_03_skok", "Leap: he winds the sword up behind him, jumps after the opponent and tears it through him on the way up.", [
			[6, {"x": -4, "h": 13, "lean": 42, "bow": -5, "head": 24, "r": [-15, -5], "a": 199, "l": [8, -8], "f": [9, 0], "b": [-14, 0]}, "out"],
			[5, {"x": 22, "h": 48, "lean": 4, "bow": 1, "head": 16, "r": [14, 13], "a": 410, "l": [-14, -1], "fa": [10, 15], "ba": [-14, 23]}, "hit"],
			[6, {"x": 38, "h": 54, "lean": -10, "bow": 2, "r": [3, 19], "a": 450, "fa": [12, 18], "ba": [-8, 24]}, "out"],
			[5, {"x": 48, "h": 15, "lean": 34, "bow": -4, "r": [-2, 12], "a": 485, "f": [60, 0], "b": [36, 0]}, "down"],
			[4, {"ring": 2.0}]], [Red.slash(6, 6, 4, 1.45), Red.flames(7, 6, 0.7, 2)], 32),
		_move("attack_diag_heavy_04_dwa_obroty", "Two turns: the first ring at the hips, the second climbs over the opponent's head.", [
			[4, {"x": -2, "h": 18, "lean": 28, "bow": -3, "head": 16, "yaw": 24, "r": [-17, -7], "a": 196, "l": [8, -10], "f": [13, 0], "b": [-9, 0]}, "out"],
			[3, {"x": 10, "h": 21, "lean": 16, "bow": -2, "yaw": 190, "r": [-18, -3], "a": 182, "l": Red.FREE_HAND, "f": [21, 0], "b": [2, 3]}, "hit"],
			[4, {"x": 20, "h": 20, "lean": 22, "yaw": 384, "r": [-17, -4], "a": 190, "f": [32, 0], "b": [8, 0]}, "lin"],
			[3, {"x": 32, "h": 35, "lean": -8, "bow": 1, "yaw": 552, "r": [-14, 12], "a": 137, "fa": [8, 25], "ba": [-8, 22]}, "hit"],
			[5, {"x": 42, "h": 18, "lean": 26, "bow": -3, "yaw": 720, "r": [-14, 2], "a": 170, "f": [56, 0], "b": [26, 0]}, "out"],
			[4, {"x": 44, "ring": 2.0}]], [Red.slash(4, 5, 3), Red.slash(10, 7, 5, 1.4)], 28),
		_move("attack_diag_heavy_05_lanca", "Lance: he sinks deep under the sword, the legs shoot straight and a great lance of fire leaves the point.", [
			[7, {"x": -6, "h": 12, "lean": 26, "bow": -4, "head": 26, "r": [-10, -7], "a": 38, "grip": true, "g": -5, "f": [11, 0], "b": [-17, 0]}, "out"],
			[2, {"x": 16, "h": 27, "lean": 28, "bow": -1, "head": 20, "r": [14, 12], "a": 45, "f": [29, 0], "b": [-5, 0]}, "hit"],
			[8, {"x": 20, "h": 28, "lean": 22, "ring": 3.0}, "out"], [5, {}]], [{"k": "blaze_lance", "f": 9, "len": 8, "angle": 45, "size": 1.5, "seed": 3}, Red.burst(9, 0.8, 4, [60, 84])], 12),
		_move("attack_diag_heavy_06_kop_i_ciecie", "Kick and cut: the boot goes up into the jaw, he turns round on the other leg and the sword comes after it.", [
			[4, {"x": 0, "h": 22, "lean": 14, "bow": -2, "head": 20, "r": [-14, -8], "a": 206, "l": [9, -8], "f": [10, 0], "b": [-6, 0]}, "out"],
			[3, {"x": 9, "h": 26, "lean": -38, "bow": -1, "head": 34, "r": [-12, -9], "a": 196, "l": [-10, 3], "fa": [18, -22], "b": [6, 0]}, "hit"],
			[4, {"x": 18, "h": 22, "lean": 20, "bow": -2, "head": 18, "yaw": 60, "r": [-16, -5], "a": 196, "f": [30, 0], "b": [6, 0]}, "out"],
			[3, {"x": 30, "h": 29, "lean": -6, "bow": 0, "yaw": 194, "r": [-14, 12], "a": 138, "f": [40, 0], "b": [20, 5]}, "hit"],
			[5, {"x": 36, "h": 21, "lean": 24, "bow": -2, "yaw": 360, "r": [-14, 3], "a": 168, "f": [51, 0], "b": [22, 0]}, "out"],
			[4, {"ring": 2.0}]], [Red.burst(6, 0.8, 5, [28, 50]), Red.slash(11, 7, 4, 1.4)], 24),
		_move("attack_diag_heavy_07_mlyn", "Mill: the sword goes round three times from the ground up, every circle bigger, the last one lifts him off his feet.", [
			[3, {"x": -1, "h": 19, "lean": 24, "bow": -3, "head": 22, "r": [-12, -7], "a": 206, "l": Red.FREE_HAND, "f": [12, 0], "b": [-11, 0]}, "out"],
			[3, {"x": 7, "h": 22, "lean": 18, "r": [16, 1], "a": 382, "f": [21, 0], "b": [-8, 0]}, "hit"],
			[3, {"x": 12, "h": 20, "lean": 24, "bow": -3, "r": [-10, 0], "a": 562}, "lin"],
			[3, {"x": 20, "h": 24, "lean": 14, "r": [16, 6], "a": 750, "f": [34, 0], "b": [1, 0]}, "hit"],
			[3, {"x": 25, "h": 18, "lean": 30, "bow": -4, "r": [-13, -2], "a": 926}, "lin"],
			[3, {"x": 38, "h": 40, "lean": 0, "bow": 1, "head": 16, "r": [14, 14], "a": 1132, "l": [-14, 0], "fa": [9, 20], "ba": [-12, 23]}, "hit"],
			[4, {"x": 45, "h": 41, "lean": -8, "r": [4, 18], "a": 1168, "fa": [10, 21], "ba": [-8, 24]}, "out"],
			[4, {"x": 50, "h": 18, "lean": 20, "bow": -3, "a": 1182, "f": [60, 0], "b": [40, 0]}, "down"], [2, {}]],
			[Red.slash(3, 4, 7), Red.slash(9, 4, 8, 1.15), Red.slash(15, 5, 9, 1.4)], 34),
		_move("attack_diag_heavy_08_wybuch", "Blast: he hacks the sword into the ground ahead, fire bursts from under it and throws the blade up through the opponent.", [
			[4, {"x": 0, "h": 27, "lean": -8, "bow": 1, "head": 24, "r": [-2, 16], "a": 148, "l": [-2, 14], "f": [10, 0], "b": [-8, 0]}, "out"],
			[3, {"x": 10, "h": 15, "lean": 52, "bow": -4, "head": 16, "r": [15, -5], "a": -14, "l": [11, -6], "f": [25, 0], "b": [-12, 0]}, "hit"],
			[3, {"x": 13, "h": 14, "lean": 54}],
			[3, {"x": 20, "h": 30, "lean": -10, "bow": 2, "head": 26, "r": [13, 14], "a": 52, "l": [-13, 1], "f": [32, 0], "b": [4, 0]}, "hit"],
			[7, {"x": 21, "h": 28, "lean": -14, "r": [7, 18], "a": 74}, "out"], [4, {}]], [Red.slash(4, 4, 6), Red.pillar(9, 60, 1.35, 4), Red.burst(13, 0.9, 2)], 12),
		_move("attack_diag_heavy_09_fala", "Great wave: hip, back and shoulder one after another behind a dragging sword, the crescent tears loose and flies up.", [
			[7, {"x": -6, "h": 15, "lean": 44, "bow": -5, "head": 24, "yaw": -20, "r": [-17, -5], "a": 198, "l": [10, -9], "f": [11, 0], "b": [-19, 0]}, "out"],
			[3, {"x": 6, "h": 17, "lean": 34, "bow": -4, "yaw": 0, "r": [-16, -6], "a": 206, "f": [22, 0], "b": [-17, 0]}, "in"],
			[3, {"x": 18, "h": 28, "lean": 4, "bow": 1, "head": 18, "r": [15, 12], "a": 406, "l": [-14, -2], "f": [32, 0], "b": [-6, 0]}, "hit"],
			[7, {"x": 21, "h": 29, "lean": -8, "r": [6, 18], "a": 442}, "out"], [4, {}]], [{"k": "blaze_wave", "f": 10, "len": 4, "angle": 42, "seed": 3, "size": 1.6}], 12),
		_move("attack_diag_heavy_10_salto_w_tyl", "Backflip: he kicks off the opponent's chest over backwards and the sword draws the whole circle with him.", [
			[4, {"x": 0, "h": 15, "lean": 34, "bow": -4, "head": 24, "r": [-13, -5], "a": 200, "l": [8, -8], "f": [10, 0], "b": [-9, 0]}, "out"],
			[4, {"x": 12, "h": 38, "lean": -14, "bow": 1, "head": 26, "r": [15, 8], "a": 400, "l": [-12, 2], "fa": [19, -13], "ba": [-4, 26]}, "hit"],
			[5, {"x": 6, "h": 64, "lean": 10, "bow": -4, "head": 24, "flip": -245, "r": [15, 6], "a": 392, "fa": [15, 8], "ba": [9, 15]}, "lin"],
			[5, {"x": -8, "h": 18, "lean": 32, "bow": -4, "head": 18, "flip": -360, "r": [14, 0], "a": 372, "f": [6, 0], "b": [-23, 0]}, "down"],
			[6, {"x": -12, "h": 16, "f": [5, 0], "b": [-29, 0], "ring": 2.0}, "out"]], [Red.slash(4, 12, 4, 1.3), Red.burst(8, 0.9, 5, [36, 62])], -8),
	]


## Straight up: the opponent goes to the sky.
static func _up() -> Array[Dictionary]:
	return [
		_move("attack_up_heavy_03_rakieta", "Rocket: deep under the sword, then straight up with it, the point first and a column of fire under his feet.", [
			[7, {"x": 0, "h": 12, "lean": 22, "bow": -4, "head": 30, "r": [4, -6], "a": 88, "grip": true, "g": -5, "f": [11, 0], "b": [-10, 0]}, "out"],
			[4, {"x": 6, "h": 56, "lean": 2, "bow": 0, "head": 30, "r": [6, 19], "a": 90, "fa": [2, 28], "ba": [-6, 26]}, "hit"],
			[7, {"x": 9, "h": 64, "lean": -4, "a": 92, "fa": [7, 21], "ba": [-6, 25]}, "out"],
			[5, {"x": 11, "h": 15, "lean": 30, "bow": -4, "r": [6, 8], "a": 108, "f": [22, 0], "b": [-1, 0]}, "down"], [3, {}]],
			[Red.pillar(8, 4, 1.15, 4), {"k": "blaze_lance", "f": 11, "len": 7, "angle": 90, "seed": 2}], 8),
		_move("attack_up_heavy_04_trabka", "Whirl: two turns with the sword held high, the first ring wide, the second narrow and higher.", [
			[4, {"x": -1, "h": 17, "lean": 28, "bow": -4, "head": 20, "yaw": 20, "r": [-16, -3], "a": 182, "l": [8, -10], "f": [11, 0], "b": [-9, 0]}, "out"],
			[4, {"x": 4, "h": 26, "lean": 0, "bow": 0, "head": 26, "yaw": 200, "r": [-13, 13], "a": 146, "l": Red.FREE_HAND, "f": [11, 0], "b": [-3, 3]}, "hit"],
			[4, {"x": 7, "h": 34, "lean": -2, "yaw": 390, "r": [-11, 16], "a": 130, "fa": [6, 24], "ba": [-6, 26]}, "lin"],
			[4, {"x": 10, "h": 42, "lean": -4, "yaw": 560, "r": [-7, 19], "a": 114, "fa": [6, 22], "ba": [-7, 25]}, "hit"],
			[5, {"x": 13, "h": 16, "lean": 26, "bow": -4, "yaw": 720, "r": [-4, 13], "a": 126, "f": [24, 0], "b": [1, 0]}, "down"], [3, {}]],
			[Red.slash(4, 6, 3, 1.1), Red.slash(10, 7, 5, 1.5)], 10),
		_move("attack_up_heavy_05_podrzut", "Heave: he drags the sword in from far behind and throws it up with back and legs until it pulls him off the ground.", [
			[7, {"x": -6, "h": 13, "lean": 48, "bow": -5, "head": 26, "r": [-17, -4], "a": 197, "l": [8, -9], "f": [8, 0], "b": [-20, 0]}, "out"],
			[2, {"x": 0, "h": 18, "lean": 38, "bow": -5, "r": [-12, -7], "a": 214, "f": [13, 0]}, "in"],
			[4, {"x": 8, "h": 38, "lean": -14, "bow": 2, "head": 30, "r": [5, 19], "a": 450, "l": [-13, 0], "fa": [6, 24], "ba": [-9, 25]}, "hit"],
			[5, {"x": 9, "h": 42, "lean": -20, "bow": 2, "r": [-1, 19], "a": 468, "fa": [9, 21], "ba": [-6, 25]}, "out"],
			[4, {"x": 8, "h": 18, "lean": 14, "bow": -3, "r": [-3, 14], "a": 478, "f": [18, 0], "b": [-5, 0]}, "down"], [4, {}]],
			[Red.slash(8, 6, 4, 1.55), Red.flames(9, -8, 0.6, 3)], 4),
		_move("attack_up_heavy_06_slup", "Eruption: he slams the sword down at his feet and the ground answers with a column of fire around him.", [
			[5, {"x": 1, "h": 30, "lean": -6, "bow": 1, "head": 28, "r": [7, 19], "a": 268, "l": [4, 19], "f": [9, 0], "b": [-6, 3]}, "out"],
			[3, {"x": 3, "h": 13, "lean": 30, "bow": -4, "head": 22, "r": [12, 8], "a": 270, "l": [9, 10], "f": [14, 0], "b": [-13, 0]}, "hit"],
			[5, {"x": 3, "h": 12, "lean": 34}, "out"],
			[10, {"h": 13, "lean": 28, "head": 34, "ring": 2.0}]], [Red.burst(8, 0.8, 3), Red.pillar(9, 24, 1.9, 5), Red.pillar(12, 0, 1.2, 2), Red.pillar(13, 50, 1.2, 7)], 0),
		_move("attack_up_heavy_07_kop_i_ciecie", "Kick and cut: the boot throws the opponent up, the sword catches him over the head in the same turn of the hips.", [
			[4, {"x": -2, "h": 21, "lean": -14, "bow": -1, "head": 32, "r": [-14, -4], "a": 240, "l": [8, -4], "f": [8, 0], "b": [-8, 0]}, "out"],
			[3, {"x": 3, "h": 25, "lean": -56, "bow": -1, "head": 44, "r": [-13, -6], "a": 258, "l": [12, 2], "fa": [9, -27], "b": [5, 0]}, "hit"],
			[4, {"x": 7, "h": 17, "lean": 30, "bow": -4, "head": 24, "r": [-13, -7], "a": 212, "l": [8, -8], "f": [20, 0], "b": [-4, 0]}, "out"],
			[3, {"x": 11, "h": 32, "lean": -10, "bow": 1, "head": 30, "r": [5, 19], "a": 446, "l": [-13, 0], "f": [20, 0], "b": [2, 4]}, "hit"],
			[6, {"x": 11, "h": 29, "lean": -14, "r": [0, 19], "a": 462, "b": [0, 0]}, "out"], [3, {}]], [Red.burst(6, 0.95, 5, [13, 56]), Red.slash(11, 5, 4, 1.45)], 4),
		_move("attack_up_heavy_08_smiglo", "Rotor: the sword goes round and round over his head in both hands, faster and faster, and he hangs under it for a moment.", [
			[4, {"x": 0, "h": 17, "lean": 20, "bow": -3, "head": 26, "r": [2, 8], "a": 172, "l": Red.FREE_HAND, "f": [11, 0], "b": [-9, 0]}, "out"],
			[4, {"x": 3, "h": 27, "lean": -4, "bow": 0, "head": 30, "r": [2, 20], "a": -70, "f": [13, 0], "b": [-6, 0]}, "hit"],
			[4, {"x": 4, "h": 40, "lean": -4, "a": -390, "fa": [5, 26], "ba": [-7, 25]}, "lin"],
			[4, {"x": 6, "h": 47, "a": -760, "fa": [8, 21], "ba": [-5, 26]}, "hit"],
			[5, {"x": 8, "h": 17, "lean": 22, "bow": -4, "r": [7, 13], "a": -718, "f": [20, 0], "b": [-4, 0]}, "down"], [3, {}]],
			[Red.slash(4, 5, 7, 1.0), Red.slash(9, 4, 8, 1.2), Red.slash(13, 4, 9, 1.4)], 6),
		_move("attack_up_heavy_09_fala", "Great wave: one blow over the head with everything he has, the crescent comes off it and flies to the sky.", [
			[7, {"x": 2, "h": 13, "lean": 44, "bow": -5, "head": 28, "r": [-4, -8], "a": 190, "l": [10, -8], "f": [14, 0], "b": [-14, 0]}, "out"],
			[3, {"x": 4, "h": 30, "lean": -12, "bow": 1, "head": 34, "r": [2, 19], "a": 14, "l": [-13, -3], "f": [16, 0], "b": [-7, 3]}, "hit"],
			[7, {"x": 5, "h": 26, "lean": 6, "bow": -1, "r": [12, 12], "a": -8, "b": [-9, 0]}, "out"], [5, {}]], [{"k": "blaze_wave", "f": 7, "len": 4, "angle": 90, "seed": 3, "size": 1.6}], 0),
		_move("attack_up_heavy_10_salto", "Backflip cut: he rips the sword up, goes over backwards after it and draws a whole ring of fire over his head.", [
			[5, {"x": 2, "h": 14, "lean": 38, "bow": -5, "head": 26, "r": [-10, -7], "a": 210, "l": [8, -8], "f": [11, 0], "b": [-9, 0]}, "out"],
			[4, {"x": 6, "h": 44, "lean": -16, "bow": 2, "head": 28, "r": [6, 19], "a": 446, "l": [-12, 4], "fa": [6, 25], "ba": [-7, 26]}, "hit"],
			[5, {"x": 2, "h": 66, "lean": 6, "bow": -4, "head": 24, "flip": -230, "r": [14, 8], "a": 400, "fa": [14, 9], "ba": [9, 15]}, "lin"],
			[5, {"x": -6, "h": 17, "lean": 32, "bow": -4, "head": 20, "flip": -360, "r": [13, 1], "a": 376, "f": [7, 0], "b": [-20, 0]}, "down"],
			[5, {"x": -8, "h": 16, "ring": 2.0}, "out"]], [Red.slash(5, 13, 4, 1.35)], -6),
	]
