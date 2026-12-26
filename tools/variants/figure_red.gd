extends RefCounted
## What red's variant clips share (#43): his stance, his run as in v44, both sides, the fire on the blade.
## The sword is heavy: it is dragged, swung through and carried, never held out for long. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")

## The stance Dawid picked (idle_05_na_barku, 2026-12-26): upright, the sword on the right shoulder in one hand, the other
## arm hanging. Every ground move starts from it and returns to it.
const IDLE: Dictionary = {"x": 0.0, "h": 27.0, "lean": 0.0, "bow": -2.0, "head": 26.0, "f": [9, 0], "b": [-8, 0],
	"r": [9, -9], "a": 118.0, "l": [-3, -19], "grip": false, "g": -5.0, "yaw": 0.0, "flip": 0.0, "roll": 0.0, "tilt": 0.0}
## The first drawing of v44 `run`: low, the sword dragged behind in both hands, the front foot about to land.
const RUN: Dictionary = {"x": 0.0, "h": 17.0, "lean": 67.0, "bow": -1.6, "head": 23.0, "f": [24, 1], "b": [-17, 11],
	"r": [-17, -11], "a": 202.0, "grip": true, "g": -5.0, "yaw": 0.0, "flip": 0.0, "roll": 0.0, "tilt": 0.0}
## In the air: a little tucked, the sword held back. The clip stays at one height; the game moves him.
const AIR: Dictionary = {"x": 0.0, "h": 76.0, "lean": 14.0, "bow": -1.5, "head": 14.0, "fa": [9, 19], "ba": [-8, 23],
	"r": [-8, -12], "a": 150.0, "l": [9, -9], "grip": false, "g": -5.0, "yaw": 0.0, "flip": 0.0, "roll": 0.0, "tilt": 0.0}
## v44's flames on the blade, as on red's own attacks.
const FIRE: float = 0.9
## His hand let go of the handle, back for balance.
const FREE_HAND: Array = [-10, -5]


## [param specs] and every one of them facing left.
static func both_sides(specs: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in specs:
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Kit.seq with the fire on the blade from the first to the last drawing.
static func seq(id: String, notes: String, phases: Array, more: Dictionary = {}) -> Dictionary:
	var spec: Dictionary = Kit.seq(id, notes, phases, more)
	var fire: Dictionary = {"k": "fire_trail", "f": 0, "len": int(spec["keys"][-1][0]) + 4, "size": more.get("fire", FIRE)}
	spec["effects"] = [fire] + spec.get("effects", [])
	# Only standing he stays in the last pose; out of any other he goes on at once, a wait there is a stop in mid-move.
	var home: Dictionary = more.get("home", more.get("start", {}))
	if more.get("back", 0) is bool or home.get("lean", 0.0) != IDLE["lean"] or home.get("a", 0.0) != IDLE["a"]:
		spec.merge({"tail": false, "end_hold": 1}, true)
	return spec


## Out of the run and back into it at [param x], in [param back] ticks.
static func run_on(id: String, notes: String, phases: Array, x: float, back: int = 5, more: Dictionary = {}) -> Dictionary:
	return seq(id, notes, phases, Kit.mix({"start": RUN, "back": back, "end_x": x}, more))


## Ends standing with the sword back on the shoulder at [param x].
static func stand(id: String, notes: String, phases: Array, x: float, back: int = 14, more: Dictionary = {}) -> Dictionary:
	return seq(id, notes, phases, Kit.mix({"start": IDLE, "home": IDLE, "back": back, "end_x": x}, more))


## A burning crescent along the blade's path.
static func slash(from: int, ticks: int, seed: int = 1, size: float = 1.0) -> Dictionary:
	return {"k": "blaze_slash", "f": from, "len": ticks, "seed": seed, "size": size}


## [param spot]: where it goes off ([ahead, height]), for a blow that is not the point's.
static func burst(at: int, size: float = 0.7, seed: int = 1, spot: Array = []) -> Dictionary:
	var out: Dictionary = {"k": "blaze_burst", "f": at, "len": 6, "size": size, "seed": seed}
	if not spot.is_empty():
		out["spot"] = spot
	return out


## Flames running over the ground from [param x].
static func flames(at: int, x: float, size: float = 1.0, seed: int = 1) -> Dictionary:
	return {"k": "blaze_ground", "f": at, "len": 12, "angle": 0, "size": size, "seed": seed, "spot": [x, 0]}


## A column of fire out of the ground at [param x].
static func pillar(at: int, x: float, size: float = 1.0, seed: int = 1) -> Dictionary:
	return {"k": "blaze_pillar", "f": at, "len": 10, "size": size, "seed": seed, "spot": [x, 0]}


## [param angle] in the turn that is nearest to [param last_angle], so that the sword does not go round on the way.
static func near(angle: float, last_angle: float) -> float:
	return last_angle + wrapf(angle - last_angle, -180.0, 180.0)


## The last value [param phases] give [param param], or [param first] if they never name it.
static func last(phases: Array, param: String, first: float) -> float:
	for phase: Array in phases:
		first = phase[1].get(param, first)
	return first
