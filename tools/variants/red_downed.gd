extends RefCounted
## Red going down and getting up (#43): his guard broken in the air (no. 1 of that pool is the v44 clip airBreak), thrown
## at a wall behind him, knocked out, and getting up quickly and slowly. A fall ends flat on his back in LYING and both ways
## of getting up start there. The blow comes from the right, the sword stays in his hand, the back is never hollow. The
## wall's face stands at wall_x (saved in the clip). Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Hits := preload("res://tools/variants/red_hits.gd")

const LICK: float = 0.55
## Flat but not stiff (Dawid 2026-12-26): the back on the ground, one knee fallen a little up, the arms where they dropped,
## the head away from the opponent, the sword beyond it.
const LYING: Dictionary = {"h": 3, "lean": -88, "bow": 0, "head": -56, "fa": [27, 0], "ba": [21, 0], "r": [-10, -1], "a": 180, "l": [12, 1]}
## Flat on his face: the sword arm straight out ahead of him, the other one along his side (Dawid 2026-12-26).
const PRONE: Dictionary = {"h": 3, "lean": 90, "bow": 0, "head": 34, "r": [19, -1], "a": 0, "l": [-18, -1]}
## Thrown up off the ground again a little by the fall.
const BOUNCED: Dictionary = {"h": 9, "lean": -76, "bow": -4, "head": -24, "fa": [26, 6], "ba": [25, 4], "r": [-13, 6], "l": [15, 6]}
const WALL: float = -58.0
## Hips from the wall when his back is flat on it.
const BACK: float = WALL + 6.0
## Folded over the blow, on his way to the wall.
const FLY: Dictionary = {"h": 60, "lean": 48, "bow": -6, "head": 26, "fa": [21, 8], "ba": [16, 13], "r": [15, -4], "a": 16, "l": [16, -1]}
## Flat on the wall, everything thrown open.
const FLAT: Dictionary = {"x": BACK, "h": 58, "lean": 0, "bow": -1, "head": 6, "fa": [9, 25], "ba": [1, 27], "r": [12, 13], "a": 62, "l": [13, 9]}
const DEAD: int = 30


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = Red.both_sides(_broken_in_the_air() + _knockouts() + _quick() + _slow())
	for spec: Dictionary in _bounces():
		spec["wall_x"] = WALL
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -WALL
		out.append_array([spec, left])
	return out


static func _more(start: Dictionary, x: float, effects: Array) -> Dictionary:
	return {"start": start, "home": Red.IDLE, "back": 9, "end_x": x, "effects": effects, "fire": LICK, "trail": false}


static func _feet(x: float, front: float, back: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "f": [x + front, 0], "b": [x - back, 0]}, more)


## On his back at [param x], turned over [param flip] and with the sword at the nearest turn to [param a].
static func _lie(x: float, flip: float = 0.0, a: float = 180.0, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(LYING, {"x": x, "flip": flip, "a": Red.near(180.0 + flip, a)}), more)


## On his face, the hips at [param x], the feet where the knees left them.
static func _prone(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(PRONE, {"x": x, "f": [x - 28.5, 0], "b": [x - 28, 0]}), more)


## Hits the ground on his back at [param x], bounces once and lies there for [param ticks].
static func _down(x: float, ticks: int, flip: float = 0.0, a: float = 180.0) -> Array:
	return [[1, _lie(x, flip, a), "lin", "land"], [4, _lie(x - 6, flip, a, BOUNCED), "out"], [3, _lie(x - 11, flip, a), "in"], [ticks, {}]]


## Broken out of the block in the air. Ends lying.
static func _broken_in_the_air() -> Array[Dictionary]:
	var h: float = Red.AIR["h"]
	var guard: Dictionary = Kit.mix(Red.AIR, {"lean": 30, "bow": -5, "head": 16, "r": [13, -12], "a": 88, "l": [13, -8], "fa": [15, 13], "ba": [-5, 19]})
	var broken := func(id: String, notes: String, phases: Array, effects: Array = []) -> Dictionary:
		return Red.seq(id, notes, phases, {"start": guard, "back": false, "effects": effects, "fire": LICK, "trail": false})
	return [
		broken.call("guard_break_air_02_kamien", "Stone: the arms fly open and he drops straight down onto his back, the ground cracks.", [
			[2, Kit.mix(Hits.OPEN, {"x": -7, "h": h + 2, "fa": [15, 18], "ba": [6, 23]}), "hit"], [5, {"x": -16, "h": h + 3, "lean": -40, "head": 4, "a": 150, "fa": [20, 14], "ba": [14, 20]}, "out"],
			[8, {"x": -26, "h": 14, "lean": -70, "fa": [21, -13], "ba": [16, -19], "r": [-2, 17], "l": [6, 15], "a": 130}, "in"]] + _down(-29, 20), [Red.burst(15, 0.75, 3, [-38, 3])]),
		broken.call("guard_break_air_03_koziolek", "Tumble: the blow throws him over backwards, once round and flat on his back.", [
			[2, Kit.mix(Hits.OPEN, {"x": -7, "h": h + 2, "fa": [15, 14], "ba": [8, 18]}), "hit"], [7, {"x": -28, "h": h - 4, "lean": 30, "bow": -5.5, "head": 26, "flip": -210, "fa": [13, 8], "ba": [9, 12], "r": [-2, 10], "a": 130}, "lin"],
			[6, {"x": -46, "h": 16, "lean": -50, "bow": -3, "flip": -360, "fa": [24, 4], "ba": [21, -2]}, "in"]] + _down(-50, 20, -360.0, 130.0), [Red.slash(2, 12, 6, 1.0), Red.burst(15, 0.5, 3, [-58, 3])]),
		broken.call("guard_break_air_04_miecz_ciagnie", "Dragged: the sword is knocked over his shoulder and pulls him down head first after it.", [
			[2, Kit.mix(Hits.OPEN, {"x": -7, "h": h + 2, "r": [-13, 9], "a": 156, "fa": [16, 14], "ba": [8, 19]}), "hit"], [5, {"x": -18, "h": h, "lean": -62, "head": 10, "r": [-15, 6], "a": 188, "l": [-4, 16], "fa": [20, 4], "ba": [18, 10]}, "out"],
			[8, {"x": -32, "h": 21, "lean": -108, "bow": -4, "head": 24, "r": [-15, -2], "a": 196, "l": [2, 17], "fa": [14, -20], "ba": [8, -23]}, "in"]] + _down(-36, 20), [Red.slash(2, 7, 4, 1.0), Red.burst(14, 0.55, 5, [-66, 3])]),
		broken.call("guard_break_air_05_spirala", "Spiral: the shoulder gives, he turns twice as he falls, arms and legs loose.", [
			[2, Kit.mix(Hits.OPEN, {"x": -6, "h": h + 2, "yaw": -70, "fa": [12, 20], "ba": [4, 24]}), "hit"], [6, {"x": -20, "h": h - 6, "lean": -30, "yaw": -390, "r": [-16, 4], "a": 176, "l": [14, 6], "fa": [18, 14], "ba": [6, 22]}, "lin"],
			[7, {"x": -34, "h": 13, "lean": -68, "yaw": -720, "fa": [22, -8], "ba": [17, -15], "l": [8, 14]}, "in"]] + _down(-38, 20), [Red.slash(3, 10, 3, 1.0), Red.burst(15, 0.5, 2, [-46, 3])]),
	]


static func _bounces() -> Array[Dictionary]:
	var x: float = BACK
	var into: Array = [[3, Kit.mix(FLY, {"x": x + 10, "lean": 22, "bow": -4}), "lin"], [1, FLAT, "lin", "impact"], [3, {"head": 20}, "out"]]
	var crack: Dictionary = Red.burst(4, 0.7, 3, [WALL + 2, 66])
	return [
		Red.seq("wall_bounce_01_kolano", "Knee: off the wall straight down onto one knee, held up by the sword.", into + [
			[6, {"x": x + 17, "h": 24, "lean": 20, "bow": -5, "head": 22, "fa": [13, 19], "ba": [-11, 18], "r": [12, 4], "a": -50, "l": [11, 6]}, "in"],
			[2, _feet(x + 19, 11, 20, {"h": 14, "lean": 32, "bow": -6, "head": 26, "R": [15, 34], "a": -90, "L": [13, 36]}), "out", "land"], [11, {"h": 12.5, "lean": 36}], [5, {"h": 21, "lean": 20, "r": [5, 2], "a": -188, "l": [7, -10]}, "in"]], _more(FLY, x + 20, [crack, Red.burst(14, 0.45, 2, [x + 34, 2])])),
		Red.seq("wall_bounce_02_osuniecie", "Slide down: he sticks to the wall for a moment, slides down it onto his backside, shakes it off and gets up.", into + [
			[4, {"h": 54, "head": 34, "r": [6, -16], "a": -40, "l": [7, -15]}], [8, {"x": x + 2, "h": 6, "lean": 8, "bow": -4, "head": 42, "fa": [23, 5], "ba": [15, 5], "r": [9, -10], "a": 4, "l": [8, -12]}, "in", "land"], [7, {"head": 26}], [7, {"head": 44}],
			[6, _feet(x + 12, 13, 14, {"h": 15, "lean": 44, "bow": -6, "head": 26, "r": [12, -10], "a": 34, "l": [12, -12]}), "in"]], _more(FLY, x + 13, [crack])),
		Red.seq("wall_bounce_03_odbicie", "Rebound: the wall throws him back, he goes over his own head and lands on his feet.", into + [
			[2, {"x": x + 5, "h": 56, "lean": 24, "bow": -5, "head": 24, "fa": [-4, 16], "ba": [-6, 15], "r": [6, 8], "a": 60, "l": [8, 5]}, "snap", "takeoff"], [4, {"x": x + 24, "h": 62, "lean": 40, "flip": 150, "fa": [13, 8], "ba": [9, 12]}, "lin"], [5, {"x": x + 42, "h": 32, "flip": 345, "lean": 26, "fa": [13, 19], "ba": [-4, 21]}, "lin"],
			[2, _feet(x + 46, 15, 13, {"h": 14, "lean": 42, "bow": -6, "head": 26, "flip": 360, "a": 510, "r": [-10, 0], "l": [11, -12]}), "lin", "land"], [4, {}]], _more(FLY, x + 47, [crack, Red.slash(8, 10, 6, 1.0)])),
		Red.seq("wall_bounce_04_twarz", "Face down: he peels off the wall like a poster, falls on all fours and pushes himself up.", into + [
			[3, {"x": x + 3, "lean": 12, "bow": -4, "head": 34, "r": [8, -14], "a": -30, "l": [9, -13]}, "io"], [7, {"x": x + 20, "h": 17, "lean": 74, "bow": -4, "head": 12, "fa": [-8, 14], "ba": [-18, 13], "r": [14, -12], "a": 6, "l": [16, -13]}, "in"],
			[2, _feet(x + 23, -4, 22, {"h": 13, "lean": 76, "r": [15, -14], "a": 4, "L": [29, 1]}), "out", "land"], [9, {"h": 12, "head": 22}], [6, _feet(x + 26, 10, 14, {"h": 19, "lean": 44, "bow": -6, "head": 26, "r": [12, -8], "a": 60, "l": [11, -13]}), "in"]], _more(FLY, x + 27, [crack])),
	]


static func _knockouts() -> Array[Dictionary]:
	var out := func(id: String, notes: String, phases: Array, effects: Array = []) -> Dictionary:
		var spec: Dictionary = Red.seq(id, notes, phases, {"start": Red.IDLE, "back": false, "effects": effects, "fire": LICK, "trail": false})
		spec["end_hold"] = DEAD
		return spec
	return [
		out.call("knockout_01_na_plecy", "On his back: the blow lifts him off his feet, he hits the ground flat and bounces once.", [
			[2, Kit.mix(Hits.OPEN, {"x": -9, "h": 30, "fa": [16, 19], "ba": [10, 22]}), "hit"], [3, {"x": -24, "h": 36, "lean": -44, "head": -4, "r": [-10, 13], "a": 150, "l": [2, 16], "fa": [22, 8], "ba": [19, 13]}, "out"],
			[6, {"x": -48, "h": 13, "lean": -72, "fa": [24, -4], "ba": [20, -9], "r": [-13, 9], "a": 164}, "in"]] + _down(-53, DEAD), [Red.burst(12, 0.6, 3, [-64, 3])]),
		out.call("knockout_02_kolana", "Knees first: he stands there as if nothing happened, the sword arm drops straight down, the knees give, he sways, and falls forward flat on his face, the arm with the sword stretched out ahead of him.", [
			[2, {"x": -4, "h": 25, "lean": -10, "bow": -3, "head": -18, "r": [8, -9], "a": 124, "b": [-16, 0]}, "hit"], [5, {"x": -5, "h": 24.5, "lean": -4, "head": 6, "r": [12, -10], "a": 96}, "out"], [8, {"x": -3, "h": 24, "lean": 7, "bow": -4, "head": 34, "r": [9, -17], "a": -30, "l": [2, -19]}, "in"], [3, {"h": 23.5, "lean": 9, "a": -34}, "out"],
			[5, {"x": -2, "h": 18.5, "lean": 13, "head": 38, "f": [-1, 0], "b": [-17, 0], "a": -25}, "in"], [3, {"x": -2, "h": 11.5, "lean": 11, "head": 34, "f": [-13, 0], "b": [-18, 0], "r": [11, -16], "a": -13}, "lin", "knees"], [5, {"h": 9.8, "lean": 19, "bow": -5, "head": 44, "r": [12, -15], "a": -12}, "out"],
			[10, {"x": -1, "h": 10.5, "lean": 7, "bow": -4, "head": 40, "r": [10, -17], "a": -13, "l": [1, -19]}, "io"], [8, {"x": 4, "h": 9.5, "lean": 38, "bow": -4, "head": 34, "f": [-15, 0], "b": [-18, 0], "r": [16, -11], "a": -12, "l": [-2, -19]}, "in"], [4, {"x": 11, "h": 6, "lean": 70, "bow": -2, "head": 30, "f": [-15, 0], "b": [-17, 0], "r": [18, -6], "a": -5, "l": [-11, -8]}, "lin"],
			[1, _prone(14), "lin", "land"], [3, _prone(15, {"h": 4, "lean": 85, "head": 16}), "out"], [4, _prone(15), "in"], [DEAD, {}]], [Red.burst(17, 0.35, 2, [34, 2])]),
		out.call("knockout_03_salto", "Over: hit so hard that he turns over backwards one and a half times before the ground gets him.", [
			[2, Kit.mix(Hits.OPEN, {"x": -10, "h": 32, "fa": [17, 14], "ba": [12, 18]}), "hit"], [5, {"x": -36, "h": 52, "lean": 24, "bow": -5.5, "head": 26, "flip": -200, "fa": [13, 8], "ba": [9, 12], "r": [-2, 10], "a": 130}, "lin"],
			[5, {"x": -62, "h": 16, "lean": -46, "bow": -3, "flip": -360, "fa": [24, 2], "ba": [21, -4]}, "in"]] + _down(-68, DEAD, -360.0, 130.0), [Red.slash(2, 11, 6, 1.1), Red.burst(12, 0.7, 3, [-80, 3])]),
		out.call("knockout_04_na_mieczu", "On the sword: he rams it into the ground, hangs on the handle, slides down it and lies still at last.", [
			[2, Kit.mix(Hits.OPEN, {"x": -7, "h": 26, "fa": [12, 17]}), "hit"], [5, {"x": -14, "h": 20, "lean": 18, "bow": -5, "head": 20, "f": [-2, 0], "b": [-29, 0], "R": [14, 34], "a": 270, "L": [12, 36]}, "in"], [9, {"h": 13, "lean": 34, "bow": -6, "head": 30, "b": [-34, 0]}, "io", "knees"], [8, {"h": 12, "head": 38}],
			[7, {"x": -18, "h": 7, "lean": -40, "bow": -4, "head": 20, "fa": [18, 6], "ba": [12, 6], "r": [0, 8], "a": 210, "l": [4, 4]}, "in"], [2, _lie(-24), "lin", "land"], [3, _lie(-24, 0.0, 180.0, {"head": -40, "lean": -84}), "out"], [3, _lie(-24), "in"], [DEAD, {}]], [Red.burst(7, 0.5, 2, [0, 2])]),
		out.call("knockout_05_obrot", "Spun out: the blow turns him twice on his heel, the sword drags the last turn out of him and he drops.", [
			[2, {"x": -6, "h": 26, "lean": -6, "bow": -3, "head": -12, "yaw": -80, "r": [-10, 2], "a": 166, "l": [13, 3], "fa": [8, 20]}, "hit"], [5, {"x": -20, "h": 27, "lean": 4, "yaw": -360, "r": [-17, -1], "a": 183, "l": [-8, 8], "fa": [6, 22], "ba": [-8, 21]}, "lin"], [6, {"x": -34, "h": 20, "lean": -20, "head": 10, "yaw": -640, "f": [-28, 0], "ba": [-6, 17]}, "lin"],
			[5, {"x": -44, "h": 11, "lean": -66, "head": 14, "yaw": -720, "fa": [20, 2], "ba": [17, -4], "r": [-13, 7], "a": 176}, "in"]] + _down(-48, DEAD), [Red.slash(3, 13, 3, 1.1), Red.burst(19, 0.5, 2, [-58, 3])]),
	]


## A get-up starts lying; the feet stay on the ground when they are there.
static func _up(id: String, notes: String, phases: Array, x: float, effects: Array = []) -> Dictionary:
	return Red.seq(id, notes, phases, _more(Kit.mix(Red.IDLE, LYING), x, effects))


static func _quick() -> Array[Dictionary]:
	return [
		_up("get_up_01_sprezynka", "Kip: he rocks back onto his shoulders, the free hand by his head, the legs whip up and over, the hips fly after them, and he comes down in a deep squat with the chest up last.", [
			[4, {"x": -3, "h": 6, "lean": -84, "bow": -4, "head": 20, "fa": [16, -7], "ba": [10, -5], "l": [2, 6]}, "in"], [5, {"x": -8, "h": 14, "lean": -98, "bow": -6, "head": 34, "fa": [-3, -21], "ba": [-9, -18], "L": [-24, 1]}, "out"], [2, {"x": -8, "h": 13.5, "fa": [-1, -20], "ba": [-6, -18]}, "io"],
			[3, {"x": -1, "h": 17, "lean": -74, "bow": -3, "head": 26, "fa": [17, -20], "ba": [13, -21], "L": [-19, 2]}, "in", "takeoff"], [3, {"x": 8, "h": 25, "lean": -48, "bow": -2, "head": 26, "fa": [26, 4], "ba": [23, 9], "l": [-9, 0], "r": [-14, 2], "a": 176}, "lin"], [3, {"x": 14, "h": 24, "lean": -16, "bow": -3, "head": 26, "fa": [12, 21], "ba": [6, 22], "l": [6, 6], "r": [-13, 7], "a": 164}, "lin"],
			[2, _feet(17, 9, 5, {"h": 16, "lean": 14, "bow": -5, "l": [13, 0], "r": [-10, 6], "a": 156}), "lin", "land"], [4, _feet(18, 8, 6, {"h": 13, "lean": 36, "bow": -6, "head": 28, "l": [13, -8], "r": [-6, 2], "a": 150}), "out"], [6, {"h": 20, "lean": 22, "l": [9, -14], "r": [2, -4], "a": 134}, "io"]], 18),
		_up("get_up_02_wybuch", "Blast: he slams the sword into the ground beside his head and the blast stands him up.", [
			[4, {"h": 5, "lean": -66, "bow": -4, "head": 26, "r": [-4, 17], "a": 100, "l": [10, 8], "fa": [22, 0], "ba": [16, 0]}, "out"], [2, {"h": 4, "r": [-14, 2], "a": 196}, "hit"], [4, {"x": 8, "h": 36, "lean": 10, "bow": -5, "head": 24, "r": [-13, -4], "a": 200, "l": [12, 2], "fa": [15, 13], "ba": [2, 19]}, "snap", "takeoff"], [4, _feet(16, 14, 13, {"h": 14, "lean": 42, "bow": -6, "head": 26, "a": 186, "l": [11, -12]}), "in", "land"], [2, {}]], 15, [Red.burst(6, 1.0, 5, [-42, 6])]),
		_up("get_up_03_przewrot", "Roll back: the legs over his head, over the shoulder, and he comes up low with the sword back.", [
			[3, {"x": -8, "h": 11, "lean": -40, "bow": -6, "head": 30, "flip": -40, "fa": [13, 8], "ba": [9, 11], "r": [2, 8], "a": 128, "l": [4, 6]}, "out"], [3, {"x": -24, "h": 24, "lean": 10, "flip": -190, "a": -28}, "lin"], [3, {"x": -40, "h": 19, "lean": 34, "flip": -300, "a": -134}, "lin"], [3, _feet(-46, 14, 16, {"h": 14, "lean": 42, "flip": -360, "a": -184, "r": [-13, -3], "l": [11, -12]}), "out", "land"], [2, {}]], -46),
		_up("get_up_04_kopniak", "Windmill: on his shoulders he swings both legs round low, the fire goes with them, and he is up out of the turn.", [
			[4, {"x": -4, "h": 11, "lean": -62, "bow": -6, "head": 30, "yaw": -60, "fa": [16, -14], "ba": [8, -16], "L": [-14, 1]}, "out"], [6, {"x": 0, "h": 13, "lean": -40, "yaw": -300, "fa": [25, 4], "ba": [-22, 6], "r": [-14, 2], "a": 176}, "lin"], [4, {"x": 4, "h": 18, "lean": 24, "bow": -5, "yaw": -540, "f": [12, 0], "ba": [-10, 14], "r": [-17, -3], "a": 184, "l": Red.FREE_HAND}, "lin"], [4, _feet(6, 13, 13, {"h": 17, "lean": 32, "yaw": -720}), "out", "land"], [2, {}]], 6, [Red.slash(5, 12, 3, 1.15)]),
		_up("get_up_05_smuga", "Streak: a flash along the ground, and he stands low a step back.", [
			[4, {"h": 6, "lean": -54, "bow": -5, "head": 30, "fa": [17, 6], "ba": [10, 6], "r": [-12, 4], "l": [8, 0]}, "out"], [3, _feet(-44, 18, 18, {"h": 15, "lean": 44, "bow": -5, "head": 24, "r": [-14, -3], "a": 184, "l": [11, -11]}), "snap", "land"], [4, _feet(-50, 16, 17, {"h": 15}), "out"]], -50, [Red.burst(4, 0.7, 4, [0, 8]), {"k": "blaze_lance", "f": 5, "len": 6, "angle": 180, "size": 1.0, "spot": [-4, 14]}]),
	]


static func _slow() -> Array[Dictionary]:
	return [
		_up("get_up_slow_01_miecz", "Sword: he sits up, stands the point in the ground and climbs up the handle, hand over hand.", [
			[10, {"x": 2, "h": 6, "lean": -14, "bow": -5, "head": 30, "f": [22, 0], "b": [14, 0], "r": [8, 4], "a": 120, "l": [8, -10]}], [8, {"x": 6, "h": 10, "lean": 30, "bow": -6, "head": 26, "f": [16, 0], "b": [-8, 0], "R": [13, 33], "a": 270, "L": [11, 28]}, "io"],
			[9, {"h": 12, "head": 34}], [10, {"x": 9, "h": 21, "lean": 30, "b": [-4, 0], "R": [13, 35], "L": [12, 38]}, "io"], [5, {"h": 21.5}], [7, {"x": 10, "h": 24, "lean": 14, "bow": -4, "r": [5, -2], "a": 182, "l": [6, -13]}, "in"]], 10),
		_up("get_up_slow_02_reka", "Hand: over the side onto one hand and one knee, the head hanging, he pushes the ground away, the sword drags after him.", [
			[10, {"x": 2, "h": 7, "lean": -30, "bow": -5, "head": 28, "f": [23, 0], "b": [15, 0], "r": [-12, -4], "a": 184, "L": [-15, 1]}], [10, {"x": 7, "h": 13, "lean": 58, "bow": -6, "head": 24, "f": [15, 0], "b": [-13, 0], "r": [-12, -8], "a": 192, "L": [20, 1]}, "io"],
			[9, {"h": 12, "head": 32, "L": [20, 1]}], [10, {"x": 9, "h": 21, "lean": 42, "bow": -5, "head": 28, "b": [-4, 0], "r": [-11, -10], "a": 200, "l": [6, -18]}], [6, {"h": 24, "lean": 20, "r": [-6, 2], "a": 160}, "in"]], 9),
		_up("get_up_slow_03_siad", "Seat: he sits up, elbows on the knees, sits there and shakes his head, then heaves himself up.", [
			[10, {"x": 2, "h": 5, "lean": 14, "bow": -6, "head": 40, "f": [19, 0], "b": [14, 0], "r": [-10, -8], "a": 182, "l": [14, -8]}], [7, {"head": 24}], [7, {"head": 44}], [6, {"head": 30}], [9, {"x": 10, "h": 13, "lean": 52, "head": 24, "f": [18, 0], "b": [-3, 0], "r": [-13, -5], "a": 190, "l": [13, -14]}, "in"], [7, {"x": 11, "h": 21, "lean": 26, "r": [-6, 3], "a": 154, "l": [8, -15]}]], 11),
		_up("get_up_slow_04_ogien", "Embers: he lies there, the fire comes up round him, and he stands up out of it slowly, head down.", [
			[8, {"head": 10}], [10, {"x": 1, "h": 7, "lean": -10, "bow": -6, "head": 44, "f": [20, 0], "b": [10, 0], "r": [-9, -8], "a": 186, "l": [6, -12]}], [9, {"x": 5, "h": 13, "lean": 40, "head": 34, "f": [13, 0], "b": [-13, 0], "r": [-12, -6], "a": 194, "l": [8, -17]}], [12, {"x": 6, "h": 24, "lean": 18, "bow": -5, "head": 42, "r": [-8, -12], "a": 212, "l": [4, -19]}], [7, {"head": 44}]], 6,
			[Red.flames(3, -20, 0.55, 2), Red.flames(9, 2, 0.6, 4), Red.pillar(26, 2, 0.75, 3)]),
	]
