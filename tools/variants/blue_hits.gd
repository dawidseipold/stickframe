extends RefCounted
## Blue taking a hit, fast (#231): a light one and a heavy one on the ground, and one in the air, four ways each.
## The blow comes from the right and throws him at once; the whole body goes with it and the back is never hollow
## (Dawid 2026-12-22). Both sides ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
## Folded over the blow.
const FOLDED: Dictionary = {"lean": 48, "bow": -6, "head": 22, "r": [12, -4], "a": -5}
## Rolled up loosely while he tumbles.
const TUMBLE: Dictionary = {"lean": 10, "bow": -5, "head": 10, "r": [10, -6], "fa": [14, 13], "ba": [6, 18]}
## Where the spear sticks in the ground when he catches himself on it.
const PLANT: float = -46.0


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
		Kit.seq("hit_light_02_brzuch", "Stomach: he folds round the blow, it lifts him off his feet and he lands sliding.", [
			[2, Kit.mix(FOLDED, {"x": -9, "h": 29, "fa": [13, 23], "ba": [3, 25]}), "hit"],
			[3, Kit.mix(_feet(-19, 15, 12), {"h": 24, "lean": 52, "head": 26}), "out"],
			[4, Kit.mix(_feet(-24, 14, 15), {"h": 22, "lean": 40, "head": 8}), "out"],
			[6, Kit.guard(-23), "out"]], {"back": false}),
		Kit.seq("hit_light_03_obrot", "Turn: the blow spins him once round, he goes with it and stops low, facing the opponent again.", [
			[2, {"x": -5, "h": 29, "lean": -6, "bow": 0, "head": -18, "yaw": -85, "r": [8, -2], "a": 12, "b": [-18, 0]}, "hit"],
			[6, Kit.mix(_feet(-16, 9, 10), {"h": 27, "lean": 8, "bow": -2, "head": 0, "yaw": -290, "r": [12, -4], "a": 4}), "lin"],
			[3, Kit.mix(_feet(-20, 14, 18), {"h": 21, "lean": 24, "bow": -4, "head": -8, "yaw": -360, "r": [-9, -5], "a": 2}), "out"],
			[2, {}],
			[6, Kit.guard(-19, {"yaw": -360}), "out"]], {"back": false}),
		Kit.seq("hit_light_04_spokojny", "Calm: only the head goes round with the blow; upright, one arm down, he slides back a little and turns his eyes to the opponent again.", [
			[2, {"x": -3, "h": 31.5, "lean": -4, "bow": 0, "head": -26, "yaw": -40, "l": [-3, -21], "r": [2, -20], "a": 16, "f": [5, 0], "b": [-9, 0]}, "hit"],
			[5, Kit.mix(_feet(-12, 7, 7), {"lean": 0, "head": -20, "yaw": -30}), "out"],
			[6, {}],
			[4, {"yaw": 0, "head": 10, "lean": 1}, "out"],
			[3, {}],
			[6, Kit.guard(-12), "out"]], {"back": false}),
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
		Kit.seq("hit_heavy_02_wir", "Whirl: the blow spins him twice through the air, he lands low on one hand and slides.", [
			[2, {"x": -9, "h": 32, "lean": -8, "bow": 0, "head": -20, "yaw": -90, "r": [12, 2], "a": 8, "fa": [6, 28], "ba": [-8, 29]}, "hit"],
			[8, {"x": -42, "h": 35, "lean": 10, "bow": -2, "head": 0, "yaw": -620, "r": [16, -2], "a": 2, "fa": [8, 28], "ba": [-12, 28]}, "lin"],
			[3, Kit.mix(_feet(-54, 16, 24), {"h": 14, "lean": 60, "bow": -5, "head": -26, "yaw": -720, "L": [17, 1], "r": [-12, 6], "a": 14}), "out", "land"],
			[6, Kit.mix(_feet(-68, 16, 24), {"L": [17, 1]}), "out"],
			[3, {}],
			[8, Kit.guard(-66, {"yaw": -720}), "out"]], {"back": false}),
		Kit.seq("hit_heavy_03_salto", "Somersault: it takes him off his feet, he goes over backwards once and lands on them, sliding low.", [
			[2, {"x": -9, "h": 32, "lean": -14, "bow": 0, "head": -22, "flip": -25, "r": [8, 2], "a": 30, "fa": [16, 22], "ba": [9, 26]}, "hit"],
			[4, Kit.mix(TUMBLE, {"x": -26, "h": 56, "flip": -140, "a": 20, "tilt": 52}), "out"],
			[4, {"x": -42, "h": 54, "flip": -275}, "lin"],
			[3, Kit.mix(_feet(-54, 17, 22), {"h": 17, "lean": 38, "bow": -5, "head": -12, "flip": -360, "tilt": 0, "r": [-10, -2], "a": 6}), "in", "land"],
			[6, Kit.mix(_feet(-70, 17, 22), {"h": 18}), "out"],
			[3, {}],
			[7, Kit.guard(-68, {"flip": -360}), "out"]], {"back": false}),
		Kit.seq("hit_heavy_04_na_wloczni", "On the spear: thrown back he stabs it into the ground and flies out behind it like a flag, then comes down on his feet.", [
			[2, {"x": -10, "h": 31, "lean": -14, "bow": 0, "head": -24, "r": [8, 4], "a": 40, "fa": [18, 21], "ba": [10, 26]}, "hit"],
			[4, {"x": -40, "h": 38, "lean": 20, "bow": -2, "head": -10, "R": [PLANT + 40, 62], "a": -66, "fa": [6, 27], "ba": [-8, 29]}, "out"],
			[2, {"x": -66, "h": 44, "lean": 62, "bow": 0, "head": -34, "R": [PLANT + 66, 51], "a": -92, "g": -12, "fa": [-24, 19], "ba": [-29, 13]}, "lin", "plant"],
			[4, {"x": -72, "h": 48, "lean": 76, "R": [PLANT + 72, 51], "a": -90, "fa": [-31, 6], "ba": [-32, 0], "ring": 2.0}, "out"],
			[4, Kit.mix(_feet(-68, 11, 17), {"h": 22, "lean": 30, "bow": -4, "head": -10, "R": [PLANT + 68, 49], "a": -88}), "in", "land"],
			[3, {"h": 21}, "out"],
			[4, Kit.mix(_feet(-66, 11, 17), {"h": 26, "lean": 14, "bow": -2, "r": [4, 4], "a": 40, "g": 14}), "snap"],
			[6, Kit.guard(-66), "out"]], {"back": false}),
	]


static func _air() -> Array[Dictionary]:
	var opts: Dictionary = {"start": Kit.AIR, "back": false}
	return [
		Kit.seq("hit_air_01_zgiety", "Folded: he shuts round the blow and flies back with it, arms and legs trailing.", [
			[2, Kit.mix(FOLDED, {"x": -10, "lean": 54, "r": [15, -2], "a": -12, "fa": [21, 13], "ba": [15, 18]}), "hit"],
			[9, {"x": -52, "h": 91, "lean": 68, "head": 28, "r": [19, 2], "a": -4, "fa": [27, 4], "ba": [22, 11]}, "out"],
			[9, {"x": -80, "h": 82, "lean": 40, "bow": -4, "head": 10, "r": [8, -8], "a": 4, "fa": [14, 19], "ba": [2, 26]}],
			[4, Kit.mix(Kit.AIR, {"x": -84, "h": 78}), "out"]], opts),
		Kit.seq("hit_air_02_sruba", "Screw: the blow spins him twice about himself, long legs and the spear flying round.", [
			[2, {"x": -9, "lean": -10, "bow": 0, "head": -20, "yaw": -80, "r": [12, 0], "a": 10, "fa": [8, 28], "ba": [-6, 30]}, "hit"],
			[12, {"x": -56, "h": 91, "lean": 14, "bow": -2, "head": 4, "yaw": -660, "r": [18, -2], "a": 0, "fa": [10, 27], "ba": [-14, 27]}, "out"],
			[6, {"x": -74, "h": 85, "lean": 18, "bow": -3, "yaw": -720, "r": [4, -8], "a": 6}, "out"],
			[4, Kit.mix(Kit.AIR, {"x": -80, "h": 80, "yaw": -720}), "out"]], opts),
		Kit.seq("hit_air_03_koziolek", "Tumble: over backwards twice, limbs loose.", [
			[2, {"x": -9, "lean": -12, "bow": 0, "head": -22, "flip": -30, "r": [10, 2], "a": 30, "fa": [17, 20], "ba": [9, 25]}, "hit"],
			[7, Kit.mix(TUMBLE, {"x": -42, "h": 94, "flip": -350, "a": 20}), "lin"],
			[8, {"x": -72, "h": 90, "flip": -690, "fa": [12, 19], "ba": [-2, 25]}, "out"],
			[5, Kit.mix(Kit.AIR, {"x": -82, "h": 80, "flip": -720}), "out"]], opts),
		Kit.seq("hit_air_04_opanowany", "Under control: once over backwards, then he throws himself open, cuts the turn short with the spear and faces the opponent.", [
			[2, {"x": -9, "lean": -12, "bow": 0, "head": -22, "flip": -30, "r": [10, 2], "a": 30, "fa": [17, 20], "ba": [9, 25]}, "hit"],
			[7, Kit.mix(TUMBLE, {"x": -40, "h": 95, "flip": -330, "a": 40}), "lin"],
			[3, {"x": -52, "h": 95, "flip": -360, "lean": 12, "bow": -1, "head": -4, "l": [-14, 12], "r": [16, 4], "a": -8, "fa": [12, 27], "ba": [-18, 25]}, "snap"],
			[5, {"x": -62, "h": 92, "ring": 2.0}, "out"],
			[5, Kit.mix(Kit.AIR, {"x": -68, "h": 86, "flip": -360}), "out"]], opts),
	]
