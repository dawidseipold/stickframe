extends RefCounted
## Blue's light attacks from standing on the ground (#231, Dawid 2026-12-22: "very dynamic and fast",
## ice and lightning lighter than in skills and not in every move): ten thrusts or cuts straight ahead, ten
## diagonally up, ten straight up. Each comes twice: "<id>" to the right and "<id>_lewo" to the
## left, the same motion turned round, so the spear stays in his right hand (Kit "left").
## Every blow lands 1-2 drawings after a short, deep wind-up and the whole body travels with it.
## Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")

## Ticks from the last pose back to the guard.
const BACK: int = 9
## Small ice of a light blow: up at once, gone at once.
const QUICK_ICE: Dictionary = {"grow_ticks": 3, "hold_ticks": 0, "crack_ticks": 6, "clear_ticks": 8, "mist": 0.4,
	"push": SFIceSettings.Push.SIDE, "front_speed": 40.0, "tail_ticks": 42, "air_fade_ticks": 10}
## Ticks at the end of that ice when only dust is left.
const QUICK_ICE_FADE: int = 10
## A short line of it behind a slide.
const SHORT_WAVE: Dictionary = {"steps": 5}
## Coiled on the back leg, the spear drawn back along its line.
const COIL: Dictionary = {"x": -7, "h": 20, "lean": 12, "bow": -3, "head": 0, "f": [9, 0], "b": [-20, 0], "r": [-16, -7], "a": 2, "g": 15}
## A flat, long lunge.
const LUNGE: Dictionary = {"x": 22, "h": 18, "lean": 38, "bow": -3, "head": -10, "f": [41, 0], "b": [-8, 0], "r": [18, -1], "a": 0, "g": 12}
## Body and spear in one line at forty-five degrees.
const RISE: Dictionary = {"x": 8, "h": 32, "lean": 22, "bow": 1, "head": -14, "f": [17, 0], "b": [-7, 1], "r": [16, 13], "a": 46, "g": 12}
## Stretched under a spear that points straight up.
const REACH: Dictionary = {"x": 1, "h": 32.6, "lean": -4, "bow": 2, "head": -10, "f": [7, 0], "b": [-6, 1], "r": [5, 21], "a": 90, "g": 12}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in _side() + _diagonal() + _up():
		out.append(spec)
		out.append(Kit.to_left(spec))
	return out


static func _move(id: String, notes: String, phases: Array, effects: Array = [], more: Dictionary = {}) -> Dictionary:
	return Kit.seq(id, notes, phases, Kit.mix({"back": BACK, "effects": effects, "ice_fade": QUICK_ICE_FADE}, more))


static func _bolt(at: int, size: float = 0.6, seed: int = 1) -> Dictionary:
	return {"k": "bolt_fist", "f": at, "len": 6, "size": size, "seed": seed}


static func _charge(from: int, ticks: int) -> Dictionary:
	return {"k": "bolt_weapon", "f": from, "len": ticks, "size": 0.7, "amount": 0.75}


static func _ice(kind: String, at: int, place: Dictionary, size: float, seed: int = 1) -> Dictionary:
	var effect: Dictionary = Kit.mix({"k": kind, "f": at, "size": size, "seed": seed}, place)
	effect["s"] = Kit.mix(QUICK_ICE, place.get("s", {}))
	return effect


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_side_light_01_igla", "Needle: he drops into a coil and shoots out flat, one hand letting the shaft run to its end.", [
			[5, COIL, "out"],
			[2, Kit.mix(LUNGE, {"x": 26, "f": [46, 0], "b": [-5, 0], "r": [21, 1], "l": [-16, -4], "lean": 42}), "hit"],
			[4, {"x": 29, "ring": 2.0}, "out"], [3, {}]],
			[_bolt(7, 0.65)]),
		_move("attack_side_light_02_trojzab", "Trident: high, low, middle, a step deeper with every stab.", [
			[4, Kit.mix(COIL, {"h": 24}), "out"],
			[2, {"x": 6, "h": 27, "lean": 18, "r": [18, 3], "a": 10, "f": [21, 0], "b": [-13, 0]}, "hit"],
			[3, {"x": 7, "h": 23, "lean": 10, "r": [-12, -8], "a": -8}, "out"],
			[2, {"x": 16, "h": 18, "lean": 32, "r": [18, -4], "a": -12, "f": [33, 0], "b": [-4, 0]}, "hit"],
			[3, {"x": 17, "h": 22, "lean": 12, "r": [-14, -6], "a": 2, "b": [2, 0]}, "out"],
			[2, Kit.mix(LUNGE, {"x": 34, "f": [54, 0], "b": [4, 0], "r": [20, 0]}), "hit"],
			[5, {"x": 37, "ring": 2.0}, "out"]]),
		_move("attack_side_light_03_wir", "Whirl: a low full turn, the point cuts level across, and the second turn ends in the thrust.", [
			[4, Kit.mix(COIL, {"yaw": -50}), "out"],
			[7, {"x": 10, "h": 19, "lean": 16, "r": [13, -8], "a": 0, "yaw": 360, "f": [24, 0], "b": [-8, 0]}, "in"],
			[3, {"yaw": 400, "r": [-10, -7], "h": 21}, "out"],
			[5, Kit.mix(LUNGE, {"x": 27, "yaw": 720, "f": [46, 0], "b": [-3, 0]}), "hit"],
			[5, {"x": 30, "ring": 2.0}, "out"]], [], {"markers": {}}),
		_move("attack_side_light_04_wslizg", "Slide: down on one knee, he slides in under the guard and stabs at the end of the slide.", [
			[4, Kit.mix(COIL, {"h": 22, "lean": 20}), "out"],
			[7, {"x": 26, "h": 15, "lean": -4, "bow": 1, "f": [52, 0], "b": [10, 0], "r": [-13, -6], "a": 4}, "out"],
			[2, {"x": 36, "h": 15, "lean": 30, "bow": -3, "f": [61, 0], "b": [18, 0], "r": [19, 2], "a": 6}, "hit"],
			[5, {"x": 40, "f": [64, 0], "b": [21, 0], "ring": 2.0}, "out"]],
			[_ice("ice_wave", 6, {"to": [30, 0], "reach": 0.5, "s": SHORT_WAVE}, 0.24, 3)], {"back": 11}),
		_move("attack_side_light_05_mlynek", "Windmill: the butt end hits first, the spear rolls back over the top and the blade follows from above.", [
			[4, {"x": -3, "h": 25, "lean": -4, "r": [-2, 0], "a": 70, "g": 10, "b": [-14, 0]}, "out"],
			[3, {"x": 9, "h": 23, "lean": 24, "bow": -2, "r": [17, -3], "a": 182, "f": [25, 0], "b": [-11, 0]}, "hit"],
			[4, {"x": 13, "h": 31, "lean": -4, "r": [3, 14], "a": 96, "g": 9}, "out"],
			[3, {"x": 24, "h": 18, "lean": 36, "bow": -3, "r": [18, -4], "a": -8, "g": 13, "f": [43, 0], "b": [-4, 0]}, "hit"],
			[5, {"x": 27, "ring": 2.5}, "out"]]),
		_move("attack_side_light_06_strzala", "Arrow: he leaves the ground, body and spear one flat line.", [
			[5, Kit.mix(COIL, {"h": 17, "lean": 24}), "out"],
			[2, {"x": 10, "h": 32, "lean": 48, "r": [-6, -4], "a": 2, "fa": [16, 14], "ba": [-22, 20]}, "in"],
			[2, {"x": 34, "h": 35, "lean": 66, "head": -34, "r": [20, 6], "a": -3, "fa": [-14, 13], "ba": [-29, 6]}, "hit"],
			[5, {"x": 48, "h": 32, "ring": 1.5}, "out"],
			[4, {"x": 53, "h": 19, "lean": 28, "head": 0, "r": [8, -6], "a": 6, "f": [68, 0], "b": [36, 0]}, "in"]],
			[_charge(7, 6), _bolt(9, 0.6, 3)], {"back": 12}),
		_move("attack_side_light_07_krzyz", "Cross: a cut down, a cut back up through it, and a stab where they meet.", [
			[4, {"x": -3, "h": 28, "lean": -12, "bow": 2, "r": [-5, 12], "a": 112, "g": 11, "b": [-13, 0]}, "out"],
			[3, {"x": 8, "h": 21, "lean": 28, "bow": -3, "r": [16, -8], "a": -22, "f": [25, 0], "b": [-10, 0]}, "hit"],
			[2, {"h": 20, "a": -28}, "out"],
			[3, {"x": 14, "h": 29, "lean": -4, "bow": 1, "r": [14, 9], "a": 62, "f": [27, 0], "b": [-2, 0]}, "hit"],
			[3, {"x": 14, "h": 23, "lean": 10, "r": [-13, -5], "a": 6}, "out"],
			[2, Kit.mix(LUNGE, {"x": 30, "f": [49, 0], "b": [1, 0]}), "hit"],
			[5, {"x": 33, "ring": 2.0}, "out"]],
			[_charge(4, 16)]),
		_move("attack_side_light_08_salto", "Somersault: he rolls over the spear in the air and the blade comes down with him; ice jumps up where it lands.", [
			[4, Kit.mix(COIL, {"h": 18, "lean": 22}), "out"],
			[4, {"x": 12, "h": 44, "lean": 26, "bow": -5, "r": [8, 4], "a": 240, "flip": 130, "fa": [13, 13], "ba": [6, 17]}, "up"],
			[5, {"x": 28, "h": 38, "lean": 20, "r": [12, 8], "a": 430, "flip": 330}, "lin"],
			[3, {"x": 36, "h": 19, "lean": 34, "bow": -4, "r": [18, -4], "a": 338, "flip": 360, "f": [54, 0], "b": [14, 0]}, "hit"],
			[5, {"x": 38, "h": 18, "ring": 2.5}, "out"]],
			[_ice("ice_spike", 16, {"to": [92, 0]}, 0.4, 2)], {"back": 12}),
		_move("attack_side_light_09_blysk", "Flash: gone from his place, a bolt left hanging where he ran, the point already through; he springs straight back.", [
			[6, Kit.mix(COIL, {"h": 16, "lean": 30, "f": [12, 0], "b": [-24, 0], "r": [-17, -5]}), "out"],
			[3, Kit.mix(LUNGE, {"x": 62, "h": 17, "lean": 46, "f": [82, 0], "b": [30, 0], "r": [20, 2]}), "hit"],
			[5, {"x": 66, "ring": 2.0}, "out"],
			[4, {"x": 42, "h": 36, "lean": 14, "head": 0, "r": [0, -6], "a": 6, "fa": [14, 20], "ba": [-4, 26]}, "up"],
			[4, {"x": 14, "h": 34}, "lin"],
			[3, {"x": 2, "h": 22, "lean": 16, "f": [13, 0], "b": [-14, 0], "r": [-6, -9]}, "in"]],
			[{"k": "bolt_dash", "f": 6, "len": 4, "size": 0.8}, _bolt(9, 0.7, 5)], {"back": 7}),
		_move("attack_side_light_10_traba", "Tornado: two steps, two turns, the spear out at full length; the last pass is a stop on the point.", [
			[4, Kit.mix(COIL, {"yaw": -40, "h": 23}), "out"],
			[5, {"x": 6, "h": 27, "lean": 10, "r": [16, -3], "a": 6, "yaw": 360, "f": [20, 0], "b": [-6, 0]}, "hit"],
			[5, {"x": 18, "h": 24, "r": [18, -2], "a": -4, "yaw": 720, "f": [32, 0], "b": [6, 0]}, "hit"],
			[5, Kit.mix(LUNGE, {"x": 32, "h": 17, "a": -4, "yaw": 1080, "f": [52, 0], "b": [4, 0], "r": [20, 0]}), "hit"],
			[5, {"x": 35, "ring": 2.5}, "out"]],
			[_ice("ice_crystal", 16, {"air": [101, 32]}, 0.3, 4)]),
	]


static func _diagonal() -> Array[Dictionary]:
	return [
		_move("attack_diag_light_01_sprezyna", "Spring: from a deep crouch the whole line snaps open and lifts him off the ground.", [
			[5, {"x": -3, "h": 14, "lean": 30, "bow": -5, "r": [-15, -5], "a": 34, "f": [11, 0], "b": [-13, 0]}, "out"],
			[2, Kit.mix(RISE, {"x": 12, "h": 41, "lean": 34, "r": [17, 14], "fa": [-3, 33], "ba": [-17, 28]}), "hit"],
			[4, {"x": 16, "h": 46, "ring": 1.5}, "out"],
			[4, {"x": 18, "h": 21, "lean": 20, "r": [6, -5], "a": 24, "f": [28, 0], "b": [4, 0]}, "down"]],
			[_bolt(7, 0.7, 2)]),
		_move("attack_diag_light_02_rozdarcie", "Rip: the point starts low at the ground, tears up past the target and falls back into a stab.", [
			[5, {"x": -5, "h": 20, "lean": 24, "bow": -4, "r": [2, -13], "a": -24, "g": 10, "b": [-19, 0], "f": [9, 0]}, "out"],
			[4, {"x": 9, "h": 32, "lean": -10, "bow": 3, "r": [13, 12], "a": 72, "f": [20, 0], "b": [-8, 0]}, "hit"],
			[3, {"x": 9, "h": 26, "lean": 6, "r": [-10, -8], "a": 42}, "out"],
			[2, Kit.mix(RISE, {"x": 19, "f": [30, 0], "b": [1, 1]}), "hit"],
			[5, {"ring": 2.0}, "out"]]),
		_move("attack_diag_light_03_spirala", "Spiral: one rising turn, the stab leaves it upwards.", [
			[4, Kit.mix(COIL, {"yaw": -50, "h": 16, "a": -4}), "out"],
			[6, {"x": 6, "h": 25, "lean": 12, "r": [14, 0], "a": 18, "yaw": 300, "f": [18, 0], "b": [-8, 0]}, "in"],
			[3, Kit.mix(RISE, {"x": 14, "h": 38, "yaw": 360, "fa": [2, 33], "ba": [-15, 29], "lean": 30}), "hit"],
			[4, {"h": 40, "ring": 1.5}, "out"],
			[4, {"x": 16, "h": 22, "lean": 16, "r": [4, -6], "a": 20, "f": [27, 0], "b": [3, 0]}, "down"]],
			[_ice("ice_crystal", 10, {"air": [77, 104]}, 0.3, 6)]),
		_move("attack_diag_light_04_kolec", "Hook: the butt cracks up under the chin, the spear spins round his hand, the blade finishes.", [
			[4, {"x": -2, "h": 19, "lean": 22, "bow": -3, "r": [2, -12], "a": 118, "g": 10, "b": [-15, 0]}, "out"],
			[3, {"x": 9, "h": 31, "lean": 4, "r": [17, 10], "a": 226, "f": [21, 0], "b": [-7, 0]}, "hit"],
			[5, {"x": 11, "h": 25, "lean": 6, "r": [-4, 0], "a": 390, "g": 9}, "in"],
			[2, Kit.mix(RISE, {"x": 20, "f": [31, 0], "b": [3, 1], "a": 406}), "hit"],
			[5, {"ring": 2.0}, "out"]]),
		_move("attack_diag_light_05_wachlarz", "Fan: four stabs in a third of a second, each a little higher.", [
			[4, Kit.mix(COIL, {"h": 21, "a": 24}), "out"],
			[2, {"x": 5, "h": 26, "lean": 20, "r": [18, 1], "a": 20, "f": [20, 0], "b": [-13, 0]}, "hit"],
			[2, {"x": 6, "r": [-8, -7], "lean": 8, "a": 30}],
			[2, {"x": 9, "h": 28, "lean": 18, "r": [18, 6], "a": 34}, "hit"],
			[2, {"x": 10, "r": [-8, -7], "lean": 6, "a": 42}],
			[2, {"x": 13, "h": 30, "lean": 16, "r": [16, 11], "a": 47, "f": [25, 0], "b": [-6, 0]}, "hit"],
			[3, {"x": 13, "h": 25, "r": [-10, -8], "lean": 4, "a": 52}],
			[2, Kit.mix(RISE, {"x": 18, "h": 32.4, "a": 60, "r": [13, 16], "f": [27, 0], "b": [3, 1]}), "hit"],
			[5, {"ring": 2.0}, "out"]],
			[_charge(4, 17), _bolt(19, 0.5, 4)]),
		_move("attack_diag_light_06_salto", "Backflip: the blade swings up in front as he throws himself over backwards.", [
			[4, {"x": -2, "h": 17, "lean": 28, "bow": -4, "r": [6, -13], "a": -14, "g": 11, "b": [-13, 0]}, "out"],
			[3, {"x": 5, "h": 40, "lean": -14, "bow": 4, "head": -10, "r": [14, 10], "a": 58, "fa": [12, 27], "ba": [-4, 32], "flip": -20}, "hit"],
			[5, {"x": -4, "h": 53, "flip": -200, "fa": [15, 14], "ba": [8, 18], "r": [10, 2], "a": -90}, "out"],
			[5, {"x": -14, "h": 38, "flip": -345, "lean": 10, "bow": -2, "fa": [10, 24], "ba": [-4, 28], "a": -315}, "lin"],
			[3, {"x": -15, "h": 19, "flip": -360, "lean": 24, "head": 0, "f": [-1, 0], "b": [-30, 0], "r": [2, -9], "a": -352}, "in"]],
			[_ice("ice_spike", 7, {"to": [44, 0]}, 0.42, 5)]),
		_move("attack_diag_light_07_z_kolana", "From the knee: he slides in low and the point climbs out of the slide.", [
			[4, Kit.mix(COIL, {"h": 20, "lean": 24, "a": 10}), "out"],
			[6, {"x": 20, "h": 15, "lean": 10, "bow": -2, "f": [44, 0], "b": [5, 0], "r": [-14, -8], "a": 34}, "out"],
			[2, {"x": 27, "h": 17, "lean": 14, "bow": 2, "head": -14, "f": [48, 0], "b": [6, 0], "r": [15, 16], "a": 48}, "hit"],
			[5, {"x": 30, "ring": 2.0}, "out"]],
			[_ice("ice_wave", 5, {"to": [24, 0], "reach": 0.5, "s": SHORT_WAVE}, 0.24, 7)]),
		_move("attack_diag_light_08_wyskok", "Leap: he runs up the line of his own spear.", [
			[5, Kit.mix(COIL, {"h": 15, "lean": 30, "a": 40, "r": [-14, -8]}), "out"],
			[3, {"x": 16, "h": 44, "lean": 38, "head": -20, "r": [-4, 0], "a": 44, "fa": [15, 16], "ba": [-16, 28]}, "up"],
			[2, {"x": 28, "h": 58, "lean": 42, "r": [16, 15], "a": 45, "fa": [-8, 31], "ba": [-22, 23]}, "hit"],
			[5, {"x": 36, "h": 61, "ring": 1.5}, "out"],
			[6, {"x": 42, "h": 22, "lean": 20, "head": 0, "r": [2, -8], "a": 14, "f": [54, 0], "b": [28, 0]}, "down"]],
			[_charge(8, 7), _bolt(10, 0.7, 6)], {"back": 12}),
		_move("attack_diag_light_09_smiglo", "Propeller: the spear spins in front of him as he walks in, and stops dead on the diagonal.", [
			[4, {"x": -3, "h": 25, "lean": 2, "r": [6, -2], "a": 70, "g": 8, "b": [-14, 0]}, "out"],
			[4, {"x": 5, "h": 26, "lean": 10, "r": [14, 2], "a": -140, "f": [19, 0], "b": [-9, 0]}, "in"],
			[4, {"x": 11, "h": 27, "r": [15, 3], "a": -400, "f": [23, 0], "b": [-1, 0]}, "hit"],
			[3, {"x": 13, "h": 23, "lean": 8, "r": [-10, -8], "a": -680, "g": 12}, "lin"],
			[2, Kit.mix(RISE, {"x": 23, "f": [34, 0], "b": [5, 1], "a": -674}), "hit"],
			[5, {"ring": 2.0}, "out"]]),
		_move("attack_diag_light_10_zryw", "Lash: one hand throws the whole length up at the target and catches it again.", [
			[5, {"x": -6, "h": 18, "lean": 6, "bow": -2, "r": [-17, -9], "a": 26, "g": 16, "f": [9, 0], "b": [-20, 0]}, "out"],
			[2, Kit.mix(RISE, {"x": 16, "h": 30, "lean": 36, "r": [18, 14], "a": 42, "l": [-17, -8], "f": [31, 0], "b": [-8, 0]}), "hit"],
			[4, {"x": 18, "ring": 2.5}, "out"],
			[4, {"x": 12, "h": 28, "lean": 8, "r": [6, 2], "a": 80, "grip": true, "g": 10, "f": [25, 0], "b": [-3, 0]}, "in"]],
			[_ice("ice_crystal", 4, {"air": [88, 92]}, 0.34, 8)]),
	]


static func _up() -> Array[Dictionary]:
	return [
		_move("attack_up_light_01_wystrzal", "Shot: a deep crouch and he is in the air under his own spear.", [
			[5, {"x": 0, "h": 13, "lean": 26, "bow": -5, "r": [8, -8], "a": 84, "g": 11, "f": [10, 0], "b": [-11, 0]}, "out"],
			[2, Kit.mix(REACH, {"h": 46, "fa": [3, 33], "ba": [-5, 32]}), "hit"],
			[4, {"h": 54, "ring": 1.5}, "out"],
			[5, {"h": 20, "lean": 16, "bow": -2, "head": 0, "r": [6, 0], "a": 74, "f": [10, 0], "b": [-10, 0]}, "down"]],
			[_bolt(7, 0.7, 2)]),
		_move("attack_up_light_02_teczka", "Rainbow: the blade travels from the ground in front to the ground behind, straight over his head.", [
			[4, {"x": -2, "h": 19, "lean": 26, "bow": -4, "r": [11, -10], "a": -16, "g": 10, "b": [-15, 0]}, "out"],
			[4, {"x": 3, "h": 32, "lean": -10, "bow": 3, "head": -8, "r": [4, 20], "a": 104, "f": [12, 0], "b": [-8, 0]}, "hit"],
			[3, {"x": 1, "h": 29, "lean": -20, "r": [-10, 15], "a": 168}, "out"],
			[3, {"x": 1, "h": 32.4, "lean": -4, "r": [5, 21], "a": 84, "g": 12}, "hit"],
			[4, {"ring": 2.0}, "out"]]),
		_move("attack_up_light_03_sruba", "Screw: he drills up, two turns round the shaft.", [
			[4, {"x": 0, "h": 14, "lean": 20, "bow": -4, "r": [7, -7], "a": 86, "g": 11, "yaw": -60, "f": [9, 0], "b": [-10, 0]}, "out"],
			[4, Kit.mix(REACH, {"h": 46, "yaw": 360, "fa": [4, 32], "ba": [-5, 31]}), "hit"],
			[6, {"h": 58, "yaw": 720}, "out"],
			[5, {"h": 21, "lean": 14, "bow": -2, "head": 0, "r": [6, 0], "a": 74, "f": [10, 0], "b": [-10, 0]}, "down"]],
			[_ice("ice_crystal", 6, {"air": [6, 142]}, 0.28, 3)]),
		_move("attack_up_light_04_smiglo", "Rotor: the spear whirls level above his head, three turns, everything above him is cut.", [
			[4, {"x": 0, "h": 21, "lean": 12, "bow": -2, "r": [8, 2], "a": 14, "yaw": -70, "g": 9, "b": [-13, 0]}, "out"],
			[4, {"h": 32, "lean": -2, "head": -8, "r": [4, 21], "a": 8, "yaw": 300, "f": [8, 0], "b": [-8, 0]}, "hit"],
			[4, {"h": 32.4, "yaw": 660}, "lin"], [4, {"yaw": 1020}, "lin"],
			[3, {"yaw": 1080, "h": 31, "r": [5, 20], "a": 24, "ring": 2.0}, "out"]],
			[_charge(4, 14)]),
		_move("attack_up_light_05_seria", "Burst: five stabs at the sky, hands too quick to follow, up on his toes for the last.", [
			[4, {"x": 0, "h": 20, "lean": 14, "bow": -3, "r": [7, -8], "a": 78, "g": 12, "b": [-12, 0]}, "out"],
			[2, {"h": 30, "lean": -2, "head": -8, "r": [9, 17], "a": 76}, "hit"], [2, {"h": 27, "r": [6, -2], "a": 88}],
			[2, {"h": 31, "r": [4, 19], "a": 98}, "hit"], [2, {"h": 27, "r": [6, -2], "a": 88}],
			[2, {"h": 31, "r": [8, 18], "a": 82}, "hit"], [2, {"h": 27, "r": [6, -2], "a": 90}],
			[2, {"h": 31, "r": [4, 19], "a": 95}, "hit"], [3, {"h": 22, "lean": 6, "r": [7, -6], "a": 88}, "out"],
			[2, Kit.mix(REACH, {"h": 39, "fa": [3, 33], "ba": [-5, 31]}), "hit"],
			[3, {"h": 41, "ring": 1.5}, "out"], [3, {"h": 25, "lean": 8, "head": 0, "f": [9, 0], "b": [-9, 0], "r": [6, 2], "a": 78}, "down"]]),
		_move("attack_up_light_06_salto", "Moon kick: a backflip on the spot, the blade draws the whole circle.", [
			[4, {"x": 0, "h": 16, "lean": 24, "bow": -4, "r": [10, -10], "a": 4, "g": 10, "f": [10, 0], "b": [-12, 0]}, "out"],
			[3, {"x": 2, "h": 42, "lean": -8, "bow": 3, "r": [8, 18], "a": 74, "flip": -20, "fa": [6, 31], "ba": [-4, 32]}, "hit"],
			[6, {"x": -2, "h": 58, "flip": -200, "fa": [14, 14], "ba": [8, 18], "a": -30}, "out"],
			[5, {"x": -4, "h": 42, "flip": -345, "lean": 8, "bow": -2, "a": -285, "r": [10, 4], "fa": [9, 25], "ba": [-5, 28]}, "lin"],
			[3, {"x": -4, "h": 20, "flip": -360, "lean": 22, "r": [4, -8], "a": -348, "f": [7, 0], "b": [-16, 0]}, "in"]],
			[_charge(4, 10)]),
		_move("attack_up_light_07_kolana", "Spire: he drops to one knee, the spear goes up and ice stands up round it.", [
			[4, {"x": 0, "h": 29, "lean": -8, "r": [4, 6], "a": 76, "g": 12, "bow": 2}, "out"],
			[3, {"x": 2, "h": 15, "lean": 16, "bow": -4, "r": [8, -7], "a": 88, "f": [18, 0], "b": [-16, 0]}, "in"],
			[2, {"x": 2, "h": 19, "lean": -6, "bow": 2, "head": -12, "r": [5, 21], "a": 90, "f": [18, 0], "b": [-13, 0]}, "hit"],
			[6, {"h": 20, "ring": 2.0}, "out"]],
			[_ice("ice_nova", 8, {"spot": [2, 0]}, 0.42, 2)]),
		_move("attack_up_light_08_podrzut", "Toss: the spear flies up on its own, turns once, and is back in his hands before he lands.", [
			[4, {"x": 0, "h": 16, "lean": 18, "bow": -4, "r": [8, -8], "a": 82, "g": 11, "b": [-12, 0]}, "out"],
			[2, Kit.mix(REACH, {"h": 32.6}), "hit"],
			[4, {"W": [6, 122], "a": 260, "r": [6, 19], "l": [9, 14], "h": 38, "fa": [4, 32], "ba": [-6, 31]}, "out"],
			[4, {"W": [6, 104], "a": 450, "h": 46}, "in"],
			[2, {"hold": true, "grip": true, "r": [5, 21], "a": 450, "h": 48}, "hit"],
			[5, {"h": 20, "lean": 14, "bow": -2, "head": 0, "r": [6, 0], "a": 436, "f": [10, 0], "b": [-10, 0]}, "down"]],
			[_bolt(6, 0.5, 2), _bolt(16, 0.7, 5)]),
		_move("attack_up_light_09_nozyce", "Scissors: a cut up to the left, a cut up to the right, and the point goes through the middle.", [
			[3, {"x": -1, "h": 21, "lean": 16, "bow": -3, "r": [10, -6], "a": 0, "g": 10, "b": [-14, 0]}, "out"],
			[3, {"x": 1, "h": 31, "lean": -10, "bow": 2, "head": -6, "r": [0, 19], "a": 132}, "hit"],
			[2, {"a": 148, "h": 29}, "out"],
			[3, {"x": 3, "h": 31, "lean": 4, "r": [10, 16], "a": 44}, "hit"],
			[3, {"x": 1, "h": 22, "lean": 8, "bow": -3, "r": [7, -6], "a": 84, "g": 12}, "out"],
			[2, Kit.mix(REACH, {"h": 40, "fa": [3, 33], "ba": [-5, 31]}), "hit"],
			[3, {"h": 43, "ring": 1.5}, "out"], [4, {"h": 23, "lean": 10, "head": 0, "f": [9, 0], "b": [-9, 0], "r": [6, 0], "a": 76}, "down"]]),
		_move("attack_up_light_10_tyczka", "Whip: the spear whirls all the way round over his hands, comes up under the target and the butt follows.", [
			[3, {"x": -2, "h": 28, "lean": -6, "bow": 1, "r": [2, 15], "a": 150, "g": 9, "b": [-13, 0]}, "out"],
			[5, {"x": 1, "h": 32, "lean": -8, "bow": 3, "head": -8, "r": [6, 20], "a": -266, "f": [9, 0], "b": [-8, 0]}, "hit"],
			[4, {"h": 27, "lean": 2, "r": [9, 8], "a": -400, "g": 9}, "in"],
			[3, {"x": 2, "h": 36, "lean": -6, "r": [7, 21], "a": -452, "fa": [3, 33], "ba": [-6, 31]}, "hit"],
			[3, {"h": 38, "ring": 1.5}, "out"], [4, {"h": 24, "lean": 10, "bow": -1, "head": 0, "f": [9, 0], "b": [-9, 0], "r": [4, 2], "a": -400}, "down"]],
			[_ice("ice_crystal", 5, {"air": [8, 118]}, 0.28, 9)]),
	]
