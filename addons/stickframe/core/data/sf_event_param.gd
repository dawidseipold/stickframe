@tool
class_name SFEventParam
extends SFVersionedResource
## One typed parameter of an [SFEventType] (docs/EVENTS.md §3).

enum ParamType { INT, FLOAT, BOOL, VECTOR, ENUM, STRING, RESOURCE }

@export var name: StringName
@export var type: ParamType = ParamType.FLOAT
@export var default_value: Variant
## Allowed values when [member type] is ENUM.
@export var enum_values: PackedStringArray = PackedStringArray()


func get_current_version() -> int:
	return 1
