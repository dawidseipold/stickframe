extends RefCounted
## Red's light attacks in the air (#43): ahead, up and ahead, up, down and ahead, down. No. 1 of every pool is the v44
## clip of that direction (air2, air0, air1, air3, air4), the new ones start at 2. The clip stays at one height, the game
## moves him, so the legs and the turns carry the motion. No fire on the ground: the clip can't know how far down it is.
## In a flip the sword's angle on screen is a - flip. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

const LICK: float = 0.55
const BACK: int = 8
## Gathered, the sword dragged behind and below.
const COIL: Dictionary = {"lean": 28, "bow": -5, "head": 20, "r": [-16, -7], "a": 204, "l": [8, -8], "fa": [13, 9], "ba": [6, 13]}
## Gathered under the sword held high behind the head.
const HIGH: Dictionary = {"h": 80, "lean": -14, "bow": 2, "head": 22, "r": [-5, 16], "a": 152, "l": [-3, 16], "fa": [13, 12], "ba": [-6, 19]}
## Thrown open behind a blow ahead.
const AHEAD: Dictionary = {"x": 6, "lean": 40, "bow": -3, "head": 12, "r": [19, 0], "a": -3, "l": [-13, 2], "fa": [14, 14], "ba": [-24, 16]}
## A rip has ended up and ahead of him.
const RISEN: Dictionary = {"x": 4, "h": 82, "lean": 4, "bow": 1, "head": 16, "r": [14, 13], "a": 410, "l": [-14, -1], "fa": [8, 22], "ba": [-14, 24]}
## The sword straight over the head, the body stretched under it.
const REACH: Dictionary = {"h": 84, "lean": -10, "bow": 1, "head": 30, "r": [5, 19], "a": 448, "l": [-13, 0], "fa": [5, 27], "ba": [-8, 26]}
## A blow has gone down and ahead.
const SLOPE: Dictionary = {"x": 5, "h": 74, "lean": 52, "bow": -5, "head": 10, "r": [16, -9], "a": -46, "l": [-12, 5], "fa": [12, 13], "ba": [-24, 12]}
## Both hands on the handle over the head, the point straight down.
const PERCH: Dictionary = {"h": 82, "lean": -4, "bow": 1, "head": 30, "r": [8, 18], "a": 268, "l": [5, 19], "fa": [10, 14], "ba": [-4, 17]}
## The point driven down under him.
const PLUNGE: Dictionary = {"h": 74, "lean": 30, "bow": -5, "head": 20, "r": [10, -4], "a": 270, "l": [8, -1], "fa": [13, 12], "ba": [-15, 13]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_side() + _diag_up() + _up() + _diag_down() + _down())


## The phases, then the blow rings out ([param past] on top) and he gathers himself again.
static func _move(id: String, notes: String, phases: Array, effects: Array, past: Dictionary = {}) -> Dictionary:
	return Red.seq(id, notes, phases + [[5, Kit.mix(past, {"ring": 2.0}), "out"]],
		{"start": Red.AIR, "back": BACK, "effects": effects, "fire": LICK, "trail": false})


static func _lance(at: int, angle: float, size: float = 1.0) -> Dictionary:
	return {"k": "blaze_lance", "f": at, "len": 6, "angle": angle, "size": size}


static func _wave(at: int, angle: float, seed: int = 6) -> Dictionary:
	return {"k": "blaze_wave", "f": at, "len": 4, "angle": angle, "seed": seed}


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_air_side_light_02_obrot", "Turn: knees in, his back to the opponent for a moment, the sword comes round after it in one flat ring.", [
			[4, Kit.mix(COIL, {"yaw": 30, "a": 190}), "out"],
			[3, {"x": 4, "lean": 12, "bow": 0, "yaw": 190, "r": [-19, 0], "a": 181, "l": Red.FREE_HAND, "fa": [12, 20], "ba": [-14, 21]}, "hit"],
			[3, {"x": 6, "lean": 22, "yaw": 340, "r": [-17, -3], "a": 186, "fa": [10, 18]}, "out"]], [Red.slash(4, 7, 3)], {"yaw": 360}),
		_move("attack_air_side_light_03_z_barku", "Off the shoulder: the sword topples over him and pulls the whole body after it.", [
			[4, HIGH, "out"], [3, AHEAD, "hit"]], [Red.slash(4, 5, 4)], {"r": [17, -7], "a": -16}),
		_move("attack_air_side_light_04_lanca", "Lance: he pulls himself up small and shoots out long behind the point.", [
			[4, {"x": -3, "lean": -4, "bow": -3, "head": 20, "r": [-12, -3], "a": 2, "grip": true, "g": -5, "fa": [14, 9], "ba": [7, 12]}, "out"],
			[2, {"x": 7, "lean": 66, "bow": -2, "head": 12, "r": [19, 2], "a": 0, "fa": [-22, 15], "ba": [-27, 9]}, "hit"]], [_lance(6, 0)]),
		_move("attack_air_side_light_05_kop", "Kick: the boot first, flat into the chest, and the sword over it.", [
			[3, COIL, "out"], [2, {"x": 5, "lean": -46, "bow": -1, "head": 40, "r": [-13, -5], "a": 190, "l": [-8, 6], "fa": [28, -2], "ba": [10, 13]}, "hit"],
			[3, {"x": 6, "lean": -6, "r": [-6, 15], "a": 130, "fa": [16, 14], "ba": [-6, 20]}, "out"],
			[3, AHEAD, "hit"]], [Red.burst(5, 0.65, 5, [36, 78]), Red.slash(8, 4, 4)]),
		_move("attack_air_side_light_06_mlynek", "Mill: twice round from the wrist, two cuts from above.", [
			[2, {"lean": 0, "bow": -1, "r": [4, 10], "a": 118, "l": Red.FREE_HAND}],
			[3, Kit.mix(AHEAD, {"x": 3, "lean": 28, "a": -14}), "hit"], [4, {"lean": 2, "r": [2, 14], "a": -236, "fa": [13, 12], "ba": [2, 16]}, "lin"],
			[3, Kit.mix(AHEAD, {"a": -366}), "hit"]], [Red.slash(2, 4, 7), Red.slash(9, 4, 8, 1.15)]),
		_move("attack_air_side_light_07_salto", "Somersault: over his own sword, it lands on the opponent with the whole turn behind it.", [
			[2, {"lean": 30, "bow": -5, "head": 22, "r": [4, 8], "a": 128, "fa": [14, 8], "ba": [8, 12]}, "out"],
			[5, {"h": 82, "flip": 210, "r": [8, 11], "a": 130}, "lin"],
			[3, Kit.mix(AHEAD, {"flip": 360, "a": -5}), "hit"]], [Red.slash(2, 9, 6, 1.05)]),
		_move("attack_air_side_light_08_fala", "Wave: a rip from below, the crescent comes loose and flies ahead.", [
			[4, COIL, "out"], [3, Kit.mix(RISEN, {"lean": 14, "r": [17, 7], "a": 394}), "hit"]], [_wave(4, 0)], {"r": [12, 14], "a": 426}),
		_move("attack_air_side_light_09_swider", "Drill: flat behind the point, he turns round his own sword.", [
			[3, {"x": -2, "lean": 30, "bow": -4, "head": 20, "r": [-4, -2], "a": 6, "fa": [12, 10], "ba": [4, 14]}, "out"],
			[7, {"x": 8, "lean": 78, "bow": -1, "head": 8, "r": [19, 1], "a": 0, "roll": 720, "fa": [-26, 6], "ba": [-25, 10]}, "hit"]], [Red.slash(3, 7, 5), _lance(10, 0, 1.05)]),
		_move("attack_air_side_light_10_taran", "Ram: the shoulder goes in like a rock, the sword is torn up under the opponent.", [
			[3, Kit.mix(COIL, {"lean": 50}), "out"], [2, {"x": 7, "lean": 56, "fa": [12, 11], "ba": [-22, 13]}, "hit"],
			[2, {"lean": 40, "a": 214}], [3, RISEN, "hit"]], [Red.burst(5, 0.7, 9, [36, 84]), Red.slash(7, 4, 9, 1.05)]),
	]


static func _diag_up() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_up_light_02_podciecie", "Rip: from the heels, through the opponent and on, the legs kick back against it.", [
			[4, COIL, "out"], [3, RISEN, "hit"]], [Red.slash(4, 5, 4, 1.05)], {"r": [8, 17], "a": 436}),
		_move("attack_air_diag_up_light_03_obrot", "Turn: a ring that climbs up and ahead.", [
			[4, Kit.mix(COIL, {"yaw": 30}), "out"],
			[3, {"x": 4, "h": 82, "lean": -6, "bow": 0, "yaw": 190, "r": [-15, 11], "a": 138, "l": Red.FREE_HAND, "fa": [11, 21], "ba": [-12, 22]}, "hit"],
			[3, {"lean": 14, "yaw": 340, "r": [-14, 4], "a": 164}, "out"]], [Red.slash(4, 7, 3)], {"yaw": 360}),
		_move("attack_air_diag_up_light_04_lanca", "Lance: one line from the heels to the point, up and ahead.", [
			[4, {"x": -3, "h": 73, "lean": 22, "bow": -5, "head": 24, "r": [-8, -8], "a": 44, "grip": true, "g": -5, "fa": [13, 8], "ba": [6, 12]}, "out"],
			[2, {"x": 5, "h": 83, "lean": 36, "bow": -1, "head": 20, "r": [15, 12], "a": 45, "fa": [-14, 25], "ba": [-20, 21]}, "hit"]], [_lance(6, 45)]),
		_move("attack_air_diag_up_light_05_kop", "Kick: he throws himself back, the boot goes up into the jaw and the blade follows it.", [
			[3, COIL, "out"], [2, {"x": 3, "h": 79, "lean": -48, "bow": -1, "head": 40, "r": [-13, -6], "a": 200, "l": [-8, 6], "fa": [19, -21], "ba": [6, 19]}, "hit"],
			[2, {"lean": -10, "fa": [18, 4]}], [3, RISEN, "hit"]], [Red.burst(5, 0.7, 5, [26, 104]), Red.slash(7, 4, 5, 1.05)]),
		_move("attack_air_diag_up_light_06_mlynek", "Mill: two circles from below, the second one higher.", [
			[2, Kit.mix(COIL, {"lean": 18, "l": Red.FREE_HAND})], [3, Kit.mix(RISEN, {"x": 2, "h": 78, "r": [16, 4], "a": 386}), "hit"],
			[3, {"lean": 22, "bow": -4, "r": [-10, 0], "a": 562, "fa": [13, 10], "ba": [4, 14]}, "lin"],
			[3, Kit.mix(RISEN, {"a": 772}), "hit"]], [Red.slash(2, 4, 7), Red.slash(8, 4, 8, 1.15)]),
		_move("attack_air_diag_up_light_07_salto", "Backflip: the rip throws him over backwards and the sword draws the whole ring.", [
			[3, COIL, "out"], [3, RISEN, "hit"],
			[5, {"x": 0, "h": 86, "lean": 10, "bow": -5, "head": 24, "flip": -230, "r": [14, 8], "a": 400, "fa": [14, 9], "ba": [9, 14]}, "lin"]],
			[Red.slash(3, 11, 4, 1.05)], {"h": 80, "flip": -360, "a": 396}),
		_move("attack_air_diag_up_light_08_fala", "Wave: the crescent leaves the blade up and ahead.", [
			[4, COIL, "out"], [3, RISEN, "hit"]], [_wave(4, 42)], {"r": [8, 17], "a": 436}),
		_move("attack_air_diag_up_light_09_swider", "Drill: up and ahead behind the point, turning round the sword.", [
			[3, {"x": -2, "h": 74, "lean": 20, "bow": -5, "head": 24, "r": [-4, -4], "a": 46, "fa": [13, 8], "ba": [6, 12]}, "out"],
			[7, {"x": 6, "h": 84, "lean": 44, "bow": -1, "head": 14, "r": [14, 12], "a": 45, "roll": 720, "fa": [-17, 22], "ba": [-22, 18]}, "hit"]], [Red.slash(3, 7, 5), _lance(10, 45, 1.05)]),
		_move("attack_air_diag_up_light_10_kolano", "Knee: the knee goes in and up, the sword takes the same way after it.", [
			[3, COIL, "out"], [2, {"x": 5, "h": 81, "lean": -8, "bow": -2, "head": 28, "r": [-13, -6], "a": 206, "l": [-9, 5], "fa": [14, 3], "ba": [-10, 25]}, "hit"],
			[2, {"lean": 0}], [3, Kit.mix(RISEN, {"fa": [14, 10]}), "hit"]], [Red.burst(5, 0.65, 5, [30, 92]), Red.slash(7, 4, 5, 1.05)]),
	]


static func _up() -> Array[Dictionary]:
	return [
		_move("attack_air_up_light_02_podrzut", "Toss: gathered into a ball under the sword, then stretched from the toes to the point.", [
			[4, COIL, "out"], [3, REACH, "hit"]], [Red.slash(4, 5, 4, 1.05)], {"r": [1, 19], "a": 462}),
		_move("attack_air_up_light_03_korona", "Crown: a turn under the sword, a ring of fire over his head.", [
			[4, Kit.mix(COIL, {"yaw": 20, "r": [-14, 3], "a": 164}), "out"],
			[4, {"h": 83, "lean": -6, "bow": 0, "head": 28, "yaw": 200, "r": [-9, 18], "a": 126, "l": Red.FREE_HAND, "fa": [6, 25], "ba": [-6, 26]}, "hit"],
			[3, {"yaw": 350, "a": 134, "fa": [9, 20]}, "out"]], [Red.slash(4, 8, 3, 1.05)], {"yaw": 360}),
		_move("attack_air_up_light_04_lanca", "Lance: straight up in both hands.", [
			[4, {"h": 72, "lean": 16, "bow": -5, "head": 32, "r": [5, -7], "a": 87, "grip": true, "g": -5, "fa": [13, 8], "ba": [5, 11]}, "out"],
			[2, {"h": 84, "lean": 0, "bow": 0, "head": 30, "r": [7, 19], "a": 90, "fa": [3, 28], "ba": [-5, 27]}, "hit"]], [_lance(6, 90)]),
		_move("attack_air_up_light_05_nozyce", "Scissors: he falls back flat and kicks straight up, one leg after the other.", [
			[3, {"lean": -30, "bow": -3, "head": 36, "r": [-13, -4], "a": 214, "l": [-10, -2], "fa": [13, 6], "ba": [8, 10]}, "out"],
			[2, {"h": 80, "lean": -74, "bow": -1, "head": 44, "r": [-13, -8], "a": 236, "fa": [7, -27], "ba": [22, 2]}, "hit"],
			[3, {"fa": [22, -6], "ba": [5, -28]}, "hit"], [3, {"lean": -30, "fa": [17, 6], "ba": [12, 4]}, "out"]], [Red.burst(5, 0.6, 5, [7, 110]), Red.burst(8, 0.8, 3, [5, 112])]),
		_move("attack_air_up_light_06_smiglo", "Rotor: the sword goes round twice over his head.", [
			[2, {"lean": 4, "bow": -1, "head": 28, "r": [2, 14], "a": 160, "l": Red.FREE_HAND}],
			[4, {"h": 81, "lean": -4, "bow": 0, "r": [2, 20], "a": -90, "fa": [8, 22], "ba": [-8, 24]}, "hit"],
			[4, {"h": 84, "a": -340, "fa": [5, 26], "ba": [-6, 25]}, "hit"]], [Red.slash(2, 6, 7), Red.slash(7, 4, 8, 1.1)]),
		_move("attack_air_up_light_07_salto", "Backflip: he goes over backwards and the feet and the sword pass over his head one after the other.", [
			[3, COIL, "out"], [3, REACH, "hit"],
			[5, {"h": 88, "lean": 10, "bow": -5, "head": 24, "flip": -240, "r": [14, 8], "a": 420, "fa": [14, 9], "ba": [9, 14]}, "lin"]],
			[Red.slash(3, 11, 4, 1.1)], {"h": 80, "flip": -360, "a": 410}),
		_move("attack_air_up_light_08_fala", "Wave: over the head from behind, the crescent flies up.", [
			[4, Kit.mix(COIL, {"r": [-6, -4], "a": 192}), "out"], [3, Kit.mix(REACH, {"r": [4, 19], "a": 18}), "hit"]], [_wave(4, 90)], {"r": [12, 13], "a": -4, "lean": 4}),
		_move("attack_air_up_light_09_sruba", "Screw: he turns once round himself as he stretches, the sword climbs in a spiral.", [
			[3, Kit.mix(COIL, {"a": 196}), "out"],
			[4, {"h": 80, "lean": 0, "bow": 0, "head": 26, "yaw": 190, "r": [-14, 9], "a": 146, "l": Red.FREE_HAND, "fa": [5, 25], "ba": [-5, 23]}, "hit"],
			[4, {"h": 86, "lean": -6, "yaw": 360, "r": [2, 19], "a": 96, "fa": [6, 23], "ba": [-6, 26]}, "hit"]], [Red.slash(3, 10, 3, 1.05)]),
		_move("attack_air_up_light_10_glowica", "Pommel: the end of the handle under the chin, and the blade whips over after it.", [
			[3, {"h": 73, "lean": 20, "bow": -4, "head": 26, "r": [4, -8], "a": 262, "l": [6, -4], "fa": [13, 8], "ba": [5, 12]}, "out"],
			[2, {"h": 83, "lean": -6, "bow": 0, "head": 32, "r": [6, 18], "a": 262, "fa": [5, 26], "ba": [-7, 25]}, "hit"],
			[2, {"a": 200, "r": [2, 19]}], [3, {"h": 85, "r": [6, 19], "a": 60, "lean": -2}, "hit"]], [Red.burst(5, 0.6, 2, [6, 128]), Red.slash(7, 4, 6)]),
	]


static func _diag_down() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_down_light_02_z_barku", "Off the shoulder: from behind the head down through the opponent under him.", [
			[4, HIGH, "out"], [3, SLOPE, "hit"]], [Red.slash(4, 5, 4, 1.05)], {"a": -58}),
		_move("attack_air_diag_down_light_03_obrot", "Turn: a ring that falls down and ahead.", [
			[4, Kit.mix(HIGH, {"yaw": 30, "l": Red.FREE_HAND}), "out"],
			[3, {"x": 4, "h": 76, "lean": 20, "bow": -2, "head": 14, "yaw": 190, "r": [-15, -9], "a": 224, "fa": [13, 15], "ba": [-10, 18]}, "hit"],
			[3, {"lean": 24, "yaw": 340, "r": [-15, -4], "a": 196}, "out"]], [Red.slash(4, 7, 3, 1.05)], {"yaw": 360}),
		_move("attack_air_diag_down_light_04_lanca", "Lance: high over the opponent, then down the slope behind the point.", [
			[4, {"x": -3, "h": 82, "lean": -8, "bow": -1, "head": 20, "r": [-7, 9], "a": -40, "l": [-4, 10], "fa": [14, 9], "ba": [6, 13]}, "out"],
			[2, {"x": 6, "h": 75, "lean": 74, "bow": -3, "head": 12, "r": [16, -7], "a": -45, "l": [13, -4], "fa": [-16, 9], "ba": [-24, 1]}, "hit"]], [_lance(6, -45)]),
		_move("attack_air_diag_down_light_05_kop", "Dive kick: one leg down the slope like a spike, the sword held back over the shoulder.", [
			[4, {"x": -2, "h": 81, "lean": 14, "bow": -4, "head": 20, "r": [-8, 10], "a": 146, "l": [6, 2], "fa": [13, 5], "ba": [7, 9]}, "out"],
			[2, {"x": 5, "h": 77, "lean": -26, "bow": -1, "head": 34, "r": [-10, 12], "a": 138, "l": [-10, 4], "fa": [21, 20], "ba": [7, 12]}, "hit"], [3, {}]], [_lance(6, -45, 0.8).merged({"spot": [26, 56]}), Red.burst(6, 0.7, 5, [28, 54])]),
		_move("attack_air_diag_down_light_06_mlynek", "Mill: two circles over the shoulder, each one deeper.", [
			[2, {"lean": 0, "bow": -1, "r": [2, 12], "a": 130, "l": Red.FREE_HAND}], [3, Kit.mix(SLOPE, {"x": 2, "lean": 34, "a": -44}), "hit"],
			[4, {"h": 80, "lean": 4, "bow": -1, "r": [0, 14], "a": -232, "fa": [13, 11], "ba": [2, 15]}, "lin"], [3, Kit.mix(SLOPE, {"a": -412}), "hit"]], [Red.slash(2, 4, 7), Red.slash(9, 4, 8, 1.15)]),
		_move("attack_air_diag_down_light_07_salto", "Somersault: over forwards, the blade comes down out of the turn.", [
			[2, {"lean": 30, "bow": -5, "head": 22, "r": [4, 8], "a": 128, "fa": [14, 8], "ba": [8, 12]}, "out"],
			[5, {"h": 82, "flip": 220, "r": [8, 11], "a": 128}, "lin"], [3, Kit.mix(SLOPE, {"flip": 360}), "hit"]], [Red.slash(2, 9, 6, 1.1)]),
		_move("attack_air_diag_down_light_08_fala", "Wave: the crescent is thrown down and ahead.", [
			[4, HIGH, "out"], [3, SLOPE, "hit"]], [_wave(4, -42)], {"a": -60}),
		_move("attack_air_diag_down_light_09_swider", "Drill: down the slope, turning round the sword.", [
			[3, {"x": -2, "h": 82, "lean": 10, "bow": -4, "head": 20, "r": [2, 4], "a": -40, "fa": [13, 8], "ba": [7, 11]}, "out"],
			[7, {"x": 7, "h": 74, "lean": 108, "bow": -1, "head": 8, "r": [14, 12], "a": -45, "roll": 720, "fa": [-20, -16], "ba": [-22, -12]}, "hit"]], [Red.slash(3, 7, 5), _lance(10, -45, 1.05)]),
		_move("attack_air_diag_down_light_10_nurek", "Diver: he tips over head first after the sword and rolls on out of it.", [
			[3, {"h": 80, "lean": 10, "bow": -4, "head": 20, "r": [2, 14], "a": 110, "l": [2, 13], "fa": [13, 8], "ba": [7, 11]}, "out"],
			[4, {"x": 5, "h": 78, "lean": 4, "bow": 0, "head": 10, "flip": 134, "r": [3, 19], "a": 88, "l": [2, 18], "fa": [2, 28], "ba": [-5, 27]}, "hit"],
			[4, {"lean": 24, "bow": -5, "flip": 300, "r": [10, 6], "a": 130, "fa": [14, 8], "ba": [8, 12]}, "lin"]], [Red.slash(3, 5, 4), _lance(7, -45, 0.9)], {"flip": 360}),
	]


static func _down() -> Array[Dictionary]:
	return [
		_move("attack_air_down_light_02_dobicie", "Stab: both hands on the handle over his head, then the point goes straight down under him.", [
			[4, PERCH, "out"], [2, PLUNGE, "hit"]], [_lance(6, -90)]),
		_move("attack_air_down_light_03_wahadlo", "Pendulum: the sword swings through under his feet from the back to the front, the knees go up over it.", [
			[4, Kit.mix(COIL, {"r": [-15, -3], "a": 178}), "out"],
			[4, {"h": 79, "lean": 26, "bow": -5, "head": 20, "r": [13, -8], "a": 336, "l": [-12, 2], "fa": [15, 3], "ba": [11, 5]}, "hit"]], [Red.slash(4, 6, 4, 1.05)], {"a": 362, "r": [16, -2]}),
		_move("attack_air_down_light_04_sruba", "Screw: he turns once round himself on the way down, the point under him like a drill.", [
			[4, PERCH, "out"], [6, Kit.mix(PLUNGE, {"lean": 10, "bow": -2, "yaw": 360, "r": [6, -8], "l": [4, -5], "fa": [5, 16], "ba": [-6, 17]}), "hit"]], [Red.burst(9, 0.6, 3, [6, 46]), _lance(10, -90, 1.05)]),
		_move("attack_air_down_light_05_deptanie", "Stomp: both boots straight down, the sword over his head for the weight.", [
			[4, {"h": 80, "lean": 14, "bow": -5, "head": 24, "r": [0, 15], "a": 122, "l": [0, 14], "fa": [10, 4], "ba": [7, 6]}, "out"],
			[2, {"h": 77, "lean": -4, "bow": 0, "head": 34, "r": [-2, 19], "a": 104, "l": [-3, 18], "fa": [5, 28], "ba": [0, 28]}, "hit"], [3, {}]], [Red.burst(6, 0.9, 5, [3, 46])]),
		_move("attack_air_down_light_06_mlynek", "Mill: the sword goes round twice under him like a saw.", [
			[2, {"h": 79, "lean": 24, "bow": -5, "head": 20, "r": [4, -5], "a": 170, "l": Red.FREE_HAND, "fa": [14, 5], "ba": [9, 7]}],
			[4, {"r": [6, -9], "a": 430}, "hit"], [4, {"h": 81, "a": 690}, "hit"]], [Red.slash(2, 6, 7), Red.slash(7, 4, 8, 1.1)]),
		_move("attack_air_down_light_07_salto", "Somersault: over forwards and the blade comes out of it straight down.", [
			[2, {"lean": 30, "bow": -5, "head": 22, "r": [4, 8], "a": 128, "fa": [14, 8], "ba": [8, 12]}, "out"],
			[5, {"h": 82, "flip": 220, "r": [8, 11], "a": 128}, "lin"], [3, Kit.mix(SLOPE, {"x": 0, "flip": 360, "r": [10, -10], "a": -84}), "hit"]], [Red.slash(2, 9, 6, 1.1)]),
		_move("attack_air_down_light_08_fala", "Wave: a cut under his own feet throws the crescent straight down.", [
			[4, Kit.mix(COIL, {"r": [-15, -3], "a": 176}), "out"],
			[3, {"h": 80, "lean": 24, "bow": -5, "head": 20, "r": [12, -8], "a": 344, "l": [-12, 2], "fa": [15, 3], "ba": [11, 5]}, "hit"]], [_wave(4, -90)], {"a": 366, "r": [16, -1]}),
		_move("attack_air_down_light_09_nurek", "Diver: head first behind the sword, straight down, and round out of it.", [
			[3, {"h": 80, "lean": 10, "bow": -4, "head": 20, "r": [2, 14], "a": 110, "l": [2, 13], "fa": [13, 8], "ba": [7, 11]}, "out"],
			[4, {"h": 80, "lean": 0, "bow": 0, "head": 10, "flip": 180, "r": [2, 19], "a": 90, "l": [1, 18], "fa": [3, 28], "ba": [-4, 28]}, "hit"],
			[4, {"lean": 24, "bow": -5, "flip": 310, "r": [10, 6], "a": 130, "fa": [14, 8], "ba": [8, 12]}, "lin"]], [Red.slash(3, 5, 4), _lance(7, -90)], {"flip": 360}),
		_move("attack_air_down_light_10_dwa_ciecia", "Two cuts: across under him to the back, and to the front again.", [
			[3, {"h": 79, "lean": 18, "bow": -4, "head": 20, "r": [15, 0], "a": 366, "l": [-12, 2], "fa": [14, 6], "ba": [8, 9]}, "out"],
			[3, {"lean": 30, "r": [-12, -9], "a": 206, "l": [10, -4]}, "hit"], [1, {}], [3, {"lean": 22, "r": [13, -8], "a": 340, "l": [-12, 2]}, "hit"]], [Red.slash(3, 4, 4), Red.slash(7, 4, 5, 1.15)], {"a": 362}),
	]
