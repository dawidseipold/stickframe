extends RefCounted
## The two attacks out of the run (#231, Dawid 2026-12-22). Light: the picked Wheel, lightning behind the cut and
## a thrust that flies on into the run. Heavy: the picked Forest of spikes, Two flashes whose second stab is a
## flight with ice on the point, two turns about his own spear, great ice spikes shooting up behind him. Both sides. Key format: variant_kit.gd.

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


static func _heavy() -> Array[Dictionary]:
	return [
		_flash("attack_run_heavy_09f_las", "Forest of spikes: further, two turns about the spear, a dense row of upright spikes of uneven height behind him.", [
			[3, Kit.mix(DRILL, {"x": 128, "h": 36, "lean": 80}), "snap"], [12, {"x": 278, "h": 38, "roll": 720}, "lin"],
			[3, Kit.mix(Heavy.LONG, {"x": 316, "f": [337, 0], "b": [284, 0], "a": -1, "head": 0}), "hit"]],
			{"x": 330, "f": [351, 0], "b": [299, 0]}, 332,
			[_on_the_point(12, 16), Light._bolt(32, 0.9, 5),
			_spikes(16, 96, 0.5, 4, 48, 41), _spikes(18, 130, 0.36, -8, 48, 42), _spikes(20, 164, 0.66, 6, 48, 43),
			_spikes(23, 200, 0.42, -6, 48, 44), _spikes(25, 234, 0.74, 5, 48, 45), _spikes(28, 268, 0.44, 12, 48, 46)]),
	]
