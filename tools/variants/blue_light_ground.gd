extends RefCounted
## Blue's light attacks from standing on the ground (#231, Dawid 2026-12-22: "very dynamic and fast",
## ice and lightning lighter than in skills and not in every move, the ones Dawid picked): straight ahead,
## diagonally up and straight up. Each comes twice: "<id>" to the right and "<id>_lewo" to the
## left, the same motion turned round, so the spear stays in his right hand (Kit "left").
## Every blow lands 1-2 drawings after a short, deep wind-up and the whole body travels with it.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")

## Ticks from the last pose back to the guard.
const BACK: int = 9
## Small ice of a light blow: up at once, gone at once.
const QUICK_ICE: Dictionary = {"grow_ticks": 3, "hold_ticks": 0, "crack_ticks": 6, "clear_ticks": 8, "mist": 0.4,
	"push": SFIceSettings.Push.SIDE, "front_speed": 40.0, "tail_ticks": 42, "air_fade_ticks": 10}
## Ticks at the end of that ice when only dust is left.
const QUICK_ICE_FADE: int = 10
## Coiled on the back leg, the spear drawn back along its line.
const COIL: Dictionary = {"x": -7, "h": 20, "lean": 12, "bow": -3, "head": 0, "f": [9, 0], "b": [-20, 0], "r": [-16, -7], "a": 2, "g": 15}
## A flat, long lunge.
const LUNGE: Dictionary = {"x": 22, "h": 18, "lean": 38, "bow": -3, "head": -10, "f": [41, 0], "b": [-8, 0], "r": [18, -1], "a": 0, "g": 12}
## Body and spear in one line at forty-five degrees.
const RISE: Dictionary = {"x": 8, "h": 32, "lean": 22, "bow": 1, "head": -14, "f": [17, 0], "b": [-7, 1], "r": [16, 13], "a": 46, "g": 12}
## Down on one knee, wound up under the spear.
const KNEEL: Dictionary = {"x": 0, "h": 15, "lean": 16, "bow": -4, "head": -6, "f": [15, 0], "b": [-16, 0], "r": [8, -9], "a": 86, "g": 12}
## Stretched under a spear that points straight up.
const REACH: Dictionary = {"x": 1, "h": 32.6, "lean": -4, "bow": 2, "head": -10, "f": [7, 0], "b": [-6, 1], "r": [5, 21], "a": 90, "g": 12}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _diagonal() + _up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


static func _move(id: String, notes: String, phases: Array, effects: Array = [], more: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases, Kit.mix({"back": BACK, "effects": effects, "ice_fade": QUICK_ICE_FADE}, more))


static func _bolt(at: int, size: float = 0.6, seed: int = 1) -> Dictionary:
	return {"k": "bolt_fist", "f": at, "len": 6, "size": size, "seed": seed}


static func _charge(from: int, ticks: int) -> Dictionary:
	return {"k": "bolt_weapon", "f": from, "len": ticks, "size": 0.7, "amount": 0.75}


static func _ice(kind: String, at: int, place: Dictionary, size: float, seed: int = 1) -> Dictionary:
	var effect: Dictionary = Kit.mix({"k": kind, "f": at, "size": size, "seed": seed}, place)
	effect["s"] = Kit.mix(QUICK_ICE, place.get("s", {}))
	return effect


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_side_light_05_mlynek", "Windmill: the butt end hits first, the spear rolls back over the top and the blade follows from above.", [
			[4, {"x": -3, "h": 25, "lean": -4, "r": [-2, 0], "a": 70, "g": 10, "b": [-14, 0]}, "out"],
			[3, {"x": 9, "h": 23, "lean": 24, "bow": -2, "r": [17, -3], "a": 182, "f": [25, 0], "b": [-11, 0]}, "hit"],
			[4, {"x": 13, "h": 31, "lean": -4, "r": [3, 14], "a": 96, "g": 9}, "out"],
			[3, {"x": 24, "h": 18, "lean": 36, "bow": -3, "r": [18, -4], "a": -8, "g": 13, "f": [43, 0], "b": [-4, 0]}, "hit"],
			[5, {"x": 27, "ring": 2.5}, "out"]]),
	]


static func _diagonal() -> Array[Dictionary]:
	return [
		_move("attack_diag_light_04_kolec", "Hook: the butt cracks up under the chin, the spear spins round his hand, the blade finishes.", [
			[4, {"x": -2, "h": 19, "lean": 22, "bow": -3, "r": [2, -12], "a": 118, "g": 10, "b": [-15, 0]}, "out"],
			[3, {"x": 9, "h": 31, "lean": 4, "r": [17, 10], "a": 226, "f": [21, 0], "b": [-7, 0]}, "hit"],
			[5, {"x": 11, "h": 25, "lean": 6, "r": [-4, 0], "a": 390, "g": 9}, "in"],
			[2, Kit.mix(RISE, {"x": 20, "f": [31, 0], "b": [3, 1], "a": 406}), "hit"],
			[5, {"ring": 2.0}, "out"]]),
	]


## All of them come off the knees: he drops, and the legs straighten the blow up to the point
## (Dawid 2026-12-22). The feet stay on the ground.
static func _up() -> Array[Dictionary]:
	return [
		_move("attack_up_light_08_kolano", "Knee drive: he comes up off one leg, the back knee drives up with the spear.", [
			[4, Kit.mix(KNEEL, {"x": -3}), "out"], [1, {"h": 14}],
			[3, Kit.mix(REACH, {"x": 8, "h": 32.8, "lean": -2, "f": [9, 0], "b": [17, 21]}), "hit"],
			[5, {"x": 9, "ring": 2.0}, "out"]]),
	]
