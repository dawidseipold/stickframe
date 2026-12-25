extends RefCounted
## Red's two v44 jumps Dawid kept (2026-12-25), fitted to the run and the walk he picked (#43): runJump starts and lands in
## that run and keeps its speed all the way (v44's own is little more than half as fast), walkJump starts and lands in that
## walk. The poses and their timing are v44's own drawings, read off in body terms. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Moving := preload("res://tools/variants/red_moving.gd")
const Jumps := preload("res://tools/variants/red_jumps.gd")

## v44 runJump from the push on, drawings 15-44; the hips go at the picked run's speed.
const RUN_JUMP: Array = [
	[4, {"x": 38, "h": 16, "lean": 61, "bow": -2.5, "head": 26, "r": [-18, -7], "a": 207, "l": [17, -1], "fa": [1, 7], "b": [28, 0]}, "lin", "takeoff"],
	[2, {"x": 57, "h": 22, "lean": 53, "bow": -2.5, "head": 21, "r": [-18, -7], "a": 207, "l": [18, -1], "fa": [2, 8], "ba": [-16, 22]}, "lin"],
	[2, {"x": 76, "h": 46, "lean": 48, "bow": -2.5, "head": 17, "r": [-19, -5], "a": 222, "l": [18, -1], "fa": [4, 8], "ba": [-17, 22]}, "lin"],
	[3, {"x": 104, "h": 65, "lean": 47, "bow": -2.5, "head": 17, "r": [-19, -6], "a": 226, "l": [18, -1], "fa": [6, 8], "ba": [-17, 22]}, "lin"],
	[4, {"x": 141, "h": 84, "lean": 50, "bow": -2.5, "head": 18, "r": [-18, -6], "a": 231, "l": [18, -1], "fa": [5, 9], "ba": [-13, 21]}, "lin"],
	[4, {"x": 179, "h": 89, "lean": 55, "bow": -2.5, "head": 21, "r": [-19, -6], "a": 232, "l": [18, -1], "fa": [3, 9], "ba": [-6, 13]}, "lin"],
	[4, {"x": 217, "h": 82, "lean": 60, "bow": -2.5, "head": 25, "r": [-19, -3], "a": 223, "l": [18, -3], "fa": [8, 11], "ba": [-9, 10]}, "lin"],
	[4, {"x": 254, "h": 63, "lean": 63, "bow": -2.5, "head": 26, "r": [-19, -1], "a": 214, "l": [18, -5], "fa": [19, 15], "ba": [-15, 8]}, "lin"],
	[3, {"x": 282, "h": 43, "lean": 65, "bow": -2.5, "head": 28, "r": [-19, -1], "a": 209, "l": [18, -7], "fa": [24, 14], "ba": [-19, 8]}, "lin"],
	[3, {"x": 311, "h": 18, "lean": 68, "bow": -2.5, "head": 28, "r": [-18, -5], "a": 202, "l": [15, -7], "fa": [22, 18], "ba": [-20, 11]}, "lin"],
]
## v44 walkJump from the crouch on, drawings 26-63.
const WALK_JUMP: Array = [
	[5, {"x": -1, "h": 12, "lean": 42, "bow": -2.5, "head": 27, "r": [-5, -15], "a": 167, "l": [-1, -17], "f": [12, 0], "b": [-12, 0]}, "lin"],
	[3, {"x": 5, "h": 16, "lean": 40, "bow": -2.5, "head": 27, "r": [-5, -16], "a": 156, "l": [0, -18], "f": [12, 0], "ba": [-14, 14]}, "lin"],
	[3, {"x": 18, "h": 28, "lean": 21, "bow": -2.5, "head": 17, "r": [11, -12], "a": 101, "l": [12, -17], "fa": [-6, 28], "ba": [-16, 18]}, "lin"],
	[3, {"x": 35, "h": 47, "lean": 35, "bow": -2.5, "head": 23, "r": [-5, -16], "a": 145, "l": [13, -5], "fa": [9, 17], "ba": [-13, 20]}, "lin"],
	[4, {"x": 53, "h": 59, "lean": 45, "bow": -2.5, "head": 29, "r": [-13, -10], "a": 179, "l": [18, -1], "fa": [18, 11], "ba": [-9, 18]}, "lin"],
	[4, {"x": 71, "h": 64, "lean": 47, "bow": -2.5, "head": 30, "r": [-15, -7], "a": 200, "l": [18, -1], "fa": [21, 10], "ba": [-4, 15]}, "lin"],
	[4, {"x": 89, "h": 61, "lean": 47, "bow": -2.5, "head": 30, "r": [-14, -8], "a": 206, "l": [18, -1], "fa": [22, 10], "ba": [3, 13]}, "lin"],
	[3, {"x": 107, "h": 52, "lean": 43, "bow": -2.5, "head": 28, "r": [-11, -12], "a": 191, "l": [18, -1], "fa": [22, 12], "ba": [7, 14]}, "lin"],
	[4, {"x": 125, "h": 34, "lean": 38, "bow": -2.5, "head": 25, "r": [2, -16], "a": 133, "l": [12, -8], "fa": [22, 15], "ba": [8, 16]}, "lin"],
	[4, {"x": 141, "h": 17, "lean": 31, "bow": -2.5, "head": 21, "r": [11, -12], "a": 75, "l": [10, -16], "f": [160, 0], "ba": [2, 17]}, "lin"],
	[5, {"x": 152, "h": 10, "lean": 48, "bow": -2.5, "head": 30, "r": [13, -10], "a": 53, "l": [10, -14], "f": [160, 0], "b": [144, 0]}, "lin"],
]
const RUN_END: float = 340.0
const WALK_END: float = 148.0


static func clips() -> Array[Dictionary]:
	return Red.both_sides([
		Red.seq("jump_run_01_stary", "v44's jump out of the run, in the run he got and at its speed.", RUN_JUMP,
			{"start": Moving.stride(), "back": Jumps.INTO_RUN, "end_x": RUN_END, "fire": Jumps.LICK, "trail": false, "markers": {"land": 33}}),
		Red.seq("jump_walk_01_stary", "v44's jump out of the walk, in the walk he got.", WALK_JUMP,
			{"start": Moving.step(), "home": Moving.step(), "back": 12, "end_x": WALK_END, "fire": Moving.WALK_FIRE, "trail": false, "markers": {"takeoff": 11, "land": 37}}),
	])
