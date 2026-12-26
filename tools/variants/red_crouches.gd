extends RefCounted
## Red crouching (#43): down out of the stance, a breath held down there (the game loops it between the markers low and
## rise), and up again. No. 1 of the pool is the v44 clip (crouch40), the new ones start at 2. His free arm hangs or
## carries weight, it never rests on the blade. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

const LICK: float = 0.55
const DOWN: int = 5
const BREATH: int = 28
const UP: int = 7


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_crouches())


static func _crouch(id: String, notes: String, low: Dictionary, effects: Array = []) -> Dictionary:
	var h: float = low["h"]
	var head: float = low["head"]
	var up: Dictionary = Red.IDLE.duplicate(true)
	up["a"] = Red.near(up["a"], low.get("a", up["a"]))
	return Red.seq(id, notes, [[DOWN, low, "out", "low"], [BREATH, {"h": h + 0.8, "head": head - 2.0, "lean": float(low["lean"]) - 1.5}], [BREATH, {"h": h, "head": head, "lean": low["lean"]}, "io", "rise"], [UP, up, "io"]],
		{"start": Red.IDLE, "back": false, "effects": effects, "fire": LICK, "trail": false})


static func _crouches() -> Array[Dictionary]:
	return [
		_crouch("crouch_02_na_barku", "On the haunches, the sword across the shoulders, the free arm hangs over the knee.",
			{"x": -1, "h": 11, "lean": 40, "bow": -6, "head": 20, "r": [7, -1], "a": 164, "l": [15, -14], "f": [12, 0], "b": [-9, 0]}),
		_crouch("crouch_03_zaczajony", "In wait: low over the front leg, the back one long, the sword drawn far back, fingers on the ground.",
			{"x": 2, "h": 14, "lean": 56, "bow": -4, "head": 16, "r": [-16, 0], "a": 178, "L": [20, 1], "f": [15, 0], "b": [-25, 0]}),
		_crouch("crouch_04_kolano", "On one knee, the point in the ground ahead of him, his weight on the handle.",
			{"x": -3, "h": 13, "lean": 30, "bow": -5, "head": 18, "R": [15, 34], "a": 270, "L": [13, 36], "f": [9, 0], "b": [-22, 0]}, [Red.burst(5, 0.35, 3, [12, 2])]),
		_crouch("crouch_05_trzy_punkty", "Three points: one leg out to the side, the fist on the ground, the sword thrown up behind him.",
			{"x": -2, "h": 10, "lean": 58, "bow": -5, "head": 14, "r": [-14, 8], "a": 142, "L": [14, 1], "f": [23, 0], "b": [-11, 0]}),
		_crouch("crouch_06_start", "Sprinter: weight on the hands, ready to go off, the sword dragged behind.",
			{"x": 4, "h": 16, "lean": 74, "bow": -4, "head": 8, "r": [-18, -9], "a": 196, "L": [22, 1], "f": [8, 0], "b": [-19, 0]}),
		_crouch("crouch_07_za_ostrzem", "Behind the slab: small, the wide blade stands in front of him like a wall.",
			{"x": -4, "h": 11, "lean": 32, "bow": -6, "head": 16, "R": [17, 12], "a": 84, "L": [15, 15], "f": [9, 0], "b": [-14, 0]}),
	]
