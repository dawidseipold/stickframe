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
## Event tracks, shown as lanes on the timeline (docs/EVENTS.md). Named `event_lanes` because
## v1 files used `event_tracks` for an untyped placeholder.
@export var event_lanes: Array[SFEventTrack] = []
@export var markers: Array[SFMarker] = []
## Variables readable by events as $name (docs/EVENTS.md §3).
@export var variables: Dictionary[StringName, Variant] = {}
@export_multiline var notes: String = ""
## Id the next key added with [method add_key] gets.
@export var next_key_id: int = 1


func get_current_version() -> int:
	return 2


## Adds [param key] with a fresh [member SFKey.id] and keeps [member keys] sorted by frame.
func add_key(key: SFKey) -> SFKey:
	key.id = next_key_id
	next_key_id += 1
	keys.append(key)
	sort_keys()
	return key


## The key with [param id], or null.
func find_key(id: int) -> SFKey:
	for key in keys:
		if key != null and key.id == id:
			return key
	return null


func sort_keys() -> void:
	keys.sort_custom(func(a: SFKey, b: SFKey) -> bool: return a.frame < b.frame)


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2: keys get ids (events bind to them); typed event_lanes replace the v1 placeholder.
			for key in keys:
				if key != null and key.id == 0:
					key.id = next_key_id
					next_key_id += 1
			var old_tracks: Variant = take_legacy(&"event_tracks", [])
			if old_tracks is Array and not (old_tracks as Array).is_empty():
				push_warning("SFAnimation %s: %d untyped v1 event tracks can't be converted; kept as notes." % [id, (old_tracks as Array).size()])
				notes += "\n[v1 event tracks] " + var_to_str(old_tracks)
			return true
	return super(from)
