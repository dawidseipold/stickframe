extends RefCounted
## Four versions each of the two attacks out of the run Dawid picked (#231, 2026-12-22): the light Scissors with a
## wave of lightning behind every cut and a thrust that flies on into the run, and the heavy Two flashes, whose
## second stab is a flight with ice on the point, turning about his own spear, ice hanging in the
## air behind him. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Heavy := preload("res://tools/variants/blue_heavy_ground.gd")
const Running := preload("res://tools/variants/blue_running.gd")

## The first cut, up out of the run, and the second, down across.
const CUT_UP: Dictionary = {"x": 44, "h": 25, "lean": 6, "bow": -2, "head": 4, "r": [-2, 14], "a": 118, "g": 11, "b": [54, 12]}
const CUT_DOWN: Dictionary = {"x": 74, "h": 23, "lean": 42, "bow": -3, "head": 4, "r": [16, -7], "a": -22, "f": [50, 9], "b": [92, 2]}
## Drawn back for the thrust while the legs run on.
const COIL: Dictionary = {"h": 20, "lean": 50, "bow": -4, "head": 8, "r": [-16, -4], "a": 0, "g": 14}
## The thrust: stretched out behind the point, over the ground.
const THRUST: Dictionary = {"h": 25, "lean": 74, "bow": -2, "head": 4, "r": [21, 3], "a": -1, "g": 12, "fa": [-20, 22], "ba": [-31, 9]}
## Still flying, the front leg already reaching for the next stride.
const GLIDE: Dictionary = {"h": 23, "lean": 68, "bow": -3, "head": 8, "r": [10, -5], "a": -3, "g": 13, "fa": [16, 16], "ba": [-29, 8]}
## Turning about the spear: the body along it, one leg drawn up.
const DRILL: Dictionary = {"h": 38, "lean": 76, "bow": -2, "head": 4, "r": [15, -9], "a": 0, "g": 13, "fa": [-20, 20], "ba": [-32, 5]}
## The first stab of the heavy one stays as it was picked: gone in a flash, a stab, drawn back.
const FIRST_FLASH: int = 4
const FIRST_STAB: int = 7
const DRAWN_BACK: int = 14
const TIP_ICE: float = 0.19
const TRAIL_ICE: float = 0.3
## How far behind his hips it comes up: at his feet.
const TRAIL_BEHIND: float = 28.0
## The flash where a light thrust lands is short: he flies on through it.
const FLASH: int = 2


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _light() + _heavy():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Lightning behind the blade from tick [param from] for [param ticks].
static func _wave(from: int, ticks: int, size: float = 1.4, seed: int = 1) -> Dictionary:
	return {"k": "bolt_swing", "f": from, "len": ticks, "size": size, "seed": seed}


static func _flash_at(at: int, size: float) -> Dictionary:
	return Kit.mix(Light._bolt(at, size, 3), {"len": FLASH})


static func _on(id: String, notes: String, phases: Array, x: float, effects: Array) -> Dictionary:
	return Running._on(id, notes, phases, x, effects, Running._picked_stride())


static func _light() -> Array[Dictionary]:
	return [
		_on("attack_run_light_07a_wypad", "Scissors with a lunge: up, down, up, each with a wave of lightning, and a thrust that flies on into the next stride.", [
			[4, CUT_UP], [3, CUT_DOWN, "hit"],
			[3, {"x": 104, "h": 26, "lean": 14, "bow": -2, "r": [13, 10], "a": 62, "b": [92, 0], "f": [120, 12]}, "hit"],
			[4, Kit.mix(COIL, {"x": 144, "f": [150, 0], "b": [132, 9]}), "lin"],
			[3, Kit.mix(THRUST, {"x": 198}), "hit"], [5, Kit.mix(GLIDE, {"x": 266}), "lin"]], 326,
			[_wave(0, 11), _flash_at(17, 0.8)]),
		_on("attack_run_light_07b_szybki", "Shorter: up, down, and straight out of the low end of the cut into the thrust.", [
			[4, CUT_UP], [3, CUT_DOWN, "hit"],
			[4, Kit.mix(COIL, {"x": 112, "h": 18, "a": -4, "b": [100, 0], "f": [118, 9]}), "lin"],
			[3, Kit.mix(THRUST, {"x": 170, "h": 22}), "hit"], [5, Kit.mix(GLIDE, {"x": 240, "h": 22}), "lin"]], 300,
			[_wave(0, 8, 1.6), _wave(11, 4, 1.0, 4), _flash_at(14, 0.9)]),
		_on("attack_run_light_07c_kolo", "Wheel: the first cut goes on into a full wheel of lightning over a leap, and the thrust shoots out of it.", [
			[4, CUT_UP],
			[6, {"x": 112, "h": 50, "lean": 26, "bow": -4, "head": 6, "r": [8, 5], "a": 336, "g": 8, "fa": [13, 15], "ba": [-10, 20]}, "lin"],
			[3, Kit.mix(THRUST, {"x": 168, "h": 38, "a": 350}), "hit"], [6, Kit.mix(GLIDE, {"x": 244, "a": 355}), "lin"]], 304,
			[_wave(0, 11, 1.6), _flash_at(13, 0.8)]),
		_on("attack_run_light_07d_z_gory", "From above: the cut up lifts him off the ground, he cuts down and up in the air and dives behind the point into the next stride.", [
			[4, Kit.mix(CUT_UP, {"x": 46, "h": 30, "fa": [-16, 27], "ba": [12, 14]})],
			[4, {"x": 98, "h": 54, "lean": 44, "bow": -4, "r": [16, -6], "a": -30, "fa": [10, 14], "ba": [-14, 18]}, "hit"],
			[3, {"x": 136, "h": 57, "lean": 16, "bow": -2, "r": [13, 10], "a": 60}, "hit"],
			[3, Kit.mix(COIL, {"x": 172, "h": 52, "a": -22, "r": [-14, 2], "fa": [8, 16], "ba": [-14, 18]}), "lin"],
			[3, Kit.mix(THRUST, {"x": 222, "h": 36, "lean": 80, "a": -20}), "hit"], [4, Kit.mix(GLIDE, {"x": 274, "a": -10}), "lin"]], 332,
			[_wave(0, 12, 1.6), _flash_at(17, 0.9)]),
	]


## The picked first half, [param second] after it, and the brake at [param x].
static func _flash(id: String, notes: String, second: Array, past: Dictionary, x: float, effects: Array) -> Dictionary:
	var first: Array = [
		[FIRST_FLASH, {"x": 36, "h": 17, "lean": 46, "bow": -4, "r": [-16, -5], "a": 2, "b": [22, 5]}, "lin"],
		[FIRST_STAB - FIRST_FLASH, Kit.mix(Light.LUNGE, {"x": 90, "lean": 42, "r": [20, 1], "a": 4, "f": [110, 0], "b": [60, 0]}), "hit"], [2, {"ring": 2.0}, "out"],
		[DRAWN_BACK - FIRST_STAB - 2, {"x": 98, "h": 17, "lean": 34, "bow": -5, "head": 4, "r": [-16, -5], "a": 2, "f": [111, 0], "b": [82, 0]}, "out"]]
	return Running._stop(id, notes, first + second, past, x,
		[{"k": "bolt_dash", "f": FIRST_FLASH, "len": 4, "size": 0.9}, Light._bolt(FIRST_STAB, 0.7, 2)] + effects, Running._picked_stride())


## A piece of ice on the point of the spear from tick [param from], standing for [param hold] ticks.
static func _on_the_point(from: int, hold: int, size: float = TIP_ICE) -> Dictionary:
	var e: Dictionary = Light._ice("ice_crystal", from, {"air": [0, 40], "s": {"hold_ticks": hold}}, size, 7)
	e["ride"] = true
	return e


## Ice left hanging in the air on a spiral behind him: [param count] crystals from [param x0] to [param x1], one each
## time he has passed.
static func _spiral(from: int, ticks: int, x0: float, x1: float, h: float, wide: float, turns: float, count: int, size: float = TRAIL_ICE) -> Array:
	var out: Array = []
	for i in count:
		var u: float = (i + 0.5) / count
		out.append(Light._ice("ice_crystal", from + roundi(u * ticks) - 1, {"air": [lerpf(x0, x1, u) - TRAIL_BEHIND, h + wide * cos(TAU * turns * u)], "s": {"hold_ticks": 3}}, size * (0.8 + 0.4 * u), 11 + i))
	return out


## Ice out of the ground behind him as he passes over it, each piece bigger than the last.
static func _ground_row(from: int, ticks: int, x0: float, x1: float, count: int) -> Array:
	var out: Array = []
	for i in count:
		var u: float = float(i) / (count - 1)
		out.append(Light._ice("ice_spike", from + roundi(u * ticks), {"to": [lerpf(x0, x1, u) - TRAIL_BEHIND, 0]}, lerpf(0.14, 0.36, u), 21 + i))
	return out


static func _heavy() -> Array[Dictionary]:
	return [
		_flash("attack_run_heavy_09a_wiertlo", "Drill: a stab as before, then he shoots forward with ice on the point, turns once about his spear and leaves ice hanging behind him.", [
			[3, Kit.mix(DRILL, {"x": 126, "h": 36}), "snap"], [9, {"x": 226, "h": 38, "roll": 360}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 264, "f": [285, 0], "b": [232, 0], "a": -1, "head": 0}), "hit"]],
			{"x": 276, "f": [297, 0], "b": [245, 0]}, 278,
			[_on_the_point(12, 13), Light._bolt(29, 0.9, 5)] + _spiral(17, 9, 126, 226, 40, 14, 1.0, 5)),
		_flash("attack_run_heavy_09b_dwa_obroty", "Twice round: faster and further, two turns about the spear, a denser spiral of small ice.", [
			[3, Kit.mix(DRILL, {"x": 128, "h": 36, "lean": 80}), "snap"], [12, {"x": 268, "h": 38, "roll": 720}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 306, "f": [327, 0], "b": [274, 0], "a": -1, "head": 0}), "hit"]],
			{"x": 320, "f": [341, 0], "b": [289, 0]}, 322,
			[_on_the_point(12, 16), Light._bolt(32, 0.9, 5)] + _spiral(17, 12, 128, 268, 40, 17, 2.0, 8, 0.24)),
		_flash("attack_run_heavy_09c_lukiem", "In an arc: up off the back leg, over the top turning about the spear, and down behind the point; ice bursts where it lands.", [
			[4, Kit.mix(DRILL, {"x": 134, "h": 56, "lean": 54, "a": 22}), "up"], [8, {"x": 218, "h": 58, "lean": 92, "a": -24, "roll": 360}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 254, "f": [275, 0], "b": [222, 0], "a": -10, "head": 0}), "hit"]],
			{"x": 264, "f": [285, 0], "b": [233, 0]}, 266,
			[_on_the_point(12, 13), Light._ice("ice_spike", 28, {"to": [348, 0]}, 0.34, 5)] + _spiral(18, 8, 134, 218, 62, 12, 1.0, 4)),
		_flash("attack_run_heavy_09d_lodowy_slad", "A trail of ice: low over the ground, one turn, ice grows bigger and bigger behind him, and a big crystal opens at the point.", [
			[3, Kit.mix(DRILL, {"x": 130, "h": 32}), "snap"], [9, {"x": 238, "h": 34, "roll": 360}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 276, "f": [297, 0], "b": [244, 0], "a": 0, "head": 0}), "hit"]],
			{"x": 286, "f": [307, 0], "b": [255, 0]}, 288,
			[_on_the_point(12, 12, 0.22), Light._ice("ice_crystal", 28, {"air": [350, 26]}, 0.5, 9)] + _ground_row(16, 10, 130, 250, 5)),
	]
