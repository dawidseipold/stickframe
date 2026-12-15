class_name SFEventTypes
extends RefCounted
## The event types a project can use: the built-in ones plus custom [SFEventType] resources
## (docs/EVENTS.md §3, project folder `stickframe/event_types/` per docs/DATA_FORMATS.md).

const DEFAULT_DIR: String = "res://stickframe/event_types"

## Messages about custom types that were skipped (duplicate names, bad handler names).
var errors: PackedStringArray = []

var _types: Dictionary[StringName, SFEventType] = {}


func _init() -> void:
	for t in SFBuiltinEvents.get_types():
		_types[t.name] = t


## Adds every SFEventType .tres in [param dir] (not recursive). A missing folder is fine.
func load_dir(dir: String = DEFAULT_DIR) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() != "tres":
			continue
		var t: SFEventType = SFData.load_resource(dir.path_join(file)) as SFEventType
		if t == null:
			errors.append("%s is not an SFEventType" % file)
			continue
		add(t)


## Adds a custom type. Refused (and reported) when the name is empty, built in or taken, or the
## handler name isn't a plain identifier.
func add(t: SFEventType) -> bool:
	if t.name.is_empty():
		errors.append("an event type has no name")
		return false
	if _types.has(t.name):
		errors.append("event type %s already exists%s" % [t.name, " (built in)" if SFBuiltinEvents.is_builtin(t.name) else ""])
		return false
	if not t.handler_name.is_empty() and not String(t.handler_name).is_valid_identifier():
		errors.append("event type %s: handler %s is not a valid method name" % [t.name, t.handler_name])
		return false
	_types[t.name] = t
	return true


func get_type(name: StringName) -> SFEventType:
	return _types.get(name)


## Name → type, for [method SFEventResolver.resolve].
func as_dictionary() -> Dictionary:
	return _types.duplicate()
