extends RefCounted
## Blue at a wall (#231): walking up to it, running into it, standing at it (loops), four ways each, and looking
## round out of the hang on a ledge (eight directions). Both sides. The wall stands to his right, its face at wall_x
## (saved in the clip). The spear never goes through it: it is on his shoulder, upright, or stuck in the ground.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")
const Steps := preload("res://tools/variants/blue_steps.gd")
const Walls := preload("res://tools/variants/blue_quick_walls.gd")
const Running := preload("res://tools/variants/blue_running.gd")
const Changes := preload("res://tools/variants/blue_run_changes.gd")

const WALK_WALL: float = 38.0
const RUN_WALL: float = 96.0
## The spear run into the wall needs a longer way.
const SPEAR_WALL: float = 128.0
## From here on the hips are too near the wall for a bent knee in front of them.
const NEAR: float = -1.0
const IDLE_WALL: float = 14.0
## The hips from the wall with his back on it.
const BACK: float = 9.0
## His back on the wall, turned away from it, the spear upright in front of him with its point in the ground.
const LEANING: Dictionary = {"h": 29, "yaw": 180, "lean": -13, "bow": -1, "head": 22, "r": [13, 5], "a": -89, "l": [1, -21]}
## The spear on his shoulder held steeper, so that its butt stays off the wall in front of him.
const STEEP: Dictionary = {"r": [4, -1], "a": 122}
## Where he looks: the neck, the lean, how much higher the hips come, the gaze (-1 over his shoulder).
const LOOKS: Dictionary = {
	"forward": [26.0, 20.0, 3.0, 1.0], "up_forward": [-6.0, 16.0, 5.0, 1.0], "up": [-46.0, 4.0, 4.0, 1.0], "up_back": [-58.0, -8.0, 2.0, -1.0],
	"back": [-40.0, -14.0, 0.0, -1.0], "down_back": [-86.0, -14.0, -3.0, -1.0], "down": [48.0, 2.0, -2.0, 1.0], "down_forward": [52.0, 18.0, 0.0, 1.0]}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _approaches() + _run_ins() + _idles() + _looks():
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


## His back on the wall at [param wall].
static func _leaning(wall: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(LEANING, _feet(wall - BACK, 13, -3)), more)


## Out of the walk, one step on, then [param phases].
static func _approach(id: String, notes: String, phases: Array) -> Dictionary:
	var step: Array = [13, Kit.mix(Stance.ON_SHOULDER, {"x": 7, "h": 30.3, "lean": 7, "bow": -2.5, "head": 11, "f": [12, 0], "b": [1, 0]}), "io"]
	return Kit.seq(id, notes, [step] + phases, {"start": Steps._walking(), "back": false, "wall_x": WALK_WALL})


static func _approaches() -> Array[Dictionary]:
	var w: float = WALK_WALL
	return [
		_approach("wall_approach_01_staje", "Stops: half a step from the wall he simply stands still, the spear on his shoulder.", [
			[9, _standing(8, {"lean": 5, "head": 12}), "out"], [12, _standing(7), "io"]]),
		_approach("wall_approach_02_dlon", "Hand: the free hand goes out onto the wall and takes his weight.", [
			[8, Kit.mix(STEEP, Kit.mix(_feet(14, 6, 10), {"h": 30, "lean": 10, "L": [w - 16.0, 48]})), "in", "impact"], [6, {"x": 17, "h": 29, "lean": 14, "head": 14, "L": [w - 19.0, 48]}, "out"], [12, {"x": 16, "h": 29.4, "lean": 12, "head": 18, "L": [w - 18.0, 48]}]]),
		_approach("wall_approach_03_plecy", "Back: he turns his back to the wall, the spear comes down upright into the ground, and he leans.", [
			[9, Kit.mix(_feet(20, 7, 5), {"h": 30.5, "yaw": 125, "lean": 3, "r": [10, 7], "a": 60}), "io"], [6, _leaning(w, {"x": w - BACK - 3.0, "lean": 0, "head": 10, "ring": 1.5}), "in", "land"], [6, _leaning(w), "out", "impact"], [12, {"head": 26}]]),
		_approach("wall_approach_04_podeszwa", "Sole: one foot goes up flat against the wall, he leans over the knee.", [
			[8, Kit.mix(STEEP, {"x": 11, "h": 31, "lean": 0, "b": [5, 0], "fa": [w - 12.5, 13]}), "in", "impact"], [6, {"x": 15, "h": 30, "lean": 8, "head": 8, "fa": [w - 16.5, 12], "l": [9, -17]}, "out"], [13, {"head": 14, "lean": 10}]]),
	]


## Out of the run, one leap on, then [param phases]; the wall at [param wall].
static func _run_in(id: String, notes: String, phases: Array, wall: float = RUN_WALL) -> Dictionary:
	return Kit.seq(id, notes, phases, {"start": Running._picked_stride(), "back": false, "wall_x": wall})


static func _run_ins() -> Array[Dictionary]:
	var w: float = RUN_WALL
	var back_spear: Dictionary = {"grip": false, "l": [6, -10], "r": [-12, -5], "a": 150}
	return [
		_run_in("wall_run_in_01_bark", "Shoulder: he runs straight into it, it stops him dead and throws him half a step back.", [
			[4, Kit.mix(Changes.LEAP, Kit.mix(back_spear, {"x": 50, "lean": 52, "h": 26})), "lin"],
			[3, Kit.mix(back_spear, {"x": w - 17, "h": 27, "lean": 36, "bow": -3, "head": -6, "l": [2, -8], "f": [w - 9, 0], "b": [w - 42, 0]}), "lin", "impact"],
			[2, {"x": w - 15, "h": 26, "bow": -5, "head": 4}, "out"], [6, Kit.mix(_feet(w - 28, 13, 14), {"h": 22, "lean": 24, "bow": -5, "head": 20}), "out"], [4, {}], [10, _standing(w - 27)]]),
		_run_in("wall_run_in_02_stopa", "Sole: one foot up on the wall takes the speed, the knee gives, and it pushes him back down onto both feet.", [
			[4, Kit.mix(Changes.LEAP, Kit.mix(back_spear, {"x": 46, "lean": 34, "h": 30})), "lin"],
			[3, {"x": w - 27, "h": 34, "lean": 8, "bow": -4, "head": 4, "fa": [25, 12], "ba": [-15, 27]}, "lin", "impact"], [4, {"x": w - 16, "h": 32, "lean": 16, "bow": -5, "fa": [14, 8], "ba": [-10, 29]}, "out"],
			[4, {"x": w - 34, "h": 29, "lean": 4, "bow": -3, "fa": [18, 23], "ba": [-9, 28]}, "io"], [4, Kit.mix(_feet(w - 41, 14, 13), {"h": 21, "lean": 20, "bow": -5, "head": 14}), "out", "land"], [9, _standing(w - 40)]]),
		_run_in("wall_run_in_03_poslizg", "Slide: he brakes sitting low behind the front foot, and the sole stops against the wall.", [
			[3, Kit.mix(Changes.DIG, Kit.mix(back_spear, {"x": 34, "f": [61, 0.6], "ba": [-18, 13]})), "lin"],
			[8, {"x": w - 27, "h": 15.5, "lean": 6, "bow": -5, "head": 12, "f": [w - 2, 0.6], "b": [w - 47, 0.6]}, "out", "impact"], [5, {"x": w - 24, "h": 15, "lean": 14, "head": 16}, "out"], [11, _standing(w - 31)]]),
		_run_in("wall_run_in_04_wlocznia", "Spear: the point goes into the wall ahead of him, he runs up on the shaft and it stops him; he pulls it out.", [
			[4, Kit.mix(Changes.LEAP, {"x": 44, "r": [-9, -6], "a": 2, "lean": 48}), "lin"],
			[2, {"x": SPEAR_WALL - 66, "h": 25, "lean": 30, "bow": -2, "r": [11, 0], "a": 0, "g": -11, "f": [SPEAR_WALL - 48, 0], "b": [SPEAR_WALL - 88, 0]}, "lin", "impact"],
			[5, Kit.mix(_feet(SPEAR_WALL - 49, 16, 16), {"h": 20, "lean": 20, "bow": -5, "head": 10, "r": [-3, 5], "a": 0, "ring": 2.0}), "out"], [5, {}],
			[5, Kit.mix(_feet(SPEAR_WALL - 60, 14, 12), {"h": 25, "lean": 8, "r": [-6, 2], "a": 8}), "snap"], [9, _standing(SPEAR_WALL - 60)]], SPEAR_WALL),
	]


## A loop of one breath in [param base], [param sway] as in Stance.
static func _idle(id: String, notes: String, base: Dictionary, sway: Dictionary) -> Dictionary:
	var out: Dictionary = Stance._idle(id, notes, base, sway)
	out["wall_x"] = IDLE_WALL
	return out


static func _idles() -> Array[Dictionary]:
	var w: float = IDLE_WALL
	var stuck: float = w - BACK - 24.0
	return [
		_idle("wall_idle_01_oparty", "Leaning: his back on the wall, one hand on the spear upright in the ground, the head down.",
			_leaning(w), {"h": [0.4, 1], "lean": [0.7, 1], "head": [4.0, 1], "l": [[0.6, 0.4], 1]}),
		_idle("wall_idle_02_dlon", "Hand: facing the wall, one hand flat on it, the spear on his shoulder, the head hangs.",
			Kit.mix(STEEP, Kit.mix(_feet(w - 22.0, 8, 9), {"h": 29.5, "lean": 12, "bow": -3, "head": 20, "l": [18, 1]})), {"h": [0.5, 1], "lean": [1.0, 1], "head": [4.0, 1], "a": [1.2, 1]}),
		_idle("wall_idle_03_zalozone_rece", "Arms folded: his back on the wall, one sole up on it, the spear stands stuck in the ground in front of him.",
			Kit.mix(_leaning(w), {"ba": [-6, 20], "r": [7, -8], "l": [6, -11], "rz": -5, "lz": 5, "head": 26, "W": [stuck, 48], "stuck": -91}), {"h": [0.4, 1], "lean": [0.7, 1], "head": [4.0, 1]}),
		_idle("wall_idle_04_siedzi", "Sitting: down on the ground with his back to the wall, one knee up, the spear upright against his shoulder.",
			{"x": w - 7.0, "h": 4, "yaw": 180, "lean": -5, "bow": -2.5, "head": 26, "f": [w - 7.0 + 16.0, 0], "b": [w - 7.0 + 32.0, 0], "r": [9, -3], "a": 84, "l": [13, -3]}, {"lean": [0.9, 1], "head": [4.0, 1], "r": [[0.0, 0.4], 1], "l": [[0.0, 0.5], 1]}),
	]


static func _looks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side: String in LOOKS:
		var look: Array = LOOKS[side]
		# The hand stays on the edge and the sole on the wall: leaning back, the hips come nearer
		# and the leg hangs down along it, so that the knee stays out of the wall.
		var h: float = float(Walls.HANG["h"]) + look[2]
		var lean: float = deg_to_rad(look[1])
		var high: float = Walls.TOP - h - Kit.TORSO * cos(lean)
		var x: float = maxf(Walls.HANG["x"], Walls.WALL - sqrt(Kit.ARM_REACH * Kit.ARM_REACH - high * high) - Kit.TORSO * sin(lean))
		var sole := Vector2(float(Walls.HANG["x"]) + Walls.HANG["fa"][0], float(Walls.HANG["h"]) - Walls.HANG["fa"][1])
		var there: Dictionary = {"head": look[0], "lean": look[1], "x": x, "h": h, "gaze": look[3], "L": [Walls.WALL - x, Walls.TOP], "fa": [sole.x - x, h - sole.y] if x < NEAR else [Walls.WALL - 2.0 - x, 31.5]}
		out.append(Kit.seq("hang_look_%s_01_tulow" % side, "Looks %s out of the hang: the head first, the torso after it." % side.replace("_", " and "), [
			[4, {"head": float(look[0]) * 0.8, "gaze": look[3]}, "out"], [6, there, "out"], [22, {"head": float(look[0]) * 1.05}], [8, Kit.mix(Walls.HANG, {"gaze": 1.0})]],
			{"start": Walls.HANG, "back": false, "wall_x": Walls.WALL, "wall_top": Walls.TOP}))
	return out
