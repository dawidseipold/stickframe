@tool
class_name SFLocomotionSet
extends SFVersionedResource
## A character's library of locomotion cycles (#105): walk, run and later sprint, jumps, turns.
## Presets are generated for every character ([SFGaitGenerator]); a hand-made cycle replaces one.

@export var cycles: Array[SFGaitCycle] = []


func get_current_version() -> int:
	return 1


## The cycle named [param gait], or null.
func find(gait: StringName) -> SFGaitCycle:
	for c in cycles:
		if c != null and c.gait == gait:
			return c
	return null


## The cycles that fit [param speed] (m/s): the two neighbours by measured speed and how far
## between them it is ({"a", "b", "t"}). Below the slowest or above the fastest the nearest one
## alone (t = 0) and "over" says how far outside its speed the request is (1 = exactly it).
func pick(speed: float) -> Dictionary:
	var sorted: Array[SFGaitCycle] = []
	for c in cycles:
		if c != null and c.speed > 0.0:
			sorted.append(c)
	if sorted.is_empty():
		return {}
	sorted.sort_custom(func(x: SFGaitCycle, y: SFGaitCycle) -> bool: return x.speed < y.speed)
	if speed <= sorted[0].speed:
		return {&"a": sorted[0], &"b": sorted[0], &"t": 0.0, &"over": speed / sorted[0].speed}
	var last: SFGaitCycle = sorted[sorted.size() - 1]
	if speed >= last.speed:
		return {&"a": last, &"b": last, &"t": 0.0, &"over": speed / last.speed}
	for i in sorted.size() - 1:
		var a: SFGaitCycle = sorted[i]
		var b: SFGaitCycle = sorted[i + 1]
		if speed <= b.speed:
			return {&"a": a, &"b": b, &"t": (speed - a.speed) / (b.speed - a.speed), &"over": 1.0}
	return {}
