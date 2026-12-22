extends RefCounted
## Blue taking a hit, fast (#231): a light one and a heavy one on the ground, and one in the air (no. 1 of four each,
## picked by Dawid 2026-12-22).
## The blow comes from the right and throws him at once; the whole body goes with it and the back is never hollow.
## Both sides ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
## Folded over the blow.
const FOLDED: Dictionary = {"lean": 48, "bow": -6, "head": 22, "r": [12, -4], "a": -5}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _light() + _heavy() + _air():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Both feet on the ground round [param x].
static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


static func _light() -> Array[Dictionary]:
	return [
		Kit.seq("hit_light_01_glowa", "Head: it snaps back, the shoulder and the spear go after it, half a step, and he is back.", [
			[2, {"x": -4, "h": 29, "lean": -10, "bow": 0, "head": -32, "yaw": -30, "r": [2, -2], "a": 44, "b": [-19, 0]}, "hit"],
			[4, Kit.mix(_feet(-11, 13, 16), {"h": 25, "lean": 6, "bow": -3, "head": -14, "yaw": -48, "r": [-6, -6], "a": 34}), "out"],
			[2, {}],
			[6, Kit.guard(-10, {"yaw": 0}), "out"]], {"back": false}),
	]


static func _heavy() -> Array[Dictionary]:
	return [
		Kit.seq("hit_heavy_01_hamuje", "Brake: folded over the blow he flies back, drives the point into the ground and brakes on it, both feet sliding.", [
			[2, Kit.mix(FOLDED, {"x": -12, "h": 30, "fa": [17, 21], "ba": [8, 24]}), "hit"],
			[4, Kit.mix(_feet(-34, 17, 12), {"h": 25, "lean": 46, "head": 10, "r": [9, -5], "a": -37}), "out"],
			[8, Kit.mix(_feet(-62, 16, 17), {"h": 21, "lean": 42, "head": -6, "r": [10, -2], "a": -36, "ring": 1.5}), "out"],
			[3, {}],
			[3, Kit.mix(_feet(-61, 13, 20), {"h": 25, "lean": 22, "bow": -3, "r": [2, 4], "a": 48}), "snap"],
			[7, Kit.guard(-60), "out"]], {"back": false}),
	]


static func _air() -> Array[Dictionary]:
	var opts: Dictionary = {"start": Kit.AIR, "back": false}
	return [
		Kit.seq("hit_air_01_zgiety", "Folded: he shuts round the blow and flies back with it, arms and legs trailing.", [
			[2, Kit.mix(FOLDED, {"x": -10, "lean": 54, "r": [15, -2], "a": -12, "fa": [21, 13], "ba": [15, 18]}), "hit"],
			[9, {"x": -52, "h": 91, "lean": 68, "head": 28, "r": [19, 2], "a": -4, "fa": [27, 4], "ba": [22, 11]}, "out"],
			[9, {"x": -80, "h": 82, "lean": 40, "bow": -4, "head": 10, "r": [8, -8], "a": 4, "fa": [14, 19], "ba": [2, 26]}],
			[4, Kit.mix(Kit.AIR, {"x": -84, "h": 78}), "out"]], opts),
	]
