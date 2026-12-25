extends RefCounted
## Red at a wall (#43): walking up to it and standing at it (the walk up ends in the first drawing of that loop),
## running into it, sliding down it, and catching the edge into the hang by the left hand (the sword stays in the
## right). No. 1 of every pool is the v44 clip (wallWalk with wallIdle, wallRun, wallSlide40, wallHang), the new ones
## start at 2. The wall stands to his right, its face at wall_x and its edge at wall_top (saved in the clip). With his back
## to it (yaw 180) ahead is away from the wall. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Moving := preload("res://tools/variants/red_moving.gd")
const Jumps := preload("res://tools/variants/red_jumps.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

const WALK_WALL: float = 38.0
const RUN_WALL: float = 100.0
const SLIDE_WALL: float = 20.0
const LEDGE_WALL: float = 14.0
const LEDGE_TOP: float = 90.0
## The slide: from where to where the hips go and how long it takes, faster than v44's.
const SLIDE_FROM: float = 172.0
const SLIDE_TO: float = 32.0
const SLIDE_TICKS: int = 40
## The sword on the neck in one hand, as in the picked walk.
const ON_NECK: Dictionary = {"r": [8, 4], "a": 172}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _standing() + _run_ins() + _slides() + _grabs():
		out.append(spec)
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -float(spec["wall_x"])
		out.append(left)
	return out


static func _more(effects: Array, wall: float) -> Dictionary:
	return {"effects": effects, "fire": Jumps.LICK, "trail": false, "wall_x": wall}


## A step out of the walk, [param phases] and into [param base]; and the loop of one breath in it.
static func _stand(name: String, notes: String, phases: Array, into: int, base: Dictionary, sway: Dictionary, effects: Array = []) -> Array[Dictionary]:
	var step: Array = [10, Kit.mix(ON_NECK, {"x": 8, "h": 26, "lean": 8, "bow": -2.5, "head": 22, "l": [4, -18], "f": [12, 0], "b": [2, 0]}), "io"]
	var home: Dictionary = Kit.mix(Red.IDLE, base)
	home["a"] = Red.near(base["a"], Red.last(phases, "a", ON_NECK["a"]))
	var up: Dictionary = Red.seq("wall_approach_" + name, notes, [step] + phases + [[into, home, "io"]],
		Kit.mix({"start": Moving.step(), "back": false}, _more(effects, WALK_WALL)))
	var loop: Dictionary = Stance._idle("wall_idle_" + name, notes, Kit.mix(Red.IDLE, base), sway)
	loop["wall_x"] = WALK_WALL
	loop["effects"] = [{"k": "fire_trail", "f": 0, "len": int(loop["keys"][-1][0]) + 1, "size": Moving.WALK_FIRE}]
	return [up, loop]


static func _standing() -> Array[Dictionary]:
	var w: float = WALK_WALL
	var out: Array[Dictionary] = []
	out += _stand("02_dlon", "Hand: the free hand goes onto the wall and takes his weight, the sword stays on the neck.", [
		[8, {"x": 14, "h": 26.5, "lean": 12, "f": [21, 0], "b": [2, 0], "L": [w - 14.0, 44]}, "in"]], 8,
		Kit.mix(ON_NECK, {"x": 17, "h": 25.5, "lean": 17, "bow": -4, "head": 26, "f": [25, 0], "b": [5, 0], "L": [w - 17.0, 43]}), {"h": [0.4, 1], "lean": [0.8, 1], "head": [3.0, 1], "a": [1.5, 1]})
	out += _stand("03_czolo", "Forehead: he lets his head drop against the wall, both arms hang, the sword drags on the ground behind him.", [
		[8, {"x": 18, "h": 26, "lean": 16, "r": [-8, -14], "a": 214, "l": [0, -19], "f": [25, 0], "b": [4, 0]}, "in"]], 8,
		{"x": 20, "h": 25.5, "lean": 24, "bow": -4, "head": 34, "f": [27, 0], "b": [8, 0], "r": [-8, -16], "a": 210, "l": [1, -19]}, {"h": [0.3, 1], "head": [1.0, 1], "a": [0.6, 1], "r": [[0.4, 0.4], 1], "l": [[0.8, 0.2], 1]})
	out += _stand("04_plecy", "Back: he turns round and drops his back against the wall, one sole up on it, the point of the sword on the ground.", [
		[9, {"x": 24, "h": 26, "yaw": 100, "lean": 4, "bow": -1, "r": [10, 4], "a": 96, "l": [-4, -18], "fa": [5, 26], "ba": [-5, 26]}, "io"],
		[7, {"x": 29, "h": 25, "yaw": 180, "lean": -12, "r": [13, -2], "a": -60, "fa": [8, 25], "ba": [-4, 24]}, "io"]], 6,
		{"x": 29, "h": 24.5, "yaw": 180, "lean": -14, "bow": -2, "head": 34, "r": [14, -4], "a": -76, "l": [-2, -18], "fa": [11, 24.5], "ba": [-8, 12]}, {"h": [0.3, 1], "head": [3.0, 1], "l": [[0.8, 0.3], 1]})
	out += _stand("05_stopa", "Boot: one boot up on the wall, the elbow on that knee, the sword over the shoulder.", [
		[9, {"x": 12, "h": 27, "lean": 4, "fa": [16, 18], "ba": [-2, 27], "r": [6, 0], "a": 140, "l": [6, -14]}, "io"]], 8,
		{"x": 14, "h": 26.5, "lean": 24, "bow": -5, "head": 22, "fa": [23, 11], "ba": [-6, 26.5], "r": [4, -2], "a": 126, "l": [13, -11]}, {"h": [0.4, 1], "lean": [1.0, 1], "head": [3.0, 1], "a": [1.5, 1]})
	out += _stand("06_miecz", "On the sword: the point into the ground before the wall, both hands on it, he looks up along the wall.", [
		[7, {"x": 10, "h": 27, "lean": 0, "r": [-8, 4], "a": 200, "l": [2, -14], "f": [18, 0], "b": [1, 0]}, "out"],
		[5, {"x": 11, "h": 25, "lean": 20, "r": [13, -4], "a": 276, "l": [11, -2]}, "hit"]], 9,
		{"x": 11, "h": 26.5, "lean": 12, "bow": -3, "head": -14, "f": [18, 0], "b": [1, 0], "r": [13, -3], "a": -84, "l": [11, -1]}, {"h": [0.4, 1], "lean": [0.8, 1], "head": [3.0, 1]}, [Red.slash(17, 5, 4, 0.9), Red.burst(22, 0.5, 3, [29, 3])])
	return out


## Out of the run and back onto both feet [param off] pixels away from the wall.
static func _run_in(id: String, notes: String, phases: Array, off: float, effects: Array, back: int = 10) -> Dictionary:
	return Red.seq(id, notes, phases, Kit.mix({"start": Moving.stride(), "home": Red.IDLE, "back": back, "end_x": RUN_WALL - off}, _more(effects, RUN_WALL)))


static func _run_ins() -> Array[Dictionary]:
	var w: float = RUN_WALL
	var fly: Dictionary = Kit.mix(Jumps.LEAP, {"x": 46, "h": 24, "lean": 50})
	return [
		_run_in("wall_run_in_02_stopa", "Sole: one boot up on the wall takes the speed, the knee gives and pushes him back down onto both feet.", [
			[4, Kit.mix(fly, {"h": 30, "lean": 30}), "lin"], [3, {"x": w - 27, "h": 34, "lean": 4, "bow": -4, "head": 20, "fa": [25, 8], "ba": [-12, 25], "l": [10, 0]}, "lin", "impact"],
			[3, {"x": w - 17, "h": 32, "lean": 14, "bow": -5, "fa": [15, 4], "ba": [-8, 26]}, "out"], [5, {"x": w - 36, "h": 28, "lean": 4, "bow": -3, "r": [-10, 2], "a": 160, "fa": [16, 20], "ba": [-8, 25]}, "out"],
			[3, {"x": w - 42, "h": 17, "lean": 26, "bow": -5, "head": 24, "f": [w - 30, 0], "b": [w - 54, 0]}, "in", "land"], [4, {}]], 42, [Red.burst(7, 0.5, 3, [w - 3, 27])]),
		_run_in("wall_run_in_03_bark", "Shoulder: he doesn't brake at all, the shoulder goes into the wall and fire comes out of it.", [
			[5, Kit.mix(Jumps.LEAP, {"x": 56, "h": 20, "lean": 56, "l": [6, -6]}), "lin"], [3, {"x": w - 20, "h": 21, "lean": 36, "bow": -5, "head": 14, "l": [8, -8], "f": [w - 12, 0], "b": [w - 44, 0]}, "lin", "impact"],
			[2, {"x": w - 17, "h": 19, "lean": 40}, "out"], [5, {"ring": 1.5}], [6, {"x": w - 26, "h": 21, "lean": 24, "f": [w - 15, 0], "b": [w - 40, 0], "r": [-10, -4], "a": 170}, "out"]], 28, [Red.burst(8, 1.1, 5, [w - 3, 38])]),
		_run_in("wall_run_in_04_rece", "Hand: he catches himself on one hand, the arm and the front knee give, he hangs there a moment and pushes off.", [
			[5, Kit.mix(Jumps.LEAP, {"x": 54, "h": 21, "lean": 46, "l": [12, 2]}), "lin"], [2, {"x": w - 27, "h": 23, "lean": 22, "bow": -3, "head": 16, "L": [26, 46], "f": [w - 14, 0], "ba": [-18, 18]}, "lin", "impact"],
			[3, {"x": w - 20, "h": 20, "lean": 30, "bow": -5, "L": [19, 43], "f": [w - 12, 0], "b": [w - 36, 0]}, "out"], [5, {}], [6, {"x": w - 26, "h": 25, "lean": 8, "l": [12, -6], "r": [-6, -4], "a": 158}, "out"]], 28, []),
		_run_in("wall_run_in_05_salto", "Up and over: two steps up the wall and backwards over his head onto his feet.", [
			[4, Kit.mix(fly, {"h": 30, "lean": 26}), "lin"], [3, {"x": w - 24, "h": 40, "lean": -4, "bow": -2, "head": 14, "fa": [22, 6], "ba": [4, 26], "l": [-8, 6]}, "lin", "impact"],
			[3, {"x": w - 22, "h": 56, "lean": -16, "fa": [6, 25], "ba": [20, 2]}, "lin"], [2, {"x": w - 28, "h": 66, "lean": -10, "flip": -50, "fa": [20, 16], "ba": [20, 12], "r": [-10, 6], "a": 150}, "out", "takeoff"],
			[6, Kit.mix(Jumps.BALL, {"x": w - 50, "h": 66, "flip": -230, "r": [2, 10]}), "lin"], [4, {"x": w - 62, "h": 34, "flip": -350, "lean": 20, "fa": [12, 20], "ba": [-6, 24]}, "in"],
			[2, {"x": w - 64, "h": 17, "flip": -360, "lean": 34, "bow": -5, "head": 24, "f": [w - 52, 0], "b": [w - 76, 0], "r": [-6, 0], "a": 146}, "lin", "land"], [4, {}]], 64, [Red.burst(7, 0.45, 3, [w - 3, 34]), Red.burst(10, 0.55, 4, [w - 3, 54]), Red.slash(11, 9, 6, 1.0)]),
		_run_in("wall_run_in_06_ostrze", "Blade: the sword comes over and into the wall first, he runs up against it and tears it out again.", [
			[4, Kit.mix(Jumps.LEAP, {"x": 40, "h": 26, "lean": 22, "r": [-2, 15], "a": 130, "l": [-1, 14]}), "lin"], [2, {"x": 58, "h": 24, "lean": 34, "bow": -3, "head": 14, "r": [16, 6], "a": 4, "l": [13, 6], "f": [70, 0], "ba": [-18, 14]}, "hit"],
			[4, {"x": 70, "h": 20, "lean": 26, "bow": -5, "r": [8, 3], "l": [6, 3], "f": [82, 0], "b": [54, 0]}, "out"], [5, {"ring": 1.5}], [4, {"x": 62, "h": 23, "lean": 0, "r": [9, 4], "a": 30, "l": [7, 4], "f": [74, 0], "b": [50, 0]}, "in"]], 40, [Red.slash(4, 4, 4, 1.05), Red.burst(6, 0.95, 5, [w - 2, 44])]),
	]


## Out of the air against the wall, down it in [param pose] and off onto both feet. Sparks of fire at [param rub], the
## height over the hips at which something rubs along the wall. [param landing]: how he lands otherwise.
static func _slide(id: String, notes: String, pose: Dictionary, rub: float, size: float = 0.3, landing: Dictionary = {}) -> Dictionary:
	var effects: Array = []
	var speed: float = (SLIDE_FROM - SLIDE_TO) / SLIDE_TICKS
	for i in 7:
		effects.append(Red.burst(5 + i * 5, size, i + 1, [SLIDE_WALL - 1.0, SLIDE_FROM - speed * (1 + i * 5) + rub]))
	var low: Dictionary = Kit.mix({"x": -8, "h": 16, "lean": 30, "bow": -5, "head": 26, "r": [-8, 0], "a": 152, "l": [9, -12], "f": [4, 0], "b": [-20, 0]}, landing)
	low["a"] = Red.near(low["a"], pose["a"])
	return Red.seq(id, notes, [[4, Kit.mix(pose, {"h": SLIDE_FROM}), "out", "impact"], [SLIDE_TICKS, {"h": SLIDE_TO}, "lin"], [3, low, "out", "land"], [3, {}]],
		Kit.mix({"start": Kit.mix(Red.AIR, {"x": -16, "h": SLIDE_FROM + 16}), "home": Red.IDLE, "back": 9, "end_x": -8}, _more(effects, SLIDE_WALL)))


static func _slides() -> Array[Dictionary]:
	return [
		_slide("wall_slide_02_ostrze", "Blade: the sword is in the wall and cuts a burning furrow down it.",
			{"x": 0, "lean": 16, "bow": -4, "head": 14, "r": [13, 9], "a": 14, "l": [-13, -5], "fa": [17, 7], "ba": [17, 20]}, 25, 0.35),
		_slide("wall_slide_03_dlon", "Hand: the palm and both soles brake, the sword is up behind him.",
			{"x": -1, "lean": 8, "bow": -4, "head": 18, "r": [-12, 4], "a": 148, "l": [15, 9], "fa": [19, 5], "ba": [18, 21]}, 24, 0.25),
		_slide("wall_slide_04_plecy", "Back: leaning on the wall as he goes down it, one sole braced behind him, the sword before him.",
			{"x": 11, "yaw": 180, "lean": -8, "bow": -2, "head": 30, "r": [12, -8], "a": 74, "l": [-2, -18], "fa": [12, 23], "ba": [-8, 14]}, -14, 0.3, {"r": [10, -2], "a": 40, "l": [-6, -14]}),
		_slide("wall_slide_05_but", "Boot: one straight leg against the wall, he hangs back from it, sword and arm out behind.",
			{"x": -7, "lean": -16, "bow": -1, "head": 34, "r": [-17, 0], "a": 176, "l": [-13, 9], "fa": [26, 4], "ba": [10, 24]}, -4, 0.4),
		_slide("wall_slide_06_wisi", "Hanging: both hands on the handle over his head, he hangs from the sword as it cuts down.",
			{"x": 4, "lean": -4, "bow": 0, "head": 8, "r": [10, 17], "a": 6, "l": [7, 17], "fa": [8, 26], "ba": [-5, 27]}, 32, 0.4),
		_slide("wall_slide_07_kuca", "Crouched: he squats on the wall as if it were the ground, a hand between his feet.",
			{"x": -4, "lean": 30, "bow": -6, "head": 6, "r": [-14, 5], "a": 164, "l": [15, -5], "fa": [23, -3], "ba": [23, 9]}, 4, 0.35),
	]


## Out of the air onto the edge with the left hand, the body swings in under it into [param hang], and a breath.
static func _grab(id: String, notes: String, hang: Dictionary, swing: Dictionary, effects: Array = []) -> Dictionary:
	var spec: Dictionary = Red.seq(id, notes, [
		[3, Kit.mix({"x": -5, "h": 64, "lean": 16, "bow": -2, "head": 0, "L": [19, LEDGE_TOP], "r": [-12, -4], "a": 170, "fa": [-6, 27], "ba": [-13, 24]}, swing), "snap", "impact"],
		[4, Kit.mix(hang, {"h": float(hang["h"]) - 3.0, "lean": float(hang["lean"]) - 9.0, "bow": -5}), "out"], [5, hang, "io"], [12, {"h": float(hang["h"]) - 0.7, "head": float(hang["head"]) + 3.0, "ring": 1.0}], [12, hang]],
		Kit.mix({"start": Kit.mix(Red.AIR, {"x": -26, "h": 58}), "back": false}, _more(effects, LEDGE_WALL)))
	spec["wall_top"] = LEDGE_TOP
	return spec


static func _grabs() -> Array[Dictionary]:
	var top: float = LEDGE_TOP
	return [
		_grab("ledge_grab_02_stopy", "Soles: both soles on the wall one above the other, the sword hangs straight down behind him.",
			{"x": -3, "h": 61, "lean": 10, "bow": -3, "head": 4, "L": [17, top], "r": [-7, -17], "a": 268, "fa": [16, 5], "ba": [16, 21]}, {}),
		_grab("ledge_grab_03_na_barku", "On the shoulder: he hangs there as if he were waiting, the sword over the shoulder, one leg loose.",
			{"x": -3, "h": 60, "lean": 6, "bow": -3, "head": 20, "L": [17, top], "r": [3, -3], "a": 132, "fa": [16, 12], "ba": [0, 28]}, {"r": [-4, 4], "a": 150}),
		_grab("ledge_grab_04_luzno", "Loose: at the full length of the arm, both legs hanging, everything swings a little.",
			{"x": 3, "h": 57, "lean": 4, "bow": -2, "head": 8, "L": [11, top], "r": [-6, -18], "a": 262, "fa": [3, 28], "ba": [-4, 27]}, {"fa": [-12, 25], "ba": [-17, 21]}),
		_grab("ledge_grab_05_gotowy", "Ready: high under the edge, a knee drawn up, the sword held out behind for a blow.",
			{"x": -4, "h": 67, "lean": 14, "bow": -5, "head": 0, "L": [18, top], "r": [-15, -4], "a": 186, "fa": [17, 0], "ba": [16, 19]}, {}),
		_grab("ledge_grab_06_na_mieczu", "By the sword: the blade goes over the edge and he hangs from the handle with both hands.",
			{"x": -1, "h": 60, "lean": 8, "bow": -3, "head": 6, "R": [12, top + 3.0], "a": 2, "l": [10, 14], "fa": [14, 10], "ba": [14, 24]},
			{"R": [16, top + 4.0], "a": 6, "l": [12, 10]}, [Red.slash(0, 4, 4, 0.9), Red.burst(3, 0.6, 3, [26, top + 3.0])]),
	]
