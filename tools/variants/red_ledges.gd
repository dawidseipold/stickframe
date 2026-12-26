extends RefCounted
## Red out of the hang on a ledge (#43): up onto it, off it away from the wall, and attacking over it. All start in the
## hang Dawid picked, v44's wallHang: by the left hand, both soles on the wall, the sword straight down in the right. No. 1
## of the climbs is v44's wallClimb, nos. 1-3 of the jumps off are J03, J07 and J10 (ledgeAway2, 6, 9); v44 had no attack
## out of the hang, so those start at 1. The markers takeoff, apex and land are where the game cuts. After the half turn
## away from the wall feet are given from the hips. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Jumps := preload("res://tools/variants/red_jumps.gd")

const WALL: float = 20.0
const TOP: float = 86.0
const HANG: Dictionary = {"x": 0, "h": 58, "lean": 18, "bow": -2.5, "head": -4, "L": [18.6, 85.5], "r": [-5, -18], "a": 270, "fa": [17, 6], "ba": [17, 20],
	"g": -5.0, "yaw": 0.0, "flip": 0.0, "roll": 0.0, "tilt": 0.0}
## Pulled up small under the edge, both soles high on the wall.
const UNDER: Dictionary = {"x": -2, "h": 62, "lean": 22, "bow": -5.5, "head": 6, "L": [20.6, 85.5], "r": [-11, -14], "a": 256, "fa": [20, 2], "ba": [20, 14]}
## Clear of the edge, still on this side of the wall.
const OVER: Dictionary = {"x": 2, "h": 112, "lean": 24, "bow": -3, "head": 14, "r": [-10, -8], "a": 212, "l": [12, -4], "fa": [6, 24], "ba": [-10, 22]}
const LOW: Dictionary = {"h": 100, "lean": 38, "bow": -5.5, "head": 26, "r": [-10, -1], "a": 160, "l": [9, -13]}
## Where he stands on top after a climb, and where he lands after a jump off.
const STAND: float = 40.0
const AWAY: float = -124.0


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _climbs() + _jumps_off() + _attacks():
		spec["wall_x"] = WALL
		spec["wall_top"] = TOP
		out.append(spec)
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -WALL
		out.append(left)
	return out


## Both feet on the edge with the hips at [param x].
static func _on_top(x: float, front: float, back: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "f": [x + front, TOP], "b": [x - back, TOP]}, more)


## [param phases] out of the hang, and up into the stance on top at [param x].
static func _up(id: String, notes: String, phases: Array, effects: Array, x: float = STAND, back: int = 8) -> Dictionary:
	var home: Dictionary = Kit.mix(Red.IDLE, {"h": Red.IDLE["h"] + TOP, "f": [8, TOP], "b": [-7, TOP]})
	return Red.seq(id, notes, phases, {"start": HANG, "home": home, "back": back, "end_x": x, "effects": effects, "fire": Jumps.LICK, "trail": false})


## Pulled together, [param phases], down on both feet on top with the turns made by then, and up into the stance.
static func _climb(id: String, notes: String, phases: Array, effects: Array = [], fall: int = 3, low: Dictionary = {}) -> Dictionary:
	var land: Dictionary = Kit.mix(Kit.mix(LOW, _on_top(STAND, 13, 10)), low)
	land["yaw"] = Red.last(phases, "yaw", 0.0)
	land["flip"] = Red.last(phases, "flip", 0.0)
	land["a"] = Red.near(land["a"] + land["flip"], Red.last(phases, "a", UNDER["a"]))
	return _up(id, notes, [[4, UNDER, "out"]] + phases + [[fall, land, "in", "land"], [3, {}]], effects)


static func _climbs() -> Array[Dictionary]:
	return [
		_climb("ledge_climb_02_kolano", "Knee: one pull, the knee over the edge and up, nothing more than it takes.", [
			[4, {"x": 6, "h": 92, "lean": 44, "bow": -4, "head": 0, "L": [16, TOP], "r": [-12, -10], "a": 226, "fa": [12, 20], "ba": [2, 28]}, "io"],
			[4, {"x": 24, "h": 100, "lean": 50, "bow": -5.5, "L": [10, TOP], "a": 190, "f": [34, TOP], "ba": [-14, 20]}, "io"]], [], 4),
		_climb("ledge_climb_03_salto", "Somersault: he throws himself up past the edge and comes down on it out of a turn over his head.", [
			[3, Kit.mix(OVER, {"h": 106, "r": [-4, 10], "a": 150}), "snap", "takeoff"], [3, Kit.mix(Jumps.BALL, {"x": 14, "h": 132, "flip": 130}), "lin"],
			[4, {"x": 32, "h": 126, "flip": 320}, "lin", "apex"]], [Red.slash(6, 9, 6, 1.0)]),
		_climb("ledge_climb_04_wybicie", "Kick: both soles go off the wall with a blast and he shoots straight up over it.", [
			[2, {"x": -4, "h": 90, "lean": 6, "bow": -1, "head": 14, "l": [4, 18], "r": [-8, -16], "a": 256, "fa": [6, 27], "ba": [2, 28]}, "snap", "takeoff"],
			[4, {"x": 12, "h": 128, "lean": 10, "bow": -3, "l": [13, 2], "a": 230, "fa": [10, 20], "ba": [-4, 25]}, "out", "apex"], [3, {"x": 30, "h": 124, "lean": 22, "a": 190}, "lin"]], [Red.burst(5, 0.9, 5, [WALL - 3, 54])]),
		_climb("ledge_climb_05_ostrze", "Blade: the sword swings over the edge and bites, and he pulls himself up on the handle.", [
			[4, {"x": -4, "h": 60, "lean": 0, "bow": -2, "r": [4, 18], "a": 100, "fa": [21, 6], "ba": [20, 18]}, "io"],
			[2, {"x": -2, "h": 66, "lean": 16, "R": [18, TOP + 4], "a": -2, "l": [10, 12]}, "hit"],
			[5, {"x": 8, "h": 106, "lean": 40, "bow": -4, "R": [14, TOP + 5], "a": -4, "L": [11, TOP + 7], "fa": [2, 26], "ba": [-12, 22]}, "io", "takeoff"],
			[4, {"x": 30, "h": 108, "lean": 34, "bow": -5, "r": [8, -6], "a": 20, "l": [6, -6], "fa": [12, 14], "ba": [-6, 20]}, "io"]], [Red.slash(8, 4, 4, 1.0), Red.burst(10, 0.7, 3, [40, TOP + 3])], 3, {"r": [2, 2], "a": 70, "l": [8, -10]}),
		_climb("ledge_climb_06_turla", "Roll: over the edge on the shoulder, flat, and up out of the roll.", [
			[3, Kit.mix(OVER, {"x": 4, "h": 104, "lean": 62, "r": [-12, 0], "a": 190}), "snap", "takeoff"],
			[3, Kit.mix(Jumps.BALL, {"x": 18, "h": 112, "flip": 120, "a": 300}), "lin"], [5, {"x": 36, "h": 102, "flip": 330, "a": 490}, "lin"]], [], 2),
		_climb("ledge_climb_07_obrot", "Turn: up, once round over the edge with the sword flat about him.", [
			[3, Kit.mix(OVER, {"yaw": 40, "r": [-16, -3], "a": 188, "l": Red.FREE_HAND}), "snap", "takeoff"],
			[5, {"x": 22, "h": 124, "lean": 12, "yaw": 250, "r": [-18, 0], "a": 182, "fa": [8, 22], "ba": [-8, 23]}, "out", "apex"], [2, {"x": 32, "h": 118, "yaw": 360}, "lin"]], [Red.slash(6, 8, 3, 1.1)]),
		_climb("ledge_climb_08_rakieta", "Rocket: the sword points down, a lance of fire out of it lifts him over the edge.", [
			[2, {"x": -6, "h": 72, "lean": 16, "bow": -4, "l": [6, 16], "r": [-4, -14], "a": 270, "fa": [10, 20], "ba": [4, 24]}, "snap", "takeoff"],
			[5, {"x": 4, "h": 130, "lean": 8, "bow": -2, "head": 20, "l": [13, 4], "r": [-6, -14], "fa": [6, 24], "ba": [-6, 26]}, "out", "apex"], [4, {"x": 30, "h": 124, "lean": 20, "a": 230}, "lin"]], [{"k": "blaze_lance", "f": 5, "len": 7, "angle": -90, "size": 1.0, "spot": [-10, 46]}]),
		_climb("ledge_climb_09_nogi", "Boots first: the legs swing up past his face and over the edge, the rest follows them.", [
			[4, {"x": -4, "h": 78, "lean": -6, "bow": -2, "flip": -100, "l": [10, 14], "r": [6, 14], "a": 110, "fa": [18, 18], "ba": [12, 23]}, "in", "takeoff"],
			[4, Kit.mix(Jumps.BALL, {"x": 10, "h": 116, "flip": -210, "a": 110}), "lin", "apex"], [4, {"x": 32, "h": 116, "flip": -340}, "lin"]], [Red.slash(6, 8, 7, 1.0)]),
		_climb("ledge_climb_10_smuga", "Streak: pulled together under the edge, and he stands on it; a line of fire hangs up the wall.", [
			[2, Kit.mix(OVER, {"x": -2, "h": 120, "lean": 6, "bow": -1, "r": [4, 16], "a": 96, "fa": [3, 28], "ba": [-4, 27]}), "in", "takeoff"],
			[2, {"x": 24, "h": 118, "lean": 26, "bow": -5, "fa": [12, 14], "ba": [-6, 20], "a": 130, "r": [-4, 10]}, "out"]], [Red.burst(4, 0.6, 4, [4, 58]), {"k": "blaze_lance", "f": 4, "len": 6, "angle": 90, "size": 1.0, "spot": [2, 62]}], 2),
	]


## Folded up at the wall, [param phases], down on both feet at [param x] and into the stance, turned as he is by then.
static func _off(id: String, notes: String, phases: Array, effects: Array = [], x: float = AWAY, fall: int = 5) -> Dictionary:
	var turned: Dictionary = {"yaw": Red.last(phases, "yaw", 0.0), "flip": Red.last(phases, "flip", 0.0)}
	var a: float = Red.near(Jumps.REACH["a"] + turned["flip"], Red.last(phases, "a", UNDER["a"]))
	turned["a"] = a
	var ahead: float = -1.0 if roundi(float(turned["yaw"]) / 180.0) % 2 != 0 else 1.0
	var home: Dictionary = Kit.mix(Red.IDLE, {"yaw": 180.0 if ahead < 0.0 else 0.0, "fa": [8, 27], "ba": [-7, 27]})
	var falling: Dictionary = Kit.mix(Kit.mix(Jumps.REACH, turned), {"x": x - 6.0 * ahead, "h": 32})
	var touch: Dictionary = Kit.mix(turned, {"x": x - 2.0 * ahead, "h": 25, "lean": 20, "fa": [11, 25], "ba": [-7, 25]})
	var sink: Dictionary = Kit.mix(Kit.mix(Jumps.SINK, turned), {"x": x, "fa": [12, 14], "ba": [-12, 14]})
	return Red.seq(id, notes, [[4, Kit.mix(UNDER, {"x": 0, "lean": 24, "L": [18.6, 85.5], "fa": [18, 2], "ba": [18, 13]}), "out"]] + phases + [[fall, falling, "in"], [1, touch, "lin", "land"], [3, sink, "out"], [3, {}]],
		{"start": HANG, "home": home, "back": 9, "end_x": x, "effects": effects, "fire": Jumps.LICK, "trail": false})


static func _jumps_off() -> Array[Dictionary]:
	var push: Dictionary = {"x": -12, "h": 70, "lean": -20, "bow": -1, "head": 24, "l": [-6, 14], "r": [-12, -8], "a": 210, "fa": [26, 10], "ba": [24, 15]}
	return [
		_off("ledge_jump_04_wybicie", "Kick: both legs straight off the wall, he turns in the air and lands facing away.", [
			[2, push, "snap", "takeoff"], [5, {"x": -58, "h": 100, "yaw": 150, "lean": 24, "bow": -3, "r": [-15, 0], "a": 180, "l": [10, 0], "fa": [10, 20], "ba": [-14, 21]}, "out", "apex"],
			[4, {"x": -88, "h": 92, "yaw": 180, "bow": -4}, "lin"]], [Red.burst(5, 0.7, 5, [WALL - 3, 56])]),
		_off("ledge_jump_05_salto", "Backwards: off the wall and over his head, he lands facing the wall.", [
			[2, push, "snap", "takeoff"], [4, Kit.mix(Jumps.BALL, {"x": -46, "h": 102, "flip": -130, "r": [4, 10], "a": 130}), "out"],
			[5, {"x": -84, "h": 96, "flip": -330}, "lin", "apex"], [1, {"x": -90, "h": 88, "flip": -360}, "lin"]], [Red.slash(6, 10, 7, 1.05)]),
		_off("ledge_jump_06_sruba", "Screw: straight as a post off the wall, one and a half turns, the sword round with him.", [
			[2, push, "snap", "takeoff"], [5, {"x": -56, "h": 102, "yaw": 270, "lean": 8, "bow": -1, "r": [-18, 0], "a": 182, "l": [-12, 2], "fa": [3, 27], "ba": [-3, 27]}, "out", "apex"],
			[4, {"x": -90, "h": 92, "yaw": 540, "lean": 16, "bow": -3, "fa": [11, 18], "ba": [-8, 22]}, "lin"]], [Red.slash(6, 9, 3, 1.1)]),
		_off("ledge_jump_07_zamach", "Swing: the sword hits the wall under him and throws him off it.", [
			[3, {"x": -4, "h": 60, "lean": 0, "bow": -1, "head": 10, "l": [13, 10], "r": [-12, 10], "a": 150, "fa": [21, 6], "ba": [14, 22]}, "out"],
			[2, {"x": -12, "h": 64, "lean": 14, "bow": -4, "r": [14, -6], "a": -20, "l": [-10, 6], "fa": [10, 18], "ba": [2, 24]}, "hit", "takeoff"],
			[5, {"x": -60, "h": 102, "yaw": 150, "lean": 20, "bow": -4, "r": [6, 12], "a": 110, "fa": [13, 12], "ba": [2, 18]}, "out", "apex"], [4, {"x": -90, "h": 92, "yaw": 180, "a": 130}, "lin"]], [Red.slash(7, 4, 4, 1.1), Red.burst(9, 1.0, 5, [WALL - 2, 62])]),
		_off("ledge_jump_08_nurek", "Dive: out long and flat, over the shoulder on the ground and up.", [
			[2, push, "snap", "takeoff"], [4, {"x": -52, "h": 84, "yaw": 180, "lean": 80, "bow": -2, "head": 4, "r": [-16, 4], "a": 176, "l": [16, 5], "fa": [-18, 16], "ba": [-24, 8]}, "out", "apex"],
			[5, {"x": -96, "h": 50, "lean": 108, "bow": -4}, "in"], [3, Kit.mix(Jumps.BALL, {"x": -122, "h": 25, "yaw": 180, "flip": 100, "a": 270}), "lin"],
			[4, {"x": -144, "h": 15, "flip": 320, "a": 480}, "lin"]], [], -154, 2),
		_off("ledge_jump_09_luz", "Easy: he just lets go, turns his back on the wall and drops down along it.", [
			[4, {"x": -10, "h": 60, "yaw": 90, "lean": 4, "bow": -1, "head": 20, "l": [-8, 4], "r": [-10, -12], "a": 220, "fa": [5, 26], "ba": [-6, 25]}, "in", "takeoff"], [3, {"x": -16, "h": 48, "yaw": 180, "lean": 12, "r": [-13, -2], "a": 180}, "lin"]], [], -22, 2),
		_off("ledge_jump_10_smuga", "Streak: one kick and he is gone from the wall; a line of fire hangs across.", [
			[2, push, "snap", "takeoff"], [3, {"x": -92, "h": 92, "yaw": 180, "lean": 50, "bow": -2, "r": [-17, 0], "a": 182, "l": [-14, 2], "fa": [16, 14], "ba": [-22, 13]}, "out", "apex"], [3, {"x": -118, "h": 86, "lean": 30, "bow": -5}, "lin"]],
			[Red.burst(5, 0.8, 4, [WALL - 5, 58]), {"k": "blaze_lance", "f": 6, "len": 6, "angle": 166, "size": 1.3, "spot": [-10, 72]}], -146),
	]


static func _attacks() -> Array[Dictionary]:
	var under: Array = [4, UNDER, "out"]
	var high: Dictionary = {"x": 6, "h": 122, "lean": -8, "bow": 0, "head": 24, "r": [-2, 17], "a": 130, "l": [-2, 16], "fa": [12, 16], "ba": [-8, 21]}
	return [
		_up("ledge_attack_01_z_dolu", "From below: still hanging, the sword comes up over the edge into his legs, and he goes up after it.", [
			[3, {"x": -5, "h": 59, "lean": 4, "bow": -3, "r": [-14, -8], "a": 215, "fa": [21, 5], "ba": [21, 18]}, "out"],
			[3, {"x": 2, "h": 66, "lean": 24, "bow": -2, "L": [16, 86], "r": [10, 16], "a": 370, "fa": [16, 14], "ba": [10, 26]}, "hit"],
			[5, {"x": 10, "h": 108, "lean": 34, "bow": -4, "l": [10, -10], "r": [4, 16], "a": 440, "fa": [12, 16], "ba": [-8, 22]}, "io", "takeoff"],
			[3, Kit.mix(LOW, _on_top(36, 13, 10, {"a": 510, "r": [-6, 4]})), "in", "land"], [2, {}]], [Red.slash(5, 5, 4, 1.2)], 36),
		_up("ledge_attack_02_mlot", "Hammer: up over the edge with the sword high, and it comes down on top with him.", [
			under, [3, high, "out", "takeoff"], [3, {"x": 24, "h": 126}, "lin"],
			[3, Kit.mix(LOW, _on_top(40, 14, 14, {"lean": 46, "r": [17, -5], "a": -28, "l": [14, -4]})), "hit", "land"], [6, {"ring": 2.0}]], [Red.slash(9, 5, 4, 1.25), Red.burst(13, 1.0, 5, [84, TOP + 5])], 40, 11),
		_up("ledge_attack_03_kop", "Kick: he swings himself over the edge on the arm, both boots first, flat along the top.", [
			under, [3, {"x": 4, "h": 100, "lean": -40, "bow": -2, "head": 34, "L": [14, TOP], "r": [-14, -2], "a": 176, "fa": [16, 4], "ba": [12, 10]}, "in", "takeoff"],
			[2, {"x": 30, "h": 104, "lean": -62, "bow": -1, "head": 46, "l": [-10, -14], "fa": [28, 2], "ba": [27, 7]}, "hit"], [3, {"x": 38, "h": 101, "ring": 1.0}, "out"],
			[4, Kit.mix(LOW, _on_top(44, 13, 10)), "io", "land"], [2, {}]], [Red.burst(9, 0.9, 5, [60, 104])], 44),
		_up("ledge_attack_04_obrot", "Turn: over the edge and round, the sword cuts a full ring at the height of the chest.", [
			under, [3, Kit.mix(OVER, {"yaw": 40, "h": 116, "r": [-17, -2], "a": 186, "l": Red.FREE_HAND}), "snap", "takeoff"],
			[3, {"x": 24, "h": 118, "lean": 14, "yaw": 200, "r": [-19, 0], "a": 181, "fa": [9, 21], "ba": [-10, 22]}, "hit"], [3, {"x": 38, "h": 108, "yaw": 340, "fa": [10, 20], "ba": [-8, 21]}, "lin"],
			[2, Kit.mix(LOW, _on_top(42, 13, 10, {"yaw": 360, "a": 176, "r": [-14, 0]})), "in", "land"], [3, {}]], [Red.slash(6, 7, 3, 1.3)], 42),
		_up("ledge_attack_05_salto", "Somersault: over the edge and over his head, the sword comes down out of the whole turn.", [
			under, [3, Kit.mix(OVER, {"h": 112, "r": [3, 12], "a": 130, "l": [3, 11]}), "snap", "takeoff"], [4, Kit.mix(Jumps.BALL, {"x": 20, "h": 130, "flip": 190}), "lin", "apex"],
			[3, Kit.mix(LOW, _on_top(42, 14, 14, {"flip": 360, "lean": 46, "r": [17, -4], "a": 332, "l": [14, -3]})), "hit", "land"], [5, {"ring": 2.0}]], [Red.slash(6, 9, 6, 1.2), Red.burst(14, 0.9, 5, [86, TOP + 5])], 42, 11),
		_up("ledge_attack_06_lanca", "Lance: up over the edge and flat after the point, a lance of fire runs on ahead of it.", [
			under, [3, Kit.mix(OVER, {"x": 4, "h": 110, "lean": 12, "bow": -5, "r": [-13, -3], "a": 364, "grip": true}), "io", "takeoff"],
			[2, _on_top(44, 18, 22, {"h": 103, "lean": 46, "bow": -2, "head": 10, "r": [19, 0], "a": 360}), "hit", "land"], [5, {"x": 47, "ring": 1.5}, "out"]], [{"k": "blaze_lance", "f": 9, "len": 6, "angle": 0, "size": 1.1}], 44, 11),
		_up("ledge_attack_07_fala", "Wave: he slams the sword on the edge from the hang, the flames run along the top, and he follows them up.", [
			[4, {"x": -4, "h": 60, "lean": 0, "bow": -2, "r": [4, 18], "a": 104, "fa": [21, 6], "ba": [20, 18]}, "io"],
			[2, {"x": -2, "h": 64, "lean": 18, "R": [18, TOP + 4], "a": -3}, "hit"], [4, {"ring": 1.5}],
			[5, {"x": 12, "h": 112, "lean": 36, "bow": -4, "r": [10, -8], "a": 10, "l": [8, -8], "fa": [8, 20], "ba": [-10, 22]}, "io", "takeoff"], [3, Kit.mix(LOW, _on_top(38, 13, 10, {"a": 60, "r": [2, 2]})), "in", "land"], [2, {}]],
			[Red.slash(4, 4, 4, 1.1), {"k": "blaze_ground", "f": 7, "len": 12, "angle": 0, "size": 1.1, "seed": 2, "spot": [44, TOP]}], 38, 10),
		_up("ledge_attack_08_smuga", "Streak: gone from the edge, and he is past the opponent with the cut behind him.", [
			under, [2, Kit.mix(OVER, {"x": 4, "h": 112, "lean": 40, "r": [-16, 0], "a": 180}), "in", "takeoff"],
			[3, _on_top(92, 18, 20, {"h": 101, "lean": 48, "bow": -4, "head": 14, "r": [17, 2], "a": -4, "l": [-13, 2]}), "hit", "land"], [5, {"x": 96, "ring": 1.5}, "out"]], [Red.slash(6, 5, 4, 1.25), {"k": "blaze_lance", "f": 6, "len": 6, "angle": 0, "size": 1.3, "spot": [30, 104]}], 94, 11),
	]
