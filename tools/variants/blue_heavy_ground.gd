extends RefCounted
## Blue's heavy attacks from standing on the ground (#231), in the manner of the light ones Dawid picked
## (blue_light_ground.gd: Młynek, Kolec, Kolano): feet on the ground, the butt end and the blade
## taking turns, attacks up that rise off the knees. A heavy one winds up deeper and holds it for a
## moment, then the blow is just as fast, carries on further and takes longer to come back from.
## Ice and lightning are bigger than in the light ones, still not in every move. Each comes twice, to
## the right and as "<id>_lewo" to the left with the spear in the same hand. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")

## Ticks from the last pose back to the guard.
const BACK: int = 14
## Ice of a heavy blow: stands a moment longer than a light one's.
const HEAVY_ICE: Dictionary = {"hold_ticks": 5, "crack_ticks": 8, "clear_ticks": 12, "tail_ticks": 52, "air_fade_ticks": 14}
## The longest lunge he has.
const LONG: Dictionary = {"x": 38, "h": 16, "lean": 46, "bow": -3, "head": -16, "f": [59, 0], "b": [6, 0], "r": [21, 2], "a": 0, "g": 12}
## The blade buried in the ground in front of him.
const CHOP: Dictionary = {"x": 18, "h": 16, "lean": 40, "bow": -5, "head": -6, "f": [37, 0], "b": [-9, 0], "r": [17, -10], "a": -19, "g": 12}
const KNEEL: Dictionary = Light.KNEEL
const REACH: Dictionary = Light.REACH
const RISE: Dictionary = Light.RISE
## On one leg, the other knee driven up (from the light attack Dawid picked).
const KNEE_UP: Dictionary = {"x": 8, "h": 32.8, "lean": -2, "bow": 2, "head": -10, "f": [9, 0], "b": [17, 21], "r": [5, 21], "a": 90, "g": 12}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _diagonal() + _up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## The phases, then the blow rings out, he stays in it for a moment and goes back.
static func _move(id: String, notes: String, phases: Array, effects: Array = [], more: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases + [[6, Kit.mix(more.get("past", {}), {"ring": 3.0}), "out"], [6, {}]],
		{"back": BACK, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _bolt(at: int, size: float = 1.0, seed: int = 1) -> Dictionary:
	return Light._bolt(at, size, seed)


static func _charge(from: int, ticks: int) -> Dictionary:
	return {"k": "bolt_weapon", "f": from, "len": ticks, "size": 1.0}


static func _ice(kind: String, at: int, place: Dictionary, size: float, seed: int = 1) -> Dictionary:
	return Light._ice(kind, at, Kit.mix(place, {"s": Kit.mix(HEAVY_ICE, place.get("s", {}))}), size, seed)


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_side_heavy_08_z_gory", "From above: both arms high, a long breath, and the blade falls the whole way; a wall of ice jumps out of the cut.", [
			[9, {"x": -5, "h": 32, "lean": -18, "bow": 5, "head": -8, "r": [-5, 19], "a": 132, "g": 11, "f": [5, 0], "b": [-13, 0]}, "out"], [6, {"a": 138, "lean": -20}],
			[4, Kit.mix(CHOP, {"x": 22, "f": [42, 0], "b": [-5, 0]}), "hit"]],
			[_ice("ice_spike", 18, {"to": [106, 0]}, 0.75, 7)]),
	]


static func _diagonal() -> Array[Dictionary]:
	return [
		_move("attack_diag_heavy_09_kolec_i_kolano", "Hook and knee: the butt end lifts, he sinks under it, and rises on one leg behind the blade.", [
			[8, {"x": -4, "h": 18, "lean": 24, "bow": -4, "r": [1, -11], "a": 118, "g": 10, "b": [-19, 0]}, "out"], [3, {}],
			[3, {"x": 7, "h": 31, "lean": 4, "bow": 1, "r": [17, 10], "a": 228, "f": [20, 0], "b": [-9, 0]}, "hit"],
			[6, Kit.mix(KNEEL, {"x": 6, "f": [21, 0], "b": [-9, 0], "r": [-9, -7], "a": 44, "g": 14}), "out"], [3, {}],
			[3, Kit.mix(KNEE_UP, {"x": 22, "lean": 18, "bow": 1, "f": [21, 0], "b": [36, 21], "r": [16, 14], "a": 48}), "hit"]],
			[_ice("ice_crystal", 24, {"air": [84, 100]}, 0.42, 9)]),
	]


## All of them off the knees, like the light ones.
static func _up() -> Array[Dictionary]:
	return [
		_move("attack_up_heavy_08_wir", "Whirl: two turns on the knee, faster and faster, and the second one unwinds upwards.", [
			[7, Kit.mix(KNEEL, {"yaw": -45, "r": [11, -4], "a": 8, "g": 10}), "out"], [3, {}],
			[8, {"h": 15, "r": [13, -4], "a": 6, "yaw": 320}, "in"], [5, {"yaw": 660, "a": 14}, "lin"],
			[4, Kit.mix(REACH, {"yaw": 720}), "hit"]],
			[_charge(4, 22), _ice("ice_nova", 23, {"spot": [0, 0]}, 0.42, 4)]),
	]
