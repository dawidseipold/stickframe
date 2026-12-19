@tool
class_name SFWeaponStretch
extends SFVersionedResource
## A stretch zone of a weapon (#94): a stretch along X, marked in the weapon creator, whose length
## can change (a longer handle, a blade a special attack stretches). Only the zone stretches; the
## drawing outside it keeps its shape and moves with it, away from grip A, so the hand never moves
## (docs/CHARACTER_MODEL.md "Stretch zones"). Lengths are set per character (loadout) and per key.

## Name keys and characters use to set its length ("Handle", "Blade").
@export var name: String = "Handle":
	set(value):
		name = value
		emit_changed()
## Start of the zone along X, metres in the weapon frame (the end nearer the back of the weapon).
@export var from: float = 0.0:
	set(value):
		from = value
		emit_changed()
## End of the zone along X (nearer the tip).
@export var to: float = 0.1:
	set(value):
		to = value
		emit_changed()
## Shortest length the zone may take, metres.
@export_range(0.0, 10.0, 0.001, "suffix:m") var min_length: float = 0.0:
	set(value):
		min_length = value
		emit_changed()
## Longest length the zone may take, metres.
@export_range(0.0, 10.0, 0.001, "suffix:m") var max_length: float = 1.0:
	set(value):
		max_length = value
		emit_changed()


func get_current_version() -> int:
	return 1


## The zone's length as drawn.
func get_rest_length() -> float:
	return absf(to - from)


## [param length] kept inside the limits.
func clamp_length(length: float) -> float:
	var lo: float = minf(min_length, max_length)
	var hi: float = maxf(min_length, max_length)
	return clampf(length, lo, hi)
