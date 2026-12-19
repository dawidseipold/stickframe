class_name SFBuiltinEvents
extends RefCounted
## The built-in event types of docs/EVENTS.md §2, built in code so they can't drift from the
## plugin. Custom types are SFEventType resources in the project (#28) and use the same shape.
## Positions are in facing space (+X = forward), distances in metres, times in ticks, forces in N.

const P := SFEventParam.ParamType

## Type name → [range?, colour, [[param name, type, default, enum values?], ...]].
const _DEFS: Dictionary = {
	&"cancel_window": [true, Color(0.3, 0.8, 0.4), [
		[&"into", P.ENUM, "any", ["normals", "specials", "jump", "any"]],
		[&"condition", P.ENUM, "always", ["on_hit", "on_block", "always"]]]],
	&"move": [true, Color(0.6, 0.6, 0.6), [
		[&"curve", P.RESOURCE, null], [&"impulse", P.VECTOR, Vector2.ZERO]]],
	&"fx": [false, Color(1.0, 0.5, 0.0), [
		[&"effect", P.RESOURCE, null], [&"anchor_bone", P.STRING, ""], [&"seed", P.INT, 0]]],
	&"smear": [true, Color(0.85, 0.85, 0.95), [
		[&"mode", P.ENUM, "auto", ["auto", "force", "off"]], [&"size", P.FLOAT, 1.0],
		[&"trail_size", P.FLOAT, 1.0], [&"parts", P.STRING, ""], [&"style", P.RESOURCE, null]]],
	&"impact": [false, Color(1.0, 1.0, 1.0), [
		[&"strength", P.FLOAT, -1.0]]],
	&"sound": [false, Color(0.7, 0.4, 0.9), [
		[&"sound", P.STRING, ""], [&"volume_db", P.FLOAT, 0.0], [&"pitch_range", P.VECTOR, Vector2.ONE]]],
	&"camera": [false, Color(0.4, 0.8, 0.9), [
		[&"action", P.ENUM, "shake", ["shake", "zoom", "shot"]], [&"amount", P.FLOAT, 0.0]]],
	&"phase": [false, Color(0.8, 0.8, 0.3), [
		[&"phase", P.ENUM, "startup", ["startup", "active", "recovery", "loop_start", "loop_end"]]]],
	&"projectile": [false, Color(0.9, 0.3, 0.6), [
		[&"scene", P.RESOURCE, null], [&"spawn_bone", P.STRING, ""], [&"velocity", P.VECTOR, Vector2.ZERO]]],
	&"status": [false, Color(0.9, 0.4, 0.2), [
		[&"status", P.STRING, ""], [&"duration", P.INT, 0], [&"stacks", P.INT, 1]]],
}

## Types that were built in and are gone, with the reason (#123, Dawid 2026-12-19: the game owns
## hitboxes, hurtboxes, damage and launches; Stickframe only says when things happen). Events of
## these types in old clips are reported by [SFEventResolver] and skipped.
const REMOVED: Dictionary[StringName, String] = {
	&"hitbox": "hitboxes and damage stay in the game (MoveData / HitboxData)",
	&"hurtbox_override": "hurtboxes stay in the game",
	&"launch": "launches stay in the game (MoveData knockback)",
}

static var _cache: Dictionary[StringName, SFEventType] = {}


## Every built-in type, in the order of docs/EVENTS.md §2.
static func get_types() -> Array[SFEventType]:
	var out: Array[SFEventType] = []
	for name: StringName in _DEFS:
		out.append(get_type(name))
	return out


## The built-in type [param name], or null when it isn't built in.
static func get_type(name: StringName) -> SFEventType:
	if _cache.has(name):
		return _cache[name]
	if not _DEFS.has(name):
		return null
	var def: Array = _DEFS[name]
	var t := SFEventType.new()
	t.name = name
	t.is_range = def[0]
	t.colour = def[1]
	t.handler_name = name
	for p: Array in def[2]:
		var param := SFEventParam.new()
		param.name = p[0]
		param.type = p[1]
		param.default_value = p[2]
		if p.size() > 3:
			param.enum_values = PackedStringArray(p[3])
		t.params.append(param)
	_cache[name] = t
	return t


static func is_builtin(name: StringName) -> bool:
	return _DEFS.has(name)


## Why the former built-in type [param name] was removed, or "" when it wasn't.
static func removed_reason(name: StringName) -> String:
	return REMOVED.get(name, "")
