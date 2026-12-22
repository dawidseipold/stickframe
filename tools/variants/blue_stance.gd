extends RefCounted
## Blue standing, walking and landing (#231). He stands with the spear on his shoulder (picked by Dawid
## 2026-12-22), four walks in that pose and four calm, low landings. Standing and walking are loops: smooth waves,
## each part of the body a little later than the hips, so that he is never stiff. A walk goes in place, its notes
## say how fast the game has to move him. Every landing has a light version and a heavy one. The back is never hollow. Both sides ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Quick := preload("res://tools/variants/blue_quick_moves.gd")

## One breath (ticks).
const BREATH: int = 108
## How many ticks each part comes after the hips.
const LATE: Dictionary = {"h": 0.0, "x": 0.0, "lean": 3.0, "bow": 5.0, "head": 9.0, "r": 5.0, "l": 8.0, "a": 12.0, "yaw": 4.0}
const BREATH_STEP: int = 2
## The shaft on his shoulder, one hand on it, the other arm loose.
const ON_SHOULDER: Dictionary = {"r": [8, -3], "l": [-1, -21], "a": 152}
## How much of two steps a foot stays on the ground.
const STANCE: float = 0.6
## When in a step the hips are lowest.
const LOWEST: float = 0.12
const ON_GROUND: float = Quick.ON_GROUND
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
	for at in range(0, BREATH + 1, BREATH_STEP):
		keys.append([at, _swayed(base, sway, BREATH, at), "lin"])
	return _loop(id, notes, keys)


static func _idles() -> Array[Dictionary]:
	return [
		_idle("idle_04_na_barku", "On the shoulder: the shaft lies on his shoulder, one hand on it, the weight on the back leg, the other arm loose.",
			Kit.mix(ON_SHOULDER, {"x": -2, "h": 30.5, "lean": 2, "bow": -2, "head": 5, "f": [9, 0], "b": [-5, 0]}),
			{"x": [0.8, 1], "h": [0.5, 1], "lean": [1.0, 1], "head": [2.0, 1], "r": [[0.0, 0.7], 1], "a": [1.8, 1], "l": [[1.2, 0.5], 1]}),
	]


## Two steps of [param step] ticks: each foot is on the ground from [param reach] ahead of the hips to as far behind
## them and then passes close over it ([param lift]). The hips go up and down in one even wave of [param bob] pixels:
## lowest just after a foot is set down, highest over the straight leg. A key on every tick; the first walks stamped
## (short quick steps, high feet, the hips dropping at every step; Dawid 2026-12-22).
static func _walk(id: String, notes: String, step: int, reach: float, lift: float, bob: float, base: Dictionary, sway: Dictionary) -> Dictionary:
	var cycle: float = step * 2.0
	var on: float = cycle * STANCE
	var off: float = cycle - on
	var path: Array = [[0.0, reach, ON_GROUND], [on * 0.5, 0.0, ON_GROUND], [on, -reach, ON_GROUND], [on + off * 0.3, -reach * 0.72, lift], [on + off * 0.65, reach * 0.4, lift * 0.55], [on + off * 0.9, reach * 0.99, lift * 0.3]]
	# As high as both straight legs allow with the feet farthest apart.
	var low: float = ON_GROUND + sqrt(Kit.LEG_REACH * Kit.LEG_REACH - reach * reach)
	var keys: Array = []
	for at in step * 2 + 1:
		var p: Dictionary = _swayed(base, sway, cycle, at + step * 0.5)
		p["h"] = low + bob * (0.5 - 0.5 * cos(TAU * (at - step * LOWEST) / step))
		for side: Array in [["f", "fa", 0.0], ["b", "ba", float(step)]]:
			var t: float = fposmod(at + side[2], cycle)
			if t <= on:
				p.erase(side[1])
				p[side[0]] = [reach - 2.0 * reach * t / on, ON_GROUND]
			else:
				var foot: Array = Quick._round_curve(path, cycle, t)
				p.erase(side[0])
				p[side[1]] = [foot[0], p["h"] - maxf(foot[1], ON_GROUND)]
		keys.append([at, p, "lin"])
	return _loop(id, "%s Travels %.2f px per tick." % [notes, 2.0 * reach / on], keys)


static func _walks() -> Array[Dictionary]:
	return [
		_walk("walk_05_plynny", "Smooth: even steps, the feet close over the ground, the free arm swings a little.", 27, 13.0, 3.0, 1.4,
			Kit.mix(ON_SHOULDER, {"x": 0, "lean": 5, "bow": -2, "head": 4}),
			{"lean": [0.8, 2], "head": [1.0, 2], "r": [[0.4, 0.5], 2], "l": [[-6.5, 0.8], 1], "a": [1.4, 2]}),
		_walk("walk_06_luz", "Easy: slow, he rolls from one leg to the other, the shoulders and the spear sway after him.", 33, 13.5, 3.0, 1.7,
			Kit.mix(ON_SHOULDER, {"x": 0, "lean": 2, "bow": -1.5, "head": 5, "yaw": 0}),
			{"yaw": [9.0, 1], "lean": [1.5, 2], "head": [2.0, 2], "r": [[0.6, 0.8], 2], "l": [[-7.5, 1.2], 1], "a": [3.2, 1]}),
		_walk("walk_07_dlugi", "Long: he glides in long low steps, the upper body hardly moves.", 29, 18.0, 2.2, 1.0,
			Kit.mix(ON_SHOULDER, {"x": 0, "lean": 9, "bow": -2.5, "head": 2}),
			{"lean": [0.6, 2], "head": [0.7, 2], "r": [[0.3, 0.3], 2], "l": [[-5.0, 0.6], 1], "a": [1.0, 2]}),
		_walk("walk_08_grozny", "Threat: slow and heavy, the chin down, the free arm hangs still.", 38, 12.0, 2.2, 1.1,
			Kit.mix(ON_SHOULDER, {"x": 0, "lean": 7, "bow": -2.5, "head": 11}),
			{"lean": [1.0, 2], "head": [0.9, 2], "r": [[0.3, 0.5], 2], "l": [[-1.8, 0.3], 1], "a": [1.6, 1]}),
	]


static func _land(id: String, notes: String, heavy: bool, phases: Array) -> Dictionary:
	return Kit.seq(id, notes, [[2 if heavy else 4, {"h": 30, "lean": 6, "f": [9, 0], "b": [-9, 0]}, "down", "land"]] + phases, {"start": FALL, "back": false})


## Upright and calm, one arm at his side, the legs take it all.
static func _landings() -> Array[Dictionary]:
	var calm: Dictionary = {"bow": -2, "r": [-6, -19], "l": [2, -21], "a": 16}
	var tall: Dictionary = Kit.mix(calm, {"h": 31.5, "lean": 1, "bow": -1, "head": 7, "f": [6, 0], "b": [-6, 0], "a": 18})
	return [
		_land("land_light_05_nisko", "Low: straight down on both legs, the upper body stays upright, and up again.", false, [
			[4, Kit.mix(calm, {"h": 18, "lean": 9, "head": 12, "f": [9, 0], "b": [-9, 0]}), "out"],
			[2, {"h": 17.5}], [6, tall], [6, Kit.guard(0.0), "out"]]),
		_land("land_heavy_05_nisko", "Low, from high up: down to the heels, a moment of stillness, and he rises slowly.", true, [
			[4, Kit.mix(calm, {"h": 13.5, "lean": 16, "bow": -3, "head": 16, "f": [10, 0], "b": [-5, 0], "a": 12, "ring": 1.5}), "out"],
			[7, {"h": 13}], [10, tall], [2, {}], [6, Kit.guard(0.0), "out"]]),
		_land("land_light_06_szeroko", "Wide: the feet land far apart, he sits deep between them.", false, [
			[4, Kit.mix(calm, {"h": 18, "lean": 14, "head": 6, "f": [17, 0], "b": [-18, 0], "r": [-10, -15], "a": 8}), "out"],
			[2, {"h": 17.5}], [6, Kit.mix(tall, {"h": 29, "f": [12, 0], "b": [-12, 0]})], [5, Kit.guard(0.0), "out"]]),
		_land("land_heavy_06_szeroko", "Wide, from high up: the feet slide apart until he is close to the ground, then he draws them in again.", true, [
			[3, Kit.mix(calm, {"h": 17, "lean": 18, "bow": -3, "head": 8, "f": [19, 0], "b": [-20, 0], "r": [-12, -12], "a": 8}), "out"],
			[5, {"h": 15.5, "lean": 22, "f": [23, 0], "b": [-24, 0], "ring": 1.5}, "out"],
			[5, {}], [9, Kit.mix(tall, {"h": 29, "f": [11, 0], "b": [-11, 0]})], [6, Kit.guard(0.0), "out"]]),
		_land("land_light_07_na_jednej", "One leg: deep on the back leg, the front one straight out ahead of him.", false, [
			[4, Kit.mix(calm, {"h": 16, "lean": 12, "head": 8, "f": [27, 0], "b": [-5, 0], "r": [-10, -14], "a": 10}), "out"],
			[2, {"h": 15.5}], [6, Kit.mix(tall, {"h": 29, "x": 6, "f": [16, 0], "b": [-5, 0]})], [6, Kit.guard(6.0, {"f": [16, 0], "b": [-4, 0]}), "out"]]),
		_land("land_heavy_07_na_jednej", "One leg, from high up: down onto the heel of the back leg, the front one slides out long, and he rises over it.", true, [
			[3, Kit.mix(calm, {"h": 13.5, "lean": 14, "bow": -3, "head": 10, "f": [25, 0], "b": [-4, 0], "r": [-12, -11], "a": 12}), "out"],
			[5, {"h": 12, "lean": 20, "f": [30, 0], "ring": 1.5}, "out"],
			[5, {}], [9, Kit.mix(tall, {"h": 28.5, "x": 12, "f": [23, 0], "b": [0, 0]})], [6, Kit.guard(13.0, {"f": [23, 0], "b": [2, 0]}), "out"]]),
		_land("land_light_08_na_bark", "Onto the shoulder: deep on both legs, and as he rises the spear goes over onto his shoulder, the way he stands.", false, [
			[4, Kit.mix(calm, {"h": 18, "lean": 10, "head": 10, "f": [11, 0], "b": [-9, 0]}), "out"],
			[2, {"h": 17.5, "a": 10}], [7, Kit.mix(ON_SHOULDER, {"x": -1, "h": 29.5, "lean": 5, "bow": -2, "head": 5, "f": [9, 0], "b": [-6, 0]})],
			[4, Kit.mix(ON_SHOULDER, {"x": -2, "h": 30.5, "lean": 2, "b": [-5, 0], "ring": 1.5}), "out"]]),
		_land("land_heavy_08_na_bark", "Onto the shoulder, from high up: down to the heels, still, then he rises slowly and lays the spear on his shoulder.", true, [
			[4, Kit.mix(calm, {"h": 13.5, "lean": 17, "bow": -3, "head": 15, "f": [12, 0], "b": [-5, 0], "a": 10, "ring": 1.5}), "out"],
			[7, {"h": 13}], [11, Kit.mix(ON_SHOULDER, {"x": -1, "h": 29.5, "lean": 6, "bow": -2, "head": 6, "f": [9, 0], "b": [-6, 0]})],
			[5, Kit.mix(ON_SHOULDER, {"x": -2, "h": 30.5, "lean": 2, "b": [-5, 0], "ring": 1.5}), "out"]]),
	]
