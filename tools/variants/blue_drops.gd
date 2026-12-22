extends RefCounted
## Blue falling fast and dropping through a platform (#231, picked by Dawid 2026-12-22), both sides. The fast fall
## starts from the pose in the air: the point goes straight down at once and he rides the spear into the ground.
## It sticks (marker land), he comes down low beside it, as in his landing, and pulls it out into the guard. The drop
## through the platform ends in the pose the landings begin with. The platform stands [constant PLATFORM] pixels
## high; he drops off it out of standing. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

const PLATFORM: float = 100.0
## Where the fast fall begins; the ticks to turn the point down, already falling, and to the ground.
const HIGH: float = 230.0
const TURN: int = 2
const TURNED: float = 208.0
const FLY: int = 6
const COMING_DOWN: int = 3


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _falls() + _platform_drops():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## The landings' first pose, both hands on the spear.
static func _landing() -> Dictionary:
	return Kit.mix({"x": 0, "head": 0, "grip": true, "g": 14}, Stance.FALL)


## The point down in [param pose], down until it is in the ground (the hips at [param touch] then), the body comes
## down beside the spear, a breath, and out into the guard.
static func _fall(id: String, notes: String, pose: Dictionary, touch: float) -> Dictionary:
	var low: Dictionary = {"x": -5, "h": 14, "lean": 12, "bow": -3, "head": 12, "f": [6, 0], "b": [-11, 0], "r": [11, 17], "a": -88, "g": -11, "ring": 3.0}
	return Kit.seq(id, notes, [
		[TURN, Kit.mix(pose, {"h": TURNED}), "out"], [FLY, {"h": touch}, "lin", "land"], [3, low, "out"], [6, {"h": 13.5}],
		[5, {"h": 26, "lean": 4, "head": 4, "r": [4, 9], "a": -62}, "in"], [6, Kit.guard(2.0), "out"]],
		{"start": Kit.mix(Kit.AIR, {"h": HIGH}), "back": false})


static func _falls() -> Array[Dictionary]:
	return [
		_fall("fast_fall_08_dosiad", "Rider: both feet on the shaft, curled over it, he rides the spear into the ground.",
			{"lean": 26, "bow": -6, "head": 10, "r": [5, -3], "a": -89, "g": -11, "fa": [13, 19], "ba": [11, 22]}, 40),
	]


static func _drop(id: String, notes: String, phases: Array) -> Dictionary:
	var start: Dictionary = Stance.standing()
	return Kit.seq(id, notes, phases + [[COMING_DOWN, _landing(), "lin", "land"]],
		{"start": Kit.mix(start, {"h": start["h"] + PLATFORM, "f": [9, PLATFORM], "b": [-5, PLATFORM]}), "back": false})


static func _platform_drops() -> Array[Dictionary]:
	var sink: Dictionary = {"h": PLATFORM + 18, "lean": 12, "bow": -4, "head": 12}
	return [
		_drop("platform_drop_01_spokojnie", "Calm: the knees give, the platform lets him through, the spear stays on his shoulder until the end.", [
			[4, sink, "out"], [3, {"h": PLATFORM + 4, "lean": 5, "bow": -2, "fa": [5, 30], "ba": [-5, 31]}, "in", "takeoff"], [3, {"h": 82, "r": [6, 3], "a": 110, "fa": [6, 31], "ba": [-6, 31]}, "lin"]]),
	]
