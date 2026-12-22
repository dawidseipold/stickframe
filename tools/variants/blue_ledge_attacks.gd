extends RefCounted
## Blue attacking out of the hang on a ledge (#231), four ways, both sides. All start in the picked hang; three end
## in the guard on the edge, one goes back into the hang. The blow goes along the top, to his right.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Walls := preload("res://tools/variants/blue_quick_walls.gd")

const TOP: float = Walls.TOP


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _attacks():
		spec["wall_x"] = Walls.WALL
		spec["wall_top"] = TOP
		out.append(spec)
		var left: Dictionary = Kit.to_left(spec)
		left["wall_x"] = -Walls.WALL
		out.append(left)
	return out


## On top of the wall with the hips at [param x], [param h] over it.
static func _on_top(x: float, h: float, front: float, back: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "h": TOP + h, "f": [x + front, TOP], "b": [x - back, TOP]}, more)


static func _guard(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(Kit.guard(x), _on_top(x, Kit.GUARD["h"], 9, 9)), more)


static func _attacks() -> Array[Dictionary]:
	var opts: Dictionary = {"start": Walls.HANG, "back": false}
	# Drawn together under the edge, and up over it, as in the picked climb.
	var under: Array = [4, {"x": -7, "h": 73, "lean": 14, "bow": -5, "head": -4, "L": [21, 112], "r": [-9, -15], "a": 96, "fa": [20.5, 4], "ba": [20.5, 16]}, "out"]
	var over: Array = [2, {"x": -10, "h": 126, "lean": 14, "bow": -2, "l": [4, 12], "r": [4, 10], "a": 74, "fa": [2, 32], "ba": [-6, 32]}, "in", "takeoff"]
	return [
		Kit.seq("ledge_attack_01_blysk", "Flash: out of the hang over the edge in a flash, and the thrust goes on out of the same motion, long and flat.", [
			under, over, [3, {"x": 18, "h": 144, "lean": 16, "bow": -5, "grip": true, "r": [-13, -4], "a": 4, "g": 14, "fa": [14, 18], "ba": [-8, 25]}, "out"],
			[2, _on_top(46, 21, 20, 25, {"lean": 38, "bow": -2, "head": -6, "r": [20, -3], "a": 0, "g": -11}), "hit", "land"], [5, {"x": 49, "ring": 2.0}, "out"], [8, _guard(46.0), "io"]],
			Kit.mix(opts, {"effects": [Kit.mix(Walls.FLASH, {"f": 4})]})),
		Kit.seq("ledge_attack_02_z_wiszenia", "Out of the hang: he pulls himself up on one arm and sweeps the spear along the top at the opponent's feet, and hangs again.", [
			[4, {"x": -7, "h": 80, "lean": 8, "bow": -5, "head": -4, "L": [21, 112], "r": [-14, 4], "a": 128, "fa": [20.5, 8], "ba": [18, 20]}, "out"],
			[3, {"x": -4, "h": 95, "lean": 22, "bow": -3, "head": -4, "L": [18, 113], "r": [15, 12], "a": 3, "fa": [17.5, 18], "ba": [12, 29]}, "hit"], [4, {"r": [17, 11], "a": 0, "ring": 1.5}, "out"],
			[5, {"h": 88, "lean": 12, "L": [18, 112], "r": [0, 14], "a": 70}, "in"], [6, Walls.HANG, "out"]], opts),
		Kit.seq("ledge_attack_03_z_gory", "From above: he shoots up over the edge, rolls over once with the spear, and it comes down on the top with all of him behind it.", [
			under, over, [4, {"x": 6, "h": 168, "lean": 22, "bow": -6, "grip": true, "flip": 90, "r": [3, 6], "a": 160, "g": 13, "fa": [14, 14], "ba": [6, 18]}, "out", "apex"],
			[4, {"x": 24, "h": 164, "flip": 300, "lean": 4, "r": [2, 18], "a": 440}, "lin"],
			[3, _on_top(40, 17, 16, 18, {"flip": 360, "lean": 40, "bow": -5, "head": 4, "r": [16, -6], "a": 352}), "hit", "land"], [6, {"ring": 3.0}, "out"], [8, _guard(39.0, {"flip": 360, "a": 370}), "io"]], opts),
		Kit.seq("ledge_attack_04_wir", "Whirl: over the edge spinning, the spear goes round him level at the full length of the arm, twice.", [
			under, over, [3, {"x": 14, "h": 146, "lean": 10, "bow": -4, "yaw": -120, "r": [16, -2], "a": 0, "l": [-12, -4], "fa": [8, 26], "ba": [-6, 28]}, "out"],
			[4, _on_top(30, 24, 11, 12, {"yaw": 0, "lean": 14, "r": [21, -5], "a": 0}), "hit", "land"], [5, _on_top(38, 21, 14, 15, {"yaw": 360, "lean": 20, "bow": -4, "r": [21, -6]}), "hit"], [4, {"ring": 2.0}, "out"], [8, _guard(38.0, {"yaw": 360}), "io"]], opts),
	]
