extends RefCounted
## Blue into, out of and round in the run (#231, picked by Dawid 2026-12-22): the start, the stop and the turn, in
## the manner of the run he picked and joined to it in its own pose and at its speed. Both sides. A turn ends running the other way with the spear still in the same hand, so "<id>_lewo" goes on
## into the run to the right. Key format: variant_kit.gd.
## Once the body has turned, feet are given from the hips (fa, ba): ahead is where he faces.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Running := preload("res://tools/variants/blue_running.gd")

## Off the push, both legs open: the front one thrown out, the back one still straight behind.
const LEAP: Dictionary = {"h": 24, "lean": 70, "bow": -2.2, "head": 7, "r": [-7, -11], "a": -8, "g": 13, "fa": [25, 11], "ba": [-31, 10]}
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
		_start("run_start_02_blysk", "Flash: a breath down, and he is gone; a bolt hangs where he passed and he is already in the stride.", [
			[4, {"x": -4, "h": 16, "lean": 38, "bow": -5, "head": 8, "r": [-13, -6], "a": 4, "b": [-19, 0]}, "out"],
			[4, Kit.mix(LEAP, {"x": 104, "h": 22, "lean": 74}), "snap"]], 142,
			[{"k": "bolt_dash", "f": 4, "len": 5, "size": 1.0}]),
	]


static func _stops() -> Array[Dictionary]:
	return [
		_stop("run_stop_01_poslizg", "Slide: the front foot digs in, he sinks behind it and slides out low, then comes up out of his knees.", [
			[3, Kit.mix(DIG, {"x": 34, "f": [61, 0.6], "ba": [-18, 13]}), "lin"],
			[7, {"x": 82, "h": 14.5, "lean": 10, "bow": -5, "f": [109, 0.6], "b": [58, 0.6]}, "out"],
			[4, {"x": 90, "h": 16, "lean": 40, "bow": -5.5, "head": 4, "r": [-8, -7], "a": 2, "f": [111, 0.6], "b": [64, 0.6]}, "out"]], 92),
	]


static func _turns() -> Array[Dictionary]:
	return [
		_turn("run_turn_04_blysk", "Flash: a short hard slide, turned round on the spot, and he is gone the other way, a bolt hanging behind him.", [
			[3, Kit.mix(DIG, {"x": 32, "fa": [27, 16.4], "ba": [-18, 13]}), "lin"],
			[5, {"x": 56, "h": 14, "lean": 42, "bow": -5.5, "head": 8, "yaw": 180, "r": [-13, -6], "a": 4, "fa": [16, 13.4], "ba": [-24, 13.4]}, "out"],
			[2, {}],
			[4, Kit.mix(LEAP, {"x": -44, "h": 22, "lean": 74, "yaw": 180}), "snap"]], -82, 180,
			[{"k": "bolt_dash", "f": 10, "len": 5, "size": 1.0}]),
	]
