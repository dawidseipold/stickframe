extends RefCounted
## What blue's moves out of the run share (#231): the first pose of the picked run, going on into the next stride,
## braking into the guard. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Light := preload("res://tools/variants/blue_light_ground.gd")
const Quick := preload("res://tools/variants/blue_quick_moves.gd")

## The run Dawid picked. The picked attacks (light 07, heavy 09) begin in its first drawing, the front foot
## just down, and go on at its speed.
const PICKED_RUN: String = "run_02_nizej"
## The stride the others start from.
const RUN: Dictionary = {"h": 29, "lean": 22, "bow": -2, "r": [-10, -8], "a": 8, "f": [14, 0], "b": [-17, 9]}
## Ticks of the last half stride of a light one, and of the brake of a heavy one.
const STRIDE: int = 5
const BRAKE: int = 13


## The first pose of the picked run.
static func _picked_stride() -> Dictionary:
	for run: Dictionary in Quick._runs():
		if run["id"] == PICKED_RUN:
			return run["start"]
	return RUN


## Ends in the next stride with the hips at [param x].
static func _on(id: String, notes: String, phases: Array, x: float, effects: Array = [], start: Dictionary = RUN) -> Dictionary:
	return Kit.seq(id, notes, phases, {"start": start, "back": STRIDE, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})


## Rings out sliding ([param past]: where to) and stands up into the guard at [param x].
static func _stop(id: String, notes: String, phases: Array, past: Dictionary, x: float, effects: Array = [], start: Dictionary = RUN) -> Dictionary:
	return Kit.seq(id, notes, phases + [[8, Kit.mix(past, {"ring": 3.0}), "out"], [4, {}]],
		{"start": start, "home": Kit.GUARD, "back": BRAKE, "end_x": x, "effects": effects, "ice_fade": Light.QUICK_ICE_FADE})
