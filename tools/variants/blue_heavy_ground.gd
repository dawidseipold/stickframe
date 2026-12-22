extends RefCounted
## Blue's heavy attacks from standing on the ground (#231), in the manner of the light ones Dawid picked
## (blue_light_ground.gd: Młynek, Kolec, Kolano): feet on the ground, the butt end and the blade
## taking turns, attacks up that rise off the knees. A heavy one winds up deeper and holds it for a
## moment, then the blow is just as fast, carries on further and takes longer to come back from.
## Ice and lightning are bigger than in the light ones, still not in every move. Each comes twice, to
## the right and as "<id>_lewo" to the left with the spear in the same hand. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")

## Ticks from the last pose back to the guard.
const BACK: int = 14
## Ice of a heavy blow: stands a moment longer than a light one's.
const HEAVY_ICE: Dictionary = {"hold_ticks": 5, "crack_ticks": 8, "clear_ticks": 12, "tail_ticks": 52, "air_fade_ticks": 14}
## Far back and low, all the weight behind the spear.
const DEEP: Dictionary = {"x": -12, "h": 16, "lean": 18, "bow": -4, "head": -4, "f": [10, 0], "b": [-29, 0], "r": [-18, -5], "a": 2, "g": 16}
## The longest lunge he has.
const LONG: Dictionary = {"x": 38, "h": 16, "lean": 46, "bow": -3, "head": -16, "f": [59, 0], "b": [6, 0], "r": [21, 2], "a": 0, "g": 12}
## The blade buried in the ground in front of him.
const CHOP: Dictionary = {"x": 18, "h": 16, "lean": 40, "bow": -5, "head": -6, "f": [37, 0], "b": [-9, 0], "r": [17, -10], "a": -19, "g": 12}
const KNEEL: Dictionary = Light.KNEEL
const REACH: Dictionary = Light.REACH
const RISE: Dictionary = Light.RISE
## On one leg, the other knee driven up (from the light attack Dawid picked).
const KNEE_UP: Dictionary = {"x": 8, "h": 32.8, "lean": -2, "bow": 2, "head": -10, "f": [9, 0], "b": [17, 21], "r": [5, 21], "a": 90, "g": 12}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _diagonal() + _up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## The phases, then the blow rings out, he stays in it for a moment and goes back.
static func _move(id: String, notes: String, phases: Array, effects: Array = [], more: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[6, Kit.mix(more.get("past", {}), {"ring": 3.0}), "out"], [6, {}]],
		{"back": BACK, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _bolt(at: int, size: float = 1.0, seed: int = 1) -> Dictionary:
	return Light._bolt(at, size, seed)


static func _charge(from: int, ticks: int) -> Dictionary:
	return {"k": "bolt_weapon", "f": from, "len": ticks, "size": 1.0}


## A bolt from the sky onto the ground at [param x], landing on tick [param at].
static func _sky(at: int, x: float, size: float = 1.1, seed: int = 1) -> Dictionary:
	return {"k": "bolt_quick", "f": at - 2, "to": [x, 0], "turn": 0.0, "size": size, "seed": seed}


static func _ice(kind: String, at: int, place: Dictionary, size: float, seed: int = 1) -> Dictionary:
	return Light._ice(kind, at, Kit.mix(place, {"s": Kit.mix(HEAVY_ICE, place.get("s", {}))}), size, seed)


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_side_heavy_01_wielki_mlynek", "Great windmill: butt end, over the top, butt end again, over the top, and the blade comes down with all of him; ice stands up where it bites.", [
			[8, {"x": -5, "h": 24, "lean": -8, "bow": 1, "r": [-4, 1], "a": 66, "g": 10, "b": [-18, 0]}, "out"], [3, {}],
			[3, {"x": 7, "h": 22, "lean": 26, "bow": -2, "r": [17, -3], "a": 182, "f": [24, 0], "b": [-13, 0]}, "hit"],
			[5, {"x": 10, "h": 30, "lean": -4, "r": [3, 13], "a": 80, "g": 9}, "out"],
			[3, {"x": 18, "h": 22, "lean": 26, "r": [17, -1], "a": 186, "f": [35, 0], "b": [0, 0]}, "hit"],
			[7, {"x": 20, "h": 32, "lean": -14, "bow": 3, "r": [0, 17], "a": 108, "g": 11}, "out"], [2, {}],
			[3, Kit.mix(CHOP, {"x": 32, "f": [51, 0], "b": [5, 0]}), "hit"]],
			[_ice("ice_spike", 33, {"to": [98, 0]}, 0.62, 3)]),
		_move("attack_side_heavy_02_taran", "Ram: he sinks far back, holds it, and the whole of him leaves behind the point.", [
			[10, DEEP, "out"], [6, {"h": 15, "x": -14}],
			[3, LONG, "hit"]],
			[_charge(4, 18), _bolt(19, 1.1, 3)], {"past": {"x": 46, "f": [66, 0], "b": [13, 0]}}),
		_move("attack_side_heavy_03_grzbiet", "From the back: the spear lies along his shoulders, the turn of the hips throws it over and into the ground; shards run on from the point.", [
			[9, {"x": -7, "h": 22, "lean": 16, "bow": -4, "r": [-4, 6], "a": 200, "g": 10, "f": [6, 0], "b": [-24, 0]}, "out"], [5, {"a": 206, "h": 20}],
			[4, CHOP, "hit"]],
			[_ice("ice_shards", 17, {"to": [84, 0], "reach": 0.5, "s": {"steps": 4}}, 0.6, 5)]),
		_move("attack_side_heavy_04_grom", "Thunder: a thrust that stops dead, and the sky answers where the point stands.", [
			[9, DEEP, "out"], [5, {}],
			[3, Kit.mix(LONG, {"x": 28, "f": [49, 0], "b": [-4, 0], "lean": 38}), "hit"], [4, {}],
			[2, {"x": 32, "r": [22, 2]}, "hit"]],
			[_sky(23, 104, 1.3, 2), _charge(12, 14)]),
		_move("attack_side_heavy_05_czworka", "Four: butt end, blade, butt end, blade, one step for each.", [
			[7, {"x": -5, "h": 24, "lean": -6, "bow": 1, "r": [-4, 1], "a": 70, "g": 10, "b": [-17, 0]}, "out"], [3, {}],
			[3, {"x": 6, "h": 23, "lean": 24, "bow": -2, "r": [17, -3], "a": 182, "f": [23, 0], "b": [-13, 0]}, "hit"],
			[3, {"x": 9, "h": 29, "lean": -2, "r": [4, 13], "a": 92}, "out"],
			[3, {"x": 16, "h": 22, "lean": 28, "r": [17, -5], "a": -14, "f": [34, 0], "b": [-2, 0]}, "hit"],
			[3, {"x": 18, "h": 28, "lean": 0, "r": [4, 10], "a": 82}, "out"],
			[3, {"x": 25, "h": 23, "lean": 24, "r": [17, -2], "a": 184, "f": [43, 0], "b": [7, 0]}, "hit"],
			[4, {"x": 28, "h": 31, "lean": -8, "bow": 2, "r": [2, 15], "a": 100}, "out"],
			[3, Kit.mix(CHOP, {"x": 40, "f": [59, 0], "b": [13, 0], "a": -16}), "hit"]],
			[_charge(18, 16)]),
		_move("attack_side_heavy_06_z_kolana", "Off the knee: he goes down, waits, and the leg that knelt drives him into the longest thrust.", [
			[8, Kit.mix(KNEEL, {"x": -6, "f": [9, 0], "b": [-22, 0], "r": [-14, -9], "a": 3, "g": 15}), "out"], [6, {"h": 14}],
			[3, Kit.mix(LONG, {"x": 34, "f": [54, 0], "b": [2, 0], "l": [-16, -6]}), "hit"]],
			[_ice("ice_crystal", 16, {"air": [116, 28]}, 0.5, 4)]),
		_move("attack_side_heavy_07_smiglo", "Propeller: he walks in behind the spinning spear, two passes, and the third stays in the target.", [
			[8, {"x": -5, "h": 28, "lean": 0, "r": [4, 10], "a": 100, "g": 8, "b": [-17, 0]}, "out"], [3, {}],
			[5, {"x": 5, "h": 31, "lean": 4, "r": [12, 12], "a": -200, "f": [18, 0], "b": [-8, 0]}, "hit"],
			[5, {"x": 15, "h": 31, "a": -540, "f": [29, 0], "b": [2, 0]}, "hit"],
			[5, {"x": 18, "h": 25, "lean": 6, "r": [-12, -6], "a": -714, "g": 13}, "out"],
			[3, Kit.mix(LONG, {"x": 40, "f": [61, 0], "b": [8, 0], "a": -720}), "hit"]],
			[_charge(8, 18), _bolt(29, 0.9, 6)]),
		_move("attack_side_heavy_08_z_gory", "From above: both arms high, a long breath, and the blade falls the whole way; a wall of ice jumps out of the cut.", [
			[9, {"x": -5, "h": 32, "lean": -18, "bow": 5, "head": -8, "r": [-5, 19], "a": 132, "g": 11, "f": [5, 0], "b": [-13, 0]}, "out"], [6, {"a": 138, "lean": -20}],
			[4, Kit.mix(CHOP, {"x": 22, "f": [42, 0], "b": [-5, 0]}), "hit"]],
			[_ice("ice_spike", 18, {"to": [106, 0]}, 0.75, 7)]),
		_move("attack_side_heavy_09_kosa", "Scythe: low on one knee he swings the spear round himself once, comes up with it and cuts down across.", [
			[7, Kit.mix(KNEEL, {"yaw": -45, "r": [11, -4], "a": 6, "g": 10}), "out"], [4, {}],
			[7, {"x": 6, "h": 18, "r": [14, -4], "a": 4, "yaw": 360, "f": [20, 0], "b": [-10, 0]}, "hit"],
			[6, {"x": 10, "h": 32, "lean": -12, "bow": 3, "r": [1, 17], "a": 112, "g": 11, "f": [21, 0], "b": [-3, 0]}, "out"], [2, {}],
			[3, Kit.mix(CHOP, {"x": 26, "f": [45, 0], "b": [-1, 0]}), "hit"]],
			[_ice("ice_nova", 15, {"spot": [6, 0]}, 0.45, 2)]),
		_move("attack_side_heavy_10_dwa_groty", "Twice through: a thrust, the spear is torn back out, and the second one goes deeper.", [
			[9, DEEP, "out"], [4, {}],
			[3, Kit.mix(LONG, {"x": 22, "f": [43, 0], "b": [-9, 0], "lean": 36, "a": 5, "r": [20, 0]}), "hit"], [3, {"ring": 2.0}, "out"],
			[6, {"x": 14, "h": 20, "lean": 0, "bow": 1, "r": [-17, -4], "a": 2}, "out"], [3, {}],
			[3, Kit.mix(LONG, {"x": 46, "f": [66, 0], "b": [13, 0], "a": -3, "r": [21, 3]}), "hit"]],
			[_bolt(16, 0.7, 2), _sky(31, 122, 1.2, 5)]),
	]


static func _diagonal() -> Array[Dictionary]:
	return [
		_move("attack_diag_heavy_01_podwojny_kolec", "Double hook: the butt end up twice, the spear rolling over between them, and the blade finishes.", [
			[8, {"x": -4, "h": 17, "lean": 26, "bow": -4, "r": [1, -11], "a": 116, "g": 10, "b": [-20, 0]}, "out"], [4, {}],
			[3, {"x": 7, "h": 31, "lean": 4, "bow": 1, "r": [17, 10], "a": 226, "f": [20, 0], "b": [-9, 0]}, "hit"],
			[5, {"x": 10, "h": 22, "lean": 18, "bow": -3, "r": [2, -4], "a": 112}, "out"],
			[3, {"x": 18, "h": 32, "lean": 4, "bow": 1, "r": [16, 13], "a": 230, "f": [31, 0], "b": [3, 0]}, "hit"],
			[6, {"x": 19, "h": 20, "lean": 14, "bow": -4, "r": [-10, -6], "a": 46, "g": 14}, "out"], [2, {}],
			[3, Kit.mix(RISE, {"x": 32, "f": [43, 0], "b": [14, 1], "r": [17, 14]}), "hit"]],
			[_ice("ice_crystal", 32, {"air": [94, 98]}, 0.45, 6)]),
		_move("attack_diag_heavy_02_podwazenie", "Lever: the blade lies on the ground, the legs lift it and everything on it; ice follows it up.", [
			[8, {"x": -5, "h": 15, "lean": 38, "bow": -6, "r": [11, -9], "a": -13, "g": 9, "f": [11, 0], "b": [-23, 0]}, "out"], [6, {"h": 14}],
			[4, {"x": 9, "h": 32.4, "lean": -14, "bow": 4, "head": -8, "r": [12, 15], "a": 62, "f": [19, 0], "b": [-7, 0]}, "hit"]],
			[_ice("ice_spike", 16, {"to": [74, 0]}, 0.7, 4)], {"past": {"a": 74, "lean": -17}}),
		_move("attack_diag_heavy_03_z_kolana", "Off the knee: a long wait low down, then one straight line from the back foot to the point.", [
			[8, Kit.mix(KNEEL, {"x": -3, "r": [-13, -9], "a": 40, "g": 15}), "out"], [7, {"h": 14}],
			[3, Kit.mix(RISE, {"x": 16, "lean": 32, "f": [27, 0], "b": [-6, 1], "r": [17, 14]}), "hit"]],
			[_charge(4, 14), _bolt(18, 1.1, 2)]),
		_move("attack_diag_heavy_04_kolano", "Knee drive: up on one leg, the back knee and the spear go for the same point.", [
			[8, Kit.mix(KNEEL, {"x": -5, "r": [-12, -8], "a": 42, "g": 15}), "out"], [5, {"h": 14}],
			[3, Kit.mix(KNEE_UP, {"x": 14, "lean": 18, "bow": 1, "f": [13, 0], "b": [28, 21], "r": [16, 14], "a": 47}), "hit"]],
			[_bolt(16, 1.0, 5)], {"past": {"x": 16, "h": 32.4, "b": [31, 22]}}),
		_move("attack_diag_heavy_05_grzbiet", "From the back: the spear is thrown over the shoulder and stops on the diagonal, then he leans the whole body into it.", [
			[8, {"x": -6, "h": 20, "lean": 24, "bow": -5, "r": [-3, 6], "a": 202, "g": 10, "f": [7, 0], "b": [-22, 0]}, "out"], [5, {"a": 208}],
			[4, {"x": 6, "h": 29, "lean": 6, "r": [11, 9], "a": 34, "f": [20, 0], "b": [-9, 0]}, "hit"],
			[5, {"x": 6, "h": 23, "lean": 6, "bow": -2, "r": [-12, -7], "a": 44, "g": 14}, "out"],
			[3, Kit.mix(RISE, {"x": 20, "f": [31, 0], "b": [0, 1]}), "hit"]]),
		_move("attack_diag_heavy_06_grom", "Thunder: the point goes up, and a bolt comes down past it.", [
			[8, Kit.mix(DEEP, {"x": -8, "f": [9, 0], "b": [-24, 0], "a": 40, "r": [-15, -8]}), "out"], [5, {}],
			[3, Kit.mix(RISE, {"x": 14, "f": [25, 0], "b": [-5, 1], "r": [17, 14]}), "hit"], [4, {}],
			[2, {"x": 18, "f": [29, 0], "h": 32.4}, "hit"]],
			[_charge(10, 14), _sky(22, 82, 1.4, 3)]),
		_move("attack_diag_heavy_07_wir", "Whirl: one turn low on the knee and it climbs, blade first, out of the turn.", [
			[7, Kit.mix(KNEEL, {"yaw": -45, "r": [11, -4], "a": 4, "g": 10}), "out"], [4, {}],
			[7, {"x": 5, "h": 16, "r": [13, -4], "a": 12, "yaw": 320, "f": [20, 0], "b": [-11, 0]}, "in"],
			[4, Kit.mix(RISE, {"x": 16, "yaw": 360, "f": [27, 0], "b": [-3, 1]}), "hit"]],
			[_ice("ice_nova", 12, {"spot": [4, 0]}, 0.42, 5)]),
		_move("attack_diag_heavy_08_nozyce", "Scissors: up across, down across, and through the middle.", [
			[8, {"x": -4, "h": 18, "lean": 26, "bow": -4, "r": [10, -7], "a": -10, "g": 10, "b": [-20, 0]}, "out"], [4, {}],
			[4, {"x": 6, "h": 32, "lean": -12, "bow": 3, "r": [8, 17], "a": 88, "f": [18, 0], "b": [-8, 0]}, "hit"], [3, {"a": 100}, "out"],
			[4, {"x": 13, "h": 23, "lean": 24, "bow": -3, "r": [16, -2], "a": 4, "f": [28, 0], "b": [-3, 0]}, "hit"],
			[5, {"x": 13, "h": 20, "lean": 8, "r": [-12, -7], "a": 40, "g": 14}, "out"],
			[3, Kit.mix(RISE, {"x": 27, "f": [38, 0], "b": [8, 1]}), "hit"]],
			[_charge(8, 24)]),
		_move("attack_diag_heavy_09_kolec_i_kolano", "Hook and knee: the butt end lifts, he sinks under it, and rises on one leg behind the blade.", [
			[8, {"x": -4, "h": 18, "lean": 24, "bow": -4, "r": [1, -11], "a": 118, "g": 10, "b": [-19, 0]}, "out"], [3, {}],
			[3, {"x": 7, "h": 31, "lean": 4, "bow": 1, "r": [17, 10], "a": 228, "f": [20, 0], "b": [-9, 0]}, "hit"],
			[6, Kit.mix(KNEEL, {"x": 6, "f": [21, 0], "b": [-9, 0], "r": [-9, -7], "a": 44, "g": 14}), "out"], [3, {}],
			[3, Kit.mix(KNEE_UP, {"x": 22, "lean": 18, "bow": 1, "f": [21, 0], "b": [36, 21], "r": [16, 14], "a": 48}), "hit"]],
			[_ice("ice_crystal", 24, {"air": [84, 100]}, 0.42, 9)]),
		_move("attack_diag_heavy_10_na_cala_dlugosc", "Full length: one hand, the whole shaft, the other arm thrown back; ice opens round the point.", [
			[9, Kit.mix(DEEP, {"a": 30, "r": [-17, -9]}), "out"], [6, {"h": 15}],
			[3, Kit.mix(RISE, {"x": 22, "h": 29, "lean": 40, "r": [18, 14], "a": 42, "l": [-17, -8], "f": [39, 0], "b": [-6, 0]}), "hit"]],
			[_ice("ice_crystal", 17, {"air": [96, 88]}, 0.55, 8)]),
	]


## All of them off the knees, like the light ones.
static func _up() -> Array[Dictionary]:
	return [
		_move("attack_up_heavy_01_kolano", "Knee drive: a long wait on the knee, then one leg straightens and the other knee goes up with the spear.", [
			[8, Kit.mix(KNEEL, {"x": -4, "lean": 22, "bow": -5}), "out"], [7, {"h": 14, "r": [8, -11]}],
			[3, KNEE_UP, "hit"]],
			[_charge(4, 14), _bolt(18, 1.1, 2)], {"past": {"b": [19, 24]}}),
		_move("attack_up_heavy_02_wielki_mlynek", "Great windmill: the butt end goes up twice, he sinks between them, and the blade rises with the legs.", [
			[7, Kit.mix(KNEEL, {"r": [9, -4], "a": 150, "g": 10}), "out"], [3, {}],
			[3, {"x": 2, "h": 29, "lean": -2, "bow": 1, "r": [11, 17], "a": 236, "f": [12, 0], "b": [-11, 0]}, "hit"],
			[5, Kit.mix(KNEEL, {"x": 2, "h": 17, "r": [8, -4], "a": 140, "g": 10}), "out"],
			[3, {"x": 3, "h": 31, "lean": -2, "bow": 1, "r": [9, 19], "a": 244, "f": [12, 0], "b": [-9, 0]}, "hit"],
			[6, Kit.mix(KNEEL, {"x": 2, "r": [7, -7], "a": 88, "g": 11}), "out"], [3, {}],
			[3, Kit.mix(REACH, {"x": 4, "f": [10, 0], "b": [-4, 1]}), "hit"]],
			[_ice("ice_crystal", 33, {"air": [9, 122]}, 0.42, 3)]),
		_move("attack_up_heavy_03_korona", "Crown: the butt end strikes the ground between his knees, blades of ice open round him, and he goes up through the middle.", [
			[7, {"x": 0, "h": 31, "lean": -8, "bow": 2, "r": [7, 10], "a": 88, "g": 11}, "out"],
			[3, {"x": 2, "h": 17, "lean": 16, "bow": -5, "f": [-11, 0], "b": [-15, 0], "r": [9, -14], "a": 89, "g": 13}, "in"], [7, {"h": 16}],
			[4, Kit.mix(REACH, {"x": -4, "f": [-2, 0], "b": [-9, 1]}), "hit"]],
			[_ice("ice_nova", 10, {"spot": [2, 0]}, 0.6, 2)]),
		_move("attack_up_heavy_04_grom", "Thunder: he offers the spear up slowly, then stands, and the sky meets it on both sides.", [
			[8, Kit.mix(KNEEL, {"lean": 20}), "out"], [6, {"h": 17, "r": [8, -4], "lean": 10}],
			[3, REACH, "hit"]],
			[_charge(4, 18), _sky(17, 34, 1.1, 2), _sky(20, -30, 1.1, 6)]),
		_move("attack_up_heavy_05_luk", "Great arc: from the ground in front to far behind him, and straight back up into a thrust.", [
			[8, Kit.mix(KNEEL, {"lean": 32, "bow": -5, "r": [13, -7], "a": -13, "g": 9}), "out"], [5, {"h": 14}],
			[5, {"x": 2, "h": 32.4, "lean": -16, "bow": 4, "head": -8, "r": [-3, 20], "a": 142, "f": [11, 0], "b": [-8, 0]}, "hit"],
			[6, Kit.mix(KNEEL, {"r": [7, -8], "a": 92}), "out"], [2, {}],
			[3, REACH, "hit"]],
			[_ice("ice_spike", 15, {"to": [44, 0]}, 0.5, 6)]),
		_move("attack_up_heavy_06_podwojne_kolano", "Two knees: up on one leg, down again, and up on the other.", [
			[7, Kit.mix(KNEEL, {"x": -3}), "out"], [4, {"h": 14}],
			[3, Kit.mix(KNEE_UP, {"x": 6, "f": [7, 0], "b": [15, 20], "h": 32, "a": 84, "r": [8, 19]}), "hit"], [3, {"ring": 2.0}, "out"],
			[5, {"x": 10, "h": 16, "lean": 18, "bow": -4, "f": [-3, 0], "b": [25, 0], "r": [8, -8], "a": 88}, "out"], [2, {}],
			[3, Kit.mix(KNEE_UP, {"x": 20, "b": [21, 0], "f": [30, 22], "a": 91}), "hit"]],
			[_bolt(14, 0.7, 3), _bolt(27, 1.0, 5)]),
		_move("attack_up_heavy_07_zza_plecow", "Over the shoulder: folded over his knee with the spear along his back, he unfolds and it flies over the top.", [
			[8, Kit.mix(KNEEL, {"lean": 38, "bow": -6, "r": [-1, 6], "a": 200, "g": 10}), "out"], [6, {"h": 14, "a": 206}],
			[4, Kit.mix(REACH, {"x": 4, "r": [6, 21], "a": 84, "f": [11, 0], "b": [-5, 1]}), "hit"]], [], {"past": {"a": 78}}),
		_move("attack_up_heavy_08_wir", "Whirl: two turns on the knee, faster and faster, and the second one unwinds upwards.", [
			[7, Kit.mix(KNEEL, {"yaw": -45, "r": [11, -4], "a": 8, "g": 10}), "out"], [3, {}],
			[8, {"h": 15, "r": [13, -4], "a": 6, "yaw": 320}, "in"], [5, {"yaw": 660, "a": 14}, "lin"],
			[4, Kit.mix(REACH, {"yaw": 720}), "hit"]],
			[_charge(4, 22), _ice("ice_nova", 23, {"spot": [0, 0]}, 0.42, 4)]),
		_move("attack_up_heavy_09_na_cala_dlugosc", "Full length: one hand under the very end of the shaft lifts it off the knee; a crystal opens on the point.", [
			[8, Kit.mix(KNEEL, {"r": [9, -14], "a": 88, "g": 16, "lean": 22}), "out"], [7, {"h": 14}],
			[3, Kit.mix(REACH, {"r": [4, 22], "lean": 6, "l": [-10, -17], "x": 2}), "hit"]],
			[_ice("ice_crystal", 17, {"air": [8, 124]}, 0.55, 7)]),
		_move("attack_up_heavy_10_drabina", "Ladder: four stabs, each from a little higher, the last one on his toes.", [
			[7, KNEEL, "out"], [4, {}],
			[2, {"h": 16, "lean": 2, "head": -8, "r": [9, 15], "a": 78}, "hit"], [3, {"h": 18, "lean": 12, "r": [7, -7], "a": 90}],
			[2, {"h": 22, "lean": 0, "r": [4, 17], "a": 99, "f": [13, 0], "b": [-14, 0]}, "hit"], [3, {"h": 21, "lean": 12, "r": [7, -7], "a": 90}],
			[2, {"h": 28, "lean": -2, "r": [8, 18], "a": 80, "f": [11, 0], "b": [-10, 0]}, "hit"], [5, {"h": 18, "lean": 18, "bow": -4, "r": [7, -9], "a": 90}, "out"], [2, {}],
			[3, REACH, "hit"]],
			[_charge(8, 25), _bolt(33, 0.9, 4)]),
	]
