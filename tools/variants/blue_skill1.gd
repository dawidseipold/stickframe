extends RefCounted
## Blue's skill 1, "Zmarszczka" (#231): one precise close hit, ten ways (storyboards approved by
## Dawid 2026-12-22). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const G: Dictionary = Kit.GUARD
## Share of the written time wind-ups and recoveries take (Dawid 2026-12-22: all of them were too slow).
const TEMPO: float = 0.55


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = _specs()
	for spec in out:
		spec["tempo"] = spec.get("tempo", TEMPO)
	return out


static func _specs() -> Array[Dictionary]:
	return [
		{
			"id": "skill1_01_kropla", "notes": "Kropla: a short stab down at the opponent's feet; ice runs out from the point and stands up.",
			"keys": [
				[0, {}], [4, {}],
				[22, {"x": -6, "h": 28, "lean": -8, "bow": 1, "r": [-6, 6], "a": -16, "g": 14, "b": [-14, 0]}, "out"],
				[34, {"x": -7, "h": 28, "lean": -10, "r": [-7, 7], "a": -18}],
				[37, {"x": 11, "h": 20, "lean": 30, "bow": -3, "f": [27, 0], "b": [-11, 0], "r": [13, -3], "a": -33}, "snap"],
				[40, {"x": 13, "h": 19, "lean": 33, "r": [15, -5], "a": -33, "ring": 1.5}, "out"],
				[60, {"x": 13, "h": 19, "lean": 30}],
				[74, {"x": 5, "h": 27, "lean": 8, "r": [-3, -10], "a": 6, "f": [12, 0], "b": [-11, 0]}],
				[90, G],
			],
			"dig": true,
			"effects": [
				{"k": "ice_shards", "f": 37, "to": [74, 0], "size": 0.6, "reach": 0.35, "seed": 4},
				{"k": "ice_spikes", "f": 38, "to": [82, 0], "size": 0.75, "reach": 0.55, "s": {"rhythm": 0, "steps": 6}},
			],
			"markers": {"in": 4, "impact": 37, "out": 74, "return": 74},
		},
		{
			"id": "skill1_02_kregi", "notes": "Kręgi: the shaft goes upright, one breath, the butt strikes the ground and rings of frost run out.",
			"keys": [
				[0, {}], [5, {}],
				[22, {"x": -1, "h": 32, "lean": -3, "bow": 1, "R": [8, 34], "a": 92, "g": 16, "f": [6, 0], "b": [-7, 0]}, "out"],
				[34, {"x": -1, "h": 32.4, "lean": -5, "R": [8, 44], "a": 90, "head": -4}, "out"],
				[46, {"R": [8, 45]}],
				[49, {"x": 1, "h": 22, "lean": 12, "bow": -3, "head": 6, "R": [11, 17], "a": 90, "f": [11, 0], "b": [-11, 0]}, "snap"],
				[53, {"h": 20, "lean": 14, "ring": 1.5}, "out"],
				[82, {"h": 21, "lean": 9, "head": 2}],
				[98, {"x": 0, "h": 29, "lean": 3, "R": [6, 28], "a": 70, "bow": -1, "head": 0}],
				[114, G],
			],
			"effects": [{"k": "ice_nova", "f": 49, "spot": [11, 0], "size": 0.8}],
			"markers": {"in": 5, "impact": 49, "out": 98, "return": 98},
		},
		{
			"id": "skill1_03_odplyw", "notes": "Odpływ: he gives ground, then the point comes up from below on straightening legs.",
			"keys": [
				[0, {}], [4, {}],
				[18, {"x": -14, "h": 24, "lean": 8, "f": [0, 0], "b": [-27, 0], "r": [-9, -13], "a": -8}, "out"],
				[36, {"x": -17, "h": 20, "lean": 20, "bow": -2, "r": [-10, -13], "a": -10, "head": -8}, "out"],
				[44, {"x": -17, "h": 19}],
				[47, {"x": 2, "h": 30, "lean": 2, "f": [14, 0], "r": [8, 0], "a": 36, "g": 10, "head": -8}, "snap"],
				[50, {"x": 6, "h": 32, "lean": -5, "bow": 2, "r": [10, 9], "a": 58, "ring": 3.0, "b": [-15, 0]}, "out"],
				[62, {"x": 6, "h": 32, "r": [9, 10], "a": 62}],
				[78, {"x": 2, "h": 30, "lean": 2, "bow": 0, "r": [2, -6], "a": 135, "g": 4, "f": [10, 0], "b": [-10, 0]}],
				[90, {"x": 0, "h": 31, "lean": 0, "r": [4, 5], "a": 200, "g": 2}, "in"],
				[101, {"r": [6, 7], "a": 290, "g": 6}, "lin"],
				[116, {"x": 0, "h": 30, "lean": 6, "bow": -1, "f": [9, 0], "b": [-9, 0], "r": [-5, -11], "a": 370, "g": 14}, "out"],
			],
			"effects": [{"k": "ice_spikes", "f": 46, "to": [40, 0], "size": 0.8, "reach": 0.7, "s": {"rhythm": 0}}],
			"markers": {"in": 4, "impact": 47, "out": 78, "return": 90},
		},
		{
			"id": "skill1_04_tafla", "notes": "Tafla: three low spins, the spear flat over the ground; every pass throws a bigger wave of ice.",
			"tempo": 1.0,
			"keys": [
				[0, {}], [2, {}],
				[13, {"x": -4, "h": 18, "lean": 12, "bow": -2, "f": [12, 0], "b": [-18, 0], "r": [-12, -14], "a": 177, "g": -10, "yaw": -40}, "out"],
				[17, {"x": -4, "h": 17, "lean": 10, "yaw": -50}],
				[24, {"x": 0, "lean": 20, "r": [-10, -20], "a": 178, "yaw": 180, "g": -6}, "in"],
				[33, {"x": 5, "h": 17, "yaw": 540, "f": [17, 0], "b": [-13, 0]}, "lin"],
				[41, {"x": 11, "h": 16, "lean": 23, "yaw": 900, "f": [24, 0], "b": [-9, 0]}, "lin"],
				[47, {"x": 13, "h": 16, "yaw": 930, "ring": 2.0}, "out"],
				[56, {"yaw": 938}],
				[68, {"x": 9, "h": 27, "lean": 8, "yaw": 1040, "r": [-3, -9], "a": 80, "f": [19, 0], "b": [-3, 0]}],
				[78, {"x": 9, "h": 30, "lean": 6, "bow": -1, "f": [18, 0], "b": [0, 0], "yaw": 1080, "r": [-5, -11], "a": 10, "g": 14}],
			],
			"effects": [
				{"k": "ice_shards", "f": 23, "to": [34, 0], "size": 0.6, "reach": 0.5},
				{"k": "ice_wave", "f": 32, "to": [40, 0], "size": 0.6, "reach": 0.8, "seed": 2},
				{"k": "ice_wave", "f": 40, "to": [52, 0], "size": 1.1, "reach": 0.8, "seed": 5},
			],
			"markers": {"in": 2, "impact": [24, 33, 41], "out": 62, "return": 62},
		},
		{
			"id": "skill1_05_pekniecie", "notes": "Pęknięcie: the point rests on the target; a turn of the hips finishes it. He looks away before the ice breaks.",
			"keys": [
				[0, {}], [4, {}],
				[22, {"x": 6, "h": 27, "lean": 10, "f": [18, 0], "r": [-6, -8], "a": 2}, "out"],
				[48, {"x": 5, "h": 26, "lean": 6, "r": [-8, -8], "a": 1}],
				[50, {"x": 11, "h": 23, "lean": 24, "bow": -3, "r": [13, -5], "a": 1}, "snap"],
				[54, {"x": 12, "h": 23, "r": [14, -5], "ring": 1.2}, "out"],
				[72, {"x": 12, "h": 23, "lean": 22}],
				[88, {"x": 5, "h": 30, "lean": 2, "bow": 0, "r": [2, -10], "a": 60, "g": 10, "f": [13, 0], "b": [-5, 0]}],
				[102, {"x": 4, "h": 32, "lean": -2, "r": [7, -9], "a": 90, "g": 15, "yaw": 150, "head": -4}],
				[134, {"h": 32, "lean": -1, "yaw": 170}],
				[164, {"x": 0, "h": 30, "lean": 6, "bow": -1, "head": 0, "yaw": 360, "f": [9, 0], "b": [-9, 0], "r": [-5, -11], "a": 10, "g": 14}],
			],
			"effects": [{"k": "ice_burst", "f": 51, "spot": [96, 0], "size": 0.45, "s": {"hold_ticks": 20}}],
			"markers": {"in": 4, "impact": 51, "out": 88, "return": 102},
		},
		{
			"id": "skill1_06_studnia", "notes": "Studnia: both hands high, the spear is driven straight down and a crown of ice opens round him.",
			"keys": [
				[0, {}], [4, {}],
				[20, {"x": -2, "h": 29, "lean": -4, "bow": 1, "r": [4, 6], "a": -60, "g": -10}, "out"],
				[34, {"x": -2, "h": 32.3, "lean": -10, "bow": 3, "head": -6, "r": [5, 20], "a": -84, "g": -12, "f": [7, 0], "b": [-8, 0]}, "out"],
				[48, {"h": 32.5, "r": [5, 21], "a": -86}],
				[51, {"x": 2, "h": 22, "lean": 20, "bow": -4, "head": 8, "R": [15, 43], "a": -90, "f": [14, 0], "b": [-13, 0]}, "snap"],
				[54, {"h": 19, "lean": 26, "R": [15, 41], "ring": 1.0}, "out"],
				[88, {"h": 20, "lean": 20, "R": [15, 41]}],
				[100, {"x": 1, "h": 28, "lean": 2, "bow": 0, "head": 0, "r": [9, 8], "a": -84, "f": [11, 0], "b": [-11, 0]}],
				[118, {"x": 0, "h": 30, "lean": 6, "bow": -1, "f": [9, 0], "b": [-9, 0], "r": [-5, -11], "a": 10, "g": 14}],
			],
			"dig": true,
			"effects": [{"k": "ice_crown", "f": 52, "spot": [16, 0], "size": 0.65}],
			"markers": {"in": 4, "impact": 52, "out": 100, "return": 100},
		},
		{
			"id": "skill1_07_lustro", "notes": "Ciche lustro: he meets the blow with the shaft, turns it and answers with the butt; the ice stands up like a mirror.",
			"keys": [
				[0, {}], [3, {}],
				[9, {"x": -3, "h": 26, "lean": 0, "bow": 1, "r": [10, -13], "a": 82, "g": 20, "f": [10, 0], "b": [-13, 0]}, "out"],
				[24, {"x": -5, "h": 25, "lean": -4, "r": [9, -13], "a": 84}],
				[34, {"x": -7, "h": 24, "lean": -7, "r": [6, -6], "a": 118, "g": 14}, "out"],
				[42, {"x": -7, "h": 24, "a": 122}],
				[45, {"x": 9, "h": 24, "lean": 20, "bow": -2, "f": [24, 0], "r": [18, -9], "a": 190, "g": 14}, "snap"],
				[48, {"x": 10, "h": 24, "lean": 22, "r": [19, -8], "a": 196, "ring": 3.0}, "out"],
				[64, {"x": 10, "h": 24, "lean": 19, "a": 192}],
				[76, {"x": 6, "h": 30, "lean": 2, "r": [8, 5], "a": 262, "g": 6, "f": [13, 0], "b": [-11, 0]}, "in"],
				[90, {"x": 1, "h": 30, "lean": 6, "r": [-3, -10], "a": 364, "g": 14}, "out"],
				[102, {"x": 0, "h": 30, "bow": -1, "f": [9, 0], "b": [-9, 0], "r": [-5, -11], "a": 370}],
			],
			"effects": [{"k": "ice_wall", "f": 45, "to": [74, 0], "size": 0.6}],
			"markers": {"in": 3, "impact": 46, "out": 78, "return": 78},
		},
		{
			"id": "skill1_08_iskra", "notes": "Iskra: stillness, current on the shaft, then a thrust so fast that only its end is seen.",
			"keys": [
				[0, {}], [5, {}],
				[24, {"x": -8, "h": 22, "lean": 14, "bow": -2, "f": [8, 0], "b": [-22, 0], "r": [-14, -12], "a": 0}, "out"],
				[62, {"x": -9, "h": 21, "lean": 16, "r": [-15, -12], "a": 0}],
				[64, {"x": 26, "h": 22, "lean": 30, "bow": -3, "f": [42, 0], "b": [2, 0], "r": [16, -3], "a": 0, "l": [-15, -10]}, "snap"],
				[67, {"x": 28, "h": 21, "lean": 32, "r": [19, -3], "ring": 1.5}, "out"],
				[92, {"x": 28, "h": 21, "lean": 30, "r": [19, -4], "l": [-14, -11]}],
				[106, {"x": 22, "h": 29, "lean": 8, "bow": -1, "f": [31, 0], "b": [13, 0], "r": [2, -10], "a": 24, "grip": true}],
				[122, {"h": 30, "lean": 6, "r": [-5, -11], "a": 10}],
			],
			"effects": [
				{"k": "bolt_weapon", "f": 20, "len": 76},
				{"k": "bolt_dash", "f": 62, "at": 2, "len": 8},
				{"k": "bolt_beam", "f": 64, "angle": 0, "len": 9},
				{"k": "bolt_fist", "f": 65, "size": 2.0},
				{"k": "bolt_ground", "f": 68, "spot": [100, 0], "len": 30, "size": 1.3},
			],
			"markers": {"in": 5, "impact": 65, "out": 106, "return": 106},
		},
		{
			"id": "skill1_09_uziemienie", "notes": "Uziemienie: the butt is planted behind him, the point falls forward and the current runs into the ground.",
			"keys": [
				[0, {}], [4, {}],
				[20, {"x": -5, "h": 28, "lean": -6, "bow": 1, "R": [-9, 20], "a": 100, "g": 20, "b": [-14, 0]}, "out"],
				[40, {"x": -6, "h": 27, "lean": -9, "R": [-10, 19], "a": 104, "head": -6}],
				[46, {"x": -2, "h": 28, "lean": 4, "r": [-4, -2], "a": 86, "g": 16}, "in"],
				[49, {"x": 8, "h": 17, "lean": 28, "bow": -4, "head": 4, "f": [22, 0], "b": [-16, 0], "R": [16, 15], "a": -13, "g": 12}, "snap"],
				[52, {"x": 9, "h": 15, "lean": 32, "R": [17, 13], "a": -12, "ring": 2.0}, "out"],
				[84, {"x": 9, "h": 15, "lean": 28}],
				[100, {"x": 3, "h": 27, "lean": 8, "bow": -1, "head": 0, "f": [12, 0], "b": [-11, 0], "r": [-2, -11], "a": 6, "g": 14}],
				[114, G],
			],
			"effects": [
				{"k": "bolt_quick", "f": 48, "spot": [40, 0], "size": 1.1},
				{"k": "bolt_ground", "f": 50, "spot": [66, 0], "len": 34, "size": 1.3},
				{"k": "bolt_weapon", "f": 42, "len": 46},
			],
			"markers": {"in": 4, "impact": 49, "out": 100, "return": 100},
		},
		{
			"id": "skill1_10_rozgalezienie", "notes": "Rozgałęzienie: the left hand guides, the right lets the shaft run out to its end; the point opens into branches.",
			"keys": [
				[0, {}], [4, {}],
				[22, {"x": -8, "h": 24, "lean": -8, "bow": 1, "b": [-20, 0], "r": [-15, -4], "a": -4, "g": 22}, "out"],
				[42, {"x": -9, "h": 23, "lean": -10, "r": [-16, -4], "a": -4}],
				[45, {"x": 10, "h": 24, "lean": 22, "bow": -2, "f": [25, 0], "b": [-13, 0], "r": [13, 0], "a": 8, "g": 8}, "snap"],
				[48, {"x": 13, "h": 23, "lean": 26, "r": [15, 2], "a": 9, "g": 7, "ring": 2.5}, "out"],
				[72, {"x": 13, "h": 23, "lean": 24, "r": [15, 1]}],
				[82, {"x": 7, "h": 27, "lean": 10, "r": [4, -7], "a": 20, "g": 12, "f": [14, 0], "b": [-12, 0]}, "in"],
				[98, G],
			],
			"effects": [
				{"k": "bolt_weapon", "f": 24, "len": 48},
				{"k": "bolt_beam", "f": 45, "angle": 8, "len": 14},
				{"k": "bolt_fork", "f": 46, "angle": 8, "len": 24, "size": 1.3, "reach": 1.6, "seed": 3},
			],
			"markers": {"in": 4, "impact": 46, "out": 82, "return": 82},
		},
	]
