extends RefCounted
## Red's jumps (#43): from standing, out of the run and the second one in the air. No. 1 of the first two pools is the v44
## clip (jump, runJump), the new ones start at 2; v44 had no second jump, so that pool starts at 1. On the ground the legs
## straighten while the feet are still down (docs/animation/MOTION_RULES.md §4). The jump out of the run starts and ends
## in the run Dawid picked. The markers takeoff, apex and land are where the game cuts the clips into states.
## Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Moving := preload("res://tools/variants/red_moving.gd")

const LICK: float = 0.55
## Down on both legs, the sword off the shoulder and dragged behind him.
const COIL: Dictionary = {"x": 0, "h": 14, "lean": 46, "bow": -5.5, "head": 26, "r": [-13, -6], "a": 192, "l": [-12, -5], "f": [10, 0], "b": [-10, 0]}
## Both legs straight, the feet still on the ground.
const STRETCH: Dictionary = {"x": 3, "h": 28, "lean": 8, "bow": -1, "head": 14, "f": [7, 0.6], "b": [-3, 0.6]}
## Coming down: the legs reach for the ground, the sword still up behind him.
const REACH: Dictionary = {"x": 5, "h": 33, "lean": 16, "bow": -3, "head": 20, "r": [-6, 4], "a": 142, "l": [10, -4], "fa": [10, 25], "ba": [-6, 26]}
const SINK: Dictionary = {"x": 5, "h": 14, "lean": 36, "bow": -5.5, "head": 26, "r": [-4, -4], "a": 142, "l": [9, -14], "f": [16, 0], "b": [-8, 0]}
## Gathered small for a turn over the head.
const BALL: Dictionary = {"lean": 34, "bow": -5.5, "head": 26, "r": [5, 7], "a": 134, "l": [5, 6], "fa": [13, 8], "ba": [9, 12]}
## A jump from standing, ticks: down, stretched, at the top, down again; and how high his hips go.
const DOWN: int = 4
const PUSHING: int = 2
const RISE: int = 8
const HANG: int = 4
const FALL: int = 7
const TOP: float = 90.0
## Out of the run: the push on the front foot, and the flight back into the run's first drawing.
const RUN_PUSH: int = 4
const INTO_RUN: int = 3
const LAST_FLIGHT: float = 29.0
const PUSHED: Dictionary = {"x": 38, "h": 21, "lean": 54, "bow": -3, "head": 14, "r": [-17, -4], "a": 187, "l": [-15, 2], "f": [25, 0.6], "ba": [19, 11]}
## The picked run in the air: flat, both arms behind him, the legs thrown open.
const LEAP: Dictionary = {"h": 19.5, "lean": 78, "bow": -2, "head": 11, "r": [-18, -2], "a": 181, "l": [-19, 3], "fa": [23, 9], "ba": [-25, 6]}
## The second jump: how high it takes him, and how he comes out of it.
const SECOND_TOP: float = 116.0
const GATHER: Dictionary = {"x": 1, "h": 72, "lean": 32, "bow": -6, "head": 24, "r": [-12, -6], "a": 194, "l": [-9, -8], "fa": [11, 9], "ba": [4, 12]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_standing() + _running() + _second())


static func _more(effects: Array) -> Dictionary:
	return {"effects": effects, "fire": LICK, "trail": false}


## [param angle] in the turn that is nearest to [param last], so that the sword does not go round on the way.
static func _near(angle: float, last: float) -> float:
	return last + wrapf(angle - last, -180.0, 180.0)


static func _last(phases: Array, param: String, first: float) -> float:
	for phase: Array in phases:
		first = phase[1].get(param, first)
	return first


## Coil, stretch, [param air], the fall, the knees take it, back up into the stance.
static func _up(id: String, notes: String, stretch: Dictionary, air: Array, effects: Array = [], coil: Dictionary = {}) -> Dictionary:
	var off: Dictionary = Kit.mix(STRETCH, stretch)
	var round: Dictionary = {"yaw": _last(air, "yaw", 0.0), "flip": _last(air, "flip", 0.0)}
	var a: float = _near(REACH["a"] + round["flip"], _last(air, "a", off.get("a", COIL["a"])))
	round["a"] = a
	var touch: Dictionary = Kit.mix(round, {"h": 26, "lean": 20, "f": [13, 0], "b": [-5, 0]})
	return Red.seq(id, notes, [[DOWN, Kit.mix(COIL, coil), "out"], [PUSHING, off, "snap", "takeoff"]] + air
		+ [[FALL, Kit.mix(REACH, round), "down"], [1, touch, "lin", "land"], [3, Kit.mix(SINK, round), "out"], [2, {}]],
		Kit.mix({"start": Red.IDLE, "home": Red.IDLE, "back": 8, "end_x": 5}, _more(effects)))


static func _standing() -> Array[Dictionary]:
	return [
		_up("jump_up_02_wyrwanie", "Rip: the sword goes up first, out of the ground and past his face, and tears him off his feet.", {"r": [16, -2], "a": 352, "l": [-10, -6]}, [
			[RISE, {"x": 4, "h": TOP, "lean": -4, "bow": -1, "head": 24, "r": [7, 18], "a": 444, "l": [-12, -4], "fa": [6, 25], "ba": [-8, 24]}, "up", "apex"],
			[HANG, {"h": TOP + 1, "lean": 14, "bow": -4, "r": [-3, 13], "a": 492, "fa": [12, 14], "ba": [-5, 20]}, "io"]], [Red.slash(DOWN, 8, 4, 1.1)]),
		_up("jump_up_03_obrot", "Turn: once round on the way up, the sword draws a ring about him.", {"yaw": 60, "r": [-18, -1], "a": 183, "l": Red.FREE_HAND}, [
			[RISE, {"x": 4, "h": TOP, "lean": 12, "bow": -2, "head": 18, "yaw": 330, "r": [-17, 1], "a": 178, "fa": [9, 20], "ba": [-7, 23]}, "up", "apex"],
			[HANG, {"h": TOP + 1, "lean": 18, "bow": -4, "yaw": 360, "r": [-10, 4], "a": 160, "fa": [13, 14], "ba": [-5, 20]}, "out"]], [Red.slash(DOWN + 1, 9, 3, 1.1)], {"yaw": -30}),
		_up("jump_up_04_salto", "Somersault: up long, over his own head at the top, and he opens again on the way down.", {"r": [5, 15], "a": 96, "l": [4, 14]}, [
			[RISE - 3, {"x": 4, "h": 76, "lean": 10, "a": 112, "fa": [6, 24], "ba": [-6, 23]}, "up"],
			[4, Kit.mix(BALL, {"h": TOP + 3, "flip": 170}), "lin", "apex"],
			[4, {"h": 82, "flip": 345}, "lin"], [1, {"h": 79, "flip": 360}, "lin"]], [Red.slash(DOWN + 6, 8, 6, 1.0)]),
		_up("jump_up_05_w_tyl", "Backwards: the boots go up past his face and over, the sword trails after them.", {"lean": -12, "bow": 0, "head": 34, "r": [6, 14], "a": 92, "l": [-6, 12]}, [
			[RISE - 3, {"x": 2, "h": 74, "lean": -8, "flip": -50, "fa": [12, 20], "ba": [6, 24], "a": 100}, "up"],
			[4, Kit.mix(BALL, {"x": 1, "h": TOP + 3, "flip": -200, "r": [4, 10], "a": 118}), "lin", "apex"],
			[4, {"x": 3, "h": 80, "flip": -345}, "lin"], [1, {"h": 77, "flip": -360}, "lin"]], [Red.slash(DOWN + 5, 9, 7, 1.0)]),
		_up("jump_up_06_wybuch", "Blast: the ground goes off under him, he shoots up straight with the sword hanging below.", {"h": 28.4, "lean": 2, "bow": 0, "head": 20, "r": [-9, -13], "a": 246, "l": [-8, -14]}, [
			[RISE - 2, {"x": 4, "h": TOP + 3, "lean": 2, "a": 252, "fa": [2, 28], "ba": [-4, 27]}, "out", "apex"],
			[HANG + 2, {"h": TOP + 4, "lean": 22, "bow": -5, "r": [-13, -4], "a": 204, "l": [8, -6], "fa": [13, 11], "ba": [-3, 18]}, "io"]], [Red.burst(DOWN + 1, 1.2, 5, [0, 6])]),
		_up("jump_up_07_kolano", "Knee: one knee is driven up, he hangs over it with the sword back on the shoulder.", {"r": [-6, 2], "a": 150, "l": [10, 2]}, [
			[RISE, {"x": 5, "h": TOP, "lean": 6, "bow": -3, "head": 26, "r": [2, -4], "a": 128, "l": [-12, -4], "fa": [15, 6], "ba": [-5, 27]}, "up", "apex"],
			[HANG, {"h": TOP + 1, "lean": 16, "bow": -4, "a": 134, "fa": [14, 9], "ba": [-9, 23]}, "io"]], [Red.burst(DOWN + 1, 0.5, 3, [-2, 3])]),
		_up("jump_up_08_sruba", "Screw: two turns straight up with the sword held upright in front of him.", {"yaw": 90, "r": [6, 6], "a": 90, "l": [5, 5]}, [
			[RISE, {"x": 4, "h": TOP + 2, "lean": 2, "bow": 0, "head": 14, "yaw": 600, "r": [7, 8], "a": 90, "l": [6, 7], "fa": [2, 27], "ba": [-2, 26]}, "up", "apex"],
			[HANG, {"lean": 14, "bow": -4, "yaw": 720, "a": 120, "l": [10, -4], "fa": [12, 13], "ba": [-4, 19]}, "out"]], [Red.burst(DOWN + 1, 0.6, 3, [2, 4]), Red.slash(DOWN + 1, 9, 5, 1.0)], {"yaw": -60}),
		_up("jump_up_09_slup", "Pillar: a column of fire comes up under him and carries him, arms wide.", {"lean": 0, "bow": 0, "head": 28, "r": [-14, -4], "a": 196, "l": [15, -4]}, [
			[RISE, {"x": 4, "h": TOP + 4, "lean": -4, "bow": 0, "head": 34, "r": [-18, 2], "a": 184, "l": [18, 3], "fa": [5, 25], "ba": [-5, 27]}, "out", "apex"],
			[HANG + 1, {"h": TOP + 3, "lean": 18, "bow": -4, "r": [-12, 4], "a": 164, "l": [12, 0], "fa": [12, 13], "ba": [-5, 19]}, "io"]], [Red.pillar(DOWN + 1, 2, 1.0, 4)]),
		_up("jump_up_10_smuga", "Streak: down, and he is already at the top; a line of fire stands where he went up.", {"r": [6, 14], "a": 88, "l": [-8, -10]}, [
			[3, {"x": 4, "h": TOP + 5, "lean": 2, "bow": -1, "head": 20, "r": [6, 18], "a": 90, "fa": [3, 28], "ba": [-5, 27]}, "out", "apex"],
			[HANG + 4, {"h": TOP + 7, "lean": 20, "bow": -5, "head": 24, "r": [-6, 10], "a": 150, "l": [10, 0], "fa": [13, 10], "ba": [-4, 18]}, "io"]], [Red.burst(DOWN + 1, 0.8, 4, [2, 8]), {"k": "blaze_lance", "f": DOWN + 1, "len": 6, "angle": 90, "size": 1.0, "spot": [3, 30]}], {"h": 12, "lean": 56}),
	]


## Off the front foot without slowing down, [param air], and out of the LEAP at [param x] into the run again.
static func _leap(id: String, notes: String, push: Dictionary, air: Array, x: float, effects: Array = [], fall: int = 8) -> Dictionary:
	var off: Dictionary = Kit.mix(PUSHED, push)
	var round: Dictionary = {"x": x, "yaw": _last(air, "yaw", 0.0), "flip": _last(air, "flip", 0.0), "roll": _last(air, "roll", 0.0)}
	round["a"] = _near(LEAP["a"] + round["flip"], _last(air, "a", off["a"]))
	return Red.seq(id, notes, [[RUN_PUSH, off, "lin", "takeoff"]] + air + [[fall, Kit.mix(LEAP, round), "down", "land"]],
		Kit.mix({"start": Moving.stride(), "back": INTO_RUN, "end_x": x + LAST_FLIGHT}, _more(effects)))


static func _running() -> Array[Dictionary]:
	return [
		_leap("jump_run_02_dlugi_krok", "Long stride: the run simply goes on in the air, the legs thrown open, both arms behind.", {}, [
			[7, {"x": 118, "h": 78, "lean": 52, "bow": -3, "head": 18, "r": [-18, 1], "a": 178, "l": [-18, 5], "fa": [25, 8], "ba": [-26, 7]}, "up", "apex"],
			[4, {"x": 162, "h": 76, "lean": 60, "bow": -4}, "lin"]], 248),
		_leap("jump_run_03_salto", "Somersault: over his own head at full speed, the sword cuts the circle with him.", {"r": [-12, 4], "a": 166}, [
			[4, {"x": 86, "h": 66, "lean": 44, "r": [2, 10], "a": 130, "l": [4, 8], "fa": [8, 20], "ba": [-14, 16]}, "up"],
			[4, Kit.mix(BALL, {"x": 130, "h": 84, "flip": 170}), "lin", "apex"], [4, {"x": 174, "h": 74, "flip": 330}, "lin"],
			[2, {"x": 196, "h": 62, "flip": 360, "lean": 60, "r": [-12, 2], "a": 170 + 360, "fa": [16, 12], "ba": [-14, 14]}, "lin"]], 258, [Red.slash(RUN_PUSH + 4, 9, 6, 1.05)], 6),
		_leap("jump_run_04_wymach", "Swing: the sword is torn from behind through under him and up, it pulls him on and falls behind him again.", {"h": 22, "lean": 44, "r": [-14, -4], "a": 200, "l": [-14, 2]}, [
			[2, {"x": 60, "h": 46, "lean": 36, "r": [2, -12], "a": 268, "fa": [8, 20], "ba": [-18, 18]}, "lin"],
			[4, {"x": 104, "h": 80, "lean": 20, "bow": -1, "head": 20, "r": [15, 12], "a": 412, "l": [-14, -3], "fa": [6, 23], "ba": [-20, 16]}, "up", "apex"],
			[6, {"x": 168, "h": 80, "lean": 34, "bow": -4, "r": [-4, 15], "a": 508, "l": [-10, 0], "fa": [18, 12], "ba": [-12, 18]}, "lin"]], 250, [Red.slash(RUN_PUSH, 8, 4, 1.15)]),
		_leap("jump_run_05_obrot", "Turn: once round in the air, flat, the sword draws a ring.", {}, [
			[5, {"x": 94, "h": 72, "lean": 40, "bow": -3, "yaw": 130, "r": [-19, 0], "a": 183, "l": Red.FREE_HAND, "fa": [14, 18], "ba": [-15, 18]}, "up"],
			[5, {"x": 146, "h": 80, "lean": 38, "bow": -4, "yaw": 300, "r": [-18, 0], "fa": [13, 14], "ba": [-10, 17]}, "lin", "apex"],
			[2, {"x": 170, "h": 76, "lean": 50, "yaw": 360, "fa": [20, 12], "ba": [-20, 12]}, "lin"]], 252, [Red.slash(RUN_PUSH + 1, 9, 3, 1.15)]),
		_leap("jump_run_06_wybuch", "Blast: the push goes off under his foot, he is thrown up high and hangs there a moment.", {"h": 19, "lean": 48}, [
			[5, {"x": 98, "h": 94, "lean": 30, "bow": -2, "head": 20, "r": [-15, -9], "a": 206, "l": [-15, -6], "fa": [12, 15], "ba": [-16, 23]}, "out", "apex"],
			[6, {"x": 158, "h": 92, "lean": 44, "bow": -5, "r": [-17, -1], "a": 184, "fa": [16, 9], "ba": [-8, 15]}, "lin"]], 256, [Red.burst(RUN_PUSH, 1.15, 5, [22, 8]), Red.flames(RUN_PUSH, 18, 0.7, 2)], 9),
		_leap("jump_run_07_sruba", "Barrel: flat like an arrow he turns once about the sword.", {"lean": 62}, [
			[5, {"x": 96, "h": 68, "lean": 78, "bow": -1, "head": 10, "r": [-17, 0], "a": 176, "l": [-17, 2], "roll": 90, "fa": [-20, 14], "ba": [-24, 10]}, "up"],
			[6, {"x": 158, "h": 76, "lean": 82, "roll": 360, "fa": [-24, 8], "ba": [-26, 6]}, "lin", "apex"]], 246, [Red.slash(RUN_PUSH + 2, 9, 5, 0.95)]),
		_leap("jump_run_08_plotek", "Hurdle: low and flat, the front leg straight, the other folded away, he hardly leaves the run.", {"h": 21, "lean": 58}, [
			[5, {"x": 96, "h": 50, "lean": 64, "bow": -4, "head": 18, "r": [-18, 2], "a": 176, "l": [18, -4], "fa": [28, 3], "ba": [-6, 8]}, "out", "apex"],
			[3, {"x": 130, "h": 49, "lean": 66, "l": [6, -10]}, "lin"]], 192, [Red.flames(RUN_PUSH, 22, 0.5, 2)], 5),
		_leap("jump_run_09_kolano", "Knee: the knee goes in ahead of him, the sword lies ready over the shoulder.", {"h": 22, "lean": 46, "r": [-10, 4], "a": 164, "l": [-10, -4]}, [
			[6, {"x": 106, "h": 80, "lean": 30, "bow": -4, "head": 24, "r": [2, 4], "a": 140, "l": [-14, -5], "fa": [16, 5], "ba": [-19, 18]}, "up", "apex"],
			[5, {"x": 162, "h": 79, "lean": 40, "a": 150, "ba": [-22, 14]}, "lin"]], 250, [Red.burst(RUN_PUSH, 0.6, 3, [22, 4])]),
		_leap("jump_run_10_smuga", "Streak: off the foot and gone, a line of fire draws the way up and he glides down out of it.", {"h": 19, "lean": 58}, [
			[4, {"x": 142, "h": 82, "lean": 62, "bow": -2, "head": 14, "r": [-18, 0], "a": 192, "l": [-18, 2], "fa": [-20, 18], "ba": [-25, 12]}, "out", "apex"],
			[5, {"x": 190, "h": 82, "lean": 54, "bow": -5, "a": 184, "fa": [16, 9], "ba": [-14, 14]}, "lin"]], 284, [Red.burst(RUN_PUSH, 0.8, 4, [24, 10]), {"k": "blaze_lance", "f": RUN_PUSH, "len": 7, "angle": 34, "size": 1.3, "spot": [48, 34]}]),
	]


## Gathered in the air, a push against nothing, up, and into the pose in the air.
static func _again(id: String, notes: String, gather: Dictionary, phases: Array, effects: Array = []) -> Dictionary:
	var air: Dictionary = Kit.mix(Red.AIR, {"x": 8, "h": SECOND_TOP - 4, "yaw": _last(phases, "yaw", 0.0), "flip": _last(phases, "flip", 0.0)})
	air["a"] = _near(Red.AIR["a"] + air["flip"], _last(phases, "a", gather.get("a", GATHER["a"])))
	return Red.seq(id, notes, [[3, Kit.mix(GATHER, gather), "out"]] + phases + [[6, air, "in"]], Kit.mix({"start": Red.AIR, "back": false}, _more(effects)))


static func _second() -> Array[Dictionary]:
	var kicked: Dictionary = {"x": 2, "h": 84, "lean": 4, "bow": 0, "head": 18, "r": [-13, -3], "a": 196, "l": [13, -2], "fa": [4, 28], "ba": [-4, 28]}
	return [
		_again("jump_double_01_kop", "Kick: both boots go down against the air and it goes off under them.", {}, [
			[2, kicked, "snap", "takeoff"], [7, {"x": 6, "h": SECOND_TOP, "lean": 8, "r": [-14, 3], "a": 172, "fa": [10, 18], "ba": [-6, 24]}, "up", "apex"]], [Red.burst(4, 0.9, 5, [2, 52])]),
		_again("jump_double_02_schody", "Stairs: one boot, then the other, two steps up on two bursts of fire.", {"fa": [13, 8], "ba": [-6, 22]}, [
			[2, {"x": 3, "h": 80, "lean": 18, "bow": -2, "r": [-15, -3], "a": 188, "l": [12, 0], "fa": [6, 27], "ba": [12, 9]}, "snap", "takeoff"],
			[3, {"x": 5, "h": 94, "l": [2, -10]}, "out"], [2, {"x": 6, "h": 100, "lean": 10, "fa": [13, 7], "ba": [1, 28], "l": [-12, 0]}, "snap"],
			[5, {"x": 7, "h": SECOND_TOP, "ba": [-7, 24], "fa": [11, 16]}, "out", "apex"]], [Red.burst(4, 0.6, 3, [6, 50]), Red.burst(9, 0.7, 5, [6, 68])]),
		_again("jump_double_03_odbicie", "Off the sword: he hits the air under him with the flat of the blade and goes up on it.", {"lean": 6, "bow": -3, "r": [6, 17], "a": 112, "l": [5, 16]}, [
			[3, {"x": 1, "h": 80, "lean": 44, "bow": -5, "head": 24, "r": [13, -9], "a": -58, "l": [11, -7], "fa": [8, 14], "ba": [-6, 17]}, "snap", "takeoff"],
			[7, {"x": 6, "h": SECOND_TOP, "lean": 16, "bow": -3, "r": [-4, -14], "a": -146, "l": [-10, 2], "fa": [11, 14], "ba": [-8, 21]}, "up", "apex"]], [Red.slash(3, 4, 4, 1.1), Red.burst(5, 0.9, 4, [18, 50])]),
		_again("jump_double_04_salto", "Somersault: a kick down and over his own head.", {}, [
			[2, Kit.mix(kicked, {"r": [4, 13], "a": 120, "l": [4, 12]}), "snap", "takeoff"],
			[4, Kit.mix(BALL, {"x": 5, "h": SECOND_TOP - 4, "flip": 170}), "lin"], [4, {"x": 7, "h": SECOND_TOP, "flip": 330}, "lin", "apex"],
			[1, {"flip": 360}, "lin"]], [Red.burst(4, 0.55, 3, [2, 54]), Red.slash(4, 9, 6, 1.05)]),
		_again("jump_double_05_w_tyl", "Backwards: the boots kick up past his face, he goes over behind them.", {"lean": 20}, [
			[3, {"x": 0, "h": 88, "lean": -14, "bow": 0, "head": 34, "flip": -60, "r": [5, 13], "a": 104, "l": [-8, 9], "fa": [20, 16], "ba": [12, 23]}, "snap", "takeoff"],
			[4, Kit.mix(BALL, {"x": 2, "h": SECOND_TOP, "flip": -210, "a": 124}), "lin", "apex"], [4, {"x": 6, "flip": -345}, "lin"], [1, {"flip": -360}, "lin"]], [Red.slash(3, 9, 7, 1.05)]),
		_again("jump_double_06_obrot", "Turn: he throws the sword round himself flat and climbs on the ring.", {"yaw": -40, "r": [-17, -3], "a": 186}, [
			[2, {"x": 2, "h": 84, "lean": 14, "bow": -1, "yaw": 100, "r": [-19, 0], "a": 183, "l": Red.FREE_HAND, "fa": [8, 24], "ba": [-8, 25]}, "snap", "takeoff"],
			[7, {"x": 6, "h": SECOND_TOP, "yaw": 360, "r": [-15, 2], "a": 172, "fa": [11, 16], "ba": [-8, 21]}, "up", "apex"]], [Red.slash(3, 9, 3, 1.2)]),
		_again("jump_double_07_sruba", "Screw: two turns straight up, the sword upright against him.", {"yaw": -60, "r": [5, -4], "a": 100, "l": [4, -5]}, [
			[2, {"x": 2, "h": 85, "lean": 4, "bow": 0, "head": 14, "yaw": 60, "r": [6, 6], "a": 90, "l": [5, 5], "fa": [2, 28], "ba": [-2, 27]}, "snap", "takeoff"],
			[8, {"x": 6, "h": SECOND_TOP, "yaw": 660, "r": [6, 7], "fa": [5, 22], "ba": [0, 25]}, "up", "apex"], [1, {"yaw": 720}, "lin"]], [Red.burst(4, 0.55, 4, [2, 54]), Red.slash(5, 8, 5, 1.0)]),
		_again("jump_double_08_ognisty_miecz", "Rocket: the point straight down under him, a lance of fire comes out of it and pushes him up.", {"r": [6, 8], "a": 262, "l": [4, 9]}, [
			[2, {"x": 1, "h": 80, "lean": 20, "bow": -4, "head": 28, "r": [8, -5], "a": 270, "l": [6, -2], "fa": [-8, 20], "ba": [-14, 17]}, "snap", "takeoff"],
			[8, {"x": 5, "h": SECOND_TOP + 3, "lean": 12, "fa": [-4, 24], "ba": [-10, 22]}, "up", "apex"]], [{"k": "blaze_lance", "f": 5, "len": 7, "angle": -90, "size": 1.2}, Red.burst(5, 0.6, 3, [8, 40])]),
		_again("jump_double_09_kolo", "Wheel: long like a spoke he goes over with the sword at full stretch, one big burning wheel.", {"r": [-8, 12], "a": 160, "l": [-6, 12]}, [
			[2, {"x": 2, "h": 86, "lean": 4, "bow": 0, "head": 14, "flip": 20, "r": [5, 19], "a": 96, "l": [4, 18], "fa": [3, 28], "ba": [-6, 27]}, "snap", "takeoff"],
			[8, {"x": 7, "h": SECOND_TOP, "flip": 325, "a": 92}, "lin", "apex"], [1, {"flip": 360}, "lin"]], [Red.slash(3, 6, 6, 1.3), Red.slash(8, 5, 8, 1.3)]),
		_again("jump_double_10_smuga", "Streak: gathered, and he is up there already; a line of fire hangs where he went.", {"h": 71, "lean": 44}, [
			[3, {"x": 6, "h": SECOND_TOP + 3, "lean": 2, "bow": 0, "head": 16, "r": [6, 18], "a": 90, "l": [-9, -9], "fa": [2, 28], "ba": [-5, 27]}, "out", "takeoff"],
			[4, {"h": SECOND_TOP + 5, "lean": 16, "bow": -4, "r": [-3, 12], "a": 136, "fa": [12, 12], "ba": [-4, 19]}, "io", "apex"]], [Red.burst(4, 0.7, 4, [1, 58]), {"k": "blaze_lance", "f": 3, "len": 6, "angle": 90, "size": 1.0, "spot": [4, 62]}]),
	]
