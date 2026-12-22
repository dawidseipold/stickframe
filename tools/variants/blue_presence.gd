extends RefCounted
## Blue's four taunts, and four ways each of his entrance and his victory (#231), for Dawid to pick from. Still,
## straight, heavy, looking down at the opponent; the power shows around him (lightning from the sky, sharp ice).
## Taunts and entrances end in the picked standing pose, the spear on his shoulder; victories start in the guard and
## stay in their last pose. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

## How the walk goes on (pixels per tick), and the ticks of its two steps.
const WALK_SPEED: float = 40.0 / 76.0
const WALK_TICKS: int = 76
## The spear stuck upright in the ground: how high the hand holds it then, its angle, and the end of its shaft.
const STUCK_HAND: float = 48.0
const STUCK: float = -90.0
const SHAFT_END: float = 65.0
## Both arms folded on the chest, the chin down.
const FOLDED: Dictionary = {"r": [7, -8], "l": [6, -11], "rz": -5, "lz": 5}
const UNFOLDED: Dictionary = {"rz": 0, "lz": 0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _taunts() + _intros() + _victories():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Both feet on the ground round [param x].
static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


## The spear left standing in the ground at [param x].
static func _planted(x: float) -> Dictionary:
	return {"W": [x, STUCK_HAND], "stuck": STUCK}


## The picked walk, one key per tick, from the hips at [param from] on, [param way] 1 ahead or -1 turned round and away.
static func _walk(from: float, way: float, ticks: int, more: Dictionary = {}) -> Array:
	var out: Array = []
	var keys: Array = Stance._walks()[0]["keys"]
	for t in ticks + 1:
		var p: Dictionary = (keys[t % WALK_TICKS][1] as Dictionary).duplicate(true)
		var x: float = from + way * WALK_SPEED * t
		p["x"] = float(p.get("x", 0.0)) + x
		for foot: String in ["f", "b"]:
			if p.has(foot):
				p[foot] = [p[foot][0] + x, p[foot][1]]
		out.append([1, Kit.mix(p, more), "lin"])
	return out


static func _taunts() -> Array[Dictionary]:
	var opts: Dictionary = {"start": Stance.standing(), "back": false}
	var home: Dictionary = Stance.standing(UNFOLDED)
	var out: Dictionary = {"l": [18, -3], "lean": 5, "head": 10}
	var curl: Dictionary = {"l": [12, 5], "lean": 3, "head": 7}
	return [
		Kit.seq("taunt_01_chodz", "Come on: the free arm goes out to the opponent and the hand calls him twice.", [
			[8, out, "out"], [6, {}], [5, curl, "out"], [4, out, "in"], [5, curl, "out"], [4, out, "in"], [16, {}], [11, home]], opts),
		Kit.seq("taunt_02_grot_w_ziemie", "Point in the ground: he drives it in, a bolt strikes it, and he folds his arms and looks down at him.", [
			[6, {"h": 31.5, "lean": -4, "head": 2, "r": [8, 16], "a": 86}, "out"], [3, {"h": 24, "lean": 14, "bow": -3, "head": 8, "f": [12, 0], "b": [-9, 0], "R": [16, STUCK_HAND], "a": -90, "ring": 2.0}, "snap", "impact"], [5, {}],
			[1, _planted(14)], [9, Kit.mix(FOLDED, {"x": -2, "h": 31, "lean": -3, "bow": -1, "head": 22}), "out"], [40, {"head": 26}],
			[8, Kit.mix(UNFOLDED, {"x": 0, "h": 29, "lean": 5, "head": 8, "R": [14, STUCK_HAND], "l": [-1, -21]})], [1, {"hold": true, "a": -90}], [10, Kit.mix(home, {"ring": 2.0}), "io"]],
			Kit.mix(opts, {"effects": [{"k": "bolt_strike", "f": 7, "to": [14, 0], "size": 1.2, "seed": 3}]})),
		Kit.seq("taunt_03_plecami", "Back: he turns his back on him, stands there, and looks at him over the shoulder.", [
			[9, {"yaw": 180, "head": 14}, "io"], [16, {}], [5, {"gaze": -1.0, "head": -10}, "out"], [34, {"head": -12}], [5, {"gaze": 1.0, "head": 10}], [9, home, "io"]], opts),
		Kit.seq("taunt_04_grot_w_twarz", "Point in the face: the spear comes off the shoulder in one hand and stops dead, aimed at him, current running along it.", [
			[3, {"h": 29, "lean": -3, "r": [2, 10], "a": 128}, "out"], [4, {"x": 3, "h": 27.5, "lean": 9, "bow": -2, "head": 12, "f": [16, 0], "b": [-9, 0], "r": [18, -1], "a": 2, "l": [-6, -19], "ring": 3.0}, "snap", "impact"],
			[42, {"head": 15}], [12, home, "io"]], Kit.mix(opts, {"effects": [{"k": "bolt_weapon", "f": 8, "len": 40}]})),
	]


static func _intros() -> Array[Dictionary]:
	var low: Dictionary = {"x": -5, "h": 14, "lean": 14, "bow": -3, "head": 18, "f": [6, 0], "b": [-11, 0], "r": [11, 17], "a": -88, "g": -11}
	var end: Array = [14, Stance.standing(Kit.mix(UNFOLDED, {"ring": 2.0})), "io"]
	return [
		Kit.seq("intro_01_piorun", "Bolt: lightning strikes and he comes down with it onto the point, low, and gets up slowly.", [
			[14, {}], [3, {"h": 40}, "lin", "impact"], [3, Kit.mix(low, {"ring": 3.0}), "out"], [26, {"h": 13.5}], [14, {"h": 28, "lean": 4, "bow": -2, "head": 10, "r": [9, 9], "a": -40, "l": [2, -20]}, "io"], end, [10, {}]],
			{"start": {"x": 0, "h": 420, "lean": 26, "bow": -6, "head": 10, "r": [5, -3], "a": -89, "g": -11, "fa": [13, 19], "ba": [11, 22]}, "back": false, "effects": [
				{"k": "bolt_strike", "f": 13, "to": [8, 0], "size": 2.0, "seed": 3}, {"k": "bolt_ground", "f": 18, "spot": [6, 0], "len": 26, "size": 1.2}]}),
		Kit.seq("intro_02_wchodzi", "Walks in: slowly, the spear on his shoulder; he stops, and a bolt strikes behind him while he looks at him.",
			_walk(-WALK_SPEED * WALK_TICKS, 1.0, WALK_TICKS) + [[14, Stance.standing(_feet(4, 8, 5)), "io"], [46, {"head": 14}]],
			{"start": Kit.mix(Stance._walks()[0]["start"], {"x": -WALK_SPEED * WALK_TICKS}), "back": false, "effects": [{"k": "bolt_strike", "f": 90, "to": [-46, 0], "size": 1.8, "seed": 5}]}),
		Kit.seq("intro_03_wlocznia_z_nieba", "Out of the sky: he stands with his arms folded, the spear comes down beside him with a bolt, and he takes it without looking.", [
			[26, {}], [3, {"W": [19, STUCK_HAND]}, "lin", "impact"], [24, {"head": 24}], [8, Kit.mix(UNFOLDED, {"x": 1, "h": 30, "lean": 4, "head": 16, "R": [18, STUCK_HAND], "l": [-1, -21]}), "io"], [1, {"hold": true, "a": -90}],
			[5, {"h": 28, "r": [13, 8], "a": -50}, "in"], [9, Stance.standing({"ring": 2.0}), "out"], [12, {}]],
			{"start": Kit.mix(Stance.standing(Kit.mix(FOLDED, {"head": 22, "lean": -3, "bow": -1})), {"W": [19, 420], "stuck": STUCK}), "back": false, "effects": [{"k": "bolt_strike", "f": 26, "to": [19, 0], "size": 1.6, "seed": 4}]}),
		Kit.seq("intro_04_lod", "Ice: he kneels holding on to the spear, the head down; great spikes grow behind him as he gets up.", [
			[24, {"h": 13.5}], [6, {"head": -2}, "out"], [6, {}], [16, {"h": 30, "lean": 2, "bow": -2, "head": 8, "r": [10, 6], "a": -78, "l": [0, -21]}, "io"], end, [18, {}]],
			{"start": low, "back": false, "effects": [{"k": "ice_great_spikes", "f": 38, "to": [-30, 0], "turn": 180, "size": 0.9, "seed": 3}]}),
	]


static func _victories() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false}
	var shoulder: Dictionary = Stance.standing(_feet(-4, 8, 6))
	return [
		Kit.seq("victory_01_odchodzi", "Walks away: the spear goes onto his shoulder, he turns round and leaves; a bolt strikes behind him and he does not look.", [
			[12, shoulder, "io"], [14, {}], [9, _walk(-4, -1.0, 0, {"yaw": 180})[0][1], "io"]] + _walk(-4, -1.0, WALK_TICKS + WALK_TICKS / 2, {"yaw": 180}),
			Kit.mix(opts, {"effects": [{"k": "bolt_strike", "f": 88, "to": [22, 0], "turn": 0.0, "size": 2.0, "seed": 3}]})),
		Kit.seq("victory_02_na_wloczni", "On the spear: he drives it into the ground, and in a flash he stands on the end of its shaft, arms folded, looking down.", [
			[6, {"h": 31.5, "lean": -4, "r": [8, 16], "a": 86, "l": [2, -18]}, "out"], [3, {"h": 24, "lean": 14, "bow": -3, "head": 8, "f": [12, 0], "b": [-9, 0], "R": [16, STUCK_HAND], "a": -90, "ring": 2.0}, "snap", "impact"], [6, {}],
			[1, _planted(16)], [4, {"x": -4, "h": 16, "lean": 30, "bow": -5, "l": [-8, -14], "r": [-8, -14]}, "out"], [2, {"x": 4, "h": 40, "lean": 8, "bow": -1, "fa": [2, 32], "ba": [-6, 32]}, "in", "takeoff"],
			[3, {"x": 15, "h": SHAFT_END + 44, "lean": 6, "bow": -3, "fa": [6, 24], "ba": [-2, 27]}, "out", "apex"],
			[5, {"x": 15, "h": SHAFT_END + 24, "lean": 16, "bow": -4, "head": 10, "f": [18, SHAFT_END], "b": [14, SHAFT_END], "l": [4, -17], "r": [-4, -17]}, "in", "land"],
			[9, Kit.mix(FOLDED, {"x": 15.5, "h": SHAFT_END + 32.6, "lean": 1, "bow": -1, "head": 26}), "out"], [36, {"lean": 2.2, "head": 29}], [36, {"lean": 1, "head": 26}]],
			Kit.mix(opts, {"effects": [{"k": "bolt_dash", "f": 20, "len": 7, "size": 1.0}, {"k": "bolt_strike", "f": 62, "to": [-78, 0], "size": 1.8, "seed": 5}]})),
		Kit.seq("victory_03_piorun_w_grot", "Bolt onto the point: he lifts the spear to the sky, lightning comes down onto it, and he lays it on his shoulder still crackling.", [
			[8, {"h": 25, "lean": 12, "bow": -3, "r": [2, -9], "a": 60, "l": [4, -18]}, "out"], [4, Kit.mix(_feet(1, 11, 10), {"h": 31, "lean": -2, "bow": -1, "head": -8, "r": [6, 21], "a": 88, "l": [-7, -19]}), "snap"], [14, {}],
			[3, {"h": 29.5, "ring": 2.0}, "out", "impact"], [16, {}], [10, Stance.standing(_feet(0, 11, 8)), "io"], [50, {"head": 14}]],
			Kit.mix(opts, {"effects": [{"k": "bolt_point", "f": 24, "to": [9, 118], "turn": 0.0, "size": 2.0, "seed": 4}, {"k": "bolt_weapon", "f": 28, "len": 64}]})),
		Kit.seq("victory_04_mlynek", "Whirl: the spear goes round him twice at full speed with a turn, stops dead on his shoulder, and great spikes shoot up behind him.", [
			[5, {"h": 25, "lean": 14, "bow": -3, "r": [-6, -4], "a": 40}, "out"], [5, {"h": 29, "lean": 4, "yaw": 120, "r": [10, 4], "a": -120, "l": [-6, -16]}, "in"], [5, {"yaw": 250, "a": -330, "r": [12, 8]}, "lin"],
			[6, {"yaw": 360, "a": -560, "h": 30, "r": [10, 8]}, "lin"], [3, Kit.mix(Stance.ON_SHOULDER, Kit.mix(_feet(0, 13, 11), {"h": 27, "lean": 8, "bow": -3, "head": 12, "a": -568, "ring": 3.0})), "snap", "impact"], [10, {}],
			[10, Kit.mix(_feet(0, 10, 7), {"h": 30.5, "lean": 2, "bow": -2, "head": 12}), "io"], [44, {"head": 15}]],
			Kit.mix(opts, {"effects": [{"k": "ice_great_spikes", "f": 23, "to": [-34, 0], "turn": 180, "size": 1.0, "seed": 4}]})),
	]
