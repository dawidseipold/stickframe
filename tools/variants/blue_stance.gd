extends RefCounted
## Blue standing, walking, landing, taking the spear off the shoulder and back, crouching (#231). He stands with
## the spear on his shoulder, walks slowly and heavily in that pose and lands low and calm (picked by Dawid
## 2026-12-22). Standing and walking are loops: smooth waves, each part of the body a little later than the hips, so
## that he is never stiff. The walk goes in place, its notes say how fast the game has to move him. The landing has a
## light version and a heavy one. The back is never hollow. Both sides ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Quick := preload("res://tools/variants/blue_quick_moves.gd")

## One breath (ticks).
const BREATH: int = 108
## How many ticks each part comes after the hips.
const LATE: Dictionary = {"h": 0.0, "x": 0.0, "lean": 3.0, "bow": 5.0, "head": 9.0, "r": 5.0, "l": 8.0, "a": 12.0, "yaw": 4.0}
const BREATH_STEP: int = 2
## The shaft on his shoulder, one hand on it, the other arm loose.
const ON_SHOULDER: Dictionary = {"r": [8, -3], "l": [-1, -21], "a": 152}
const STAND: Dictionary = {"x": -2, "h": 30.5, "lean": 2, "bow": -2, "head": 5, "f": [9, 0], "b": [-5, 0], "r": [8, -3], "l": [-1, -21], "a": 152}
const STAND_BREATH: Dictionary = {"x": [0.8, 1], "h": [0.5, 1], "lean": [1.0, 1], "head": [2.0, 1], "r": [[0.0, 0.7], 1], "a": [1.8, 1], "l": [[1.2, 0.5], 1]}
## How much of two steps a foot stays on the ground.
const STANCE: float = 0.6
## When in a step the hips are lowest.
const LOWEST: float = 0.12
## Half a breath down in the crouch (ticks).
const CROUCH_BREATH: int = 18
const ON_GROUND: float = Quick.ON_GROUND
const FALL: Dictionary = {"h": 62, "lean": 4, "bow": -2, "fa": [7, 30], "ba": [-5, 31], "r": [-3, -9], "a": 16}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _idles() + _walks() + _landings() + _ready() + _relaxed() + _crouches():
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


## The first drawing of the standing loop, [param more] changed.
static func standing(more: Dictionary = {}) -> Dictionary:
	return Kit.mix(_swayed(STAND, STAND_BREATH, BREATH, 0.0), more)


static func _idles() -> Array[Dictionary]:
	return [
		_idle("idle_04_na_barku", "On the shoulder: the shaft lies on his shoulder, one hand on it, the weight on the back leg, the other arm loose.",
			STAND, STAND_BREATH),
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
	]


## Off the shoulder into the guard.
static func _ready() -> Array[Dictionary]:
	var from: Dictionary = {"start": standing(), "back": false}
	return [
		Kit.seq("ready_01_zrzut", "Drop: the shoulder throws the spear off, it falls over into both hands.", [
			[3, {"h": 28.5, "lean": -1, "r": [7, 3], "a": 122}, "out"], [3, {"h": 28, "lean": 8, "r": [1, -7], "a": 34, "grip": true}, "in"], [4, Kit.guard(0.0, {"ring": 2.5}), "out"]], from),
		Kit.seq("ready_02_smiglo", "Wheel: one whole turn of the spear in front of him, and it stops in both hands.", [
			[3, {"h": 29.5, "lean": 0, "r": [8, 8], "a": 100}, "in"], [5, {"h": 30.5, "lean": 5, "r": [11, 11], "a": -110}, "lin"], [3, {"h": 29, "r": [5, 2], "a": -285}, "lin"], [4, Kit.guard(0.0, {"a": -350, "ring": 2.0}), "out"]], from),
		Kit.seq("ready_03_obrot", "Turn: he turns about himself, the spear comes down off the shoulder and round with him.", [
			[3, {"h": 27, "lean": 8, "yaw": -35, "a": 140}, "out"], [6, {"x": 0, "h": 27, "lean": 9, "bow": -3, "yaw": 215, "r": [10, -4], "l": [-9, -13], "a": 40}, "lin"], [4, Kit.guard(0.0, {"yaw": 360, "ring": 2.0}), "out"]], from),
		Kit.seq("ready_04_krok", "Step: one heavy step forward, and the spear comes down with the foot.", [
			[4, {"x": 3, "h": 31.5, "lean": 4, "fa": [15, 22], "r": [7, 5], "a": 118}, "out"], [3, {"x": 11, "h": 25.5, "lean": 14, "bow": -3, "head": 4, "f": [23, 0], "r": [-2, -10], "a": 2, "grip": true, "ring": 3.0}, "in"],
			[3, {}], [6, Kit.guard(13.0, {"f": [23, 0], "b": [2, 0]})]], from),
	]


## Out of the guard back onto the shoulder, slower and calm.
static func _relaxed() -> Array[Dictionary]:
	var end: Dictionary = {"back": false}
	return [
		Kit.seq("relax_01_zrzut", "Drop: a push from the legs, and the spear falls over onto his shoulder.", [
			[4, {"h": 28, "lean": 9, "r": [-1, -9], "a": 22, "l": [2, -16]}, "out"], [6, {"h": 31, "lean": 0, "r": [8, 5], "a": 118, "l": [0, -20], "b": [-5, 0]}, "in"], [6, standing({"ring": 2.0}), "out"]], end),
		Kit.seq("relax_02_smiglo", "Wheel: one whole turn of the spear in front of him, and it lies on his shoulder.", [
			[4, {"h": 29, "lean": 7, "r": [6, 5], "a": 60, "l": [1, -19]}, "in"], [6, {"h": 31, "lean": 3, "r": [11, 11], "a": 290, "b": [-5, 0]}, "lin"], [3, {"r": [9, 7], "a": 440}, "lin"], [6, standing({"a": 512, "ring": 2.0}), "out"]], end),
		Kit.seq("relax_03_obrot", "Turn: he turns about himself and the spear goes up onto the shoulder on the way.", [
			[4, {"h": 27.5, "lean": 9, "yaw": -30, "r": [-2, -8], "a": 20}, "out"], [8, {"x": -1, "h": 28.5, "lean": 7, "bow": -3, "yaw": 215, "r": [9, 3], "l": [-7, -15], "a": 110}, "lin"], [6, standing({"yaw": 360, "ring": 2.0}), "out"]], end),
		Kit.seq("relax_04_krok", "Step: one slow step back, and the spear goes up with him.", [
			[4, {"x": 1, "h": 27, "lean": 9, "r": [-3, -10], "a": 14}, "out"], [8, {"x": -8, "h": 30, "lean": 0, "b": [-18, 0], "r": [8, 5], "a": 116, "l": [-1, -20]}, "io"], [7, standing({"x": -13, "f": [-2, 0], "b": [-16, 0], "ring": 2.0}), "out"]], end),
	]


## Out of standing into [param low], a breath down there (between the markers low and rise), up again.
static func _crouch(id: String, notes: String, down: int, low: Dictionary, up: Array = []) -> Dictionary:
	var h: float = low["h"]
	var phases: Array = [[down, low, "out", "low"], [CROUCH_BREATH, {"h": h + 0.7, "head": float(low["head"]) - 1.5}], [CROUCH_BREATH, {"h": h, "head": low["head"]}, "io", "rise"]]
	return Kit.seq(id, notes, phases + up + [[7, standing(), "io"]], {"start": standing(), "back": false})


static func _crouches() -> Array[Dictionary]:
	return [
		_crouch("crouch_01_na_piecie", "On the heel: the spear stays on his shoulder, the free arm rests on the knee.", 6,
			Kit.mix(ON_SHOULDER, {"x": -2, "h": 14, "lean": 13, "bow": -3, "head": 6, "f": [11, 0], "b": [-6, 0], "L": [15, 17]})),
		_crouch("crouch_02_straznik", "Guardian: down on one knee, the spear upright on the ground beside him.", 7,
			{"x": -1, "h": 17.5, "lean": 5, "bow": -2.5, "head": 12, "f": [13, 0], "b": [-17, 0], "R": [17, 20], "L": [10, 20], "a": 90}, [[4, {"h": 21, "r": [9, 3], "a": 112}, "in"]]),
		_crouch("crouch_03_wykrok", "Lunge: low over the front leg, the back one long behind him, the spear trails low at his back.", 6,
			{"x": 3, "h": 17.5, "lean": 30, "bow": -4, "head": 4, "f": [18, 0], "b": [-22, 0], "r": [-9, -9], "L": [19, 18], "a": 186}, [[3, {"h": 24, "lean": 14, "r": [2, -4], "l": [2, -17], "a": 168}, "in"]]),
		_crouch("crouch_04_zaczajony", "In wait: long and low, one hand on the ground, the spear drawn back, the point at the enemy.", 5,
			{"x": 0, "h": 17.5, "lean": 48, "bow": -5, "head": -4, "f": [17, 0], "b": [-20, 0], "r": [-10, -10], "a": 5, "L": [25, 1]}, [[4, {"h": 24, "lean": 20, "head": 0, "r": [6, 2], "l": [2, -16], "a": 100}, "in"]]),
	]
