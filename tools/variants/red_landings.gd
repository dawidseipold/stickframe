extends RefCounted
## Red coming down (#43): the fast fall from high up to the ground, the light and the heavy landing, and the drop through
## a platform. No. 1 of the fast falls is the v44 clip (fastDrop), the new ones start at 2; v44 had no landings and no
## platform drop, so those start at 1. The fast fall starts in the pose in the air, the landings in FALLING, in which the
## platform drop ends. The marker land is where the game cuts. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Jumps := preload("res://tools/variants/red_jumps.gd")

## Where the fast fall begins, the ticks and the height to get ready in, already falling, and the ticks to the ground.
const HIGH: float = 200.0
const READY: int = 3
const READY_AT: float = 176.0
const PLUNGE: int = 5
## Falling on his feet: the legs reach for the ground, the sword up behind him.
const FALLING: Dictionary = {"x": 0, "h": 56, "lean": 14, "bow": -3, "head": 20, "r": [-6, 4], "a": 142, "l": [10, -2], "fa": [8, 25], "ba": [-6, 26]}
const TOUCHING: Dictionary = {"h": 26, "lean": 18, "f": [8, 0], "b": [-8, 0]}
## Ticks from FALLING to the ground, at the speed the platform drop has by then.
const DROP: int = 2
## How high the platform stands that he drops through.
const PLATFORM: float = 90.0


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_fast_falls() + _light() + _heavy() + _platform_drops())


static func _more(effects: Array) -> Dictionary:
	return {"effects": effects, "fire": Jumps.LICK, "trail": false}


## Ready in [param pose], down until the hips are at [param touch], then [param after] on the ground and up into the stance.
static func _fall(id: String, notes: String, pose: Dictionary, touch: Dictionary, after: Array, effects: Array, back: int = 9, x: float = 0.0) -> Dictionary:
	return Red.seq(id, notes, [[READY, Kit.mix({"h": READY_AT}, pose), "out"], [PLUNGE, touch, "lin", "land"]] + after,
		Kit.mix({"start": Kit.mix(Red.AIR, {"h": HIGH}), "home": Red.IDLE, "back": back, "end_x": x}, _more(effects)))


static func _fast_falls() -> Array[Dictionary]:
	var ground: int = READY + PLUNGE
	var crouch: Dictionary = {"h": 13, "lean": 40, "bow": -6, "head": 28, "f": [11, 0], "b": [-11, 0]}
	return [
		_fall("fast_fall_02_wbicie", "Driven in: the point straight down, both hands on the handle, into the ground up to the guard.",
			{"lean": 24, "bow": -5, "head": 24, "r": [9, -4], "a": 270, "l": [7, -1], "fa": [-6, 20], "ba": [-12, 18]}, {"h": 33, "R": [9, 28], "L": [7, 30]}, [
				[3, Kit.mix(crouch, {"h": 14, "lean": 26, "R": [12, 27], "L": [10, 29], "ring": 2.0}), "out"], [6, {}]], [Red.burst(ground, 1.1, 5, [10, 6]), Red.flames(ground + 1, 18, 0.7, 2)]),
		_fall("fast_fall_03_mlot", "Hammer: the sword high over the head all the way down and through into the ground with his whole weight.",
			{"lean": -14, "bow": 1, "head": 28, "r": [-3, 18], "a": 132, "l": [-3, 17], "fa": [12, 16], "ba": [-6, 22]}, {"h": 30, "lean": 0, "fa": [12, 24], "ba": [-6, 26]}, [
				[2, Kit.mix(crouch, {"lean": 48, "r": [17, -5], "a": -30, "l": [14, -4]}), "hit"], [6, {"ring": 2.0}]], [Red.slash(ground - 1, 5, 4, 1.2), Red.burst(ground + 2, 1.0, 5, [40, 5]), Red.flames(ground + 3, 44, 0.8, 2)]),
		_fall("fast_fall_04_kometa", "Comet: he rolls up into a ball of fire, turns over twice and lands on his feet out of it.",
			Kit.mix(Jumps.BALL, {"flip": 90}), {"h": 24, "flip": 700}, [
				[2, Kit.mix(crouch, {"flip": 720, "r": [-13, -1], "a": 175 + 360, "l": [8, -13]}), "out"], [6, {}]], [Red.slash(READY - 1, 7, 6, 1.0), Red.burst(ground, 1.2, 5, [0, 7])]),
		_fall("fast_fall_05_obcasy", "Heels: straight as a post, both boots first, the sword trailing above him.",
			{"lean": 2, "bow": 0, "head": 20, "r": [3, 19], "a": 92, "l": [-6, -15], "fa": [4, 28], "ba": [0, 28]}, {"h": 28}, [
				[2, Kit.mix(crouch, {"h": 11, "r": [2, 10], "a": 118, "l": [10, -12]}), "out"], [6, {}]], [Red.burst(ground, 1.1, 4, [2, 6]), Red.flames(ground + 1, 12, 0.6, 3), Red.flames(ground + 1, -30, 0.6, 5)]),
		_fall("fast_fall_06_wiertlo", "Drill: the point down and he turns about it as he falls.",
			{"lean": 8, "bow": -2, "head": 22, "yaw": 90, "r": [6, -6], "a": 270, "l": [5, -3], "fa": [2, 27], "ba": [-3, 25]}, {"h": 36, "yaw": 680, "R": [6, 29], "L": [5, 31]}, [
				[3, Kit.mix(crouch, {"h": 14, "lean": 24, "yaw": 720, "R": [12, 27], "L": [10, 29]}), "out"], [5, {}]], [Red.slash(READY, 6, 5, 1.0), Red.burst(ground, 1.0, 3, [6, 6])]),
		_fall("fast_fall_07_kop", "Stamp: one straight leg drives down, the other knee at his chest, the ground cracks under the boot.",
			{"lean": 16, "bow": -4, "head": 28, "r": [-15, -3], "a": 186, "l": [13, 2], "fa": [4, 28], "ba": [13, 7]}, {"h": 28}, [
				[2, Kit.mix(crouch, {"h": 15, "lean": 34, "f": [5, 0], "b": [-13, 0], "l": [12, -8]}), "out"], [6, {}]], [Red.burst(ground, 1.2, 5, [4, 6])]),
		_fall("fast_fall_08_na_mieczu", "On the sword: he pulls it under his boots and rides the flat of it into the ground.",
			{"lean": 62, "bow": -6, "head": 32, "R": [15, READY_AT - 17], "a": 181, "l": [-12, 9], "fa": [6, 14], "ba": [-9, 14]}, {"h": 18, "R": [16, 3]}, [
				[2, {"h": 14, "lean": 66, "fa": [6, 11], "ba": [-9, 11], "R": [16, 3]}, "out"], [6, {}], [4, {"h": 20, "lean": 40, "f": [9, 0], "b": [-9, 0], "r": [2, -13], "a": 172}, "io"]], [Red.burst(ground, 0.9, 4, [-4, 4]), Red.flames(ground, 12, 0.7, 2)]),
		_fall("fast_fall_09_kolano", "Knee: he comes down on one knee, the fist in the ground, the sword thrown up behind.",
			{"lean": 34, "bow": -5, "head": 28, "r": [-12, 8], "a": 150, "l": [4, 13], "fa": [13, 13], "ba": [-9, 20]}, {"h": 24, "l": [8, 4]}, [
				[2, {"h": 11, "lean": 54, "bow": -6, "head": 34, "r": [-14, 6], "a": 152, "l": [7, -17], "f": [12, 0], "b": [-16, 0]}, "snap"], [8, {}]], [Red.burst(ground + 1, 1.1, 5, [15, 5])]),
		_fall("fast_fall_10_smuga", "Streak: he is up there, then he is down; a line of fire stands between.",
			{"h": 196, "lean": 40, "bow": -6, "head": 26, "r": [-4, 14], "a": 118, "l": [8, -4], "fa": [12, 9], "ba": [6, 12]}, {"h": 22, "lean": 14, "r": [0, 19], "a": 94, "fa": [8, 20], "ba": [-8, 20]}, [
				[2, Kit.mix(crouch, {"h": 11, "r": [-12, 4], "a": 158, "l": [10, -13]}), "out"], [6, {}]], [{"k": "blaze_lance", "f": READY + 1, "len": 7, "angle": -90, "size": 1.8, "spot": [0, 176]}, Red.burst(ground, 1.0, 4, [0, 7])]),
	]


## Out of the fall onto both feet, [param after], and up into the stance.
static func _land(id: String, notes: String, touch: Dictionary, after: Array, effects: Array = [], back: int = 8, x: float = 0.0, drop: int = DROP) -> Dictionary:
	return Red.seq(id, notes, [[drop, Kit.mix(TOUCHING, touch), "lin", "land"]] + after,
		Kit.mix({"start": FALLING, "home": Red.IDLE, "back": back, "end_x": x}, _more(effects)))


static func _light() -> Array[Dictionary]:
	return [
		_land("land_light_01_spokojnie", "Plain: the knees take it and he is up again, the sword tips back onto the shoulder.", {}, [
			[3, {"h": 19, "lean": 24, "bow": -5, "head": 26, "a": 134, "l": [8, -14]}, "out"]]),
		_land("land_light_02_reka", "Hand: down small, the fingertips touch the ground for a moment.", {}, [
			[3, {"h": 12, "lean": 56, "bow": -6, "head": 30, "r": [-13, 3], "a": 164, "l": [8, -16]}, "out"], [2, {}]], [], 9),
		_land("land_light_03_krok", "Step: one foot, then the other, he walks out of it.", {"f": [9, 0], "ba": [-10, 21]}, [
			[4, {"x": 8, "h": 21, "lean": 22, "bow": -4, "a": 128, "l": [-8, -14], "b": [22, 0]}, "out"]], [], 9, 14),
		_land("land_light_04_obrot", "Turn: he lets the turn out on the ground, the sword goes round once and onto the shoulder.", {"yaw": 60, "r": [-18, 0], "a": 180, "l": Red.FREE_HAND}, [
			[5, {"h": 15, "lean": 30, "bow": -5, "head": 24, "yaw": 300}, "out"], [3, {"h": 19, "yaw": 360, "r": [-10, 2], "a": 150}, "lin"]], [Red.slash(DROP - 1, 7, 3, 1.05)]),
		_land("land_light_05_zarzut", "Over: the sword falls through ahead of him as he sinks and swings back up onto the shoulder.", {"r": [10, 10], "a": 40, "l": [8, 9]}, [
			[3, {"h": 14, "lean": 38, "bow": -5, "head": 26, "r": [17, -4], "a": -22, "l": [14, -4]}, "out"], [3, {"h": 20, "lean": 14, "r": [13, 3], "a": 50}, "in"]], [Red.slash(0, 6, 4, 1.0)]),
		_land("land_light_06_przewrot", "Roll: straight on over the shoulder and up.", {"h": 21, "lean": 40, "l": [12, -8]}, [
			[3, Kit.mix(Jumps.BALL, {"x": 18, "h": 25, "flip": 130, "a": 300, "r": [-2, 8]}), "lin"], [4, {"x": 44, "h": 14, "flip": 330, "a": 490}, "lin"],
			[2, {"x": 52, "h": 16, "flip": 360, "lean": 34, "f": [62, 0], "b": [43, 0], "a": 500}, "lin"]], [], 8, 54),
	]


static func _heavy() -> Array[Dictionary]:
	var low: Dictionary = {"h": 10.5, "lean": 48, "bow": -6.5, "head": 32, "f": [13, 0], "b": [-13, 0]}
	return [
		_land("land_heavy_01_kolano", "Knee: one knee and the fist go into the ground, the sword stands up behind him.", {"l": [6, 10]}, [
			[2, Kit.mix(low, {"lean": 54, "r": [-14, 6], "a": 150, "l": [7, -17], "b": [-17, 0]}), "snap"], [11, {"ring": 2.0}]], [Red.burst(DROP + 1, 1.0, 5, [15, 5])], 13, 0, 2),
		_land("land_heavy_02_ostrze", "Blade: the sword lands with him, flat into the ground ahead, and he hangs over it.", {"r": [8, 14], "a": 60, "l": [6, 13]}, [
			[2, Kit.mix(low, {"r": [16, -5], "a": -24, "l": [13, -5]}), "hit"], [11, {"ring": 2.0}]], [Red.slash(1, 5, 4, 1.1), Red.burst(DROP + 1, 0.9, 5, [38, 4]), Red.flames(DROP + 2, 40, 0.7, 2)], 14, 0, 2),
		_land("land_heavy_03_krater", "Crater: both boots at once, deep down between his knees, fire runs out to both sides.", {}, [
			[2, Kit.mix(low, {"h": 9, "lean": 40, "r": [-14, -1], "a": 172, "l": [13, -11]}), "out"], [12, {"ring": 1.5}]], [Red.burst(DROP, 1.25, 5, [0, 6]), Red.flames(DROP + 1, 14, 0.8, 2), Red.flames(DROP + 1, -34, 0.8, 3)], 13, 0, 2),
		_land("land_heavy_04_poslizg", "Slide: too fast to stop, he slides on low behind the front foot, the sword ploughs behind him.", {"x": 6, "h": 21, "f": [22, 0], "b": [-8, 0], "a": 190, "r": [-15, 0]}, [
			[9, {"x": 40, "h": 11, "lean": 24, "bow": -6, "head": 28, "r": [-15, -1], "a": 209, "l": [10, -8], "f": [60, 0], "b": [24, 0]}, "out"], [4, {}]], [Red.flames(DROP, 10, 0.7, 2), Red.flames(DROP + 3, 32, 0.6, 4)], 13, 44, 2),
		_land("land_heavy_05_podparty", "Propped: the point goes into the ground and he hangs on the handle until his legs hold him again.", {"r": [10, 2], "a": -90, "l": [8, 4], "h": 27}, [
			[3, Kit.mix(low, {"h": 11, "lean": 36, "R": [14, 26], "a": -90, "L": [12, 28]}), "out"], [10, {"ring": 1.5}], [6, {"h": 22, "lean": 22, "bow": -4, "R": [13, 28], "L": [11, 30]}, "io"]], [Red.burst(DROP, 1.0, 3, [12, 5])], 11, 0, 2),
		_land("land_heavy_06_odbicie", "Rebound: he hits so hard that the ground throws him up again once, then he stays down.", {}, [
			[2, Kit.mix(low, {"r": [-14, 0], "a": 172, "l": [11, -12]}), "out"], [3, {"x": 4, "h": 34, "lean": 16, "bow": -4, "a": 146, "fa": [10, 20], "ba": [-6, 24], "l": [12, 0]}, "out"],
			[4, Kit.mix(low, {"x": 8, "h": 13, "f": [20, 0], "b": [-3, 0], "a": 160}), "in"], [6, {}]], [Red.burst(DROP, 1.2, 5, [0, 6]), Red.burst(DROP + 9, 0.5, 2, [8, 4])], 12, 8, 2),
	]


## Off the platform out of the stance: [param phases] until he is through, then [param ticks] into FALLING. He falls faster
## and faster all the way and is at the landings' speed in FALLING, so the two join without a stop in the air.
static func _drop(id: String, notes: String, phases: Array, effects: Array = [], ticks: int = 3) -> Dictionary:
	var end: Dictionary = Kit.mix(FALLING, {"yaw": 360.0 * roundf(Red.last(phases, "yaw", 0.0) / 360.0 + 0.2), "flip": 360.0 * roundf(Red.last(phases, "flip", 0.0) / 360.0 + 0.2)})
	end["a"] = Red.near(FALLING["a"] + end["flip"], Red.last(phases, "a", Red.IDLE["a"]))
	return Red.seq(id, notes, phases + [[ticks, end, "lin"]],
		Kit.mix({"start": Kit.mix(Red.IDLE, {"h": Red.IDLE["h"] + PLATFORM, "f": [8, PLATFORM], "b": [-7, PLATFORM]}), "back": false}, _more(effects)))


static func _platform_drops() -> Array[Dictionary]:
	var sink: Dictionary = {"h": PLATFORM + 15, "lean": 26, "bow": -5, "head": 28}
	var through: Dictionary = {"h": PLATFORM + 3, "lean": 8, "bow": -2, "fa": [5, 26], "ba": [-5, 27]}
	return [
		_drop("platform_drop_01_spokojnie", "Plain: the knees give and the platform lets him through.", [
			[3, sink, "out"], [3, Kit.mix(through, {"r": [4, -4], "a": 124}), "down", "takeoff"]]),
		_drop("platform_drop_02_ostrze", "Blade first: the sword swings down through the platform and pulls him after it.", [
			[2, {"h": PLATFORM + 25, "lean": 4, "r": [10, 8], "a": 60, "l": [9, 7]}, "out"], [3, Kit.mix(sink, {"r": [14, -8], "a": -80, "l": [12, -6]}), "in"],
			[3, Kit.mix(through, {"lean": 20, "bow": -4, "a": -130, "r": [2, -12]}), "down", "takeoff"]], [Red.slash(2, 6, 4, 1.1), Red.burst(5, 0.6, 3, [12, PLATFORM])]),
		_drop("platform_drop_03_obrot", "Turn: he screws himself down through it.", [
			[3, Kit.mix(sink, {"yaw": -40, "r": [-14, 0], "a": 176, "l": Red.FREE_HAND}), "out"], [3, Kit.mix(through, {"lean": 14, "yaw": 170, "r": [-18, 0], "a": 180}), "down", "takeoff"]], [Red.slash(3, 6, 3, 1.05)]),
		_drop("platform_drop_04_salto", "Somersault: a small hop and over his head down through it.", [
			[3, sink, "out"], [3, Kit.mix(Jumps.BALL, {"h": PLATFORM + 34, "flip": 70}), "out"], [4, {"h": PLATFORM + 17, "flip": 220}, "down", "takeoff"]], [Red.slash(5, 8, 6, 1.0)], 4),
		_drop("platform_drop_05_smuga", "Streak: down small, and he is under it; a line of fire marks the hole.", [
			[3, Kit.mix(sink, {"h": PLATFORM + 11, "lean": 44}), "out"], [1, Kit.mix(through, {"h": PLATFORM - 2, "r": [0, 17], "a": 100}), "lin", "takeoff"]], [Red.burst(3, 0.6, 4, [0, PLATFORM + 4]), {"k": "blaze_lance", "f": 3, "len": 5, "angle": -90, "size": 0.8, "spot": [0, PLATFORM + 14]}], 2),
	]
