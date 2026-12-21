extends RefCounted
## Blue's movement on the ground and his jumps (#231): twenty-two slots, five ways each, no effects
## (storyboards approved by Dawid 2026-12-22). Loops run in place, everything else travels; jumps
## are one clip with takeoff, apex and land markers to cut at. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
## The last drawing of a run stride: what every clip that starts from a run begins with.
const RUN: Dictionary = {"h": 29, "lean": 20, "bow": -2, "r": [-10, -8], "a": 8, "f": [14, 0], "b": [-17, 9]}

## How high the platform of the drop-through clips stands.
const PLATFORM: float = 110.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_standing(out)
	_walking(out)
	_running(out)
	_dashes(out)
	_dodges(out)
	_jumps(out)
	_more_jumps(out)
	_landings(out)
	return out


## A walk in place, two steps of [param ticks]: the foot on the ground slides back evenly.
static func _walk(id: String, notes: String, ticks: int, stride: float, lift: float, base: Dictionary, sway: Dictionary = {}) -> Dictionary:
	var keys: Array = []
	var s: float = stride
	var h: float = base.get("h", 31.0)
	for step in 2:
		var on: String = "f" if step == 0 else "b"
		var off: String = "b" if step == 0 else "f"
		var way: float = 1.0 if step == 0 else -1.0
		var at: int = ticks * step
		for beat: Array in [[0.0, s, 0.0, -s, 2.0, -1.0], [0.22, s * 0.56, 0.0, -s * 1.0, lift * 0.7, -1.8], [0.5, 0.0, 0.0, -2.0, lift, 0.6], [0.78, -s * 0.56, 0.0, s * 0.75, lift * 0.55, 0.3]]:
			var p: Dictionary = base.duplicate(true)
			p["x"] = 0.0
			p["h"] = h + beat[5]
			p[on] = [beat[1], beat[2]]
			p[off] = [beat[3], beat[4]]
			var swing: float = cos(PI * beat[0]) * way
			for name: String in sway:
				if p[name] is Array:
					p[name] = [p[name][0] + sway[name] * swing, p[name][1]]
				else:
					p[name] = p[name] + sway[name] * swing
			keys.append([at + roundi(ticks * beat[0]), p, "lin"])
	var last: Dictionary = keys[0][1].duplicate(true)
	keys.append([ticks * 2, last, "lin"])
	return {"id": id, "notes": notes, "loop": true, "end_hold": 1, "keys": keys, "start": keys[0][1]}


## A run in place, two strides of [param ticks]: reach, plant, push, both feet off.
static func _run(id: String, notes: String, ticks: int, stride: float, base: Dictionary, sway: Dictionary = {}, bounce: float = 1.0) -> Dictionary:
	var keys: Array = []
	var s: float = stride
	var h: float = base.get("h", 28.0)
	for step in 2:
		var on: String = "f" if step == 0 else "b"
		var off: String = "b" if step == 0 else "f"
		var way: float = 1.0 if step == 0 else -1.0
		for beat: Array in [[0.0, s * 0.75, 0.0, -s, 13.0, 0.0], [0.25, s * 0.1, 0.0, -s * 0.5, 15.0, -2.0], [0.55, -s * 0.85, 0.0, s * 0.7, 13.0, 2.0], [0.8, -s * 1.15, 8.0, s, 8.0, 3.5]]:
			var p: Dictionary = base.duplicate(true)
			p["x"] = 0.0
			p["h"] = h + beat[5] * bounce
			p[on] = [beat[1], beat[2] + maxf(0.0, beat[5] * bounce - 3.0)]
			p[off] = [beat[3], beat[4]]
			var swing: float = cos(PI * beat[0]) * way
			for name: String in sway:
				if p[name] is Array:
					p[name] = [p[name][0] + sway[name] * swing, p[name][1]]
				else:
					p[name] = p[name] + sway[name] * swing
			keys.append([ticks * step + roundi(ticks * beat[0]), p, "lin"])
	keys.append([ticks * 2, keys[0][1].duplicate(true), "lin"])
	return {"id": id, "notes": notes, "loop": true, "end_hold": 1, "keys": keys, "start": keys[0][1]}


static func _breath(id: String, notes: String, pose: Dictionary, breathe: Dictionary, ticks: int = 44) -> Dictionary:
	return Kit.seq(id, notes, [[ticks, breathe], [ticks + 6, {}.merged(pose)]], {"start": pose, "back": false, "loop": true, "end_hold": 1})


static func _standing(out: Array[Dictionary]) -> void:
	var tall: Dictionary = {"h": 31, "lean": 0, "bow": 0, "f": [6, 0], "b": [-7, 0], "R": [8, 32], "a": 88, "g": 13}
	out.append_array([
		_breath("idle_1_pion", "The spear upright, one calm breath.", {"h": 31, "lean": 0, "bow": 0, "f": [6, 0], "b": [-7, 0], "r": [7, -15], "a": 88, "g": 13}, {"h": 30.2, "lean": 1.5, "r": [7, -14.4], "a": 87}),
		_breath("idle_2_garda", "The guard: the point stays on the opponent.", {"h": 30, "lean": 6, "bow": -1, "f": [9, 0], "b": [-9, 0], "r": [-5, -11], "a": 10, "g": 14}, {"h": 29, "lean": 7.5, "r": [-5, -10.2], "a": 9}),
		_breath("idle_3_barki", "The shaft across his shoulders, both wrists over it.", {"h": 31, "lean": -2, "bow": 1, "f": [8, 0], "b": [-7, 0], "r": [9, 1], "a": 176, "g": 22, "head": 3}, {"h": 30.3, "lean": 0, "a": 178, "head": 5}, 50),
		_breath("idle_4_kolec", "The butt on the ground, one loose hand on the shaft.", {"h": 30.5, "lean": 3, "bow": -1, "f": [8, 0], "b": [-8, 0], "R": [13, 36], "a": 97, "l": [-3, -19], "head": 2}, {"h": 29.6, "lean": 4.5, "R": [13, 35.6], "l": [-2, -18.4]}, 48),
		_breath("idle_5_za_plecami", "The spear behind his back, a straight silhouette.", {"h": 31, "lean": -1, "bow": 1, "f": [5, 0], "b": [-6, 0], "r": [-9, -13], "a": 62, "g": -9, "wl": -1}, {"h": 30.3, "lean": 0.5, "r": [-9, -12.4], "a": 61}),
	])
	var low: Dictionary = {"back": false}
	out.append_array([
		Kit.seq("crouch_1_pieta", "Down on the heel.", [[6, {"h": 17, "lean": 8, "bow": -2, "f": [12, 0], "b": [-13, 3], "r": [-3, -9], "a": 6}, "out"], [4, {"h": 16}, "out"], [8, {"h": 17}], [20, {"h": 16.4}]], low),
		Kit.seq("crouch_2_kolano", "On one knee, the spear upright.", [[7, {"h": 17, "lean": 2, "bow": -1, "f": [14, 0], "b": [-17, 3], "R": [12, 28], "a": 90}, "out"], [4, {"h": 16.4}, "out"], [8, {"h": 17}], [20, {"h": 16.6}]], low),
		Kit.seq("crouch_3_szeroko", "A wide, low stance, the point in front.", [[6, {"h": 16, "lean": 14, "bow": -2, "f": [20, 0], "b": [-19, 0], "r": [2, -8], "a": -4}, "out"], [4, {"h": 15}, "out"], [8, {"h": 16}], [20, {"h": 15.4}]], low),
		Kit.seq("crouch_4_uda", "The shaft rests across his thighs.", [[7, {"h": 17, "lean": 10, "bow": -3, "f": [13, 0], "b": [-11, 2], "r": [3, -13], "a": 0, "g": 20}, "out"], [4, {"h": 16, "head": 4}, "out"], [8, {"h": 17}], [20, {"h": 16.4}]], low),
		Kit.seq("crouch_5_dlon", "Low, the free hand on the ground.", [[6, {"h": 16, "lean": 40, "bow": -3, "f": [12, 0], "b": [-15, 2], "r": [-13, -2], "a": 18, "L": [19, 1], "head": -10}, "out"], [4, {"h": 15}, "out"], [8, {"h": 16}], [20, {"h": 15.4}]], low),
	])


static func _walking(out: Array[Dictionary]) -> void:
	out.append_array([
		_walk("walk_1_cichy", "Even and quiet; the head stays level.", 17, 11, 5, {"h": 31, "lean": 4, "bow": -1, "r": [-4, -11], "a": 12, "g": 14}, {"r": 1.0, "a": 1.0}),
		_walk("walk_2_kij", "The spear as a traveller's staff: it is set down with every other step.", 19, 12, 5, {"h": 31, "lean": 3, "r": [10, -13], "a": 84, "l": [0, -19]}, {"r": 4.0, "a": 8.0, "l": -7.0}),
		_walk("walk_3_dlugi_krok", "Long, springy steps.", 18, 15, 8, {"h": 30.5, "lean": 6, "bow": -1, "r": [-5, -12], "a": 16, "g": 13}, {"r": 2.5, "a": 3.0, "lean": 1.0}),
		_walk("walk_4_grot", "The point goes first, the body follows it.", 15, 10, 4, {"h": 28, "lean": 14, "bow": -2, "r": [4, -8], "a": -2, "g": 13}, {"r": 0.8}),
		_walk("walk_5_wolna_reka", "The shaft behind his back, the free arm swings.", 18, 12, 5, {"h": 31, "lean": 2, "r": [-10, -12], "a": 58, "l": [0, -19], "wl": -1}, {"l": -8.0, "a": 1.5}),
	])
	var step: Dictionary = {"h": 31, "lean": 4, "r": [-4, -11], "a": 12, "f": [11, 0], "b": [-11, 2]}
	var more: Dictionary = {"start": step, "back": false}
	out.append_array([
		Kit.seq("walk_turn_1_pieta", "He pivots on the heel, the spear goes round upright.", [[6, {"x": 5, "h": 30, "f": [9, 0], "b": [2, 4], "r": [3, -4], "a": 74, "yaw": 30}], [7, {"x": 7, "h": 31, "yaw": 125, "f": [11, 0], "b": [4, 0], "a": 80}, "lin"], [7, Kit.guard(5, {"yaw": 180, "a": 12, "h": 29}), "out"], [6, {"h": 30.5}]], more),
		Kit.seq("walk_turn_2_nad_glowa", "The spear passes level over his head as the body turns under it.", [[6, {"x": 5, "h": 29, "f": [11, 0], "b": [0, 4], "r": [4, 12], "a": 30, "g": 8}], [8, {"x": 7, "h": 31, "yaw": 110, "f": [13, 0], "b": [3, 0], "r": [0, 19], "a": 8}, "lin"], [6, {"yaw": 180, "x": 6, "r": [2, 8], "a": 4}, "out"], [7, Kit.guard(5, {"yaw": 180, "a": 10}), "out"]], more),
		Kit.seq("walk_turn_3_wokol_kolca", "The butt is planted and he walks round it.", [[5, {"x": 4, "h": 29, "f": [11, 0], "b": [-6, 3], "R": [10, 18], "a": 88}, "out"], [8, {"x": 8, "h": 30, "yaw": 90, "f": [14, 0], "b": [2, 0], "R": [8, 20], "a": 90}], [8, {"x": 12, "yaw": 180, "f": [20, 0], "b": [4, 0], "R": [9, 20], "a": 88}, "out"], [8, Kit.guard(12, {"yaw": 180}), "out"]], more),
		Kit.seq("walk_turn_4_spojrzenie", "First the head, then the shoulders, then the feet.", [[5, {"x": 4, "h": 31, "f": [10, 0], "b": [-4, 2], "head": -14, "lean": -3}], [5, {"yaw": 40, "head": -10}], [8, {"x": 6, "yaw": 150, "h": 30, "head": 0, "f": [12, 0], "b": [0, 2], "r": [0, -8], "a": 40}, "lin"], [8, Kit.guard(5, {"yaw": 180}), "out"]], more),
		Kit.seq("walk_turn_5_drzewce_zostaje", "The shaft stays where it is; the body walks round it and takes it from the other side.", [[5, {"x": 4, "h": 30, "f": [11, 0], "b": [-6, 2], "R": [9, 34], "a": 90}], [6, {"W": [13, 34], "x": 6, "yaw": 60, "r": [5, -6], "l": [6, -10]}], [8, {"x": 20, "h": 31, "yaw": 150, "f": [28, 0], "b": [14, 0]}, "lin"], [5, {"x": 24, "yaw": 180, "f": [32, 0], "b": [16, 0], "r": [9, -10]}, "out"], [6, {"hold": true, "R": [11, 34], "a": 90, "grip": true}, "out"], [8, Kit.guard(24, {"yaw": 180}), "out"]], more),
	])


static func _running(out: Array[Dictionary]) -> void:
	var first: Array = [[6, {"x": 28, "h": 27, "lean": 26, "f": [16, 0], "b": [42, 9]}, "lin"], [5, {"x": 44, "h": 29, "lean": 22, "b": [44, 0], "f": [26, 13]}, "lin"], [6, {"x": 62, "h": 30, "lean": 20, "f": [76, 4], "b": [44, 6], "r": [-10, -8], "a": 8}, "lin"]]
	out.append_array([
		Kit.seq("run_start_1_dlugi_krok", "He leans, and the first step is the longest.", [[6, {"x": -2, "h": 25, "lean": 18, "bow": -2, "r": [-8, -9], "a": 8}, "out"], [4, {"x": 10, "h": 27, "lean": 30, "f": [26, 6], "b": [-12, 0]}, "in"]] + [[6, {"x": 26, "h": 27, "lean": 26, "f": [28, 0], "b": [8, 13]}, "lin"], [6, {"x": 48, "h": 30, "lean": 20, "b": [62, 6], "f": [28, 3], "r": [-10, -8]}, "lin"]], {"back": false}),
		Kit.seq("run_start_2_odepchniecie", "The butt pushes off the ground behind him.", [[6, {"x": -1, "h": 25, "lean": 12, "bow": -2, "r": [-9, -14], "a": 36, "b": [-12, 0]}, "out"], [4, {"x": 14, "h": 28, "lean": 32, "r": [-15, -10], "a": 24, "f": [16, 0], "b": [-6, 8]}, "snap"]] + first, {"back": false}),
		Kit.seq("run_start_3_pochylenie", "A slow lean, then all at once.", [[13, {"x": 5, "h": 28, "lean": 30, "bow": -1, "r": [-8, -9], "a": 6}, "in"], [3, {"x": 14, "h": 25, "lean": 36, "f": [16, 0], "b": [0, 9]}, "snap"]] + first, {"back": false}),
		Kit.seq("run_start_4_przysiad", "Out of a crouch, like off the blocks.", [[7, {"x": -2, "h": 17, "lean": 26, "bow": -3, "r": [-9, -8], "a": 6, "b": [-14, 0]}, "out"], [3, {}], [4, {"x": 14, "h": 28, "lean": 38, "f": [16, 0], "b": [-13, 2]}, "snap"]] + first, {"back": false}),
		Kit.seq("run_start_5_grot_ciagnie", "The point drops and pulls him after it.", [[6, {"x": 1, "h": 28, "lean": 10, "r": [6, -6], "a": -16}, "out"], [5, {"x": 14, "h": 26, "lean": 34, "r": [12, -8], "a": -10, "f": [16, 0], "b": [0, 8]}, "in"]] + first, {"back": false}),
		_run("run_1_biodro", "The spear level at the hip, nothing moves that need not.", 11, 17, {"h": 28, "lean": 20, "bow": -2, "r": [-8, -9], "a": 4, "g": 14}, {"r": 1.5}),
		_run("run_2_z_tylu", "The spear trails behind him.", 11, 17, {"h": 28, "lean": 24, "bow": -2, "r": [-12, -9], "a": 196, "l": [4, -12]}, {"l": -9.0, "a": 2.0}),
		_run("run_3_nisko", "Low, the point just over the ground.", 10, 18, {"h": 24, "lean": 34, "bow": -3, "r": [7, -10], "a": -8, "g": 13, "head": -8}, {"r": 1.0}, 0.6),
		_run("run_4_susy", "Long bounds, more air than ground.", 14, 19, {"h": 29, "lean": 16, "bow": -1, "r": [-8, -9], "a": 14, "g": 14}, {"r": 2.0, "a": 3.0}, 1.6),
		_run("run_5_nad_barkiem", "The spear over the shoulder, ready to be thrown.", 11, 17, {"h": 28, "lean": 18, "bow": -1, "r": [-9, 7], "a": 4, "l": [8, -8]}, {"l": -7.0, "a": 2.0}),
	])
	var from_run: Dictionary = {"start": RUN, "back": false}
	var away: Array = [[7, {"x": 40, "h": 28, "lean": 24, "yaw": 180, "f": [54, 0], "b": [24, 6], "r": [-9, -8], "a": 8}, "in"], [5, {"x": 26, "h": 29, "lean": 20, "f": [22, 4], "b": [38, 0]}, "lin"]]
	out.append_array([
		Kit.seq("run_turn_1_poslizg", "A long slide backwards before he can go back.", [[4, {"x": 18, "h": 23, "lean": -10, "f": [40, 0], "b": [6, 0], "r": [-2, -8], "a": 14}, "out"], [12, {"x": 48, "h": 20, "lean": -14, "f": [70, 0], "b": [34, 0]}, "out"], [6, {"x": 50, "h": 22, "yaw": 120, "lean": 12, "f": [62, 0], "b": [36, 0]}, "lin"]] + away, from_run),
		Kit.seq("run_turn_2_kolec", "The butt bites the ground and swings him round.", [[4, {"x": 16, "h": 25, "lean": -4, "f": [36, 0], "b": [4, 0], "R": [18, 18], "a": 74}, "out"], [8, {"x": 36, "h": 23, "lean": -8, "f": [54, 0], "b": [24, 0], "R": [10, 18], "a": 96}, "out"], [7, {"x": 46, "h": 26, "yaw": 130, "lean": 6, "f": [54, 0], "b": [36, 0], "r": [2, -4], "a": 70}, "lin"]] + away, from_run),
		Kit.seq("run_turn_3_piruet", "A pirouette with the spear out wide.", [[4, {"x": 18, "h": 27, "lean": 6, "f": [28, 0], "b": [6, 4], "r": [6, -2], "a": 6, "g": 9}, "out"], [6, {"x": 34, "h": 29, "yaw": 200, "lean": 2, "f": [42, 0], "b": [28, 6], "r": [13, 2], "a": 2}, "lin"], [6, {"x": 44, "h": 25, "yaw": 420, "f": [54, 0], "b": [34, 0]}, "lin"], [6, {"x": 44, "h": 27, "yaw": 540, "lean": 24, "f": [56, 0], "b": [30, 4], "r": [-9, -8], "a": 8}, "out"], [6, {"x": 28, "h": 29, "f": [24, 4], "b": [42, 0]}, "lin"]], from_run),
		Kit.seq("run_turn_4_dlon", "A hand on the ground, the legs pass round it.", [[4, {"x": 18, "h": 20, "lean": 10, "f": [38, 0], "b": [4, 0], "r": [-10, -4], "a": 20}, "out"], [6, {"x": 38, "h": 17, "lean": 34, "L": [18, 1], "f": [52, 0], "b": [22, 0]}, "out"], [6, {"x": 48, "h": 18, "yaw": 110, "L": [16, 1], "f": [60, 0], "b": [32, 0]}, "lin"], [5, {"x": 46, "h": 23, "yaw": 180, "lean": 34, "grip": true, "f": [58, 0], "b": [28, 0]}, "lin"]] + away, from_run),
		Kit.seq("run_turn_5_przysiad", "He sinks, and springs back the way he came.", [[4, {"x": 18, "h": 22, "lean": 0, "f": [38, 0], "b": [6, 0]}, "out"], [7, {"x": 38, "h": 15, "lean": 14, "bow": -3, "yaw": 60, "f": [54, 0], "b": [24, 0]}, "out"], [5, {"h": 15, "yaw": 180, "x": 40, "lean": 30}, "lin"], [3, {"x": 32, "h": 28, "lean": 36, "f": [38, 8], "b": [58, 1], "r": [-10, -8], "a": 8}, "snap"], [7, {"x": 12, "h": 29, "lean": 22, "f": [14, 0], "b": [30, 9]}, "lin"]], from_run),
	])
	out.append_array([
		Kit.seq("run_stop_1_odchylenie", "He slides leaning back.", [[4, {"x": 18, "h": 24, "lean": -10, "f": [40, 0], "b": [6, 0], "r": [-2, -8], "a": 12}, "out"], [14, {"x": 50, "h": 21, "lean": -14, "f": [70, 0], "b": [36, 0]}, "out"], [13, Kit.guard(56, {"f": [66, 0], "b": [46, 0]})]], from_run),
		Kit.seq("run_stop_2_kolec", "The butt goes into the ground and he stops against it.", [[4, {"x": 16, "h": 27, "lean": 0, "f": [34, 0], "b": [4, 3], "R": [18, 19], "a": 70}, "snap"], [9, {"x": 34, "h": 23, "lean": 10, "bow": -3, "f": [44, 0], "b": [22, 0], "R": [13, 17], "a": 94}, "out"], [8, {"h": 28, "lean": -3, "R": [10, 22], "a": 88}, "out"], [12, Kit.guard(34, {"f": [44, 0], "b": [24, 0]})]], from_run),
		Kit.seq("run_stop_3_trzy_kroki", "Three steps, each shorter.", [[6, {"x": 18, "h": 27, "lean": 10, "f": [16, 0], "b": [34, 0]}, "lin"], [7, {"x": 34, "h": 27, "lean": 2, "f": [46, 0], "b": [32, 0]}, "out"], [8, {"x": 43, "h": 28, "lean": -2, "b": [44, 2]}, "out"], [10, Kit.guard(48, {"f": [56, 0], "b": [39, 0]}), "out"]], from_run),
		Kit.seq("run_stop_4_obrot", "One turn spends what is left of the speed.", [[4, {"x": 16, "h": 26, "lean": 6, "f": [28, 0], "b": [4, 4], "r": [6, -4], "a": 6, "g": 9}, "out"], [8, {"x": 34, "h": 26, "yaw": 230, "lean": 4, "f": [42, 0], "b": [26, 0], "r": [11, -2]}, "lin"], [9, {"x": 44, "h": 25, "yaw": 360, "f": [56, 0], "b": [33, 0]}, "out"], [10, Kit.guard(45, {"yaw": 360, "f": [56, 0], "b": [34, 0]})]], from_run),
		Kit.seq("run_stop_5_miekko", "Almost without a trace: the knees take it.", [[6, {"x": 17, "h": 24, "lean": 6, "f": [30, 0], "b": [14, 2], "r": [-7, -9]}, "out"], [8, {"x": 27, "h": 21, "lean": 8, "bow": -3, "b": [16, 0]}, "out"], [12, Kit.guard(24, {"f": [30, 0], "b": [15, 0]})]], from_run),
	])


static func _dashes(out: Array[Dictionary]) -> void:
	var end := func(x: float) -> Array: return [10, Kit.guard(x, {"f": [x + 10, 0], "b": [x - 10, 0]})]
	out.append_array([
		Kit.seq("dash_1_plaski_lot", "One long, flat flight just over the ground.", [[4, {"x": -3, "h": 22, "lean": 22, "bow": -3, "r": [-10, -8], "a": 4}, "out"], [3, {"x": 22, "h": 25, "lean": 48, "r": [-12, -4], "a": 0, "fa": [16, 14], "ba": [-29, 10]}, "snap"], [5, {"x": 74, "h": 25, "lean": 44}, "lin"], [4, {"x": 92, "h": 21, "lean": 14, "f": [110, 0], "b": [78, 0]}, "out"], [5, {"x": 98, "f": [113, 0], "b": [84, 0]}, "out"], end.call(100)], {"back": false}),
		Kit.seq("dash_2_pchniecie", "The spear pushes him off.", [[5, {"x": -2, "h": 23, "lean": 10, "bow": -2, "r": [-10, -14], "a": 32}, "out"], [3, {"x": 22, "h": 27, "lean": 40, "r": [-17, -8], "a": 18, "fa": [14, 18], "ba": [-26, 16]}, "snap"], [5, {"x": 72, "h": 27, "lean": 32, "r": [-10, -8], "a": 6}, "lin"], [4, {"x": 90, "h": 21, "lean": 12, "f": [108, 0], "b": [76, 0]}, "out"], [4, {"x": 95}, "out"], end.call(96)], {"back": false}),
		Kit.seq("dash_3_slizg", "A slide on one leg, the other folded.", [[4, {"x": -2, "h": 23, "lean": 14, "bow": -2}, "out"], [3, {"x": 20, "h": 17, "lean": -16, "f": [46, 0], "b": [10, 0], "r": [4, -8], "a": 6}, "snap"], [9, {"x": 78, "h": 17, "lean": -20, "f": [104, 0], "b": [66, 0]}, "out"], [5, {"x": 88, "h": 22, "lean": 4, "f": [106, 0], "b": [76, 0]}, "out"], end.call(92)], {"back": false}),
		Kit.seq("dash_4_bokiem", "Side-on, the point follows him.", [[4, {"x": -3, "h": 23, "lean": 12, "yaw": 50, "r": [-6, -8], "a": 184, "g": -12}, "out"], [3, {"x": 24, "h": 25, "lean": 26, "yaw": 80, "f": [44, 2], "b": [2, 2]}, "snap"], [6, {"x": 76, "h": 25, "f": [94, 0], "b": [56, 3]}, "lin"], [5, {"x": 90, "h": 23, "lean": 6, "yaw": 40, "f": [106, 0], "b": [76, 0]}, "out"], [11, Kit.guard(94, {"a": 10})]], {"back": false}),
		Kit.seq("dash_5_dwa_kroki", "Two steps so quick there is no sound.", [[3, {"x": 1, "h": 26, "lean": 16}, "out"], [3, {"x": 26, "h": 26, "lean": 22, "b": [40, 0], "f": [10, 6]}, "snap"], [3, {"x": 46, "h": 27, "b": [40, 0], "f": [60, 6]}, "lin"], [3, {"x": 72, "h": 26, "f": [84, 0], "b": [56, 6]}, "snap"], [4, {"x": 82, "h": 25, "lean": 8, "f": [92, 0], "b": [70, 0]}, "out"], end.call(82)], {"back": false}),
	])
	var air := func(id: String, notes: String, wind: Dictionary, go: Dictionary, end_pose: Dictionary = {}) -> Dictionary:
		return Kit.seq(id, notes, [[4, wind, "out"], [2, Kit.mix(go, {"x": 26}), "snap"], [6, Kit.mix(go, {"x": 80}), "lin"], [4, Kit.mix({"x": 92, "lean": 12}, end_pose), "out"], [9, Kit.mix(Kit.AIR, {"x": 94, "a": 10, "yaw": end_pose.get("yaw", 0.0)}), "out"]], {"start": Kit.AIR, "back": false})
	out.append_array([
		air.call("air_dash_1_linia", "The whole silhouette in one line.", {"lean": 20, "bow": -4, "fa": [12, 10], "ba": [6, 12]}, {"lean": 74, "bow": 0, "r": [16, 6], "a": 0, "fa": [-26, 13], "ba": [-31, 8]}),
		air.call("air_dash_2_wymach", "The swing of the shaft gives the speed.", {"lean": -6, "r": [6, 6], "a": 50, "g": 9}, {"lean": 38, "r": [-14, -5], "a": 172, "g": -11, "fa": [15, 14], "ba": [-28, 13]}, {"a": 150}),
		air.call("air_dash_3_skret", "He turns about the spear as he goes.", {"lean": 14, "r": [6, -4], "a": 4, "yaw": -30}, {"lean": 60, "r": [14, 4], "a": 0, "yaw": 360, "fa": [-22, 18], "ba": [-29, 13]}, {"yaw": 360}),
		air.call("air_dash_4_podkurczenie", "Short, everything pulled in.", {"lean": 4, "bow": -2, "fa": [8, 20], "ba": [-4, 24]}, {"lean": 34, "bow": -6, "r": [4, -10], "a": 6, "fa": [12, 8], "ba": [5, 10]}),
		air.call("air_dash_5_od_drzewca", "He kicks off his own shaft.", {"lean": -10, "r": [-6, -14], "a": 100, "g": 10, "fa": [-2, 14], "ba": [-8, 17]}, {"lean": 40, "r": [-13, -8], "a": 16, "fa": [-14, 29], "ba": [-24, 23]}),
	])


static func _dodges(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("step_back_1_odskok", "A light hop back.", [[3, {"x": -1, "h": 26, "lean": 10}, "out"], [3, {"x": -12, "h": 32, "lean": 4, "f": [0, 6], "b": [-22, 6]}, "snap"], [4, {"x": -28, "h": 27, "f": [-17, 0], "b": [-38, 0]}, "in"], [4, {"h": 25, "lean": 8}, "out"], [9, Kit.guard(-29)]], {"back": false}),
		Kit.seq("step_back_2_palce", "He shifts back on the toes; the head does not rise.", [[4, {"x": -6, "h": 28, "b": [-24, 0]}, "in"], [6, {"x": -18, "h": 28, "f": [-8, 1]}, "lin"], [9, Kit.guard(-18), "out"]], {"back": false}),
		Kit.seq("step_back_3_linia", "The body leaves, the point stays on its line.", [[3, {"h": 27}, "out"], [4, {"x": -20, "h": 25, "lean": 24, "bow": -2, "r": [15, -4], "a": 2, "f": [-4, 0], "b": [-38, 0]}, "snap"], [7, {}], [10, Kit.guard(-26)]], {"back": false}),
		Kit.seq("step_back_4_kolec", "The butt pushes him away.", [[4, {"h": 26, "lean": 4, "R": [10, 18], "a": 96}, "out"], [4, {"x": -22, "h": 31, "lean": -8, "R": [24, 30], "a": 118, "f": [-12, 5], "b": [-30, 4]}, "snap"], [5, {"x": -36, "h": 24, "lean": 6, "r": [-2, -4], "a": 50, "f": [-24, 0], "b": [-48, 0]}, "in"], [10, Kit.guard(-36), "out"]], {"back": false}),
		Kit.seq("step_back_5_polobrot", "A half turn out of the line and back into it.", [[3, {"h": 28}, "out"], [6, {"x": -14, "h": 28, "yaw": 80, "f": [-6, 0], "b": [-24, 0], "r": [0, -8], "a": 30}, "in"], [5, {"x": -22, "yaw": 100, "f": [-14, 0], "b": [-32, 0]}, "lin"], [9, Kit.guard(-24), "out"]], {"back": false}),
		Kit.seq("dodge_1_odchylenie", "Only the upper body leaves the line.", [[3, {"h": 28, "lean": -22, "bow": 4, "head": -10, "x": -4, "r": [2, -10], "a": 20}, "snap"], [10, {"lean": -26, "x": -5, "h": 27}, "out"], [5, {"lean": 0}]], {"back": 8}),
		Kit.seq("dodge_2_cwierc", "A quarter turn; the blow passes his chest.", [[3, {"x": -2, "yaw": 85, "h": 30, "lean": -3, "r": [3, -8], "a": 84, "g": 11}, "snap"], [11, {"yaw": 92, "h": 30.5}, "out"], [4, {"yaw": 60}]], {"back": 8}),
		Kit.seq("dodge_3_pod_cios", "Down under the blow and up again.", [[3, {"h": 17, "lean": 30, "bow": -4, "head": 6, "x": 2, "f": [15, 0], "b": [-13, 0], "r": [-6, -8], "a": 8}, "snap"], [9, {"x": 7, "h": 16}, "out"], [5, {"h": 22, "lean": 14}]], {"back": 8}),
		Kit.seq("dodge_4_slizg", "A slide out of the way with the feet flat.", [[3, {"x": -10, "h": 23, "lean": 14, "f": [6, 0], "b": [-28, 0]}, "snap"], [9, {"x": -32, "h": 21, "f": [-16, 0], "b": [-50, 0]}, "out"], [10, Kit.guard(-36)]], {"back": false}),
		Kit.seq("dodge_5_na_wloczni", "He plants the spear and swings himself over the blow.", [[4, {"h": 24, "lean": 8, "R": [10, 18], "a": 86}, "snap"], [5, {"x": 4, "h": 48, "lean": -6, "R": [6, 34], "a": 92, "fa": [22, 6], "ba": [16, 10]}, "up", "takeoff"], [7, {"x": 6, "h": 50, "R": [4, 34]}, "out"], [6, {"x": 6, "h": 24, "lean": 8, "R": [6, 26], "a": 80, "f": [16, 0], "b": [-5, 0]}, "down", "land"], [10, Kit.guard(5)]], {"back": false}),
	])
	var air := func(id: String, notes: String, pose: Dictionary, on: Dictionary = {}) -> Dictionary:
		return Kit.seq(id, notes, [[3, pose, "snap"], [10, Kit.mix({"ring": 1.0}, on), "out"], [3, {}]], {"start": Kit.AIR, "back": 8})
	out.append_array([
		air.call("air_dodge_1_skret", "The torso twists out of the line.", {"yaw": 80, "lean": -12, "r": [2, -8], "a": 60, "fa": [8, 22], "ba": [-2, 28]}, {"yaw": 95}),
		air.call("air_dodge_2_podkurczenie", "Everything pulled in.", {"lean": 26, "bow": -6, "head": 12, "r": [6, -11], "a": 20, "fa": [12, 8], "ba": [7, 10]}),
		air.call("air_dodge_3_wokol_drzewca", "A turn round the shaft.", {"yaw": 150, "lean": 0, "r": [6, -4], "a": 88, "g": 11, "fa": [7, 24], "ba": [-3, 28]}, {"yaw": 330}),
		air.call("air_dodge_4_w_tyl", "He leans back until the blow has passed over him.", {"lean": -58, "bow": 5, "head": -8, "r": [4, -8], "a": 14, "fa": [22, 14], "ba": [14, 22]}, {"lean": -66}),
		air.call("air_dodge_5_waska", "Long and thin, nothing to hit.", {"lean": 2, "bow": 0, "r": [3, 14], "a": 89, "g": 13, "fa": [1, 33], "ba": [-3, 33]}),
	])


## Crouch, legs long, the way up, a breath at the top, the way down, the knees take it.
static func _jump(id: String, notes: String, far: float, high: float, up: Dictionary, top: Dictionary, down: Dictionary, land: Dictionary = {}, more: Dictionary = {}) -> Dictionary:
	var rise: int = more.get("rise", 14)
	var fall: int = more.get("fall", 13)
	var crouch: Dictionary = Kit.mix({"x": 1, "h": 20, "lean": 20, "bow": -3, "r": [-6, -9], "a": 12}, more.get("crouch", {}))
	var off: Dictionary = Kit.mix({"x": 4 + far * 0.04, "h": 32, "lean": 6, "bow": 0, "fa": [3, 31], "ba": [-8, 31]}, more.get("off", {}))
	var x_top: float = far * 0.52
	var x_land: float = far
	var touch: Dictionary = {"x": x_land, "h": 27, "lean": 8, "bow": -1, "f": [x_land + 9, 0], "b": [x_land - 9, 0]}
	var sink: Dictionary = Kit.mix({"x": x_land + 1, "h": 20, "lean": 16, "bow": -3}, land)
	return Kit.seq(id, notes, [
		[6, crouch, "out"], [2, off, "snap", "takeoff"],
		[rise, Kit.mix(Kit.mix({"x": x_top, "h": high, "lean": 0, "bow": 1, "fa": [12, 18], "ba": [-6, 27]}, up), more.get("top_first", {})), "up", "apex"],
		[more.get("hang", 5), top, "io"],
		[fall, Kit.mix(Kit.mix({"x": x_land - far * 0.06, "h": 36, "fa": [9, 28], "ba": [-6, 30]}, down), {}), "down"],
		[2, Kit.mix(touch, {"yaw": down.get("yaw", 0.0), "flip": down.get("flip", 0.0)}), "lin", "land"], [4, sink, "out"], [3, {}],
		[10, Kit.guard(x_land, {"yaw": down.get("yaw", 0.0), "flip": down.get("flip", 0.0), "a": Kit._over_the_top(down.get("a", 10.0), 10.0)})],
	], {"back": false})


static func _jumps(out: Array[Dictionary]) -> void:
	out.append_array([
		_jump("jump_up_1_wyprost", "The long legs stretch all the way before he leaves the ground.", 0, 92, {"r": [4, 8], "a": 80}, {"h": 95, "lean": 4, "fa": [10, 20], "ba": [-4, 26]}, {"r": [0, 0], "a": 30}),
		_jump("jump_up_2_z_wloczni", "The butt pushes off with him.", 0, 96, {"r": [6, 2], "a": 90}, {"h": 99, "lean": 2}, {"r": [0, -4], "a": 36}, {}, {"crouch": {"R": [11, 18], "a": 88}, "off": {"R": [8, 20], "a": 90}}),
		_jump("jump_up_3_kolano", "One knee leads him up.", 0, 92, {"fa": [16, 7], "ba": [-5, 32], "r": [-4, -4], "a": 24}, {"h": 95, "fa": [15, 10], "ba": [-5, 30]}, {"a": 16}),
		_jump("jump_up_4_obrot", "A turn at the top, no hurry in it.", 0, 92, {"yaw": 120, "r": [5, 2], "a": 84}, {"h": 96, "yaw": 260, "fa": [9, 20], "ba": [-5, 26]}, {"yaw": 360, "a": 30, "r": [0, -4]}, {}, {"hang": 7}),
		_jump("jump_up_5_na_palcach", "Quiet: off the toes and back onto them.", 0, 84, {"lean": 0, "fa": [6, 28], "ba": [-5, 30], "a": 16}, {"h": 86}, {"a": 12, "fa": [5, 32], "ba": [-5, 32]}, {"h": 25, "lean": 9, "bow": -2}, {"crouch": {"h": 25, "lean": 10}}),
		_jump("jump_side_1_plaski", "Long and flat.", 118, 66, {"lean": 22, "fa": [16, 14], "ba": [-24, 18], "a": 6}, {"lean": 24, "h": 67}, {"a": 8, "lean": 14, "fa": [16, 24]}, {"h": 19}),
		_jump("jump_side_2_luk", "A high arc.", 92, 102, {"lean": 8, "a": 26}, {"h": 105, "lean": 12}, {"a": 14}),
		_jump("jump_side_3_salto", "A flip with the spear held tight.", 100, 88, {"flip": 120, "bow": -5, "lean": 20, "fa": [13, 9], "ba": [8, 11], "r": [6, -6], "a": 30}, {"flip": 220, "h": 91}, {"flip": 360, "lean": 10, "bow": 0, "a": 14, "r": [-3, -8]}),
		_jump("jump_side_4_bokiem", "Side-on to the way he goes.", 100, 78, {"yaw": 80, "lean": 2, "fa": [13, 20], "ba": [-13, 24], "r": [2, -4], "a": 70}, {"yaw": 90, "h": 80}, {"yaw": 20, "a": 20, "r": [-3, -8]}, {}, {}),
		_jump("jump_side_5_garda", "He is back in the guard before he lands.", 96, 80, {"lean": 12, "a": 12, "r": [-5, -10], "fa": [13, 17], "ba": [-10, 24]}, {"h": 82}, {"lean": 6, "r": [-5, -11], "a": 10}, {"h": 23, "lean": 9}),
	])


static func _more_jumps(out: Array[Dictionary]) -> void:
	var walk := func(id: String, notes: String, phases: Array) -> Dictionary: return Kit.seq(id, notes, phases, {"start": {"h": 31, "lean": 5, "r": [-4, -11], "a": 12, "f": [11, 0], "b": [-11, 2]}, "back": false})
	var end := func(x: float, yaw: float = 0.0) -> Array: return [[2, {"x": x, "h": 27, "lean": 8, "yaw": yaw, "f": [x + 11, 0], "b": [x - 9, 0]}, "lin", "land"], [4, {"h": 21, "lean": 14, "bow": -3}, "out"], [10, Kit.guard(x + 1, {"yaw": yaw, "f": [x + 11, 0], "b": [x - 9, 0]})]]
	out.append_array([
		walk.call("jump_walk_1_przeskok", "A light skip out of the step.", [[4, {"x": 9, "h": 25, "lean": 12, "b": [0, 6]}, "out"], [2, {"x": 14, "h": 32, "ba": [12, 18], "fa": [-3, 32]}, "snap", "takeoff"], [10, {"x": 40, "h": 58, "lean": 8, "fa": [-6, 26], "ba": [14, 20]}, "up", "apex"], [10, {"x": 68, "h": 36, "fa": [11, 28], "ba": [-6, 28]}, "down"]] + end.call(74.0)),
		walk.call("jump_walk_2_kolec", "The butt touches and lifts him.", [[5, {"x": 8, "h": 25, "lean": 10, "R": [15, 18], "a": 74}, "out"], [3, {"x": 14, "h": 33, "R": [8, 22], "a": 88, "fa": [-3, 32], "ba": [12, 20]}, "snap", "takeoff"], [12, {"x": 42, "h": 76, "lean": 2, "r": [2, 0], "a": 50, "fa": [12, 18], "ba": [-6, 26]}, "up", "apex"], [12, {"x": 74, "h": 36, "r": [-3, -8], "a": 16, "fa": [11, 28], "ba": [-6, 28]}, "down"]] + end.call(80.0)),
		walk.call("jump_walk_3_polobrot", "A half turn in the air; he lands facing back.", [[4, {"x": 9, "h": 24, "lean": 12, "b": [0, 6]}, "out"], [2, {"x": 14, "h": 32, "ba": [10, 20], "fa": [-3, 32]}, "snap", "takeoff"], [12, {"x": 42, "h": 68, "yaw": 90, "lean": 2, "r": [4, 0], "a": 60, "fa": [9, 20], "ba": [-6, 26]}, "up", "apex"], [11, {"x": 70, "h": 36, "yaw": 180, "r": [-3, -8], "a": 14, "fa": [9, 28], "ba": [-7, 28]}, "down"]] + end.call(74.0, 180.0)),
		walk.call("jump_walk_4_niski", "Low and quiet.", [[3, {"x": 8, "h": 26, "lean": 14, "b": [0, 5]}, "out"], [2, {"x": 14, "h": 31, "ba": [14, 20], "fa": [-6, 30]}, "snap", "takeoff"], [8, {"x": 38, "h": 43, "lean": 16, "ba": [16, 18], "fa": [-16, 22]}, "up", "apex"], [8, {"x": 60, "h": 32, "fa": [12, 24], "ba": [-10, 24]}, "down"]] + end.call(66.0)),
		walk.call("jump_walk_5_dlugi_krok", "One long step that happens to be in the air.", [[4, {"x": 9, "h": 25, "lean": 14, "b": [0, 6]}, "out"], [2, {"x": 15, "h": 32, "ba": [18, 18], "fa": [-7, 31]}, "snap", "takeoff"], [11, {"x": 52, "h": 54, "lean": 10, "ba": [26, 16], "fa": [-26, 16]}, "up", "apex"], [10, {"x": 88, "h": 34, "ba": [20, 26], "fa": [-16, 24]}, "down"], [2, {"x": 94, "h": 28, "b": [106, 0], "f": [80, 6]}, "lin", "land"], [5, {"x": 102, "h": 26, "f": [94, 4]}, "out"], [10, Kit.guard(108, {"f": [118, 0], "b": [106, 0]})]]),
	])
	var run := func(id: String, notes: String, phases: Array) -> Dictionary: return Kit.seq(id, notes, phases, {"start": RUN, "back": false})
	var slide := func(x: float) -> Array: return [[2, {"x": x, "h": 26, "lean": 4, "f": [x + 16, 0], "b": [x - 8, 0]}, "lin", "land"], [6, {"x": x + 12, "h": 20, "lean": 8, "bow": -3, "f": [x + 28, 0], "b": [x + 1, 0]}, "out"], [12, Kit.guard(x + 15, {"f": [x + 27, 0], "b": [x + 4, 0]})]]
	out.append_array([
		run.call("jump_run_1_plaski", "Very long, very flat.", [[4, {"x": 13, "h": 25, "lean": 22, "b": [6, 10]}, "in"], [2, {"x": 22, "h": 31, "lean": 26, "f": [14, 1], "ba": [16, 18]}, "snap", "takeoff"], [13, {"x": 86, "h": 62, "lean": 28, "fa": [-26, 16], "ba": [18, 16]}, "up", "apex"], [13, {"x": 154, "h": 33, "lean": 14, "fa": [16, 26], "ba": [-12, 24]}, "down"]] + slide.call(162.0)),
		run.call("jump_run_2_tyczka", "A pole vault.", [[4, {"x": 13, "h": 25, "lean": 10, "R": [22, 24], "a": 56, "b": [6, 10]}, "in"], [3, {"x": 22, "h": 32, "lean": 0, "R": [16, 28], "a": 74, "f": [16, 1], "ba": [14, 20]}, "snap", "takeoff"], [11, {"x": 50, "h": 88, "lean": -40, "R": [0, 74], "a": 104, "fa": [26, 2], "ba": [20, 8]}, "up"], [7, {"x": 72, "h": 104, "lean": 0, "r": [2, -4], "a": 70, "fa": [14, 14], "ba": [2, 22]}, "out", "apex"], [15, {"x": 118, "h": 35, "lean": 12, "r": [-3, -8], "a": 16, "fa": [13, 28], "ba": [-8, 28]}, "down"]] + slide.call(124.0)),
		run.call("jump_run_3_wlocznia_prowadzi", "The spear goes ahead and he follows.", [[4, {"x": 13, "h": 25, "lean": 20, "b": [6, 10], "r": [-10, -6], "a": 14}, "in"], [2, {"x": 22, "h": 31, "lean": 30, "f": [14, 1], "ba": [14, 19], "r": [14, 4], "a": 22}, "snap", "takeoff"], [13, {"x": 80, "h": 70, "lean": 42, "r": [17, 6], "a": 4, "fa": [-26, 16], "ba": [-29, 12]}, "up", "apex"], [13, {"x": 142, "h": 34, "lean": 18, "r": [4, -6], "a": -8, "fa": [15, 27], "ba": [-10, 26]}, "down"]] + slide.call(149.0)),
		run.call("jump_run_4_wlocznia_z_tylu", "The spear trails; the chest is open.", [[4, {"x": 13, "h": 25, "lean": 20, "b": [6, 10], "r": [-11, -6], "a": 184, "g": -11}, "in"], [2, {"x": 22, "h": 31, "lean": 16, "f": [14, 1], "ba": [17, 16]}, "snap", "takeoff"], [13, {"x": 80, "h": 72, "lean": -2, "bow": 3, "r": [-14, -4], "a": 196, "fa": [-22, 20], "ba": [20, 14]}, "up", "apex"], [13, {"x": 140, "h": 34, "lean": 12, "bow": 0, "a": 170, "fa": [15, 27], "ba": [-10, 26]}, "down"]] + slide.call(147.0)),
		run.call("jump_run_5_poslizg", "The landing keeps sliding.", [[4, {"x": 13, "h": 25, "lean": 22, "b": [6, 10]}, "in"], [2, {"x": 22, "h": 31, "lean": 22, "f": [14, 1], "ba": [16, 18]}, "snap", "takeoff"], [12, {"x": 76, "h": 60, "lean": 12, "fa": [16, 14], "ba": [8, 18]}, "up", "apex"], [11, {"x": 126, "h": 28, "lean": -8, "fa": [24, 22], "ba": [-6, 24]}, "down"], [2, {"x": 134, "h": 22, "lean": -12, "f": [157, 0], "b": [124, 0]}, "lin", "land"], [15, {"x": 176, "h": 18, "f": [199, 0], "b": [164, 0]}, "out"], [13, Kit.guard(184, {"f": [196, 0], "b": [174, 0]})]]),
	])
	var second := func(id: String, notes: String, load: Dictionary, off: Dictionary, top: Dictionary) -> Dictionary:
		return Kit.seq(id, notes, [[4, Kit.mix({"h": 78, "bow": -3}, load), "out"], [2, Kit.mix({"h": 90, "bow": 0}, off), "snap", "takeoff"], [12, Kit.mix({"x": 8, "h": 128}, top), "up", "apex"], [4, {"h": 129}], [9, Kit.mix(Kit.AIR, {"x": 12, "h": 116, "a": Kit._over_the_top(top.get("a", off.get("a", 10.0)), 10.0), "yaw": top.get("yaw", 0.0), "flip": top.get("flip", 0.0)}), "in"]], {"start": Kit.AIR, "back": false})
	out.append_array([
		second.call("jump_double_1_od_powietrza", "The spear pushes off the air as if it were ground.", {"lean": 12, "r": [8, -6], "a": 84, "fa": [12, 12], "ba": [4, 15]}, {"lean": 0, "r": [6, -14], "a": 90, "fa": [2, 32], "ba": [-6, 32]}, {"lean": 0, "r": [4, 2], "a": 60, "fa": [11, 19], "ba": [-6, 27]}),
		second.call("jump_double_2_pod_stopami", "The shaft turns under his feet and he steps off it.", {"lean": 14, "r": [8, -12], "a": -2, "g": 16, "fa": [10, 10], "ba": [4, 11]}, {"lean": 4, "r": [6, -16], "a": 0, "fa": [6, 31], "ba": [-6, 31]}, {"lean": 0, "r": [2, -4], "a": 170, "fa": [12, 17], "ba": [-6, 26]}),
		second.call("jump_double_3_salto", "A forward flip.", {"lean": 14, "fa": [12, 13], "ba": [4, 17]}, {"lean": 10, "fa": [2, 32], "ba": [-8, 31]}, {"flip": 360, "bow": -4, "lean": 16, "fa": [12, 12], "ba": [5, 15], "a": 20}),
		second.call("jump_double_4_sruba", "A screw round his own axis.", {"lean": 12, "yaw": -40, "r": [6, -6], "a": 80, "fa": [12, 13], "ba": [4, 17]}, {"lean": 0, "r": [5, 2], "a": 88, "fa": [2, 32], "ba": [-5, 32]}, {"yaw": 720, "r": [5, 6], "a": 90, "fa": [3, 31], "ba": [-4, 31]}),
		second.call("jump_double_5_druga_noga", "He simply stretches the other leg, as if there were a step.", {"lean": 10, "fa": [-4, 28], "ba": [14, 11]}, {"lean": 6, "ba": [2, 32], "fa": [-14, 27]}, {"lean": 4, "ba": [-6, 29], "fa": [13, 15]}),
	])


static func _landings(out: Array[Dictionary]) -> void:
	var fall := func(id: String, notes: String, pose: Dictionary, hold: Dictionary, before: Array = []) -> Dictionary:
		return Kit.seq(id, notes, before + [[5, pose, "out"], [8, Kit.mix(hold, {}), "lin"], [8, pose.duplicate(true), "lin"]], {"start": Kit.AIR, "back": false})
	out.append_array([
		fall.call("fast_fall_1_grot", "Point down, he follows it.", {"lean": 10, "r": [9, 6], "a": -88, "g": -11, "fa": [2, 27], "ba": [-8, 29]}, {"lean": 12, "fa": [3, 26]}),
		fall.call("fast_fall_2_waska", "Long and thin.", {"lean": 0, "bow": 0, "r": [3, 13], "a": 90, "g": 13, "fa": [1, 33], "ba": [-3, 33]}, {"lean": 1.5}),
		fall.call("fast_fall_3_drzewce_przy_ciele", "The shaft along the body.", {"lean": 4, "r": [5, -12], "a": 86, "g": 16, "fa": [4, 30], "ba": [-5, 31]}, {"lean": 6}),
		Kit.seq("fast_fall_4_sruba", "A screw downwards.", [[4, {"lean": 4, "r": [7, 6], "a": -86, "g": -11, "yaw": -30, "fa": [3, 29], "ba": [-5, 31]}, "out"], [16, {"yaw": 720}, "lin"], [4, {"yaw": 740}, "out"]], {"start": Kit.AIR, "back": false}),
		fall.call("fast_fall_5_zawis", "He hangs for a breath, then drops.", {"lean": 14, "bow": -2, "r": [4, -10], "a": 14, "fa": [4, 27], "ba": [-10, 28]}, {"lean": 16}, [[4, {"h": 87, "lean": -4, "bow": 2, "fa": [13, 14], "ba": [4, 17], "r": [2, 4], "a": 40}, "out"], [7, {"h": 87.5}]]),
	])
	var drop: Dictionary = {"h": 44, "lean": 8, "bow": -1, "fa": [8, 28], "ba": [-6, 30], "r": [-3, -8], "a": 14}
	var land := func(id: String, notes: String, phases: Array, end_x: float = 0.0) -> Dictionary:
		var all: Array = [[4, {"h": 30, "f": [8, 0], "b": [-8, 0]}, "down", "land"]] + phases
		if all[-1].size() < 5:
			all.append([10, Kit.guard(end_x, {"a": 10})])
		return Kit.seq(id, notes, all, {"start": drop, "back": false})
	out.append_array([
		land.call("land_light_1_palce", "On the toes, hardly a sound.", [[4, {"h": 26, "lean": 9, "bow": -2}, "out"]]),
		land.call("land_light_2_noga_za_noga", "One foot, then the other.", [[3, {"h": 28, "lean": 10, "b": [-8, 6]}, "out"], [4, {"x": 6, "h": 25, "lean": 12, "b": [18, 0], "f": [8, 0]}, "out"], [10, Kit.guard(12, {"f": [21, 0], "b": [8, 0]})]], 12),
		land.call("land_light_3_kolec", "The butt touches first and steadies him.", [[4, {"h": 25, "lean": 8, "bow": -2, "R": [12, 17], "a": 88}, "out"], [4, {"h": 26}]]),
		land.call("land_light_4_z_krokiem", "The landing is already a step forward.", [[3, {"x": 6, "h": 26, "lean": 14}, "out"], [5, {"x": 18, "h": 27, "lean": 10, "b": [28, 0]}, "lin"], [5, {"x": 30, "h": 28, "f": [41, 0]}, "lin"], [8, Kit.guard(33, {"f": [41, 0], "b": [26, 0]})]], 33),
		land.call("land_light_5_postawa", "Straight into the guard.", [[4, {"h": 25, "lean": 8, "r": [-5, -11], "a": 9}, "out"]]),
		land.call("land_heavy_1_przysiad", "A deep squat takes the weight.", [[4, {"h": 17, "lean": 26, "bow": -4, "f": [13, 0], "b": [-13, 0], "r": [2, -8], "a": 6}, "out"], [9, {"h": 17.6}], [8, {"h": 24, "lean": 14}]]),
		land.call("land_heavy_2_kolano", "Down onto one knee.", [[4, {"h": 17, "lean": 20, "bow": -4, "f": [15, 0], "b": [-17, 3], "r": [2, -8], "a": 10}, "out"], [10, {"h": 17, "head": 4}], [9, {"h": 25, "lean": 12, "head": 0}]]),
		land.call("land_heavy_3_kolec", "The butt strikes the ground with him.", [[3, {"h": 19, "lean": 18, "bow": -4, "f": [14, 0], "b": [-14, 0], "R": [14, 17], "a": 90}, "snap"], [4, {"h": 17, "ring": 1.5}, "out"], [9, {}], [8, {"h": 26, "lean": 6, "R": [10, 24]}]]),
		land.call("land_heavy_4_dobieg", "Too much speed: two steps to use it up.", [[3, {"x": 8, "h": 19, "lean": 28, "bow": -3}, "out"], [6, {"x": 24, "h": 23, "lean": 24, "b": [36, 0]}, "lin"], [6, {"x": 40, "h": 24, "lean": 14, "f": [52, 0]}, "out"], [11, Kit.guard(43, {"f": [52, 0], "b": [34, 0]})]], 43),
		land.call("land_heavy_5_dlon", "One hand on the ground, the spear held out behind.", [[4, {"h": 15, "lean": 42, "bow": -3, "f": [13, 0], "b": [-16, 1], "r": [-13, 2], "a": 24, "L": [20, 1], "head": -4}, "out"], [10, {"h": 15.4, "head": -10}], [8, {"h": 25, "lean": 18, "grip": true, "r": [-5, -8]}]]),
		Kit.seq("platform_drop_1_prosto", "He slips straight down.", [[4, {"h": 26, "lean": 6, "bow": -2}, "out"], [3, {"h": 20, "fa": [5, 28], "ba": [-5, 29], "r": [3, 6], "a": 80}, "in", "takeoff"], [10, {"h": -46, "fa": [3, 31], "ba": [-5, 32]}, "in"], [4, {"h": -76}, "lin"]], {"back": false}),
		Kit.seq("platform_drop_2_krok_w_tyl", "A step back off the edge.", [[5, {"x": -8, "h": 29, "b": [-24, 2], "lean": 2}], [4, {"x": -18, "h": 27, "f": [-10, 2], "ba": [-6, 31]}, "in", "takeoff"], [10, {"x": -22, "h": -40, "lean": 8, "fa": [8, 26], "ba": [-6, 30]}, "in"], [4, {"h": -72}, "lin"]], {"back": false}),
		Kit.seq("platform_drop_3_kucniecie", "He crouches and lets go.", [[6, {"h": 16, "lean": 18, "bow": -3, "f": [11, 0], "b": [-12, 0]}, "out"], [3, {}], [9, {"h": -40, "lean": 8, "bow": 0, "fa": [7, 25], "ba": [-6, 29]}, "in", "takeoff"], [4, {"h": -74}, "lin"]], {"back": false}),
		Kit.seq("platform_drop_4_wokol_wloczni", "Round the spear and down.", [[5, {"h": 28, "R": [10, 26], "a": 88, "lean": 0}, "out"], [6, {"x": 6, "h": 22, "yaw": 150, "fa": [8, 24], "ba": [-6, 28]}, "in", "takeoff"], [10, {"x": 8, "h": -46, "yaw": 360, "r": [4, 2], "a": 80}, "in"], [4, {"h": -76}, "lin"]], {"back": false}),
		Kit.seq("platform_drop_5_zwis", "He hangs from the shaft laid across the gap, then lets it follow.", [[5, {"h": 17, "lean": 16, "bow": -3, "r": [6, -6], "a": 0, "g": 15}, "out"], [6, {"x": 2, "h": -32, "lean": 0, "bow": 0, "r": [2, 21], "a": 0, "fa": [3, 32], "ba": [-4, 32]}, "out", "takeoff"], [9, {"h": -33, "fa": [6, 31], "ba": [0, 32]}], [8, {"h": -78, "r": [3, 14], "a": 40}, "in"]], {"back": false}),
	])
	for clip: Dictionary in out.slice(out.size() - 5):
		_raise(clip, PLATFORM)


## Puts a clip that starts on the ground onto a platform [param up] pixels high.
static func _raise(clip: Dictionary, up: float) -> void:
	clip["start"] = Kit.mix(Kit.GUARD, {})
	for state: Dictionary in [clip["start"]] + clip["keys"].map(func(k: Array) -> Dictionary: return k[1]):
		if state.has("h"):
			state["h"] = state["h"] + up
		for name: String in ["f", "b", "R", "L", "W"]:
			if state.has(name):
				state[name] = [state[name][0], state[name][1] + up]
