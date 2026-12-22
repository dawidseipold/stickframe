extends RefCounted
## Blue attacking out of the hang on a ledge (#231, picked by Dawid 2026-12-22), both sides: out of the picked hang into
## the guard on the edge. The blow goes along the top, to his right.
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
	]
