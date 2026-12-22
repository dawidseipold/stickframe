extends RefCounted
## Blue's guard broken on the ground and in the air, and getting up again (#231), no. 1, 1 and 3 of four each, picked
## by Dawid (2026-12-22). The stagger lasts a second, as in the game; in the air he falls and stays down on his
## back, and getting up starts in that lying pose. The blow comes from the right; the back is never hollow. Both
## sides ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Blocks := preload("res://tools/variants/blue_blocks.gd")
## Really flat on his back (Dawid 2026-12-22): head, back, legs and arms in one line on the ground, the head away
## from the opponent, the spear beside him.
const LYING: Dictionary = {"h": 3, "lean": -90, "bow": 0, "head": -46, "fa": [33, 0], "ba": [33, 0], "r": [22, 0], "a": 180, "l": [23, 0]}
## The blow through the guard: the arms fly open.
const OPEN: Dictionary = {"lean": -14, "bow": 0, "head": -28, "r": [-4, 16], "a": 128, "l": [-12, 13]}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _ground() + _air() + _up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


static func _lie(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(LYING, {"x": x}), more)


## Out of the block: the shaft across, low on both feet.
static func _ground() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(Kit.mix(_feet(0, 14, 17), {"h": 24, "lean": 10, "bow": -4}), Blocks._across(0.0, 11.0))}
	return [
		Kit.seq("guard_break_01_kolano", "Knee: the arms fly open, two steps back, he drops onto one knee and holds himself up on the spear.", [
			[2, Kit.mix(OPEN, {"x": -7, "h": 29, "f": [8, 4], "b": [-19, 0]}), "hit"],
			[5, {"x": -20, "h": 28, "lean": -8, "head": -18, "f": [-6, 5], "b": [-36, 0], "r": [-2, 12], "a": 112}, "lin"],
			[6, {"x": -32, "h": 16, "lean": 28, "bow": -5, "head": 20, "f": [-18, 0], "b": [-49, 2], "R": [16, 17], "a": 90, "grip": true, "g": 20}, "in", "land"],
			[3, {"h": 15, "lean": 34, "ring": 1.5}, "out"],
			[14, {"h": 16.5, "lean": 30, "head": 26}], [14, {"h": 15.5, "lean": 33, "head": 24}],
			[8, {"x": -31, "h": 25, "lean": 18, "bow": -3, "head": 4, "R": [14, 20], "b": [-46, 0]}, "out"],
			[8, Kit.guard(-29), "out"]], opts),
	]


static func _air() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(Kit.mix(Kit.AIR, {"lean": 8, "bow": -4, "fa": [14, 14], "ba": [3, 20]}), Blocks._across(0.0, 11.0))}
	var bounce := func(x: float) -> Array: return [[3, _lie(x - 5, {"h": 9, "lean": -78, "bow": -3, "head": -30, "fa": [31, 5], "ba": [30, 5]}), "out"], [3, _lie(x - 9), "in"], [24, {}]]
	return [
		Kit.seq("guard_break_air_01_kamien", "Stone: the arms fly open and he drops straight down onto his back.", [
			[2, Kit.mix(OPEN, {"x": -7, "h": 85, "fa": [15, 22], "ba": [6, 27]}), "hit"],
			[5, {"x": -16, "h": 86, "lean": -34, "head": -10, "bow": -2, "fa": [22, 18], "ba": [14, 24]}, "out"],
			[9, {"x": -26, "h": 14, "lean": -72, "fa": [22, -18], "ba": [15, -24], "r": [2, 19], "l": [6, 18], "a": 140}, "in"],
			[1, _lie(-28), "lin", "land"]] + bounce.call(-28), opts),
	]


static func _up() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(LYING, {"grip": false})}
	return [
		Kit.seq("get_up_03_sprezynka", "Kip: the knees to his chest, the legs whip up and throw him onto his feet.", [
			[4, {"x": -5, "h": 14, "fa": [0, -27], "ba": [-7, -25], "bow": -7, "head": 18, "L": [-20, 1]}, "out"],
			[2, {"h": 13}],
			[4, {"x": 6, "h": 34, "lean": -28, "bow": 0, "head": 4, "fa": [19, 22], "ba": [13, 26], "l": [-10, 6], "r": [-4, 6], "a": 120}, "snap", "takeoff"],
			[4, Kit.mix(_feet(16, 11, 14), {"h": 18, "lean": 30, "bow": -5, "head": -4, "r": [-4, -8], "a": 16, "grip": true, "g": 14}), "in", "land"],
			[3, {}],
			[5, Kit.guard(16), "out"]], opts),
	]
