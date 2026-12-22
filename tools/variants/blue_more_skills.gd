extends RefCounted
## Twenty more skills for blue (#231), first made as ults and moved here because they feel like skills
## (Dawid 2026-12-22): one unbroken action on the stage each, no cameras, no cuts (storyboards
## approved by Dawid 2026-12-22, then paced up: "it's a fast game"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
## The bow: heels together, the spear along the back, the chest almost level.
const BOW: Dictionary = {"h": 31.0, "lean": 48.0, "bow": -4.0, "head": 12.0, "r": [-4, -14], "a": 34.0, "g": -10.0}


static func clips() -> Array[Dictionary]:
	return [
		{
			"id": "skill_x01_zamarzniete_morze", "notes": "Zamarznięte morze: a hand on the ground, three waves of ice, each bigger, and one thrust that breaks them all.",
			"keys": [
				[0, {}], [3, {}], [13, Kit.mix(BOW, {"f": [4, 0], "b": [-4, 0]}), "out"], [20, {}],
				[31, {"x": -2, "h": 17, "lean": 10, "bow": -1, "head": 4, "f": [13, 0], "b": [-18, 3], "R": [-9, 26], "a": 80, "g": 14, "l": [12, -4]}, "out"],
				[34, {"h": 16, "lean": 42, "bow": -3, "head": 0, "R": [-6, 26], "a": 84, "L": [22, 1]}, "snap"],
				[48, {"lean": 38}],
				[56, {"h": 19, "lean": 14, "l": [12, 8], "head": -3}, "out"],
				[59, {"h": 16, "lean": 43, "L": [23, 1], "head": 0}, "snap"],
				[74, {"lean": 38}],
				[84, {"h": 23, "lean": 2, "l": [10, 18], "head": -6}, "out"], [88, {}],
				[91, {"h": 15, "lean": 46, "L": [24, 1], "head": 2}, "snap"],
				[112, {"lean": 42}],
				[126, Kit.load_up(-8, 2, {"b": [-22, 0], "f": [7, 0], "h": 23, "lean": -12, "r": [-15, -5], "grip": true}), "out"],
				[140, {"h": 22, "lean": -14}],
				[142, Kit.stab(16, 0, {"f": [34, 0], "b": [-8, 0], "r": [18, -3], "lean": 30}), "snap"],
				[147, {"x": 18, "ring": 2.5}, "out"],
				[176, {"lean": 26}], [194, Kit.guard(12, {"f": [21, 0], "b": [2, 0]})],
			],
			"effects": [
				{"k": "ice_wave", "f": 34, "to": [44, 0], "size": 0.5, "reach": 0.8, "s": {"hold_ticks": 80}},
				{"k": "ice_wave", "f": 59, "to": [56, 0], "size": 0.8, "reach": 0.8, "seed": 3, "s": {"hold_ticks": 55}},
				{"k": "ice_glacier", "f": 91, "to": [72, 0], "size": 0.95, "reach": 0.7, "seed": 5, "s": {"front_speed": 20.0, "hold_ticks": 14}},
				{"k": "ice_burst", "f": 142, "spot": [120, 0], "size": 1.0, "seed": 7},
			],
			"markers": {"in": 3, "impact": [34, 59, 91, 142], "out": 176, "return": 176},
		},
		_thousand_drops(),
		_ice_bridge(),
		{
			"id": "skill_x04_zimowy_taniec", "notes": "Zimowy taniec: a free form of three poses; icicles fall on his steps, then silence, then the ice breaks.",
			"keys": [
				[0, {}], [3, {}],
				[14, {"x": 2, "h": 31, "lean": -8, "bow": 2, "r": [6, 14], "a": 80, "g": 12, "f": [10, 0], "b": [-6, 0]}, "out"],
				[24, {"x": 14, "h": 22, "lean": 10, "yaw": 180, "r": [9, 6], "a": 178, "f": [26, 0], "b": [0, 0]}, "in"],
				[31, {"x": 20, "h": 20, "lean": 16, "yaw": 360, "r": [14, -4], "a": 176, "g": -10, "f": [38, 0], "b": [2, 0]}, "out"],
				[43, {"lean": 13, "head": 4}],
				[52, {"x": 30, "h": 31, "lean": -4, "r": [5, 14], "a": 60, "g": 10, "f": [38, 0], "b": [24, 0], "head": 0}, "in"],
				[62, {"x": 42, "h": 32, "lean": -10, "bow": 3, "r": [3, 14], "a": 330, "fa": [18, 14], "b": [40, 0], "head": -6}, "out"],
				[73, {"h": 32.4, "a": 336}],
				[82, {"x": 58, "h": 22, "lean": 16, "bow": -2, "yaw": 540, "r": [10, -4], "a": 360, "f": [72, 0], "b": [42, 0], "head": 0}, "in"],
				[90, {"x": 66, "h": 17, "lean": 24, "yaw": 720, "r": [15, -2], "a": 352, "g": 12, "f": [86, 0], "b": [48, 3]}, "out"],
				[122, {"h": 17, "lean": 21}],
				[126, {"h": 25, "lean": 6, "R": [12, 17], "a": 450, "g": 14, "f": [80, 0]}, "snap"],
				[131, {"h": 24, "ring": 1.5}, "out"],
				[150, {}], [166, Kit.guard(66, {"a": 370, "f": [76, 0], "b": [56, 0]})],
			],
			"effects": [
				{"k": "ice_icicles", "f": 26, "to": [70, 0], "size": 0.7, "reach": 0.8, "s": {"hold_ticks": 70}},
				{"k": "ice_icicles", "f": 56, "to": [110, 0], "size": 0.85, "reach": 0.8, "seed": 4, "s": {"hold_ticks": 40}},
				{"k": "ice_hail", "f": 82, "to": [120, 0], "size": 1.0, "seed": 6, "s": {"hold_ticks": 14}},
				{"k": "ice_burst", "f": 126, "spot": [150, 0], "size": 0.9, "seed": 3},
			],
			"markers": {"in": 3, "impact": [31, 62, 90, 126], "out": 150, "return": 150},
		},
		{
			"id": "skill_x05_pelnia", "notes": "Pełnia: the spear draws a great circle, he leaps through it and falls with the spear straight down.",
			"keys": [
				[0, {}], [3, {}],
				[12, {"h": 31, "lean": -4, "r": [6, 14], "a": -20, "g": 6, "f": [11, 0], "b": [-9, 0]}, "out"],
				[24, {"a": 160, "r": [2, 16]}, "in"], [34, {"a": 340, "r": [7, 14]}, "lin"], [42, {"a": 520, "r": [2, 16]}, "lin"], [48, {"a": 700, "r": [6, 14]}, "lin"],
				[58, {"x": -4, "h": 18, "lean": 24, "bow": -3, "r": [-6, -8], "a": 715, "g": 14, "b": [-18, 0], "f": [8, 0]}, "out"],
				[61, {"x": 6, "h": 32, "lean": 4, "bow": 1, "r": [4, 10], "a": 760, "fa": [6, 31], "ba": [-8, 31]}, "snap"],
				[78, {"x": 42, "h": 104, "lean": -12, "bow": 3, "r": [2, 16], "a": 790, "fa": [10, 20], "ba": [-6, 26]}, "up"],
				[87, {"x": 58, "h": 112, "lean": 10, "bow": -2, "r": [7, 14], "a": 630, "g": -12, "fa": [8, 14], "ba": [-8, 20]}, "out"],
				[92, {"x": 64, "h": 110, "r": [7, 16]}],
				[99, {"x": 74, "h": 26, "lean": 14, "r": [9, 9], "fa": [6, 22], "ba": [-14, 18]}, "down"],
				[101, {"x": 76, "h": 19, "lean": 20, "r": [10, 15], "f": [87, 0], "b": [60, 0]}, "snap"],
				[106, {"h": 17, "ring": 1.0}, "out"],
				[136, {"h": 18}],
				[150, {"h": 30, "lean": 2, "r": [6, 6], "a": 690, "g": 12, "b": [68, 0]}], [162, Kit.guard(76, {"a": 730, "f": [87, 0], "b": [68, 0]})],
			],
			"dig": true,
			"effects": [
				{"k": "ice_nova", "f": 24, "spot": [0, 0], "size": 0.7},
				{"k": "ice_crown", "f": 101, "spot": [88, 0], "size": 1.25, "seed": 4, "s": {"hold_ticks": 16}},
				{"k": "ice_nova", "f": 104, "spot": [88, 0], "size": 1.4, "seed": 6},
			],
			"markers": {"in": 3, "takeoff": 61, "impact": 101, "land": 101, "out": 136, "return": 136},
		},
		{
			"id": "skill_x06_ostatni_uklon", "notes": "Ostatni ukłon: a bow to the target, one thrust that leaves it standing in ice, a second bow and the ice falls apart.",
			"keys": [
				[0, {}], [3, {}], [15, Kit.mix(BOW, {"f": [4, 0], "b": [-4, 0]}), "out"], [30, {"lean": 50}],
				[42, Kit.load_up(-8, 2, {"b": [-22, 0], "f": [7, 0], "h": 23, "lean": -12, "r": [-15, -5]}), "out"],
				[52, {"h": 22}],
				[54, Kit.stab(34, 0, {"f": [52, 0], "b": [10, 0], "r": [19, -3], "lean": 30, "l": [-14, -9]}), "snap"],
				[59, {"x": 36, "ring": 2.0}, "out"],
				[82, {"lean": 26}],
				[98, {"x": 22, "h": 31, "lean": 0, "bow": 0, "head": 0, "R": [6, 32], "a": 90, "grip": true, "g": 14, "f": [28, 0], "b": [16, 0]}],
				[106, {"h": 31.5}],
				[118, Kit.mix(BOW, {"f": [27, 0], "b": [18, 0]}), "out"],
				[146, {"lean": 50}], [162, Kit.guard(22, {"f": [31, 0], "b": [13, 0]})],
			],
			"effects": [
				{"k": "ice_prison", "f": 54, "spot": [120, 0], "size": 1.1, "s": {"hold_ticks": 44}},
				{"k": "ice_burst", "f": 118, "spot": [120, 0], "size": 1.1, "seed": 4},
			],
			"markers": {"in": 3, "impact": [54, 118], "out": 82, "return": 146},
		},
		_twelve_spears(),
		{
			"id": "skill_x08_katedra", "notes": "Katedra: the butt strikes once, twice, three times and walls stand up; he walks through and cuts level.",
			"keys": [
				[0, {}], [3, {}],
				[11, {"h": 32, "lean": -5, "R": [9, 44], "a": 90, "g": 14, "f": [7, 0], "b": [-8, 0]}, "out"],
				[14, {"h": 25, "lean": 8, "R": [11, 17], "f": [11, 0]}, "snap"], [20, {"ring": 1.0}],
				[29, {"h": 32, "lean": -6, "R": [9, 48]}, "out"],
				[32, {"h": 23, "lean": 10, "R": [11, 17]}, "snap"], [39, {"ring": 1.0}],
				[50, {"h": 32.4, "lean": -9, "bow": 2, "head": -5, "R": [8, 54]}, "out"], [54, {}],
				[57, {"h": 19, "lean": 14, "bow": -3, "head": 3, "R": [12, 17], "b": [-14, 0], "f": [13, 0]}, "snap"], [62, {"h": 18, "ring": 1.5}, "out"],
				[76, {"h": 19}],
				[88, {"x": 16, "h": 30, "lean": 2, "bow": 0, "head": 0, "r": [2, 2], "a": 130, "f": [13, 0], "b": [28, 0]}],
				[100, {"x": 36, "h": 28, "lean": -6, "yaw": -30, "r": [-8, 2], "a": 175, "g": -12, "f": [52, 0], "b": [28, 0]}],
				[108, {"x": 40, "h": 24, "yaw": -50, "lean": -4}, "out"], [112, {}],
				[117, {"x": 58, "h": 21, "lean": 20, "bow": -2, "yaw": 180, "r": [-12, -8], "a": 180, "f": [74, 0], "b": [40, 0]}, "snap"],
				[122, {"x": 63, "h": 20, "yaw": 340, "lean": 24}, "out"],
				[128, {"yaw": 352, "ring": 2.0}, "out"], [150, {"yaw": 354}],
				[168, Kit.guard(62, {"yaw": 360, "a": 10, "f": [74, 0], "b": [52, 0]})],
			],
			"effects": [
				{"k": "ice_rampart", "f": 14, "to": [-52, 0], "size": 0.5, "s": {"hold_ticks": 96}},
				{"k": "ice_wall", "f": 32, "to": [120, 0], "size": 0.7, "seed": 3, "s": {"hold_ticks": 74}},
				{"k": "ice_rampart", "f": 57, "to": [172, 0], "size": 0.75, "seed": 5, "s": {"hold_ticks": 48}},
				{"k": "ice_burst", "f": 117, "spot": [130, 0], "size": 1.2, "seed": 7},
			],
			"markers": {"in": 3, "impact": [14, 32, 57, 117], "out": 150, "return": 150},
		},
		_the_deep(),
		{
			"id": "skill_x10_wodospad", "notes": "Wodospad: a vault high into the air, a lance of ice grows over him, and they fall together.",
			"keys": [
				[0, {}], [4, {}],
				[13, {"x": 4, "h": 20, "lean": 18, "bow": -3, "R": [14, 26], "a": 60, "g": 14, "f": [18, 0], "b": [-10, 0]}, "out"],
				[16, {"x": 12, "h": 32, "lean": 0, "R": [6, 24], "a": 96, "fa": [4, 31], "ba": [-10, 31]}, "snap"],
				[31, {"x": 34, "h": 118, "lean": -14, "bow": 3, "r": [4, 14], "a": 130, "fa": [10, 16], "ba": [-4, 26]}, "up"],
				[40, {"x": 42, "h": 128, "lean": -6, "r": [2, 16], "a": 200, "fa": [9, 18], "ba": [-6, 24]}, "out"],
				[58, {"x": 46, "h": 129, "lean": 6, "bow": -1, "r": [7, 14], "a": 276, "g": -12, "fa": [8, 13], "ba": [-8, 18]}],
				[66, {"h": 130, "r": [6, 16], "a": 278}],
				[73, {"x": 60, "h": 27, "lean": 14, "r": [9, 10], "a": 276, "fa": [6, 22], "ba": [-14, 18]}, "down"],
				[75, {"x": 62, "h": 19, "lean": 20, "r": [10, 15], "a": 270, "f": [73, 0], "b": [46, 0]}, "snap"],
				[80, {"h": 17, "ring": 1.0}, "out"], [110, {"h": 18}],
				[124, {"h": 30, "lean": 2, "r": [6, 6], "a": 330, "g": 12, "b": [54, 0]}], [136, Kit.guard(62, {"a": 370, "f": [73, 0], "b": [54, 0]})],
			],
			"dig": true,
			"effects": [
				{"k": "ice_spike", "f": 16, "to": [18, 0], "size": 0.5},
				{"k": "ice_lance", "f": 36, "from": [74, 190], "size": 1.0, "s": {"charge_ticks": 32, "lance_distance": 1.9, "impact_strength": 1.8}},
				{"k": "ice_burst", "f": 75, "spot": [84, 0], "size": 1.3, "seed": 5},
			],
			"markers": {"in": 4, "takeoff": 16, "impact": 75, "land": 75, "out": 110, "return": 110},
		},
		{
			"id": "skill_x11_pierwszy_snieg", "notes": "Pierwszy śnieg: he looks up at fine ice falling, walks slowly through it, then one fast step and a thrust right through.",
			"keys": [
				[0, {}], [3, {}],
				[14, {"h": 31, "lean": -6, "bow": 2, "head": -14, "R": [7, 32], "a": 88, "g": 14, "f": [6, 0], "b": [-6, 0]}, "out"],
				[34, {"h": 31.4, "head": -16}],
				[46, {"x": 9, "h": 31, "lean": 2, "head": -4, "bow": 0, "f": [6, 0], "b": [18, 0]}],
				[58, {"x": 21, "f": [31, 0], "b": [18, 0]}], [70, {"x": 33, "f": [31, 0], "b": [42, 0], "head": 0}],
				[82, Kit.load_up(38, 0, {"h": 22, "lean": 8, "f": [54, 0], "b": [26, 0], "r": [-15, -8]}), "out"],
				[92, {"h": 21, "lean": 10}],
				[95, Kit.stab(134, 0, {"f": [152, 0], "b": [110, 0], "r": [19, -3], "lean": 32, "l": [-15, -8], "h": 21}), "snap"],
				[100, {"x": 138, "ring": 2.0}, "out"],
				[128, {"lean": 28}],
				[144, {"x": 142, "h": 31, "lean": -2, "R": [6, 32], "a": 88, "grip": true, "f": [150, 0], "b": [134, 0], "head": -4}],
				[152, {}], [166, Kit.guard(142, {"f": [151, 0], "b": [133, 0]})],
			],
			"effects": [
				{"k": "ice_hail", "f": 12, "to": [70, 0], "size": 0.6, "amount": 0.7, "reach": 1.4, "s": {"hold_ticks": 30}},
				{"k": "ice_hail", "f": 50, "to": [110, 0], "size": 0.6, "amount": 0.7, "reach": 1.4, "seed": 5, "s": {"hold_ticks": 14}},
				{"k": "ice_shards", "f": 96, "to": [60, 0], "size": 1.0, "reach": 1.0, "seed": 3},
				{"k": "ice_spike", "f": 98, "to": [215, 0], "size": 1.3, "seed": 6},
			],
			"markers": {"in": 3, "impact": 95, "out": 128, "return": 152},
		},
		{
			"id": "skill_x12_wir_polarny", "notes": "Wir polarny: the spear turns over his head, then the whole body turns with it; ice climbs in a spiral until the butt stops it all.",
			"keys": [
				[0, {}], [3, {}],
				[12, {"h": 31, "lean": -3, "r": [3, 18], "a": 176, "g": -8, "f": [10, 0], "b": [-10, 0], "head": -3}, "out"],
				[20, {"yaw": 180, "x": 4}, "in"], [28, {"yaw": 540, "x": 10, "f": [20, 0], "b": [0, 0]}, "lin"], [35, {"yaw": 900, "x": 16}, "lin"],
				[42, {"yaw": 1260, "x": 24, "h": 25, "r": [-8, 0], "a": 180, "f": [36, 0], "b": [10, 0]}, "lin"],
				[49, {"yaw": 1620, "x": 32, "h": 21, "lean": 10, "r": [-12, -7], "f": [46, 0], "b": [16, 0]}, "lin"],
				[56, {"yaw": 1980, "x": 40, "h": 18, "lean": 14, "r": [-14, -9], "f": [55, 0], "b": [22, 0]}, "lin"],
				[62, {"yaw": 2140, "x": 44, "h": 31, "lean": -6, "bow": 2, "r": [4, 14], "a": 96, "g": 10, "f": [54, 0], "b": [34, 0]}, "out"],
				[66, {"yaw": 2160, "h": 32.4}],
				[69, {"x": 46, "h": 18, "lean": 14, "bow": -3, "R": [13, 17], "a": 90, "g": 14, "f": [59, 0], "b": [30, 0]}, "snap"],
				[74, {"h": 17, "ring": 1.5}, "out"], [106, {"h": 18}],
				[122, Kit.guard(46, {"yaw": 2160, "f": [57, 0], "b": [36, 0]})],
			],
			"effects": [
				{"k": "ice_nova", "f": 28, "spot": [10, 0], "size": 0.55, "s": {"hold_ticks": 30}},
				{"k": "ice_nova", "f": 42, "spot": [24, 0], "size": 0.95, "seed": 3, "s": {"hold_ticks": 20}},
				{"k": "ice_crown", "f": 56, "spot": [40, 0], "size": 1.0, "seed": 5, "s": {"hold_ticks": 10}},
				{"k": "ice_burst", "f": 69, "spot": [58, 0], "size": 1.5, "seed": 7},
			],
			"markers": {"in": 3, "impact": [28, 42, 56, 69], "out": 106, "return": 106},
		},
		{
			"id": "skill_x13_lustra", "notes": "Lustra: three walls of ice, then one run with the spear in line that breaks them one after another.",
			"keys": [
				[0, {}], [3, {}],
				[10, {"h": 32, "lean": -6, "R": [8, 48], "a": 90, "g": 14, "f": [7, 0], "b": [-8, 0]}, "out"],
				[13, {"h": 23, "lean": 10, "R": [11, 17], "f": [12, 0], "b": [-12, 0]}, "snap"], [18, {"ring": 1.0}],
				[34, {"h": 24}],
				[46, Kit.load_up(-8, 0, {"b": [-22, 0], "f": [7, 0], "h": 22, "lean": -8, "r": [-15, -7]}), "out"], [54, {"h": 21}],
				[57, Kit.stab(34, 0, {"f": [52, 0], "b": [10, 0], "r": [17, -3]}), "snap"], [62, {"x": 38, "ring": 1.0}, "out"],
				[65, Kit.stab(78, 0, {"f": [96, 0], "b": [54, 0], "r": [18, -3], "h": 22}), "snap"], [70, {"x": 82, "ring": 1.0}, "out"],
				[73, Kit.stab(126, 0, {"f": [145, 0], "b": [102, 0], "r": [19, -3], "h": 20, "lean": 32}), "snap"],
				[78, {"x": 130, "ring": 2.5}, "out"],
				[104, {"lean": 28}], [122, Kit.guard(130, {"f": [141, 0], "b": [121, 0]})],
			],
			"effects": [
				{"k": "ice_wall", "f": 13, "to": [84, 0], "size": 0.5, "s": {"hold_ticks": 40}},
				{"k": "ice_wall", "f": 19, "to": [130, 0], "size": 0.6, "seed": 3, "s": {"hold_ticks": 42}},
				{"k": "ice_wall", "f": 25, "to": [180, 0], "size": 0.75, "seed": 5, "s": {"hold_ticks": 44}},
				{"k": "ice_burst", "f": 57, "spot": [90, 0], "size": 0.5, "seed": 2},
				{"k": "ice_burst", "f": 65, "spot": [136, 0], "size": 0.65, "seed": 4},
				{"k": "ice_burst", "f": 73, "spot": [188, 0], "size": 0.9, "seed": 6},
				{"k": "ice_barrage", "f": 46, "spot": [90, 0], "size": 0.8, "seed": 8},
			],
			"markers": {"in": 3, "impact": [57, 65, 73], "out": 104, "return": 104},
		},
		{
			"id": "skill_x14_serce_zimy", "notes": "Serce zimy: the shaft against his chest, a breath in, ice closes round him; he opens and it bursts outwards.",
			"keys": [
				[0, {}], [3, {}],
				[16, {"h": 27, "lean": 10, "bow": -3, "head": 14, "r": [6, -4], "a": 86, "g": -9, "f": [8, 0], "b": [-9, 0]}, "out"],
				[40, {"h": 23, "lean": 16, "bow": -4, "head": 18, "r": [5, -5]}],
				[62, {"h": 20, "lean": 20, "bow": -5, "head": 20}],
				[66, {"h": 32.4, "lean": -14, "bow": 5, "head": -12, "r": [15, 13], "a": 30, "l": [-15, 11], "f": [12, 0], "b": [-13, 0]}, "snap"],
				[71, {"h": 32, "ring": 2.5}, "out"],
				[96, {"lean": -10}],
				[110, {"h": 31, "lean": 0, "bow": 0, "head": 0, "r": [4, -6], "a": 24, "l": [6, -8]}], [122, Kit.mix(Kit.GUARD, {"f": [12, 0], "b": [-13, 0]})],
			],
			"effects": [
				{"k": "ice_frost_ground", "f": 10, "to": [6, 0], "size": 0.7, "reach": 0.4, "s": {"hold_ticks": 26}},
				{"k": "ice_prison", "f": 34, "spot": [0, 0], "size": 0.6, "s": {"hold_ticks": 12}},
				{"k": "ice_burst", "f": 66, "spot": [0, 0], "size": 1.4, "seed": 4},
				{"k": "ice_glacier", "f": 67, "to": [44, 0], "size": 0.9, "reach": 0.7, "seed": 6, "s": {"front_speed": 22.0}},
				{"k": "ice_glacier", "f": 67, "to": [-44, 0], "turn": 180, "size": 0.9, "reach": 0.7, "seed": 8, "s": {"front_speed": 22.0}},
			],
			"markers": {"in": 3, "impact": 66, "out": 96, "return": 96},
		},
		{
			"id": "skill_x15_gniew_cichego", "notes": "Gniew cichego: he lets go of the spear and it hangs in the current; his hand sends it through three passes, he catches it and calls the bolt.",
			"keys": [
				[0, {}], [3, {}],
				[14, {"h": 31, "lean": -4, "r": [10, 4], "a": 0, "g": 12, "f": [9, 0], "b": [-9, 0]}, "out"],
				[20, {"W": [14, 54], "r": [4, 2], "l": [-6, -14], "a": 0}, "out"],
				[34, {"W": [16, 60], "r": [-6, 12], "lean": -8, "head": -4, "a": -4}],
				[37, {"W": [150, 40], "r": [17, 6], "lean": 12, "bow": -2, "x": 4, "h": 27, "f": [16, 0], "b": [-12, 0], "head": 0}, "snap"],
				[43, {"W": [230, 60], "a": 60}, "out"], [47, {"W": [236, 90], "a": 180, "r": [14, 14]}],
				[50, {"W": [60, 74], "a": 186, "r": [-12, 10], "lean": -6}, "snap"],
				[55, {"W": [-10, 80], "a": 260}, "out"], [59, {"W": [0, 100], "a": 336, "r": [-6, 18]}],
				[62, {"W": [170, 34], "a": 340, "r": [18, -2], "lean": 18, "h": 24}, "snap"],
				[67, {"W": [220, 70], "a": 420}, "out"], [72, {"W": [190, 120], "a": 470, "r": [8, 18], "lean": -4, "h": 30}],
				[78, {"W": [24, 92], "a": 450, "r": [6, 18], "h": 31, "lean": -8, "bow": 2, "head": -6}, "in"],
				[81, {"hold": true, "r": [6, 16], "a": 440, "grip": true, "g": 10}, "snap"], [90, {"a": 484, "r": [2, 16], "lean": -12}, "out"],
				[94, {"h": 32.2}],
				[97, {"x": 22, "h": 19, "lean": 28, "bow": -4, "head": 4, "r": [15, -4], "a": 346, "f": [40, 0], "b": [0, 0], "g": 13}, "snap"],
				[102, {"x": 24, "h": 18, "ring": 2.0}, "out"], [130, {"lean": 25}], [148, Kit.guard(22, {"a": 370, "f": [33, 0], "b": [12, 0]})],
			],
			"effects": [
				{"k": "bolt_weapon", "f": 12, "len": 88},
				{"k": "bolt_spear", "f": 37, "spot": [60, 46], "angle": -2, "len": 18, "size": 1.2},
				{"k": "bolt_quick", "f": 38, "to": [150, 0]},
				{"k": "bolt_spear", "f": 50, "spot": [190, 84], "angle": 180, "len": 18, "size": 1.2, "seed": 3},
				{"k": "bolt_spear", "f": 62, "spot": [60, 70], "angle": -14, "len": 18, "size": 1.3, "seed": 5},
				{"k": "bolt_quick", "f": 63, "to": [175, 0], "size": 1.3, "seed": 4},
				{"k": "lightning", "f": 93, "spot": [118, 0]},
				{"k": "bolt_fist", "f": 97, "size": 2.0},
				{"k": "bolt_ground", "f": 98, "spot": [118, 0], "size": 2.0, "len": 40},
			],
			"markers": {"in": 3, "impact": [37, 50, 62, 97], "out": 130, "return": 130},
		},
		{
			"id": "skill_x16_oko_cyklonu", "notes": "Oko cyklonu: he sits in the middle of the storm and does not move; one thrust gathers all of it.",
			"keys": [
				[0, {}], [3, {}],
				[16, {"x": -2, "h": 17, "lean": 2, "bow": -1, "head": 8, "f": [13, 0], "b": [-18, 4], "r": [10, -12], "a": 0, "g": -10}, "out"],
				[92, {"h": 17.3, "head": 9}],
				[95, {"head": -2, "h": 18}, "snap"], [101, {}],
				[108, Kit.load_up(-6, 0, {"h": 21, "lean": 0, "f": [13, 0], "b": [-18, 0], "r": [-15, -7]}), "out"], [113, {"h": 20}],
				[115, Kit.stab(20, 0, {"f": [38, 0], "b": [-4, 0], "r": [19, -3], "lean": 31, "h": 20}), "snap"],
				[120, {"x": 23, "ring": 2.5}, "out"], [146, {"lean": 27}], [164, Kit.guard(16, {"f": [25, 0], "b": [6, 0]})],
			],
			"effects": [
				{"k": "bolt_cage", "f": 18, "spot": [0, 0], "size": 1.3, "len": 36},
				{"k": "bolt_storm", "f": 32, "to": [40, 0], "size": 1.2},
				{"k": "bolt_storm", "f": 44, "to": [-130, 0], "size": 1.2, "seed": 5},
				{"k": "bolt_cage", "f": 60, "spot": [0, 0], "size": 1.7, "seed": 4, "len": 40},
				{"k": "bolt_aura", "f": 84, "len": 30},
				{"k": "bolt_weapon", "f": 95, "len": 46},
				{"k": "bolt_beam", "f": 115, "angle": 0, "size": 2.0, "len": 30},
				{"k": "bolt_beam", "f": 117, "angle": 2, "size": 1.6, "len": 26, "seed": 5},
				{"k": "bolt_fist", "f": 115, "size": 2.4},
			],
			"markers": {"in": 3, "impact": 115, "out": 146, "return": 146},
		},
		{
			"id": "skill_x17_piorun_kulisty", "notes": "Piorun kulisty: the ball grows on the point, he leads it round like on a leash and pierces it over the target.",
			"keys": [
				[0, {}], [3, {}],
				[14, {"x": -4, "h": 25, "lean": -4, "r": [2, -4], "a": 20, "b": [-16, 0], "f": [8, 0]}, "out"], [34, {"h": 23, "lean": -8, "r": [-2, -5], "a": 24}],
				[46, {"x": 2, "h": 31, "lean": -8, "r": [4, 12], "a": 96, "f": [10, 0], "b": [-8, 0]}, "in"],
				[56, {"x": 10, "h": 26, "lean": 12, "r": [12, 2], "a": 12, "f": [24, 0]}, "out"],
				[68, {"x": 20, "h": 30, "lean": -6, "r": [5, 12], "a": 80, "b": [12, 0], "f": [30, 0]}, "in"],
				[78, {"x": 30, "h": 24, "lean": 16, "r": [14, 0], "a": 4, "f": [46, 0], "b": [10, 0]}, "out"],
				[88, Kit.load_up(28, 2, {"f": [44, 0], "b": [13, 0], "h": 22, "lean": -12}), "out"], [93, {}],
				[95, Kit.stab(62, 0, {"f": [80, 0], "b": [38, 0], "r": [19, -2], "lean": 30}), "snap"],
				[100, {"x": 65, "ring": 2.5}, "out"], [126, {"lean": 26}], [144, Kit.guard(62, {"f": [73, 0], "b": [52, 0]})],
			],
			"effects": [
				{"k": "bolt_weapon", "f": 6, "len": 90},
				{"k": "bolt_orb", "f": 10, "len": 87, "size": 0.6, "angle": 0, "moves": _leash([[10, 64, 48], [34, 60, 56], [46, 6, 116], [56, 76, 50], [68, 34, 114], [78, 100, 42], [93, 132, 38]], 42.0)},
				{"k": "bolt_fist", "f": 97, "spot": [138, 38], "size": 2.8, "len": 12, "seed": 3},
				{"k": "bolt_fist", "f": 103, "spot": [138, 38], "size": 3.6, "len": 14, "seed": 5},
				{"k": "bolt_fist", "f": 95, "size": 2.4},
				{"k": "bolt_ground", "f": 97, "spot": [138, 0], "size": 2.0, "len": 40},
			],
			"markers": {"in": 3, "impact": 95, "out": 126, "return": 126},
		},
		_blink(),
		{
			"id": "skill_x19_drabina_do_nieba", "notes": "Drabina do nieba: he climbs by hops on bolts rising from the ground, turns the spear down and falls as one great bolt.",
			"keys": [
				[0, {}], [8, {"h": 21, "lean": 18, "bow": -3, "r": [-4, -10], "a": 14}, "out"],
				[11, {"x": 6, "h": 32, "lean": 2, "r": [4, 6], "a": 40, "fa": [4, 31], "ba": [-10, 31]}, "snap"],
				[20, {"x": 24, "h": 62, "fa": [14, 16], "ba": [-4, 28]}, "up"],
				[24, {"x": 28, "h": 58, "lean": 14, "bow": -2, "fa": [8, 21], "ba": [-6, 24]}, "in"],
				[27, {"x": 33, "h": 70, "lean": 0, "fa": [2, 32], "ba": [-10, 28]}, "snap"],
				[35, {"x": 20, "h": 98, "yaw": 180, "fa": [14, 16], "ba": [-4, 28]}, "up"],
				[39, {"x": 16, "h": 94, "lean": 14, "fa": [8, 21], "ba": [-6, 24]}, "in"],
				[42, {"x": 20, "h": 106, "lean": 0, "yaw": 200, "fa": [2, 32], "ba": [-10, 28]}, "snap"],
				[52, {"x": 44, "h": 142, "lean": -14, "bow": 3, "yaw": 360, "r": [3, 16], "a": 100, "fa": [12, 16], "ba": [-6, 26]}, "up"],
				[62, {"x": 52, "h": 148, "lean": 6, "bow": -2, "r": [7, 14], "a": 270, "g": -12, "fa": [8, 14], "ba": [-8, 20]}, "out"], [70, {"r": [7, 16], "h": 149}],
				[76, {"x": 64, "h": 28, "lean": 12, "r": [9, 10], "fa": [6, 22], "ba": [-14, 18]}, "down"],
				[78, {"x": 66, "h": 18, "lean": 20, "r": [10, 15], "f": [77, 0], "b": [50, 0]}, "snap"], [84, {"h": 17, "ring": 1.0}, "out"],
				[116, {"h": 18}], [130, {"h": 30, "lean": 2, "r": [6, 6], "a": 330, "g": 12, "b": [58, 0]}], [142, Kit.guard(66, {"yaw": 360, "a": 370, "f": [77, 0], "b": [58, 0]})],
			],
			"dig": true,
			"effects": [
				{"k": "bolt_rising", "f": 9, "to": [16, 0], "size": 0.9, "len": 24},
				{"k": "bolt_rising", "f": 22, "spot": [6, 38], "size": 0.9, "len": 22, "seed": 3},
				{"k": "bolt_rising", "f": 37, "spot": [-10, 74], "size": 0.9, "len": 22, "seed": 5},
				{"k": "bolt_weapon", "f": 40, "len": 60},
				{"k": "bolt_aura", "f": 60, "len": 20},
				{"k": "lightning", "f": 74, "spot": [78, 0]},
				{"k": "bolt_dash", "f": 71, "at": 2, "len": 10},
				{"k": "bolt_nova", "f": 78, "spot": [78, 8], "size": 1.8},
				{"k": "bolt_ground", "f": 79, "spot": [78, 0], "size": 2.2, "len": 42},
			],
			"markers": {"in": 4, "takeoff": 11, "impact": 78, "land": 78, "out": 116, "return": 116},
		},
		{
			"id": "skill_x20_przesilenie", "notes": "Przesilenie: frost on one side, current on the other; ice blow, bolt blow, faster each time, then both into the ground.",
			"keys": [
				[0, {}], [3, {}],
				[16, {"h": 28, "lean": -4, "bow": 1, "r": [9, 0], "a": 0, "g": -18, "f": [12, 0], "b": [-12, 0]}, "out"], [26, {"h": 27}],
				[30, {"x": 6, "lean": -10, "r": [-4, 10], "a": 100, "g": 12}, "in"],
				[33, {"x": 14, "h": 23, "lean": 22, "bow": -3, "r": [14, -5], "a": -12, "f": [30, 0], "b": [-8, 0]}, "snap"], [38, {"ring": 1.0}],
				[45, Kit.load_up(24, 0, {"f": [32, 0], "b": [14, 0]})], [47, Kit.stab(36, 0, {"f": [52, 0], "b": [14, 0]}), "snap"], [51, {"ring": 1.0}],
				[57, {"x": 46, "h": 30, "lean": -10, "r": [0, 14], "a": 130, "f": [53, 0], "b": [36, 0]}],
				[60, {"x": 58, "h": 22, "lean": 24, "r": [14, -5], "a": -12, "f": [76, 0], "b": [36, 0]}, "snap"], [63, {"ring": 1.0}],
				[68, Kit.load_up(68, 0, {"f": [76, 0], "b": [56, 0]})], [70, Kit.stab(80, 0, {"f": [96, 0], "b": [57, 0]}), "snap"], [74, {"ring": 1.0}],
				[86, {"x": 84, "h": 32, "lean": -10, "bow": 3, "head": -6, "R": [8, 58], "a": 90, "g": 14, "f": [94, 0], "b": [76, 0]}, "out"], [92, {"h": 32.4, "R": [8, 60]}],
				[95, {"x": 86, "h": 17, "lean": 16, "bow": -4, "head": 4, "R": [13, 17], "a": 90, "f": [100, 0], "b": [70, 0]}, "snap"],
				[100, {"h": 16, "ring": 1.5}, "out"], [132, {"h": 17}], [150, Kit.guard(86, {"f": [97, 0], "b": [76, 0]})],
			],
			"effects": [
				{"k": "ice_frost_ground", "f": 8, "to": [-20, 0], "turn": 180, "size": 0.6, "reach": 0.4},
				{"k": "bolt_weapon", "f": 8, "len": 90},
				{"k": "bolt_ground", "f": 12, "spot": [30, 0], "len": 16},
				{"k": "ice_wave", "f": 33, "to": [68, 0], "size": 0.5, "reach": 0.6},
				{"k": "bolt_fist", "f": 47, "size": 1.6}, {"k": "bolt_quick", "f": 47, "to": [106, 0], "size": 1.2},
				{"k": "ice_wave", "f": 60, "to": [112, 0], "size": 0.7, "reach": 0.6, "seed": 4},
				{"k": "bolt_fist", "f": 70, "size": 2.0}, {"k": "bolt_quick", "f": 70, "to": [150, 0], "size": 1.4, "seed": 3},
				{"k": "ice_crown", "f": 95, "spot": [99, 0], "size": 1.2, "seed": 6},
				{"k": "lightning", "f": 91, "spot": [99, 0]},
				{"k": "bolt_ground", "f": 96, "spot": [99, 0], "size": 2.4, "len": 44},
			],
			"markers": {"in": 3, "impact": [33, 47, 60, 70, 95], "out": 132, "return": 132},
		},
	]


## Effect places for an orb kept on the point: it flies forward at [param speed] pixels a second by
## itself, so every place is moved back by what it has flown.
static func _leash(moves: Array, speed: float) -> Array:
	return moves.map(func(m: Array) -> Array: return [m[0], m[1] - speed * (m[0] - moves[0][0]) / 60.0, m[2], 0])


## Ever faster thrusts on the spot; the last one is slow, and it breaks the ice.
static func _thousand_drops() -> Dictionary:
	var keys: Array = [[0, {}], [3, {}], [14, Kit.load_up(-3, 0, {"f": [12, 0], "b": [-16, 0], "h": 24, "lean": 4}), "out"], [30, {"h": 23}]]
	var marks: Array = []
	var at: int = 30
	var angles: Array[float] = [0.0, 14.0, -12.0, 22.0, 4.0, -8.0, 18.0, -14.0, 8.0, 0.0, 20.0, -10.0, 10.0]
	for i in angles.size():
		var a: float = angles[i]
		keys.append([at + 2, Kit.stab(11, a, {"f": [27, 0], "b": [-13, 0]}), "snap"])
		marks.append(at + 2)
		var back: int = maxi(3, 8 - i)
		at += 2 + back
		keys.append([at, {"x": 7.0, "r": [-3, -6], "a": angles[mini(i + 1, angles.size() - 1)] * 0.6, "lean": 13.0, "h": 24.0}])
	keys.append_array([
		[at + 14, Kit.load_up(-4, 0, {"f": [14, 0], "b": [-17, 0], "h": 24, "lean": -10, "r": [-16, -6]}), "out"],
		[at + 40, Kit.stab(12, 0, {"f": [28, 0], "b": [-11, 0], "r": [18, -3]})],
		[at + 62, {"lean": 23}], [at + 78, Kit.GUARD],
	])
	return {
		"id": "skill_x02_tysiac_kropel", "notes": "Tysiąc kropel: thirteen thrusts on the spot, each sooner than the last; the final one is slow, and only that one breaks the ice.",
		"keys": keys,
		"effects": [
			{"k": "ice_barrage", "f": 10, "spot": [0, 0], "size": 0.8, "reach": 0.8, "s": {"hold_ticks": 40}},
			{"k": "ice_barrage", "f": 44, "spot": [0, 0], "size": 0.9, "reach": 0.9, "seed": 4, "s": {"hold_ticks": 40}},
			{"k": "ice_spikes", "f": 60, "to": [84, 0], "size": 0.8, "reach": 0.7, "seed": 3, "s": {"rhythm": 0, "hold_ticks": 46}},
			{"k": "ice_burst", "f": at + 38, "spot": [110, 0], "size": 1.3, "seed": 5},
		],
		"markers": {"in": 3, "impact": marks + [at + 38], "out": at + 62, "return": at + 62},
	}


## A road of ice, a run up it, a leap off its end.
static func _ice_bridge() -> Dictionary:
	var keys: Array = [
		[0, {}], [3, {}],
		[11, {"h": 32, "lean": -6, "R": [10, 48], "a": 90, "g": 14, "f": [7, 0], "b": [-8, 0]}, "out"],
		[14, {"h": 22, "lean": 12, "bow": -3, "R": [12, 17], "f": [12, 0], "b": [-12, 0]}, "snap"], [20, {"ring": 1.0}], [28, {}],
		[36, {"x": 2, "h": 25, "lean": 20, "r": [-8, -8], "a": 14, "f": [12, 0], "b": [-10, 0]}, "in"],
	]
	keys.append_array(Kit.run(36, 6, 5, 27, 8, {"r": [-9, -7], "a": 16}, 13.0, false))
	keys.append_array([
		[84, {"x": 170, "h": 142, "lean": -10, "bow": 3, "r": [2, 16], "a": 60, "fa": [12, 14], "ba": [-6, 26]}, "up"],
		[92, {"x": 186, "h": 148, "lean": 8, "bow": -2, "r": [7, 14], "a": -90, "g": -12, "fa": [8, 14], "ba": [-8, 20]}, "out"], [97, {"x": 192, "r": [7, 16]}],
		[104, {"x": 204, "h": 27, "lean": 14, "r": [9, 10], "fa": [6, 22], "ba": [-14, 18]}, "down"],
		[106, {"x": 206, "h": 19, "lean": 20, "r": [10, 15], "f": [217, 0], "b": [190, 0]}, "snap"], [111, {"h": 17, "ring": 1.0}, "out"],
		[138, {"h": 18}], [152, {"h": 30, "lean": 2, "r": [6, 6], "a": -30, "g": 12, "b": [198, 0]}], [164, Kit.guard(206, {"f": [217, 0], "b": [198, 0]})],
	])
	return {
		"id": "skill_x03_lodowy_most", "notes": "Lodowy most: he plants the spear and a road of ice climbs ahead; he runs up it, leaps off the end and falls on the point.",
		"keys": keys, "dig": true,
		"effects": [
			{"k": "ice_spikes", "f": 14, "to": [40, 0], "size": 1.0, "reach": 1.1, "s": {"rhythm": 0, "hold_ticks": 60, "lean_degrees": 50.0, "density": 1.2}},
			{"k": "ice_crown", "f": 106, "spot": [218, 0], "size": 1.3, "seed": 5},
		],
		"markers": {"in": 3, "takeoff": 77, "impact": 106, "land": 106, "out": 138, "return": 138},
	}


## Icicles rise round him and fly one volley per step; his own spear's thrust closes it.
static func _twelve_spears() -> Dictionary:
	var keys: Array = [
		[0, {}], [3, {}],
		[14, {"h": 31, "lean": -8, "bow": 2, "head": -5, "r": [6, 15], "a": 84, "g": 12, "f": [8, 0], "b": [-8, 0]}, "out"], [30, {"h": 31.6}],
	]
	var x: float = 0.0
	var at: int = 30
	for i in 3:
		keys.append([at + 3, {"x": x + 12, "h": 26, "lean": 14, "bow": -2, "head": 0, "r": [13, 4], "a": 8, "f": [x + 26, 0], "b": [x - 8, 0]}, "snap"])
		keys.append([at + 8, {"ring": 1.0}])
		keys.append([at + 18, {"x": x + 20, "h": 31, "lean": -7, "bow": 2, "r": [5, 15], "a": 80, "f": [x + 27, 0], "b": [x + 12, 0]}])
		x += 20.0
		at += 18
	keys.append_array([
		[at + 10, Kit.load_up(x + 2, 2, {"f": [x + 16, 0], "b": [x - 10, 0], "h": 23, "lean": -14, "r": [-16, -4]}), "out"], [at + 18, {"h": 22}],
		[at + 20, Kit.stab(x + 22, 0, {"f": [x + 41, 0], "b": [x - 2, 0], "r": [19, -2], "l": [-14, -8], "lean": 30}), "snap"], [at + 25, {"ring": 2.5}],
		[at + 48, {"lean": 26}], [at + 64, Kit.guard(x + 20, {"f": [x + 30, 0], "b": [x + 11, 0]})],
	])
	return {
		"id": "skill_x07_dwanascie_wloczni", "notes": "Dwanaście włóczni: spears of ice rise round him, he sends them off walking, and adds his own at the end.",
		"keys": keys,
		"effects": [
			{"k": "ice_volley", "f": 8, "spot": [0, 0], "size": 0.95, "amount": 0.7},
			{"k": "ice_volley", "f": 26, "spot": [20, 0], "size": 1.0, "amount": 0.7, "seed": 4},
			{"k": "ice_volley", "f": 44, "spot": [40, 0], "size": 1.05, "amount": 0.7, "seed": 6},
			{"k": "ice_lance_far", "f": at - 2, "from": [x + 82, 38], "size": 0.9, "s": {"charge_ticks": 22}},
		],
		"markers": {"in": 3, "impact": [33, 51, 69, at + 20], "out": at + 48, "return": at + 48},
	}


## Three slides through the frost, each back the other way, then up out of it.
static func _the_deep() -> Dictionary:
	var keys: Array = [
		[0, {}], [3, {}],
		[12, {"h": 24, "lean": 14, "bow": -2, "R": [10, 17], "a": 88, "g": 14, "f": [11, 0], "b": [-11, 0]}, "snap"], [24, {"h": 25}],
		[31, {"x": -4, "h": 19, "lean": 18, "r": [-12, -6], "a": 0, "f": [10, 0], "b": [-18, 0]}, "out"],
	]
	var low := {"h": 17.0, "lean": -20.0, "bow": 2.0, "r": [9, -7], "a": 4.0}
	var marks: Array = []
	var at: int = 31
	for i in 3:
		var from: float = -4.0 if i % 2 == 0 else 150.0
		var to: float = 150.0 - from - 4.0 if i % 2 == 0 else 0.0
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		var yaw: float = 180.0 * i
		keys.append([at + 4, Kit.mix(low, {"x": from + dir * 24, "f": [from + dir * 24 + 23, 0], "b": [from + dir * 24 - 14, 0], "yaw": yaw}), "in"])
		keys.append([at + 14, Kit.mix(low, {"x": to - dir * 10, "f": [to - dir * 10 + 23, 0], "b": [to - dir * 10 - 14, 0]}), "lin"])
		marks.append(at + 9)
		keys.append([at + 21, {"x": to, "h": 21, "lean": 4, "f": [to + 14, 0], "b": [to - 12, 0], "yaw": yaw + (180.0 if i < 2 else 0.0), "r": [-6, -8]}, "out"])
		at += 21
	keys.append_array([
		[at + 6, {"x": 150, "h": 16, "lean": 26, "bow": -4, "yaw": 540, "r": [-2, -9], "a": 20, "f": [160, 0], "b": [138, 0]}, "out"],
		[at + 9, {"x": 146, "h": 33, "lean": -8, "bow": 3, "yaw": 540, "r": [8, 19], "a": 72, "g": 10, "fa": [4, 32], "ba": [-8, 31]}, "snap"],
		[at + 20, {"x": 138, "h": 70, "r": [8, 20], "a": 78, "fa": [8, 26], "ba": [-6, 31]}, "up"], [at + 26, {"h": 70}],
		[at + 38, {"x": 132, "h": 22, "lean": 10, "bow": -2, "r": [4, 2], "a": 40, "f": [142, 0], "b": [120, 0]}, "down"], [at + 43, {"h": 19}, "out"], [at + 52, {}],
		[at + 68, Kit.guard(132, {"yaw": 720, "f": [142, 0], "b": [122, 0]})],
	])
	return {
		"id": "skill_x09_glebina", "notes": "Głębina: frost covers the ground, he passes low through it three times, there and back, and comes up under the target.",
		"keys": keys,
		"effects": [
			{"k": "ice_frost_ground", "f": 12, "to": [16, 0], "size": 1.0, "reach": 1.1, "s": {"hold_ticks": 60}},
			{"k": "ice_spike", "f": marks[0], "to": [70, 0], "size": 0.6},
			{"k": "ice_spike", "f": marks[1], "to": [90, 0], "size": 0.75, "seed": 3},
			{"k": "ice_spike", "f": marks[2], "to": [60, 0], "size": 0.9, "seed": 5},
			{"k": "ice_crown", "f": at + 9, "spot": [130, 0], "size": 1.0, "seed": 7},
		],
		"markers": {"in": 3, "impact": marks + [at + 9], "out": at + 43, "return": at + 52},
	}


## A calm walk, seven flashes, each ending in another pose, and he stands where he began.
static func _blink() -> Dictionary:
	var keys: Array = [
		[0, {}], [3, {}], [12, {"x": 6, "h": 31, "lean": 1, "head": 0, "R": [6, 32], "a": 84, "f": [2, 0], "b": [15, 0]}],
		[23, {"x": 18, "f": [28, 0], "b": [15, 0]}], [34, {"x": 28, "f": [28, 0], "b": [36, 0]}],
	]
	# [x, height off the ground, pose]
	var stops: Array = [
		[90, 0, Kit.stab(0, 0)],
		[150, 34, {"h": 26, "lean": 20, "bow": -2, "r": [14, -4], "a": -24, "g": 12}],
		[60, 0, {"h": 21, "lean": 18, "bow": -2, "r": [15, -4], "a": 172, "g": -10}],
		[180, 0, Kit.stab(0, 18, {"r": [14, 2]})],
		[110, 62, {"h": 24, "lean": 14, "bow": -2, "r": [8, 8], "a": -88, "g": -12}],
		[200, 0, {"h": 18, "lean": 28, "bow": -4, "r": [15, -3], "a": -12, "g": 12}],
		[120, 0, {"h": 22, "lean": 24, "bow": -3, "r": [16, -3], "a": 0, "g": 12}],
	]
	var effects: Array = [{"k": "bolt_weapon", "f": 26, "len": 96}]
	var marks: Array = []
	var at: int = 38
	for i in stops.size():
		var x: float = stops[i][0]
		var up: float = stops[i][1]
		var pose: Dictionary = (stops[i][2] as Dictionary).duplicate(true)
		pose["x"] = x
		pose["h"] = pose["h"] + up
		if up > 0.0:
			pose["fa"] = [14, 20]
			pose["ba"] = [-12, 26]
		else:
			pose["f"] = [x + 16, 0]
			pose["b"] = [x - 20, 0]
		keys.append([at + 2, pose, "snap"])
		keys.append([at + 7, {"x": x + 2, "ring": 1.5}])
		marks.append(at + 2)
		effects.append({"k": "bolt_dash", "f": at, "at": 2, "len": 6, "seed": i + 1})
		effects.append({"k": "bolt_fist", "f": at + 2, "size": 1.0 + 0.15 * i, "seed": i + 1})
		at += 9
	keys.append_array([
		[at + 2, {"x": 0, "h": 31, "lean": 4, "bow": -1, "head": 16, "R": [6, 32], "a": 88, "g": 14, "f": [6, 0], "b": [-6, 0]}, "snap"],
		[at + 26, {"head": 18}], [at + 40, {"head": 6}], [at + 52, Kit.GUARD],
	])
	effects.append({"k": "bolt_dash", "f": at, "at": 2, "len": 6, "seed": 9})
	effects.append({"k": "bolt_triple", "f": at + 14, "to": [90, 0], "size": 1.3, "seed": 4})
	effects.append({"k": "bolt_fist", "f": at + 16, "spot": [130, 34], "size": 2.6})
	return {
		"id": "skill_x18_mgnienie", "notes": "Mgnienie: a calm walk, seven flashes with seven poses, and he stands where he began with his head bowed when it all lands.",
		"keys": keys, "effects": effects,
		"markers": {"in": 3, "impact": marks + [at + 16], "out": at + 40, "return": at + 40},
	}
