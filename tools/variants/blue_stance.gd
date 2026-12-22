extends RefCounted
## Blue standing, walking and landing (#231), four ways each. Standing and walking are loops: smooth waves with a
## key every second tick, each part of the body a little later than the hips, so that he is never stiff. A walk goes
## in place, its notes say how fast the game has to move him. Every landing has a light version and a
## heavy one. The back is never hollow. Both sides ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Quick := preload("res://tools/variants/blue_quick_moves.gd")

## One breath (ticks).
const BREATH: int = 108
## How many ticks each part comes after the hips.
const LATE: Dictionary = {"h": 0.0, "x": 0.0, "lean": 3.0, "bow": 5.0, "head": 9.0, "r": 5.0, "l": 8.0, "a": 12.0, "yaw": 4.0}
const EVERY: int = 2
## Hands and arms folded over the chest, the body turned halfway to the viewer.
const FOLDED: Dictionary = {"r": [7, -8], "l": [6, -11], "rz": -5, "lz": 5}
## How much of two steps a foot stays on the ground.
const STANCE: float = 0.6
const ON_GROUND: float = Quick.ON_GROUND
## The hand's place over the ground when the butt end stands on it, and when the point is stuck in it.
const ON_BUTT: float = 17.5
const ON_POINT: float = 46.0
const FALL: Dictionary = {"h": 62, "lean": 4, "bow": -2, "fa": [7, 30], "ba": [-5, 31], "r": [-3, -9], "a": 16}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _idles() + _walks() + _landings():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## [param base] with the waves [param sway] = {param: [how far, waves per period]} (or [[x, y], waves]) at [param at].
static func _swayed(base: Dictionary, sway: Dictionary, period: float, at: float) -> Dictionary:
	var p: Dictionary = base.duplicate(true)
	for name: String in sway:
		var wave: float = sin(TAU * float(sway[name][1]) * (at - LATE.get(name, 0.0)) / period)
		var far: Variant = sway[name][0]
		p[name] = [p[name][0] + far[0] * wave, p[name][1] + far[1] * wave] if far is Array else float(p.get(name, 0.0)) + far * wave
	return p


static func _loop(id: String, notes: String, keys: Array) -> Dictionary:
	return {"id": id, "notes": notes, "loop": true, "trail": false, "end_hold": 1, "keys": keys, "start": keys[0][1]}


static func _idle(id: String, notes: String, base: Dictionary, sway: Dictionary) -> Dictionary:
	var keys: Array = []
	for at in range(0, BREATH + 1, EVERY):
		keys.append([at, _swayed(base, sway, BREATH, at), "lin"])
	return _loop(id, notes, keys)


static func _idles() -> Array[Dictionary]:
	return [
		_idle("idle_01_garda", "Guard: low and ready behind the point, the weight goes from one leg to the other, the point follows late.",
			{"x": 0, "h": 27, "lean": 13, "bow": -3, "head": 0, "f": [12, 0], "b": [-13, 0], "r": [-5, -9], "a": 9, "g": 14},
			{"x": [1.6, 1], "h": [0.8, 2], "lean": [1.6, 2], "head": [2.0, 2], "r": [[0.8, 1.0], 2], "a": [2.2, 1]}),
		_idle("idle_02_slup", "Post: straight and still, the spear stands on its butt end beside him, one hand on it, the other arm hanging, the chin down.",
			{"x": 0, "h": 32.1, "lean": 0, "bow": -1, "head": 5, "f": [3, 0], "b": [-4, 0], "r": [13, -7], "l": [-2, -21], "a": 90, "W": [13, ON_BUTT], "stuck": 90.0},
			{"h": [0.4, 1], "lean": [0.9, 1], "head": [2.0, 1], "l": [[0.8, 0.5], 1]}),
		_idle("idle_03_wbita", "Stuck: the spear stands in the ground behind him, he waits half turned with his legs apart and his arms folded, the head down.",
			Kit.mix(FOLDED, {"x": 0, "h": 30.5, "yaw": 50, "lean": 1, "bow": -1, "head": 8, "wide": 8, "f": [5, 0], "b": [-5, 0], "a": -90, "W": [-19, ON_POINT], "stuck": -90.0}),
			{"h": [0.4, 1], "lean": [0.8, 1], "head": [2.2, 1], "r": [[0.0, 0.7], 1]}),
		_idle("idle_04_na_barku", "On the shoulder: the shaft lies on his shoulder, one hand on it, the weight on the back leg, the other arm loose.",
			{"x": -2, "h": 30.5, "lean": 2, "bow": -2, "head": 5, "f": [9, 0], "b": [-5, 0], "r": [8, -3], "l": [-1, -21], "a": 152},
			{"x": [0.8, 1], "h": [0.5, 1], "lean": [1.0, 1], "head": [2.0, 1], "r": [[0.0, 0.7], 1], "a": [1.8, 1], "l": [[1.2, 0.5], 1]}),
	]


## Two steps of [param step] ticks: each foot is on the ground from [param reach] ahead of the hips to as far behind
## them. The hips sink onto the landing foot and rise over it.
static func _walk(id: String, notes: String, step: int, reach: float, lift: float, base: Dictionary, sway: Dictionary) -> Dictionary:
	var cycle: float = step * 2.0
	var on: float = cycle * STANCE
	var off: float = cycle - on
	# After the ground: the heel comes up behind him, the knee goes through, the foot reaches out.
	var path: Array = [[0.0, reach, ON_GROUND], [on * 0.5, 0.0, ON_GROUND], [on, -reach, ON_GROUND], [on + off * 0.25, -reach * 0.8, lift], [on + off * 0.6, reach * 0.25, lift * 0.7], [on + off * 0.85, reach * 0.95, lift * 0.5]]
	var bob: Array = [[0.0, -0.3], [step * 0.25, -1.0], [step * 0.6, 0.8], [step * 0.85, 0.5]]
	var keys: Array = []
	for at in range(0, step * 2 + 1, EVERY):
		var p: Dictionary = _swayed(base, sway, cycle, at + step * 0.5)
		p["h"] = float(base["h"]) + Quick._round_curve(bob, step, at)[0] * 1.3
		# Over a straight leg he is as high as it is long: highest where it passes under him.
		for from: float in [0.0, float(step)]:
			var under: float = fposmod(at + from, cycle)
			if under <= on:
				var ahead: float = reach - 2.0 * reach * under / on - float(p.get("x", 0.0))
				p["h"] = minf(p["h"], ON_GROUND + sqrt(Kit.LEG_REACH * Kit.LEG_REACH - ahead * ahead))
		for side: Array in [["f", "fa", 0.0], ["b", "ba", float(step)]]:
			var t: float = fposmod(at + side[2], cycle)
			if t <= on:
				p.erase(side[1])
				p[side[0]] = [reach - 2.0 * reach * t / on, ON_GROUND]
			else:
				var foot: Array = Quick._round_curve(path, cycle, t)
				p.erase(side[0])
				p[side[1]] = [foot[0] - float(p.get("x", 0.0)), p["h"] - maxf(foot[1], ON_GROUND)]
		keys.append([at, p, "lin"])
	return _loop(id, "%s Travels %.2f px per tick." % [notes, 2.0 * reach / on], keys)


static func _walks() -> Array[Dictionary]:
	return [
		_walk("walk_01_garda", "Guard: low and quick behind the point, which stays on the opponent.", 17, 14.0, 5.0,
			{"x": 0, "h": 29.5, "lean": 15, "bow": -3, "head": -2, "r": [-5, -9], "a": 6, "g": 14},
			{"x": [0.8, 2], "lean": [1.6, 2], "head": [1.8, 2], "r": [[1.6, 0.6], 1], "a": [1.8, 2]}),
		_walk("walk_02_spokojny", "Calm: tall, long slow steps, the spear low behind him in one hand, the other arm swings a little, the chin down.", 25, 16.0, 5.0,
			{"x": 0, "h": 32.4, "lean": 5, "bow": -1.5, "head": 8, "r": [-5, -20], "l": [1, -21], "a": 201},
			{"lean": [1.0, 2], "head": [1.6, 2], "r": [[1.6, 0.0], 1], "l": [[-7.0, 1.0], 1], "a": [2.4, 1]}),
		_walk("walk_03_na_barku", "On the shoulder: the shaft lies on it, the free arm swings wide.", 21, 15.0, 6.0,
			{"x": 0, "h": 32.2, "lean": 6, "bow": -2, "head": 4, "r": [8, -3], "l": [0, -20], "a": 152},
			{"lean": [1.4, 2], "head": [2.0, 2], "r": [[0.6, 0.9], 2], "l": [[-11.0, 2.0], 1], "a": [2.6, 2]}),
		_walk("walk_04_drapieznik", "Hunter: deep and rounded, long steps close over the ground, the spear drawn back at his side, the eyes on the opponent.", 21, 20.0, 5.0,
			{"x": 0, "h": 25.5, "lean": 34, "bow": -5, "head": -8, "r": [-13, -8], "l": [8, -15], "a": 6},
			{"x": [1.4, 2], "lean": [2.2, 2], "head": [2.0, 2], "r": [[2.4, 0.8], 1], "l": [[-6.0, 1.5], 1], "a": [2.0, 1]}),
	]


static func _land(id: String, notes: String, heavy: bool, phases: Array) -> Dictionary:
	return Kit.seq(id, notes, [[2 if heavy else 4, {"h": 30, "lean": 6, "f": [9, 0], "b": [-9, 0]}, "down", "land"]] + phases, {"start": FALL, "back": false})


static func _landings() -> Array[Dictionary]:
	return [
		_land("land_light_01_miekko", "Soft: the legs take it, the spear sinks after him and he is up again.", false, [
			[4, {"h": 21, "lean": 24, "bow": -4, "head": 8, "f": [12, 0], "b": [-12, 0], "r": [-2, -12], "a": 0}, "out"],
			[2, {"a": -4}], [7, Kit.guard(0.0), "out"]]),
		_land("land_heavy_01_miekko", "Soft, from high up: he sinks to his heels, the point comes down last, and he pushes himself up.", true, [
			[4, {"h": 14, "lean": 42, "bow": -6, "head": 6, "f": [14, 0], "b": [-13, 0], "r": [4, -8], "a": 4}, "out"],
			[4, {"h": 13, "lean": 46, "a": -10, "r": [6, -9]}, "out"], [6, {}],
			[5, {"h": 26, "lean": 18, "bow": -3, "head": 0, "r": [-4, -9], "a": 6}, "out"], [6, Kit.guard(0.0), "out"]]),
		_land("land_light_02_dlon", "Hand: low onto the front leg, the fingers touch the ground, the spear up behind him.", false, [
			[4, {"h": 16, "lean": 50, "bow": -5, "head": -18, "f": [13, 0], "b": [-19, 0], "L": [16, 2], "r": [-14, 2], "a": 22}, "out"],
			[3, {}], [7, Kit.guard(0.0), "out"]]),
		_land("land_heavy_02_dlon", "Fist, from high up: onto one knee and one fist, the spear held up behind him, he waits and lifts his head.", true, [
			[3, {"h": 13, "lean": 58, "bow": -6, "head": 6, "f": [13, 0], "b": [-20, 1], "L": [16, 1], "r": [-15, 6], "a": 30, "ring": 3.0}, "out"],
			[9, {"h": 13.5}], [4, {"head": -26}, "out"], [3, {}],
			[7, Kit.guard(0.0), "out"]]),
		_land("land_light_03_drzewce", "Shaft: the butt end hits the ground together with his feet and takes the weight with him.", false, [
			[3, {"h": 23, "lean": 14, "bow": -4, "head": 4, "f": [11, 0], "b": [-13, 0], "R": [15, ON_BUTT], "a": 88, "g": 18}, "out"],
			[3, {"h": 22, "ring": 1.5}, "out"], [4, {"h": 28, "lean": 8, "r": [2, -8], "a": 50, "g": 14}], [4, Kit.guard(0.0), "out"]]),
		_land("land_heavy_03_drzewce", "Shaft, from high up: he rams the butt end into the ground, goes down on one knee behind it and pulls himself up on it.", true, [
			[3, {"h": 16, "lean": 24, "bow": -5, "head": 14, "f": [14, 0], "b": [-18, 2], "R": [16, ON_BUTT], "a": 90, "g": 20}, "out"],
			[3, {"h": 15, "lean": 30, "ring": 3.0}, "out"], [9, {}],
			[5, {"h": 27, "lean": 8, "bow": -2, "head": 4, "b": [-12, 0], "R": [13, 22]}, "out"], [6, Kit.guard(0.0), "out"]]),
		_land("land_light_04_spokojnie", "Calm: he comes down upright, one arm at his side, the knees hardly give.", false, [
			[3, {"h": 28, "lean": 5, "bow": -1, "head": 10, "f": [6, 0], "b": [-6, 0], "r": [-5, -20], "l": [2, -21], "a": 20}, "out"],
			[4, {"h": 31.5, "lean": 1, "head": 8}, "out"], [3, {}], [6, Kit.guard(0.0), "out"]]),
		_land("land_heavy_04_spokojnie", "Calm, from high up: the knees give once, the arms stay down, and he straightens up slowly with his eyes on the opponent.", true, [
			[4, {"h": 22, "lean": 14, "bow": -3, "head": 16, "f": [9, 0], "b": [-10, 0], "r": [-7, -18], "l": [3, -20], "a": 14}, "out"],
			[4, {}], [9, {"h": 31.5, "lean": 1, "bow": -1, "head": 8, "r": [-5, -20], "l": [1, -21], "a": 20, "f": [6, 0], "b": [-6, 0]}, "io"], [4, {}], [6, Kit.guard(0.0), "out"]]),
	]
