class_name SFEventBus
extends RefCounted
## Delivers animation events to game code (docs/EVENTS.md §3-4). The game connects to the
## signals, or registers a handler per event type with [method connect_handler]. Files only name
## events; game code implements them.

## A single-tick event fired, or a range started.
signal event_fired(type: StringName, payload: Dictionary, fighter: Object)
## A range ended (its last tick passed, or the animation was cancelled).
signal range_ended(type: StringName, payload: Dictionary, fighter: Object)

var _handlers: Dictionary[StringName, Array] = {}


## Calls [param handler] (type, payload, fighter) whenever an event of [param type] fires.
func connect_handler(type: StringName, handler: Callable) -> void:
	if not _handlers.has(type):
		_handlers[type] = []
	_handlers[type].append(handler)


func disconnect_handler(type: StringName, handler: Callable) -> void:
	if _handlers.has(type):
		_handlers[type].erase(handler)


func fire(event: SFGameEvent, fighter: Object) -> void:
	event_fired.emit(event.type, event.payload, fighter)
	for handler: Callable in _handlers.get(event.type, []):
		handler.call(event.type, event.payload, fighter)


func end_range(event: SFGameEvent, fighter: Object) -> void:
	range_ended.emit(event.type, event.payload, fighter)
