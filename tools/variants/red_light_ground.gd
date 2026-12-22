extends RefCounted
## Red's light attacks from standing on the ground (#43, Dawid 2026-12-22: every move again, about ten in a pool with
## the old v44 clips, new cool fire). No. 1 and 2 of a pool are the v44 clips; the new ones start at 3.
## They land in 7-8 ticks (v44's needed 23): the sword falls off the shoulder instead of being drawn back for long,
## and the body pays for its weight. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")

## The end of a blow ahead: long lunge, the free arm thrown back.
const LUNGE: Dictionary = {"x": 14, "h": 18, "lean": 42, "bow": -3, "head": 12, "r": [19, -3], "a": -5, "l": [-13, 1], "f": [29, 0], "b": [-13, 0]}
## Fire on the blade next to a crescent: less, so the crescent reads.
const LICK: float = 0.55
const BACK: int = 13


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_side())


static func _move(id: String, notes: String, phases: Array, effects: Array, x: float = 0.0, more: Dictionary = {}) -> Dictionary:
	return Red.stand(id, notes, phases, x, BACK, Kit.mix({"effects": effects, "fire": LICK, "trail": false}, more))


static func _slash(from: int, ticks: int, seed: int = 1, size: float = 1.0) -> Dictionary:
	return {"k": "blaze_slash", "f": from, "len": ticks, "seed": seed, "size": size}


static func _burst(at: int, size: float = 0.7, seed: int = 1) -> Dictionary:
	return {"k": "blaze_burst", "f": at, "len": 6, "size": size, "seed": seed}


static func _side() -> Array[Dictionary]:
	return [
		_move("attack_side_light_03_z_barku", "Off the shoulder: he drops under the sword, it topples over and falls through the opponent.", [
			[4, {"x": -3, "h": 21, "lean": -10, "bow": 2, "head": 22, "r": [-6, 11], "a": 140, "l": [9, -6], "f": [13, 0], "b": [-11, 0]}, "out"],
			[3, LUNGE, "hit"], [5, {"x": 17, "r": [17, -9], "a": -13}, "out"], [3, {}]], [_slash(4, 5)]),
		_move("attack_side_light_04_obrot", "Turn: he shows the opponent his back and the sword comes round after it in one flat ring.", [
			[4, {"x": -2, "h": 21, "lean": 22, "bow": -2, "head": 14, "yaw": 24, "r": [-17, -5], "a": 186, "l": [8, -10], "f": [13, 0], "b": [-9, 0]}, "out"],
			[3, {"x": 12, "h": 23, "lean": 10, "yaw": 190, "r": [-19, -1], "a": 181, "l": Red.FREE_HAND, "f": [23, 0], "b": [4, 4]}, "hit"],
			[4, {"x": 17, "h": 20, "lean": 26, "yaw": 360, "r": [-17, -4], "a": 188, "f": [31, 0], "b": [3, 0]}, "out"], [3, {}]], [_slash(4, 7, 3)]),
		_move("attack_side_light_05_lanca", "Lance: both hands, the point first, and a lance of fire leaves it.", [
			[5, {"x": -5, "h": 19, "lean": -12, "bow": 3, "head": 16, "r": [-11, -2], "a": 3, "grip": true, "g": -5, "f": [15, 0], "b": [-13, 0]}, "out"],
			[2, {"x": 14, "h": 18, "lean": 52, "bow": -4, "head": 16, "r": [19, 1], "a": 0, "f": [31, 0], "b": [-13, 0]}, "hit"],
			[5, {"x": 18, "h": 17, "ring": 2.0}, "out"], [3, {}]], [{"k": "blaze_lance", "f": 7, "len": 6, "angle": 0}]),
		_move("attack_side_light_06_glowica", "Pommel: the end of the handle into the teeth first, and off that blow the blade comes over.", [
			[2, {"x": -2, "h": 24, "lean": -4, "r": [-4, -4], "a": 160, "grip": true, "g": -5}],
			[3, {"x": 9, "h": 23, "lean": 26, "bow": -2, "head": 20, "r": [18, -4], "a": 172, "f": [22, 0], "b": [-9, 0]}, "hit"],
			[3, {"x": 11, "h": 27, "lean": -2, "bow": 2, "r": [2, 17], "a": 128}, "out"],
			[3, Kit.mix(LUNGE, {"x": 24, "f": [40, 0], "b": [-2, 0], "grip": true}), "hit"], [5, {"x": 27, "r": [17, -9], "a": -13}, "out"]],
			[_burst(5, 0.45, 2), _slash(8, 5, 4)]),
		_move("attack_side_light_07_kopniak", "Kick: he lets the blade drop in front of him and kicks it into the opponent.", [
			[4, {"x": -1, "h": 25, "lean": 2, "bow": -1, "head": 24, "r": [13, -7], "a": -58, "l": [-9, -8], "b": [-9, 0], "f": [7, 0]}],
			[3, {"x": 9, "h": 26, "lean": -20, "bow": 2, "head": 28, "r": [18, -3], "a": 6, "l": [-15, -3], "fa": [27, -2], "b": [2, 0]}, "hit"],
			[4, {"x": 12, "h": 26, "lean": -12, "a": 36, "r": [17, 5]}, "out"],
			[4, {"x": 17, "h": 21, "lean": 16, "r": [12, 6], "a": 58, "f": [29, 0], "b": [2, 0]}, "down"]], [_slash(4, 5, 5), _burst(7, 0.6, 5)]),
		_move("attack_side_light_08_fala", "Wave: a swing up from the floor, the burning crescent comes loose from the blade and flies on.", [
			[4, {"x": -4, "h": 19, "lean": 30, "bow": -3, "head": 20, "r": [-16, -5], "a": 200, "l": [10, -8], "f": [11, 0], "b": [-13, 0]}, "out"],
			[3, {"x": 12, "h": 23, "lean": 20, "bow": -1, "head": 14, "r": [18, 5], "a": 392, "l": [-14, 1], "f": [27, 0], "b": [-11, 0]}, "hit"],
			[5, {"x": 15, "h": 25, "lean": 12, "r": [13, 13], "a": 420}, "out"], [3, {}]], [{"k": "blaze_wave", "f": 4, "len": 4, "angle": 0, "seed": 6}]),
		_move("attack_side_light_09_mlynek", "Mill: the sword goes round twice from the wrist, two cuts from above, each a step further.", [
			[2, {"x": 0, "h": 25, "lean": -4, "r": [4, 10], "a": 122, "l": Red.FREE_HAND}],
			[3, {"x": 9, "h": 23, "lean": 26, "head": 16, "r": [18, 4], "a": -8, "f": [22, 0], "b": [-9, 0]}, "hit"],
			[4, {"x": 15, "h": 28, "lean": -2, "head": 22, "r": [2, 15], "a": -228}, "lin"],
			[3, Kit.mix(LUNGE, {"x": 28, "f": [44, 0], "b": [2, 0], "a": -366}), "hit"], [5, {"x": 31, "r": [17, -9], "a": -373}, "out"]],
			[_slash(2, 4, 7), _slash(9, 4, 8, 1.15)]),
		_move("attack_side_light_10_taran", "Ram: shoulder first into the opponent, the sword dragged behind, then torn up through him.", [
			[3, {"x": 2, "h": 18, "lean": 44, "bow": -4, "head": 22, "r": [-16, -8], "a": 201, "l": [8, -8], "f": [15, 0], "b": [-9, 0]}, "out"],
			[4, {"x": 25, "h": 18, "lean": 48, "bow": -4, "head": 14, "r": [-17, -7], "a": 199, "l": [9, -9], "f": [40, 0], "b": [2, 0]}, "hit"],
			[3, {"x": 32, "h": 25, "lean": 10, "bow": 1, "head": 12, "r": [16, 9], "a": 404, "l": [-13, -3], "f": [42, 0], "b": [14, 0]}, "hit"],
			[5, {"x": 34, "h": 27, "lean": 0, "r": [6, 18], "a": 440}, "out"]], [_slash(7, 4, 9), _burst(7, 0.5, 9)]),
	]
