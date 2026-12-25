extends RefCounted
## Red's heavy attacks in the air (#43): ahead, up and ahead, up, down and ahead, down. No. 1 of every pool is the v44
## clip of that direction (air2, air0, air1, air3, air4), the new ones start at 2. A heavy one lands in 8-16 ticks, throws
## the whole body after the sword and hangs in its end for a moment. The clip stays at one height, the game moves him.
## No fire on the ground: the clip can't know how far down it is. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Light := preload("res://tools/variants/red_light_air.gd")

const LICK: float = 0.7
const BACK: int = 11
## Wound up as far as the back goes, the sword dragged behind him.
const DRAG: Dictionary = {"x": -4, "h": 74, "lean": 46, "bow": -5, "head": 26, "r": [-18, -5], "a": 196, "l": [9, -8], "fa": [13, 7], "ba": [3, 13]}
## The sword far behind the back in both hands, the body bent open under it.
const OVER: Dictionary = {"x": -4, "h": 82, "lean": -20, "bow": 2, "head": 24, "r": [-7, 17], "a": 170, "l": [-5, 17], "fa": [14, 14], "ba": [-13, 20]}
## Rolled up into a ball with the sword over the head, for a somersault.
const BALL: Dictionary = {"lean": 32, "bow": -5, "head": 24, "r": [5, 9], "a": 128, "l": [3, 9], "fa": [14, 7], "ba": [9, 11]}
const AHEAD: Dictionary = Light.AHEAD
const RISEN: Dictionary = Light.RISEN
const REACH: Dictionary = Light.REACH
const SLOPE: Dictionary = Light.SLOPE
const PERCH: Dictionary = Light.PERCH
const PLUNGE: Dictionary = Light.PLUNGE


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_side() + _diag_up() + _up() + _diag_down() + _down())


## The phases, then the blow drags him on ([param past] on top), he hangs in it and gathers himself again.
static func _move(id: String, notes: String, phases: Array, effects: Array, past: Dictionary = {}) -> Dictionary:
	return Red.seq(id, notes, phases + [[6, Kit.mix(past, {"ring": 3.0}), "out"], [3, {}]],
		{"start": Red.AIR, "back": BACK, "effects": effects, "fire": LICK, "trail": false})


static func _lance(at: int, angle: float, size: float = 1.5) -> Dictionary:
	return {"k": "blaze_lance", "f": at, "len": 8, "angle": angle, "size": size, "seed": 3}


static func _wave(at: int, angle: float, size: float = 1.6, seed: int = 3) -> Dictionary:
	return {"k": "blaze_wave", "f": at, "len": 4, "angle": angle, "seed": seed, "size": size}


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_air_side_heavy_02_z_gory", "From above: the sword goes far behind his back, then back, belly and arms throw it over him in one great half circle.", [
			[7, OVER, "out"], [3, Kit.mix(AHEAD, {"x": 9, "lean": 54, "bow": -5, "r": [18, -4], "a": -8, "l": [13, -4], "ba": [-26, 8]}), "hit"]],
			[Red.slash(7, 5, 4, 1.4)], {"a": -28, "r": [16, -9]}),
		_move("attack_air_side_heavy_03_dwa_obroty", "Two turns: a narrow ring, then a wide one with the arms and legs thrown out.", [
			[4, Kit.mix(DRAG, {"yaw": 24}), "out"],
			[3, {"x": 2, "h": 76, "lean": 16, "bow": -2, "yaw": 190, "r": [-15, -3], "a": 184, "l": Red.FREE_HAND, "fa": [12, 14], "ba": [-6, 16]}, "hit"],
			[3, {"x": 4, "h": 78, "lean": 14, "yaw": 390, "r": [-15, 6], "a": 160}, "lin"],
			[3, {"x": 9, "h": 79, "lean": 12, "bow": 0, "yaw": 552, "r": [-18, -3], "a": 194, "fa": [15, 20], "ba": [-18, 19]}, "hit"],
			[3, {"x": 11, "lean": 26, "yaw": 700, "r": [-17, -4], "a": 190, "fa": [12, 16], "ba": [-12, 19]}, "out"]],
			[Red.slash(4, 5, 3), Red.slash(9, 8, 5, 1.4)], {"yaw": 720}),
		_move("attack_air_side_heavy_04_szarza", "Charge: he draws the sword back to the hip and shoots across the air behind the point, a great lance of fire at its end.", [
			[7, {"x": -8, "h": 75, "lean": 4, "bow": -4, "head": 24, "r": [-13, -4], "a": 2, "grip": true, "g": -5, "fa": [14, 7], "ba": [6, 11]}, "out"],
			[3, {"x": 10, "h": 77, "lean": 72, "bow": -2, "head": 12, "r": [19, 2], "a": 0, "fa": [-22, 13], "ba": [-27, 5]}, "hit"],
			[4, {"x": 14}, "out"]], [_lance(9, 0), Red.burst(10, 0.8, 4, [76, 88])]),
		_move("attack_air_side_heavy_05_dwa_salta", "Two somersaults: a wheel of fire, over and over, and the second one ends in the opponent.", [
			[3, BALL, "out"], [5, {"x": 2, "h": 82, "flip": 330}, "lin"], [3, {"x": 5, "flip": 560}, "lin"],
			[3, Kit.mix(AHEAD, {"x": 10, "lean": 52, "bow": -5, "flip": 720, "a": -8, "l": [12, -3]}), "hit"]],
			[Red.slash(3, 6, 6), Red.slash(8, 8, 7, 1.4)], {"a": -24, "r": [16, -7]}),
		_move("attack_air_side_heavy_06_fala", "Great wave: everything winds up behind the sword and a burning crescent as tall as he is flies ahead.", [
			[7, Kit.mix(DRAG, {"yaw": -20}), "out"], [2, {"x": 0, "lean": 36, "yaw": 0, "a": 208}, "in"],
			[3, Kit.mix(RISEN, {"x": 7, "lean": 10, "r": [17, 8], "a": 398}), "hit"]], [_wave(9, 0)], {"r": [10, 16], "a": 432, "lean": -6}),
		_move("attack_air_side_heavy_07_mlyn", "Mill: three times round over the shoulder, every circle bigger and faster.", [
			[3, {"lean": -4, "bow": 0, "r": [2, 12], "a": 132, "l": Red.FREE_HAND}, "out"],
			[3, Kit.mix(AHEAD, {"x": 2, "lean": 24, "r": [16, 0], "a": -14}), "hit"], [3, {"x": 3, "lean": 2, "r": [2, 14], "a": -236, "fa": [13, 12], "ba": [2, 16]}, "lin"],
			[3, Kit.mix(AHEAD, {"x": 6, "lean": 30, "a": -374}), "hit"], [3, {"x": 7, "lean": -4, "r": [0, 17], "a": -590, "fa": [14, 11], "ba": [2, 17]}, "lin"],
			[3, Kit.mix(AHEAD, {"x": 11, "lean": 54, "bow": -5, "r": [18, -5], "a": -732}), "hit"]],
			[Red.slash(3, 4, 7), Red.slash(9, 4, 8, 1.2), Red.slash(15, 5, 9, 1.45)], {"a": -746}),
		_move("attack_air_side_heavy_08_kop_i_ciecie", "Kick and cut: the boot pushes the opponent away, he turns round on it and the sword catches him.", [
			[4, DRAG, "out"], [2, {"x": 4, "h": 78, "lean": -48, "bow": -1, "head": 40, "r": [-13, -5], "a": 192, "l": [-8, 6], "fa": [28, -3], "ba": [9, 12]}, "hit"], [3, {}],
			[4, {"x": 6, "lean": 20, "bow": -3, "head": 18, "yaw": 70, "r": [-16, -4], "a": 192, "l": Red.FREE_HAND, "fa": [12, 13], "ba": [2, 15]}, "out"],
			[3, {"x": 10, "lean": 12, "bow": 0, "yaw": 195, "r": [-19, 0], "a": 181, "fa": [14, 20], "ba": [-17, 19]}, "hit"],
			[4, {"x": 12, "lean": 28, "yaw": 345, "r": [-17, -4], "a": 190}, "out"]], [Red.burst(6, 0.95, 5, [34, 80]), Red.slash(13, 8, 4, 1.4)], {"yaw": 360}),
		_move("attack_air_side_heavy_09_swider", "Drill: three turns round his own sword, flat through the air, fire wound round him.", [
			[5, {"x": -7, "h": 76, "lean": 30, "bow": -5, "head": 22, "r": [-6, -3], "a": 6, "fa": [13, 8], "ba": [6, 12]}, "out"],
			[9, {"x": 12, "h": 77, "lean": 80, "bow": -1, "head": 8, "r": [19, 1], "a": 0, "roll": 1080, "fa": [-26, 6], "ba": [-25, 10]}, "hit"]],
			[Red.slash(5, 9, 5, 1.2), _lance(10, 0), Red.burst(14, 0.8, 2, [78, 86])]),
		_move("attack_air_side_heavy_10_krzyz", "Cross: a cut from the shoulder, a rip back up through it, and both crescents fly off as one cross.", [
			[5, OVER, "out"], [3, Kit.mix(SLOPE, {"x": 4, "a": -40}), "hit"],
			[4, {"x": 4, "h": 76, "lean": 34, "bow": -5, "head": 22, "r": [-14, -7], "a": -152, "l": [9, -6], "fa": [13, 9], "ba": [4, 13]}, "lin"],
			[3, Kit.mix(RISEN, {"x": 10, "r": [16, 11], "a": 46}), "hit"]], [_wave(5, 0, 1.15, 5), _wave(12, 0, 1.5)], {"r": [9, 17], "a": 74}),
	]


## Up and ahead: heavy enough to carry an opponent higher.
static func _diag_up() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_up_heavy_02_podciecie", "Rip: he winds up into a knot and tears the sword through everything over him, the legs whip back against it.", [
			[7, DRAG, "out"], [3, Kit.mix(RISEN, {"x": 7, "h": 84, "lean": -4, "ba": [-20, 21]}), "hit"]], [Red.slash(7, 6, 4, 1.45)], {"lean": -16, "bow": 2, "r": [3, 19], "a": 448}),
		_move("attack_air_diag_up_heavy_03_dwa_obroty", "Two turns: the first ring at the hips, the second climbs over the opponent's head.", [
			[4, Kit.mix(DRAG, {"yaw": 24}), "out"],
			[3, {"x": 1, "h": 76, "lean": 14, "bow": -2, "yaw": 190, "r": [-17, -3], "a": 182, "l": Red.FREE_HAND, "fa": [12, 15], "ba": [-7, 17]}, "hit"],
			[3, {"x": 3, "lean": 20, "yaw": 390, "r": [-16, -3], "a": 186}, "lin"],
			[3, {"x": 7, "h": 84, "lean": -8, "bow": 1, "yaw": 552, "r": [-14, 12], "a": 137, "fa": [12, 21], "ba": [-15, 22]}, "hit"],
			[3, {"x": 8, "lean": 12, "bow": -2, "yaw": 700, "r": [-14, 5], "a": 162}, "out"]], [Red.slash(4, 5, 3), Red.slash(9, 8, 5, 1.45)], {"yaw": 720}),
		_move("attack_air_diag_up_heavy_04_rakieta", "Rocket: a blast under his boots shoots him up the slope behind the point.", [
			[7, {"x": -7, "h": 72, "lean": 24, "bow": -5, "head": 26, "r": [-9, -8], "a": 44, "grip": true, "g": -5, "fa": [13, 6], "ba": [6, 10]}, "out"],
			[3, {"x": 9, "h": 86, "lean": 36, "bow": -1, "head": 20, "r": [15, 12], "a": 45, "fa": [-14, 25], "ba": [-20, 21]}, "hit"],
			[4, {"x": 12, "h": 88}, "out"]], [Red.burst(7, 0.9, 6, [-8, 56]), _lance(9, 45)]),
		_move("attack_air_diag_up_heavy_05_dwa_salta", "Two backflips: the rip throws him over backwards twice, a wheel of fire rolls up over the opponent.", [
			[5, DRAG, "out"], [3, RISEN, "hit"],
			[5, {"x": 3, "h": 86, "lean": 12, "bow": -5, "head": 24, "flip": -300, "r": [14, 8], "a": 400, "fa": [14, 8], "ba": [9, 13]}, "lin"],
			[5, {"x": 0, "h": 88, "flip": -610, "r": [15, 6], "a": 396}, "lin"]], [Red.slash(5, 8, 4, 1.15), Red.slash(13, 7, 6, 1.4)], {"h": 80, "flip": -720, "a": 392}),
		_move("attack_air_diag_up_heavy_06_fala", "Great wave: hip, back and shoulder one after another, the crescent tears loose and flies up the slope.", [
			[7, Kit.mix(DRAG, {"yaw": -20}), "out"], [2, {"x": 0, "lean": 36, "yaw": 0, "a": 208}, "in"], [3, RISEN, "hit"]], [_wave(9, 42)], {"r": [4, 19], "a": 442, "lean": -10}),
		_move("attack_air_diag_up_heavy_07_mlyn", "Mill: three circles from below, each one bigger and higher.", [
			[3, Kit.mix(DRAG, {"lean": 26, "r": [-13, -6], "a": 204, "l": Red.FREE_HAND}), "out"],
			[3, Kit.mix(RISEN, {"x": 0, "h": 77, "lean": 14, "r": [16, 3], "a": 384}), "hit"], [3, {"lean": 24, "bow": -4, "r": [-10, 0], "a": 562, "fa": [13, 10], "ba": [4, 14]}, "lin"],
			[3, Kit.mix(RISEN, {"x": 4, "h": 80, "lean": 10, "r": [16, 7], "a": 756}), "hit"], [3, {"lean": 26, "bow": -5, "r": [-12, -2], "a": 924, "fa": [13, 9], "ba": [4, 13]}, "lin"],
			[3, Kit.mix(RISEN, {"x": 9, "h": 85, "lean": -4, "a": 1132}), "hit"]], [Red.slash(3, 4, 7), Red.slash(9, 4, 8, 1.2), Red.slash(15, 5, 9, 1.45)], {"r": [4, 18], "a": 1166}),
		_move("attack_air_diag_up_heavy_08_kop_i_ciecie", "Kick and cut: the boot goes up into the jaw, he turns round and the sword climbs after it.", [
			[4, DRAG, "out"], [2, {"x": 2, "h": 79, "lean": -50, "bow": -1, "head": 40, "r": [-13, -6], "a": 200, "l": [-8, 6], "fa": [19, -21], "ba": [6, 18]}, "hit"], [3, {}],
			[4, {"x": 5, "h": 78, "lean": 20, "bow": -3, "head": 18, "yaw": 70, "r": [-16, -5], "a": 196, "l": Red.FREE_HAND, "fa": [12, 13], "ba": [2, 15]}, "out"],
			[3, {"x": 9, "h": 84, "lean": -8, "bow": 1, "yaw": 195, "r": [-14, 12], "a": 137, "fa": [12, 21], "ba": [-14, 22]}, "hit"],
			[4, {"x": 10, "lean": 14, "bow": -2, "yaw": 345, "r": [-14, 5], "a": 162}, "out"]], [Red.burst(6, 0.95, 5, [24, 106]), Red.slash(13, 8, 4, 1.45)], {"yaw": 360}),
		_move("attack_air_diag_up_heavy_09_swider", "Drill: up the slope, three turns round the sword.", [
			[5, {"x": -6, "h": 73, "lean": 22, "bow": -5, "head": 26, "r": [-6, -5], "a": 46, "fa": [13, 7], "ba": [6, 11]}, "out"],
			[9, {"x": 10, "h": 87, "lean": 44, "bow": -1, "head": 14, "r": [14, 12], "a": 45, "roll": 1080, "fa": [-17, 22], "ba": [-22, 18]}, "hit"]],
			[Red.slash(5, 9, 5, 1.2), _lance(10, 45), Red.burst(14, 0.8, 2, [58, 136])]),
		_move("attack_air_diag_up_heavy_10_wybuch", "Blast: he hacks down, the fire goes off under the blade and throws it back up through the opponent.", [
			[4, Light.HIGH, "out"], [3, Kit.mix(SLOPE, {"x": 2, "h": 76, "l": [12, -7]}), "hit"], [2, {}],
			[3, Kit.mix(RISEN, {"x": 6, "h": 86, "lean": -14, "bow": 2, "head": 24, "a": 50}), "hit"]], [Red.slash(4, 4, 6), Red.burst(8, 1.2, 4, [46, 48]), Red.slash(9, 5, 4, 1.45)], {"lean": -20, "r": [6, 18], "a": 76}),
	]


## Straight up: the opponent goes to the sky.
static func _up() -> Array[Dictionary]:
	return [
		_move("attack_air_up_heavy_02_podrzut", "Heave: the sword comes from far behind and is thrown up with the whole back until he hangs under it.", [
			[7, DRAG, "out"], [3, Kit.mix(REACH, {"h": 88, "lean": -14, "bow": 2}), "hit"]], [Red.slash(7, 6, 4, 1.5)], {"r": [-2, 19], "a": 468, "lean": -20}),
		_move("attack_air_up_heavy_03_traba", "Whirl: two turns with the sword held high, the first ring wide, the second narrow and higher.", [
			[4, Kit.mix(DRAG, {"x": 0, "yaw": 20, "r": [-15, 0], "a": 178}), "out"],
			[3, {"h": 79, "lean": 0, "bow": 0, "head": 26, "yaw": 195, "r": [-14, 12], "a": 146, "l": Red.FREE_HAND, "fa": [9, 22], "ba": [-9, 23]}, "hit"],
			[4, {"h": 84, "lean": -2, "yaw": 390, "r": [-11, 16], "a": 130}, "lin"],
			[4, {"h": 89, "lean": -4, "yaw": 560, "r": [-7, 19], "a": 114, "fa": [5, 26], "ba": [-6, 27]}, "hit"],
			[3, {"yaw": 705, "a": 120}, "out"]], [Red.slash(4, 6, 3, 1.15), Red.slash(10, 9, 5, 1.5)], {"yaw": 720, "h": 86}),
		_move("attack_air_up_heavy_04_rakieta", "Rocket: he curls up over a blast at his boots and goes straight up with the point first.", [
			[7, {"h": 70, "lean": 20, "bow": -5, "head": 32, "r": [5, -7], "a": 88, "grip": true, "g": -5, "fa": [13, 6], "ba": [5, 9]}, "out"],
			[3, {"h": 88, "lean": 0, "bow": 0, "head": 30, "r": [7, 19], "a": 90, "fa": [3, 28], "ba": [-5, 27]}, "hit"], [4, {"h": 91}, "out"]],
			[Red.burst(7, 1.0, 6, [6, 56]), _lance(9, 90)]),
		_move("attack_air_up_heavy_05_dwa_salta", "Two backflips: over backwards twice, the sword draws one ring inside another.", [
			[5, DRAG, "out"], [3, REACH, "hit"],
			[5, {"h": 88, "lean": 12, "bow": -5, "head": 24, "flip": -300, "r": [14, 8], "a": 420, "fa": [14, 8], "ba": [9, 13]}, "lin"],
			[5, {"h": 90, "flip": -620, "r": [15, 6], "a": 400}, "lin"]], [Red.slash(5, 8, 4, 1.15), Red.slash(13, 7, 6, 1.45)], {"h": 82, "flip": -720, "a": 396}),
		_move("attack_air_up_heavy_06_fala", "Great wave: one blow over the head with everything he has, the crescent flies to the sky.", [
			[7, Kit.mix(DRAG, {"x": 0, "r": [-8, -6], "a": 190}), "out"], [3, Kit.mix(REACH, {"h": 86, "lean": -14, "r": [3, 19], "a": 16}), "hit"]], [_wave(7, 90)], {"lean": 6, "bow": -1, "r": [12, 13], "a": -6}),
		_move("attack_air_up_heavy_07_smiglo", "Rotor: the sword goes round three times over his head, faster and faster, and pulls him up with it.", [
			[3, {"h": 74, "lean": 14, "bow": -3, "head": 28, "r": [2, 11], "a": 168, "l": Red.FREE_HAND, "fa": [13, 9], "ba": [5, 13]}, "out"],
			[4, {"h": 79, "lean": -2, "bow": 0, "head": 30, "r": [2, 20], "a": -70, "fa": [9, 21], "ba": [-7, 23]}, "hit"],
			[4, {"h": 84, "a": -390, "fa": [6, 25], "ba": [-7, 25]}, "lin"], [4, {"h": 90, "lean": -4, "a": -760, "fa": [4, 27], "ba": [-6, 27]}, "hit"]],
			[Red.slash(3, 5, 7), Red.slash(8, 4, 8, 1.2), Red.slash(12, 4, 9, 1.45)], {"a": -740}),
		_move("attack_air_up_heavy_08_nozyce_i_ciecie", "Scissors and cut: two boots go up one after the other, he rolls on over backwards and the sword is the third blow.", [
			[4, {"lean": -30, "bow": -3, "head": 36, "r": [-13, -4], "a": 214, "l": [-10, -2], "fa": [13, 6], "ba": [8, 10]}, "out"],
			[2, {"h": 80, "lean": -74, "bow": -1, "head": 44, "r": [-13, -8], "a": 236, "fa": [7, -27], "ba": [22, 2]}, "hit"], [3, {"h": 82, "fa": [22, -6], "ba": [5, -28]}, "hit"],
			[4, {"h": 82, "lean": 30, "bow": -5, "head": 24, "flip": -330, "r": [-14, -5], "a": -150, "l": [8, -7], "fa": [13, 8], "ba": [6, 13]}, "lin"],
			[3, Kit.mix(REACH, {"h": 88, "flip": -360, "a": 92}), "hit"]], [Red.burst(6, 0.7, 5, [7, 112]), Red.burst(9, 0.85, 3, [5, 114]), Red.slash(13, 5, 4, 1.45)], {"r": [0, 19], "a": 108, "lean": -16}),
		_move("attack_air_up_heavy_09_sruba", "Screw: three turns round himself as he stretches, the fire climbs with the sword in a spiral.", [
			[4, Kit.mix(DRAG, {"x": 0, "a": 196}), "out"],
			[4, {"h": 78, "lean": 4, "bow": 0, "head": 24, "yaw": 300, "r": [-17, 0], "a": 172, "l": Red.FREE_HAND, "fa": [6, 24], "ba": [-6, 22]}, "hit"],
			[4, {"h": 84, "lean": 0, "yaw": 660, "r": [-13, 12], "a": 142}, "lin"],
			[4, {"h": 91, "lean": -6, "yaw": 1080, "r": [2, 19], "a": 92, "fa": [5, 26], "ba": [-5, 27]}, "hit"]], [Red.slash(4, 6, 3), Red.slash(10, 7, 5, 1.35), _lance(16, 90, 1.1)]),
		_move("attack_air_up_heavy_10_dwa_rozdarcia", "Two rips: one from the front, one from behind, they cross over his head.", [
			[5, DRAG, "out"], [3, Kit.mix(REACH, {"h": 82, "a": 454}), "hit"], [3, {"h": 80, "lean": -18, "bow": 1, "r": [-12, 8], "a": 530, "fa": [12, 16], "ba": [-4, 20]}, "out"],
			[2, {"a": 540}], [3, Kit.mix(REACH, {"h": 90, "lean": 6, "bow": -1, "r": [12, 15], "a": 384}), "hit"]], [Red.slash(5, 5, 4, 1.2), Red.slash(13, 5, 5, 1.5)], {"r": [15, 8], "a": 366}),
	]


## Down and ahead: he comes down on the opponent like a falling beam.
static func _diag_down() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_down_heavy_02_z_gory", "From above: bent open under the sword, then he folds up and it falls through everything under him.", [
			[7, OVER, "out"], [3, Kit.mix(SLOPE, {"x": 8, "l": [12, -9], "lean": 62}), "hit"]], [Red.slash(7, 6, 4, 1.45)], {"a": -66, "r": [13, -13]}),
		_move("attack_air_diag_down_heavy_03_dwa_obroty", "Two turns: a ring over the opponent's head, then one that falls through him.", [
			[4, Kit.mix(OVER, {"yaw": 30, "l": Red.FREE_HAND}), "out"],
			[3, {"x": 1, "h": 82, "lean": 0, "bow": 0, "yaw": 190, "r": [-16, 7], "a": 158, "fa": [12, 18], "ba": [-9, 19]}, "hit"],
			[3, {"x": 3, "lean": 6, "yaw": 390, "r": [-15, 5], "a": 166}, "lin"],
			[3, {"x": 7, "h": 75, "lean": 24, "bow": -3, "head": 12, "yaw": 552, "r": [-15, -9], "a": 226, "fa": [14, 14], "ba": [-14, 17]}, "hit"],
			[3, {"x": 8, "lean": 28, "yaw": 700, "r": [-15, -4], "a": 196}, "out"]], [Red.slash(4, 5, 3), Red.slash(9, 8, 5, 1.45)], {"yaw": 720}),
		_move("attack_air_diag_down_heavy_04_lanca", "Lance: high over the opponent for a moment, then down the slope with all his weight behind the point.", [
			[7, {"x": -6, "h": 84, "lean": -12, "bow": -1, "head": 20, "r": [-8, 11], "a": -40, "l": [-5, 12], "fa": [14, 7], "ba": [6, 11]}, "out"],
			[3, {"x": 8, "h": 74, "lean": 76, "bow": -3, "head": 12, "r": [16, -7], "a": -45, "l": [13, -4], "fa": [-16, 9], "ba": [-24, 1]}, "hit"], [4, {"x": 11, "h": 72}, "out"]],
			[_lance(9, -45), Red.burst(10, 0.8, 4, [58, 34])]),
		_move("attack_air_diag_down_heavy_05_dwa_salta", "Two somersaults: a burning wheel rolls down the slope and the blade comes out of it.", [
			[3, BALL, "out"], [5, {"x": 2, "h": 82, "flip": 330}, "lin"], [3, {"x": 5, "h": 80, "flip": 570}, "lin"],
			[3, Kit.mix(SLOPE, {"x": 9, "flip": 720, "l": [12, -9]}), "hit"]], [Red.slash(3, 6, 6), Red.slash(8, 8, 7, 1.45)], {"a": -62}),
		_move("attack_air_diag_down_heavy_06_fala", "Great wave: from far behind the back, a crescent as tall as he is goes down the slope.", [
			[7, OVER, "out"], [3, Kit.mix(SLOPE, {"x": 6, "l": [12, -9]}), "hit"]], [_wave(7, -42)], {"a": -72, "r": [12, -13]}),
		_move("attack_air_diag_down_heavy_07_mlyn", "Mill: three circles over the shoulder, each one deeper, the last one with both hands.", [
			[3, {"lean": -4, "bow": 0, "r": [2, 12], "a": 132, "l": Red.FREE_HAND}, "out"], [3, Kit.mix(SLOPE, {"x": 1, "h": 78, "lean": 30, "a": -34}), "hit"],
			[3, {"x": 2, "h": 80, "lean": 2, "bow": -1, "r": [2, 14], "a": -236, "fa": [13, 12], "ba": [2, 16]}, "lin"], [3, Kit.mix(SLOPE, {"x": 5, "h": 77, "lean": 40, "a": -400}), "hit"],
			[3, {"x": 6, "h": 82, "lean": -6, "bow": 0, "r": [0, 17], "a": -596, "fa": [14, 11], "ba": [2, 17]}, "lin"], [3, Kit.mix(SLOPE, {"x": 10, "lean": 60, "a": -768, "l": [12, -9]}), "hit"]],
			[Red.slash(3, 4, 7), Red.slash(9, 4, 8, 1.2), Red.slash(15, 5, 9, 1.45)], {"a": -784}),
		_move("attack_air_diag_down_heavy_08_kop_i_ciecie", "Kick and cut: the leg goes down the slope like a spike, he pushes off with it, over himself, and the sword follows.", [
			[4, {"x": -2, "h": 81, "lean": 14, "bow": -4, "head": 20, "r": [-8, 10], "a": 146, "l": [6, 2], "fa": [13, 5], "ba": [7, 9]}, "out"],
			[2, {"x": 4, "h": 77, "lean": -26, "bow": -1, "head": 34, "r": [-10, 12], "a": 138, "l": [-10, 4], "fa": [21, 20], "ba": [7, 12]}, "hit"], [3, {}],
			[5, Kit.mix(BALL, {"x": 5, "h": 84, "flip": 220}), "lin"], [3, Kit.mix(SLOPE, {"x": 9, "flip": 360, "l": [12, -9]}), "hit"]],
			[Red.burst(6, 0.95, 5, [27, 54]), Red.slash(9, 10, 6, 1.4)], {"a": -62}),
		_move("attack_air_diag_down_heavy_09_swider", "Drill: down the slope, three turns round the sword.", [
			[5, {"x": -5, "h": 83, "lean": 6, "bow": -5, "head": 22, "r": [1, 5], "a": -40, "fa": [13, 7], "ba": [7, 10]}, "out"],
			[9, {"x": 11, "h": 73, "lean": 108, "bow": -1, "head": 8, "r": [14, 12], "a": -45, "roll": 1080, "fa": [-20, -16], "ba": [-22, -12]}, "hit"]],
			[Red.slash(5, 9, 5, 1.2), _lance(10, -45), Red.burst(14, 0.8, 2, [60, 28])]),
		_move("attack_air_diag_down_heavy_10_kometa", "Comet: he wraps himself in one turn of fire and falls head first behind the sword.", [
			[3, BALL, "out"], [5, {"x": 0, "h": 84, "flip": 300}, "lin"],
			[4, {"x": 8, "h": 77, "lean": 4, "bow": 0, "head": 10, "flip": 494, "r": [3, 19], "a": 88, "l": [2, 18], "fa": [2, 28], "ba": [-5, 27]}, "hit"], [5, {"x": 12, "h": 74}, "out"],
			[4, {"x": 10, "h": 78, "lean": 26, "bow": -5, "head": 22, "flip": 660, "r": [10, 6], "a": 130, "fa": [14, 8], "ba": [8, 12]}, "lin"]],
			[Red.slash(3, 9, 4, 1.25), _lance(12, -45), Red.burst(12, 0.95, 4, [54, 30])], {"flip": 720}),
	]


static func _down() -> Array[Dictionary]:
	return [
		_move("attack_air_down_heavy_02_dobicie", "Driven down: he hangs over the sword with both hands on it, then drops his whole weight on the point.", [
			[7, Kit.mix(PERCH, {"h": 86, "lean": -12, "bow": 2, "r": [6, 20], "l": [3, 20], "fa": [13, 14], "ba": [-10, 18]}), "out"],
			[2, Kit.mix(PLUNGE, {"h": 72, "lean": 36}), "hit"], [4, {"h": 70}, "out"]], [_lance(9, -90), Red.burst(10, 0.8, 4, [12, 26])]),
		_move("attack_air_down_heavy_03_dwa_obroty", "Two turns: he tucks his legs up and the sword draws two rings under him, the second one wider.", [
			[4, Kit.mix(DRAG, {"x": 0, "yaw": 24, "a": 204}), "out"],
			[3, {"h": 79, "lean": 12, "bow": -3, "head": 20, "yaw": 190, "r": [-14, -10], "a": 222, "l": Red.FREE_HAND, "fa": [12, 9], "ba": [-6, 11]}, "hit"],
			[3, {"yaw": 390, "a": 218}, "lin"], [3, {"h": 82, "lean": 8, "yaw": 552, "r": [-16, -10], "a": 214, "fa": [14, 10], "ba": [-12, 10]}, "hit"],
			[3, {"yaw": 700, "r": [-15, -7], "a": 204}, "out"]], [Red.slash(4, 5, 3, 1.1), Red.slash(9, 8, 5, 1.5)], {"yaw": 720}),
		_move("attack_air_down_heavy_04_sruba", "Screw: three turns round himself on the way down, the point under him like a drill.", [
			[5, Kit.mix(PERCH, {"h": 85}), "out"],
			[9, Kit.mix(PLUNGE, {"h": 73, "lean": 10, "bow": -2, "yaw": 1080, "r": [6, -8], "l": [4, -5], "fa": [5, 16], "ba": [-6, 17]}), "hit"]],
			[Red.burst(9, 0.7, 3, [6, 48]), _lance(14, -90), Red.burst(14, 0.9, 5, [6, 24])]),
		_move("attack_air_down_heavy_05_deptanie", "Three stomps: left, right, and both boots together.", [
			[4, {"h": 82, "lean": 14, "bow": -5, "head": 24, "r": [0, 15], "a": 122, "l": [0, 14], "fa": [10, 4], "ba": [7, 6]}, "out"],
			[2, {"h": 80, "lean": 4, "bow": -3, "fa": [6, 28], "ba": [9, 8]}, "hit"], [3, {"lean": 8, "r": [2, 14], "a": 116, "fa": [12, 6], "ba": [2, 28]}, "hit"],
			[3, {"h": 84, "lean": 16, "bow": -5, "fa": [10, 3], "ba": [7, 5]}, "out"], [2, {"h": 74, "lean": -4, "bow": 0, "head": 34, "r": [-2, 19], "a": 104, "l": [-3, 18], "fa": [5, 28], "ba": [0, 28]}, "hit"], [3, {}]],
			[Red.burst(6, 0.65, 5, [8, 48]), Red.burst(9, 0.75, 3, [4, 48]), Red.burst(14, 1.25, 6, [3, 42])]),
		_move("attack_air_down_heavy_06_fala", "Great wave: a full swing under his own feet throws the crescent straight down.", [
			[7, Kit.mix(DRAG, {"x": 0, "h": 78, "a": 184}), "out"],
			[3, {"h": 84, "lean": 18, "bow": -5, "head": 20, "r": [13, -7], "a": 346, "l": [-12, 2], "fa": [15, 2], "ba": [11, 4]}, "hit"]], [_wave(7, -90)], {"a": 376, "r": [16, 3], "lean": 8}),
		_move("attack_air_down_heavy_07_mlynek", "Saw: three circles round his tucked body, faster and faster.", [
			[3, {"h": 79, "lean": 26, "bow": -5, "head": 20, "r": [2, -5], "a": 176, "l": Red.FREE_HAND, "fa": [14, 4], "ba": [9, 6]}, "out"],
			[4, {"r": [6, -9], "a": 430}, "hit"], [4, {"h": 82, "a": 750}, "lin"], [4, {"h": 85, "a": 1056}, "hit"]],
			[Red.slash(3, 5, 7), Red.slash(8, 4, 8, 1.2), Red.slash(12, 4, 9, 1.45)], {"a": 1082, "r": [13, -5]}),
		_move("attack_air_down_heavy_08_dwa_salta", "Two somersaults: over and over on the spot and the blade falls out of it straight down.", [
			[3, BALL, "out"], [5, {"h": 84, "flip": 330}, "lin"], [3, {"flip": 570}, "lin"],
			[3, Kit.mix(SLOPE, {"x": 0, "flip": 720, "r": [10, -10], "a": -86, "l": [6, -10]}), "hit"]], [Red.slash(3, 6, 6), Red.slash(8, 8, 7, 1.45), Red.burst(14, 0.9, 4, [14, 28])], {"h": 72}),
		_move("attack_air_down_heavy_09_kometa", "Comet: one turn of fire round himself, then head first straight down behind the sword.", [
			[3, BALL, "out"], [5, {"h": 86, "flip": 330}, "lin"],
			[4, {"h": 80, "lean": 0, "bow": 0, "head": 10, "flip": 540, "r": [2, 19], "a": 90, "l": [1, 18], "fa": [3, 28], "ba": [-4, 28]}, "hit"], [5, {"h": 75}, "out"],
			[4, {"h": 80, "lean": 26, "bow": -5, "head": 22, "flip": 670, "r": [10, 6], "a": 130, "fa": [14, 8], "ba": [8, 12]}, "lin"]],
			[Red.slash(3, 9, 4, 1.25), _lance(12, -90), Red.burst(12, 1.0, 4, [2, 8])], {"flip": 720}),
		_move("attack_air_down_heavy_10_gilotyna", "Guillotine: the sword stands over him in both hands and falls past his knees like a blade on rails.", [
			[7, Kit.mix(OVER, {"x": 0, "h": 84, "a": 130, "lean": -14}), "out"],
			[4, Kit.mix(PLUNGE, {"h": 74, "lean": 48, "r": [13, -10], "a": -84, "l": [9, -11], "fa": [8, 9], "ba": [-18, 12]}), "hit"]], [Red.slash(7, 6, 4, 1.5), Red.burst(11, 1.0, 4, [16, 26])], {"a": -100, "h": 71}),
	]
