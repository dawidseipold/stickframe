class_name SFVariables
extends RefCounted
## Variables in event payloads (docs/EVENTS.md §3). A payload value written as "$name" reads the
## variable `name` when the event fires; the game can override variables at runtime.
## Values are only looked up, never evaluated: no code runs from animation files.

const PREFIX: String = "$"


## Copy of [param payload] with every "$name" string (also inside arrays and dictionaries)
## replaced by [param variables][name]. Unknown names stay as written and are listed in
## [param missing] when given.
static func substitute(payload: Variant, variables: Dictionary, missing: PackedStringArray = PackedStringArray()) -> Variant:
	if payload is String or payload is StringName:
		var text: String = payload
		if text.begins_with(PREFIX) and text.length() > PREFIX.length():
			var name := StringName(text.substr(PREFIX.length()))
			if variables.has(name):
				return variables[name]
			missing.append(String(name))
		return payload
	if payload is Array:
		var out: Array = []
		for item in payload:
			out.append(substitute(item, variables, missing))
		return out
	if payload is Dictionary:
		var out: Dictionary = {}
		for key in payload:
			out[key] = substitute(payload[key], variables, missing)
		return out
	return payload


## Variables of [param character] overridden by those of [param animation] (either may be null).
static func merge(character: SFCharacter, animation: SFAnimation) -> Dictionary[StringName, Variant]:
	var out: Dictionary[StringName, Variant] = {}
	if character != null:
		out.merge(character.variables, true)
	if animation != null:
		out.merge(animation.variables, true)
	return out
