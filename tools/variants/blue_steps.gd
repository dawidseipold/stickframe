extends RefCounted
## Blue turning round while he walks and stepping back out of the guard (#231), four ways each, both sides. The turn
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


## [param phases], then into the walk the other way in [param ticks]; [param a]: the spear's angle there.
static func _turn(id: String, notes: String, phases: Array, ticks: int, a: float = 152.0) -> Dictionary:
	return Kit.seq(id, notes, phases + [[ticks, _walking(TURN_X, {"yaw": 180, "a": a}), "io"]], {"start": _walking(), "back": false})


static func _turns() -> Array[Dictionary]:
	return [
		_turn("walk_turn_01_ciezko", "Heavy: he stops on the front foot, the whole body turns slowly over it, the spear stays on his shoulder.", [
			[7, Kit.mix(_feet(6, 9, 6), {"h": 29.5, "lean": 5, "head": 14}), "out"], [11, Kit.mix(_feet(7, 6, 5), {"h": 30.5, "yaw": 125, "lean": 5, "head": 12}), "io"]], 9),
		_turn("walk_turn_02_na_piecie", "On the heel: he stops, a beat, and snaps round.", [
			[6, Kit.mix(_feet(6, 9, 6), {"h": 29, "lean": 3, "head": 15}), "out"], [7, {"h": 28, "head": 16}], [5, Kit.mix(_feet(7, 9, 6), {"h": 27, "yaw": 180, "lean": 9, "head": 8, "a": 147}), "snap"], [3, {"ring": 1.5}, "out"]], 7),
		_turn("walk_turn_03_pod_wlocznia", "Under the spear: the shaft keeps its place, he turns under it and takes it onto the other shoulder.", [
			[6, Kit.mix(_feet(6, 9, 6), {"h": 29, "lean": 3, "head": 8, "r": [5, 8], "a": 158}), "out"], [9, Kit.mix(_feet(7, 7, 5), {"h": 30, "yaw": 180, "r": [3, 15], "a": 28, "lean": 4}), "io"]], 10),
		_turn("walk_turn_04_zamach", "Swing: the spear goes off the shoulder in one low circle, he turns with it, and it lands on the shoulder again.", [
			[5, Kit.mix(_feet(6, 10, 7), {"h": 27.5, "lean": 9, "r": [6, 6], "a": 95}), "in"], [7, Kit.mix(_feet(7, 9, 7), {"h": 26.5, "yaw": 180, "lean": 12, "bow": -4, "r": [13, 0], "a": -30}), "lin"], [4, {"h": 28, "r": [9, 8], "a": -150}, "lin"]], 7, -208.0),
	]


static func _back() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false}
	return [
		Kit.seq("step_back_01_krok", "Step: one long heavy step back, the point stays on the opponent.", [
			[2, {"x": -3, "h": 27.5, "lean": 9}, "out"], [5, Kit.mix(_feet(-20, 17, 15), {"h": 23, "lean": 20, "bow": -4, "head": 2, "r": [11, -5], "a": 4}), "snap"], [4, {"h": 22.5, "ring": 1.5}, "out"], [7, Kit.guard(-24), "io"]], opts),
		Kit.seq("step_back_02_odskok", "Hop: both feet leave the ground, low and flat, and he sits down into the guard.", [
			[2, {"h": 24, "lean": 14, "bow": -3}, "out"], [4, {"x": -20, "h": 31, "lean": 12, "bow": -4, "fa": [15, 24], "ba": [-3, 25], "r": [3, -7], "a": 8}, "snap", "takeoff"], [4, Kit.mix(_feet(-36, 13, 12), {"h": 22, "lean": 18, "bow": -4, "head": 2, "r": [-3, -10], "a": 8}), "in", "land"], [2, {}], [6, Kit.guard(-36), "out"]], opts),
		Kit.seq("step_back_03_slizg", "Slide: he pushes off and slides back low on both feet, the point drags along the ground.", [
			[2, {"x": -3, "h": 25, "lean": 18, "bow": -3, "r": [2, -8], "a": -12}, "out"], [3, Kit.mix(_feet(-24, 18, 16), {"h": 20, "lean": 28, "bow": -5, "head": 2, "r": [8, -8], "a": -25}), "snap"], [6, Kit.mix(_feet(-40, 18, 16), {"h": 19.5, "ring": 1.5}), "out"], [7, Kit.guard(-41), "io"]], opts),
		Kit.seq("step_back_04_ciecie", "Cut: he steps back and the spear cuts up in front of him, so that nobody follows.", [
			[3, {"x": -2, "h": 25, "lean": 18, "bow": -4, "r": [-2, -13], "a": -28}, "out"], [4, Kit.mix(_feet(-20, 14, 14), {"h": 28, "lean": 2, "bow": -2, "r": [11, 9], "a": 72}), "snap"], [3, {"r": [8, 10], "a": 84, "ring": 2.0}, "out"], [7, Kit.guard(-22), "io"]], opts),
	]
