class_name SFImpactPlan
extends RefCounted
## What [method SFImpactDirector.plan] decided for one hit: the impact frames in order and the
## hitstop and shake it suggests. Play the frames with [SFImpactView]; the game applies (or
## ignores) the hitstop and the shake.

## Impact strength 0-1 the plan was made for.
var intensity: float = 0.0
## Name of the band (or preset) used.
var band: StringName = &""
## Each: { block: StringName, ticks: int, seed: int }.
var frames: Array[Dictionary] = []
var hitstop_ticks: int = 0
var shake_amount: float = 0.0
var shake_ticks: int = 0


func get_length_ticks() -> int:
	var total: int = 0
	for f in frames:
		total += int(f[&"ticks"])
	return total


func is_empty() -> bool:
	return frames.is_empty()


## The block names in order (for logs and tests).
func get_blocks() -> PackedStringArray:
	var out := PackedStringArray()
	for f in frames:
		out.append(String(f[&"block"]))
	return out
