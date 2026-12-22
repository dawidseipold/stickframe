extends RefCounted
## Blue at walls and ledges (#231): sixteen slots, five ways each, no effects (storyboards approved
## by Dawid 2026-12-22). The wall stands to his right; wall_x and wall_top are saved in the clip.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const WALL: float = 14.0
const TOP: float = 112.0
## Hanging by the left hand, the spear loose in the right one behind him.
const HANG: Dictionary = {"x": 3.0, "h": 75.0, "lean": 3.0, "bow": 0.0, "head": 0.0, "fa": [3, 31], "ba": [-3, 32],
	"r": [-9, -13], "a": 112.0, "L": [11, 112], "grip": false}
const RUN: Dictionary = {"h": 29, "lean": 20, "bow": -2, "r": [-10, -8], "a": 8, "f": [14, 0], "b": [-17, 9]}
## Look directions: name, angle of the look, how the neck tilts, how the torso helps.
const LOOKS: Array = [["forward", 0, 34, 5], ["up_forward", 45, 12, 3], ["up", 90, -10, -2], ["up_back", 135, -34, -6],
	["back", 180, -56, -9], ["down_back", 225, -72, -12], ["down", 270, 62, 6], ["down_forward", 315, 48, 7]]


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_reaching(out)
	_at_wall(out)
	_hanging(out)
	_looking(out)
	_leaving(out)
	for clip in out:
		clip["wall_x"] = clip.get("wall_x", WALL)
	return out


static func _loop(id: String, notes: String, pose: Dictionary, mid: Dictionary, ticks: int = 40, more: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, [[ticks, mid], [ticks + 4, pose.duplicate(true)]], Kit.mix({"start": pose, "back": false, "loop": true, "end_hold": 1}, more))


static func _reaching(out: Array[Dictionary]) -> void:
	# The wall is one and a half steps ahead.
	var walk: Dictionary = {"start": {"h": 31, "lean": 5, "r": [-4, -11], "a": 12, "f": [11, 0], "b": [-11, 2]}, "back": false, "wall_x": 46.0}
	var step: Array = [[8, {"x": 11, "b": [24, 0], "f": [10, 2], "r": [-3, -8], "a": 50}, "lin"]]
	out.append_array([
		Kit.seq("wall_approach_1_palce", "He stops and touches the wall with his fingers.", step + [[8, {"x": 21, "h": 31, "lean": 2, "f": [31, 0], "b": [15, 0], "r": [-6, -12], "a": 84}, "out"], [6, {"L": [24, 46], "lean": 4, "head": 2}, "out"], [14, {"lean": 3}]], walk),
		Kit.seq("wall_approach_2_opiera_wlocznie", "He leans the spear against the wall and keeps a hand on it.", step + [[8, {"x": 19, "h": 31, "lean": 2, "f": [29, 0], "b": [12, 0], "R": [12, 34], "a": 78}, "out"], [8, {"R": [13, 32], "a": 76, "l": [-2, -18]}, "out"], [14, {"h": 30.4}]], walk),
		Kit.seq("wall_approach_3_w_gore", "He looks up along it.", step + [[8, {"x": 20, "h": 31, "lean": -2, "f": [30, 0], "b": [12, 0], "r": [4, -12], "a": 88}, "out"], [8, {"lean": -8, "bow": 2, "head": -20}, "out"], [16, {"head": -22}]], walk),
		Kit.seq("wall_approach_4_bokiem", "He stands side-on, the shoulder near the wall.", step + [[8, {"x": 26, "h": 31, "yaw": 80, "lean": 0, "f": [34, 0], "b": [18, 0], "r": [4, -10], "a": 88}, "out"], [6, {"yaw": 92, "x": 28}, "out"], [14, {"h": 30.4}]], walk),
		Kit.seq("wall_approach_5_plecy", "He turns and gives the wall his back.", step + [[9, {"x": 26, "h": 30, "yaw": 100, "f": [34, 0], "b": [18, 0], "r": [3, -10], "a": 86}, "lin"], [8, {"x": 38, "h": 30, "yaw": 180, "lean": -5, "f": [46, 0], "b": [32, 0], "r": [4, -14], "a": 80}, "out"], [14, {"h": 29.4, "head": 6}]], walk),
	])
	var run: Dictionary = {"start": RUN, "back": false, "wall_x": 74.0}
	var stride: Array = [[5, {"x": 18, "h": 27, "lean": 22, "b": [32, 4], "f": [16, 0]}, "lin"], [4, {"x": 34, "h": 29, "lean": 14, "b": [32, 0], "f": [44, 10]}, "lin"]]
	out.append_array([
		Kit.seq("wall_run_in_1_dlon", "The palm takes the speed, the arm folds.", stride + [[3, {"x": 47, "h": 28, "lean": 14, "f": [58, 0], "b": [34, 6], "L": [26, 46]}, "snap", "impact"], [5, {"x": 57, "h": 25, "lean": 12, "L": [16, 46], "bow": -3, "b": [44, 0]}, "out"], [8, {"x": 52, "h": 30, "lean": 3, "bow": 0, "L": [21, 46], "r": [-6, -11], "a": 40}]], run),
		Kit.seq("wall_run_in_2_stopa", "One foot goes up on the wall and stops him.", stride + [[3, {"x": 50, "h": 31, "lean": -4, "f": [73, 28], "b": [34, 2]}, "snap", "impact"], [5, {"x": 54, "h": 28, "lean": -6, "b": [42, 0], "bow": -2}, "out"], [5, {}], [9, {"x": 46, "h": 30, "lean": 2, "f": [58, 0], "b": [38, 0], "r": [-5, -11], "a": 20}]], run),
		Kit.seq("wall_run_in_3_kolec", "The butt bites the ground and he stops a hand from the wall.", stride + [[3, {"x": 42, "h": 27, "lean": -2, "f": [58, 0], "b": [30, 3], "R": [18, 19], "a": 104}, "snap", "impact"], [6, {"x": 52, "h": 24, "lean": 8, "bow": -3, "R": [10, 18], "a": 92, "b": [40, 0]}, "out"], [9, {"h": 30, "lean": 2, "bow": 0, "R": [9, 22], "a": 90}]], run),
		Kit.seq("wall_run_in_4_bark", "The shoulder hits and he rolls round it to face back.", stride + [[3, {"x": 58, "h": 28, "yaw": 60, "lean": 14, "f": [66, 0], "b": [44, 0], "r": [-2, -10], "a": 80}, "snap", "impact"], [4, {"h": 26}, "out"], [8, {"x": 64, "h": 30, "yaw": 180, "lean": -2, "f": [74, 0], "b": [58, 0], "r": [2, -10], "a": 76}, "out"], [6, {"h": 30.5}]], run),
		Kit.seq("wall_run_in_5_poslizg", "He slides the last of it, both feet flat.", stride + [[4, {"x": 40, "h": 23, "lean": -12, "f": [60, 0], "b": [28, 0], "r": [0, -8], "a": 20}, "out"], [9, {"x": 53, "h": 21, "lean": -8, "f": [72, 0], "b": [40, 0], "a": 60}, "out", "impact"], [10, {"x": 53, "h": 30, "lean": 2, "f": [63, 0], "b": [45, 0], "r": [-2, -10], "a": 80}]], run),
	])


static func _at_wall(out: Array[Dictionary]) -> void:
	out.append_array([
		_loop("wall_idle_1_plecy", "His back on the wall, the spear upright.", {"x": 5, "h": 29, "yaw": 180, "lean": -6, "f": [17, 0], "b": [2, 0], "R": [13, 36], "a": 88, "g": 14}, {"h": 28.4, "lean": -5, "head": 3}),
		_loop("wall_idle_2_drzewce", "The shaft stands between him and the wall.", {"x": -8, "h": 30.5, "lean": 7, "f": [1, 0], "b": [-17, 0], "R": [16, 40], "a": 89, "g": 14}, {"h": 29.8, "lean": 8}),
		_loop("wall_idle_3_czolo", "His head is down, close to the stone.", {"x": -3, "h": 30, "lean": 12, "bow": -2, "head": 16, "f": [5, 0], "b": [-13, 0], "r": [-8, -14], "a": 100, "L": [16, 44]}, {"h": 29.3, "head": 19}),
		_loop("wall_idle_4_dlon", "One flat hand on the wall.", {"x": -8, "h": 31, "lean": 4, "f": [0, 0], "b": [-15, 0], "r": [-7, -13], "a": 82, "L": [21, 50]}, {"h": 30.3, "lean": 5.5}),
		_loop("wall_idle_5_pieta", "He sits on his heel with his back to it.", {"x": 3, "h": 17, "yaw": 180, "lean": -3, "f": [16, 0], "b": [-4, 2], "R": [12, 26], "a": 88, "g": 14, "head": 6}, {"h": 16.5, "head": 9}, 46),
	])
	# The game moves him down; the clip stays at one height and the body works against the wall.
	out.append_array([
		_loop("wall_slide_1_stopa_dlon", "Foot and hand brake.", {"x": -3, "h": 60, "lean": 6, "f": [13, 46], "b": [2, 34], "L": [16, 84], "r": [-10, -10], "a": 118}, {"x": -4, "h": 58.5, "f": [13, 44], "L": [17, 82], "lean": 8}, 10),
		_loop("wall_slide_2_grot", "The point scratches the wall above him.", {"x": -10, "h": 60, "lean": -4, "f": [13, 50], "b": [-6, 32], "r": [-2, -10], "a": 66, "g": 13}, {"x": -11, "h": 59, "a": 64.5, "lean": -2}, 8),
		_loop("wall_slide_3_plecami", "Down on his back, the soles behind him.", {"x": 5, "h": 60, "yaw": 180, "lean": -6, "f": [15, 36], "b": [-1, 40], "r": [6, -10], "a": 74, "g": 13}, {"h": 58.6, "lean": -4, "f": [16, 35]}, 11),
		_loop("wall_slide_4_blisko", "The long body flat along the wall.", {"x": 7, "h": 62, "lean": 1, "f": [13, 32], "b": [8, 30], "L": [6, 98], "r": [-8, -14], "a": 104}, {"h": 61, "lean": 2, "head": 4}, 12),
		_loop("wall_slide_5_przystanki", "Short stops: grip, slip, grip.", {"x": -3, "h": 60, "lean": 4, "f": [13, 48], "b": [13, 36], "L": [16, 86], "r": [-10, -10], "a": 116}, {"x": -5, "h": 55, "lean": 12, "bow": -3, "f": [13, 46], "b": [13, 34], "L": [18, 82]}, 13),
	])


static func _hanging(out: Array[Dictionary]) -> void:
	var top: Dictionary = {"wall_top": TOP}
	out.append_array([
		_loop("hang_1_jedna_reka", "Calm, by one hand.", HANG, {"h": 74.4, "lean": 4.5, "a": 111}, 44, top),
		_loop("hang_2_kolysanie", "A light swing.", Kit.mix(HANG, {"x": 1, "lean": 0, "fa": [-3, 31], "ba": [-9, 30]}), {"x": 3, "h": 75, "lean": 4, "fa": [7, 31], "ba": [1, 32], "L": [11, 112], "a": 116}, 30, top),
		_loop("hang_3_stopy", "Both soles on the wall, knees bent.", Kit.mix(HANG, {"x": -7, "h": 79, "lean": 10, "f": [13, 70], "b": [13, 60], "L": [21, 112], "r": [-10, -11]}), {"h": 78, "lean": 12, "x": -8, "L": [22, 112]}, 40, top),
		_loop("hang_4_drzewce_na_plecach", "The shaft lies across his back.", Kit.mix(HANG, {"r": [-9, -8], "a": 62, "wl": -1}), {"h": 74.3, "lean": 4.5, "a": 61}, 44, top),
		_loop("hang_5_zmeczony", "Tired: the head hangs, the legs are heavy.", Kit.mix(HANG, {"h": 73.5, "lean": 7, "bow": -2, "head": 20, "r": [-3, -18], "a": 128}), {"h": 72.4, "lean": 9, "head": 24, "a": 131}, 54, top),
	])


static func _looking(out: Array[Dictionary]) -> void:
	for look: Array in LOOKS:
		var name: String = look[0]
		var angle: float = look[1]
		var neck: float = look[2]
		var body: float = look[3]
		var more: Dictionary = {"start": HANG, "back": 9, "wall_top": TOP}
		var base: float = HANG["lean"]
		# Out from the wall when the look goes back or down, up to the ledge when it goes up.
		var up: float = sin(deg_to_rad(angle))
		var fwd: float = cos(deg_to_rad(angle))
		out.append_array([
			Kit.seq("hang_look_%s_1_glowa" % name, "Only the head turns.", [[6, {"head": neck}, "out"], [16, {"head": neck * 1.04}]], more),
			Kit.seq("hang_look_%s_2_tulow" % name, "The head leads, the torso follows.", [[5, {"head": neck * 0.7}, "out"], [7, {"head": neck, "lean": base + body, "bow": -body * 0.25, "h": 75 + up * 2.0}, "out"], [16, {"head": neck * 1.05}]], more),
			Kit.seq("hang_look_%s_3_rzut_oka" % name, "A quick glance.", [[3, {"head": neck * 1.05}, "snap"], [7, {"head": neck}]], Kit.mix(more, {"back": 5})),
			Kit.seq("hang_look_%s_4_wychylenie" % name, "He leans out on the arm to see.", [[8, {"head": neck, "lean": base + body * 1.6 - 3.0, "x": 3.0 - 6.0 * maxf(0.0, -fwd) - 3.0 * maxf(0.0, -up), "h": 75 + up * 4.0, "fa": [12 if fwd < 0.5 else 5, 28], "ba": [6 if fwd < 0.5 else -7, 31], "L": [11.0 + 6.0 * maxf(0.0, -fwd) + 3.0 * maxf(0.0, -up), 112]}, "out"], [18, {"head": neck * 1.06}]], more),
			Kit.seq("hang_look_%s_5_grot" % name, "The point shows where he looks.", [[8, {"head": neck, "lean": base + body * 0.6, "r": [-10 + fwd * 5.0, -5 + up * 8.0], "a": _point_angle(angle), "tilt": 48.0 if fwd > 0.3 else 0.0}, "out"], [18, {"head": neck * 1.04, "ring": 1.0}]], more),
		])


## The spear turns to a look direction from the hang (112 degrees) the short way, never through the wall.
static func _point_angle(angle: float) -> float:
	return angle if angle < 292.0 else angle - 360.0


static func _leaving(out: Array[Dictionary]) -> void:
	var up: Dictionary = {"start": HANG, "back": false, "wall_top": TOP}
	var at := func(x: float, more: Dictionary = {}) -> Dictionary: return Kit.mix(Kit.guard(x, {"h": 142.0, "f": [x + 9, 112], "b": [x - 9, 112]}), more)
	out.append_array([
		Kit.seq("ledge_climb_1_kolano", "A pull, a knee, and he stands.", [[5, {"h": 73, "lean": 0}, "out"], [7, {"x": 4, "h": 98, "lean": 14, "L": [14, 112], "fa": [8, 20]}, "in"], [6, {"x": 12, "h": 120, "lean": 30, "f": [24, 112], "ba": [-6, 30], "L": [20, 113], "r": [-6, -4], "a": 60}], [7, {"x": 24, "h": 130, "lean": 22, "b": [16, 112], "L": [14, 114]}], [9, at.call(29)]], up),
		Kit.seq("ledge_climb_2_wlocznia", "The spear hooks over the edge and carries half his weight.", [[7, {"R": [16, 110], "a": 176, "L": [9, 112], "h": 76}, "out"], [7, {"x": 4, "h": 104, "lean": 12, "R": [14, 116], "L": [6, 112], "fa": [9, 18]}, "in"], [6, {"x": 14, "h": 124, "lean": 24, "f": [26, 112], "ba": [-5, 28], "r": [10, -10], "a": 150}], [6, {"x": 25, "h": 132, "lean": 16, "b": [17, 112], "r": [2, -2], "a": 90, "grip": true}], [8, at.call(30)]], up),
		Kit.seq("ledge_climb_3_nogi", "The long legs swing and throw him over.", [[7, {"x": -4, "h": 76, "lean": 14, "fa": [-12, 29], "ba": [-17, 27], "L": [18, 112]}, "out"], [6, {"x": 0, "h": 96, "lean": -18, "fa": [27, 6], "ba": [23, 12], "L": [14, 112]}, "in"], [6, {"x": 18, "h": 128, "lean": -4, "fa": [18, 14], "ba": [8, 20], "L": [2, 113]}, "lin"], [5, {"x": 32, "h": 133, "lean": 14, "bow": -3, "f": [42, 112], "b": [24, 112], "r": [-4, -8], "a": 50, "grip": true}, "down", "land"], [9, at.call(33)]], up),
		Kit.seq("ledge_climb_4_bez_wysilku", "Slow, without effort; he simply rises.", [[16, {"x": 4, "h": 108, "lean": 6, "L": [10, 112], "fa": [4, 30], "ba": [-2, 32]}], [10, {"x": 12, "h": 126, "lean": 14, "L": [4, 113], "f": [22, 112], "ba": [-2, 30]}], [10, {"x": 22, "h": 138, "lean": 8, "b": [14, 112], "l": [3, -18]}], [9, at.call(25)]], up),
		Kit.seq("ledge_climb_5_przerzut", "He vaults over his own shaft.", [[7, {"R": [16, 113], "a": 178, "L": [8, 112], "h": 74, "lean": 6}, "out"], [6, {"x": 6, "h": 110, "lean": 16, "R": [14, 116], "L": [4, 114]}, "in"], [9, {"x": 26, "h": 152, "flip": 190, "bow": -5, "fa": [13, 9], "ba": [9, 11], "r": [6, -8], "a": 175, "l": [4, -12]}, "lin", "takeoff"], [8, {"x": 46, "h": 132, "flip": 360, "lean": 18, "bow": -3, "f": [57, 112], "b": [38, 112], "r": [-3, -8], "a": 370, "grip": true}, "lin", "land"], [10, at.call(47, {"flip": 360, "a": 370})]], up),
	])
	var fly: Dictionary = {"start": HANG, "back": false, "wall_top": TOP}
	var land := func(x: float, yaw: float = 180.0, flip: float = 0.0) -> Array: return [[2, {"x": x, "h": 27, "lean": 8, "bow": -1, "yaw": yaw, "flip": flip, "f": [x + 9, 0], "b": [x - 9, 0], "grip": true}, "lin", "land"], [4, {"h": 20, "lean": 16, "bow": -3}, "out"], [10, Kit.guard(x, {"yaw": yaw, "flip": flip})]]
	out.append_array([
		Kit.seq("hang_jump_1_wyprost", "Knees up to the wall, then the legs stretch all the way.", [[7, {"x": -4, "h": 78, "lean": 8, "f": [13, 76], "b": [13, 66], "L": [18, 112]}, "out"], [3, {"x": -14, "h": 82, "lean": -20, "l": [8, 14], "f": [13, 74], "b": [13, 64]}, "snap", "takeoff"], [10, {"x": -56, "h": 96, "yaw": 110, "lean": 6, "fa": [11, 18], "ba": [-6, 26], "r": [-2, -8], "a": 60, "grip": true}, "up", "apex"], [14, {"x": -96, "h": 36, "yaw": 180, "a": 14, "fa": [9, 28], "ba": [-6, 29]}, "down"]] + land.call(-102.0), fly),
		Kit.seq("hang_jump_2_wlocznia", "The butt pushes off the wall.", [[7, {"x": -4, "h": 77, "lean": 10, "f": [13, 74], "r": [2, -8], "a": 176, "L": [18, 112]}, "out"], [3, {"x": -22, "h": 84, "lean": -8, "r": [17, -2], "a": 178, "l": [2, 10], "fa": [20, 22], "ba": [8, 28]}, "snap", "takeoff"], [10, {"x": -62, "h": 94, "yaw": 130, "lean": 6, "r": [2, 0], "a": 90, "fa": [11, 18], "ba": [-6, 26], "grip": true}, "up", "apex"], [13, {"x": -104, "h": 36, "yaw": 180, "r": [-3, -8], "a": 14, "fa": [9, 28], "ba": [-6, 29]}, "down"]] + land.call(-110.0), fly),
		Kit.seq("hang_jump_3_salto", "A backflip off the wall.", [[7, {"x": -4, "h": 78, "lean": 8, "f": [13, 78], "b": [13, 68], "L": [18, 112]}, "out"], [3, {"x": -14, "h": 86, "lean": -24, "bow": 3, "l": [6, 14], "f": [13, 76], "b": [13, 66]}, "snap", "takeoff"], [11, {"x": -46, "h": 108, "flip": -190, "bow": -5, "lean": 14, "fa": [13, 9], "ba": [9, 11], "r": [6, -6], "a": 40, "grip": true}, "lin", "apex"], [14, {"x": -80, "h": 38, "flip": -360, "bow": 0, "lean": 8, "r": [-3, -8], "a": 14, "fa": [9, 28], "ba": [-6, 29]}, "in"]] + land.call(-84.0, 0.0, -360.0), fly),
		Kit.seq("hang_jump_4_skos", "A long, flat line away from the wall.", [[6, {"x": -5, "h": 77, "lean": 10, "f": [13, 80], "b": [13, 72], "L": [19, 112]}, "out"], [3, {"x": -24, "h": 80, "lean": 30, "yaw": 180, "l": [4, -4], "fa": [-22, 20], "ba": [-28, 14]}, "snap", "takeoff"], [8, {"x": -84, "h": 74, "lean": 50, "r": [12, 2], "a": 4, "grip": true, "fa": [-22, 22], "ba": [-29, 14]}, "lin", "apex"], [11, {"x": -146, "h": 34, "lean": 16, "r": [-3, -8], "a": 12, "fa": [16, 24], "ba": [-12, 26]}, "down"]] + land.call(-154.0), fly),
		Kit.seq("hang_jump_5_pozne", "He lets go, falls a little, and only then kicks off.", [[4, {"head": 10}, "out"], [6, {"x": 1, "h": 62, "l": [4, 14], "lean": 4}, "in"], [4, {"x": -4, "h": 55, "lean": 10, "f": [13, 52], "b": [13, 42]}, "out"], [3, {"x": -16, "h": 58, "lean": -16, "l": [2, 2]}, "snap", "takeoff"], [8, {"x": -46, "h": 66, "yaw": 120, "lean": 6, "fa": [11, 18], "ba": [-6, 26], "r": [-2, -8], "a": 50, "grip": true}, "up", "apex"], [10, {"x": -76, "h": 36, "yaw": 180, "a": 14, "fa": [9, 28], "ba": [-6, 29]}, "down"]] + land.call(-82.0), fly),
	])
	out.append_array([
		Kit.seq("ledge_attack_1_pchniecie", "Up over the edge, and the thrust goes on with the same motion.", [[4, {"h": 73}, "out"], [6, {"x": 6, "h": 112, "lean": 20, "L": [10, 112], "f": [24, 112], "ba": [-4, 30], "r": [-10, -4], "a": 10}, "in"], [4, {"x": 18, "h": 132, "lean": 4, "b": [14, 112], "f": [30, 112], "r": [-14, -7], "a": 2, "grip": true}], [3, {"x": 32, "h": 135, "lean": 25, "bow": -3, "f": [48, 112], "b": [11, 112], "r": [15, -4], "a": 0}, "hit"], [5, {"ring": 2.0}, "out"], [7, {}], [11, at.call(32)]], up),
		Kit.seq("ledge_attack_2_zamach", "Still hanging, he swings the shaft over the edge.", [[8, {"x": -2, "h": 77, "lean": -8, "r": [-14, -4], "a": 140, "f": [13, 70], "L": [16, 112]}, "out"], [3, {}], [3, {"x": 1, "h": 88, "lean": 10, "L": [13, 112], "R": [12, 126], "a": 12, "f": [13, 76]}, "hit"], [5, {"ring": 2.0}, "out"], [6, {}], [10, Kit.mix(HANG, {"a": 112})]], up),
		Kit.seq("ledge_attack_3_wskok", "He leaps over the edge and cuts down.", [[6, {"x": -4, "h": 76, "lean": 8, "f": [13, 78], "b": [13, 66], "L": [18, 112]}, "out"], [3, {"x": 0, "h": 100, "lean": 0, "l": [6, 12], "fa": [4, 30], "ba": [-4, 31]}, "snap", "takeoff"], [8, {"x": 14, "h": 164, "lean": -12, "bow": 3, "r": [0, 15], "a": 145, "fa": [12, 18], "ba": [-8, 25], "grip": true, "g": 11}, "up", "apex"], [6, {"x": 34, "h": 133, "lean": 26, "bow": -4, "r": [14, -5], "a": -12, "f": [51, 112], "b": [14, 112]}, "hit", "land"], [5, {"h": 131, "ring": 2.0}, "out"], [8, {}], [12, at.call(35)]], up),
		Kit.seq("ledge_attack_4_sztych", "He pulls up just enough to stab along the top.", [[5, {"h": 80, "lean": 4, "r": [-13, -2], "a": 60}, "out"], [5, {"x": 0, "h": 98, "lean": 14, "L": [14, 112], "R": [-12, 121], "a": 2, "f": [13, 84]}], [2, {"x": 2, "h": 100, "lean": 18, "L": [12, 112], "R": [22, 122], "a": 0}, "hit"], [4, {"ring": 1.5}, "out"], [5, {}], [10, Kit.mix(HANG, {})]], up),
		Kit.seq("ledge_attack_5_obrot_kolec", "Over the edge with a turn, the butt lands first.", [[4, {"h": 73}, "out"], [6, {"x": 6, "h": 114, "lean": 16, "L": [10, 112], "f": [24, 112], "ba": [-4, 30], "r": [-6, -4], "a": 40}, "in"], [7, {"x": 24, "h": 138, "yaw": 210, "lean": 4, "f": [32, 112], "b": [17, 112], "r": [6, -2], "a": 80, "grip": true, "g": 11}, "lin"], [4, {"x": 34, "h": 135, "yaw": 360, "lean": 18, "bow": -2, "f": [50, 112], "b": [18, 112], "r": [16, -5], "a": 172}, "hit"], [5, {"ring": 2.0}, "out"], [7, {}], [12, at.call(34, {"yaw": 360})]], up),
	])
