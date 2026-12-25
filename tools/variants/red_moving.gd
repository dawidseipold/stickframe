extends RefCounted
## Red running and walking (#43). No. 1 of both pools is the v44 clip (run, walk), the new ones start at 2. The sword is
## as heavy as he is: every one of them is another way to carry it. The clips are loops that travel, like the v44 ones;
## the notes say how fast. The legs and the wave through the body are those of blue's picked run and walk, on red's
## bones. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Quick := preload("res://tools/variants/blue_quick_moves.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")
const Red := preload("res://tools/variants/figure_red.gd")

## Red's shorter legs, low over the ground as in v44: where a foot lands, how far it goes back, how high and wide it flies.
const LEGS: Dictionary = {"down": 21.0, "path": 38.0, "lift": 0.8, "split": 0.84}
const RUN_FIRE: float = 0.45
const WALK_FIRE: float = 0.25
## What Dawid picked (2026-12-25): everything into, out of and from the run and the walk is joined to these.
const PICKED_RUN: String = "run_08_ramiona_w_tyl"
const PICKED_WALK: String = "walk_06_na_karku"
## The sword on the right shoulder, the point up behind him.
const ON_SHOULDER: Dictionary = {"r": [9, -9], "a": 146, "l": [-3, -18]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_runs() + _walks())


## [param spec], a loop in place, made to travel [param speed] pixels per tick, with fire on the blade.
static func _travelling(spec: Dictionary, speed: float, fire: float) -> Dictionary:
	for key: Array in spec["keys"]:
		var on: float = speed * float(key[0])
		key[1]["x"] = float(key[1].get("x", 0.0)) + on
		for foot: String in ["f", "b"]:
			if key[1].has(foot):
				key[1][foot] = [key[1][foot][0] + on, key[1][foot][1]]
	spec["effects"] = [{"k": "fire_trail", "f": 0, "len": int(spec["keys"][-1][0]), "size": fire}]
	return spec


## The first drawing of the picked run, the front foot just down.
static func stride() -> Dictionary:
	return _first(_runs(), PICKED_RUN)


## The first drawing of the picked walk, both feet on the ground.
static func step() -> Dictionary:
	return _first(_walks(), PICKED_WALK)


static func _first(specs: Array[Dictionary], id: String) -> Dictionary:
	for spec: Dictionary in specs:
		if spec["id"] == id:
			return spec["start"].duplicate(true)
	return {}


static func _run(id: String, notes: String, stance: int, flight: int, base: Dictionary, arms: Dictionary = {}, pump: Dictionary = {}, legs: Dictionary = {}) -> Dictionary:
	var all: Dictionary = LEGS.merged(legs, true)
	return _travelling(Quick._bound(id, notes, stance, flight, base, arms, pump, all), float(all["path"]) / stance, RUN_FIRE)


static func _runs() -> Array[Dictionary]:
	var dragged: Dictionary = {"h": 17, "lean": 64, "bow": -3, "head": 20, "r": [-16, -11], "a": 200, "grip": true, "g": -5}
	return [
		_run("run_02_wleczony", "Dragged: the sword behind him in both hands as in v44, a longer flight and the whole back in every push.", 4, 7, dragged, {},
			{"h": 3.0, "lean": -7.0, "bow": 1.4, "a": 5.0}),
		_run("run_03_na_barku", "On the shoulder: the sword lies on it, held by one hand, the other arm throws him forward.", 4, 7,
			{"h": 19, "lean": 44, "bow": -3, "head": 18, "r": [9, -8], "a": 160}, {"l": [[-13, -7], [-2, -15], [13, -7]]}, {"a": 5.0}),
		_run("run_04_jedna_reka", "One hand: the sword trails behind him like a tail, the free arm works against the legs.", 4, 7,
			{"h": 18, "lean": 58, "bow": -3, "head": 20, "r": [-17, -6], "a": 193}, {"l": [[-14, -8], [0, -15], [15, -4]], "a": [198, 194, 190]}, {"a": 5.0}),
		_run("run_05_nad_glowa", "Overhead: both hands hold it high behind the head, ready to fall on somebody.", 4, 7,
			{"h": 19, "lean": 36, "bow": -2, "head": 20, "r": [-3, 14], "a": 162, "l": [-1, 13]}, {}, {"a": 8.0, "lean": -5.0}),
		_run("run_06_szarza", "Charge: the point ahead at the hip, all of him behind it.", 4, 7,
			{"h": 18, "lean": 54, "bow": -4, "head": 16, "r": [0, -12], "a": 6, "grip": true, "g": -5}, {}, {"a": 4.0}),
		_run("run_07_susy", "Leaps: few, long bounds, both feet off the ground most of the time.", 4, 11,
			Kit.mix(dragged, {"h": 20, "lean": 56}), {}, {"h": 5.0, "lean": -10.0, "bow": 1.6, "a": 8.0, "x": 3.5}, {"split": 0.95, "lift": 0.95}),
		_run("run_08_ramiona_w_tyl", "Arms back: flat like an arrow, both arms trail behind him, the sword in one of them.", 4, 7,
			{"h": 17, "lean": 74, "bow": -2.5, "head": 14, "r": [-18, -2], "a": 184, "l": [-19, 3]}, {"r": [[-18, -3], [-18, -2], [-17, -1]]}, {"lean": -4.0, "a": 5.0}),
		_run("run_09_wymach", "Swing: the sword goes with the arm, back to the ground and over the shoulder to the front, as if he were cutting his way.", 4, 7,
			{"h": 19, "lean": 46, "bow": -3, "head": 18}, {"r": [[-15, -8], [-3, 10], [14, -1]], "l": [[-13, -6], [0, -15], [14, -5]], "a": [194, 128, 44]}, {"a": 3.0}),
		_run("run_10_wilk", "Wolf: down to the ground, the free hand nearly touches it at every step.", 4, 7,
			{"h": 15, "lean": 78, "bow": -4.5, "head": 34, "r": [-15, -5], "a": 188}, {"l": [[-6, -13], [6, -16], [16, -13]], "a": [192, 188, 184]}, {"h": 2.0, "lean": -8.0, "bow": 1.6, "a": 4.0}),
	]


## [param down]: how far he sinks below straight legs.
static func _walk(id: String, notes: String, step: int, reach: float, lift: float, bob: float, base: Dictionary, sway: Dictionary, down: float = 0.0, turns: float = 0.0) -> Dictionary:
	var spec: Dictionary = Stance._walk(id, notes, step, reach, lift, bob, base, sway)
	for key: Array in spec["keys"]:
		var p: Dictionary = key[1]
		p["h"] = float(p["h"]) - down
		for foot: String in ["fa", "ba"]:
			if p.has(foot):
				p[foot] = [p[foot][0], p[foot][1] - down]
		p["a"] = float(p["a"]) - 360.0 * turns * float(key[0]) / (step * 2.0)
	return _travelling(spec, reach / (step * Stance.STANCE), WALK_FIRE)


static func _walks() -> Array[Dictionary]:
	var calm: Dictionary = {"lean": [1.2, 2], "head": [1.0, 2], "a": [1.6, 1]}
	return [
		_walk("walk_02_wleczony", "Dragged: one hand pulls the sword over the ground behind him, he doesn't care.", 32, 12.0, 2.2, 1.2,
			{"x": 0, "lean": 12, "bow": -2.5, "head": 14, "r": [-9, -16], "a": 201, "l": [2, -19]}, Kit.mix(calm, {"l": [[4.0, 0.4], 1], "r": [[0.6, 0.4], 2]})),
		_walk("walk_03_grozny", "Threat: the sword on the shoulder, the chin down, long slow steps.", 34, 13.0, 2.2, 1.2,
			Kit.mix(ON_SHOULDER, {"x": 0, "lean": 11, "bow": -3, "head": 20}), Kit.mix(calm, {"l": [[-3.0, 0.4], 1], "r": [[0.3, 0.6], 2]})),
		_walk("walk_04_gotowy", "Ready: both hands on the handle, the point ahead of him.", 27, 11.0, 2.0, 1.0,
			{"x": 0, "lean": 14, "bow": -2.5, "head": 14, "r": [7, -11], "a": 34, "grip": true, "g": -5}, Kit.mix(calm, {"a": [2.4, 2], "r": [[0.8, 0.8], 2]}), 2.0),
		_walk("walk_05_przy_nodze", "At his side: the sword hangs from a long arm beside the leg.", 30, 12.0, 2.2, 1.2,
			{"x": 0, "lean": 7, "bow": -2, "head": 12, "r": [-3, -19], "a": 216, "l": [0, -19]}, Kit.mix(calm, {"a": [5.0, 1], "r": [[3.0, 0.5], 1], "l": [[-4.0, 0.5], 1]})),
		_walk("walk_06_na_karku", "On the neck: the sword lies across it, one hand on the handle, the other arm hangs down (Dawid 2026-12-25).", 32, 12.0, 2.2, 1.2,
			{"x": 0, "lean": 6, "bow": -2.5, "head": 22, "r": [8, 4], "a": 172, "l": [0, -18]}, Kit.mix(calm, {"a": [3.0, 1], "r": [[0.4, 0.8], 2], "l": [[-9.0, 1.4], 1]})),
		_walk("walk_07_zamach", "Swagger: big steps, the shoulders roll, the free arm swings wide.", 28, 14.5, 3.2, 1.8,
			Kit.mix(ON_SHOULDER, {"x": 0, "lean": 5, "bow": -2, "head": 16}), {"lean": [3.0, 1], "head": [3.0, 1], "a": [5.0, 1], "l": [[-9.0, 1.6], 1], "r": [[0.8, 1.0], 1]}),
		_walk("walk_08_skradanie", "Stalking: low on bent legs, the sword held back out of sight.", 26, 13.0, 2.6, 1.0,
			{"x": 0, "lean": 38, "bow": -4.5, "head": 26, "r": [-14, -9], "a": 190, "l": [8, -12]}, Kit.mix(calm, {"l": [[2.0, 1.0], 1], "a": [3.0, 1]}), 6.0),
		_walk("walk_09_kreci", "Spinning: he lets the sword go round in his hand as he walks.", 30, 12.0, 2.2, 1.2,
			{"x": 0, "lean": 8, "bow": -2.5, "head": 14, "r": [13, 2], "a": 120, "l": [-4, -18]}, Kit.mix(calm, {"l": [[-3.0, 0.4], 1], "r": [[0.8, 1.2], 1], "a": [0.0, 1]}), 0.0, 1.0),
		_walk("walk_10_pochodnia", "Torch: the sword upright in both hands before his face, the fire above him.", 32, 11.5, 2.0, 1.1,
			{"x": 0, "lean": 9, "bow": -3, "head": 12, "r": [11, -8], "a": 84, "grip": true, "g": -5}, Kit.mix(calm, {"a": [3.0, 1], "r": [[0.4, 0.8], 2]})),
	]
