@tool
class_name SFEventAnchor
extends SFVersionedResource
## Where an event (or the end of a range) sits on the timeline (docs/EVENTS.md §1).
## Bound to a key, it moves with the key; bound to a frame, it stays on that frame.

## Sentinel for [member key_id]: the anchor uses [member frame] instead of a key.
const NO_KEY: int = -1

## [member SFKey.id] of the key it follows, or [constant NO_KEY].
@export var key_id: int = NO_KEY
## Authoring frame used when [member key_id] is [constant NO_KEY].
@export var frame: int = 0
## Ticks after the key (or frame). May be negative.
@export var offset_ticks: int = 0


func get_current_version() -> int:
	return 1


static func on_key(id: int, offset: int = 0) -> SFEventAnchor:
	var anchor := SFEventAnchor.new()
	anchor.key_id = id
	anchor.offset_ticks = offset
	return anchor


static func on_frame(at_frame: int, offset: int = 0) -> SFEventAnchor:
	var anchor := SFEventAnchor.new()
	anchor.frame = at_frame
	anchor.offset_ticks = offset
	return anchor


func is_on_key() -> bool:
	return key_id != NO_KEY
