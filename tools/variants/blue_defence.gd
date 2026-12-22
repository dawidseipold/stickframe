extends RefCounted
## Blue's blocks and hit reactions (#231): nineteen slots, five ways each, no effects (storyboards
## approved by Dawid 2026-12-22). A block is up within 4 ticks; a hit throws him at once and the way
## back is slow. The opponent stands to his right. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
## Lying on his back, head away from the opponent.
const LYING: Dictionary = {"h": 5.0, "lean": -84.0, "bow": 0.0, "head": 4.0, "fa": [29, 1], "ba": [25, -3], "r": [-6, -5], "a": 178.0, "l": [-4, -5]}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_blocks(out)
	_air_blocks(out)
	_hits(out)
	_broken(out)
	_getting_up(out)
	_weak(out)
	return out


static func _blocks(out: Array[Dictionary]) -> void:
	# Direction: name, where the hands go, the shaft's angle, how the body answers.
	var ways: Array = [
		["side", [13, 0], 88.0, {"lean": 4, "h": 27}],
		["diag", [12, 9], 142.0, {"lean": -3, "h": 26}],
		["up", [3, 19], 178.0, {"lean": -2, "h": 25, "head": -4}],
	]
	for way: Array in ways:
		var name: String = way[0]
		var hands: Array = way[1]
		var a: float = way[2]
		var body: Dictionary = way[3]
		var g: float = 16.0 if name != "up" else -16.0
		var shield: Dictionary = Kit.mix(body, {"r": hands, "a": a, "g": g, "f": [12, 0], "b": [-12, 0], "bow": -1})
		var low: float = body["h"]
		out.append_array([
			Kit.seq("block_%s_1_w_poprzek" % name, "The shaft across the blow, both hands wide.", [[4, shield, "snap"], [3, {"x": -3, "h": low - 3, "ring": 2.0}, "hit"], [8, {"h": low - 2}], [4, {"x": -2, "h": low}]], {"back": 10}),
			Kit.seq("block_%s_2_zbicie" % name, "He beats the blow aside.", [[4, Kit.mix(shield, {"r": [hands[0] - 5, hands[1] - 2]}), "snap"], [3, {"r": [hands[0] + 3, hands[1] + 1], "a": a + (-46.0 if name != "up" else 34.0), "x": 2}, "hit"], [6, {"ring": 1.5}, "out"], [4, {}]], {"back": 10}),
			Kit.seq("block_%s_3_kolec" % name, "The butt goes into the ground and the shaft stands for him.", [[4, {"h": low - 3, "lean": 12 if name == "side" else 4, "R": [14 if name == "side" else 11, 18], "a": 92.0 if name == "side" else (74.0 if name == "diag" else 66.0), "g": 19, "f": [13, 0], "b": [-14, 0]}, "snap"], [3, {"x": -2, "h": low - 5, "ring": 1.5}, "hit"], [9, {"h": low - 4}], [4, {"h": low}]], {"back": 11}),
			Kit.seq("block_%s_4_pozny" % name, "Late: it holds, but throws him far back.", [[3, Kit.mix(shield, {"r": [hands[0] - 6, hands[1] - 3]}), "snap"], [3, {"x": -14, "h": low - 4, "lean": -10, "r": [hands[0] - 8, hands[1] - 2], "f": [2, 0], "b": [-30, 0], "ring": 2.5}, "hit"], [10, {"x": -26, "f": [-10, 0], "b": [-42, 0], "h": low - 5, "lean": 4}, "out"], [6, {}], [11, Kit.guard(-28, {"a": Kit._over_the_top(a, 10.0)})]], {"back": false}),
			Kit.seq("block_%s_5_ledwie" % name, "Hardly a movement of the hands, exactly enough.", [[4, {"r": [hands[0] * 0.6, hands[1] * 0.8 - 2.0], "a": a, "g": 13, "h": 30, "lean": 2}, "snap"], [2, {"h": 29, "ring": 1.0}, "hit"], [6, {}]], {"back": 10}),
		])


static func _air_blocks(out: Array[Dictionary]) -> void:
	var ways: Array = [
		["side", [13, 0], 88.0], ["diag_up", [12, 9], 142.0], ["up", [3, 19], 178.0], ["diag_down", [12, -8], 40.0], ["down", [8, -13], 4.0],
	]
	for way: Array in ways:
		var name: String = way[0]
		var hands: Array = way[1]
		var a: float = way[2]
		var g: float = 16.0 if name != "up" else -16.0
		var up: bool = name == "up"
		# Where the blow pushes him: away from its direction.
		var push: Vector2 = -Vector2(hands[0], hands[1]).normalized()
		var shield: Dictionary = {"r": hands, "a": a, "g": g, "lean": 2, "bow": -1, "fa": [11, 18], "ba": [0, 24]}
		var opts: Dictionary = {"start": Kit.AIR, "back": 9}
		var top: float = Kit.AIR["h"]
		out.append_array([
			Kit.seq("block_air_%s_1_w_poprzek" % name, "The shaft across the blow.", [[4, shield, "snap"], [3, {"x": push.x * 4, "h": top + push.y * 4, "ring": 2.0}, "hit"], [7, {}]], opts),
			Kit.seq("block_air_%s_2_zbicie" % name, "He beats it aside and lets it turn him.", [[4, shield, "snap"], [3, {"a": a + (-44.0 if not up else 34.0), "yaw": -30}, "hit"], [10, {"yaw": -360, "r": [4, -4]}, "out"]], opts),
			Kit.seq("block_air_%s_3_zwarty" % name, "Everything behind the shaft, knees and all.", [[4, Kit.mix(shield, {"lean": 16, "bow": -5, "r": [hands[0] * 0.75, hands[1] * 0.75], "fa": [13, 9], "ba": [8, 11]}), "snap"], [3, {"x": push.x * 3, "h": top + push.y * 3, "ring": 1.5}, "hit"], [8, {}]], opts),
			Kit.seq("block_air_%s_4_odrzut" % name, "It holds, and sends him flying back.", [[3, shield, "snap"], [3, {"x": push.x * 14, "h": top + push.y * 10, "lean": 24, "bow": -3, "fa": [22, 14], "ba": [16, 19], "ring": 2.5}, "hit"], [10, {"x": push.x * 34, "h": top + push.y * 18, "lean": 14}, "out"], [10, Kit.mix(Kit.AIR, {"x": push.x * 38, "h": top + push.y * 18, "a": Kit._over_the_top(a, 10.0)})]], {"start": Kit.AIR, "back": false}),
			Kit.seq("block_air_%s_5_mlynek" % name, "The spear turns in front of him like a shield.", [[4, Kit.mix(shield, {"g": 7, "a": a}), "snap"], [6, {"a": a + 200.0}, "lin"], [6, {"a": a + 400.0}, "hit"], [6, {"a": a + 520.0}, "out"]], opts),
		])


static func _hits(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("hit_light_1_glowa", "The head goes back, the feet stay.", [[2, {"x": -3, "lean": -14, "bow": 3, "head": -26, "r": [-2, -8], "a": 22}, "hit"], [4, {"lean": -16, "head": -20}, "out"], [5, {"lean": 0, "head": 6, "h": 28}]], {"back": 8}),
		Kit.seq("hit_light_2_bark", "The shoulder turns with the blow.", [[2, {"x": -3, "lean": -6, "yaw": -50, "head": -8, "r": [-8, -8], "a": 30}, "hit"], [4, {"yaw": -62}, "out"], [5, {"yaw": -20, "h": 28}]], {"back": 8}),
		Kit.seq("hit_light_3_pas", "He folds round the blow.", [[2, {"x": -5, "h": 27, "lean": 34, "bow": -5, "head": 18, "r": [2, -10], "a": -4}, "hit"], [4, {"x": -7, "lean": 38}, "out"], [5, {"lean": 16, "head": 4}]], {"back": 8}),
		Kit.seq("hit_light_4_pol_kroku", "Half a step back.", [[2, {"x": -6, "lean": -10, "head": -14, "a": 20, "b": [-22, 0]}, "hit"], [5, {"x": -14, "f": [-3, 0], "lean": -4, "h": 28}, "out"], [8, Kit.guard(-13, {"f": [-3, 0], "b": [-22, 0]})]], {"back": false}),
		Kit.seq("hit_light_5_noga", "The front leg is knocked away and he catches himself.", [[2, {"h": 24, "lean": 16, "f": [-2, 5], "head": 8, "r": [2, -8], "a": 4}, "hit"], [4, {"h": 21, "lean": 20, "f": [2, 2]}, "out"], [5, {"h": 26, "f": [10, 0], "lean": 10}]], {"back": 8}),
		Kit.seq("hit_heavy_1_zatoczenie", "Thrown back, three staggering steps.", [[2, {"x": -8, "h": 29, "lean": -26, "bow": 4, "head": -24, "r": [4, 2], "a": 50, "f": [4, 4], "b": [-22, 0]}, "hit"], [6, {"x": -26, "h": 26, "lean": -22, "f": [-34, 0], "b": [-22, 3]}, "lin"], [7, {"x": -42, "h": 25, "lean": -12, "b": [-54, 0], "f": [-34, 0], "r": [0, -4], "a": 30}, "out"], [8, {"x": -46, "h": 23, "lean": 14, "bow": -3, "head": 6}, "out"], [6, {}], [12, Kit.guard(-44, {"f": [-34, 0], "b": [-54, 0]})]], {"back": false}),
		Kit.seq("hit_heavy_2_zgiecie", "Folded in half, he slides on both feet.", [[2, {"x": -8, "h": 25, "lean": 52, "bow": -6, "head": 24, "r": [6, -8], "a": -4, "f": [6, 0], "b": [-16, 0]}, "hit"], [12, {"x": -40, "f": [-24, 0], "b": [-48, 0], "h": 23}, "out"], [8, {"h": 22, "head": 30}], [14, Kit.guard(-36, {"f": [-25, 0], "b": [-47, 0]})]], {"back": false}),
		Kit.seq("hit_heavy_3_obrot", "The blow spins him round.", [[2, {"x": -6, "yaw": -70, "lean": -12, "head": -16, "r": [10, 0], "a": 20}, "hit"], [8, {"x": -20, "h": 26, "yaw": -240, "lean": 6, "f": [-12, 0], "b": [-30, 2]}, "lin"], [6, {"x": -28, "h": 22, "yaw": -360, "lean": 18, "bow": -3, "f": [-14, 0], "b": [-42, 0], "r": [2, -8], "a": 4}, "out"], [6, {}], [12, Kit.guard(-28, {"yaw": -360, "f": [-17, 0], "b": [-38, 0]})]], {"back": false}),
		Kit.seq("hit_heavy_4_kolano", "Down onto one knee.", [[2, {"x": -6, "h": 28, "lean": -18, "bow": 3, "head": -20, "a": 30, "b": [-20, 0]}, "hit"], [7, {"x": -14, "h": 17, "lean": 26, "bow": -4, "head": 20, "f": [0, 0], "b": [-31, 3], "r": [4, -10], "a": -2}, "in"], [4, {"h": 16.5, "ring": 1.5}, "out"], [10, {"head": 24}], [9, {"h": 25, "lean": 12, "head": 4}], [8, Kit.guard(-11, {"f": [0, 0], "b": [-22, 0]})]], {"back": false}),
		Kit.seq("hit_heavy_5_wlocznia_ratuje", "He is falling, and the spear catches him.", [[2, {"x": -8, "h": 28, "lean": -24, "bow": 3, "head": -20, "r": [6, 0], "a": 60, "f": [4, 4]}, "hit"], [6, {"x": -22, "h": 22, "lean": -30, "f": [0, 0], "b": [-22, 0], "R": [-20, 18], "a": 74, "g": 15}, "in"], [5, {"x": -26, "h": 20, "lean": -26, "R": [-18, 17], "a": 70, "ring": 1.0}, "out"], [8, {}], [8, {"x": -20, "h": 26, "lean": 0, "head": 0, "f": [-8, 0], "R": [-10, 20], "a": 80}], [10, Kit.guard(-18, {"f": [-8, 0], "b": [-26, 0]})]], {"back": false}),
	])
	var air := func(id: String, notes: String, hit: Dictionary, on: Dictionary, then: Dictionary) -> Dictionary:
		return Kit.seq(id, notes, [[2, Kit.mix({"x": -6}, hit), "hit"], [10, Kit.mix({"x": -30, "h": 88}, on), "out"], [12, Kit.mix({"x": -48, "h": 80}, then)]], {"start": Kit.AIR, "back": false})
	out.append_array([
		air.call("hit_air_1_plecami", "Thrown onto his back in the air.", {"lean": -40, "bow": 5, "head": -24, "fa": [22, 14], "ba": [16, 20], "r": [6, 4], "a": 40}, {"lean": -66, "fa": [28, 8], "ba": [24, 14], "r": [8, 8], "a": 70}, {"lean": -78, "head": -10}),
		air.call("hit_air_2_wpol", "Folded over the blow.", {"lean": 56, "bow": -6, "head": 26, "fa": [20, 14], "ba": [14, 20], "r": [12, -6], "a": -20}, {"lean": 66, "fa": [24, 12], "ba": [18, 18]}, {"lean": 50, "head": 18}),
		air.call("hit_air_3_obrot", "He turns with it.", {"yaw": -60, "lean": -12, "head": -14, "fa": [12, 20], "ba": [-10, 24], "r": [10, 4], "a": 30}, {"yaw": -300, "lean": 10}, {"yaw": -400, "lean": -10, "a": 60}),
		air.call("hit_air_4_glowa_w_dol", "Head over heels, and he stays upside down.", {"flip": -40, "lean": -10, "head": -16, "fa": [14, 18], "ba": [4, 24], "r": [8, 6], "a": 30}, {"flip": -150, "bow": 3, "fa": [12, 20], "ba": [-10, 22]}, {"flip": -196, "head": 0}),
		air.call("hit_air_5_bezwladny", "Loose limbs, the spear almost out of his hand.", {"lean": -20, "bow": 4, "head": -26, "fa": [8, 26], "ba": [-6, 29], "r": [13, 6], "a": 80, "l": [10, 14]}, {"lean": -34, "fa": [16, 24], "ba": [6, 28], "r": [16, 10], "l": [14, 16], "a": 120}, {"lean": -44, "head": -12, "fa": [12, 27], "ba": [2, 30], "l": [8, 20]}),
	])


## [param at] shifts a lying pose along the ground.
static func _lie(at: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(LYING, {"x": at}), more)


static func _broken(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("guard_break_1_kolana", "The arms fly open and he sinks to his knees.", [[2, {"x": -6, "h": 29, "lean": -20, "bow": 4, "head": -18, "r": [2, 18], "a": 100, "l": [10, 14]}, "hit"], [6, {"x": -10, "lean": -10, "h": 26}, "out"], [8, {"x": -8, "h": 17, "lean": 14, "bow": -4, "head": 22, "f": [-6, 1], "b": [-26, 3], "r": [8, -14], "a": -8, "l": [4, -20]}, "in"], [4, {"h": 16.5}, "out"], [26, {"h": 17, "head": 26}], [14, {"x": -4, "h": 25, "lean": 12, "head": 4, "f": [9, 0], "b": [-16, 0], "grip": true, "r": [-2, -10], "a": 4}]], {"back": 10}),
		Kit.seq("guard_break_2_plecy", "A long fall onto his back.", [[2, {"x": -8, "h": 30, "lean": -28, "bow": 5, "head": -20, "r": [4, 16], "a": 110, "l": [10, 14]}, "hit"], [9, {"x": -26, "h": 19, "lean": -58, "fa": [22, 14], "ba": [16, 14], "a": 150}, "in"], [3, _lie(-34, {"h": 5, "a": 172}), "lin", "land"], [3, _lie(-36, {"h": 8, "lean": -76, "fa": [28, 2], "ba": [24, 0]}), "out"], [4, _lie(-38), "in"], [22, {"head": 6}]], {"back": false}),
		Kit.seq("guard_break_3_obrot", "He is spun round and falls out of the turn.", [[2, {"x": -6, "yaw": -70, "lean": -14, "head": -16, "r": [10, 8], "a": 60, "l": [6, 12]}, "hit"], [8, {"x": -20, "h": 25, "yaw": -250, "lean": 12, "f": [-10, 0], "b": [-32, 3]}, "lin"], [7, {"x": -30, "h": 14, "yaw": -360, "lean": 50, "fa": [-14, 10], "ba": [-24, 9], "r": [14, -8], "a": 4}, "in"], [3, {"x": -34, "h": 5, "lean": 84, "bow": 0, "fa": [-32, 3], "ba": [-32, 4], "r": [18, 4], "a": 2, "l": [12, 8], "head": -10}, "lin", "land"], [22, {"h": 4.6}]], {"back": false}),
		Kit.seq("guard_break_4_po_wloczni", "He slides down along his own spear.", [[2, {"x": -4, "h": 29, "lean": -14, "bow": 3, "head": -16, "r": [8, 10], "a": 90, "g": 12}, "hit"], [6, {"x": -4, "h": 27, "lean": 6, "R": [11, 34], "a": 90}, "out"], [18, {"h": 17, "lean": 22, "bow": -4, "head": 20, "f": [8, 1], "b": [-21, 3], "R": [12, 30], "a": 88}], [24, {"h": 16.5, "head": 26}], [12, {"h": 26, "lean": 8, "head": 2, "R": [10, 30], "f": [9, 0], "b": [-14, 0]}]], {"back": 10}),
		Kit.seq("guard_break_5_trzy_kroki", "Three steps back, and the third does not hold.", [[2, {"x": -6, "h": 29, "lean": -22, "bow": 4, "head": -18, "r": [4, 14], "a": 80, "l": [10, 12], "f": [2, 3]}, "hit"], [5, {"x": -20, "h": 28, "lean": -18, "f": [-30, 0], "b": [-9, 4]}, "lin"], [6, {"x": -36, "h": 27, "b": [-46, 0], "f": [-30, 3]}, "lin"], [6, {"x": -50, "h": 25, "lean": -26, "f": [-62, 0], "b": [-46, 2]}, "lin"], [6, {"x": -62, "h": 12, "lean": -40, "fa": [24, 8], "ba": [16, 11], "a": 140}, "in"], [3, {"x": -66, "h": 6, "lean": -28, "fa": [29, 4], "ba": [24, 4], "L": [-16, 2], "r": [4, -10], "a": 20, "head": 10}, "lin", "land"], [22, {"head": 18}]], {"back": false}),
	])
	var fall := func(id: String, notes: String, phases: Array) -> Dictionary: return Kit.seq(id, notes, phases, {"start": Kit.AIR, "back": false})
	out.append_array([
		fall.call("guard_break_air_1_bezwladnie", "Every limb loose, all the way down.", [[2, {"x": -6, "lean": -20, "bow": 4, "head": -20, "r": [6, 16], "a": 100, "l": [10, 14]}, "hit"], [6, {"x": -18, "h": 88, "lean": -30, "fa": [12, 26], "ba": [2, 30]}, "out"], [14, {"x": -34, "h": 14, "lean": -62, "fa": [22, -12], "ba": [16, -8], "r": [4, 20], "l": [8, 20], "a": 120}, "in"], [2, _lie(-36), "lin", "land"], [3, {"h": 9, "fa": [28, 2]}, "out"], [4, _lie(-39), "in"], [18, {"head": 6}]]),
		fall.call("guard_break_air_2_koziolek", "He tumbles over himself.", [[2, {"x": -6, "flip": -30, "lean": -10, "head": -16, "r": [6, 12], "a": 80, "l": [8, 10]}, "hit"], [8, {"x": -22, "h": 90, "flip": -180, "bow": -4, "fa": [16, 16], "ba": [8, 20]}, "lin"], [12, {"x": -42, "h": 20, "flip": -340, "lean": -30, "fa": [22, 10], "ba": [16, 14], "a": 120}, "in"], [3, _lie(-46, {"flip": -360}), "lin", "land"], [3, {"h": 8}, "out"], [4, _lie(-50, {"flip": -360}), "in"], [18, {"head": 6}]]),
		fall.call("guard_break_air_3_plecami", "Straight onto his back.", [[2, {"x": -6, "lean": -44, "bow": 5, "head": -22, "fa": [22, 12], "ba": [16, 18], "r": [6, 14], "a": 90, "l": [10, 12]}, "hit"], [16, {"x": -28, "h": 16, "lean": -82, "fa": [27, -8], "ba": [22, -12], "r": [6, 18], "l": [6, 20], "a": 110}, "in"], [2, _lie(-30), "lin", "land"], [3, {"h": 9, "lean": -78}, "out"], [4, _lie(-33), "in"], [18, {"head": 6}]]),
		fall.call("guard_break_air_4_wlocznia_ciagnie", "The heavy spear pulls him down after it.", [[2, {"x": -4, "lean": -10, "bow": 3, "head": -14, "r": [8, 12], "a": 70}, "hit"], [8, {"x": -8, "h": 82, "lean": 40, "r": [14, -10], "a": -50, "fa": [-16, 24], "ba": [-24, 20], "head": 10}], [10, {"x": 4, "h": 24, "lean": 74, "r": [18, -2], "a": -12, "fa": [-24, 0], "ba": [-29, -6]}, "in"], [3, {"x": 8, "h": 5, "lean": 86, "bow": 0, "a": 0, "fa": [-32, 3], "ba": [-32, 4], "r": [18, 5], "l": [12, 9], "head": -10}, "lin", "land"], [20, {"h": 4.6}]]),
		fall.call("guard_break_air_5_od_ziemi", "He hits the ground and bounces once.", [[2, {"x": -6, "lean": -30, "bow": 4, "head": -20, "r": [6, 14], "a": 90, "l": [10, 12]}, "hit"], [11, {"x": -24, "h": 12, "lean": -76, "fa": [24, -6], "ba": [20, -10], "a": 130}, "in"], [2, _lie(-28), "lin", "land"], [6, {"x": -40, "h": 26, "lean": -60, "fa": [18, 14], "ba": [10, 18], "r": [8, 10], "l": [10, 10]}, "out"], [6, _lie(-54), "in", "land"], [3, {"h": 7}, "out"], [18, _lie(-57)]]),
	])


static func _getting_up(out: Array[Dictionary]) -> void:
	var down: Dictionary = {"start": Kit.mix(LYING, {"grip": false}), "back": false}
	var up := func(x: float, more: Dictionary = {}) -> Array: return [9, Kit.guard(x, more)]
	out.append_array([
		Kit.seq("get_up_fast_1_bark", "Over the shoulder and onto his feet.", [[4, {"fa": [18, -14], "ba": [12, -18], "bow": -6, "head": 16, "h": 9}, "out"], [7, {"x": -26, "h": 32, "lean": 24, "bow": -6, "flip": -190, "fa": [13, 10], "ba": [8, 12], "r": [8, -8], "a": -14}, "lin"], [6, {"x": -46, "h": 17, "flip": -360, "lean": 22, "bow": -4, "f": [-34, 0], "b": [-58, 1], "r": [2, -9], "a": -354, "grip": true}, "lin"], up.call(-44, {"flip": -360, "a": -350})], down),
		Kit.seq("get_up_fast_2_wlocznia", "The butt goes down behind his head and he levers himself up.", [[5, {"fa": [16, 6], "ba": [12, 8], "h": 8, "lean": -60, "R": [-20, 20], "a": 100, "L": [-20, 34]}, "out"], [6, {"x": 2, "h": 20, "lean": -24, "f": [14, 0], "b": [4, 0], "R": [-14, 20], "a": 80, "grip": true, "g": 14, "bow": 0, "head": 0}, "in"], [6, {"x": 6, "h": 28, "lean": 4, "R": [-6, 28], "a": 60, "f": [15, 0], "b": [-4, 0]}, "out"], up.call(6, {"f": [15, 0], "b": [-4, 0]})], down),
		Kit.seq("get_up_fast_3_dlon", "One hand under him and the legs pass beneath.", [[4, {"h": 10, "lean": -46, "L": [-19, 1], "fa": [22, 6], "ba": [14, 9]}, "out"], [5, {"x": -4, "h": 17, "lean": -24, "L": [-18, 1], "fa": [16, 14], "ba": [-6, 16]}, "lin"], [6, {"x": -6, "h": 19, "lean": 26, "bow": -3, "f": [6, 0], "b": [-22, 0], "r": [-6, -8], "a": 10, "grip": true, "head": 0}, "lin"], up.call(-6, {"f": [5, 0], "b": [-17, 0]})], Kit.mix(down, {})),
		Kit.seq("get_up_fast_4_nogi", "The legs whip him straight onto his feet.", [[5, {"x": -4, "h": 13, "fa": [2, -30], "ba": [-6, -28], "bow": -6, "head": 14, "L": [-22, 1]}, "out"], [2, {}], [5, {"x": 4, "h": 30, "lean": -46, "bow": 6, "fa": [14, 24], "ba": [8, 28], "l": [-8, 8], "head": -10, "r": [-4, 4], "a": 150}, "snap", "takeoff"], [5, {"x": 12, "h": 20, "lean": 14, "bow": -4, "f": [22, 0], "b": [4, 0], "head": 0, "r": [-2, -8], "a": 20, "grip": true}, "lin", "land"], up.call(12, {"f": [22, 0], "b": [3, 0]})], down),
		Kit.seq("get_up_fast_5_kleku", "Up through one knee.", [[6, {"x": -2, "h": 14, "lean": -10, "L": [-14, 3], "f": [14, 0], "b": [2, 3], "head": 6}, "out"], [6, {"x": -2, "h": 17, "lean": 16, "bow": -3, "f": [12, 0], "b": [-19, 3], "r": [2, -8], "a": 14, "grip": true}, "lin"], [3, {}], up.call(1, {"f": [12, 0], "b": [-8, 0]})], down),
		Kit.seq("get_up_slow_1_po_drzewcu", "Hand over hand up the shaft.", [[14, {"h": 9, "lean": -46, "L": [-18, 2], "fa": [25, 5], "ba": [16, 7], "head": 14}], [14, {"x": 2, "h": 14, "lean": 8, "f": [16, 0], "b": [2, 3], "R": [13, 18], "a": 92, "L": [13, 26], "head": 12}], [10, {"h": 17, "lean": 12, "L": [13, 40], "b": [-15, 3]}], [8, {"R": [12, 32]}], [16, {"x": 4, "h": 28, "lean": 6, "L": [10, 52], "R": [10, 34], "a": 90, "b": [-6, 0], "f": [14, 0], "head": 4}], [16, Kit.guard(4, {"f": [14, 0], "b": [-5, 0]})]], down),
		Kit.seq("get_up_slow_2_czworaka", "Onto all fours, then a knee, then up.", [[14, {"x": 0, "h": 12, "yaw": 90, "lean": -20, "fa": [14, 8], "ba": [10, 9], "head": 10}], [12, {"x": 0, "h": 16, "yaw": 0, "lean": 72, "bow": -3, "f": [-20, 2], "b": [-24, 2], "L": [22, 1], "R": [16, 3], "a": 0, "head": 16}], [12, {"head": 22, "h": 15.5}], [12, {"x": 2, "h": 17, "lean": 24, "f": [15, 0], "b": [-16, 3], "r": [2, -9], "a": 12, "L": [14, 22]}], [16, {"h": 27, "lean": 12, "b": [-8, 0], "head": 6, "grip": true}], [12, Kit.guard(3, {"f": [15, 0], "b": [-7, 0]})]], down),
		Kit.seq("get_up_slow_3_siada", "He sits up, waits, and only then stands.", [[14, {"h": 7, "lean": -8, "bow": -3, "fa": [27, 4], "ba": [22, 4], "r": [7, -3], "a": 8, "g": -12, "l": [8, -10], "head": 14}], [24, {"head": 20, "lean": -5}], [12, {"x": 8, "h": 16, "lean": 26, "f": [18, 0], "b": [2, 3], "L": [14, 12], "head": 8}], [15, {"x": 9, "h": 28, "lean": 8, "head": 0, "grip": true, "r": [-2, -10], "f": [18, 0], "b": [0, 0]}], [10, Kit.guard(9, {"f": [18, 0], "b": [0, 0]})]], down),
		Kit.seq("get_up_slow_4_zatacza", "Up too early: he sways before he stands.", [[12, {"h": 10, "lean": -30, "L": [-17, 2], "fa": [22, 5], "ba": [12, 8], "head": 10}], [12, {"x": 4, "h": 24, "lean": 20, "f": [14, 0], "b": [-4, 0], "l": [8, -10], "r": [2, -10], "a": 4}], [9, {"x": -6, "h": 28, "lean": -12, "f": [2, 2], "b": [-16, 0], "head": -8, "a": 30}], [9, {"x": 6, "h": 26, "lean": 16, "f": [18, 0], "b": [-8, 0], "head": 10, "a": 2}], [9, {"x": 2, "h": 28, "lean": 0, "head": 0}], [12, Kit.guard(5, {"f": [15, 0], "b": [-6, 0]})]], down),
		Kit.seq("get_up_slow_5_uklon", "Calmly to his feet, and a bow to the one who put him down.", [[14, {"h": 10, "lean": -30, "L": [-17, 2], "fa": [22, 5], "ba": [12, 8], "head": 10}], [14, {"x": 2, "h": 17, "lean": 10, "f": [14, 0], "b": [-15, 3], "R": [11, 26], "a": 90, "grip": true, "g": 13, "head": 4}], [15, {"x": 5, "h": 31, "lean": 0, "bow": 0, "head": 0, "f": [12, 0], "b": [0, 0], "R": [7, 32], "a": 88}], [12, {"lean": 40, "bow": -4, "head": 12, "r": [0, -14], "a": 70}, "out"], [12, {}], [14, Kit.guard(4, {"f": [13, 0], "b": [-5, 0]})]], down),
	])
	# Thrown at a wall behind him (its face at x -40), off it again.
	var fly: Dictionary = {"start": {"h": 62, "lean": -34, "bow": 3, "head": -14, "fa": [24, 12], "ba": [18, 18], "r": [6, 6], "a": 50}, "back": false, "wall_x": -40.0}
	out.append_array([
		Kit.seq("wall_bounce_1_plecami", "Flat onto the wall with his back, then down onto his feet.", [[5, {"x": -30, "lean": -20}, "lin"], [2, {"x": -36, "h": 60, "lean": 0, "bow": 0, "head": 6, "fa": [8, 28], "ba": [-1, 30], "r": [12, 6], "a": 40}, "hit"], [4, {"head": 14}, "out"], [10, {"x": -24, "h": 28, "lean": 24, "bow": -4, "fa": [6, 26], "ba": [-4, 27], "r": [6, -8], "a": 10}, "in"], [4, {"x": -20, "h": 18, "f": [-7, 0], "b": [-34, 1], "head": 16}, "out", "land"], [8, {}], [12, Kit.guard(-18, {"f": [-7, 0], "b": [-28, 0]})]], fly),
		Kit.seq("wall_bounce_2_barkiem", "The shoulder takes it and turns him.", [[5, {"x": -28, "yaw": 50, "lean": -20}, "lin"], [2, {"x": -34, "h": 60, "yaw": 80, "lean": -6, "head": 10, "fa": [8, 27], "ba": [-4, 29], "r": [6, -4], "a": 70}, "hit"], [3, {}], [10, {"x": -20, "h": 28, "yaw": 0, "lean": 18, "bow": -3, "fa": [8, 26], "ba": [-6, 26], "a": 14}, "in"], [4, {"x": -14, "h": 20, "f": [0, 0], "b": [-26, 0]}, "out", "land"], [12, Kit.guard(-12, {"f": [-2, 0], "b": [-22, 0]})]], fly),
		Kit.seq("wall_bounce_3_zsuwa", "He hits it and slides down until he sits.", [[5, {"x": -30, "lean": -20}, "lin"], [2, {"x": -36, "h": 58, "lean": 0, "bow": 0, "head": 8, "fa": [8, 28], "ba": [2, 30], "r": [10, 4], "a": 50}, "hit"], [6, {"head": 16}], [18, {"x": -34, "h": 10, "lean": 2, "fa": [26, 7], "ba": [20, 7], "r": [6, -10], "a": 8, "l": [4, -14], "head": 22}, "in", "land"], [16, {"head": 26}]], fly),
		Kit.seq("wall_bounce_4_kolano", "Off the wall and onto one knee.", [[5, {"x": -30, "lean": -16}, "lin"], [2, {"x": -36, "h": 60, "lean": 2, "bow": 2, "head": -6, "fa": [8, 27], "ba": [-2, 30], "r": [10, 8], "a": 60}, "hit"], [3, {}], [11, {"x": -12, "h": 26, "lean": 30, "bow": -4, "fa": [10, 23], "ba": [-8, 24], "r": [6, -8], "a": 0}, "in"], [3, {"x": -8, "h": 17, "f": [7, 0], "b": [-26, 3], "head": 16}, "out", "land"], [12, {"head": 20}], [13, Kit.guard(-4, {"f": [7, 0], "b": [-14, 0]})]], fly),
		Kit.seq("wall_bounce_5_stopa", "One foot finds the wall in time and he pushes off.", [[4, {"x": -10, "lean": -10, "bow": 0, "head": 0}, "lin"], [3, {"x": -20, "h": 58, "lean": 24, "bow": -3, "b": [-39, 48], "fa": [10, 18], "r": [-4, -8], "a": 14}, "hit"], [4, {"x": -24, "h": 57}, "out"], [3, {"x": -10, "h": 60, "lean": 30, "b": [-38, 50]}, "snap", "takeoff"], [10, {"x": 24, "h": 34, "lean": 14, "bow": -1, "fa": [10, 26], "ba": [-8, 27]}, "in"], [4, {"x": 30, "h": 21, "f": [42, 0], "b": [18, 0]}, "out", "land"], [11, Kit.guard(32, {"f": [42, 0], "b": [22, 0]})]], fly),
	])


static func _weak(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("knockout_1_bok", "He kneels, and lies down on his side.", [[3, {"x": -5, "lean": -16, "bow": 3, "head": -18, "a": 30}, "hit"], [12, {"x": -5, "h": 17, "lean": 14, "bow": -3, "head": 20, "f": [2, 1], "b": [-23, 3], "r": [6, -13], "a": -2, "l": [2, -20]}, "in"], [16, {"h": 16.5, "lean": 18}], [13, {"x": 2, "h": 6, "lean": 82, "bow": -3, "yaw": 20, "fa": [-32, 3], "ba": [-32, 4], "r": [16, 2], "l": [12, 4], "a": 1, "head": 8}, "in", "land"], [24, {"h": 5.5}]], {"back": false}),
		Kit.seq("knockout_2_plecy", "Straight back, like a felled tree.", [[3, {"x": -5, "lean": -22, "bow": 4, "head": -20, "r": [6, 8], "a": 80, "l": [8, 6]}, "hit"], [14, {"x": -24, "h": 17, "lean": -58, "bow": 0, "fa": [22, 14], "ba": [18, 15], "a": 140}, "in"], [3, _lie(-32), "lin", "land"], [3, {"h": 8, "lean": -80}, "out"], [4, _lie(-34), "in"], [26, {"head": 8}]], {"back": false}),
		Kit.seq("knockout_3_po_wloczni", "He holds onto the spear as long as he can.", [[3, {"x": -4, "lean": -12, "bow": 3, "head": -14, "r": [8, 4], "a": 86}, "hit"], [8, {"x": -4, "h": 27, "lean": 10, "R": [12, 34], "a": 90, "g": 12, "head": 8}, "out"], [26, {"h": 17, "lean": 26, "bow": -4, "f": [8, 1], "b": [-21, 3], "R": [13, 26], "a": 88, "head": 26}], [14, {"x": 0, "h": 13, "lean": 58, "bow": -5, "fa": [-12, 10], "ba": [-22, 5], "r": [14, 6], "a": 50, "head": 20}, "in"], [5, {"x": 4, "h": 5, "lean": 84, "bow": 0, "fa": [-32, 3], "ba": [-32, 4], "r": [18, 6], "a": 4, "l": [12, 8], "head": -8}, "in", "land"], [24, {}]], {"back": false}),
		Kit.seq("knockout_4_twarza", "Face down, no hands to stop it.", [[3, {"x": -3, "lean": -14, "head": -18, "bow": 3}, "hit"], [10, {"x": 0, "h": 29, "lean": 14, "bow": -2, "head": 18, "r": [2, -16], "a": -8, "l": [0, -20]}], [11, {"x": 12, "h": 17, "lean": 62, "bow": 0, "fa": [-20, 15], "ba": [-26, 13], "r": [8, -12], "a": -6}, "in"], [3, {"x": 18, "h": 5, "lean": 87, "fa": [-32, 3], "ba": [-32, 4], "r": [14, 1], "l": [10, 1], "a": 1, "head": -10}, "lin", "land"], [3, {"h": 6.5}, "out"], [24, {"h": 4.8}]], {"back": false}),
		Kit.seq("knockout_5_cisza", "A slow turn, a breath of silence, and he is down.", [[3, {"x": -4, "yaw": -50, "lean": -8, "head": -10, "r": [8, 0], "a": 40}, "hit"], [14, {"x": -10, "h": 30, "yaw": -180, "lean": 2, "f": [-2, 0], "b": [-18, 0], "r": [6, -12], "a": 80, "head": 0}, "out"], [22, {"h": 30.5, "head": 8}], [12, {"h": 17, "lean": 20, "bow": -4, "head": 20, "f": [-6, 1], "b": [-28, 3], "r": [10, -10], "a": 20}, "in"], [12, {"x": -4, "h": 5, "lean": 84, "bow": 0, "fa": [-32, 3], "ba": [-32, 4], "r": [18, 4], "a": 2, "l": [12, 8], "head": -8}, "in", "land"], [22, {}]], {"back": false}),
	])
	var tired := func(id: String, notes: String, pose: Dictionary, heavy: Dictionary, ticks: int = 26) -> Dictionary:
		return Kit.seq(id, notes, [[ticks, heavy, "out"], [ticks + 6, pose.duplicate(true)]], {"start": pose, "back": false, "loop": true, "end_hold": 1})
	out.append_array([
		tired.call("tired_1_oparty", "Both hands on the upright spear.", {"h": 28, "lean": 16, "bow": -3, "head": 12, "f": [8, 0], "b": [-12, 0], "R": [14, 38], "a": 90, "g": 8}, {"h": 26.4, "lean": 20, "head": 17, "R": [14, 37]}),
		tired.call("tired_2_kolano", "A hand on his knee.", {"h": 26, "lean": 30, "bow": -3, "head": 10, "f": [11, 0], "b": [-11, 0], "L": [10, 19], "r": [2, -14], "a": 4}, {"h": 24.6, "lean": 34, "head": 16, "L": [11, 18]}),
		tired.call("tired_3_glowa", "He stands, only the head hangs.", {"h": 30, "lean": 6, "bow": -3, "head": 24, "f": [7, 0], "b": [-8, 0], "r": [1, -18], "a": -10, "l": [-1, -20]}, {"h": 29, "lean": 9, "head": 30}),
		tired.call("tired_4_na_kolanie", "On one knee, the spear holds him.", {"h": 17, "lean": 14, "bow": -3, "head": 12, "f": [13, 0], "b": [-17, 3], "R": [13, 32], "a": 90, "g": 8}, {"h": 16.5, "lean": 19, "head": 18, "R": [13, 31]}),
		tired.call("tired_5_prostuje", "He keeps straightening up, and it keeps not lasting.", {"h": 26, "lean": 26, "bow": -4, "head": 14, "f": [9, 0], "b": [-11, 0], "r": [4, -14], "a": 0, "g": 14}, {"h": 30.5, "lean": 2, "bow": 0, "head": -6, "r": [0, -12], "a": 8}, 40),
	])
	out.append_array([
		Kit.seq("off_balance_1_drobne_kroki", "Small quick steps back until the weight is under him.", [[3, {"x": -5, "lean": -20, "head": -8, "r": [6, 0], "a": 40, "f": [2, 3]}, "snap"], [5, {"x": -13, "f": [-18, 0], "b": [-9, 3]}, "lin"], [5, {"x": -21, "b": [-29, 0], "f": [-18, 3], "lean": -16}, "lin"], [5, {"x": -28, "f": [-32, 0], "b": [-29, 3], "lean": -10}, "lin"], [6, {"x": -34, "b": [-46, 0], "h": 25, "lean": 8, "a": 14}, "out"], [10, Kit.guard(-34, {"f": [-24, 0], "b": [-45, 0]})]], {"back": false}),
		Kit.seq("off_balance_2_drzewce", "The shaft goes out level like a rope walker's pole.", [[3, {"lean": -14, "h": 30, "f": [12, 6], "r": [10, 4], "a": 4, "g": 10}, "snap"], [7, {"lean": 12, "a": -12, "f": [14, 5], "x": 2}], [7, {"lean": -8, "a": 14, "x": -1, "f": [13, 7]}], [6, {"lean": 5, "a": -4, "x": 1, "f": [12, 2]}], [5, {"lean": 2, "a": 4, "f": [9, 0]}]], {"back": 8}),
		Kit.seq("off_balance_3_jedna_noga", "On one leg, both arms working.", [[3, {"x": 3, "h": 31, "lean": 18, "ba": [-18, 14], "l": [12, 10], "r": [-8, -2], "a": 30}, "snap"], [7, {"lean": -10, "ba": [-10, 20], "l": [-10, 8], "x": 6}], [7, {"lean": 14, "ba": [-20, 13], "l": [14, 4], "x": 4}], [6, {"lean": 0, "ba": [-10, 24], "l": [4, -10]}], [5, {"x": 1, "b": [-9, 0], "h": 28, "lean": 8}]], {"back": 8}),
		Kit.seq("off_balance_4_kolec", "The butt finds the ground behind him.", [[3, {"x": -6, "lean": -22, "h": 28, "head": -8, "r": [4, 2], "a": 50, "f": [6, 4]}, "snap"], [4, {"x": -10, "h": 25, "lean": -24, "R": [-18, 18], "a": 66, "f": [8, 0]}, "in"], [5, {"ring": 1.5}, "out"], [6, {}], [7, {"x": -2, "h": 28, "lean": 2, "R": [-8, 22], "a": 70, "head": 0}]], {"back": 9}),
		Kit.seq("off_balance_5_obrot", "He gives in to it, turns once and stands.", [[3, {"x": -4, "yaw": -40, "lean": -14, "r": [8, 0], "a": 20}, "snap"], [8, {"x": -14, "h": 29, "yaw": -220, "f": [-8, 0], "b": [-20, 3], "lean": 4}, "lin"], [6, {"x": -20, "h": 24, "yaw": -360, "f": [-9, 0], "b": [-32, 0], "lean": 12, "r": [-3, -9], "a": 8}, "out"], [5, {}], [9, Kit.guard(-20, {"yaw": -360, "f": [-10, 0], "b": [-30, 0]})]], {"back": false}),
	])
