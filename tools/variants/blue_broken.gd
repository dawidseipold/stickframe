extends RefCounted
## Blue's guard broken on the ground and in the air, and getting up again (#231), four ways each. The stagger lasts
## a second, as in the game; in the air he falls and stays down on his back, and every way of getting up starts in
## that lying pose. The blow comes from the right; the back is never hollow (Dawid 2026-12-22). Both sides
## ("<id>_lewo"). Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Blocks := preload("res://tools/variants/blue_blocks.gd")
## Flat on his back, the head away from the opponent, the spear beside him.
const LYING: Dictionary = {"h": 5, "lean": -84, "bow": 0, "head": 4, "fa": [29, 1], "ba": [25, -3], "r": [-6, -5], "a": 178, "l": [-4, -5]}
## The blow through the guard: the arms fly open.
const OPEN: Dictionary = {"lean": -14, "bow": 0, "head": -28, "r": [-4, 16], "a": 128, "l": [-12, 13]}
const FLASH: Dictionary = {"k": "bolt_dash", "len": 5, "size": 0.8}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _ground() + _air() + _up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


static func _feet(x: float, front: float, back: float) -> Dictionary:
	return {"x": x, "f": [x + front, 0], "b": [x - back, 0]}


static func _lie(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(LYING, {"x": x}), more)


## Out of the block: the shaft across, low on both feet.
static func _ground() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(Kit.mix(_feet(0, 14, 17), {"h": 24, "lean": 10, "bow": -4}), Blocks._across(0.0, 11.0))}
	return [
		Kit.seq("guard_break_01_kolano", "Knee: the arms fly open, two steps back, he drops onto one knee and holds himself up on the spear.", [
			[2, Kit.mix(OPEN, {"x": -7, "h": 29, "f": [8, 4], "b": [-19, 0]}), "hit"],
			[5, {"x": -20, "h": 28, "lean": -8, "head": -18, "f": [-6, 5], "b": [-36, 0], "r": [-2, 12], "a": 112}, "lin"],
			[6, {"x": -32, "h": 16, "lean": 28, "bow": -5, "head": 20, "f": [-18, 0], "b": [-49, 2], "R": [16, 17], "a": 90, "grip": true, "g": 20}, "in", "land"],
			[3, {"h": 15, "lean": 34, "ring": 1.5}, "out"],
			[14, {"h": 16.5, "lean": 30, "head": 26}], [14, {"h": 15.5, "lean": 33, "head": 24}],
			[8, {"x": -31, "h": 25, "lean": 18, "bow": -3, "head": 4, "R": [14, 20], "b": [-46, 0]}, "out"],
			[8, Kit.guard(-29), "out"]], opts),
		Kit.seq("guard_break_02_zatacza", "Reeling: the arms fly open, three steps back and he stands folded over, the point on the ground, one arm hanging.", [
			[2, Kit.mix(OPEN, {"x": -7, "h": 29, "f": [8, 4], "b": [-19, 0]}), "hit"],
			[5, {"x": -20, "h": 29, "lean": -8, "head": -16, "f": [-8, 5], "b": [-36, 0], "r": [4, 14], "a": 96}, "lin"],
			[6, {"x": -36, "h": 28, "lean": 12, "bow": -3, "head": 10, "f": [-48, 0], "b": [-36, 5], "l": [4, -18], "r": [12, 0], "a": 20}, "lin"],
			[6, {"x": -50, "h": 25, "lean": 42, "bow": -6, "head": 26, "f": [-38, 0], "b": [-65, 0], "l": [3, -21], "r": [6, -17], "a": -23}, "out", "land"],
			[14, {"x": -52, "h": 23.5, "lean": 47, "head": 30}], [14, {"x": -50, "h": 25, "lean": 42, "head": 26}],
			[6, {"x": -50, "h": 28, "lean": 16, "bow": -3, "head": 4, "r": [2, -10], "a": 0}, "out"],
			[7, Kit.guard(-51), "out"]], opts),
		Kit.seq("guard_break_03_plecy", "Down: thrown flat onto his back, he lies there, rolls over his shoulder and comes up low.", [
			[2, Kit.mix(OPEN, {"x": -9, "h": 30, "lean": -22, "fa": [19, 20], "ba": [11, 25]}), "hit"],
			[7, {"x": -30, "h": 20, "lean": -60, "bow": -2, "head": -4, "fa": [25, 15], "ba": [19, 19], "a": 152, "r": [2, 14], "l": [-4, 14]}, "in"],
			[2, _lie(-37), "lin", "land"],
			[3, _lie(-41, {"h": 9, "lean": -72, "bow": -4, "head": 12, "fa": [28, -2], "ba": [24, -5]}), "out"],
			[3, _lie(-44), "in"], [17, {"head": 8}],
			[4, {"fa": [18, -14], "ba": [12, -18], "bow": -6, "head": 16, "h": 9}, "out"],
			[6, {"x": -66, "h": 32, "lean": 24, "flip": -190, "fa": [13, 10], "ba": [8, 12], "r": [8, -8], "a": -14}, "lin"],
			[5, Kit.mix(_feet(-84, 14, 18), {"h": 18, "flip": -360, "lean": 30, "bow": -5, "head": -4, "r": [-6, -8], "a": -354, "grip": true, "g": 14}), "lin", "land"],
			[4, {}],
			[7, Kit.guard(-83, {"flip": -360, "a": -350}), "out"]], opts),
		Kit.seq("guard_break_04_wisi", "Hanging: driven back low, he stabs the spear into the ground before him and hangs on it, the head down.", [
			[2, Kit.mix(_feet(-7, 14, 14), {"h": 25, "lean": -6, "bow": -2, "head": -18, "r": [4, 2], "a": 100, "g": 14}), "hit"],
			[7, Kit.mix(_feet(-30, 17, 17), {"h": 21, "lean": 26, "bow": -5, "head": 8, "r": [6, 0], "a": 60}), "out"],
			[4, {"x": -34, "h": 24, "lean": 18, "f": [-16, 0], "b": [-49, 0], "R": [17, 58], "a": -90, "g": -10}, "out"],
			[3, {"x": -35, "h": 16, "lean": 34, "bow": -6, "head": 32, "f": [-18, 0], "b": [-52, 2], "R": [18, 52], "ring": 2.0}, "in", "land"],
			[14, {"h": 15, "lean": 38, "head": 36}], [14, {"h": 16, "lean": 34, "head": 32}],
			[5, {"x": -33, "h": 25, "lean": 20, "bow": -3, "head": 2, "R": [16, 52], "b": [-48, 0]}, "out"],
			[4, {"r": [6, 4], "a": 40, "g": 14, "h": 27, "lean": 12}, "snap"],
			[7, Kit.guard(-32), "out"]], opts),
	]


static func _air() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(Kit.mix(Kit.AIR, {"lean": 8, "bow": -4, "fa": [14, 14], "ba": [3, 20]}), Blocks._across(0.0, 11.0))}
	var bounce := func(x: float) -> Array: return [[3, _lie(x - 5, {"h": 10, "lean": -70, "bow": -4, "head": 14, "fa": [28, 0], "ba": [24, -3]}), "out"], [3, _lie(x - 9), "in"], [24, {"head": 8}]]
	return [
		Kit.seq("guard_break_air_01_kamien", "Stone: the arms fly open and he drops straight down onto his back.", [
			[2, Kit.mix(OPEN, {"x": -7, "h": 85, "fa": [15, 22], "ba": [6, 27]}), "hit"],
			[5, {"x": -16, "h": 86, "lean": -34, "head": -10, "bow": -2, "fa": [22, 18], "ba": [14, 24]}, "out"],
			[9, {"x": -26, "h": 14, "lean": -72, "fa": [22, -18], "ba": [15, -24], "r": [2, 19], "l": [6, 18], "a": 140}, "in"],
			[1, _lie(-28), "lin", "land"]] + bounce.call(-28), opts),
		Kit.seq("guard_break_air_02_koziolek", "Tumble: over backwards once on the way down, and flat onto his back.", [
			[2, Kit.mix(OPEN, {"x": -9, "h": 86, "flip": -30, "fa": [17, 20], "ba": [8, 26]}), "hit"],
			[8, {"x": -34, "h": 84, "flip": -210, "lean": -6, "bow": -5, "head": 8, "fa": [16, 14], "ba": [7, 20], "r": [10, -4], "a": 100, "l": [8, 8]}, "lin"],
			[8, {"x": -56, "h": 14, "flip": -360, "lean": -66, "bow": -3, "fa": [23, -14], "ba": [16, -20], "r": [2, 18], "l": [6, 18], "a": 140}, "in"],
			[1, _lie(-59, {"flip": -360}), "lin", "land"]] + bounce.call(-59), opts),
		Kit.seq("guard_break_air_03_odbicie", "Bounce: thrown down hard, the ground throws him up again and he falls a second time.", [
			[2, Kit.mix(OPEN, {"x": -8, "h": 82, "lean": -24, "fa": [20, 17], "ba": [12, 23]}), "hit"],
			[6, {"x": -26, "h": 12, "lean": -74, "bow": -2, "head": 0, "fa": [24, -14], "ba": [17, -20], "r": [2, 18], "l": [6, 18], "a": 140}, "in"],
			[1, _lie(-30), "lin", "land"],
			[6, {"x": -48, "h": 36, "lean": -52, "bow": -5, "head": 14, "fa": [18, 20], "ba": [8, 25], "r": [8, 12], "l": [12, 10], "a": 120}, "out"],
			[6, _lie(-64), "in", "land"]] + bounce.call(-64), opts),
		Kit.seq("guard_break_air_04_slizg", "Slide: he flies far back on a slant, lands on his back and slides on, the spear dragged along.", [
			[2, Kit.mix(OPEN, {"x": -11, "h": 84, "lean": -30, "fa": [22, 14], "ba": [14, 20]}), "hit"],
			[9, {"x": -62, "h": 18, "lean": -66, "bow": -2, "head": 6, "fa": [28, 6], "ba": [24, 10], "r": [2, 16], "a": 140, "l": [10, 8]}, "in"],
			[2, _lie(-74, {"r": [-2, 5], "a": 166, "l": [6, 8]}), "lin", "land"],
			[10, _lie(-108, {"h": 6, "lean": -78, "bow": -3, "head": 12, "fa": [29, -3], "ba": [27, -6], "r": [-8, 1], "a": 174, "l": [2, 6]}), "out"],
			[4, _lie(-111), "in"], [20, {"head": 8}]], opts),
	]


static func _up() -> Array[Dictionary]:
	var opts: Dictionary = {"back": false, "start": Kit.mix(LYING, {"grip": false})}
	return [
		Kit.seq("get_up_01_kolano", "Knee: up on one hand, over one knee, and he stands; no fuss.", [
			[4, {"x": -2, "h": 10, "lean": -42, "bow": -4, "head": 16, "L": [-18, 1], "f": [15, 0], "b": [16, 6], "r": [8, 2], "a": 120}, "out"],
			[5, {"x": 0, "h": 17, "lean": 20, "bow": -4, "head": 6, "f": [14, 0], "b": [-18, 2], "r": [4, -4], "a": 30, "l": [6, -14]}, "lin"],
			[3, {"h": 16, "lean": 26, "head": 0}, "out"],
			[4, {"x": 2, "h": 28, "lean": 14, "bow": -2, "b": [-14, 0], "r": [-2, -8], "a": 14, "grip": true, "g": 14}, "snap"],
			[5, Kit.guard(3), "out"]], opts),
		Kit.seq("get_up_02_przewrot", "Roll: back over the shoulder and straight up onto both feet, low behind the point.", [
			[3, {"fa": [18, -14], "ba": [12, -18], "bow": -6, "head": 16, "h": 9}, "out"],
			[6, {"x": -24, "h": 32, "lean": 24, "flip": -190, "fa": [13, 10], "ba": [8, 12], "r": [8, -8], "a": -14}, "lin"],
			[4, Kit.mix(_feet(-44, 15, 20), {"h": 18, "flip": -360, "lean": 32, "bow": -5, "head": -8, "r": [-10, -5], "a": -358, "grip": true, "g": 14}), "lin", "land"],
			[3, {}],
			[6, Kit.guard(-43, {"flip": -360, "a": -350}), "out"]], opts),
		Kit.seq("get_up_03_sprezynka", "Kip: the knees to his chest, the legs whip up and throw him onto his feet.", [
			[4, {"x": -5, "h": 14, "fa": [0, -27], "ba": [-7, -25], "bow": -7, "head": 18, "L": [-20, 1]}, "out"],
			[2, {"h": 13}],
			[4, {"x": 6, "h": 34, "lean": -28, "bow": 0, "head": 4, "fa": [19, 22], "ba": [13, 26], "l": [-10, 6], "r": [-4, 6], "a": 120}, "snap", "takeoff"],
			[4, Kit.mix(_feet(16, 11, 14), {"h": 18, "lean": 30, "bow": -5, "head": -4, "r": [-4, -8], "a": 16, "grip": true, "g": 14}), "in", "land"],
			[3, {}],
			[5, Kit.guard(16), "out"]], opts),
		Kit.seq("get_up_04_blysk", "Flash: he pulls himself together on the ground and is gone; he stands behind the bolt, upright, the spear coming down.", [
			[4, {"h": 8, "lean": -56, "bow": -6, "head": 20, "fa": [17, 2], "ba": [12, 4], "r": [2, 0], "a": 150, "l": [4, -2]}, "out"],
			[2, {"x": -30, "h": 33, "lean": 8, "bow": -1, "head": 6, "fa": [4, 31], "ba": [-5, 32], "r": [2, 14], "a": 80, "l": [-3, -21]}, "out"],
			[3, Kit.mix(_feet(-36, 8, 8), {"h": 31, "lean": 2, "head": 8, "r": [6, 8], "a": 60}), "out"],
			[4, {}],
			[4, {"r": [6, -8], "a": 6, "ring": 1.5}, "snap"],
			[5, Kit.guard(-36), "out"]], Kit.mix(opts, {"effects": [Kit.mix(FLASH, {"f": 5})]})),
	]
