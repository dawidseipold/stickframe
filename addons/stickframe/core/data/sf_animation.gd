@tool
class_name SFAnimation
extends SFVersionedResource
## One clip of one character (docs/DATA_FORMATS.md §2, docs/ANIMATION_SYSTEM.md).

## Default drawings per second (docs/DATA_FORMATS.md §4).
const DEFAULT_AUTHORING_RATE: int = 24

@export var id: StringName
## Drawings per second for keys and holds. Game time is always 60 ticks/s.
@export_range(1, 60) var authoring_rate: int = DEFAULT_AUTHORING_RATE
@export var keys: Array[SFKey] = []
## Named curves (root, item angles, physics blend, exaggeration). Format fixed by #15, #17, #21.
@export var curves: Dictionary[StringName, Curve] = {}
## Layer data (physics, exaggeration, overrides, draw order). Format fixed by #17, #21.
@export var layers: Dictionary[StringName, Variant] = {}
## Event tracks. Format fixed by the event tracks issue (#27).
@export var event_tracks: Array[Dictionary] = []
@export var markers: Array[SFMarker] = []
## Variables readable by events as $name (docs/EVENTS.md §3).
@export var variables: Dictionary[StringName, Variant] = {}
@export_multiline var notes: String = ""


func get_current_version() -> int:
	return 1
