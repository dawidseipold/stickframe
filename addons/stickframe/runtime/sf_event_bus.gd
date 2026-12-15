class_name SFEventBus
extends RefCounted
## Delivers animation events to game code (docs/EVENTS.md §3-4). The game connects to the
## signals, registers a handler per event type with [method connect_handler], or sets
## [member handler_object], whose method named by the event type's handler is called.
## Files only name events and handlers; game code implements them.

## A single-tick event fired, or a range started.
signal event_fired(type: StringName, payload: Dictionary, fighter: Object)
## A range ended (its last tick passed, or the animation was cancelled).
signal range_ended(type: StringName, payload: Dictionary, fighter: Object)

## Game object whose methods handle events by their handler name, called as
## method(type, payload, fighter). Events whose handler it lacks are skipped quietly.
var handler_object: Object

var _handlers: Dictionary[StringName, Array] = {}


## Calls [param handler] (type, payload, fighter) whenever an event of [param type] fires.
func connect_handler(type: StringName, handler: Callable) -> void:
	if not _handlers.has(type):
		_handlers[type] = []
	_handlers[type].append(handler)


func disconnect_handler(type: StringName, handler: Callable) -> void:
	if _handlers.has(type):
		_handlers[type].erase(handler)


## Fires [param event]. [param payload] is the payload with variables filled in; null uses the
## event's own.
func fire(event: SFGameEvent, fighter: Object, payload: Variant = null) -> void:
	var data: Dictionary = payload if payload is Dictionary else event.payload
	event_fired.emit(event.type, data, fighter)
	for handler: Callable in _handlers.get(event.type, []):
		handler.call(event.type, data, fighter)
	if handler_object != null and not event.handler.is_empty() and handler_object.has_method(event.handler):
		handler_object.call(event.handler, event.type, data, fighter)


func end_range(event: SFGameEvent, fighter: Object, payload: Variant = null) -> void:
	range_ended.emit(event.type, payload if payload is Dictionary else event.payload, fighter)
