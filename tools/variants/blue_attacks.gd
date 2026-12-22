extends RefCounted
## Blue's basic attacks (#231): five ways each, no effects (storyboards approved by Dawid
## 2026-12-22): down from above the head and running. The other attacks have files of their own:
## blue_light_ground.gd, blue_heavy_ground.gd, blue_light_air.gd, blue_heavy_air.gd. Light ones hit
## within 7 ticks, heavy ones wind up and carry their weight through. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_overhead(out)
	_running(out)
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
