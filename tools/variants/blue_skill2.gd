extends RefCounted
## Blue's skill 2, "Wąż rzeczny" (#231): flowing strikes that walk forward without the spear ever
## stopping, ten ways (storyboards approved by Dawid 2026-12-22). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")


static func clips() -> Array[Dictionary]:
	return [
		{
			"id": "skill2_01_trzy_zakrety", "notes": "Trzy zakręty: one turn of the spear, then low, middle and high thrusts, each a step further.",
			"keys": [
				[0, {}], [2, {"h": 29}],
				[8, {"x": 2, "h": 30, "lean": -4, "r": [6, 13], "a": 130, "g": 8}, "in"],
				[15, {"x": 5, "h": 28, "lean": 4, "r": [2, 10], "a": 330, "g": 10, "b": [-5, 0], "f": [18, 0]}, "lin"],
				[17, Kit.stab(13, 336, {"f": [29, 0], "b": [-10, 0]}), "snap"],
				[20, {"x": 15, "h": 22, "ring": 1.5}, "out"],
				[26, Kit.load_up(27, 360, {"f": [29, 0], "b": [15, 0], "h": 27})],
				[28, Kit.stab(38, 360, {"f": [53, 0], "b": [15, 0]}), "snap"],
				[31, {"x": 39, "ring": 1.5}, "out"],
				[37, Kit.load_up(50, 376, {"f": [53, 0], "b": [38, 0], "h": 24, "r": [-13, -13]})],
				[39, Kit.stab(62, 384, {"f": [77, 0], "b": [39, 0], "h": 26, "lean": 16, "r": [14, 5]}), "snap"],
				[43, {"x": 64, "h": 26, "r": [15, 7], "ring": 2.0}, "out"],
				[52, {"lean": 13}],
				[64, Kit.guard(64, {"r": [3, 11], "a": 540, "h": 31, "lean": 0, "b": [53, 0], "f": [74, 0]}), "in"],
				[76, Kit.guard(64, {"a": 730}), "out"],
			],
			"effects": [
				{"k": "ice_spike", "f": 17, "to": [82, 0], "size": 0.5, "seed": 2},
				{"k": "ice_spike", "f": 28, "to": [118, 0], "size": 0.7, "seed": 5},
				{"k": "ice_spike", "f": 39, "to": [152, 0], "size": 1.0, "seed": 8},
			],
			"markers": {"in": 2, "impact": [17, 28, 39], "out": 56, "return": 56},
		},
		{
			"id": "skill2_02_nurt", "notes": "Nurt: swing, turn, swing in one motion; the second swing pushes the wave.",
			"keys": [
				[0, {}], [2, {}],
				[12, {"x": 6, "h": 24, "lean": -8, "bow": 1, "f": [26, 0], "b": [-9, 0], "r": [-12, -4], "a": 172, "g": -10}, "out"],
				[15, {"a": 168}],
				[19, {"x": 20, "h": 22, "lean": 22, "bow": -3, "r": [14, -4], "a": -8, "g": 12, "b": [-2, 0], "f": [32, 0]}, "snap"],
				[27, {"x": 34, "h": 26, "lean": 8, "yaw": 190, "r": [8, -2], "a": 0, "f": [40, 0], "b": [24, 0]}, "in"],
				[33, {"x": 44, "h": 21, "lean": 24, "yaw": 360, "r": [15, -5], "a": -6, "f": [60, 0], "b": [23, 0]}, "snap"],
				[37, {"x": 47, "h": 20, "lean": 28, "a": -12, "ring": 1.5}, "out"],
				[46, {"lean": 24}],
				[56, {"x": 50, "h": 30, "lean": 4, "r": [4, 6], "a": 110, "g": 10, "b": [42, 0]}, "in"],
				[66, {"x": 51, "h": 31, "lean": 0, "r": [-3, 5], "a": 196, "g": 8, "head": -3}, "out"],
				[76, {"a": 192}],
				[90, Kit.guard(52, {"f": [60, 0], "b": [42, 0]})],
			],
			"effects": [
				{"k": "ice_shards", "f": 19, "to": [72, 0], "size": 0.6, "reach": 0.4},
				{"k": "ice_wave", "f": 34, "to": [100, 0], "size": 0.9, "reach": 0.9, "seed": 3},
			],
			"markers": {"in": 2, "impact": [19, 34], "out": 50, "return": 76},
		},
		{
			"id": "skill2_03_rwaca_rzeka", "notes": "Rwąca rzeka: five thrusts on the march, each faster; the last is held at full stretch.",
			"keys": [
				[0, {}], [2, {}],
				[12, Kit.load_up(3, 0, {"lean": 14, "bow": -2, "h": 24, "f": [14, 0]}), "out"],
				[14, Kit.stab(12, -6, {"f": [27, 0], "b": [-9, 0]}), "snap"],
				[18, Kit.load_up(18, 4, {"lean": 8, "h": 25, "f": [27, 0], "b": [4, 0]})],
				[20, Kit.stab(26, 8, {"f": [40, 0], "b": [4, 0]}), "snap"],
				[24, Kit.load_up(32, -4, {"lean": 8, "h": 25, "f": [40, 0], "b": [19, 0]})],
				[26, Kit.stab(39, -8, {"f": [53, 0], "b": [18, 0]}), "snap"],
				[29, Kit.load_up(44, 6, {"lean": 10, "h": 25, "f": [53, 0], "b": [32, 0]})],
				[31, Kit.stab(50, 10, {"f": [64, 0], "b": [31, 0]}), "snap"],
				[35, Kit.load_up(56, 0, {"lean": 0, "h": 25, "f": [65, 0], "b": [44, 0], "r": [-16, -8]})],
				[37, Kit.stab(73, 0, {"f": [91, 0], "b": [50, 0], "r": [18, -3], "h": 21, "lean": 30}), "snap"],
				[41, {"x": 75, "h": 20, "r": [19, -3], "ring": 2.0}, "out"],
				[58, {"lean": 27}],
				[72, Kit.guard(78, {"f": [89, 0], "b": [68, 0]})],
			],
			"effects": [
				{"k": "ice_barrage", "f": 0, "spot": [16, 0], "size": 0.7, "amount": 0.7},
				{"k": "ice_spike", "f": 38, "to": [150, 0], "size": 1.0, "seed": 4},
			],
			"markers": {"in": 2, "impact": [14, 20, 26, 31, 37], "out": 58, "return": 58},
		},
		{
			"id": "skill2_04_wir", "notes": "Wir: shaft on the nape, three turns, each lower and wider; the butt strikes, the ice stands up in front of him and he stays behind it.",
			"keys": [
				[0, {}], [2, {}],
				[10, {"x": -2, "h": 28, "lean": 4, "bow": -1, "r": [-7, 4], "a": 176, "g": -14, "yaw": -45, "f": [8, 0], "b": [-12, 0]}, "out"],
				[16, {"x": 8, "h": 28, "yaw": 180, "r": [-8, 0], "a": 180, "f": [16, 0], "b": [-2, 0]}, "in"],
				[22, {"x": 18, "h": 24, "yaw": 540, "r": [-11, -6], "f": [29, 0], "b": [4, 0]}, "lin"],
				[28, {"x": 28, "h": 20, "yaw": 900, "r": [-14, -10], "lean": 14, "f": [43, 0], "b": [8, 0]}, "lin"],
				[32, {"x": 33, "h": 30, "yaw": 1080, "lean": -4, "r": [4, 12], "a": 100, "g": 13, "f": [45, 0], "b": [20, 0]}, "lin"],
				[34, {"x": 35, "h": 20, "lean": 14, "bow": -3, "R": [12, 17], "a": 89, "g": 15}, "snap"],
				[38, {"h": 19, "ring": 1.5}, "out"],
				[52, {"h": 23, "lean": 10}],
				[60, {"h": 27, "lean": 6, "R": [11, 22]}],
				[74, Kit.guard(34, {"yaw": 1080, "f": [45, 0], "b": [24, 0]})],
			],
			"effects": [
				{"k": "ice_rampart", "f": 34, "to": [148, 0], "size": 0.62, "reach": 0.6, "seed": 6, "s": {"hold_ticks": 24}},
			],
			"markers": {"in": 2, "impact": [16, 22, 28, 34], "out": 52, "return": 60},
		},
		{
			"id": "skill2_05_kaskada", "notes": "Kaskada: three cuts from above, each with a step, each heavier; he kneels on the last.",
			"keys": [
				[0, {}], [2, {}],
				[14, {"x": 0, "h": 31, "lean": -8, "bow": 2, "r": [2, 14], "a": 125, "g": 12, "head": -4}, "out"],
				[18, {"a": 130}],
				[21, {"x": 14, "h": 25, "lean": 22, "bow": -3, "r": [14, -6], "a": -14, "f": [30, 0], "b": [-8, 0], "head": 4}, "snap"],
				[24, {"x": 16, "a": -17, "ring": 1.0}, "out"],
				[31, {"x": 28, "h": 31, "lean": -8, "bow": 2, "r": [2, 14], "a": 128, "f": [33, 0], "b": [18, 0], "head": -4}],
				[34, {"x": 41, "h": 24, "lean": 24, "bow": -3, "r": [14, -7], "a": -14, "f": [58, 0], "b": [19, 0], "head": 4}, "snap"],
				[37, {"x": 43, "a": -17, "ring": 1.0}, "out"],
				[46, {"x": 56, "h": 32, "lean": -14, "bow": 3, "r": [0, 16], "a": 142, "f": [61, 0], "b": [46, 0], "head": -6}],
				[49, {"h": 32.4, "a": 146}],
				[52, {"x": 71, "h": 16, "lean": 28, "bow": -4, "r": [15, -3], "a": -12, "f": [90, 0], "b": [53, 0], "head": 6}, "snap"],
				[56, {"x": 72, "h": 15, "ring": 2.0}, "out"],
				[72, {"lean": 24}],
				[88, Kit.guard(76, {"f": [88, 0], "b": [66, 0]})],
			],
			"effects": [
				{"k": "ice_spike", "f": 21, "to": [78, 0], "size": 0.5},
				{"k": "ice_spike", "f": 34, "to": [108, 0], "size": 0.7, "seed": 3},
				{"k": "ice_spikes", "f": 52, "to": [142, 0], "size": 1.1, "reach": 0.7, "seed": 5, "s": {"rhythm": 0}},
				{"k": "ice_icicles", "f": 50, "to": [165, 0], "size": 0.7, "seed": 2},
			],
			"markers": {"in": 2, "impact": [21, 34, 52], "out": 72, "return": 72},
		},
		{
			"id": "skill2_06_delta", "notes": "Delta: a low turning cut, a rising cut that carries him up, a somersault, and a blow that opens the whole river.",
			"keys": [
				[0, {}],
				[6, {"x": -4, "h": 21, "lean": 18, "bow": -2, "r": [-12, -7], "a": -2, "yaw": -70, "b": [-18, 0]}, "out"],
				[12, {"x": 12, "h": 20, "lean": 20, "r": [14, -4], "a": -4, "yaw": 360, "f": [28, 0], "b": [-8, 0]}, "in"],
				[15, {"x": 18, "h": 18, "lean": 26, "r": [3, -8], "a": -12, "b": [4, 0]}, "out"],
				[18, {"x": 28, "h": 42, "lean": -10, "bow": 3, "r": [10, 14], "a": 112, "fa": [12, 16], "ba": [-8, 30]}, "snap"],
				[25, {"x": 44, "h": 86, "lean": 4, "bow": -4, "r": [6, 8], "a": 140, "flip": 90, "fa": [14, 14], "ba": [6, 19]}, "up"],
				[33, {"x": 62, "h": 88, "lean": -12, "bow": 4, "r": [0, 16], "a": 146, "flip": 360, "fa": [14, 18], "ba": [-12, 22], "head": -4}, "lin"],
				[37, {"x": 82, "h": 17, "lean": 30, "bow": -4, "r": [15, -4], "a": -10, "f": [100, 0], "b": [62, 0], "head": 6}, "snap"],
				[41, {"x": 84, "h": 15.5, "ring": 2.5}, "out"],
				[54, {"lean": 26}],
				[68, Kit.guard(86, {"flip": 360, "yaw": 360, "f": [99, 0], "b": [76, 0]})],
			],
			"effects": [
				{"k": "ice_shards", "f": 11, "to": [66, 0], "size": 0.6, "reach": 0.5},
				{"k": "ice_spike", "f": 17, "to": [78, 0], "size": 0.9, "seed": 4},
				{"k": "ice_wave", "f": 37, "to": [152, 0], "size": 1.1, "reach": 0.9, "seed": 7},
			],
			"markers": {"in": 2, "impact": [12, 18, 37], "out": 54, "return": 54},
		},
		{
			"id": "skill2_07_zimny_prad", "notes": "Zimny prąd: a thrust, a low slide past the target, a second thrust behind him without looking.",
			"keys": [
				[0, {}], [2, {}],
				[10, Kit.load_up(-3, 0, {"h": 22, "lean": 8, "b": [-17, 0], "f": [10, 0]}), "out"],
				[12, Kit.stab(12, 0, {"f": [28, 0], "b": [-10, 0]}), "snap"],
				[16, {"x": 16, "ring": 1.0}, "out"],
				[21, {"x": 34, "h": 18, "lean": -14, "bow": 2, "r": [8, -8], "a": 6, "f": [58, 0], "b": [24, 0]}, "in"],
				[33, {"x": 78, "h": 17, "lean": -18, "f": [102, 0], "b": [64, 0], "r": [6, -7], "a": 8}, "lin"],
				[39, {"x": 90, "h": 24, "lean": 8, "bow": -2, "f": [104, 0], "b": [77, 0], "r": [8, -6], "a": 184, "g": -10, "yaw": 0}, "out"],
				[43, {"lean": 12, "r": [11, -6], "a": 181}],
				[45, {"x": 84, "h": 23, "lean": -20, "bow": 2, "r": [-13, -5], "a": 180, "g": -12, "b": [66, 0]}, "snap"],
				[48, {"x": 83, "r": [-15, -5], "ring": 1.5}, "out"],
				[60, {"lean": -17}],
				[70, {"x": 88, "h": 31, "lean": 0, "bow": 0, "R": [6, 32], "a": 90, "g": 12, "f": [96, 0], "b": [80, 0]}],
				[78, {"h": 31.5}],
				[90, Kit.guard(88, {"f": [97, 0], "b": [79, 0]})],
			],
			"effects": [
				{"k": "ice_frost_ground", "f": 18, "to": [40, 0], "size": 0.8, "reach": 0.7},
				{"k": "ice_glacier", "f": 45, "to": [16, 0], "size": 0.6, "reach": 0.4, "turn": 180, "s": {"front_speed": 16.0}},
			],
			"markers": {"in": 2, "impact": [12, 45], "out": 60, "return": 78},
		},
		{
			"id": "skill2_08_wegorz", "notes": "Węgorz: the charged point jumps from place to place, six stabs in place, the last lets the current go.",
			"keys": [
				[0, {}], [2, {}],
				[14, Kit.load_up(-4, -4, {"h": 24, "b": [-17, 0], "f": [9, 0]}), "out"],
				[20, {"h": 23}],
				[22, Kit.stab(9, -18, {"f": [25, 0], "b": [-13, 0]}), "snap"],
				[25, {"r": [-3, -5], "a": 14, "lean": 14}],
				[27, {"r": [15, 5], "a": 18, "lean": 24}, "snap"],
				[30, {"r": [-3, -5], "a": -6, "lean": 14}],
				[32, {"r": [15, -4], "a": -10, "lean": 26, "x": 11}, "snap"],
				[35, {"r": [-3, -5], "a": 24, "lean": 12}],
				[37, {"r": [13, 9], "a": 30, "lean": 20}, "snap"],
				[42, {"x": 5, "r": [-15, -7], "a": 0, "lean": 0, "h": 24}],
				[44, {"x": 13, "r": [18, -3], "a": 0, "lean": 28, "h": 22}, "snap"],
				[48, {"r": [19, -3], "ring": 2.0}, "out"],
				[62, {"lean": 25}],
				[70, {"x": 5, "h": 29, "lean": 4, "r": [3, -12], "a": -14, "l": [12, -10], "b": [-10, 0], "f": [14, 0]}],
				[73, {"l": [17, -14]}, "snap"],
				[86, Kit.GUARD],
			],
			"effects": [
				{"k": "bolt_weapon", "f": 10, "len": 58},
				{"k": "bolt_fist", "f": 22, "size": 0.8}, {"k": "bolt_fist", "f": 27, "size": 0.9}, {"k": "bolt_fist", "f": 32}, {"k": "bolt_fist", "f": 37, "size": 1.1},
				{"k": "bolt_chain", "f": 44, "angle": 0, "size": 1.2, "len": 26},
			],
			"markers": {"in": 2, "impact": [22, 27, 32, 37, 44], "out": 62, "return": 62},
		},
		{
			"id": "skill2_09_brod", "notes": "Bród: he crosses the opponent like lightning, there, back, and down from above; every crossing leaves a bolt behind.",
			"keys": [
				[0, {}],
				[7, Kit.load_up(-6, 2, {"h": 19, "lean": 26, "bow": -3, "b": [-22, 0], "f": [8, 0]}), "out"],
				[10, {"x": 122, "h": 21, "lean": 48, "r": [17, -2], "a": 0, "fa": [18, 14], "ba": [-28, 9]}, "snap"],
				[13, {"x": 134, "h": 18, "lean": 20, "f": [150, 0], "b": [112, 0]}, "out"],
				[17, Kit.load_up(136, 2, {"yaw": 180, "h": 19, "lean": 26, "bow": -3})],
				[20, {"x": 14, "h": 21, "lean": 48, "r": [17, -2], "a": 0, "fa": [18, 14], "ba": [-28, 9]}, "snap"],
				[23, {"x": 2, "h": 18, "lean": 20, "f": [18, 0], "b": [-20, 0]}, "out"],
				[27, Kit.mix(Kit.load_up(0, 20, {"yaw": 360, "h": 18, "lean": 20}), {})],
				[33, {"x": 40, "h": 78, "lean": -14, "bow": 4, "r": [0, 16], "a": 140, "fa": [16, 15], "ba": [-14, 20]}, "up"],
				[36, {"x": 48, "h": 80, "a": 146}],
				[39, {"x": 62, "h": 16, "lean": 32, "bow": -4, "r": [15, -4], "a": -10, "f": [80, 0], "b": [42, 0]}, "snap"],
				[43, {"x": 64, "h": 15, "ring": 2.5}, "out"],
				[56, {"lean": 27}],
				[70, Kit.guard(66, {"yaw": 360, "f": [79, 0], "b": [56, 0]})],
			],
			"effects": [
				{"k": "bolt_weapon", "f": 3, "len": 40},
				{"k": "bolt_dash", "f": 8},
				{"k": "bolt_quick", "f": 11, "to": [98, 0], "size": 1.0},
				{"k": "bolt_dash", "f": 18},
				{"k": "bolt_quick", "f": 21, "to": [104, 0], "size": 1.2, "seed": 3},
				{"k": "bolt_strike", "f": 37, "to": [118, 0], "size": 1.6, "seed": 5},
				{"k": "bolt_fist", "f": 39, "size": 1.8},
				{"k": "bolt_ground", "f": 40, "spot": [118, 0], "len": 26, "size": 1.5},
			],
			"markers": {"in": 2, "impact": [10, 20, 39], "out": 56, "return": 56},
		},
		{
			"id": "skill2_10_prad_wsteczny", "notes": "Prąd wsteczny: thrust, a pull that drags him back, the butt sweeps up, the point comes down with thunder.",
			"keys": [
				[0, {}], [2, {}],
				[10, Kit.load_up(-3, 0, {"b": [-15, 0]}), "out"],
				[12, Kit.stab(12, 0, {"f": [28, 0], "b": [-11, 0]}), "snap"],
				[15, {"x": 13, "ring": 1.0}, "out"],
				[20, {"x": -2, "h": 24, "lean": -14, "bow": 2, "r": [-14, -6], "a": 6, "f": [13, 0], "b": [-14, 0]}, "in"],
				[25, {"x": 6, "h": 25, "lean": 4, "r": [3, 3], "a": 120, "g": 12}, "in"],
				[28, {"x": 13, "h": 26, "lean": 0, "bow": 1, "r": [11, -1], "a": 205, "b": [14, 0], "f": [15, 0]}, "snap"],
				[32, {"x": 15, "h": 31, "lean": -8, "r": [2, 14], "a": 150, "b": [12, 0], "f": [22, 0]}, "out"],
				[36, {"x": 16, "h": 32, "lean": -10, "a": 140}],
				[39, {"x": 30, "h": 21, "lean": 27, "bow": -4, "r": [15, -5], "a": -14, "f": [48, 0], "b": [12, 0], "head": 5}, "snap"],
				[43, {"x": 32, "h": 20, "ring": 2.0}, "out"],
				[56, {"lean": 24}],
				[68, {"x": 34, "h": 30, "lean": 2, "head": 0, "bow": 0, "r": [-1, 3], "a": 150, "g": 8, "b": [24, 0], "f": [45, 0]}],
				[76, {"h": 30.5}],
				[90, Kit.guard(35, {"f": [45, 0], "b": [24, 0]})],
			],
			"effects": [
				{"k": "bolt_weapon", "f": 10, "len": 46},
				{"k": "bolt_fist", "f": 12},
				{"k": "bolt_rising", "f": 27, "to": [52, 0], "size": 1.0, "len": 22},
				{"k": "bolt_quick", "f": 38, "to": [100, 0], "size": 1.3},
				{"k": "bolt_fist", "f": 39, "size": 1.8},
				{"k": "bolt_ground", "f": 40, "spot": [100, 0], "len": 22, "size": 1.2},
			],
			"markers": {"in": 2, "impact": [12, 28, 39], "out": 56, "return": 76},
		},
		_twenty(),
	]


## Twenty thrusts in just over a second (Dawid 2026-12-22, a second take on "Rwąca rzeka").
static func _twenty() -> Dictionary:
	var angles: Array[float] = [-14, 8, -4, 18, 2, -10, 14, -2, 22, -8, 6, -16, 12, 0, 20, -6, 10, -12, 16, -2]
	var keys: Array = [[0, {}], [9, Kit.load_up(-4, 0, {"h": 23, "b": [-18, 0], "f": [9, 0]}), "out"]]
	var effects: Array = [{"k": "bolt_weapon", "f": 6, "len": 78}]
	var hits: Array = []
	var at: int = 9
	for i in angles.size():
		var a: float = angles[i]
		var x: float = 9.0 + i * 0.6
		at += 2
		keys.append([at, {"x": x, "h": 23.0, "lean": 25.0, "bow": -3.0, "r": [15, -3 + a * 0.45], "a": a, "f": [27, 0], "b": [-11, 0]}, "snap"])
		hits.append(at)
		if i % 2 == 0:
			effects.append({"k": "bolt_fist", "f": at, "size": 0.55 + 0.035 * i, "seed": i + 1})
		if i % 5 == 2:
			effects.append({"k": "ice_spike", "f": at, "to": [92 + i * 3, 0], "size": 0.4 + 0.03 * i, "seed": i + 2})
		if i < angles.size() - 1:
			at += 1
			keys.append([at, {"x": x - 1.0, "lean": 17.0, "r": [-4, -5 + a * 0.2]}, "lin"])
	keys.append([at + 7, Kit.load_up(12, 0, {"h": 21, "lean": -8, "f": [27, 0], "b": [-6, 0], "r": [-16, -7]}), "out"])
	at += 9
	keys.append([at, Kit.stab(42, 0, {"h": 20, "lean": 31, "f": [62, 0], "b": [18, 0], "r": [18, -3]}), "snap"])
	hits.append(at)
	keys.append([at + 4, {"x": 45, "h": 19, "ring": 2.5}, "out"])
	keys.append([at + 18, {"lean": 27}])
	keys.append([at + 32, Kit.guard(48, {"f": [61, 0], "b": [38, 0]})])
	effects.append({"k": "bolt_fist", "f": at, "size": 1.8})
	effects.append({"k": "ice_spikes", "f": at, "to": [134, 0], "size": 1.2, "reach": 0.7, "seed": 5, "s": {"rhythm": 0}})
	return {
		"id": "skill2_11_dwadziescia_pchniec", "notes": "Dwadzieścia pchnięć: twenty thrusts faster than the eye, then one with everything behind it.",
		"keys": keys, "effects": effects,
		"markers": {"in": 4, "impact": hits, "out": at + 18, "return": at + 18},
	}
