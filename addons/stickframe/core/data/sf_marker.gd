@tool
class_name SFMarker
extends SFVersionedResource
## A phase marker on an animation (in, out, air cut, return, loop, cancel window, apex...).
## docs/ANIMATION_SYSTEM.md "Clips, sequences and recipes".

## Marker type, e.g. &"in", &"out", &"air_cut", &"return", &"loop", &"cancel", &"apex".
@export var kind: StringName
@export var frame: int = 0
## Last frame for ranges (cancel windows, loops); -1 for a single frame.
@export var end_frame: int = -1
## Where on the ground it points, when its kind has a place (step proposals #54: where the foot
## should land, stage space). Zero for the others.
@export var position: Vector3 = Vector3.ZERO


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2: position (#54). Older markers have none.
			return true
	return super(from)
