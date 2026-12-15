@tool
class_name SFVersionedResource
extends Resource
## Base of every Stickframe data resource (docs/DATA_FORMATS.md).
##
## Each resource stores `format_version`. Loading goes through [method SFData.load_resource], which calls
## [method upgrade]: one migration step per version (`_migrate_step(from)` turns version `from`
## into `from + 1`). Properties that the current class no longer declares are kept in
## [member legacy_properties] so a migration can read them; whatever no step consumes is reported,
## never dropped silently.

## Version of the data in this resource. New resources start at the class's current version.
## Declared default 0 so Godot always writes it to the file (it never equals the default).
@export var format_version: int = 0

## Values read from a file for properties this class no longer declares. Migrations take what
## they need with [method take_legacy]; the rest is written back on save, so nothing is lost.
var legacy_properties: Dictionary = {}

## Names of Resource's own properties; those never go to [member legacy_properties].
static var _native_properties: Dictionary = {}


func _init() -> void:
	format_version = get_current_version()


## The format version this script writes. Override in each resource; raise it by one per change
## and add the matching step to [method _migrate_step].
func get_current_version() -> int:
	return 1


## Upgrades the data in place to the current version. Returns OK, or an error when the data is
## newer than this plugin or a step is missing. Safe to call more than once.
func upgrade() -> Error:
	var current: int = get_current_version()
	if format_version > current:
		push_error("%s: data is format_version %d, this plugin reads up to %d. Update Stickframe." % [_describe(), format_version, current])
		return ERR_FILE_UNRECOGNIZED
	while format_version < current:
		var from: int = format_version
		if not _migrate_step(from):
			push_error("%s: no migration from format_version %d to %d." % [_describe(), from, from + 1])
			return ERR_UNAVAILABLE
		format_version = from + 1
	if not legacy_properties.is_empty():
		push_warning("%s: unknown properties kept but not used: %s" % [_describe(), ", ".join(PackedStringArray(legacy_properties.keys()))])
	return OK


## Removes and returns a value that the file had for a property this class no longer declares.
func take_legacy(property: StringName, fallback: Variant = null) -> Variant:
	if not legacy_properties.has(property):
		return fallback
	var value: Variant = legacy_properties[property]
	legacy_properties.erase(property)
	return value


## Migrates this resource from version [param from] to [param from] + 1. Return false when there
## is no step for [param from]. Overrides call the base for versions they don't handle.
func _migrate_step(_from: int) -> bool:
	return false


func _set(property: StringName, value: Variant) -> bool:
	if _is_native_property(property):
		return false
	legacy_properties[property] = value
	return true


func _get(property: StringName) -> Variant:
	return legacy_properties.get(property)


func _get_property_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for property: StringName in legacy_properties:
		list.append({"name": property, "type": typeof(legacy_properties[property]), "usage": PROPERTY_USAGE_STORAGE})
	return list


func _is_native_property(property: StringName) -> bool:
	if _native_properties.is_empty():
		for info in ClassDB.class_get_property_list(&"Resource"):
			_native_properties[StringName(info["name"])] = true
		_native_properties[&"script"] = true
	return _native_properties.has(property) or String(property).begins_with("metadata/")


func _describe() -> String:
	var script: Script = get_script()
	var script_name: String = "Resource"
	if script:
		script_name = script.get_global_name() if not script.get_global_name().is_empty() else script.resource_path.get_file()
	return "%s (%s)" % [script_name, resource_path if not resource_path.is_empty() else "unsaved"]
