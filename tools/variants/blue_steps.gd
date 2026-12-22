extends RefCounted
## Blue turning round while he walks and stepping back out of the guard (#231, picked by Dawid 2026-12-22), both sides. The turn
## starts and ends in the picked walk (spear on the shoulder), so that the walk the other way can follow at once.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

## Where the hips are when the walk back begins.
const TURN_X: float = 7.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _turns() + _back():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Both feet on the ground round [param x].
static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


## The walk's first drawing, [param x] further on.
static func _walking(x: float = 0.0, more: Dictionary = {}) -> Dictionary:
	var p: Dictionary = Stance._walks()[0]["start"].duplicate(true)
	p["x"] = float(p["x"]) + x
	for foot: String in ["f", "b"]:
		p[foot] = [p[foot][0] + x, p[foot][1]]
	return Kit.mix(p, more)


## [param phases], then into the walk the other way in [param ticks].
static func _turn(id: String, notes: String, phases: Array, ticks: int) -> Dictionary:
	return Kit.seq(id, notes, phases + [[ticks, _walking(TURN_X, {"yaw": 180, "a": 152}), "io"]], {"start": _walking(), "back": false})


static func _turns() -> Array[Dictionary]:
	return [
		_turn("walk_turn_02_na_piecie", "On the heel: he stops, a beat, and snaps round.", [
			[6, Kit.mix(_feet(6, 9, 6), {"h": 29, "lean": 3, "head": 15}), "out"], [7, {"h": 28, "head": 16}], [5, Kit.mix(_feet(7, 9, 6), {"h": 27, "yaw": 180, "lean": 9, "head": 8, "a": 147}), "snap"], [3, {"ring": 1.5}, "out"]], 7),
	]


static func _back() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false}
	return [
		Kit.seq("step_back_02_odskok", "Hop: both feet leave the ground, low and flat, and he sits down into the guard.", [
			[2, {"h": 24, "lean": 14, "bow": -3}, "out"], [4, {"x": -20, "h": 31, "lean": 12, "bow": -4, "fa": [15, 24], "ba": [-3, 25], "r": [3, -7], "a": 8}, "snap", "takeoff"], [4, Kit.mix(_feet(-36, 13, 12), {"h": 22, "lean": 18, "bow": -4, "head": 2, "r": [-3, -10], "a": 8}), "in", "land"], [2, {}], [6, Kit.guard(-36), "out"]], opts),
	]
