extends RefCounted
## The two attacks out of the run (#231, Dawid 2026-12-22). Light: the picked Wheel, lightning behind the cut and
## a thrust that flies on into the run. Heavy: four versions of Two flashes, whose second stab is a flight with
## ice on the point, turning about his own spear, great ice spikes shooting up behind him. Both sides. Key format: variant_kit.gd.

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
## How far behind his hips the spikes come up: at his feet.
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
		_on("attack_run_light_07c_kolo", "Wheel: the first cut goes on into a full wheel of lightning over a leap, and the thrust shoots out of it.", [
			[4, CUT_UP],
			[6, {"x": 112, "h": 50, "lean": 26, "bow": -4, "head": 6, "r": [8, 5], "a": 336, "g": 8, "fa": [13, 15], "ba": [-10, 20]}, "lin"],
			[3, Kit.mix(THRUST, {"x": 168, "h": 38, "a": 350}), "hit"], [6, Kit.mix(GLIDE, {"x": 244, "a": 355}), "lin"]], 304,
			[_wave(0, 11, 1.6), _flash_at(13, 0.8)]),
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
	e["s"]["sharpness"] = 1.5
	return e


## Great spikes out of the ground at [param x], leaning by [param lean] degrees after him, standing until
## tick [param until].
static func _spikes(at: int, x: float, size: float, lean: float, until: int, seed: int, more: Dictionary = {}) -> Dictionary:
	var e: Dictionary = Light._ice("ice_great_spikes", at, {"to": [x, 0], "s": Kit.mix({"hold_ticks": maxi(until - at - 8, 0), "lean_degrees": lean}, more)}, size, seed)
	return e


## Spikes shooting up right behind him as he flies from [param x0] to [param x1], each bigger than the last.
static func _spike_row(from: int, ticks: int, x0: float, x1: float, count: int, small: float, big: float, lean: float, until: int) -> Array:
	var out: Array = []
	for i in count:
		var u: float = float(i) / (count - 1)
		out.append(_spikes(from + roundi(u * ticks), lerpf(x0, x1, u) - TRAIL_BEHIND, lerpf(small, big, u), lean, until, 31 + i))
	return out


static func _heavy() -> Array[Dictionary]:
	return [
		_flash("attack_run_heavy_09e_kolce", "Spikes: a stab as before, then he shoots forward with ice on the point, turns once about his spear, and great ice spikes shoot out of the ground behind him, each bigger than the last.", [
			[3, Kit.mix(DRILL, {"x": 126, "h": 36}), "snap"], [9, {"x": 236, "h": 38, "roll": 360}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 274, "f": [295, 0], "b": [242, 0], "a": -1, "head": 0}), "hit"]],
			{"x": 286, "f": [307, 0], "b": [255, 0]}, 288,
			[_on_the_point(12, 13), Light._bolt(29, 0.9, 5)] + _spike_row(16, 11, 126, 252, 4, 0.34, 0.72, 20, 46)),
		_flash("attack_run_heavy_09f_las", "Forest of spikes: further, two turns about the spear, a dense row of upright spikes of uneven height behind him.", [
			[3, Kit.mix(DRILL, {"x": 128, "h": 36, "lean": 80}), "snap"], [12, {"x": 278, "h": 38, "roll": 720}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 316, "f": [337, 0], "b": [284, 0], "a": -1, "head": 0}), "hit"]],
			{"x": 330, "f": [351, 0], "b": [299, 0]}, 332,
			[_on_the_point(12, 16), Light._bolt(32, 0.9, 5),
			_spikes(16, 96, 0.5, 4, 48, 41), _spikes(18, 130, 0.36, -8, 48, 42), _spikes(20, 164, 0.66, 6, 48, 43),
			_spikes(23, 200, 0.42, -6, 48, 44), _spikes(25, 234, 0.74, 5, 48, 45), _spikes(28, 268, 0.44, 12, 48, 46)]),
		_flash("attack_run_heavy_09g_lukiem", "In an arc: up off the back leg and over the top turning about the spear, the spikes shooting up under him after his heels; the biggest stands where he came over.", [
			[4, Kit.mix(DRILL, {"x": 134, "h": 62, "lean": 54, "a": 22}), "up"], [8, {"x": 226, "h": 66, "lean": 92, "a": -24, "roll": 360}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 266, "f": [287, 0], "b": [234, 0], "a": -10, "head": 0}), "hit"]],
			{"x": 276, "f": [297, 0], "b": [245, 0]}, 278,
			[_on_the_point(12, 13), Light._bolt(29, 0.9, 5),
			_spikes(17, 104, 0.36, 26, 47, 51), _spikes(20, 142, 0.56, 22, 47, 52), _spikes(24, 192, 0.84, 18, 47, 53)]),
		_flash("attack_run_heavy_09h_wachlarz", "One great fan: low over the ground, one turn, a few spikes on the way, and as the stab lands a huge fan of spikes bursts open behind his back.", [
			[3, Kit.mix(DRILL, {"x": 130, "h": 32}), "snap"], [9, {"x": 246, "h": 34, "roll": 360}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 284, "f": [305, 0], "b": [252, 0], "a": 0, "head": 0}), "hit"]],
			{"x": 296, "f": [317, 0], "b": [265, 0]}, 298,
			[_on_the_point(12, 13), Light._bolt(29, 0.9, 5), _spikes(17, 108, 0.3, 24, 48, 61), _spikes(20, 146, 0.38, 24, 48, 62),
			_spikes(27, 206, 1.0, -6, 48, 63, {"density": 1.8})]),
	]
