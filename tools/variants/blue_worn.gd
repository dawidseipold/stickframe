extends RefCounted
## Blue worn out (#231, picked by Dawid 2026-12-22): losing his balance, standing tired (a loop) and getting up slowly
## after a knockdown, both sides. All of it plain and heavy, the back never hollow. Getting up starts flat on his back, as
## he lies after the guard broken in the air. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")
const Broken := preload("res://tools/variants/blue_broken.gd")

## One heavy breath (ticks).
const PANT: int = 76
const PANT_STEP: int = 2


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _off_balance() + _tired() + _get_up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Both feet on the ground round [param x].
static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


static func _off_balance() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false}
	return [
		Kit.seq("off_balance_02_do_tylu", "Back: he tips over his heels, the back foot stamps down far behind him and stops it.", [
			[5, {"x": -7, "h": 31, "lean": -13, "bow": 0, "head": -10, "fa": [15, 27], "b": [-9, 0], "r": [8, 5], "a": 48}, "in"],
			[4, Kit.mix(_feet(-19, 13, 18), {"h": 22, "lean": 14, "bow": -5, "head": 12, "r": [-2, -10], "a": 6, "ring": 3.0}), "in", "land"], [7, {"h": 21, "head": 17}, "out"], [9, Kit.guard(-20)]], opts),
	]


## A loop of one heavy breath in [param base], [param sway] as in Stance.
static func _pant(id: String, notes: String, base: Dictionary, sway: Dictionary) -> Dictionary:
	var keys: Array = []
	for at in range(0, PANT + 1, PANT_STEP):
		keys.append([at, Stance._swayed(base, sway, PANT, at), "lin"])
	return Stance._loop(id, notes, keys)


static func _tired() -> Array[Dictionary]:
	return [
		_pant("tired_04_zwieszony", "Hanging: he stands, the arms and the head hang, the point rests on the ground in front of him, only the shoulders go up and down.",
			{"x": 0, "h": 29, "lean": 15, "bow": -4.5, "head": 34, "f": [8, 0], "b": [-9, 0], "r": [2, -21], "a": -25, "l": [-2, -21]},
			{"h": [1.2, 1], "lean": [3.8, 1], "head": [6.0, 1], "bow": [1.2, 1], "r": [[0.0, 0.9], 1], "l": [[0.8, 0.9], 1], "a": [1.0, 1]}),
	]


static func _get_up() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(Broken.LYING, {"grip": false})}
	return [
		Kit.seq("get_up_slow_02_reka", "Hand: over the side onto one hand and one knee, the head hanging, he pushes the ground away and stands up.", [
			[11, {"x": 2, "h": 8, "lean": -28, "bow": -4, "head": 10, "f": [26, 0], "b": [18, 0], "r": [6, -8], "a": 176, "L": [-17, 1]}],
			[11, {"x": 8, "h": 16, "lean": 52, "bow": -6, "head": 18, "f": [18, 0], "b": [-11, 0], "r": [-6, -11], "a": 190, "L": [23, 2]}, "io", "land"], [10, {"h": 15.5, "head": 26, "L": [23, 2]}],
			[11, {"x": 11, "h": 25, "lean": 32, "bow": -5, "head": 16, "b": [-3, 0], "r": [-5, -14], "a": 180, "l": [3, -18]}], [11, Kit.guard(11, {"f": [18, 0], "b": [2, 0]}), "io"]], opts),
	]
