@tool
class_name SFEventType
extends SFVersionedResource
## A custom (or built-in) event type (docs/EVENTS.md §3). Files only name a handler; game code
## implements it.

@export var name: StringName
@export var colour: Color = Color.WHITE
@export var icon: Texture2D
@export var params: Array[SFEventParam] = []
## True for events with a start and an end (hitbox, cancel window).
@export var is_range: bool = false
## Handler method name the game connects to through SFEventBus.
@export var handler_name: StringName


func get_current_version() -> int:
	return 1
