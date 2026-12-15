@tool
class_name SFEvent
extends SFVersionedResource
## One authored event on an event track (docs/EVENTS.md §1): a marker, or a range when it has
## an [member end]. The bake turns it into an [SFGameEvent] with tick times.

## Built-in or custom event type name (see [SFBuiltinEvents]).
@export var type: StringName
@export var start: SFEventAnchor
## End of a range (inclusive). Null for a single-tick event.
@export var end: SFEventAnchor
## Values for the type's parameters. Missing ones take the type's defaults at bake.
@export var payload: Dictionary = {}
## Bone or item point the event follows (hitbox on the sword, FX at the weapon tip).
@export var bone: StringName
## A range that stays open when the animation is cancelled (docs/EVENTS.md §4).
@export var persist: bool = false


func get_current_version() -> int:
	return 1


func is_range() -> bool:
	return end != null
