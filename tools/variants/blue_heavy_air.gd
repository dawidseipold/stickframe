extends RefCounted
## Blue's heavy attacks in the air (#231), in the manner of the light ones Dawid picked (blue_light_air.gd:
## Wir, Łuk, Śmigło, Salto): turns, long arcs, spinning spears and rolls. A heavy one gathers deeper and
## hangs for a moment, turns twice where a light one turns once, then the blow is just as fast,
## carries on further and takes longer to come back from. Ice and lightning are bigger than in the light
## ones, still not in every move; lightning that strikes comes from the sky onto the point. Ten each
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
## Bent back like a bow, both arms high behind the head.
const BOW: Dictionary = {"x": -3, "h": 89, "lean": -24, "bow": 6, "head": -8, "r": [-6, 19], "a": 142, "g": 11, "fa": [2, 25], "ba": [-23, 18]}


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
		_move("attack_air_side_heavy_02_z_gory", "From above: bent back like a bow he hangs, then folds over the blade; the sky strikes where it stops.", [
			[8, BOW, "out"], [5, {"lean": -27, "a": 148}],
			[3, Kit.mix(TUCK, {"x": 6, "h": 81, "lean": 46, "head": -8, "r": [18, -8], "a": -20, "fa": [18, 12], "ba": [6, 18]}), "hit"]],
			[_sky(16, 85, 67, 1.1, 2)], {"a": -34}),
		_move("attack_air_side_heavy_03_kolec_i_kolano", "Hook and knee: the butt end hits, he rolls up under the turning spear, the knee drives the blade in.", [
			[7, {"x": -4, "lean": -12, "bow": 2, "r": [-3, 2], "a": 60, "g": 10, "fa": [14, 10], "ba": [4, 16]}, "out"], [3, {}],
			[3, {"x": 3, "lean": 26, "bow": -2, "r": [17, -2], "a": 184, "fa": [-12, 25], "ba": [17, 12]}, "hit"],
			[6, Kit.mix(COIL, {"x": -2, "lean": 6, "bow": -4, "a": 2, "fa": [10, 14], "ba": [-14, 20]}), "out"], [3, {}],
			[3, Kit.mix(FLAT, {"x": 9, "lean": 18, "bow": 1, "head": -6, "r": [20, 0], "fa": [-18, 27], "ba": [21, 8]}), "hit"]],
			[Light._bolt(25, 1.0, 4)]),
		_move("attack_air_side_heavy_04_smiglo", "Propeller: the spear spins twice in front of him, charging, and goes in.", [
			[6, {"x": -2, "lean": -4, "r": [4, 0], "a": 80, "g": 8, "fa": [14, 11], "ba": [4, 16]}, "out"], [3, {}],
			[5, {"x": 1, "lean": 10, "r": [15, 1], "a": -140, "fa": [10, 18], "ba": [-8, 23]}, "hit"],
			[5, {"x": 3, "a": -430, "fa": [-8, 23], "ba": [12, 17]}, "hit"],
			[5, Kit.mix(COIL, {"x": -1, "a": -718, "g": 13}), "lin"],
			[3, Kit.mix(FLAT, {"x": 9, "a": -720}), "hit"]],
			[Heavy._charge(8, 18), Light._bolt(27, 1.0, 6)]),
		_move("attack_air_side_heavy_05_podwojne_salto", "Double somersault: two rolls round the spear, the blade comes down out of the second one.", [
			[7, Kit.mix(TUCK, {"r": [4, 6], "a": 100, "g": 11}), "out"], [3, {}],
			[5, Kit.mix(TUCK, {"h": 90, "flip": 170, "r": [6, 6], "a": 280}), "in"],
			[4, {"flip": 350, "a": 460}, "lin"], [4, {"flip": 530, "a": 640}, "lin"],
			[3, {"flip": 655, "r": [8, 12], "a": 765}, "lin"],
			[3, Kit.mix(FLAT, {"x": 8, "h": 82, "flip": 720, "r": [18, -5], "a": 706}), "hit"]],
			[_crystal(29, 92, 82, 0.58, 5)]),
		_move("attack_air_side_heavy_06_taran", "Ram: rolled up behind the point he hangs, and the whole line of him leaves at once.", [
			[8, Kit.mix(COIL, Kit.mix(TUCK, {"x": -7, "lean": 30})), "out"], [5, {"x": -8}],
			[3, {"x": 14, "h": 86, "lean": 76, "bow": -1, "head": -42, "r": [20, 7], "a": 0, "g": 12, "fa": [-29, 9], "ba": [-31, 3]}, "hit"],
			[5, {"x": 18}, "out"]],
			[Heavy._charge(4, 16), Light._bolt(16, 1.1, 3)]),
		_move("attack_air_side_heavy_07_nozyce", "Scissors: a cut down, a cut back up, and the stab where they cross; the legs swap every time.", [
			[7, Kit.mix(BOW, {"a": 124, "lean": -16}), "out"], [3, {}],
			[3, {"x": 3, "h": 83, "lean": 32, "bow": -4, "r": [16, -8], "a": -30, "fa": [-20, 20], "ba": [16, 14]}, "hit"], [3, {"a": -38}, "out"],
			[4, {"x": 5, "h": 88, "lean": -12, "bow": 4, "r": [15, 10], "a": 52, "fa": [17, 13], "ba": [-22, 22]}, "hit"],
			[5, Kit.mix(COIL, {"x": 1, "a": 3}), "out"], [2, {}],
			[3, Kit.mix(FLAT, {"x": 10}), "hit"]]),
		_move("attack_air_side_heavy_08_zza_plecow", "Over the shoulder: the spear lies along his back, the hips open and it comes over in one long arc.", [
			[8, {"x": -4, "h": 85, "lean": 22, "bow": -5, "r": [-4, 5], "a": 204, "g": 10, "fa": [15, 9], "ba": [-10, 18]}, "out"], [4, {"a": 210}],
			[4, Kit.mix(FLAT, {"x": 7, "h": 82, "r": [18, -5], "a": -12}), "hit"]], [], {"a": -28}),
		_move("attack_air_side_heavy_09_na_cala_dlugosc", "Full length: one hand throws out the whole shaft, the other arm back; a crystal opens on the point.", [
			[8, Kit.mix(COIL, {"x": -7, "lean": -14, "bow": 4, "r": [-17, -4], "g": 16, "fa": [18, 7]}), "out"], [5, {"x": -8}],
			[3, Kit.mix(FLAT, {"x": 11, "lean": 48, "head": -22, "r": [21, 3], "l": [-16, 4], "fa": [-6, 26], "ba": [-30, 12]}), "hit"]],
			[_crystal(16, 102, 98, 0.6, 7)]),
		_move("attack_air_side_heavy_10_kosa", "Scythe: a level turn cuts all the way round, the spear rises out of it and falls like an axe.", [
			[7, Kit.mix(COIL, {"yaw": -60}), "out"], [3, {}],
			[7, Kit.mix(TUCK, {"lean": 12, "r": [17, -3], "a": 0, "yaw": 360}), "hit"],
			[6, Kit.mix(BOW, {"x": 0, "a": 128}), "out"], [2, {}],
			[3, Kit.mix(TUCK, {"x": 7, "h": 81, "lean": 46, "head": -8, "r": [18, -8], "a": -22, "fa": [18, 12], "ba": [6, 18]}), "hit"]],
			[_sky(28, 85, 66, 1.0, 6)], {"a": -32}),
	]


static func _diagonal_up() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_up_heavy_01_wielki_wir", "Great whirl: two turns, rolled up small in the first, and the second one opens upwards.", [
			[7, Kit.mix(TUCK, {"h": 82, "r": [10, -7], "a": 4, "g": 11, "yaw": -60}), "out"], [3, {}],
			[7, {"r": [14, -4], "a": 8, "yaw": 300}, "in"], [5, {"r": [16, 0], "a": 18, "yaw": 640, "lean": 10, "fa": [12, 16], "ba": [-10, 20]}, "hit"],
			[3, Kit.mix(RISE, {"x": 5, "h": 89, "yaw": 720}), "hit"]],
			[Heavy._charge(6, 18), _crystal(24, 72, 162, 0.55, 2)]),
		_move("attack_air_diag_up_heavy_02_kolec_i_kolano", "Hook and knee: the butt end lifts, the spear spins round his hand, the knee drives the blade up.", [
			[7, Kit.mix(TUCK, {"h": 82, "r": [1, -11], "a": 116, "g": 10}), "out"], [3, {}],
			[3, {"x": 3, "h": 87, "lean": 2, "bow": 2, "r": [17, 10], "a": 228, "fa": [16, 13], "ba": [-15, 26]}, "hit"],
			[6, {"x": -2, "h": 82, "lean": 16, "bow": -5, "r": [-10, -7], "a": 402, "g": 13, "fa": [10, 16], "ba": [-12, 20]}, "in"], [3, {}],
			[3, Kit.mix(RISE, {"x": 6, "h": 90, "lean": 16, "a": 407, "fa": [-9, 31], "ba": [18, 3]}), "hit"]],
			[Light._bolt(25, 1.0, 2)]),
		_move("attack_air_diag_up_heavy_03_smiglo", "Propeller: two turns of the spear, faster and faster, and it stops on the diagonal.", [
			[6, Kit.mix(TUCK, {"lean": 6, "r": [6, 0], "a": 70, "g": 8}), "out"], [3, {}],
			[5, {"x": 1, "h": 85, "lean": 4, "bow": 0, "r": [15, 4], "a": -140, "fa": [15, 16], "ba": [-10, 25]}, "hit"],
			[4, {"x": 3, "h": 87, "a": -430, "fa": [-10, 26], "ba": [14, 15]}, "hit"],
			[5, Kit.mix(TUCK, {"x": -1, "h": 83, "lean": 16, "r": [-9, -7], "a": -678, "g": 12}), "lin"],
			[3, Kit.mix(RISE, {"x": 6, "h": 90, "a": -674}), "hit"]],
			[Heavy._charge(8, 17), _crystal(25, 74, 163, 0.5, 6)]),
		_move("attack_air_diag_up_heavy_04_salto", "Backflip: the blade tears up in front, carries him over backwards and he stabs out of the roll.", [
			[7, Kit.mix(TUCK, {"h": 83, "r": [8, -12], "a": -34, "g": 11}), "out"], [3, {}],
			[4, {"h": 88, "lean": -16, "bow": 5, "head": -10, "r": [14, 10], "a": 40, "flip": -20, "fa": [16, 20], "ba": [-6, 30]}, "hit"],
			[5, Kit.mix(TUCK, {"x": -4, "h": 91, "r": [8, 4], "a": -80, "flip": -190}), "out"],
			[4, {"x": -5, "h": 86, "r": [-6, -4], "a": -290, "flip": -330}, "lin"], [2, {"flip": -350, "a": -312}],
			[3, Kit.mix(RISE, {"x": 6, "h": 90, "a": -314, "flip": -360}), "hit"]],
			[Light._bolt(28, 1.0, 3)]),
		_move("attack_air_diag_up_heavy_05_sprezyna", "Spring: rolled up as small as he gets, he hangs, and the whole line snaps open; the sky answers at the point.", [
			[8, Kit.mix(TUCK, {"x": -6, "h": 80, "lean": 38, "r": [-14, -3], "a": 36, "g": 14}), "out"], [5, {"h": 79}],
			[3, Kit.mix(RISE, {"x": 9, "h": 92, "lean": 40, "head": -24, "r": [17, 14], "fa": [-19, 27], "ba": [-25, 21]}), "hit"],
			[3, {"x": 11, "h": 94}, "out"]],
			[_sky(16, 73, 156, 1.1, 5)]),
		_move("attack_air_diag_up_heavy_06_rozdarcie", "Rip: from behind his feet the blade tears a half circle up past the target, hangs, and stabs back into it.", [
			[8, Kit.mix(TUCK, {"h": 83, "lean": 32, "r": [4, -13], "a": -96, "g": 10}), "out"], [4, {"a": -102}],
			[5, {"x": 3, "h": 89, "lean": -14, "bow": 5, "r": [13, 13], "a": 80, "fa": [15, 18], "ba": [-19, 25]}, "hit"], [3, {"a": 90}, "out"],
			[4, {"x": -1, "h": 84, "lean": 8, "bow": -3, "r": [-10, -7], "a": 44, "fa": [14, 9], "ba": [6, 13]}, "out"], [2, {}],
			[3, Kit.mix(RISE, {"x": 6, "h": 90}), "hit"]]),
		_move("attack_air_diag_up_heavy_07_luk", "Bow: folded over the spear, then bent all the way back behind one long cut; a crystal stays where it passed.", [
			[8, {"x": -4, "h": 81, "lean": 38, "bow": -6, "r": [8, -12], "a": -58, "g": 9, "fa": [8, 14], "ba": [-16, 17]}, "out"], [4, {"a": -64}],
			[4, {"x": 5, "h": 89, "lean": -18, "bow": 6, "head": -8, "r": [17, 10], "a": 50, "fa": [26, 13], "ba": [-14, 28]}, "hit"]],
			[_crystal(16, 62, 160, 0.55, 8)], {"a": 86, "lean": -24}),
		_move("attack_air_diag_up_heavy_08_na_cala_dlugosc", "Full length: one hand sends the whole shaft up the slope and holds it there.", [
			[8, {"x": -7, "h": 81, "lean": -2, "bow": 2, "r": [-17, -9], "a": 34, "g": 16, "fa": [17, 7], "ba": [5, 13]}, "out"], [5, {"x": -8}],
			[3, Kit.mix(RISE, {"x": 9, "h": 90, "lean": 42, "head": -24, "r": [18, 14], "a": 42, "l": [-17, -6], "fa": [10, 20], "ba": [-26, 20]}), "hit"]],
			[Heavy._charge(5, 14), Light._bolt(16, 1.1, 7)]),
		_move("attack_air_diag_up_heavy_09_zza_plecow", "Over the shoulder: the spear comes from along his back, over his head, and stops on the slope.", [
			[8, {"x": -4, "h": 82, "lean": 28, "bow": -5, "r": [-3, 5], "a": 206, "g": 10, "fa": [14, 8], "ba": [4, 12]}, "out"], [4, {"a": 212}],
			[4, Kit.mix(RISE, {"x": 6, "h": 90, "r": [17, 12], "a": 42}), "hit"]], [], {"a": 34}),
		_move("attack_air_diag_up_heavy_10_nozyce", "Scissors: a cut up, a cut down through it, and the stab goes up between them.", [
			[7, Kit.mix(TUCK, {"h": 82, "lean": 26, "r": [9, -11], "a": -40, "g": 10}), "out"], [3, {}],
			[4, {"x": 2, "h": 88, "lean": -12, "bow": 4, "r": [13, 13], "a": 78, "fa": [16, 14], "ba": [-18, 24]}, "hit"], [3, {"a": 90}, "out"],
			[3, {"x": 4, "h": 85, "lean": 18, "bow": -2, "r": [18, 2], "a": 8, "fa": [-16, 24], "ba": [16, 14]}, "hit"],
			[5, Kit.mix(TUCK, {"x": -1, "h": 82, "r": [-9, -8], "a": 42, "g": 13}), "out"], [2, {}],
			[3, Kit.mix(RISE, {"x": 6, "h": 90}), "hit"]]),
	]


static func _up() -> Array[Dictionary]:
	return [
		_move("attack_air_up_heavy_01_wielki_luk", "Great arc: from behind his feet the blade passes under him, in front and over his head, his whole body bending after it.", [
			[8, Kit.mix(UNDER, {"lean": 36, "r": [4, -13], "a": -104, "g": 10}), "out"], [4, {"a": -110}],
			[5, Kit.mix(REACH, {"h": 90, "lean": -14, "bow": 6, "r": [3, 21], "a": 94, "fa": [15, 25], "ba": [-15, 27]}), "hit"]],
			[_crystal(17, 0, 188, 0.55, 2)], {"a": 124, "lean": -20}),
		_move("attack_air_up_heavy_02_wir", "Whirl: two tucked turns, faster and faster, unwind straight up.", [
			[7, Kit.mix(UNDER, {"yaw": -60, "r": [11, -4], "a": 8, "g": 10}), "out"], [3, {}],
			[7, {"r": [14, -5], "a": 6, "yaw": 300}, "in"], [5, {"a": 14, "yaw": 640}, "hit"],
			[3, Kit.mix(REACH, {"h": 91, "yaw": 720}), "hit"]],
			[Heavy._charge(6, 18), _sky(25, 4, 180, 1.0, 4)]),
		_move("attack_air_up_heavy_03_kolano", "Knee drive: gathered and held, one leg shoots down, the other knee goes up with the blade.", [
			[8, Kit.mix(UNDER, {"h": 80, "lean": 26}), "out"], [5, {"h": 79}],
			[3, Kit.mix(REACH, {"h": 92, "lean": -2, "fa": [0, 32.5], "ba": [17, 3]}), "hit"],
			[3, {"h": 94}, "out"]],
			[Light._bolt(16, 1.0, 2)]),
		_move("attack_air_up_heavy_04_mlynek", "Windmill: butt end, over, butt end again, over, and the blade goes up with all of him.", [
			[7, Kit.mix(UNDER, {"r": [9, -4], "a": 150, "g": 10}), "out"], [3, {}],
			[3, Kit.mix(REACH, {"h": 85, "r": [9, 17], "a": 252, "fa": [14, 16], "ba": [-9, 28]}), "hit"],
			[5, Kit.mix(UNDER, {"r": [9, 0], "a": 500, "g": 10}), "in"],
			[3, Kit.mix(REACH, {"h": 87, "r": [8, 18], "a": 616, "fa": [-9, 28], "ba": [14, 16]}), "hit"],
			[6, Kit.mix(UNDER, {"r": [7, -7], "a": 808, "g": 11}), "out"], [2, {}],
			[3, Kit.mix(REACH, {"h": 91, "a": 810}), "hit"]]),
		_move("attack_air_up_heavy_05_korona", "Crown: the spear draws two circles over his head, sparks along it, and stands up out of them.", [
			[7, {"h": 84, "lean": 0, "r": [4, 16], "a": 40, "g": 7, "fa": [14, 11], "ba": [4, 16]}, "out"], [2, {}],
			[6, {"h": 85, "r": [3, 18], "a": 330, "fa": [8, 20], "ba": [-10, 24]}, "hit"],
			[5, {"h": 86, "a": 620, "fa": [-8, 24], "ba": [10, 18]}, "hit"],
			[4, Kit.mix(UNDER, {"r": [7, 0], "a": 804, "g": 11}), "out"], [2, {}],
			[3, Kit.mix(REACH, {"h": 91, "a": 810}), "hit"]],
			[Heavy._charge(6, 24), Light._bolt(29, 1.0, 5)]),
		_move("attack_air_up_heavy_06_salto", "Backflip: a kick over backwards, and out of the roll the whole body stretches behind the point.", [
			[7, Kit.mix(UNDER, {"r": [7, 0], "a": 60}), "out"], [3, {}],
			[5, {"h": 89, "flip": -160, "a": -80, "r": [7, 4]}, "in"],
			[4, {"flip": -310, "a": -225, "r": [7, -4]}, "lin"], [3, {"h": 84, "flip": -350, "a": -262, "r": [8, -9]}],
			[3, Kit.mix(REACH, {"h": 91, "flip": -360, "a": -270}), "hit"]],
			[_crystal(25, 4, 190, 0.52, 6)]),
		_move("attack_air_up_heavy_07_grom", "Thunder: he holds the spear up out of a deep crouch, stretches, and the sky comes down on the point.", [
			[8, Kit.mix(UNDER, {"h": 79, "lean": 30, "r": [8, -12]}), "out"], [6, {"h": 78}],
			[3, Kit.mix(REACH, {"h": 93, "lean": -1, "bow": 0, "r": [2, 22], "fa": [1, 32.5], "ba": [-2, 32.5]}), "hit"],
			[4, {"h": 95, "ring": 2.0}, "out"]],
			[Heavy._charge(5, 14), _sky(17, 2, 184, 1.4, 3)]),
		_move("attack_air_up_heavy_08_nozyce", "Scissors: a long cut up in front, another back over from behind, and they close in a stab.", [
			[7, Kit.mix(UNDER, {"lean": 30, "r": [10, -11], "a": -44, "g": 10}), "out"], [3, {}],
			[4, Kit.mix(REACH, {"h": 88, "lean": -12, "bow": 5, "r": [2, 20], "a": 112, "fa": [15, 22], "ba": [-15, 26]}), "hit"], [3, {"a": 150}, "out"],
			[4, Kit.mix(REACH, {"h": 87, "lean": 10, "bow": -2, "r": [10, 17], "a": 58, "fa": [-14, 26], "ba": [15, 18]}), "hit"],
			[5, Kit.mix(UNDER, {"a": 88}), "out"], [2, {}],
			[3, Kit.mix(REACH, {"h": 91}), "hit"]]),
		_move("attack_air_up_heavy_09_na_cala_dlugosc", "Full length: one hand under the very end lifts the whole spear; a crystal opens on the point.", [
			[8, Kit.mix(UNDER, {"h": 80, "lean": 24, "r": [9, -13], "g": 16}), "out"], [5, {"h": 79}],
			[3, Kit.mix(REACH, {"h": 92, "lean": 6, "r": [4, 22], "l": [-10, -17], "fa": [13, 11], "ba": [-5, 32]}), "hit"]],
			[_crystal(16, 7, 192, 0.6, 7)]),
		_move("attack_air_up_heavy_10_drabina", "Ladder: three short stabs from the crouch, the fourth takes the whole body.", [
			[7, UNDER, "out"], [3, {}],
			[2, Kit.mix(REACH, {"h": 83, "lean": 2, "r": [9, 15], "a": 78, "fa": [15, 13], "ba": [-6, 24]}), "hit"], [3, {"lean": 12, "r": [7, -6], "a": 90}],
			[2, {"h": 85, "lean": -2, "r": [4, 17], "a": 99, "fa": [-6, 25], "ba": [15, 13]}, "hit"], [3, {"lean": 10, "r": [7, -6], "a": 90}],
			[2, {"h": 87, "lean": -2, "r": [8, 18], "a": 82, "fa": [15, 14], "ba": [-8, 28]}, "hit"], [5, Kit.mix(UNDER, {"r": [7, -9], "a": 90}), "out"], [2, {}],
			[3, Kit.mix(REACH, {"h": 91}), "hit"]]),
	]


static func _diagonal_down() -> Array[Dictionary]:
	return [
		_move("attack_air_diag_down_heavy_01_smiglo", "Propeller: two turns of the spear, faster and faster, it stops on the slope and he goes down behind it.", [
			[6, {"h": 87, "lean": -6, "r": [4, 6], "a": 90, "g": 8, "fa": [14, 10], "ba": [4, 15]}, "out"], [3, {}],
			[5, {"x": 1, "lean": 10, "r": [15, 1], "a": -150, "fa": [10, 18], "ba": [-10, 23]}, "hit"],
			[4, {"x": 3, "a": -440, "fa": [-10, 23], "ba": [14, 16]}, "hit"],
			[5, Kit.mix(OVER, {"x": -2, "h": 88, "a": -757, "g": 12}), "lin"],
			[3, Kit.mix(DIVE, {"x": 9, "h": 80, "a": -764}), "hit"]],
			[Heavy._charge(8, 17), Light._bolt(26, 1.1, 6)]),
		_move("attack_air_diag_down_heavy_02_podwojne_salto", "Double somersault: two rolls and the blade comes down out of them like an axe.", [
			[7, Kit.mix(TUCK, {"r": [4, 6], "a": 100, "g": 11}), "out"], [3, {}],
			[5, Kit.mix(TUCK, {"h": 91, "flip": 170, "r": [6, 6], "a": 280}), "in"],
			[4, {"flip": 350, "a": 460}, "lin"], [4, {"flip": 530, "a": 640}, "lin"],
			[3, {"flip": 655, "r": [8, 12], "a": 760}, "lin"],
			[3, Kit.mix(DIVE, {"x": 8, "h": 81, "flip": 720, "r": [17, -10], "a": 674}), "hit"]],
			[_crystal(29, 78, 38, 0.58, 5)]),
		_move("attack_air_diag_down_heavy_03_z_gory", "From above: he hangs bent back like a bow and folds over the falling blade; the sky follows it.", [
			[8, BOW, "out"], [5, {"lean": -28, "a": 150}],
			[4, Kit.mix(TUCK, {"x": 6, "h": 80, "lean": 56, "r": [16, -13], "a": -50, "fa": [17, 13], "ba": [4, 19]}), "hit"]],
			[_sky(17, 70, 37, 1.1, 2)], {"a": -66}),
		_move("attack_air_diag_down_heavy_04_wielki_wir", "Great whirl: two turns with the spear level, the end of the second one falls down the slope.", [
			[7, Kit.mix(OVER, {"yaw": -60, "a": -8}), "out"], [3, {}],
			[7, Kit.mix(TUCK, {"lean": 8, "r": [14, 1], "a": -4, "yaw": 300}), "in"], [5, {"r": [17, 0], "a": -12, "yaw": 640}, "hit"],
			[3, Kit.mix(DIVE, {"x": 8, "h": 81, "yaw": 720}), "hit"]],
			[_crystal(24, 78, 38, 0.56, 3)]),
		_move("attack_air_diag_down_heavy_05_kolec", "Hook: the butt end strikes down the slope, the spear rolls over the top, he hangs under it and drives the blade in.", [
			[7, {"x": -3, "h": 88, "lean": -14, "bow": 3, "r": [-1, 13], "a": 206, "g": 10, "fa": [15, 9], "ba": [5, 13]}, "out"], [3, {}],
			[3, {"x": 3, "h": 84, "lean": 30, "bow": -3, "r": [17, -7], "a": 138, "fa": [16, 13], "ba": [-21, 19]}, "hit"],
			[6, Kit.mix(OVER, {"x": -2, "h": 89, "r": [-3, 14], "a": 20, "g": 11}), "out"], [3, {}],
			[3, Kit.mix(DIVE, {"x": 9, "h": 80}), "hit"]],
			[Light._bolt(25, 1.0, 4)]),
		_move("attack_air_diag_down_heavy_06_nurek", "Dive: he hangs over the point, tips over and goes down the slope head first, sparks running along him.", [
			[8, Kit.mix(OVER, {"h": 90, "lean": -14}), "out"], [5, {"h": 91}],
			[4, Kit.mix(DIVE, {"x": 10, "h": 82, "lean": 106, "head": -42, "bow": -1, "r": [17, -13], "fa": [-24, -10], "ba": [-27, -17]}), "hit"],
			[6, {"x": 15, "h": 77, "ring": 2.0}, "out"],
			[6, Kit.mix(TUCK, {"x": 8, "h": 82, "lean": 44, "head": 0, "r": [8, -6], "a": -14})]],
			[Heavy._charge(4, 22), Light._bolt(17, 1.1, 1)]),
		_move("attack_air_diag_down_heavy_07_grad", "Hail: three quick stabs down the slope, a breath, and the fourth goes all the way.", [
			[7, OVER, "out"], [3, {}],
			[2, Kit.mix(DIVE, {"x": 1, "h": 86, "lean": 26, "r": [18, -2], "a": -26, "fa": [15, 14], "ba": [-20, 20]}), "hit"], [3, {"lean": 8, "r": [-4, 5], "a": -36}],
			[2, {"x": 2, "h": 85, "lean": 32, "r": [17, -8], "a": -46, "fa": [-16, 22], "ba": [14, 15]}, "hit"], [3, {"lean": 8, "r": [-4, 7], "a": -46}],
			[2, {"x": 4, "h": 84, "lean": 34, "r": [15, -12], "a": -58, "fa": [15, 14], "ba": [-20, 19]}, "hit"], [6, Kit.mix(OVER, {"x": 0, "h": 89}), "out"], [2, {}],
			[3, Kit.mix(DIVE, {"x": 9, "h": 80}), "hit"]]),
		_move("attack_air_diag_down_heavy_08_kolano", "Knee: he drops in behind his knee and the spear goes past it into the target.", [
			[8, Kit.mix(OVER, {"h": 89, "lean": -16, "ba": [-19, 16], "fa": [4, 22]}), "out"], [5, {"h": 90}],
			[3, Kit.mix(DIVE, {"x": 9, "h": 80, "lean": 28, "bow": -2, "r": [19, -8], "fa": [-23, 21], "ba": [21, 12]}), "hit"],
			[3, {"x": 11, "h": 78}, "out"]],
			[_crystal(16, 82, 40, 0.52, 9)]),
		_move("attack_air_diag_down_heavy_09_zadlo", "Sting: one hand sends the whole shaft down the slope, the sky strikes the point.", [
			[8, Kit.mix(OVER, {"x": -6, "h": 89, "lean": -18, "bow": 5, "r": [-12, 11], "g": 16}), "out"], [5, {"x": -7}],
			[3, Kit.mix(DIVE, {"x": 11, "h": 79, "r": [18, -12], "l": [-15, 9]}), "hit"]],
			[_sky(16, 79, 42, 1.1, 4)]),
		_move("attack_air_diag_down_heavy_10_nozyce", "Scissors: a cut down across, the blade torn back up, and the thrust down between them.", [
			[7, Kit.mix(BOW, {"a": 126, "lean": -16}), "out"], [3, {}],
			[3, Kit.mix(DIVE, {"x": 3, "lean": 38, "r": [15, -11], "a": -60, "fa": [-22, 18], "ba": [16, 13]}), "hit"], [3, {"a": -70}, "out"],
			[4, {"x": 4, "h": 87, "lean": -6, "bow": 3, "head": 0, "r": [17, 3], "a": 12, "fa": [17, 12], "ba": [-22, 21]}, "hit"],
			[5, Kit.mix(OVER, {"x": -1, "h": 89}), "out"], [2, {}],
			[3, Kit.mix(DIVE, {"x": 9, "h": 80}), "hit"]]),
	]


static func _down() -> Array[Dictionary]:
	return [
		_move("attack_air_down_heavy_01_podwojne_salto", "Double somersault: two rolls over the spear, and out of the second one he drops into the stab; ice bursts under the point.", [
			[7, Kit.mix(TUCK, {"r": [6, 6], "a": 40, "g": 10}), "out"], [3, {}],
			[5, Kit.mix(TUCK, {"h": 91, "flip": 160, "r": [7, 6], "a": 150, "g": 0}), "in"],
			[4, {"h": 93, "flip": 340, "a": 270, "g": -8}, "lin"], [4, {"flip": 520, "a": 432}, "lin"],
			[3, {"h": 90, "flip": 660, "r": [8, 14], "a": 572, "g": -10}, "lin"],
			[3, Kit.mix(STAB, {"flip": 720, "a": 630}), "hit"]],
			[_crystal(29, 17, 20, 0.55, 3)]),
		_move("attack_air_down_heavy_02_grom", "Thunder: he hangs high over the spear, everything drops into the point and the sky drops with it.", [
			[8, Kit.mix(PERCH, {"h": 91}), "out"], [6, {"h": 92}],
			[3, Kit.mix(STAB, {"h": 80}), "hit"], [3, {"h": 78}, "out"]],
			[_sky(17, 18, 38, 1.3, 2)]),
		_move("attack_air_down_heavy_03_swider", "Drill: three turns round the spear on the way down, charged from end to end.", [
			[7, Kit.mix(PERCH, {"h": 91, "yaw": -60}), "out"], [3, {}],
			[6, {"yaw": 300, "h": 90}, "in"], [5, {"yaw": 660, "h": 87}, "lin"], [4, {"yaw": 980, "h": 84}, "lin"],
			[3, Kit.mix(STAB, {"h": 80, "yaw": 1080}), "hit"]],
			[Heavy._charge(6, 26), Light._bolt(28, 1.0, 5)]),
		_move("attack_air_down_heavy_04_glowa_w_dol", "Head first: he rolls over, hangs upside down behind the point for a moment, and falls through it.", [
			[7, Kit.mix(TUCK, {"h": 88, "r": [6, 6], "a": 60, "g": 11, "flip": 100}), "out"], [4, {"flip": 150, "h": 92, "r": [6, 8], "a": 74}],
			[3, {"h": 97, "lean": 0, "bow": 0, "head": -10, "r": [4, 21], "a": 90, "g": 12, "flip": 179, "fa": [3, 32], "ba": [-6, 28]}, "hit"],
			[6, {"h": 95, "ring": 2.0}, "out"], [3, {}],
			[6, Kit.mix(TUCK, {"h": 87, "r": [7, 0], "a": 335, "flip": 330}), "io"]],
			[Light._bolt(14, 1.1, 7)]),
		_move("attack_air_down_heavy_05_mlynek", "Windmill: the butt end stamps down, the spear turns a whole circle and a half in front of him and the blade goes in.", [
			[7, Kit.mix(PERCH, {"h": 90, "a": 88, "g": 11}), "out"], [3, {}],
			[3, Kit.mix(STAB, {"h": 84, "lean": 16, "r": [12, -4], "a": 92, "g": 11, "fa": [15, 12], "ba": [-14, 21]}), "hit"],
			[6, Kit.mix(TUCK, {"h": 88, "lean": 4, "r": [13, 4], "a": -200, "g": 8}), "hit"],
			[4, Kit.mix(PERCH, {"h": 91, "r": [9, 16], "a": -448, "g": -9}), "out"], [2, {}],
			[3, Kit.mix(STAB, {"h": 80, "a": -450}), "hit"]]),
		_move("attack_air_down_heavy_06_kolana", "Knees: he stretches high, pulls both knees up and lands all his weight on the shaft; a crystal breaks out below.", [
			[8, Kit.mix(PERCH, {"h": 91, "fa": [4, 29], "ba": [-10, 28], "lean": -14}), "out"], [5, {"h": 92}],
			[3, Kit.mix(STAB, {"h": 81, "lean": 32, "bow": -6, "r": [12, -4], "fa": [15, 3], "ba": [9, 6]}), "hit"],
			[3, {"h": 79}, "out"]],
			[_crystal(16, 18, 20, 0.58, 4)]),
		_move("attack_air_down_heavy_07_pod_stopami", "Under the feet: the blade sweeps a whole circle under his knees, over his back, and stabs down where it started.", [
			[7, {"h": 85, "lean": -10, "bow": 2, "r": [12, 5], "a": 34, "g": 9, "fa": [10, 22], "ba": [-12, 24]}, "out"], [3, {}],
			[4, Kit.mix(TUCK, {"h": 90, "lean": 34, "r": [13, -13], "a": -90, "fa": [15, 3], "ba": [8, 5]}), "hit"],
			[6, {"h": 91, "lean": 6, "bow": -2, "r": [7, 12], "a": -300, "g": 0}, "in"],
			[4, Kit.mix(PERCH, {"h": 91, "a": -447}), "lin"], [2, {}],
			[3, Kit.mix(STAB, {"h": 80, "a": -450}), "hit"]]),
		_move("attack_air_down_heavy_08_z_gory", "Axe: bent back like a bow, the blade comes from behind his head in front of him and all the way under.", [
			[8, BOW, "out"], [5, {"lean": -28, "a": 150}],
			[4, Kit.mix(TUCK, {"h": 80, "lean": 50, "head": 4, "r": [13, -11], "a": -86, "fa": [17, 11], "ba": [6, 16]}), "hit"]],
			[_sky(17, 26, 29, 1.1, 6)], {"a": -108}),
		_move("attack_air_down_heavy_09_seria", "Hail: three stabs while his legs run over them, a breath up high, and the last one with everything.", [
			[7, PERCH, "out"], [2, {}],
			[2, Kit.mix(STAB, {"h": 86, "lean": 10, "r": [9, 4], "a": -96, "fa": [15, 13], "ba": [-14, 21]}), "hit"], [3, {"r": [9, 14], "a": -88}],
			[2, {"h": 85, "lean": 14, "r": [13, 1], "a": -80, "fa": [-14, 22], "ba": [15, 12]}, "hit"], [3, {"r": [9, 14], "a": -88}],
			[2, {"h": 84, "lean": 12, "r": [10, 1], "a": -93, "fa": [15, 13], "ba": [-15, 20]}, "hit"], [6, Kit.mix(PERCH, {"h": 91}), "out"], [2, {}],
			[3, Kit.mix(STAB, {"h": 80}), "hit"]],
			[Heavy._charge(6, 26)]),
		_move("attack_air_down_heavy_10_na_cala_dlugosc", "Full length: one hand pushes the very end of the shaft straight down, the other arm flies up.", [
			[8, Kit.mix(PERCH, {"h": 92, "lean": -10, "g": -9}), "out"], [5, {"h": 93}],
			[3, Kit.mix(STAB, {"h": 83, "lean": 30, "r": [9, -17], "l": [-12, 15], "fa": [14, 8], "ba": [-22, 20]}), "hit"]],
			[_crystal(16, 20, 20, 0.55, 8)]),
	]
