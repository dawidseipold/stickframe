extends RefCounted
## Blue falling fast and dropping through a platform (#231), four ways each, both sides. They end in the pose the
## landings begin with (marker land), so that a landing can follow at once. The fast fall starts from the pose in the
## air. The platform stands [constant PLATFORM] pixels high; he drops off it out of standing. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

const PLATFORM: float = 100.0
## Where the fast fall begins and how low he opens for the landing.
const HIGH: float = 190.0
const OPEN: float = 92.0
const COMING_DOWN: int = 3


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _falls() + _platform_drops():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


## The landings' first pose, both hands on the spear, [param more] changed.
static func _landing(more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix({"x": 0, "head": 0, "grip": true, "g": 14}, Stance.FALL), more)


static func _fall(id: String, notes: String, phases: Array, turned: Dictionary = {}, effects: Array = []) -> Dictionary:
	return Kit.seq(id, notes, phases + [[COMING_DOWN, _landing(turned), "lin", "land"]], {"start": Kit.mix(Kit.AIR, {"h": HIGH}), "back": false, "effects": effects})


static func _falls() -> Array[Dictionary]:
	var gather: Dictionary = {"h": HIGH + 1, "lean": 24, "bow": -5, "head": 8, "fa": [13, 14], "ba": [2, 18], "r": [2, -4], "a": 24}
	return [
		_fall("fast_fall_01_grot", "Point: he turns the spear down and follows it, long and straight.", [
			[3, Kit.mix(gather, {"r": [8, 7], "a": -50, "g": -11}), "out"], [8, {"h": OPEN, "lean": 9, "bow": -2, "head": 10, "r": [9, 5], "a": -87, "g": -11, "fa": [0, 32], "ba": [-9, 30]}, "in"]]),
		_fall("fast_fall_02_kamien", "Stone: he pulls everything in and drops like a stone.", [
			[3, gather, "out"], [8, {"h": OPEN, "lean": 30, "bow": -7, "head": 14, "r": [3, -13], "a": 4, "fa": [13, 12], "ba": [5, 14]}, "in"]]),
		_fall("fast_fall_03_blysk", "Flash: a breath, and he is down; a bolt hangs where he fell.", [
			[4, gather, "out"], [3, {"h": OPEN - 4, "lean": 6, "bow": -2, "head": 10, "r": [2, 6], "a": 78, "fa": [4, 32], "ba": [-6, 31]}, "snap"]], {}, [{"k": "bolt_dash", "f": 4, "len": 6, "size": 1.0}]),
		_fall("fast_fall_04_sruba", "Screw: straight as a post, two turns on the way down, the spear upright against him.", [
			[3, Kit.mix(gather, {"yaw": -40, "r": [5, -5], "a": 60}), "out"], [9, {"h": OPEN, "lean": 5, "bow": -2, "head": 6, "yaw": 660, "r": [5, 2], "a": 86, "fa": [3, 32], "ba": [-4, 32]}, "in"]], {"yaw": 720}),
	]


static func _drop(id: String, notes: String, phases: Array, turned: Dictionary = {}, effects: Array = []) -> Dictionary:
	var start: Dictionary = Stance.standing()
	return Kit.seq(id, notes, phases + [[COMING_DOWN, _landing(turned), "lin", "land"]],
		{"start": Kit.mix(start, {"h": start["h"] + PLATFORM, "f": [9, PLATFORM], "b": [-5, PLATFORM]}), "back": false, "effects": effects})


static func _platform_drops() -> Array[Dictionary]:
	var sink: Dictionary = {"h": PLATFORM + 18, "lean": 12, "bow": -4, "head": 12}
	return [
		_drop("platform_drop_01_spokojnie", "Calm: the knees give, the platform lets him through, the spear stays on his shoulder until the end.", [
			[4, sink, "out"], [3, {"h": PLATFORM + 4, "lean": 5, "bow": -2, "fa": [5, 30], "ba": [-5, 31]}, "in", "takeoff"], [3, {"h": 82, "r": [6, 3], "a": 110, "fa": [6, 31], "ba": [-6, 31]}, "lin"]]),
		_drop("platform_drop_02_blysk", "Flash: down on his heels, and he is under the platform; a bolt hangs where he went through.", [
			[4, Kit.mix(sink, {"h": PLATFORM + 15, "lean": 20}), "out"], [3, {"h": 72, "lean": 6, "bow": -2, "r": [4, 5], "a": 84, "fa": [4, 32], "ba": [-5, 31]}, "snap", "takeoff"]], {}, [{"k": "bolt_dash", "f": 4, "len": 6, "size": 0.8}]),
		_drop("platform_drop_03_sruba", "Screw: he turns about himself on the way through, the spear upright against him.", [
			[4, Kit.mix(sink, {"yaw": -35, "r": [6, -2], "a": 120}), "out"], [6, {"h": 80, "lean": 4, "bow": -2, "head": 4, "yaw": 290, "r": [5, 2], "a": 88, "fa": [3, 32], "ba": [-4, 32]}, "in", "takeoff"]], {"yaw": 360}),
		_drop("platform_drop_04_salto", "Somersault: a small hop, rolled up tight, head first through the platform and out onto his feet.", [
			[3, sink, "out"], [3, {"h": PLATFORM + 36, "lean": 22, "bow": -5, "flip": 50, "r": [3, -6], "a": 70, "grip": true, "fa": [12, 16], "ba": [5, 20]}, "out", "takeoff"],
			[7, {"h": 84, "lean": 30, "bow": -7, "flip": 300, "a": 316, "fa": [13, 12], "ba": [6, 14]}, "lin"]], {"flip": 360, "a": 376}),
	]
