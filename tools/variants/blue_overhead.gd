extends RefCounted
## Blue's blows from above the head on the ground (#231; own input: down + attack), in the manner of the
## attacks Dawid picked: the spear goes up in an arc, a turn or a spin, stands over his head just
## long enough to be read, and falls in two or three drawings with the whole body folding under it. Heavy ones hang
## longer at the top, some of them in the air. Ten each, to the right and as "<id>_lewo" to
## the left with the spear in the same hand. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Heavy := preload("res://tools/variants/blue_heavy_ground.gd")

const BACK: int = 9
## Both arms high behind the head, the back bent.
const HIGH: Dictionary = {"x": -3, "h": 32, "lean": -16, "bow": 4, "head": -8, "r": [-4, 19], "a": 126, "g": 11, "f": [7, 0], "b": [-12, 0]}
## The blade down in front of him, the front knee under it.
const DOWN: Dictionary = {"x": 9, "h": 20, "lean": 34, "bow": -4, "head": -6, "r": [17, -8], "a": -18, "g": 12, "f": [27, 0], "b": [-12, 0]}
const CHOP: Dictionary = Heavy.CHOP
const KNEEL: Dictionary = Light.KNEEL
## In the air: rolled up, and bent back over the target.
const ROLL: Dictionary = {"lean": 24, "bow": -5, "fa": [13, 12], "ba": [6, 16]}
const HANG: Dictionary = {"lean": -24, "bow": 6, "head": -8, "r": [-6, 19], "a": 142, "g": 11, "fa": [6, 24], "ba": [-23, 18]}
## High over a spear that points at the ground.
const PERCH: Dictionary = {"lean": 2, "bow": 1, "r": [9, 18], "a": -88, "g": -11}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _light() + _heavy():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


static func _quick(id: String, notes: String, phases: Array, effects: Array = [], more: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[5, {"ring": 2.5}, "out"]], Kit.mix({"back": BACK, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE}, more))


static func _slam(id: String, notes: String, phases: Array, effects: Array = [], more: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[6, Kit.mix(more.get("past", {}), {"ring": 3.0}), "out"], [6, {}]],
		{"back": Heavy.BACK, "end_x": more.get("end_x", 0.0), "dig": more.get("dig", false), "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _light() -> Array[Dictionary]:
	return [
		_quick("attack_down_light_01_topor", "Axe: up behind the head and straight down, the body folds after the blade.", [
			[5, HIGH, "out"], [1, {"a": 130}], [3, DOWN, "hit"]]),
		_quick("attack_down_light_02_mlynek", "Windmill: the butt end hammers down, the spear rolls on over the top and the blade lands on the same spot.", [
			[4, {"x": -2, "h": 32, "lean": -8, "bow": 2, "r": [4, 17], "a": 256, "g": 9, "b": [-12, 0]}, "out"],
			[2, {"x": 5, "h": 25, "lean": 24, "bow": -3, "r": [16, 0], "a": 156, "f": [21, 0], "b": [-11, 0]}, "hit"],
			[4, Kit.mix(HIGH, {"x": 7, "a": 104, "f": [21, 0], "b": [-5, 0], "lean": -8}), "out"],
			[3, Kit.mix(DOWN, {"x": 16, "f": [34, 0], "b": [-5, 0]}), "hit"]]),
		_quick("attack_down_light_03_wir", "Whirl: the turn lifts the spear over his head, the end of the turn drops it.", [
			[3, {"x": -3, "h": 23, "lean": 12, "bow": -3, "r": [10, -3], "a": 12, "g": 10, "yaw": -45, "b": [-15, 0]}, "out"],
			[6, Kit.mix(HIGH, {"x": 4, "lean": -4, "a": 112, "yaw": 300, "f": [15, 0], "b": [-6, 0]}), "in"],
			[3, Kit.mix(DOWN, {"x": 13, "yaw": 360, "f": [31, 0], "b": [-8, 0]}), "hit"]],
			[Light._charge(3, 10)]),
		_quick("attack_down_light_04_kolano", "Knee: one knee goes up with the spear, the foot stamps down with the blade.", [
			[5, Kit.mix(HIGH, {"x": -2, "h": 32.4, "lean": -10, "f": [16, 21], "b": [-4, 0], "a": 118}), "out"], [1, {"a": 122}],
			[3, Kit.mix(DOWN, {"x": 14, "f": [33, 0], "b": [-6, 0]}), "hit"]],
			[Light._bolt(9, 0.65, 2)]),
		_quick("attack_down_light_05_smiglo", "Propeller: the spear spins once over his head and falls out of the spin.", [
			[3, {"x": -2, "h": 31, "lean": -4, "bow": 1, "r": [4, 14], "a": 80, "g": 8, "b": [-11, 0]}, "out"],
			[5, {"x": 1, "h": 32.4, "r": [6, 20], "a": -140}, "in"], [3, {"x": 3, "r": [1, 20], "a": -250, "lean": -8, "bow": 3}, "lin"],
			[3, Kit.mix(DOWN, {"x": 12, "a": -378, "f": [30, 0], "b": [-9, 0]}), "hit"]]),
		_quick("attack_down_light_06_salto", "Somersault: a tight roll over the spear, almost on the spot, and the blade comes down with his feet.", [
			[4, {"x": -2, "h": 19, "lean": 26, "bow": -5, "r": [4, -2], "a": 80, "g": 11}, "out"],
			[4, Kit.mix(ROLL, {"x": 5, "h": 50, "r": [7, 5], "a": 250, "flip": 140}), "up"],
			[3, {"x": 11, "h": 50, "r": [9, 12], "a": 420, "flip": 300}, "lin"],
			[3, Kit.mix(DOWN, {"x": 18, "a": 342, "flip": 360, "f": [36, 0], "b": [-3, 0]}), "hit"]],
			[Light._ice("ice_spike", 13, {"to": [84, 0]}, 0.42, 2)]),
		_quick("attack_down_light_07_zza_plecow", "Over the shoulder: the spear lies along his back, the hips throw it over in one long arc.", [
			[5, {"x": -5, "h": 23, "lean": 20, "bow": -5, "r": [-3, 6], "a": 200, "g": 10, "b": [-19, 0]}, "out"], [1, {"a": 204}],
			[4, Kit.mix(DOWN, {"x": 12, "f": [30, 0], "b": [-9, 0]}), "hit"]]),
		_quick("attack_down_light_08_wbicie", "Driven in: he hangs over the spear on his toes and nails the point into the ground in front of him.", [
			[5, Kit.mix(PERCH, {"x": 0, "h": 32.4, "f": [7, 0], "b": [-7, 1]}), "out"], [1, {}],
			[2, {"x": 6, "h": 18, "lean": 24, "bow": -5, "r": [13, 4], "a": -86, "f": [22, 0], "b": [-13, 0]}, "hit"]],
			[Light._ice("ice_nova", 8, {"spot": [30, 0]}, 0.3, 4)], {"dig": true}),
		_quick("attack_down_light_09_dwa_razy", "Twice: the blade bounces off the first cut straight back up and falls again, a step deeper.", [
			[4, HIGH, "out"], [2, Kit.mix(DOWN, {"h": 24, "lean": 26}), "hit"],
			[4, Kit.mix(HIGH, {"x": 9, "f": [27, 0], "b": [-2, 0], "a": 114, "lean": -10}), "out"],
			[3, Kit.mix(DOWN, {"x": 22, "h": 18, "f": [40, 0], "b": [-2, 0]}), "hit"]],
			[Light._charge(6, 8)]),
		_quick("attack_down_light_10_na_kolano", "To the knee: he drops the whole way onto one knee under the falling spear.", [
			[5, Kit.mix(HIGH, {"h": 32.6, "a": 120, "lean": -12}), "out"], [1, {}],
			[3, Kit.mix(KNEEL, {"x": 7, "h": 15, "lean": 36, "bow": -5, "r": [17, -6], "a": -13, "f": [26, 0], "b": [-10, 0]}), "hit"]],
			[Light._ice("ice_spike", 9, {"to": [84, 0]}, 0.45, 6)]),
	]


static func _heavy() -> Array[Dictionary]:
	return [
		_slam("attack_down_heavy_01_wielki_topor", "Great axe: bent all the way back he holds it, and the blade falls the full half circle; ice stands up out of the cut.", [
			[8, Kit.mix(HIGH, {"x": -6, "lean": -22, "bow": 6, "a": 142, "f": [5, 0], "b": [-15, 0]}), "out"], [6, {"a": 150, "lean": -25}],
			[4, Kit.mix(CHOP, {"x": 20, "h": 15, "f": [40, 0], "b": [-7, 0]}), "hit"]],
			[Heavy._ice("ice_spike", 17, {"to": [98, 0]}, 0.85, 3)]),
		_slam("attack_down_heavy_02_grom", "Thunder: he holds the point up to the sky, the bolt comes down into it, and he brings it down on the ground.", [
			[6, {"x": -1, "h": 32.6, "lean": -5, "bow": 2, "head": -10, "r": [4, 21], "a": 90, "g": 12, "f": [7, 0], "b": [-8, 0]}, "out"], [8, {}],
			[4, Kit.mix(HIGH, {"x": -4, "a": 134, "lean": -20, "bow": 5}), "out"],
			[3, Kit.mix(CHOP, {"x": 20, "f": [40, 0], "b": [-7, 0]}), "hit"]],
			[{"k": "bolt_point", "f": 7, "to": [2, 122], "turn": 0.0, "size": 1.1, "seed": 2}, Heavy._charge(9, 16), Light._bolt(21, 1.2, 4)]),
		_slam("attack_down_heavy_03_podwojne_salto", "Double somersault: two rolls high over the spot, the blade driven down with the landing.", [
			[6, {"x": -2, "h": 16, "lean": 30, "bow": -6, "r": [4, -2], "a": 84, "g": 11, "f": [10, 0], "b": [-11, 0]}, "out"], [2, {}],
			[5, Kit.mix(ROLL, {"x": 5, "h": 62, "r": [6, 5], "a": 270, "flip": 160}), "up"],
			[4, {"x": 10, "h": 74, "a": 450, "flip": 340}, "lin"], [4, {"x": 15, "h": 72, "a": 630, "flip": 520}, "lin"],
			[3, {"x": 19, "h": 54, "r": [8, 12], "a": 762, "flip": 650}, "lin"],
			[3, Kit.mix(CHOP, {"x": 24, "a": 701, "flip": 720, "f": [43, 0], "b": [-2, 0]}), "hit"]],
			[Heavy._ice("ice_spike", 26, {"to": [100, 0]}, 0.65, 5)]),
		_slam("attack_down_heavy_04_z_wyskoku", "Leap: high up, bent back like a bow, he hangs there, and everything falls at once.", [
			[6, {"x": -3, "h": 16, "lean": 26, "bow": -5, "r": [2, 0], "a": 76, "g": 11, "f": [10, 0], "b": [-12, 0]}, "out"], [2, {}],
			[7, Kit.mix(HANG, {"x": 6, "h": 78, "a": 130}), "up"], [5, {"x": 10, "h": 80, "a": 150, "lean": -28}, "lin"],
			[4, Kit.mix(CHOP, {"x": 26, "h": 15, "f": [46, 0], "b": [-1, 0]}), "hit"]],
			[Heavy._charge(8, 16), Heavy._sky(24, 98, 1.3, 3)]),
		_slam("attack_down_heavy_05_smiglo", "Propeller: two spins over his head, charging, and it comes down out of the third.", [
			[5, {"x": -2, "h": 29, "lean": -2, "r": [4, 14], "a": 80, "g": 8, "b": [-13, 0]}, "out"], [2, {}],
			[6, {"x": 0, "h": 32.4, "r": [6, 20], "a": -200}, "in"], [5, {"x": 2, "a": -500}, "lin"],
			[4, {"x": 0, "r": [-3, 20], "a": -588, "lean": -18, "bow": 5, "g": 11}, "out"], [2, {}],
			[3, Kit.mix(CHOP, {"x": 21, "a": -739, "f": [41, 0], "b": [-6, 0]}), "hit"]],
			[Heavy._charge(6, 22), Light._bolt(27, 1.1, 6)]),
		_slam("attack_down_heavy_06_wbicie", "Driven in: he leaps onto the spear, point down, and nails it into the ground; a crown of ice opens round it.", [
			[6, {"x": -2, "h": 16, "lean": 24, "bow": -5, "r": [8, 0], "a": -60, "g": -11, "f": [10, 0], "b": [-11, 0]}, "out"], [2, {}],
			[7, Kit.mix(PERCH, {"x": 7, "h": 72, "fa": [14, 10], "ba": [4, 14]}), "up"], [4, {"x": 10, "h": 73}, "lin"],
			[4, {"x": 15, "h": 16, "lean": 26, "bow": -6, "r": [13, 6], "a": -87, "f": [31, 0], "b": [-3, 0]}, "hit"]],
			[Heavy._ice("ice_nova", 22, {"spot": [38, 0]}, 0.7, 2)], {"dig": true}),
		_slam("attack_down_heavy_07_wielki_mlynek", "Great windmill: butt end, blade, butt end, blade, all four on the same spot, each from higher up.", [
			[5, {"x": -2, "h": 30, "lean": -6, "bow": 2, "r": [4, 16], "a": 252, "g": 9, "b": [-12, 0]}, "out"], [2, {}],
			[3, {"x": 4, "h": 25, "lean": 24, "bow": -3, "r": [16, 0], "a": 158, "f": [20, 0], "b": [-11, 0]}, "hit"],
			[3, Kit.mix(HIGH, {"x": 4, "a": 108, "lean": -6, "f": [20, 0], "b": [-8, 0]}), "out"],
			[3, Kit.mix(DOWN, {"x": 12, "h": 22, "f": [29, 0], "b": [-8, 0]}), "hit"],
			[4, {"x": 10, "h": 31, "lean": -6, "bow": 2, "r": [5, 17], "a": -106, "g": 9, "b": [-2, 0], "f": [24, 0]}, "out"],
			[3, {"x": 16, "h": 24, "lean": 26, "bow": -3, "r": [16, 0], "a": -202, "f": [33, 0], "b": [0, 0]}, "hit"],
			[5, Kit.mix(HIGH, {"x": 16, "a": -224, "lean": -20, "bow": 5, "f": [30, 0], "b": [6, 0]}), "out"], [2, {}],
			[3, Kit.mix(CHOP, {"x": 32, "a": -379, "f": [51, 0], "b": [5, 0]}), "hit"]],
			[Heavy._ice("ice_spike", 32, {"to": [108, 0]}, 0.65, 8)]),
		_slam("attack_down_heavy_08_wir", "Whirl: two turns that climb from the knee to his full height, and the spear falls out of the top.", [
			[6, Kit.mix(KNEEL, {"yaw": -45, "r": [11, -4], "a": 6, "g": 10}), "out"], [2, {}],
			[7, {"x": 3, "h": 22, "lean": 8, "bow": -2, "r": [15, 0], "a": 14, "yaw": 320}, "in"],
			[6, Kit.mix(HIGH, {"x": 6, "h": 32.4, "lean": -14, "a": 124, "yaw": 720, "f": [16, 0], "b": [-6, 0]}), "lin"], [3, {"a": 132, "lean": -18}],
			[3, Kit.mix(CHOP, {"x": 26, "yaw": 720, "f": [45, 0], "b": [-1, 0]}), "hit"]],
			[Heavy._charge(6, 20), Light._bolt(27, 1.0, 5)]),
		_slam("attack_down_heavy_09_z_kolana", "Knee to knee: from one knee he throws the blade up and right over his back, stretches, and falls onto the knee again with it.", [
			[7, Kit.mix(KNEEL, {"lean": 32, "bow": -5, "r": [13, -7], "a": -13, "g": 9}), "out"], [4, {"h": 14}],
			[5, Kit.mix(HIGH, {"x": 0, "h": 32.6, "lean": -20, "bow": 6, "a": 148, "f": [12, 0], "b": [-11, 0]}), "hit"], [5, {"a": 154}, "out"],
			[4, Kit.mix(KNEEL, {"x": 14, "h": 14, "lean": 40, "bow": -6, "r": [18, -7], "a": -13, "f": [33, 0], "b": [-3, 0]}), "hit"]]),
		_slam("attack_down_heavy_10_lawina", "Avalanche: the blade goes into the ground and ice runs on from it, away from him.", [
			[7, {"x": -7, "h": 21, "lean": 18, "bow": -5, "r": [-4, 6], "a": 204, "g": 10, "f": [6, 0], "b": [-22, 0]}, "out"], [5, {"a": 210, "h": 20}],
			[4, Kit.mix(CHOP, {"x": 22, "h": 15, "f": [42, 0], "b": [-5, 0]}), "hit"]],
			[Heavy._ice("ice_wave", 15, {"to": [92, 0], "reach": 0.8, "s": {"steps": 6}}, 0.42, 5)]),
	]
