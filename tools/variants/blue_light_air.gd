extends RefCounted
## Blue's light attacks in the air (#231), in the manner of the ground attacks Dawid picked (Młynek, Kolec,
## Kolano, Wir): the butt end and the blade taking turns, knees driven into the blow, whole turns. Ten
## each straight ahead, diagonally up, up, diagonally down and down, to the right and as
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
		_move("attack_air_side_light_01_mlynek", "Windmill: the butt end hits first, the spear rolls over the top and the blade comes down as the legs scissor.", [
			[4, {"x": -2, "lean": -8, "bow": 1, "r": [-2, 1], "a": 72, "g": 10, "fa": [14, 11], "ba": [4, 17]}, "out"],
			[2, {"x": 3, "lean": 22, "bow": -2, "r": [17, -2], "a": 182, "fa": [-8, 26], "ba": [17, 13]}, "hit"],
			[4, {"h": 87, "lean": -6, "bow": 2, "r": [3, 15], "a": 96, "g": 9, "fa": [8, 14], "ba": [10, 12]}, "out"],
			[3, Kit.mix(FLAT, {"r": [18, -4], "a": -10}), "hit"]]),
		_move("attack_air_side_light_02_igla", "Needle: he gathers over the shaft and shoots out flat, one hand at the very end.", [
			[5, Kit.mix(COIL, TUCK), "out"],
			[2, Kit.mix(FLAT, {"x": 8, "lean": 44, "head": -20, "r": [21, 2], "l": [-16, 2], "fa": [-10, 27], "ba": [-30, 11]}), "hit"],
			[3, {"x": 10}, "out"]],
			[Light._bolt(7, 0.65)]),
		_move("attack_air_side_light_03_kolano", "Knee: the back knee drives forward under the thrust.", [
			[4, Kit.mix(COIL, {"ba": [-20, 20], "fa": [8, 24]}), "out"],
			[3, Kit.mix(FLAT, {"lean": 14, "bow": 1, "head": -6, "r": [20, -1], "fa": [-14, 28], "ba": [20, 9]}), "hit"],
			[3, {"x": 8}, "out"]],
			[_crystal(6, 88, 98, 0.32, 3)]),
		_move("attack_air_side_light_04_wir", "Whirl: one level turn with the knees in, the blade cuts all the way round and stops on the point, where ice breaks out.", [
			[3, Kit.mix(COIL, {"yaw": -45}), "out"],
			[6, Kit.mix(TUCK, {"lean": 10, "r": [16, -3], "a": 2, "yaw": 300}), "in"],
			[3, Kit.mix(FLAT, {"yaw": 360}), "hit"]],
			[Light._charge(3, 10), _crystal(11, 88, 98, 0.34, 4)]),
		_move("attack_air_side_light_05_z_gory", "From above: bent back like a bow with both arms high, he folds and the blade falls in front of him.", [
			[5, {"h": 87, "lean": -20, "bow": 5, "head": -8, "r": [-5, 19], "a": 136, "g": 11, "fa": [4, 25], "ba": [-20, 21]}, "out"],
			[3, Kit.mix(TUCK, {"x": 4, "h": 82, "lean": 42, "head": -8, "r": [18, -7], "a": -18, "fa": [18, 12], "ba": [8, 18]}), "hit"]],
			[_crystal(8, 90, 74, 0.34, 7)], {"a": -26}),
		_move("attack_air_side_light_06_trojzab", "Trident: three stabs, high, low, middle, the legs run on in the air.", [
			[3, COIL, "out"],
			[2, Kit.mix(FLAT, {"x": 1, "lean": 16, "r": [18, 4], "a": 12, "fa": [16, 17], "ba": [-18, 23]}), "hit"],
			[2, {"lean": 4, "r": [-10, -7], "a": -6}, "out"],
			[2, {"x": 4, "lean": 26, "r": [18, -4], "a": -13, "fa": [-16, 23], "ba": [16, 17]}, "hit"],
			[3, {"lean": 4, "r": [-13, -6], "a": 2, "fa": [6, 20], "ba": [8, 18]}, "out"],
			[2, Kit.mix(FLAT, {"x": 8}), "hit"]]),
		_move("attack_air_side_light_07_salto", "Somersault: he rolls forward round the spear and unrolls into the cut.", [
			[3, Kit.mix(TUCK, {"r": [4, 6], "a": 100, "g": 11}), "out"],
			[4, Kit.mix(TUCK, {"h": 88, "flip": 150, "r": [6, 6], "a": 260}), "in"],
			[3, {"flip": 290, "r": [8, 12], "a": 400}, "lin"],
			[3, Kit.mix(FLAT, {"flip": 360, "r": [18, -4], "a": 348}), "hit"]]),
		_move("attack_air_side_light_08_strzala", "Arrow: body, legs and spear one flat line, a bolt runs down it.", [
			[5, Kit.mix(COIL, TUCK), "out"],
			[3, {"x": 9, "h": 86, "lean": 74, "bow": -1, "head": -40, "r": [20, 7], "a": 0, "g": 12, "fa": [-29, 9], "ba": [-31, 4]}, "hit"],
			[4, {"x": 12}, "out"]],
			[Light._charge(4, 8), Light._bolt(8, 0.6, 3)]),
		_move("attack_air_side_light_09_smiglo", "Propeller: the spear spins once in front of him and stops dead in the thrust.", [
			[3, {"lean": -2, "r": [4, 0], "a": 80, "g": 8, "fa": [14, 12], "ba": [4, 17]}, "out"],
			[4, {"x": 2, "lean": 12, "r": [15, 0], "a": -140, "fa": [8, 20], "ba": [-10, 24]}, "hit"],
			[4, Kit.mix(COIL, {"x": 0, "a": -358, "g": 13}), "lin"],
			[2, Kit.mix(FLAT, {"a": -360}), "hit"]]),
		_move("attack_air_side_light_10_nozyce", "Scissors: a cut down, the legs swap, and the blade tears back up through it.", [
			[4, {"lean": -14, "bow": 3, "r": [-4, 14], "a": 116, "g": 11, "fa": [16, 14], "ba": [-14, 22]}, "out"],
			[3, {"x": 3, "lean": 30, "bow": -4, "r": [16, -8], "a": -26, "fa": [-20, 20], "ba": [16, 14]}, "hit"],
			[2, {"a": -32}, "out"],
			[3, {"x": 5, "h": 87, "lean": -8, "bow": 3, "r": [16, 8], "a": 34, "fa": [17, 13], "ba": [-22, 22]}, "hit"]], [], {"a": 48}),
	]


static func _diagonal_up() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_up_light_01_kolec", "Hook: the butt cracks up, the spear spins round his hand and the blade finishes higher.", [
			[4, Kit.mix(TUCK, {"r": [2, -11], "a": 118, "g": 10}), "out"],
			[2, {"x": 2, "h": 86, "lean": 4, "bow": 1, "r": [17, 9], "a": 226, "fa": [16, 14], "ba": [-14, 26]}, "hit"],
			[4, Kit.mix(TUCK, {"lean": 10, "r": [-4, 0], "a": 390, "g": 9}), "in"],
			[2, Kit.mix(RISE, {"a": 406}), "hit"]]),
		_move("attack_air_diag_up_light_02_kolano", "Knee: the back knee drives up behind the blade.", [
			[4, {"x": -3, "h": 82, "lean": 14, "bow": -4, "r": [-12, -9], "a": 42, "g": 14, "fa": [10, 18], "ba": [-14, 21]}, "out"],
			[3, Kit.mix(RISE, {"lean": 14, "fa": [-8, 31], "ba": [18, 4]}), "hit"],
			[3, {"h": 89}, "out"]],
			[Light._bolt(7, 0.65, 2)]),
		_move("attack_air_diag_up_light_03_sprezyna", "Spring: rolled up small, then the whole line snaps open along the slope.", [
			[5, Kit.mix(TUCK, {"x": -4, "h": 81, "lean": 34, "r": [-14, -4], "a": 36, "g": 14}), "out"],
			[2, Kit.mix(RISE, {"x": 5, "lean": 38, "head": -22, "r": [17, 14], "fa": [-18, 27], "ba": [-24, 22]}), "hit"],
			[3, {"x": 7, "h": 90}, "out"]],
			[_crystal(7, 74, 158, 0.32, 6)]),
		_move("attack_air_diag_up_light_04_rozdarcie", "Rip: the point starts under his feet, tears up past the target and falls back into a stab.", [
			[4, Kit.mix(TUCK, {"lean": 28, "r": [7, -12], "a": -56, "g": 10}), "out"],
			[4, {"x": 2, "h": 87, "lean": -12, "bow": 4, "r": [13, 12], "a": 74, "fa": [15, 18], "ba": [-19, 25]}, "hit"],
			[3, {"lean": 8, "bow": -2, "r": [-9, -7], "a": 44, "fa": [14, 9], "ba": [6, 13]}, "out"],
			[2, RISE, "hit"]]),
		_move("attack_air_diag_up_light_05_wir", "Whirl: a tucked turn that opens upwards.", [
			[3, Kit.mix(TUCK, {"r": [10, -6], "a": 6, "g": 11, "yaw": -45}), "out"],
			[6, {"r": [15, -2], "a": 14, "yaw": 300, "lean": 10}, "in"],
			[3, Kit.mix(RISE, {"yaw": 360}), "hit"]],
			[Light._charge(3, 10)]),
		_move("attack_air_diag_up_light_06_salto", "Backflip: the blade swings up in front and pulls him over backwards.", [
			[4, Kit.mix(TUCK, {"r": [7, -12], "a": -20, "g": 11}), "out"],
			[3, {"h": 88, "lean": -14, "bow": 4, "head": -10, "r": [14, 10], "a": 40, "flip": -20, "fa": [16, 20], "ba": [-6, 30]}, "hit"],
			[5, Kit.mix(TUCK, {"x": -3, "h": 90, "r": [9, 4], "a": -90, "flip": -210}), "out"],
			[4, {"h": 86, "lean": 8, "bow": -1, "r": [2, -4], "a": -335, "flip": -350, "fa": [12, 18], "ba": [-3, 24]}, "lin"]]),
		_move("attack_air_diag_up_light_07_wachlarz", "Fan: three stabs, each a little higher.", [
			[3, Kit.mix(COIL, {"a": 24}), "out"],
			[2, Kit.mix(RISE, {"x": 0, "h": 84, "r": [18, 3], "a": 24, "lean": 20, "fa": [14, 16], "ba": [-16, 25]}), "hit"],
			[2, {"lean": 8, "r": [-7, -7], "a": 36}],
			[2, {"x": 2, "h": 86, "lean": 18, "r": [17, 9], "a": 42, "fa": [-12, 26], "ba": [14, 16]}, "hit"],
			[3, {"lean": 6, "r": [-8, -8], "a": 52, "fa": [8, 16], "ba": [6, 15]}],
			[2, Kit.mix(RISE, {"h": 88, "r": [13, 16], "a": 58}), "hit"]],
			[Light._charge(3, 12)]),
		_move("attack_air_diag_up_light_08_na_cala_dlugosc", "Full length: one hand sends the whole shaft up the slope and catches it again.", [
			[5, {"x": -5, "h": 82, "lean": 2, "bow": 1, "r": [-17, -9], "a": 32, "g": 16, "fa": [16, 9], "ba": [5, 14]}, "out"],
			[2, Kit.mix(RISE, {"x": 6, "lean": 40, "head": -22, "r": [18, 14], "a": 42, "l": [-17, -6], "fa": [10, 20], "ba": [-26, 20]}), "hit"],
			[4, {"x": 7, "ring": 2.5}, "out"],
			[4, {"x": 3, "lean": 10, "r": [6, 2], "a": 70, "grip": true, "g": 10, "fa": [12, 17], "ba": [-4, 24]}, "in"]],
			[_crystal(7, 80, 146, 0.32, 8)]),
		_move("attack_air_diag_up_light_09_smiglo", "Propeller: the spear spins up in front of him and stops on the diagonal.", [
			[3, Kit.mix(TUCK, {"lean": 6, "r": [6, 0], "a": 70, "g": 8}), "out"],
			[4, {"x": 2, "h": 86, "lean": 6, "bow": 0, "r": [15, 5], "a": -140, "fa": [15, 16], "ba": [-10, 26]}, "hit"],
			[4, Kit.mix(TUCK, {"x": 0, "lean": 14, "r": [-8, -7], "a": -318, "g": 12}), "lin"],
			[2, Kit.mix(RISE, {"a": -314}), "hit"]]),
		_move("attack_air_diag_up_light_10_luk", "Bow: bent all the way back, the blade is whipped up over the front foot.", [
			[4, {"x": -2, "h": 82, "lean": 30, "bow": -5, "r": [11, -9], "a": -24, "g": 9, "fa": [6, 16], "ba": [-18, 18]}, "out"],
			[3, {"x": 4, "h": 88, "lean": -16, "bow": 5, "head": -8, "r": [17, 9], "a": 48, "fa": [25, 15], "ba": [-12, 29]}, "hit"]],
			[Light._bolt(7, 0.6, 5)], {"a": 72, "lean": -20}),
	]


static func _up() -> Array[Dictionary]:
	return [
		_move("attack_air_up_light_01_kolano", "Knee drive: gathered under the spear, one leg shoots down, the other knee goes up with the blade.", [
			[4, UNDER, "out"], [1, {"h": 81}],
			[2, Kit.mix(REACH, {"lean": -2, "fa": [1, 32.5], "ba": [17, 5]}), "hit"],
			[3, {"h": 90}, "out"]]),
		_move("attack_air_up_light_02_mlynek", "Windmill: the butt end cracks up, he sinks under the spear as it rolls over, the blade follows.", [
			[4, Kit.mix(UNDER, {"r": [9, -4], "a": 150, "g": 10}), "out"],
			[2, Kit.mix(REACH, {"h": 86, "r": [9, 18], "a": 250, "fa": [14, 16], "ba": [-9, 29]}), "hit"],
			[5, Kit.mix(UNDER, {"r": [7, -6], "a": 88, "g": 11}), "out"],
			[2, REACH, "hit"]]),
		_move("attack_air_up_light_03_wir", "Whirl: a tucked turn with the spear low round him unwinds straight up.", [
			[3, Kit.mix(UNDER, {"yaw": -45, "r": [11, -4], "a": 10, "g": 10}), "out"],
			[6, {"r": [14, -5], "a": 8, "yaw": 310}, "in"],
			[3, Kit.mix(REACH, {"yaw": 360}), "hit"]],
			[Light._charge(3, 10)]),
		_move("attack_air_up_light_04_wyprost", "Stretch: rolled up small, then one line from the toes to the point.", [
			[5, Kit.mix(UNDER, {"h": 80, "lean": 28, "r": [8, -11]}), "out"],
			[2, Kit.mix(REACH, {"h": 90, "lean": -1, "bow": 0, "r": [2, 22], "fa": [1, 32.5], "ba": [-2, 32.5]}), "hit"],
			[3, {"h": 92}, "out"]],
			[Light._bolt(7, 0.7, 2)]),
		_move("attack_air_up_light_05_luk", "Arc: the blade starts under his feet, passes in front and is thrown overhead, his back bends after it.", [
			[4, Kit.mix(UNDER, {"lean": 30, "r": [10, -11], "a": -40, "g": 10}), "out"],
			[4, Kit.mix(REACH, {"lean": -12, "bow": 5, "r": [3, 21], "a": 96, "fa": [14, 26], "ba": [-14, 27]}), "hit"]], [], {"a": 114, "lean": -16}),
		_move("attack_air_up_light_06_dwa_stopnie", "Two steps: a short stab, the knees pull in again, and the second one takes the whole body.", [
			[3, UNDER, "out"],
			[2, Kit.mix(REACH, {"h": 85, "lean": -2, "r": [8, 17], "a": 82, "fa": [15, 14], "ba": [-8, 25]}), "hit"],
			[3, Kit.mix(UNDER, {"r": [7, -10], "a": 90}), "out"],
			[2, Kit.mix(REACH, {"h": 90}), "hit"]],
			[_crystal(10, 6, 184, 0.3, 4)]),
		_move("attack_air_up_light_07_zza_plecow", "Over the shoulder: the spear lies along his back, the body opens and throws it over and up.", [
			[5, Kit.mix(UNDER, {"lean": 32, "r": [-2, 5], "a": 200, "g": 10}), "out"],
			[4, Kit.mix(REACH, {"lean": 0, "r": [7, 21], "a": 84, "fa": [-8, 31], "ba": [14, 14]}), "hit"]], [], {"a": 76}),
		_move("attack_air_up_light_08_korona", "Crown: the spear draws a circle over his head and stands up out of it.", [
			[3, {"h": 85, "lean": 0, "r": [4, 16], "a": 40, "g": 7, "fa": [14, 12], "ba": [4, 17]}, "out"],
			[6, {"h": 86, "r": [3, 18], "a": 330, "fa": [8, 20], "ba": [-10, 24]}, "hit"],
			[3, Kit.mix(UNDER, {"r": [7, 0], "a": 440, "g": 11}), "out"],
			[2, Kit.mix(REACH, {"a": 450}), "hit"]],
			[Light._charge(2, 11)]),
		_move("attack_air_up_light_09_na_cala_dlugosc", "Full length: one hand under the end of the shaft, the other arm swings down as he stretches.", [
			[5, Kit.mix(UNDER, {"r": [9, -13], "g": 16}), "out"],
			[2, Kit.mix(REACH, {"h": 90, "lean": 6, "r": [4, 22], "l": [-10, -17], "fa": [13, 11], "ba": [-5, 32]}), "hit"],
			[4, {"ring": 2.0}, "out"],
			[4, {"h": 86, "lean": 6, "r": [6, 8], "a": 80, "grip": true, "g": 11, "fa": [11, 19], "ba": [-6, 27]}, "in"]],
			[_crystal(7, 8, 188, 0.32, 3)]),
		_move("attack_air_up_light_10_salto", "Backflip: he kicks over backwards and the blade comes out of the roll straight up.", [
			[3, Kit.mix(UNDER, {"r": [7, 0], "a": 60}), "out"],
			[4, {"h": 87, "flip": -150, "a": -70, "r": [7, 4]}, "in"],
			[3, {"flip": -300, "a": -220, "r": [7, -4]}, "lin"],
			[2, Kit.mix(REACH, {"flip": -360, "a": -270}), "hit"]]),
	]


static func _diagonal_down() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_down_light_01_kolec", "Hook: the butt end strikes down the slope, the spear rolls over the top and the blade goes in after it.", [
			[4, {"h": 87, "lean": -10, "bow": 3, "r": [0, 13], "a": 200, "g": 10, "fa": [15, 10], "ba": [5, 14]}, "out"],
			[2, {"x": 2, "h": 84, "lean": 28, "bow": -3, "r": [17, -6], "a": 140, "fa": [16, 14], "ba": [-20, 19]}, "hit"],
			[4, Kit.mix(OVER, {"x": 0, "r": [0, 14], "a": 40, "g": 10}), "out"],
			[3, DIVE, "hit"]]),
		_move("attack_air_diag_down_light_02_zadlo", "Sting: one hand sends the whole shaft down the slope.", [
			[5, OVER, "out"],
			[2, Kit.mix(DIVE, {"x": 7, "r": [18, -12], "l": [-15, 9]}), "hit"],
			[3, {"x": 9, "h": 80}, "out"]],
			[Light._bolt(7, 0.65, 4)]),
		_move("attack_air_diag_down_light_03_z_gory", "From above: bent back like a bow, he folds over the falling blade.", [
			[5, {"h": 88, "lean": -22, "bow": 5, "head": -6, "r": [-5, 19], "a": 140, "g": 11, "fa": [2, 25], "ba": [-22, 19]}, "out"],
			[3, Kit.mix(TUCK, {"x": 4, "h": 81, "lean": 52, "r": [16, -12], "a": -48, "fa": [16, 13], "ba": [4, 19]}), "hit"]],
			[_crystal(8, 70, 40, 0.34, 2)], {"a": -58}),
		_move("attack_air_diag_down_light_04_nurek", "Dive: he tips over and goes down the slope head first behind the point.", [
			[4, OVER, "out"],
			[3, Kit.mix(DIVE, {"lean": 104, "head": -40, "bow": -1, "r": [17, -13], "fa": [-24, -10], "ba": [-27, -17]}), "hit"],
			[4, {"x": 9, "h": 79}, "out"],
			[3, Kit.mix(TUCK, {"x": 4, "h": 82, "lean": 44, "head": 0, "r": [8, -6], "a": -14})]],
			[Light._charge(3, 9)]),
		_move("attack_air_diag_down_light_05_wir", "Whirl: a turn with the spear out, the end of it falls down the slope.", [
			[3, Kit.mix(OVER, {"yaw": -45, "a": -10}), "out"],
			[6, Kit.mix(TUCK, {"lean": 8, "r": [15, 1], "a": -6, "yaw": 300}), "in"],
			[3, Kit.mix(DIVE, {"yaw": 360}), "hit"]]),
		_move("attack_air_diag_down_light_06_salto", "Somersault: a roll forward, the blade comes down out of it like an axe.", [
			[3, Kit.mix(TUCK, {"r": [4, 6], "a": 100, "g": 11}), "out"],
			[4, Kit.mix(TUCK, {"h": 88, "flip": 150, "r": [6, 6], "a": 260}), "in"],
			[3, {"flip": 290, "r": [8, 12], "a": 395}, "lin"],
			[3, Kit.mix(DIVE, {"flip": 360, "r": [17, -10], "a": 314}), "hit"]],
			[_crystal(13, 72, 38, 0.34, 5)]),
		_move("attack_air_diag_down_light_07_grad", "Hail: three quick stabs down the slope, steeper each time.", [
			[3, OVER, "out"],
			[2, Kit.mix(DIVE, {"x": 1, "h": 85, "lean": 28, "r": [18, -3], "a": -28, "fa": [15, 14], "ba": [-20, 20]}), "hit"],
			[2, {"lean": 10, "r": [-4, 4], "a": -36}],
			[2, {"x": 3, "h": 84, "lean": 34, "r": [17, -8], "a": -42, "fa": [-16, 22], "ba": [14, 15]}, "hit"],
			[3, {"lean": 10, "r": [-4, 7], "a": -50, "fa": [8, 14], "ba": [6, 14]}],
			[2, Kit.mix(DIVE, {"r": [14, -13], "a": -56}), "hit"]],
			[Light._charge(3, 12)]),
		_move("attack_air_diag_down_light_08_kolano", "Knee: he drops in behind his knee, the spear goes past it into the target.", [
			[4, Kit.mix(OVER, {"ba": [-18, 18], "fa": [4, 22]}), "out"],
			[3, Kit.mix(DIVE, {"lean": 26, "bow": -2, "r": [19, -8], "fa": [-22, 22], "ba": [21, 13]}), "hit"],
			[3, {"x": 7, "h": 80}, "out"]]),
		_move("attack_air_diag_down_light_09_nozyce", "Scissors: a cut down across, and before it stops the blade is torn back up, legs swapping.", [
			[4, {"h": 87, "lean": -12, "bow": 3, "r": [-3, 15], "a": 118, "g": 11, "fa": [16, 13], "ba": [-12, 22]}, "out"],
			[3, Kit.mix(DIVE, {"lean": 38, "r": [15, -11], "a": -56, "fa": [-22, 18], "ba": [16, 13]}), "hit"],
			[2, {"a": -64}, "out"],
			[3, {"x": 4, "h": 86, "lean": 6, "bow": 1, "head": 0, "r": [18, -4], "a": -14, "fa": [17, 12], "ba": [-22, 21]}, "hit"]], [], {"a": 0}),
		_move("attack_air_diag_down_light_10_smiglo", "Propeller: the spear spins in front of him, stops on the slope and goes in.", [
			[3, {"h": 86, "lean": -4, "r": [4, 6], "a": 90, "g": 8, "fa": [14, 11], "ba": [4, 16]}, "out"],
			[4, {"x": 2, "lean": 14, "r": [15, 0], "a": -150, "fa": [6, 20], "ba": [-12, 23]}, "hit"],
			[4, Kit.mix(OVER, {"x": 0, "a": -396, "g": 12}), "lin"],
			[2, Kit.mix(DIVE, {"a": -404}), "hit"]],
			[Light._bolt(13, 0.6, 6)]),
	]


static func _down() -> Array[Dictionary]:
	return [
		_move("attack_air_down_light_01_grot", "Spike: high over the spear with the knees in, then everything drops into the point.", [
			[4, PERCH, "out"], [1, {"h": 89}],
			[2, STAB, "hit"], [3, {"h": 79}, "out"]]),
		_move("attack_air_down_light_02_mlynek", "Windmill: the butt end stamps down, the spear turns over in front of him and the blade follows.", [
			[4, Kit.mix(PERCH, {"a": 88, "g": 11}), "out"],
			[2, Kit.mix(STAB, {"h": 84, "lean": 16, "r": [12, -4], "a": 92, "g": 11, "fa": [15, 12], "ba": [-14, 21]}), "hit"],
			[5, Kit.mix(PERCH, {"r": [9, 16], "a": -80, "g": -9}), "out"],
			[2, STAB, "hit"]]),
		_move("attack_air_down_light_03_kolana", "Knees: both knees pulled to the chest, he comes down on the shaft with all his weight.", [
			[4, Kit.mix(PERCH, {"fa": [6, 26], "ba": [-10, 26], "lean": -10}), "out"],
			[3, Kit.mix(STAB, {"h": 82, "lean": 30, "bow": -5, "r": [12, -4], "fa": [15, 4], "ba": [9, 7]}), "hit"],
			[3, {"h": 79}, "out"]],
			[Light._bolt(7, 0.65, 3)]),
		_move("attack_air_down_light_04_swider", "Drill: one full turn round the spear as it goes down.", [
			[3, Kit.mix(PERCH, {"yaw": -45}), "out"],
			[5, {"yaw": 260, "h": 89}, "in"],
			[3, Kit.mix(STAB, {"yaw": 360}), "hit"]],
			[Light._charge(3, 9)]),
		_move("attack_air_down_light_05_salto", "Somersault: a roll forward that ends in the stab.", [
			[3, Kit.mix(TUCK, {"r": [6, 6], "a": 40, "g": 10}), "out"],
			[4, Kit.mix(TUCK, {"h": 88, "flip": 150, "r": [7, 6], "a": 140, "g": 0}), "in"],
			[3, {"flip": 300, "r": [8, 14], "a": 220, "g": -10}, "lin"],
			[2, Kit.mix(STAB, {"flip": 360, "a": 270}), "hit"]]),
		_move("attack_air_down_light_06_pod_stopami", "Under the feet: the knees jump up and the blade sweeps through below them.", [
			[4, {"h": 84, "lean": -8, "bow": 2, "r": [12, 4], "a": 24, "g": 9, "fa": [10, 22], "ba": [-12, 24]}, "out"],
			[4, Kit.mix(TUCK, {"h": 88, "lean": 34, "r": [13, -13], "a": -84, "fa": [15, 3], "ba": [8, 5]}), "hit"]], [], {"a": -124}),
		_move("attack_air_down_light_07_seria", "Three stabs: his legs run over them, the last one goes all the way.", [
			[3, PERCH, "out"],
			[2, Kit.mix(STAB, {"h": 85, "lean": 10, "r": [9, 4], "a": -94, "fa": [15, 13], "ba": [-14, 21]}), "hit"],
			[2, {"r": [9, 14], "a": -88}],
			[2, {"h": 84, "lean": 14, "r": [13, 1], "a": -82, "fa": [-14, 22], "ba": [15, 12]}, "hit"],
			[3, {"h": 86, "lean": 0, "r": [9, 15], "a": -89, "fa": [12, 10], "ba": [6, 12]}],
			[2, STAB, "hit"]],
			[Light._charge(3, 12)]),
		_move("attack_air_down_light_08_z_gory", "Axe: the blade comes from behind his head in front of him and all the way down.", [
			[5, {"h": 88, "lean": -20, "bow": 5, "r": [-4, 19], "a": 134, "g": 11, "fa": [4, 25], "ba": [-20, 20]}, "out"],
			[4, Kit.mix(TUCK, {"h": 81, "lean": 46, "head": 4, "r": [13, -11], "a": -84, "fa": [17, 11], "ba": [6, 16]}), "hit"]],
			[_crystal(9, 26, 18, 0.32, 6)], {"a": -96}),
		_move("attack_air_down_light_09_na_cala_dlugosc", "Full length: one hand pushes the end of the shaft straight down, the other arm flies up.", [
			[5, Kit.mix(PERCH, {"g": -9}), "out"],
			[2, Kit.mix(STAB, {"h": 82, "lean": 28, "r": [9, -17], "l": [-12, 15], "fa": [14, 8], "ba": [-22, 20]}), "hit"],
			[4, {"ring": 2.0}, "out"],
			[4, {"h": 85, "lean": 12, "bow": -1, "r": [12, -4], "a": -50, "grip": true, "g": 11, "fa": [12, 16], "ba": [-6, 24]}, "in"]],
			[_crystal(7, 20, 22, 0.3, 4)]),
		_move("attack_air_down_light_10_glowa_w_dol", "Head first: he tips right over and falls behind the point, body and spear one straight line.", [
			[4, Kit.mix(TUCK, {"h": 86, "r": [6, 8], "a": 20, "g": 11, "flip": 30}), "out"],
			[3, {"h": 95, "lean": 0, "bow": 0, "head": -10, "r": [4, 21], "a": 90, "g": 12, "flip": 178, "fa": [3, 32], "ba": [-6, 28]}, "hit"],
			[4, {"h": 94}, "out"],
			[5, Kit.mix(TUCK, {"h": 86, "r": [7, 0], "a": 330, "flip": 330}), "io"]],
			[Light._bolt(7, 0.7, 7)]),
	]
