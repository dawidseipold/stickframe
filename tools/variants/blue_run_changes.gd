extends RefCounted
## Blue into, out of and round in the run (#231, 2026-12-22), four versions of each: the start, the stop and the
## turn, all in the manner of the run Dawid picked and joined to it in its own pose and at its speed. Both
## sides. A turn ends running the other way with the spear still in the same hand, so "<id>_lewo" goes on
## into the run to the right. Key format: variant_kit.gd.
## Once the body has turned, feet are given from the hips (fa, ba): ahead is where he faces.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Running := preload("res://tools/variants/blue_running.gd")

## Off the push, both legs open: the front one thrown out, the back one still straight behind.
const LEAP: Dictionary = {"h": 24, "lean": 70, "bow": -2.2, "head": 7, "r": [-7, -11], "a": -8, "g": 13, "fa": [25, 11], "ba": [-31, 10]}
## The same on the other leg.
const LEAP_BACK: Dictionary = {"h": 23.5, "lean": 70, "bow": -2.2, "head": 7, "r": [-1, -10.5], "a": -8, "g": 13, "ba": [25, 11], "fa": [-31, 10]}
## Low behind the straight front leg that digs in, thrown back by it, the back rounded, the spear held back.
const DIG: Dictionary = {"h": 17, "lean": 2, "bow": -4, "head": 10, "r": [-10, -7], "a": 6, "g": 14}
## The last ticks of a start or a turn: the front foot coming down into the run.
const INTO_RUN: int = 3


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _starts() + _stops() + _turns():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Out of the guard into the run with the hips at [param x].
static func _start(id: String, notes: String, phases: Array, x: float, effects: Array = []) -> Dictionary:
	return Kit.seq(id, notes, phases, {"home": Running._picked_stride(), "back": INTO_RUN, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


## Out of the run into the guard at [param x].
static func _stop(id: String, notes: String, phases: Array, x: float, effects: Array = []) -> Dictionary:
	return Kit.seq(id, notes, phases, {"start": Running._picked_stride(), "home": Kit.GUARD, "back": 7, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


## Out of the run into the run the other way, turned by [param yaw] in all, the hips at [param x].
static func _turn(id: String, notes: String, phases: Array, x: float, yaw: float, effects: Array = []) -> Dictionary:
	var into: Dictionary = Running._picked_stride().duplicate(true)
	# The front foot, on the ground, from the hips.
	into["fa"] = [into["f"][0] - into["x"], into["h"] - into["f"][1]]
	into.erase("f")
	into["x"] = x - float(into["x"])
	into["yaw"] = yaw
	return Kit.seq(id, notes, phases + [[INTO_RUN, into, "lin"]], {"start": Running._picked_stride(), "back": false, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _starts() -> Array[Dictionary]:
	return [
		_start("run_start_01_wyrzut", "Thrown forward: he drops into a coil, falls ahead of his feet and one long push throws him into the first stride.", [
			[4, {"x": -3, "h": 17, "lean": 32, "bow": -5, "head": 8, "r": [-11, -7], "a": 4, "b": [-17, 0]}, "out"],
			[3, {"x": 13, "h": 21, "lean": 62, "bow": -3.6, "head": 12, "r": [-9, -10], "a": -4, "g": 13, "b": [-15, 0.6], "fa": [16, 10]}, "in"],
			[5, Kit.mix(LEAP, {"x": 66}), "lin"]], 102),
		_start("run_start_02_blysk", "Flash: a breath down, and he is gone; a bolt hangs where he passed and he is already in the stride.", [
			[4, {"x": -4, "h": 16, "lean": 38, "bow": -5, "head": 8, "r": [-13, -6], "a": 4, "b": [-19, 0]}, "out"],
			[4, Kit.mix(LEAP, {"x": 104, "h": 22, "lean": 74}), "snap"]], 142,
			[{"k": "bolt_dash", "f": 4, "len": 5, "size": 1.0}]),
		_start("run_start_03_obrot", "Whirl: he winds up away, one full turn with the spear out throws him forward, and he falls out of it into the stride.", [
			[4, {"x": -2, "h": 19, "lean": 24, "bow": -4, "head": 4, "r": [6, -7], "a": 4, "g": 10, "yaw": -50, "b": [-14, 0]}, "out"],
			[7, {"x": 42, "h": 24, "lean": 46, "bow": -3, "head": 8, "r": [11, -6], "a": -4, "yaw": 330, "fa": [12, 22], "ba": [-22, 18]}, "lin"],
			[4, Kit.mix(LEAP, {"x": 88, "yaw": 360}), "lin"]], 125),
		_start("run_start_04_z_kolana", "Off the knee: down like a sprinter in the blocks, the back leg shoots straight, and two driving steps each longer than the last.", [
			[4, {"x": -3, "h": 13, "lean": 58, "bow": -5, "head": 10, "r": [-9, -6], "a": -2, "g": 13, "f": [8, 0], "b": [-22, 0]}, "out"],
			[2, {"x": 8, "h": 20, "lean": 66, "bow": -3.4, "head": 14, "f": [9, 0.6], "ba": [-31, 9]}, "snap"],
			[3, {"x": 32, "h": 20, "lean": 66, "bow": -4, "head": 12, "r": [-3, -10], "f": [9, 0.6], "ba": [16, 9]}, "lin"],
			[3, Kit.mix(LEAP_BACK, {"x": 58, "h": 21}), "lin"],
			[2, {"x": 80, "h": 19, "lean": 63, "bow": -3.6, "head": 11, "b": [82, 0.6], "fa": [3, 7]}, "lin"],
			[2, {"x": 104, "h": 21, "lean": 64, "bow": -4, "head": 13, "b": [82, 0.6], "fa": [15, 9.5]}, "lin"],
			[4, Kit.mix(LEAP, {"x": 153}), "lin"]], 190),
	]


static func _stops() -> Array[Dictionary]:
	return [
		_stop("run_stop_01_poslizg", "Slide: the front foot digs in, he sinks behind it and slides out low, then comes up out of his knees.", [
			[3, Kit.mix(DIG, {"x": 34, "f": [61, 0.6], "ba": [-18, 13]}), "lin"],
			[7, {"x": 82, "h": 14.5, "lean": 10, "bow": -5, "f": [109, 0.6], "b": [58, 0.6]}, "out"],
			[4, {"x": 90, "h": 16, "lean": 40, "bow": -5.5, "head": 4, "r": [-8, -7], "a": 2, "f": [111, 0.6], "b": [64, 0.6]}, "out"]], 92),
		_stop("run_stop_02_tyczka", "Pole: the butt end bites the ground ahead, his speed swings him up round it and he drops into the guard.", [
			[3, {"x": 33, "h": 22, "lean": 24, "bow": -4, "head": 4, "R": [22, 24], "a": 116, "g": 11, "f": [46, 0.6], "ba": [-22, 14]}, "lin"],
			[5, {"x": 72, "h": 47, "lean": 6, "bow": -4, "head": 8, "R": [2, 45], "a": 82, "fa": [22, 12], "ba": [12, 19]}, "out"],
			[4, {"x": 92, "h": 38, "lean": 18, "bow": -3, "head": 4, "r": [4, 6], "a": 50, "fa": [16, 24], "ba": [-6, 27]}, "in"],
			[3, {"x": 98, "h": 17, "lean": 26, "bow": -5, "r": [-6, -8], "a": 4, "g": 14, "f": [113, 0], "b": [84, 0]}, "out"]], 100),
		_stop("run_stop_03_obrot", "Whirl: one low turn on the sliding feet, the spear out wide, spends the speed.", [
			[3, {"x": 34, "h": 20, "lean": 26, "bow": -4, "head": 4, "r": [8, -6], "a": 0, "g": 10, "yaw": -40, "fa": [20, 19.4], "ba": [-18, 14]}, "lin"],
			[8, {"x": 88, "h": 17, "lean": 30, "r": [13, -4], "a": -2, "yaw": 320, "fa": [22, 16.4], "ba": [-22, 16.4]}, "out"],
			[4, {"x": 95, "h": 18, "yaw": 360, "r": [2, -8], "a": 4, "fa": [18, 17.4], "ba": [-18, 17.4]}, "out"]], 96),
		_stop("run_stop_04_lodowy_hamulec", "Ice brake: down on one knee with the point in the ground, and ice shoots on ahead with the speed he lost.", [
			[3, Kit.mix(DIG, {"x": 34, "h": 17, "lean": 34, "r": [8, -9], "a": -14, "f": [60, 0.6], "ba": [-18, 13]}), "lin"],
			[7, {"x": 82, "h": 13, "lean": 34, "bow": -6, "head": 6, "r": [10, -8], "a": -13, "f": [104, 0.6], "b": [52, 0.6]}, "out"],
			[7, {"x": 86, "f": [106, 0.6], "b": [56, 0.6]}, "out"]], 90,
			[Light._ice("ice_great_spikes", 8, {"to": [150, 0], "s": {"lean_degrees": 34.0, "density": 0.6}}, 0.26, 3), Light._ice("ice_great_spikes", 11, {"to": [184, 0], "s": {"lean_degrees": 38.0, "density": 0.6}}, 0.4, 4)]),
	]


static func _turns() -> Array[Dictionary]:
	return [
		_turn("run_turn_01_poslizg", "Slide: he digs in, turns low over the sliding feet with his weight already going back, and dives out the other way.", [
			[3, Kit.mix(DIG, {"x": 34, "fa": [27, 16.4], "ba": [-18, 13]}), "lin"],
			[6, {"x": 68, "h": 15, "lean": 34, "bow": -5, "yaw": 150, "fa": [14, 14.4], "ba": [-26, 14.4]}, "out"],
			[3, {"x": 60, "h": 20, "lean": 60, "bow": -3.6, "head": 12, "yaw": 180, "r": [-9, -10], "a": -4, "g": 13, "fa": [15, 10], "ba": [-26, 19.4]}, "in"],
			[4, Kit.mix(LEAP, {"x": 14, "yaw": 180}), "lin"]], -23, 180),
		_turn("run_turn_02_tyczka", "Round the pole: the butt end bites, he swings round the shaft with both feet off the ground and lands running back.", [
			[3, {"x": 34, "h": 23, "lean": 22, "bow": -4, "head": 4, "R": [20, 24], "a": 112, "g": 11, "fa": [14, 22.4], "ba": [-22, 14]}, "lin"],
			[4, {"x": 60, "h": 40, "lean": 14, "bow": -4, "head": 8, "r": [9, -4], "a": 92, "yaw": 80, "fa": [20, 14], "ba": [6, 22]}, "out"],
			[4, {"x": 48, "h": 36, "lean": 44, "bow": -3, "r": [4, -4], "a": 50, "yaw": 180, "fa": [18, 16], "ba": [-24, 18]}, "in"],
			[3, Kit.mix(LEAP, {"x": 14, "h": 25, "yaw": 180}), "lin"]], -23, 180),
		_turn("run_turn_03_wir", "Whirl: a turn and a half, low, the spear out wide; the turn itself throws him back the way he came.", [
			[3, {"x": 34, "h": 20, "lean": 28, "bow": -4, "head": 4, "r": [8, -6], "a": 0, "g": 10, "yaw": -30, "fa": [20, 19.4], "ba": [-18, 14]}, "lin"],
			[6, {"x": 66, "h": 17, "lean": 32, "r": [13, -4], "a": -2, "yaw": 280, "fa": [18, 16.4], "ba": [-20, 16.4]}, "out"],
			[4, {"x": 58, "h": 21, "lean": 58, "bow": -3.6, "head": 10, "yaw": 520, "r": [-2, -9], "a": -4, "g": 13, "fa": [15, 11], "ba": [-24, 20.4]}, "in"],
			[4, Kit.mix(LEAP, {"x": 14, "yaw": 540}), "lin"]], -23, 540),
		_turn("run_turn_04_blysk", "Flash: a short hard slide, turned round on the spot, and he is gone the other way, a bolt hanging behind him.", [
			[3, Kit.mix(DIG, {"x": 32, "fa": [27, 16.4], "ba": [-18, 13]}), "lin"],
			[5, {"x": 56, "h": 14, "lean": 42, "bow": -5.5, "head": 8, "yaw": 180, "r": [-13, -6], "a": 4, "fa": [16, 13.4], "ba": [-24, 13.4]}, "out"],
			[2, {}],
			[4, Kit.mix(LEAP, {"x": -44, "h": 22, "lean": 74, "yaw": 180}), "snap"]], -82, 180,
			[{"k": "bolt_dash", "f": 10, "len": 5, "size": 1.0}]),
	]
