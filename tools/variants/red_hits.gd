extends RefCounted
## Red taking a hit (#43): light and heavy on the ground, one in the air, and his guard broken on the ground (no. 1 of
## that pool is the v44 clip groundBreak). v44 had no hits. The blow comes from the right and throws him at once, the
## sword is the last thing to follow, and the back is never hollow. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

const LICK: float = 0.55
## Folded over the blow, the arms thrown forward round it.
const FOLDED: Dictionary = {"lean": 52, "bow": -6, "head": 26, "r": [14, -8], "a": 28, "l": [16, -5]}
## The blow through the guard: the arms fly open.
const OPEN: Dictionary = {"lean": -20, "bow": -2, "head": -14, "r": [-9, 13], "a": 128, "l": [-13, 9]}


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_light() + _heavy() + _air() + _broken())


static func _feet(x: float, front: float, back: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "f": [x + front, 0], "b": [x - back, 0]}, more)


static func _hit(id: String, notes: String, phases: Array, x: float, effects: Array = [], back: int = 8) -> Dictionary:
	return Red.seq(id, notes, phases, {"start": Red.IDLE, "home": Red.IDLE, "back": back, "end_x": x, "effects": effects, "fire": LICK, "trail": false})


static func _light() -> Array[Dictionary]:
	return [
		_hit("hit_light_01_glowa", "Head: it snaps back, the shoulder goes after it, half a step, and he is back.", [
			[2, {"x": -4, "h": 26, "lean": -14, "bow": -1, "head": -26, "yaw": -25, "r": [8, -12], "a": 118, "l": [6, -14], "b": [-17, 0]}, "hit"],
			[4, _feet(-11, 13, 14, {"h": 21, "lean": 10, "bow": -4, "head": -2, "yaw": -40, "r": [2, -8], "a": 136, "l": [5, -17]}), "out"], [2, {}], [2, {"yaw": 0, "h": 24, "head": 24}, "in"]], -9),
		_hit("hit_light_02_brzuch", "Belly: he shuts over it like a knife, the sword drops off the shoulder ahead of him.", [
			[2, {"x": -6, "h": 21, "lean": 50, "bow": -6, "head": 30, "r": [13, -13], "a": 70, "l": [6, -15]}, "hit"], [5, _feet(-12, 14, 12, {"h": 19, "lean": 56, "a": 52}), "out"], [2, {}]], -10),
		_hit("hit_light_03_bark", "Shoulder: it twists him right round to the side, the free arm flies, he whips back.", [
			[2, {"x": -4, "h": 24, "lean": 8, "bow": -3, "head": 6, "yaw": -75, "r": [-2, -8], "a": 142, "l": [15, 2]}, "hit"], [4, _feet(-9, 10, 16, {"h": 20, "lean": 18, "yaw": -100, "l": [12, -10]}), "out"], [3, {"yaw": -20, "lean": 26, "bow": -5, "l": [8, -14]}, "in"]], -8),
		_hit("hit_light_04_noga", "Leg: the front one is knocked from under him, he catches himself on the bent one.", [
			[2, {"x": -2, "h": 18, "lean": 38, "bow": -5, "head": 22, "fa": [-12, 15], "l": [15, -9], "r": [3, -6], "a": 138}, "hit"], [4, {"x": -4, "h": 14, "lean": 46, "l": [14, -14]}, "out"], [3, {"x": -5, "h": 19, "f": [8, 0]}, "in"]], -4),
		_hit("hit_light_05_potkniecie", "Stumble: two quick steps back, the sword drags him along.", [
			[2, {"x": -7, "h": 24, "lean": -10, "bow": -4, "head": 12, "r": [-6, 0], "a": 162, "l": [12, 0], "fa": [12, 16]}, "hit"], [3, {"x": -17, "h": 21, "lean": 2, "f": [-4, 0], "ba": [-14, 15]}, "lin"], [3, {"x": -25, "h": 18, "lean": 24, "bow": -5, "head": 26, "l": [12, -12], "b": [-42, 0]}, "out"], [2, {}]], -22),
		_hit("hit_light_06_twardziel", "Tough: it only turns his chin, he does not step back, and slowly he looks at the one who did it.", [
			[2, {"x": -2, "h": 25, "lean": 0, "bow": -4, "head": -22, "yaw": -12, "l": [5, -17]}, "hit"], [6, {"h": 24, "lean": 8, "head": -8}, "out"], [5, {"x": 0, "lean": 14, "bow": -5, "head": 24, "yaw": 0}, "io"], [3, {}]], 0.0),
	]


static func _heavy() -> Array[Dictionary]:
	return [
		_hit("hit_heavy_01_hamuje", "Brake: folded over the blow he flies back, rams the point into the ground and brakes on it, a line burns where it went.", [
			[2, Kit.mix(FOLDED, {"x": -12, "h": 27, "fa": [16, 19], "ba": [8, 22]}), "hit"], [4, _feet(-34, 15, 12, {"h": 20, "lean": 50, "head": 14, "r": [15, -6], "a": -42, "l": [14, -3]}), "out"],
			[8, _feet(-62, 15, 17, {"h": 17, "lean": 46, "head": 10, "ring": 1.5}), "out"], [3, {}], [3, _feet(-61, 11, 14, {"h": 22, "lean": 22, "bow": -4, "r": [2, 2], "a": 88, "l": [6, -14]}), "in"]], -60, [Red.flames(5, 6, 0.55, 2), Red.flames(9, -20, 0.5, 4)]),
		_hit("hit_heavy_02_obrot", "Spun: the blow turns him twice, the sword flies round with him, he stamps it to a stop.", [
			[2, {"x": -8, "h": 26, "lean": -4, "bow": -3, "head": -8, "yaw": -80, "r": [-8, 2], "a": 160, "l": [12, 2]}, "hit"], [4, {"x": -26, "h": 28, "lean": 10, "yaw": -330, "r": [-17, -1], "a": 182, "l": [-10, 3], "fa": [8, 21], "ba": [-8, 20]}, "lin"], [5, {"x": -46, "h": 21, "lean": 24, "yaw": -640, "f": [-34, 0], "ba": [-10, 16]}, "lin"], [4, _feet(-54, 16, 18, {"h": 14, "lean": 40, "bow": -6, "head": 26, "yaw": -720, "l": [12, -12]}), "out"], [3, {}]], -52, [Red.slash(3, 11, 3, 1.1), Red.burst(13, 0.45, 2, [-40, 3])]),
		_hit("hit_heavy_03_na_kolano", "Knee: hard back, down on one knee, he holds himself up on the sword.", [
			[2, {"x": -8, "h": 26, "lean": -16, "bow": -3, "head": -20, "r": [-4, 8], "a": 134, "l": [-11, 4], "fa": [15, 17]}, "hit"], [5, {"x": -26, "h": 22, "lean": 4, "head": 6, "f": [-10, 0], "b": [-42, 0]}, "lin"],
			[3, {"x": -34, "h": 13, "lean": 36, "bow": -6, "head": 26, "R": [15, 34], "a": 270, "L": [13, 36], "f": [-23, 0], "b": [-55, 0]}, "in"], [9, {"h": 12, "lean": 40}, "out"], [5, {"h": 21, "lean": 20, "r": [4, 2], "a": 170, "l": [6, -12], "b": [-46, 0]}, "in"]], -32, [Red.burst(10, 0.45, 3, [-19, 2])]),
		_hit("hit_heavy_04_salto", "Tumble: it takes his legs away, he goes over backwards and lands on all fours, sliding.", [
			[2, Kit.mix(FOLDED, {"x": -10, "h": 30, "lean": 30, "fa": [20, 8], "ba": [16, 14], "r": [6, 2], "a": 130, "l": [12, 4]}), "hit"], [5, {"x": -34, "h": 46, "lean": 34, "flip": -190, "fa": [13, 8], "ba": [9, 12]}, "lin"], [4, {"x": -52, "h": 26, "flip": -345, "fa": [13, 17], "ba": [-4, 19]}, "lin"],
			[2, _feet(-58, 15, 18, {"h": 14, "lean": 56, "bow": -5, "head": 22, "flip": -360, "r": [-14, 2], "a": 168, "L": [18, 1]}), "lin"], [7, _feet(-72, 15, 18, {"h": 13}), "out"]], -70, [Red.slash(3, 9, 6, 1.0)]),
		_hit("hit_heavy_05_slizg", "Skid: he stays on his feet, bent over it, both boots plough back through the ground.", [
			[2, Kit.mix(FOLDED, _feet(-8, 17, 9, {"h": 20, "r": [10, -12], "a": 64, "l": [4, -14]})), "hit"], [10, _feet(-58, 17, 12, {"h": 16, "lean": 58, "head": 22}), "out"], [4, _feet(-60, 15, 14, {"h": 17, "lean": 44, "bow": -6, "head": 28}), "io"]], -58, [Red.burst(2, 0.45, 3, [4, 3]), Red.flames(6, -18, 0.45, 2)]),
		_hit("hit_heavy_06_miecz_ciagnie", "Dragged: the sword is knocked over his shoulder and its weight pulls him after it, step after step.", [
			[2, {"x": -8, "h": 26, "lean": -18, "bow": -4, "head": 0, "r": [-14, 6], "a": 164, "l": [-6, 6], "fa": [15, 17]}, "hit"], [4, {"x": -26, "h": 22, "lean": -8, "r": [-17, 0], "a": 186, "f": [-14, 0], "ba": [-15, 14]}, "lin"], [4, {"x": -42, "h": 20, "lean": 6, "a": 198, "fa": [12, 13], "b": [-56, 0], "l": [12, -2]}, "lin"], [5, _feet(-54, 15, 16, {"h": 15, "lean": 34, "bow": -6, "head": 26, "r": [-15, -5], "l": [12, -11]}), "out"], [3, {}]], -52, [Red.slash(2, 7, 4, 0.9)]),
	]


static func _air() -> Array[Dictionary]:
	var h: float = Red.AIR["h"]
	var hit := func(id: String, notes: String, phases: Array, x: float, effects: Array = []) -> Dictionary:
		return Red.seq(id, notes, phases, {"start": Red.AIR, "back": 6, "end_x": x, "effects": effects, "fire": LICK, "trail": false})
	return [
		hit.call("hit_air_01_zgiety", "Folded: he shuts round the blow and flies back with it, arms and legs trailing.", [
			[2, Kit.mix(FOLDED, {"x": -10, "a": 20, "fa": [20, 11], "ba": [14, 16]}), "hit"], [9, {"x": -50, "h": h + 7, "lean": 64, "head": 30, "r": [18, -2], "a": 4, "l": [18, 2], "fa": [25, 4], "ba": [20, 10]}, "out"], [8, {"x": -76, "h": h - 1, "lean": 36, "bow": -5, "head": 20, "r": [4, 2], "a": 96, "l": [10, -8], "fa": [13, 17], "ba": [0, 22]}]], -82),
		hit.call("hit_air_02_odchylony", "Chin: the head goes first, the body lies back in the air, the sword sails after him.", [
			[2, {"x": -8, "h": h + 3, "lean": -30, "bow": -2, "head": -16, "r": [-2, 12], "a": 112, "l": [-10, 8], "fa": [18, 16], "ba": [10, 20]}, "hit"], [9, {"x": -48, "h": h + 9, "lean": -62, "head": 10, "r": [2, 17], "a": 84, "l": [-4, 15], "fa": [23, 8], "ba": [20, 14]}, "out"], [8, {"x": -74, "h": h, "lean": -4, "bow": -4, "head": 24, "r": [-8, 3], "a": 142, "l": [8, -8], "fa": [15, 16], "ba": [2, 22]}]], -80),
		hit.call("hit_air_03_koziolek", "Tumble: one and a half times over backwards, and he finds his feet again.", [
			[2, Kit.mix(FOLDED, {"x": -10, "lean": 36, "r": [6, 4], "a": 136, "l": [8, 3], "fa": [18, 9], "ba": [13, 14]}), "hit"], [8, {"x": -48, "h": h + 8, "flip": -400, "fa": [13, 8], "ba": [9, 12]}, "lin"], [7, {"x": -76, "h": h, "flip": -720, "lean": 24}, "lin"]], -82, [Red.slash(3, 12, 6, 1.0)]),
		hit.call("hit_air_04_obrot", "Spun: it catches the shoulder and turns him twice, arms wide.", [
			[2, {"x": -8, "lean": -6, "bow": -3, "head": -10, "yaw": -80, "r": [-10, 2], "a": 166, "l": [13, 3]}, "hit"], [8, {"x": -46, "h": h + 6, "lean": 14, "yaw": -440, "r": [-18, 0], "a": 183, "l": [-14, 4], "fa": [12, 18], "ba": [-10, 18]}, "lin"], [7, {"x": -74, "h": h, "lean": 24, "yaw": -720}, "out"]], -80, [Red.slash(3, 12, 3, 1.05)]),
	]


static func _broken() -> Array[Dictionary]:
	var guard: Dictionary = Kit.mix(Red.IDLE, {"h": 18, "lean": 30, "bow": -5, "head": 16, "r": [13, -12], "a": 88, "l": [13, -8], "f": [13, 0], "b": [-21, 0]})
	var broken := func(id: String, notes: String, phases: Array, x: float, effects: Array = []) -> Dictionary:
		return Red.seq(id, notes, phases, {"start": guard, "home": Red.IDLE, "back": 10, "end_x": x, "effects": effects, "fire": LICK, "trail": false, "tail": true, "end_hold": 4})
	return [
		# The blade sinks in: what is in the ground is not drawn, the tilt shortens it by that much.
		broken.call("guard_break_02_kolano", "Knee: the arms fly open, two steps back, he rams the sword deep into the ground, sinks onto one knee and hangs on it, breathing; then he tears it out.", [
			[2, Kit.mix(OPEN, {"x": -8, "h": 26, "fa": [12, 17]}), "hit"], [4, {"x": -20, "h": 25, "lean": -8, "head": 4, "f": [-5, 0], "ba": [-14, 17], "r": [2, 17], "a": 100, "l": [1, 17]}, "lin"],
			[4, {"x": -30, "h": 19, "lean": 30, "bow": -6, "head": 24, "R": [16, 29], "a": 268, "tilt": 24, "L": [14, 32], "f": [-18, 0], "b": [-48, 0]}, "in", "stuck"], [2, {"x": -32, "h": 12.5, "lean": 44, "head": 26, "R": [17, 18], "tilt": 55, "L": [15, 21], "f": [-20, 0], "b": [-52, 0], "ring": 1.5}, "snap"],
			[13, {"h": 14, "lean": 39, "head": 22}], [13, {"h": 12, "lean": 46, "head": 30}], [5, {"x": -33, "h": 17, "lean": 26, "head": 20, "R": [14, 25], "tilt": 38, "L": [12, 28]}, "in"], [4, {"x": -31, "h": 22, "lean": 16, "r": [2, 4], "a": 172, "tilt": 0, "l": [7, -10], "b": [-44, 0]}, "snap"]], -30, [Red.burst(9, 0.85, 3, [-14, 3]), Red.flames(11, -14, 0.4, 2), Red.burst(42, 0.4, 5, [-18, 2])]),
		broken.call("guard_break_03_chwieje", "Reeling: the sword is knocked over his shoulder, he staggers after it, one leg, the other, bent double at the end.", [
			[2, Kit.mix(OPEN, {"x": -8, "h": 26, "r": [-13, 8], "a": 158, "fa": [14, 16]}), "hit"], [6, {"x": -24, "h": 23, "lean": -12, "bow": -4, "r": [-17, -1], "a": 190, "l": [10, 4], "f": [-12, 0], "ba": [-13, 16]}], [7, {"x": -38, "h": 21, "lean": 14, "yaw": -40, "l": [14, -4], "fa": [10, 15], "b": [-50, 0]}],
			[7, _feet(-46, 14, 14, {"h": 17, "lean": 50, "bow": -6, "head": 30, "yaw": 0, "r": [-10, -11], "a": 204, "l": [12, -14]}), "out"], [13, {"h": 18.5, "lean": 44, "head": 26}], [10, {"h": 17, "lean": 50, "head": 30}]], -44),
		broken.call("guard_break_04_siad", "Down: he lands on his backside, the sword beside him, shakes his head and gets up over it.", [
			[2, Kit.mix(OPEN, {"x": -8, "h": 25, "fa": [15, 16]}), "hit"], [5, {"x": -22, "h": 5, "lean": -20, "bow": -5, "head": 36, "r": [-10, -5], "a": 184, "L": [-13, 1], "fa": [23, 5], "ba": [16, 5]}, "in", "land"], [6, {"x": -26, "h": 5, "lean": -8, "head": 44}, "out"],
			[7, {"head": 24}], [7, {"head": 46}], [6, {"head": 30}], [7, {"x": -20, "h": 13, "lean": 44, "bow": -6, "head": 26, "f": [-8, 0], "b": [-34, 0], "r": [-12, -6], "a": 190, "l": [12, -12]}, "in"]], -20),
		broken.call("guard_break_05_obrot", "Spun: the blow goes through and turns him with his back to it, he catches the sword's weight low and turns back slowly.", [
			[2, Kit.mix(OPEN, {"x": -6, "h": 26, "yaw": -70, "lean": -8, "fa": [8, 20]}), "hit"], [5, _feet(-20, 14, 16, {"h": 18, "lean": 40, "bow": -6, "head": 30, "yaw": -200, "r": [-4, -11], "a": 208, "l": [12, -12]}), "out"], [13, {"h": 19.5, "lean": 36, "head": 26}], [13, {"h": 17.5, "lean": 44, "head": 30}], [8, _feet(-24, 12, 14, {"h": 20, "lean": 30, "yaw": -350, "r": [-10, -6], "a": 196})]], -24, [Red.slash(1, 7, 4, 1.0)]),
	]
