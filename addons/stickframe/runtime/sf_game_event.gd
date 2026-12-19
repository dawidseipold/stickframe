@tool
class_name SFGameEvent
extends SFVersionedResource
## One event of a baked [SFGameAnimation], at a tick (docs/EVENTS.md). Ranges have an end tick.

## Event type name, built-in (&"phase", &"cancel_window", &"sound", ...) or custom. The game connects handlers by it.
@export var type: StringName
## Tick from the start of the animation when it fires.
@export var tick: int = 0
## Last tick of a range (inclusive); -1 for a single-tick event.
@export var end_tick: int = -1
## Typed parameters of the event type. Exact payloads are fixed by the event tracks (#27).
@export var payload: Dictionary = {}
## Method the game's handler object implements for this type (SFEventType.handler_name).
@export var handler: StringName
## A range that stays open when the animation is cancelled (docs/EVENTS.md §4).
@export var persist: bool = false


func get_current_version() -> int:
	return 1


func is_range() -> bool:
	return end_tick >= 0
