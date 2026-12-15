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


func get_current_version() -> int:
	return 1
