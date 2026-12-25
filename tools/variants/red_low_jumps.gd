extends RefCounted
## Red's jump to the side out of the stance and his jump out of the walk (#43): lower and longer than the jump up, both
## into the pose they came from. No. 1 of both pools is the v44 clip (sideJump, walkJump), the new ones start at 2. The
## jump out of the walk joins the walk Dawid picked: the sword lies on the neck and the free arm hangs down. The markers
## takeoff, apex and land are where the game cuts the clips into states. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Moving := preload("res://tools/variants/red_moving.gd")
const Jumps := preload("res://tools/variants/red_jumps.gd")

const DOWN: int = 4
const PUSHING: int = 2
const FALL: int = 5
const TOP: float = 60.0
## Thrown forward off the straight back leg.
const OFF: Dictionary = {"x": 16, "h": 23, "lean": 44, "bow": -2, "head": 14, "r": [-16, -4], "a": 188, "l": [12, -4], "fa": [16, 11], "b": [-3, 0.6]}
## The sword on the neck in one hand, the other arm hanging, as in the picked walk.
const ON_NECK: Dictionary = {"r": [8, 4], "a": 172, "l": [-4, -18]}
const STROLL: float = 104.0


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_side() + _out_of_the_walk())


## Coil, off, [param air], and down at [param x] on both legs, back up into the stance. [param landing]: how he holds the
## sword while he lands, if not up behind him.
static func _over(id: String, notes: String, off: Dictionary, air: Array, x: float, effects: Array = [], landing: Dictionary = {}) -> Dictionary:
	var push: Dictionary = Kit.mix(OFF, off)
	var round: Dictionary = {"yaw": Red.last(air, "yaw", 0.0), "flip": Red.last(air, "flip", 0.0)}
	round["a"] = Red.near(Jumps.REACH["a"] + round["flip"], Red.last(air, "a", push["a"]))
	round.merge(landing, true)
	var falling: Dictionary = Kit.mix(Kit.mix(Jumps.REACH, round), {"x": x - 8, "h": 30, "lean": 12, "fa": [14, 22], "ba": [-2, 25]})
	var touch: Dictionary = Kit.mix(round, {"x": x - 2, "h": 24, "lean": 18, "f": [x + 13, 0], "b": [x - 9, 0]})
	var sink: Dictionary = Kit.mix(Kit.mix(Jumps.SINK, round), {"x": x, "f": [x + 13, 0], "b": [x - 9, 0]})
	return Red.seq(id, notes, [[DOWN, Kit.mix(Jumps.COIL, {"x": -2, "lean": 54}), "out"], [PUSHING, push, "snap", "takeoff"]] + air
		+ [[FALL, falling, "down"], [1, touch, "lin", "land"], [3, sink, "out"], [2, {}]],
		{"start": Red.IDLE, "home": Red.IDLE, "back": 8, "end_x": x, "effects": effects, "fire": Jumps.LICK, "trail": false})


static func _side() -> Array[Dictionary]:
	return [
		_over("jump_side_02_sus", "Leap: long and flat, the legs thrown open, both arms behind him.", {}, [
			[5, {"x": 62, "h": TOP, "lean": 50, "bow": -3, "head": 18, "r": [-18, 1], "a": 178, "l": [-17, 4], "fa": [25, 8], "ba": [-26, 8]}, "out", "apex"],
			[4, {"x": 104, "h": TOP - 2, "lean": 40, "bow": -4, "fa": [21, 11], "ba": [-14, 13]}, "lin"]], 146),
		_over("jump_side_03_salto", "Somersault: low over his own head, the sword round with him.", {"r": [-8, 6], "a": 160, "l": [-6, 4]}, [
			[3, Kit.mix(Jumps.BALL, {"x": 48, "h": 54, "flip": 90}), "lin"], [4, {"x": 84, "h": TOP + 3, "flip": 250}, "lin", "apex"],
			[3, {"x": 110, "h": 52, "flip": 360}, "lin"]], 146, [Red.slash(DOWN + 2, 9, 6, 1.0)]),
		_over("jump_side_04_obrot", "Turn: flat round himself in the air, the sword cuts a ring.", {}, [
			[4, {"x": 52, "h": 56, "lean": 26, "bow": -2, "yaw": 140, "r": [-19, 0], "a": 183, "l": Red.FREE_HAND, "fa": [10, 20], "ba": [-12, 20]}, "lin"],
			[4, {"x": 88, "h": TOP, "lean": 28, "bow": -4, "yaw": 320, "fa": [13, 13], "ba": [-6, 18]}, "lin", "apex"], [1, {"x": 97, "yaw": 360}, "lin"]], 142, [Red.slash(DOWN + 2, 8, 3, 1.15)]),
		_over("jump_side_05_mlot", "Hammer: the sword comes over his head from behind and drags him after it to the ground.", {"r": [-4, 14], "a": 130, "l": [-3, 13]}, [
			[4, {"x": 54, "h": TOP, "lean": 6, "bow": 1, "head": 26, "r": [2, 18], "a": 112, "l": [2, 17], "fa": [14, 14], "ba": [-12, 18]}, "out", "apex"],
			[3, {"x": 88, "h": 56, "lean": 34, "bow": -4, "r": [18, 2], "a": -8, "l": [15, 2], "fa": [14, 13], "ba": [-8, 16]}, "in"]], 138, [Red.slash(DOWN + 5, 6, 4, 1.2), Red.burst(DOWN + 16, 0.8, 5, [170, 5])], {"r": [16, -3], "a": -41, "l": [13, -2]}),
		_over("jump_side_06_tyczka", "Vault: the point goes into the ground ahead and he throws himself over the handle.", {"x": 12, "h": 26, "lean": 34, "R": [20, 34], "aim": [27, 0], "L": [18, 35]}, [
			[3, {"x": 32, "h": 46, "lean": 74, "bow": -3, "head": 10, "R": [8, 34], "aim": [8, 0], "L": [6, 35], "fa": [-18, 2], "ba": [-24, 6]}, "lin"],
			[3, {"x": 62, "h": TOP, "lean": 40, "bow": -5, "r": [-14, -9], "a": 208, "l": [-8, -8], "fa": [8, 14], "ba": [-8, 14]}, "lin", "apex"],
			[4, {"x": 98, "h": 56, "lean": 22, "r": [-14, 2], "a": 176, "l": [8, -2], "fa": [17, 12], "ba": [4, 17]}, "lin"]], 142, [Red.burst(DOWN + 2, 0.7, 3, [38, 5])]),
		_over("jump_side_07_szczupak", "Dive: hands first, over the shoulder on the ground and up again.", {"lean": 62, "r": [-12, 4], "a": 164, "l": [10, 6]}, [
			[4, {"x": 60, "h": 46, "lean": 92, "bow": -2, "head": 4, "r": [-14, 6], "a": 172, "l": [15, 6], "fa": [-22, 8], "ba": [-26, 2]}, "out", "apex"],
			[4, Kit.mix(Jumps.BALL, {"x": 100, "h": 28, "flip": 80, "lean": 60, "r": [-4, 8], "a": 250}), "in"],
			[5, {"x": 136, "h": 15, "flip": 300, "lean": 40, "a": 462}, "lin"]], 158, [Red.burst(DOWN + 11, 0.45, 2, [112, 3])]),
		_over("jump_side_08_wybuch", "Blast: the ground goes off behind him and throws him over, he rides it curled up.", {"lean": 34}, [
			[4, {"x": 66, "h": TOP + 6, "lean": 16, "bow": -5, "head": 26, "r": [-15, -8], "a": 206, "l": [12, 0], "fa": [16, 6], "ba": [10, 12]}, "out", "apex"],
			[5, {"x": 116, "h": TOP + 2, "lean": 22, "r": [-14, 0], "a": 180}, "lin"]], 158, [Red.burst(DOWN + 1, 1.15, 5, [-10, 8])]),
		_over("jump_side_09_kolano", "Knee: the knee goes in ahead, the sword stays over the shoulder.", {"r": [-4, 0], "a": 150, "l": [10, 0]}, [
			[4, {"x": 54, "h": TOP, "lean": 22, "bow": -4, "head": 24, "r": [2, 0], "a": 134, "l": [-13, -4], "fa": [16, 5], "ba": [-16, 21]}, "out", "apex"],
			[4, {"x": 92, "h": TOP - 2, "lean": 26, "a": 140, "ba": [-18, 17]}, "lin"]], 138, [Red.burst(DOWN + 1, 0.5, 3, [-4, 3])]),
		_over("jump_side_10_smuga", "Streak: down, and he is over there; a line of fire hangs between.", {"x": 12, "h": 20, "lean": 58}, [
			[3, {"x": 96, "h": 50, "lean": 66, "bow": -2, "head": 14, "r": [-18, -1], "a": 184, "l": [-17, 2], "fa": [18, 12], "ba": [-25, 9]}, "out", "apex"],
			[3, {"x": 124, "h": 50, "lean": 36, "bow": -5, "fa": [18, 9], "ba": [-6, 14]}, "lin"]], 164, [Red.burst(DOWN + 2, 0.7, 4, [-4, 10]), {"k": "blaze_lance", "f": DOWN + 2, "len": 6, "angle": 14, "size": 1.3, "spot": [18, 32]}]),
	]


## Out of the walk off one foot, [param air], and down into the same step at [param x].
static func _hop(id: String, notes: String, air: Array, x: float = STROLL, effects: Array = [], off: Dictionary = {}) -> Dictionary:
	var home: Dictionary = Moving.step()
	var round: Dictionary = {"yaw": Red.last(air, "yaw", 0.0), "flip": Red.last(air, "flip", 0.0)}
	round["a"] = Red.near(ON_NECK["a"] + round["flip"], Red.last(air, "a", off.get("a", ON_NECK["a"])))
	var down: Dictionary = Kit.mix(Kit.mix(ON_NECK, round), {"x": x - 6, "h": 24, "lean": 14, "bow": -3.5, "head": 24, "l": [6, -17], "f": [x + float(home["f"][0]), 0], "ba": [-6, 17]})
	return Red.seq(id, notes, [
		[4, Kit.mix(ON_NECK, {"x": 7, "h": 20, "lean": 24, "bow": -4, "head": 26, "l": [-9, -15], "f": [12, 0], "b": [-8, 1]}), "out"],
		[3, Kit.mix(Kit.mix(ON_NECK, {"x": 17, "h": 27.5, "lean": 14, "bow": -2, "head": 20, "l": [9, -16], "f": [13, 0.6], "ba": [12, 14]}), off), "snap", "takeoff"]] + air + [[5, down, "down", "land"], [3, {"x": x - 3, "h": 20}, "out"]],
		{"start": Moving.step(), "home": home, "back": 7, "end_x": x, "effects": effects, "fire": Moving.WALK_FIRE, "trail": false})


static func _out_of_the_walk() -> Array[Dictionary]:
	return [
		_hop("jump_walk_02_krok", "Step: one long step through the air, the sword never leaves the neck.", [
			[5, {"x": 52, "h": 52, "lean": 16, "bow": -3, "l": [-11, -13], "fa": [20, 16], "ba": [-19, 16]}, "out", "apex"], [3, {"x": 74, "h": 50}, "lin"]]),
		_hop("jump_walk_03_nozyce", "Scissors: the legs change over in the air.", [
			[4, {"x": 46, "h": 52, "lean": 10, "bow": -3, "l": [10, -14], "fa": [-14, 20], "ba": [19, 13]}, "out"], [4, {"x": 72, "h": 53, "l": [-10, -14], "fa": [19, 14], "ba": [-15, 19]}, "io", "apex"]]),
		_hop("jump_walk_04_obrot", "Turn: once round with the sword across the neck, lazily.", [
			[5, {"x": 50, "h": 54, "lean": 10, "yaw": 170, "l": [-6, -17], "fa": [8, 20], "ba": [-8, 22]}, "out", "apex"], [5, {"x": 78, "h": 50, "yaw": 360, "fa": [12, 16], "ba": [-8, 20]}, "lin"]], STROLL + 8, [Red.slash(7, 9, 3, 0.9)]),
		_hop("jump_walk_05_salto", "Somersault: over his head as if it were nothing, the sword still on the neck.", [
			[4, {"x": 46, "h": 56, "lean": 34, "bow": -5.5, "head": 28, "flip": 130, "a": 176, "l": [8, -8], "fa": [12, 9], "ba": [8, 12]}, "lin"],
			[5, {"x": 78, "h": 56, "flip": 345}, "lin", "apex"], [1, {"x": 84, "flip": 360}, "lin"]], STROLL + 14, [Red.slash(7, 10, 6, 0.9)]),
		_hop("jump_walk_06_zrzut", "Drop: the sword slides off the neck, hangs behind him in the air and is thrown back up as he lands.", [
			[5, {"x": 54, "h": 54, "lean": 34, "bow": -3, "r": [-16, -7], "a": 198, "l": [10, -8], "fa": [21, 13], "ba": [-22, 13]}, "out", "apex"], [4, {"x": 80, "h": 51, "a": 186, "r": [-14, 2]}, "lin"]], STROLL + 6, [Red.slash(15, 6, 4, 0.9)]),
		_hop("jump_walk_07_smuga", "Streak: one step, a flash of fire, and he walks on over there.", [
			[3, {"x": 84, "h": 44, "lean": 30, "bow": -3, "l": [-12, -10], "fa": [20, 13], "ba": [-23, 13]}, "out", "apex"], [2, {"x": 102, "h": 43}, "lin"]], STROLL + 28, [Red.burst(7, 0.6, 4, [10, 8]), {"k": "blaze_lance", "f": 7, "len": 6, "angle": 10, "size": 1.1, "spot": [22, 32]}]),
	]
