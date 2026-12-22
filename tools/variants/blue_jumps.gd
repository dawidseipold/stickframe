extends RefCounted
## Blue's jumps (#231, 2026-12-22), four versions of each: from standing, out of the run and the second one in the
## air, all fast. Both sides. On the ground the legs straighten while the feet are still down
## (docs/animation/MOTION_RULES.md §4). The jump out of the run starts and ends in the run Dawid picked, at its speed.
## The markers takeoff, apex and land are where the game cuts them into state clips. Key format: variant_kit.gd.
## In a flip the spear's angle on screen is a - flip.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Running := preload("res://tools/variants/blue_running.gd")

## Down on both legs, coiled over them.
const COIL: Dictionary = {"x": 0, "h": 15.5, "lean": 36, "bow": -5, "head": 8, "r": [-10, -8], "a": 2, "f": [10, 0], "b": [-12, 0]}
## Both legs straight, the feet still on the ground.
const STRETCH: Dictionary = {"x": 3, "h": 32, "lean": 10, "bow": -1, "head": -6, "f": [7, 0.6], "b": [-4, 0.6]}
## Rolled up small.
const BALL: Dictionary = {"lean": 28, "bow": -7, "head": 12, "r": [7, -8], "g": 11, "fa": [12, 9], "ba": [7, 11]}
## Coming down: the legs reach for the ground, the spear still up behind him.
const REACH: Dictionary = {"lean": 16, "bow": -3, "head": 8, "r": [-2, 2], "a": 34, "g": 13, "fa": [11, 28], "ba": [-7, 29]}
## A jump from standing, ticks: down, stretched, up, at the top, down again.
const DOWN: int = 4
const PUSH: int = 2
const RISE: int = 9
const HANG: int = 3
const FALL: int = 8
const HIGH: float = 96.0
## Out of the run: the push on the front foot, up, down, and how far the hips go in all.
const RUN_PUSH: int = 4
const RUN_RISE: int = 10
const RUN_FALL: int = 9
const INTO_RUN: int = 3
const PUSHED: float = 48.0
const RUN_TOP: float = 172.0
const RUN_DOWN: float = 284.0
const RUN_END: float = 320.0
## The second jump: how high it takes him.
const SECOND_TOP: float = 132.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _standing() + _running() + _second():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## Coil, stretch, [param air] (up, top and down again), the knees take it, back up into the guard. [param turned]:
## the whole turns he has made by the time he lands.
static func _up(id: String, notes: String, coil: Dictionary, stretch: Dictionary, air: Array, turned: Dictionary = {}, effects: Array = []) -> Dictionary:
	var touch: Dictionary = Kit.mix({"x": 5, "h": 29, "lean": 18, "bow": -3, "f": [14, 0], "b": [-6, 0]}, turned)
	var sink: Dictionary = Kit.mix({"x": 5, "h": 15.5, "lean": 34, "bow": -5.5, "head": 6, "r": [-7, -8], "a": 4 + float(turned.get("flip", 0.0)), "g": 14, "f": [17, 0], "b": [-9, 0]}, turned)
	return Kit.seq(id, notes, [[DOWN, Kit.mix(COIL, coil), "out"], [PUSH, Kit.mix(STRETCH, stretch), "snap", "takeoff"]] + air + [[1, touch, "lin", "land"], [3, sink, "out"], [2, {}]],
		{"back": 7, "end_x": 5, "effects": effects})


static func _standing() -> Array[Dictionary]:
	return [
		_up("jump_up_01_wystrzal", "Shot: out of the coil into one straight line behind the point, a knee up at the top, and down with the spear trailing.", {"r": [-9, -10], "a": 30}, {"r": [7, 13], "a": 78, "g": 12}, [
			[RISE, {"x": 4, "h": HIGH, "lean": 4, "bow": -2, "head": 0, "r": [5, 12], "a": 74, "fa": [14, 13], "ba": [-5, 32]}, "up", "apex"],
			[HANG, {"h": HIGH + 1, "lean": 14, "bow": -4, "r": [2, 6], "a": 50, "fa": [13, 16], "ba": [-9, 27]}],
			[FALL, Kit.mix(REACH, {"x": 5, "h": 34}), "down"]]),
		_up("jump_up_02_sruba", "Screw: he winds up low and goes up spinning, the spear upright against him, and opens out of the turn on the way down.", {"yaw": -50, "r": [4, -8], "a": 40, "g": 10}, {"yaw": 60, "r": [5, 4], "a": 82, "g": 12}, [
			[RISE, {"x": 4, "h": HIGH, "lean": 6, "bow": -3, "head": 4, "yaw": 600, "r": [5, 2], "a": 86, "fa": [7, 22], "ba": [1, 27]}, "up", "apex"],
			[HANG, {"h": HIGH + 1, "yaw": 690, "r": [6, -2], "a": 60}, "lin"],
			[FALL, Kit.mix(REACH, {"x": 5, "h": 34, "yaw": 720}), "down"]], {"yaw": 720}),
		_up("jump_up_03_salto", "Somersault: straight up, rolled up small at the top with the spear going round with him, open again before the ground.", {}, {"r": [6, 8], "a": 60, "g": 12}, [
			[RISE - 2, Kit.mix(BALL, {"x": 4, "h": HIGH - 4, "flip": 110, "a": 150}), "up"],
			[HANG + 2, {"h": HIGH, "flip": 270, "a": 300}, "lin", "apex"],
			[FALL, Kit.mix(REACH, {"x": 5, "h": 34, "flip": 360, "a": 394}), "down"]], {"flip": 360}),
		_up("jump_up_04_blysk", "Flash: down, and he is already at the top; a bolt hangs where he went up.", {"h": 14, "lean": 42}, {"r": [7, 13], "a": 80, "g": 12}, [
			[3, {"x": 4, "h": HIGH, "lean": 8, "bow": -2, "head": 0, "r": [6, 12], "a": 74, "fa": [4, 32], "ba": [-7, 31]}, "out", "apex"],
			[HANG + 3, {"h": HIGH + 3, "lean": 20, "bow": -5, "head": 6, "r": [2, 4], "a": 44, "fa": [14, 14], "ba": [-4, 22]}, "out"],
			[FALL, Kit.mix(REACH, {"x": 5, "h": 34}), "down"]], {}, [{"k": "bolt_dash", "f": DOWN, "len": 6, "size": 1.0}]),
	]


## Out of the run, off the front foot without slowing down, [param air], and down into the next stride.
static func _leap(id: String, notes: String, push: Dictionary, air: Array, effects: Array = []) -> Dictionary:
	var off: Dictionary = {"x": PUSHED, "h": 22, "lean": 44, "bow": -2.5, "head": 4, "r": [2, -6], "a": 8, "g": 13, "f": [25, 0.6], "ba": [18, 9]}
	return Kit.seq(id, notes, [[RUN_PUSH, Kit.mix(off, push), "lin", "takeoff"]] + air, {"start": Running._picked_stride(), "back": INTO_RUN, "end_x": RUN_END, "effects": effects})


static func _running() -> Array[Dictionary]:
	var down: Dictionary = {"x": RUN_DOWN, "h": 28, "lean": 56, "bow": -3, "head": 8, "r": [0, -9], "a": -4, "g": 13, "fa": [22, 20], "ba": [-26, 15]}
	return [
		_leap("jump_run_01_lot", "Flight: one long flat leap behind the point, the legs split wide, and on into the run.", {}, [
			[RUN_RISE, {"x": RUN_TOP, "h": 66, "lean": 62, "bow": -2, "head": -14, "r": [16, 0], "a": 4, "fa": [-31, 9], "ba": [27, 9]}, "up", "apex"],
			[RUN_FALL, down, "down"]]),
		_leap("jump_run_02_salto", "Somersault: he throws himself over forwards, rolled up round the spear, and lands running.", {"r": [8, 2], "a": 30}, [
			[RUN_RISE, Kit.mix(BALL, {"x": RUN_TOP, "h": 78, "flip": 200, "a": 220}), "up", "apex"],
			[RUN_FALL, Kit.mix(down, {"flip": 360, "a": 356}), "down"]]),
		_leap("jump_run_03_wiertlo", "Drill: level behind the point, one turn about his own spear over the top of the leap.", {}, [
			[4, {"x": 98, "h": 50, "lean": 70, "bow": -2, "head": 2, "r": [15, -8], "a": 14, "fa": [-20, 20], "ba": [-31, 7]}, "out"],
			[8, {"x": 198, "h": 64, "lean": 78, "a": -8, "roll": 360}, "lin", "apex"],
			[RUN_FALL - 2, Kit.mix(down, {"roll": 360}), "down"]]),
		_leap("jump_run_04_blysk", "Flash: off the foot and gone; a bolt draws the way up, and he glides down out of it into the run.", {"h": 20, "lean": 52, "a": 14}, [
			[4, {"x": 158, "h": 76, "lean": 58, "bow": -2, "head": -8, "r": [15, 4], "a": 18, "fa": [-29, 14], "ba": [-24, 21]}, "out", "apex"],
			[4, {"x": 200, "h": 74, "lean": 50, "bow": -4, "r": [6, -4], "a": 4, "fa": [12, 16], "ba": [-27, 14]}, "lin"],
			[RUN_FALL - 1, down, "down"]], [{"k": "bolt_dash", "f": RUN_PUSH, "len": 5, "size": 1.0}]),
	]


## Gathered in the air, a kick against nothing (or against ice), up, and into the pose in the air.
static func _again(id: String, notes: String, phases: Array, turned: Dictionary = {}, effects: Array = []) -> Dictionary:
	var air: Dictionary = Kit.mix({"x": 10, "h": SECOND_TOP - 5, "lean": 12, "bow": -2, "head": 0, "r": [-3, -8], "a": 10 + float(turned.get("flip", 0.0)), "g": 14, "fa": [10, 23], "ba": [-7, 28]}, turned)
	return Kit.seq(id, notes, phases + [[6, air, "in"]], {"start": Kit.AIR, "back": false, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


static func _second() -> Array[Dictionary]:
	var gather: Dictionary = {"x": 1, "h": 79, "lean": 32, "bow": -6, "head": 10, "r": [2, -9], "a": 8, "g": 12, "fa": [11, 12], "ba": [3, 14]}
	return [
		_again("jump_double_01_lodowy_stopien", "Ice step: a crystal opens under his feet, he kicks off it with both legs and the butt end, and it shatters.", [
			[4, Kit.mix(gather, {"r": [9, -2], "a": 86, "g": 11}), "out"],
			[2, {"x": 3, "h": 94, "lean": 8, "bow": -1, "head": -6, "r": [8, -4], "a": 88, "fa": [3, 32], "ba": [-5, 32]}, "snap", "takeoff"],
			[8, {"x": 8, "h": SECOND_TOP, "lean": 6, "bow": -3, "r": [6, 8], "a": 72, "fa": [14, 14], "ba": [-5, 31]}, "up", "apex"]], {},
			[Light._ice("ice_crystal", 2, {"air": [2, 56], "s": {"hold_ticks": 1}}, 0.34, 5)]),
		_again("jump_double_02_salto", "Somersault: he pulls the spear under him and it throws him over, one fast roll up.", [
			[3, gather, "out"],
			[2, {"x": 3, "h": 92, "lean": 20, "bow": -2, "head": 0, "r": [6, 6], "a": 50, "fa": [2, 32], "ba": [-9, 31], "flip": 20}, "snap", "takeoff"],
			[8, Kit.mix(BALL, {"x": 8, "h": SECOND_TOP, "flip": 300, "a": 320}), "up", "apex"]], {"flip": 360}),
		_again("jump_double_03_sruba", "Screw: two turns straight up, the spear upright against him.", [
			[3, Kit.mix(gather, {"yaw": -50, "r": [5, -6], "a": 50}), "out"],
			[2, {"x": 3, "h": 92, "lean": 8, "bow": -1, "head": 0, "yaw": 60, "r": [5, 4], "a": 84, "fa": [3, 32], "ba": [-5, 32]}, "snap", "takeoff"],
			[8, {"x": 8, "h": SECOND_TOP, "yaw": 640, "lean": 6, "bow": -3, "r": [5, 2], "a": 86, "fa": [6, 24], "ba": [0, 28]}, "up", "apex"]], {"yaw": 720}),
		_again("jump_double_04_blysk", "Flash: gathered for a moment, and gone upwards; a bolt hangs between.", [
			[4, Kit.mix(gather, {"h": 78, "r": [-9, -7], "a": 24}), "out"],
			[3, {"x": 8, "h": SECOND_TOP, "lean": 10, "bow": -2, "head": -4, "r": [7, 12], "a": 74, "fa": [2, 32], "ba": [-9, 31]}, "snap", "takeoff"],
			[4, {"h": SECOND_TOP + 2, "lean": 18, "bow": -5, "r": [3, 4], "a": 46, "fa": [13, 14], "ba": [-4, 22]}, "out", "apex"]], {}, [{"k": "bolt_dash", "f": 4, "len": 5, "size": 1.0}]),
	]
