@tool
class_name SFEventTrack
extends SFVersionedResource
## A lane of events on an animation's timeline (docs/EVENTS.md §1).

@export var name: StringName
@export var events: Array[SFEvent] = []
## A muted track is kept but not baked.
@export var muted: bool = false


func get_current_version() -> int:
	return 1
