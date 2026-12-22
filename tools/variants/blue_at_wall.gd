extends RefCounted
## Blue at a wall (#231): walking up to it, running into it, standing at it (a loop), picked by Dawid
## 2026-12-22, and looking round out of the hang on a ledge (eight directions, only the head). Both sides. The wall
## stands to his right, its face at wall_x (saved in the clip); the spear on his shoulder stays off it.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")
const Steps := preload("res://tools/variants/blue_steps.gd")
const Walls := preload("res://tools/variants/blue_quick_walls.gd")
const Running := preload("res://tools/variants/blue_running.gd")
const Changes := preload("res://tools/variants/blue_run_changes.gd")

const WALK_WALL: float = 38.0
const RUN_WALL: float = 96.0
const IDLE_WALL: float = 14.0
## The spear on his shoulder held steeper, so that its butt stays off the wall in front of him.
const STEEP: Dictionary = {"r": [4, -1], "a": 122}
## Where he looks, only with the head and not far, as a neck can (Dawid 2026-12-22): the neck, the gaze (-1 over his
## shoulder).
const LOOKS: Dictionary = {
	"forward": [15.0, 1.0], "up_forward": [-12.0, 1.0], "up": [-30.0, 1.0], "up_back": [-42.0, -1.0],
	"back": [-18.0, -1.0], "down_back": [-60.0, -1.0], "down": [40.0, 1.0], "down_forward": [28.0, 1.0]}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _approaches() + _run_ins() + _idles() + _hangs() + _looks():
		out.append(spec)
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -float(spec["wall_x"])
		out.append(left)
	return out


## Both feet on the ground round [param x].
static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


## Standing with the spear on his shoulder, the hips at [param x].
static func _standing(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Stance.standing(_feet(x, 11, 3)), more)


## Out of the walk, one step on, then [param phases].
static func _approach(id: String, notes: String, phases: Array) -> Dictionary:
	var step: Array = [13, Kit.mix(Stance.ON_SHOULDER, {"x": 7, "h": 30.3, "lean": 7, "bow": -2.5, "head": 11, "f": [12, 0], "b": [1, 0]}), "io"]
	return Kit.seq(id, notes, [step] + phases, {"start": Steps._walking(), "back": false, "wall_x": WALK_WALL})


static func _approaches() -> Array[Dictionary]:
	var w: float = WALK_WALL
	return [
		_approach("wall_approach_02_dlon", "Hand: the free hand goes out onto the wall and takes his weight.", [
			[8, Kit.mix(STEEP, Kit.mix(_feet(14, 6, 10), {"h": 30, "lean": 10, "L": [w - 16.0, 48]})), "in", "impact"], [6, {"x": 17, "h": 29, "lean": 14, "head": 14, "L": [w - 19.0, 48]}, "out"], [12, {"x": 16, "h": 29.4, "lean": 12, "head": 18, "L": [w - 18.0, 48]}]]),
	]


## Out of the run, one leap on, then [param phases].
static func _run_in(id: String, notes: String, phases: Array) -> Dictionary:
	return Kit.seq(id, notes, phases, {"start": Running._picked_stride(), "back": false, "wall_x": RUN_WALL})


static func _run_ins() -> Array[Dictionary]:
	var w: float = RUN_WALL
	var back_spear: Dictionary = {"grip": false, "l": [6, -10], "r": [-12, -5], "a": 150}
	return [
		_run_in("wall_run_in_02_stopa", "Sole: one foot up on the wall takes the speed, the knee gives, and it pushes him back down onto both feet.", [
			[4, Kit.mix(Changes.LEAP, Kit.mix(back_spear, {"x": 46, "lean": 34, "h": 30})), "lin"],
			[3, {"x": w - 27, "h": 34, "lean": 8, "bow": -4, "head": 4, "fa": [25, 12], "ba": [-15, 27]}, "lin", "impact"], [4, {"x": w - 16, "h": 32, "lean": 16, "bow": -5, "fa": [14, 8], "ba": [-10, 29]}, "out"],
			[4, {"x": w - 34, "h": 29, "lean": 4, "bow": -3, "fa": [18, 23], "ba": [-9, 28]}, "io"], [4, Kit.mix(_feet(w - 41, 14, 13), {"h": 21, "lean": 20, "bow": -5, "head": 14}), "out", "land"], [9, _standing(w - 40)]]),
	]


## A loop of one breath in [param base], [param sway] as in Stance.
static func _idle(id: String, notes: String, base: Dictionary, sway: Dictionary) -> Dictionary:
	var out: Dictionary = Stance._idle(id, notes, base, sway)
	out["wall_x"] = IDLE_WALL
	return out


static func _idles() -> Array[Dictionary]:
	var w: float = IDLE_WALL
	return [
		_idle("wall_idle_02_dlon", "Hand: facing the wall, one hand flat on it, the spear on his shoulder, the head hangs.",
			Kit.mix(STEEP, Kit.mix(_feet(w - 22.0, 8, 9), {"h": 29.5, "lean": 12, "bow": -3, "head": 20, "l": [18, 1]})), {"h": [0.5, 1], "lean": [1.0, 1], "head": [4.0, 1], "a": [1.2, 1]}),
	]


## Hanging still: one breath, the hand and both soles stay where they are. The looks start and end here.
static func _hangs() -> Array[Dictionary]:
	var spec: Dictionary = Stance._idle("hang_01_spokojnie", "Hanging by one hand, both soles on the wall, breathing.", Walls.HANG,
		{"h": [0.6, 1], "fa": [[0.0, 0.6], 1], "ba": [[0.0, 0.6], 1], "lean": [0.8, 1], "head": [2.0, 1], "a": [1.0, 1]})
	spec["wall_x"] = Walls.WALL
	spec["wall_top"] = Walls.TOP
	return [spec]


static func _looks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side: String in LOOKS:
		var look: Array = LOOKS[side]
		out.append(Kit.seq("hang_look_%s_01_glowa" % side, "Looks %s out of the hang with the head alone, the body stays still." % side.replace("_", " and "), [
			[5, {"head": look[0], "gaze": look[1]}, "out"], [26, {}], [6, {"head": Walls.HANG["head"], "gaze": 1.0}]],
			{"start": Walls.HANG, "back": false, "wall_x": Walls.WALL, "wall_top": Walls.TOP}))
	return out
