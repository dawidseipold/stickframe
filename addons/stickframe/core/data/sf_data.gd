class_name SFData
extends RefCounted
## Loading and saving of Stickframe data resources with version upgrades (docs/DATA_FORMATS.md).


## Loads a Stickframe resource and upgrades it (and every versioned sub-resource) to the current
## format. Returns null when the file can't be read or its version can't be upgraded.
static func load_resource(path: String) -> SFVersionedResource:
	var res: SFVersionedResource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as SFVersionedResource
	if res == null:
		push_error("SFData: %s is not a Stickframe resource or can't be read." % path)
		return null
	if upgrade_tree(res) != OK:
		return null
	return res


## Saves a Stickframe resource as text. [param path] should end in .tres.
static func save_resource(res: SFVersionedResource, path: String) -> Error:
	return ResourceSaver.save(res, path)


## Upgrades [param res] and every versioned resource it holds (properties, arrays, dictionaries).
static func upgrade_tree(res: SFVersionedResource) -> Error:
	var seen: Dictionary = {}
	return _upgrade_value(res, seen)


static func _upgrade_value(value: Variant, seen: Dictionary) -> Error:
	if value is SFVersionedResource:
		var res: SFVersionedResource = value
		if seen.has(res.get_instance_id()):
			return OK
		seen[res.get_instance_id()] = true
		var err: Error = res.upgrade()
		if err != OK:
			return err
		for info in res.get_property_list():
			if int(info["usage"]) & PROPERTY_USAGE_STORAGE:
				err = _upgrade_value(res.get(info["name"]), seen)
				if err != OK:
					return err
	elif value is Array:
		for item in value:
			var err: Error = _upgrade_value(item, seen)
			if err != OK:
				return err
	elif value is Dictionary:
		for item in (value as Dictionary).values():
			var err: Error = _upgrade_value(item, seen)
			if err != OK:
				return err
	return OK
