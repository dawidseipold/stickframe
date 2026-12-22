extends RefCounted
## Blue falling fast and dropping through a platform (#231), both sides. The fast fall (four ways) starts from the
## pose in the air: the point goes straight down at once and he flies after it into the ground (Dawid 2026-12-22;
## the first four took too long). The spear sticks (marker land) and he comes down low beside it, as in his picked
## landing, and pulls it out into the guard. The drop through the platform (picked) ends in the pose the landings
## begin with. The platform stands [constant PLATFORM] pixels high; he drops off it out of standing.
## Key format: variant_kit.gd.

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
## down beside the spear, [param aside] from where it does in the first way so that the shaft stays where it struck,
## a breath, and out into the guard. [param over]: he lets go, rolls once over the spear stuck there, and takes it again.
static func _fall(id: String, notes: String, pose: Dictionary, touch: float, aside: float = 0.0, over: Array = []) -> Dictionary:
	var turned: float = 0.0 if over.is_empty() else 360.0
	var low: Dictionary = {"x": aside - 7, "h": 14, "lean": 12, "bow": -3, "head": 12, "flip": turned, "f": [aside + 4, 0], "b": [aside - 13, 0], "r": [11, 17], "a": turned - 88, "g": -11, "ring": 3.0}
	var down: Array = [[3, low, "out"], [6, {"h": 13.5}]]
	if not over.is_empty():
		var loose: Dictionary = Kit.mix(low, {"l": [8, 12], "W": over, "stuck": -88})
		loose.erase("g")
		down = [[1, {"W": over, "stuck": -88}, "lin"], [4, loose, "lin"], [1, {"hold": true, "grip": true, "a": turned - 88, "g": -11}, "lin"], [6, {"h": 13.5}]]
	return Kit.seq(id, notes, [[TURN, Kit.mix(pose, {"h": TURNED}), "out"], [FLY, {"h": touch}, "lin", "land"]] + down + [
		[5, {"h": 26, "lean": 4, "head": 4, "r": [4, 9], "a": turned - 62}, "in"], [6, Kit.guard(aside, {"flip": turned, "a": turned + 10}), "out"]],
		{"start": Kit.mix(Kit.AIR, {"h": HIGH}), "back": false})


static func _falls() -> Array[Dictionary]:
	return [
		_fall("fast_fall_05_pion", "Plumb: straight as a post over the point, the feet beside the shaft.",
			{"lean": 5, "bow": -2, "head": 12, "r": [8, -9], "a": -89, "g": -11, "fa": [1, 32], "ba": [-6, 31]}, 45, -1),
		_fall("fast_fall_06_nurek", "Dive: head first behind the point, the whole body in one line; he goes over it onto his feet.",
			{"lean": 0, "bow": -2, "head": 0, "flip": 172, "r": [3, 19], "a": 83, "g": 11, "fa": [2, 32], "ba": [-4, 31]}, 86, -11, [3, 50]),
		_fall("fast_fall_07_kolano", "Knee: high over the spear, one knee up, the other leg long, all his weight on the shaft.",
			{"lean": 20, "bow": -4, "head": 12, "r": [9, -2], "a": -89, "g": -11, "fa": [13, 13], "ba": [-9, 31]}, 38, 4),
		_fall("fast_fall_08_dosiad", "Rider: both feet on the shaft, curled over it, he rides the spear into the ground.",
			{"lean": 26, "bow": -6, "head": 10, "r": [5, -3], "a": -89, "g": -11, "fa": [13, 19], "ba": [11, 22]}, 40, 2),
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
