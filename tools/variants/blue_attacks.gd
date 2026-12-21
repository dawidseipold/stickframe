extends RefCounted
## Blue's basic attacks (#231): twenty slots, five ways each, no effects (storyboards approved by
## Dawid 2026-12-22). Light ones hit within 7 ticks, heavy ones wind up and carry their weight
## through. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_side(out)
	_diagonal(out)
	_up(out)
	_overhead(out)
	_running(out)
	_air_side(out)
	_air_up(out)
	_air_down(out)
	_air_diagonal(out)
	return out


## Wind-up, strike, a short shake, home.
static func _light(id: String, notes: String, wind: Dictionary, hit: Dictionary, then: Array = [], more: Dictionary = {}) -> Dictionary:
	var phases: Array = [[5, wind, "out"], [2, hit, "hit"], [3, {"ring": 1.5}, "out"]]
	phases.append_array(then)
	phases.append([4, {}])
	return Kit.seq(id, notes, phases, Kit.mix({"back": 10}, more))


## A long wind-up with a breath of hold, a strike of three drawings, follow-through, a slow way home.
static func _heavy(id: String, notes: String, wind: Dictionary, hit: Dictionary, before: Array = [], more: Dictionary = {}, past: Dictionary = {}) -> Dictionary:
	var phases: Array = [[13, wind, "out"], [4, {}]]
	phases.append_array(before)
	phases.append_array([[3, hit, "hit"], [5, Kit.mix(past, {"ring": 2.5}), "out"], [11, {}]])
	return Kit.seq(id, notes, phases, Kit.mix({"back": 16}, more))


static func _side(out: Array[Dictionary]) -> void:
	var load: Dictionary = {"x": -3, "h": 27, "lean": 0, "r": [-13, -9], "a": 2, "b": [-12, 0]}
	out.append_array([
		_light("attack_side_light_1_sztych", "Short thrust from the guard, both hands.", load,
			{"x": 6, "h": 27, "lean": 17, "bow": -2, "r": [12, -6], "a": 0, "f": [18, 0], "b": [-10, 0]}),
		_light("attack_side_light_2_jedna_reka", "One hand lets the shaft run out; the other opens behind.", load,
			{"x": 6, "h": 27, "lean": 20, "bow": -2, "r": [20, -3], "a": 0, "l": [-13, -8], "f": [18, 0], "b": [-10, 0]}),
		_light("attack_side_light_3_kolec", "The butt comes round from below and jabs forward.", {"x": -2, "h": 28, "lean": -4, "r": [2, -4], "a": 100, "g": 11},
			{"x": 7, "h": 27, "lean": 14, "bow": -2, "r": [16, -6], "a": 172, "f": [18, 0], "b": [-10, 0]}),
		_light("attack_side_light_4_dwa_dzgniecia", "Two quick stabs, the second further.", load,
			{"x": 3, "h": 28, "lean": 12, "r": [8, -6], "a": 4, "f": [14, 0]},
			[[3, {"r": [-8, -8], "lean": 4}], [2, {"x": 9, "h": 26, "lean": 20, "bow": -2, "r": [14, -5], "a": -3, "f": [23, 0]}, "hit"], [3, {"ring": 1.5}, "out"]]),
		_light("attack_side_light_5_drzewce", "A slap with the length of the shaft from the back shoulder.", {"x": -2, "h": 28, "lean": -8, "bow": 1, "r": [-6, 6], "a": 120, "g": 11},
			{"x": 5, "h": 27, "lean": 14, "bow": -2, "r": [12, -4], "a": -4, "f": [17, 0], "b": [-10, 0]}),
		_heavy("attack_side_heavy_1_wypad", "A long lunge: weight far back, then all of it behind the point.", Kit.load_up(-8, 2, {"h": 23, "b": [-21, 0], "f": [6, 0], "r": [-15, -7]}),
			Kit.stab(16, 0, {"f": [34, 0], "b": [-8, 0], "r": [17, -4], "lean": 29}), [], {}, {"x": 18}),
		_heavy("attack_side_heavy_2_zamiecenie", "A wide sweep from behind, level, the hips lead.", {"x": -6, "h": 25, "lean": -8, "bow": 1, "r": [-12, -3], "a": 172, "g": -10, "yaw": -35, "b": [-18, 0]},
			{"x": 8, "h": 22, "lean": 20, "bow": -2, "yaw": 180, "r": [-13, -5], "a": 180, "f": [24, 0], "b": [-10, 0]}, [], {}, {"yaw": 340, "x": 10}),
		_heavy("attack_side_heavy_3_obrot", "A full turn on the front foot that ends in the thrust.", {"x": -3, "h": 25, "lean": 4, "r": [-8, -8], "a": 4, "yaw": -30, "b": [-14, 0]},
			Kit.stab(18, 0, {"f": [35, 0], "b": [-5, 0], "r": [16, -4], "yaw": 360}), [[9, {"x": 8, "h": 27, "lean": 6, "yaw": 220, "f": [14, 0], "b": [0, 0]}, "in"]], {}, {"x": 20}),
		_heavy("attack_side_heavy_4_rozbieg", "Two steps of run-up, then the lunge.", Kit.load_up(-6, 2, {"b": [-18, 0], "f": [6, 0]}),
			Kit.stab(42, 0, {"f": [60, 0], "b": [18, 0], "r": [17, -4], "lean": 29}),
			[[7, {"x": 6, "h": 28, "lean": 14, "b": [18, 0], "r": [-12, -8]}], [6, {"x": 22, "h": 26, "lean": 16, "f": [36, 0]}, "in"]], {"end_x": 38}, {"x": 45}),
		_heavy("attack_side_heavy_5_puszczenie", "The front hand lets go and the shaft runs out to its end.", Kit.load_up(-8, -2, {"h": 23, "b": [-21, 0], "r": [-16, -5], "g": 20}),
			Kit.stab(14, 0, {"f": [32, 0], "b": [-9, 0], "r": [20, -2], "l": [-15, -7], "lean": 32}), [], {}, {"x": 17, "r": [21, -2]}),
	])


static func _diagonal(out: Array[Dictionary]) -> void:
	out.append_array([
		_light("attack_diag_light_1_sztych", "Thrust up at forty-five degrees.", {"x": -2, "h": 25, "lean": -2, "r": [-10, -12], "a": 38, "b": [-12, 0]},
			{"x": 4, "h": 30, "lean": 8, "r": [12, 6], "a": 45, "f": [15, 0], "b": [-9, 0]}),
		_light("attack_diag_light_2_kolec", "The butt flicks up past the front hand.", {"h": 26, "lean": 8, "r": [4, -10], "a": 130, "g": 11},
			{"x": 4, "h": 30, "lean": 2, "r": [13, 6], "a": 222, "f": [14, 0]}),
		_light("attack_diag_light_3_polkrok", "A half step in, the point leads up.", {"x": -4, "h": 26, "lean": 4, "r": [-9, -11], "a": 24, "f": [2, 0], "b": [-13, 0]},
			{"x": 9, "h": 29, "lean": 12, "r": [14, 4], "a": 40, "f": [21, 0], "b": [-7, 0]}),
		_light("attack_diag_light_4_od_ziemi", "The point starts at the ground and rips up.", {"x": -2, "h": 24, "lean": 14, "r": [2, -9], "a": -24, "b": [-12, 0]},
			{"x": 5, "h": 30, "lean": 2, "bow": 1, "r": [12, 5], "a": 58, "f": [16, 0]}),
		_light("attack_diag_light_5_ciecie", "A fast cut from the wrists, down and up again.", {"h": 27, "lean": 4, "r": [2, -6], "a": -8},
			{"x": 3, "h": 29, "lean": 4, "r": [10, 2], "a": 66, "f": [14, 0]}, [[4, {"a": 30, "r": [9, 1]}, "out"]]),
		_heavy("attack_diag_heavy_1_wyprost", "Deep crouch, then the legs straighten the whole line up to the point.", {"x": -4, "h": 18, "lean": 12, "bow": -2, "r": [-10, -11], "a": 30, "b": [-16, 0]},
			{"x": 6, "h": 32, "lean": 12, "bow": 1, "r": [15, 10], "a": 46, "f": [16, 0], "b": [-6, 0]}, [], {}, {"h": 32.4, "r": [16, 12]}),
		_heavy("attack_diag_heavy_2_zamach", "The whole shaft swings up from behind the hip.", {"x": -4, "h": 23, "lean": 18, "bow": -3, "r": [2, -6], "a": -22, "g": 10, "b": [-16, 0]},
			{"x": 6, "h": 31, "lean": -6, "bow": 2, "r": [12, 10], "a": 62, "f": [17, 0], "b": [-8, 0]}, [], {}, {"a": 84, "lean": -9}),
		_heavy("attack_diag_heavy_3_obrot", "A turn, and the thrust climbs out of it.", {"x": -3, "h": 25, "lean": 4, "r": [-8, -8], "a": 10, "yaw": -30, "b": [-14, 0]},
			{"x": 13, "h": 30, "lean": 14, "r": [15, 7], "a": 44, "yaw": 360, "f": [26, 0], "b": [-2, 0]}, [[9, {"x": 6, "h": 23, "lean": 8, "yaw": 210, "f": [14, 0], "b": [-2, 0]}, "in"]]),
		_heavy("attack_diag_heavy_4_przyklek", "From one knee; only the upper body and arms rise into it.", {"x": 0, "h": 17, "lean": 10, "bow": -2, "r": [-9, -8], "a": 22, "f": [14, 0], "b": [-17, 3]},
			{"x": 5, "h": 21, "lean": 10, "bow": 1, "r": [16, 11], "a": 48, "f": [16, 0], "b": [-16, 2]}),
		_heavy("attack_diag_heavy_5_za_koniec", "Both hands at the butt end, the longest arc he has.", {"x": -5, "h": 25, "lean": 12, "bow": -2, "r": [-4, 0], "a": -6, "g": 7, "b": [-16, 0]},
			{"x": 6, "h": 30, "lean": -4, "bow": 2, "r": [17, 6], "a": 50, "f": [19, 0], "b": [-8, 0]}, [], {}, {"a": 72, "r": [15, 10]}),
	])


static func _up(out: Array[Dictionary]) -> void:
	out.append_array([
		_light("attack_up_light_1_sztych", "Straight up, close to the body.", {"h": 26, "lean": -2, "r": [6, -8], "a": 84, "g": 12},
			{"h": 32, "lean": -4, "head": -5, "r": [6, 18], "a": 89, "f": [7, 0], "b": [-7, 0]}),
		_light("attack_up_light_2_drzewce", "The shaft is pushed level over the head.", {"h": 26, "lean": 2, "r": [6, -4], "a": 172, "g": -13},
			{"h": 32, "lean": -3, "head": -5, "r": [-4, 20], "a": 178, "f": [7, 0], "b": [-7, 0]}),
		_light("attack_up_light_3_kolec", "The spear flips and the butt goes up.", {"h": 27, "lean": 4, "r": [8, -3], "a": 170, "g": 10},
			{"h": 32, "lean": -4, "head": -4, "r": [7, 20], "a": 255, "f": [7, 0], "b": [-7, 0]}, [[4, {"a": 215, "r": [8, 12]}]]),
		_light("attack_up_light_4_z_palcow", "Up on the toes; the last inch comes from the ankles.", {"h": 24, "lean": 4, "r": [5, -6], "a": 80, "g": 11},
			{"h": 32.6, "lean": -6, "bow": 2, "head": -8, "r": [5, 21], "a": 90, "f": [5, 2], "b": [-5, 2]}),
		_light("attack_up_light_5_podwojny", "Two short stabs up.", {"h": 27, "lean": 0, "r": [6, -6], "a": 80, "g": 12},
			{"h": 31, "lean": -3, "r": [6, 12], "a": 86, "head": -4}, [[3, {"h": 28, "r": [6, 0]}], [2, {"h": 32, "lean": -5, "r": [6, 20], "a": 92, "head": -6}, "hit"], [3, {"ring": 1.5}, "out"]]),
		_heavy("attack_up_heavy_1_wybicie", "He leaves the ground with it for a moment.", {"h": 18, "lean": 14, "bow": -3, "r": [6, -7], "a": 74, "g": 12, "b": [-12, 0]},
			{"h": 44, "lean": -6, "bow": 2, "head": -7, "r": [6, 21], "a": 90, "fa": [5, 32], "ba": [-6, 31]},
			[[2, {"h": 32, "r": [6, 2], "a": 86, "f": [6, 1], "b": [-7, 2]}, "in"]], {}, {"h": 47}),
		_heavy("attack_up_heavy_2_wielkie_kolo", "One big circle that passes overhead.", {"x": -3, "h": 26, "lean": 12, "bow": -2, "r": [8, 4], "a": -14, "g": 9, "b": [-13, 0]},
			{"x": 2, "h": 32, "lean": -8, "bow": 2, "head": -6, "r": [6, 19], "a": 96}, [], {}, {"a": 158, "r": [-2, 17], "lean": -12}),
		Kit.seq("attack_up_heavy_3_podrzut", "The spear leaves his hands, turns once and is caught on the way up.", [
			[9, {"h": 24, "lean": 4, "r": [8, -4], "a": 60, "g": 10}, "out"], [3, {"h": 32, "r": [7, 14], "a": 90}, "hit"],
			[9, {"W": [9, 92], "a": 270, "r": [6, 13], "l": [8, 8], "head": -8, "lean": -4}, "out"], [8, {"W": [9, 72], "a": 440}, "in"],
			[3, {"hold": true, "r": [6, 20], "a": 450, "grip": true, "g": 12, "h": 32.4}, "hit"], [5, {"ring": 2.0}, "out"], [9, {}]], {"back": 16}),
		_heavy("attack_up_heavy_4_kleku", "From one knee, a straight push to the sky.", {"h": 17, "lean": 8, "bow": -2, "r": [7, -6], "a": 82, "g": 12, "f": [13, 0], "b": [-17, 3]},
			{"h": 21, "lean": -6, "bow": 2, "head": -7, "r": [6, 21], "a": 90, "b": [-15, 2]}),
		_heavy("attack_up_heavy_5_mlynek", "A windmill in front, and the thrust falls out of it upwards.", {"h": 30, "lean": -4, "r": [6, 14], "a": 120, "g": 7},
			{"h": 32.4, "lean": -6, "bow": 2, "head": -6, "r": [6, 21], "a": 810, "g": 12}, [[7, {"a": 420}, "in"], [6, {"a": 720, "h": 26, "r": [6, 12]}, "lin"]]),
	])


static func _overhead(out: Array[Dictionary]) -> void:
	var high: Dictionary = {"x": -2, "h": 30, "lean": -6, "bow": 2, "r": [2, 14], "a": 110, "g": 12}
	var down: Dictionary = {"x": 5, "h": 25, "lean": 20, "bow": -3, "r": [13, -7], "a": -18, "f": [19, 0], "b": [-10, 0]}
	out.append_array([
		_light("attack_down_light_1_grot", "The point drops, the weight of the head does the work.", Kit.mix(high, {"r": [3, 8], "a": 70}), down),
		_light("attack_down_light_2_drzewce", "The shaft comes down flat across the target.", Kit.mix(high, {"a": 95}), Kit.mix(down, {"a": -4, "r": [14, -10]})),
		_light("attack_down_light_3_z_krokiem", "A step in with the blow.", Kit.mix(high, {"x": 0, "f": [6, 0]}), Kit.mix(down, {"x": 12, "f": [28, 0], "b": [-7, 0]})),
		_light("attack_down_light_4_kolec", "The butt end hammers down.", {"x": -1, "h": 31, "lean": -4, "r": [8, 14], "a": 240, "g": 10},
			{"x": 5, "h": 25, "lean": 18, "bow": -3, "r": [15, -4], "a": 148, "f": [18, 0], "b": [-10, 0]}),
		_light("attack_down_light_5_nadgarstki", "Only the wrists: the hands hardly move.", {"h": 29, "lean": 2, "r": [6, 0], "a": 66, "g": 11},
			{"h": 28, "lean": 10, "r": [9, -5], "a": -14}),
		_heavy("attack_down_heavy_1_pelny_luk", "The full arc of the shaft from behind the back.", {"x": -5, "h": 32, "lean": -14, "bow": 3, "head": -5, "r": [-1, 16], "a": 160, "g": 11, "b": [-12, 0]},
			Kit.mix(down, {"x": 10, "h": 21, "lean": 28, "f": [27, 0], "b": [-13, 0], "a": -13, "head": 4}), [], {}, {"h": 20}),
		_heavy("attack_down_heavy_2_z_wyskoku", "A short jump, the blow lands with his feet.", {"h": 21, "lean": 14, "bow": -3, "r": [2, 2], "a": 60},
			Kit.mix(down, {"x": 20, "h": 19, "lean": 28, "f": [36, 0], "b": [-3, 0], "a": -11}),
			[[3, {"x": 3, "h": 32, "lean": 0, "r": [3, 14], "a": 110}, "in", "takeoff"], [8, {"x": 11, "h": 52, "lean": -14, "bow": 3, "r": [0, 16], "a": 150, "fa": [12, 20], "ba": [-10, 26]}, "up"]], {"end_x": 16}, {"h": 17}),
		_heavy("attack_down_heavy_3_zatrzymanie", "He stops at the top a moment too long, then it falls.", {"x": -2, "h": 32.4, "lean": -8, "bow": 2, "head": -4, "r": [3, 18], "a": 98, "g": 12},
			Kit.mix(down, {"x": 8, "h": 20, "lean": 27, "f": [25, 0], "b": [-13, 0], "a": -12}), [[14, {"a": 101}]]),
		_heavy("attack_down_heavy_4_z_obrotu", "A turn lifts the spear, the end of the turn drops it.", {"x": -2, "h": 26, "lean": 4, "r": [-4, 0], "a": 60, "yaw": -30},
			Kit.mix(down, {"x": 14, "h": 21, "yaw": 360, "f": [31, 0], "b": [-9, 0], "a": -13, "lean": 26}), [[9, {"x": 6, "h": 31, "lean": -6, "yaw": 240, "r": [2, 15], "a": 118, "f": [14, 0], "b": [-2, 0]}, "in"]]),
		_heavy("attack_down_heavy_5_wbicie", "The point is driven into the ground, he pulls it out.", {"x": -1, "h": 32, "lean": -5, "bow": 2, "r": [8, 19], "a": -84, "g": -11},
			{"x": 4, "h": 21, "lean": 20, "bow": -3, "r": [12, 9], "a": -82, "f": [17, 0], "b": [-13, 0]}, [], {"dig": true}, {"h": 20}),
	])


static func _running(out: Array[Dictionary]) -> void:
	# The run-up is the end of a stride, so the clip can follow the run loop at once.
	var run: Dictionary = {"h": 29, "lean": 20, "bow": -2, "r": [-10, -8], "a": 8, "f": [14, 0], "b": [-17, 9]}
	var opts: Dictionary = {"start": run, "back": false}
	var close := func(x: float, a: float = 10.0) -> Array: return [14, Kit.guard(x, {"a": a})]
	out.append_array([
		Kit.seq("attack_run_light_1_bez_hamowania", "A thrust in stride; the legs never stop.", [[4, {"x": 12, "h": 27, "r": [-13, -8], "a": 2, "b": [0, 10]}],
			[2, {"x": 24, "h": 28, "lean": 24, "r": [15, -4], "a": 0, "f": [14, 0], "b": [38, 8]}, "hit"], [5, {"x": 40, "h": 27, "b": [42, 0], "f": [18, 12]}],
			[7, {"x": 58, "h": 29, "lean": 20, "r": [-4, -8], "a": 6, "f": [70, 2]}], close.call(62)], opts),
		Kit.seq("attack_run_light_2_ciecie", "A cut across on the run.", [[4, {"x": 12, "h": 28, "lean": 8, "r": [0, 9], "a": 120, "g": 11, "b": [0, 10]}],
			[2, {"x": 24, "h": 27, "lean": 24, "r": [13, -6], "a": -12, "f": [14, 0], "b": [38, 6]}, "hit"], [6, {"x": 42, "b": [44, 0], "f": [20, 12], "a": -16}],
			[7, {"x": 58, "h": 29, "lean": 16, "r": [0, -8], "a": 6, "f": [70, 0]}], close.call(62)], opts),
		Kit.seq("attack_run_light_3_slizg", "He drops into a slide and stabs along the ground.", [[4, {"x": 14, "h": 22, "lean": -4, "r": [-10, -8], "a": 0, "f": [36, 0], "b": [2, 0]}],
			[2, {"x": 28, "h": 18, "lean": -12, "r": [15, -8], "a": 2, "f": [52, 0], "b": [14, 0]}, "hit"], [14, {"x": 64, "f": [88, 0], "b": [50, 0], "ring": 1.5}, "out"],
			close.call(76)], opts),
		Kit.seq("attack_run_light_4_nogi", "The shaft sweeps low at the legs.", [[4, {"x": 12, "h": 25, "lean": 16, "r": [-8, -8], "a": 172, "g": -10, "yaw": -30, "b": [0, 8]}],
			[4, {"x": 28, "h": 19, "lean": 24, "yaw": 180, "r": [-12, -9], "a": 180, "f": [42, 0], "b": [8, 0]}, "hit"], [5, {"x": 38, "yaw": 340, "f": [50, 0], "b": [14, 0]}, "out"], [5, {"yaw": 352}],
			[14, Kit.guard(44, {"yaw": 360})]], opts),
		Kit.seq("attack_run_light_5_mijanka", "He passes the target and the cut trails behind him.", [[4, {"x": 14, "h": 26, "lean": 22, "r": [6, -4], "a": 20, "b": [6, 9]}],
			[3, {"x": 44, "h": 25, "lean": 26, "r": [-10, -4], "a": 172, "g": -12, "f": [58, 0], "b": [22, 0]}, "hit"], [8, {"x": 62, "h": 24, "lean": 16, "r": [-14, -4], "a": 184, "f": [80, 0], "b": [42, 0]}, "out"], [6, {}],
			close.call(68)], opts),
		Kit.seq("attack_run_heavy_1_skok", "A flat leap with the whole line of the body behind the point.", [[6, {"x": 14, "h": 22, "lean": 26, "r": [-13, -8], "a": 0, "f": [22, 0], "b": [2, 4]}],
			[3, {"x": 28, "h": 32, "lean": 40, "ba": [-26, 14], "f": [22, 1]}, "snap", "takeoff"], [4, {"x": 48, "h": 42, "lean": 58, "r": [18, 4], "a": 0, "fa": [8, 20], "ba": [-31, 5]}, "hit"],
			[9, {"x": 82, "h": 24, "lean": 32, "f": [100, 0], "b": [60, 0], "r": [16, -3]}, "down", "land"], [7, {"x": 90, "h": 20, "f": [107, 0], "b": [68, 0], "ring": 2.0}, "out"], [8, {}], close.call(92)], opts),
		Kit.seq("attack_run_heavy_2_tyczka", "The butt is planted, he vaults and kicks with both feet.", [[6, {"x": 14, "h": 26, "lean": 12, "R": [14, 24], "a": 66, "f": [24, 0], "b": [2, 4]}],
			[8, {"x": 34, "h": 58, "lean": -20, "R": [2, 40], "a": 108, "g": 12, "fa": [16, 10], "ba": [10, 14]}, "up", "takeoff"], [3, {"x": 44, "h": 56, "lean": -52, "R": [-14, 50], "a": 128, "fa": [31, 4], "ba": [30, -2]}, "hit"],
			[4, {"ring": 1.5}], [9, {"x": 60, "h": 22, "lean": 14, "bow": -2, "r": [2, 0], "a": 60, "f": [70, 0], "b": [46, 0]}, "down", "land"], [6, {"h": 20}, "out"], close.call(60)], opts),
		Kit.seq("attack_run_heavy_3_obrot", "The run turns into a full spin with the spear out.", [[6, {"x": 16, "h": 25, "lean": 10, "r": [-9, -4], "a": 176, "g": -12, "yaw": -40, "f": [26, 0], "b": [4, 6]}],
			[5, {"x": 32, "h": 23, "yaw": 180, "f": [42, 0], "b": [18, 0], "r": [-12, -6], "a": 180}, "hit"], [8, {"x": 52, "h": 21, "yaw": 540, "lean": 16, "f": [66, 0], "b": [32, 0]}, "hit"],
			[6, {"x": 60, "yaw": 700, "f": [74, 0], "b": [38, 0]}, "out"], [8, {"yaw": 712}], [16, Kit.guard(62, {"yaw": 720})]], opts),
		Kit.seq("attack_run_heavy_4_wypad", "A lunge that keeps sliding.", [[6, {"x": 14, "h": 23, "lean": 10, "r": [-15, -7], "a": 2, "f": [28, 0], "b": [2, 0]}],
			[3, Kit.stab(40, 0, {"f": [59, 0], "b": [16, 0], "r": [18, -3], "lean": 30, "h": 21}), "hit"], [16, {"x": 80, "f": [99, 0], "b": [56, 0], "h": 20, "ring": 2.5}, "out"], [6, {}], close.call(80)], opts),
		Kit.seq("attack_run_heavy_5_cale_cialo", "He throws himself after the point and rolls out of it.", [[5, {"x": 14, "h": 24, "lean": 30, "r": [-10, -6], "a": -4, "f": [22, 0], "b": [2, 4]}],
			[3, {"x": 42, "h": 32, "lean": 74, "r": [20, 6], "a": -4, "fa": [-26, 14], "ba": [-31, 8]}, "hit", "takeoff"], [5, {"x": 62, "h": 26, "ring": 1.5}],
			[9, {"x": 86, "h": 33, "lean": 40, "bow": -8, "head": 24, "flip": 200, "fa": [15, 8], "ba": [11, 11], "r": [9, 0], "a": 180, "g": 10}, "lin", "land"], [8, {"x": 104, "h": 18, "a": 370, "flip": 360, "lean": 26, "f": [116, 0], "b": [98, 0]}, "lin"], close.call(108, 370)], opts),
	])
	for clip: Dictionary in out.slice(out.size() - 10):
		if clip["id"].ends_with("cale_cialo"):
			clip["keys"][-1][1]["flip"] = 360


## Air attacks: the body hangs at one height, legs answer the arms.
static func _air(id: String, notes: String, wind: Dictionary, hit: Dictionary, heavy: bool, before: Array = [], past: Dictionary = {}, then: Array = []) -> Dictionary:
	var phases: Array = [[10 if heavy else 5, wind, "out"]]
	if heavy and before.is_empty():
		phases.append([3, {}])
	phases.append_array(before)
	phases.append_array([[3 if heavy else 2, hit, "hit"], [4, Kit.mix(past, {"ring": 2.0}), "out"]])
	phases.append_array(then)
	phases.append([7 if heavy else 3, {}])
	return Kit.seq(id, notes, phases, {"start": Kit.AIR, "back": 12 if heavy else 9})


static func _air_side(out: Array[Dictionary]) -> void:
	var wind: Dictionary = {"lean": -2, "bow": 1, "r": [-13, -6], "a": 2, "fa": [12, 20], "ba": [2, 27]}
	var hit: Dictionary = {"lean": 24, "bow": -2, "r": [15, -3], "a": 0, "fa": [12, 21], "ba": [-22, 22]}
	out.append_array([
		_air("attack_air_side_light_1_sztych", "A short thrust, the back leg kicks away.", wind, hit, false),
		_air("attack_air_side_light_2_drzewce", "The shaft slaps down across.", {"lean": -4, "r": [-2, 10], "a": 112, "g": 11}, Kit.mix(hit, {"r": [13, -5], "a": -10}), false),
		_air("attack_air_side_light_3_kolec", "The butt jabs forward.", {"lean": -2, "r": [4, 0], "a": 100, "g": 11}, Kit.mix(hit, {"r": [17, -3], "a": 176}), false),
		_air("attack_air_side_light_4_jedna_reka", "One hand, the other opens for balance.", wind, Kit.mix(hit, {"r": [21, -2], "l": [-14, 0], "lean": 28}), false),
		_air("attack_air_side_light_5_dwa_dzgniecia", "Two stabs on one breath.", wind, Kit.mix(hit, {"r": [10, -4], "lean": 16}), false, [], {},
			[[3, {"r": [-6, -6], "lean": 8}], [2, Kit.mix(hit, {"r": [16, -2], "a": -4}), "hit"], [3, {"ring": 1.5}, "out"]]),
		_air("attack_air_side_heavy_1_linia", "Body, legs and spear in one line.", {"lean": -8, "bow": 2, "r": [-15, -4], "a": 2, "fa": [15, 14], "ba": [8, 18]},
			{"lean": 72, "bow": -1, "r": [20, 6], "a": 0, "fa": [-27, 13], "ba": [-31, 8]}, true),
		_air("attack_air_side_heavy_2_obrot", "A turn about the vertical with the spear level.", {"lean": 4, "r": [-10, -3], "a": 176, "g": -12, "yaw": -40, "fa": [8, 20], "ba": [-4, 24]},
			{"lean": 10, "yaw": 540, "r": [-14, -4], "a": 180, "fa": [14, 24], "ba": [-18, 22]}, true, [[6, {"yaw": 160}, "in"]], {"yaw": 700}),
		_air("attack_air_side_heavy_3_oburacz", "A two-handed swing from behind the back.", {"lean": -16, "bow": 3, "r": [-3, 15], "a": 165, "g": 10, "fa": [10, 24], "ba": [-12, 22]},
			{"lean": 28, "bow": -4, "r": [15, -4], "a": -12, "fa": [17, 14], "ba": [-10, 26]}, true, [], {"a": -20}),
		_air("attack_air_side_heavy_4_zawis", "He gathers everything in, hangs, then lets the thrust out.", {"lean": 14, "bow": -4, "r": [-10, -4], "a": 0, "fa": [12, 9], "ba": [6, 11]},
			{"lean": 34, "bow": -1, "r": [18, 0], "a": 0, "fa": [16, 22], "ba": [-27, 16]}, true, [[9, {"h": 85}]]),
		_air("attack_air_side_heavy_5_szeroki_luk", "A wide cut that rises from below and passes over.", {"lean": 20, "bow": -3, "r": [6, -8], "a": -40, "g": 9, "fa": [14, 15], "ba": [-4, 22]},
			{"lean": 0, "bow": 1, "r": [17, 4], "a": 30, "fa": [10, 26], "ba": [-14, 26]}, true, [], {"a": 140, "r": [0, 15], "lean": -12}),
	])


static func _air_up(out: Array[Dictionary]) -> void:
	var wind: Dictionary = {"lean": 6, "r": [6, -8], "a": 82, "g": 12, "fa": [12, 14], "ba": [4, 18]}
	var hit: Dictionary = {"lean": -4, "bow": 1, "head": -6, "r": [6, 19], "a": 90, "fa": [5, 31], "ba": [-7, 29]}
	out.append_array([
		_air("attack_air_up_light_1_sztych", "Straight up as the legs stretch down.", wind, hit, false),
		_air("attack_air_up_light_2_kolo", "The shaft draws half a circle overhead.", {"lean": 6, "r": [8, 6], "a": 20, "g": 8}, Kit.mix(hit, {"r": [4, 18], "a": 130}), false),
		_air("attack_air_up_light_3_kolec", "The butt goes up.", {"lean": 4, "r": [8, 0], "a": 170, "g": 10}, Kit.mix(hit, {"r": [7, 20], "a": 262}), false, [], {}, [[4, {"a": 200, "r": [8, 10]}]]),
		_air("attack_air_up_light_4_kolano", "The knee rises with the thrust.", wind, Kit.mix(hit, {"fa": [16, 8], "ba": [-6, 32]}), false),
		_air("attack_air_up_light_5_skos", "A fast slanted cut upwards.", {"lean": 12, "r": [8, -4], "a": 10, "g": 11}, Kit.mix(hit, {"r": [10, 14], "a": 78}), false),
		_air("attack_air_up_heavy_1_wyprost", "Tucked in, then stretched from toes to point.", {"lean": 24, "bow": -5, "r": [8, -8], "a": 70, "g": 12, "fa": [12, 8], "ba": [7, 10]},
			{"lean": -2, "bow": 0, "head": -7, "r": [4, 22], "a": 90, "fa": [2, 33], "ba": [-3, 33]}, true),
		_air("attack_air_up_heavy_2_salto", "A backflip; the cut passes over the top.", {"lean": 10, "r": [8, 2], "a": 40, "g": 10, "fa": [12, 12], "ba": [6, 14]},
			{"flip": -250, "lean": 14, "r": [12, 10], "a": 90, "fa": [18, 16], "ba": [12, 20]}, true, [[7, {"flip": -100, "bow": -4, "fa": [13, 9], "ba": [9, 11]}, "in"]], {"flip": -340}, [[4, {"flip": -360}]]),
		_air("attack_air_up_heavy_3_mlynek", "A windmill over the head.", {"lean": 0, "r": [4, 17], "a": 60, "g": 6, "fa": [12, 16], "ba": [2, 22]},
			Kit.mix(hit, {"a": 810, "r": [5, 21]}), true, [[6, {"a": 400}, "in"], [5, {"a": 680}, "lin"]]),
		_air("attack_air_up_heavy_4_za_koniec", "Both hands at the end of the shaft, the longest reach up.", {"lean": 16, "bow": -3, "r": [4, -2], "a": 24, "g": 7, "fa": [14, 14], "ba": [0, 20]},
			Kit.mix(hit, {"lean": -10, "r": [9, 20], "a": 86}), true, [], {"a": 112}),
		_air("attack_air_up_heavy_5_zawis", "He hangs with the point up, then stabs.", {"lean": -4, "head": -8, "r": [6, 0], "a": 88, "g": 12, "fa": [12, 12], "ba": [4, 15]}, hit, true, [[10, {"h": 85.5}]]),
	])


static func _air_down(out: Array[Dictionary]) -> void:
	var wind: Dictionary = {"lean": -2, "bow": 1, "r": [7, 14], "a": -80, "g": -11, "fa": [12, 12], "ba": [-4, 16]}
	var hit: Dictionary = {"lean": 16, "bow": -3, "head": 6, "r": [11, 0], "a": -88, "fa": [6, 17], "ba": [-14, 19]}
	out.append_array([
		_air("attack_air_down_light_1_grot", "A stab straight down.", wind, hit, false),
		_air("attack_air_down_light_2_kolec", "The butt is driven down.", {"lean": -2, "r": [8, 15], "a": 84, "g": 11, "fa": [12, 12], "ba": [-4, 16]}, Kit.mix(hit, {"a": 90, "r": [12, -8]}), false),
		_air("attack_air_down_light_3_pod_stopami", "A cut that passes under his feet.", {"lean": 0, "r": [10, 2], "a": 20, "g": 9, "fa": [12, 11], "ba": [2, 13]}, Kit.mix(hit, {"r": [12, -10], "a": -70, "fa": [11, 8], "ba": [0, 9]}), false, [], {"a": -130}, [[4, {"a": -60, "r": [12, -4]}]]),
		_air("attack_air_down_light_4_dwa_dzgniecia", "Two short stabs down.", wind, Kit.mix(hit, {"r": [10, 6]}), false, [], {}, [[3, {"r": [8, 13]}], [2, Kit.mix(hit, {"r": [12, -1], "a": -84}), "hit"], [3, {"ring": 1.5}, "out"]]),
		_air("attack_air_down_light_5_obrot_drzewca", "The spear turns once in his hands and ends point down.", {"lean": 0, "r": [9, 10], "a": 80, "g": 8, "fa": [12, 13], "ba": [-2, 16]}, Kit.mix(hit, {"a": 272, "r": [11, 1]}), false),
		_air("attack_air_down_heavy_1_spadek", "Everything lines up over the point and falls.", {"lean": -10, "bow": 3, "r": [5, 18], "a": -84, "g": -12, "fa": [12, 14], "ba": [-10, 16]},
			{"lean": 12, "bow": -1, "head": 5, "r": [9, 4], "a": -90, "fa": [-2, 30], "ba": [-10, 29]}, true),
		Kit.seq("attack_air_down_heavy_2_rzut", "The spear is thrown down; he follows and catches it.", [
			[10, {"lean": -8, "bow": 2, "r": [5, 18], "a": -84, "g": -12, "fa": [12, 14], "ba": [-8, 18]}, "out"], [3, {}],
			[3, {"lean": 20, "bow": -3, "r": [13, -6], "l": [-10, 8], "W": [16, 72], "a": -90}, "hit"], [4, {"W": [16, 60]}, "lin"],
			[9, {"lean": 26, "r": [15, -14], "W": [16, 64], "ba": [-20, 20]}], [6, {"hold": true, "r": [15, -12], "a": -80, "grip": true, "g": 12}, "snap"], [5, {"r": [11, -6], "a": -40}]], {"start": Kit.AIR, "back": 14}),
		_air("attack_air_down_heavy_3_salto", "A forward flip that ends in the stab.", {"lean": 10, "r": [6, 10], "a": 0, "g": 10, "fa": [12, 12], "ba": [6, 14]},
			Kit.mix(hit, {"flip": 360, "a": -90, "r": [11, 3], "g": -11}), true, [[10, {"flip": 210, "bow": -5, "lean": 20, "fa": [13, 8], "ba": [9, 10], "a": -40}, "lin"]]),
		_air("attack_air_down_heavy_4_zawis", "He hangs curled over the spear, then drops everything.", {"lean": 20, "bow": -5, "r": [8, 10], "a": -88, "g": -11, "fa": [11, 9], "ba": [6, 10]},
			{"lean": 6, "bow": 0, "head": 6, "r": [9, 0], "a": -90, "fa": [3, 24], "ba": [-12, 26]}, true, [[11, {"h": 86}]]),
		_air("attack_air_down_heavy_5_stopa", "He stands on the shaft's guard and rides it down.", {"lean": -4, "bow": 1, "r": [8, 12], "a": -86, "g": -11, "fa": [12, 12], "ba": [0, 16]},
			{"lean": 4, "bow": -1, "head": 8, "r": [9, 0], "a": -90, "fa": [9, 20], "ba": [-6, 14]}, true, [], {"h": 82}),
	])


static func _air_diagonal(out: Array[Dictionary]) -> void:
	var wind: Dictionary = {"lean": -4, "bow": 1, "r": [-8, 6], "a": -34, "g": 13, "fa": [12, 14], "ba": [0, 20]}
	var hit: Dictionary = {"lean": 30, "bow": -3, "head": 3, "r": [15, -8], "a": -42, "fa": [10, 20], "ba": [-24, 18]}
	var up_wind: Dictionary = {"lean": 10, "r": [-9, -11], "a": 38, "g": 13, "fa": [13, 12], "ba": [4, 17]}
	var up_hit: Dictionary = {"lean": 8, "bow": 1, "head": -4, "r": [14, 10], "a": 45, "fa": [2, 30], "ba": [-16, 27]}
	out.append_array([
		_air("attack_air_diag_down_light_1_sztych", "A slanted thrust down.", wind, hit, false),
		_air("attack_air_diag_down_light_2_ciecie", "A cut down across the front.", {"lean": -6, "r": [2, 13], "a": 100, "g": 11}, Kit.mix(hit, {"r": [14, -5], "a": -46}), false),
		_air("attack_air_diag_down_light_3_kolec", "The butt stabs down in front.", {"lean": -4, "r": [6, 12], "a": 200, "g": 11}, Kit.mix(hit, {"r": [16, -6], "a": 138}), false),
		_air("attack_air_diag_down_light_4_jedna_reka", "One hand sends it down the slope.", wind, Kit.mix(hit, {"r": [18, -11], "l": [-12, 8]}), false),
		_air("attack_air_diag_down_light_5_podwojny", "Two stabs down the slope.", wind, Kit.mix(hit, {"r": [8, -3], "lean": 20}), false, [], {}, [[3, {"r": [-4, 4], "lean": 8}], [2, Kit.mix(hit, {"r": [16, -9], "a": -46}), "hit"], [3, {"ring": 1.5}, "out"]]),
		_air("attack_air_diag_down_heavy_1_nurkowanie", "A dive behind the point.", {"lean": -8, "bow": 3, "r": [-10, 10], "a": -36, "g": 13, "fa": [14, 12], "ba": [6, 15]},
			{"lean": 118, "bow": -1, "r": [18, -11], "a": -44, "fa": [-22, -20], "ba": [-26, -16]}, true, [[5, {"lean": 70, "fa": [-10, 24], "ba": [-22, 20]}, "in"]], {}, [[8, {}], [6, {"lean": 60, "fa": [-8, 22], "ba": [-22, 20]}]]),
		_air("attack_air_diag_down_heavy_2_sruba", "A corkscrew round the line of the spear.", {"lean": 0, "r": [-8, 6], "a": -30, "yaw": -40, "fa": [12, 13], "ba": [4, 16]},
			Kit.mix(hit, {"yaw": 720, "r": [17, -10], "a": -44, "lean": 38}), true, [[8, {"yaw": 360, "lean": 24, "a": -36}, "in"]]),
		Kit.seq("attack_air_diag_down_heavy_3_poslizg", "A swing on the way down, he lands sliding.", [
			[9, {"lean": -14, "bow": 3, "r": [-2, 16], "a": 150, "g": 10}, "out"], [3, {}], [3, {"x": 6, "h": 52, "lean": 28, "bow": -4, "r": [15, -6], "a": -38, "fa": [16, 14], "ba": [-10, 24]}, "hit"],
			[7, {"x": 24, "h": 24, "lean": 22, "r": [14, -6], "a": -12, "f": [42, 0], "b": [6, 0]}, "down", "land"], [14, {"x": 56, "h": 19, "f": [75, 0], "b": [36, 0], "ring": 2.0}, "out"], [6, {}],
			[14, Kit.guard(56)]], {"start": Kit.AIR, "back": false}),
		_air("attack_air_diag_down_heavy_4_z_obrotu", "A turn, and the thrust leaves on the slope.", {"lean": 4, "r": [-8, 0], "a": -10, "yaw": -40, "fa": [10, 16], "ba": [0, 20]},
			Kit.mix(hit, {"yaw": 360, "r": [17, -9]}), true, [[8, {"yaw": 200}, "in"]]),
		Kit.seq("attack_air_diag_down_heavy_5_dobieg", "A long slope down, he runs out of the landing.", [
			[10, Kit.mix(wind, {"r": [-12, 8], "lean": -8}), "out"], [3, {"x": 8, "h": 52, "lean": 40, "bow": -2, "r": [17, -9], "a": -40, "fa": [-12, 26], "ba": [-26, 20]}, "hit"], [6, {"x": 34, "h": 36, "ring": 1.5}, "lin"],
			[4, {"x": 50, "h": 24, "lean": 26, "r": [8, -8], "a": -10, "f": [58, 0], "b": [30, 6]}, "lin", "land"], [7, {"x": 74, "h": 27, "lean": 20, "a": 4, "b": [84, 0], "f": [58, 8], "r": [0, -9]}], [8, {"x": 92, "h": 28, "lean": 8, "f": [108, 0]}],
			[12, Kit.guard(96, {"f": [106, 0], "b": [86, 0]})]], {"start": Kit.AIR, "back": false}),
		_air("attack_air_diag_up_light_1_sztych", "A thrust up the slope.", up_wind, up_hit, false),
		_air("attack_air_diag_up_light_2_ciecie", "A cut up the slope.", {"lean": 16, "r": [8, -8], "a": -30, "g": 10}, Kit.mix(up_hit, {"a": 64}), false),
		_air("attack_air_diag_up_light_3_kolec", "The butt flicks up.", {"lean": 8, "r": [5, -6], "a": 140, "g": 11}, Kit.mix(up_hit, {"r": [15, 8], "a": 226}), false),
		_air("attack_air_diag_up_light_4_podkurczenie", "Knees in, the arms do it alone.", up_wind, Kit.mix(up_hit, {"fa": [13, 10], "ba": [6, 13]}), false),
		_air("attack_air_diag_up_light_5_podwojny", "Two stabs up the slope.", up_wind, Kit.mix(up_hit, {"r": [8, 4]}), false, [], {}, [[3, {"r": [-2, -4]}], [2, Kit.mix(up_hit, {"r": [15, 12], "a": 50}), "hit"], [3, {"ring": 1.5}, "out"]]),
		_air("attack_air_diag_up_heavy_1_wyprost", "The whole body stretches along the slope.", {"lean": 24, "bow": -5, "r": [-6, -10], "a": 34, "fa": [12, 8], "ba": [6, 10]},
			{"lean": 34, "bow": 0, "head": -8, "r": [15, 15], "a": 46, "fa": [-18, 27], "ba": [-23, 23]}, true),
		_air("attack_air_diag_up_heavy_2_obrot", "A turn that opens upwards.", {"lean": 6, "r": [-7, -8], "a": 20, "yaw": -40, "fa": [12, 14], "ba": [2, 18]}, Kit.mix(up_hit, {"yaw": 360}), true, [[8, {"yaw": 200}, "in"]]),
		_air("attack_air_diag_up_heavy_3_od_stop", "A swing that starts below his feet.", {"lean": 26, "bow": -4, "r": [8, -12], "a": -70, "g": 9, "fa": [13, 9], "ba": [2, 13]}, Kit.mix(up_hit, {"lean": -6, "a": 56}), true, [], {"a": 96, "lean": -12}),
		_air("attack_air_diag_up_heavy_4_salto", "A backflip that throws the point up.", {"lean": 14, "r": [6, -4], "a": 20, "g": 11, "fa": [13, 10], "ba": [8, 12]}, Kit.mix(up_hit, {"flip": -360}), true, [[10, {"flip": -210, "bow": -5, "fa": [13, 8], "ba": [9, 10]}, "lin"]]),
		_air("attack_air_diag_up_heavy_5_za_koniec", "Both hands at the end, one long lever up.", {"lean": 14, "bow": -2, "r": [-2, -4], "a": -10, "g": 7, "fa": [12, 14], "ba": [0, 20]}, Kit.mix(up_hit, {"lean": -4, "r": [17, 8], "a": 48}), true, [], {"a": 74}),
	])
