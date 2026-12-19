extends "res://tests/sf_test_suite.gd"
## Custom event types, variables and handlers (#28).
## Run: godot --headless --path . --script res://tests/test_custom_events.gd

const TYPES_DIR: String = "res://tests/data/event_types"


func _initialize() -> void:
	_check_custom_types()
	_check_variable_substitution()
	_check_variables_at_runtime()
	_check_handler_object()
	_check_no_code_in_payloads()
	finish()


func _check_custom_types() -> void:
	var types := SFEventTypes.new()
	types.load_dir(TYPES_DIR)
	var ignite: SFEventType = types.get_type(&"ignite")
	expect(ignite != null and ignite.params.size() == 1 and ignite.handler_name == &"on_ignite", "custom type loads from the project folder")
	expect(types.get_type(&"cancel_window") != null, "built-in types are there too")
	var clash := SFEventType.new()
	clash.name = &"cancel_window"
	expect(not types.add(clash) and types.errors[-1].contains("built in"), "a custom type can't replace a built-in one")
	var bad := SFEventType.new()
	bad.name = &"weird"
	bad.handler_name = &"do(); evil"
	expect(not types.add(bad), "handler names must be plain method names")
	types.load_dir("res://does/not/exist")
	expect(true, "a missing event_types folder is fine")


func _check_variable_substitution() -> void:
	var vars: Dictionary = {&"heat_gain": 2, &"can_ignite": true}
	var missing := PackedStringArray()
	var out: Dictionary = SFVariables.substitute({&"heat": "$heat_gain", &"list": ["$can_ignite", 3], &"text": "plain", &"x": "$nope"}, vars, missing)
	expect(out[&"heat"] == 2 and out[&"list"] == [true, 3] and out[&"text"] == "plain", "$name values are filled in, also inside arrays")
	expect(out[&"x"] == "$nope" and missing == PackedStringArray(["nope"]), "unknown variables stay as written and are reported")
	var red := SFCharacter.new()
	red.variables = {&"heat_gain": 1, &"burn": 3}
	var anim := SFAnimation.new()
	anim.variables = {&"heat_gain": 5}
	var merged: Dictionary = SFVariables.merge(red, anim)
	expect(merged[&"heat_gain"] == 5 and merged[&"burn"] == 3, "animation variables override character ones")


func _make_baked() -> SFGameAnimation:
	var anim := SFAnimation.new()
	anim.id = &"flame_slash"
	anim.variables = {&"heat_gain": 1}
	var key := SFKey.new()
	anim.add_key(key)
	var e := SFEvent.new()
	e.type = &"ignite"
	e.start = SFEventAnchor.on_key(key.id)
	e.payload = {&"heat": "$heat_gain"}
	var track := SFEventTrack.new()
	track.events = [e]
	anim.event_lanes = [track]
	var types := SFEventTypes.new()
	types.load_dir(TYPES_DIR)
	var resolver := SFEventResolver.new()
	var baked := SFGameAnimation.new()
	baked.id = anim.id
	baked.frame_ticks = PackedInt32Array([10])
	baked.frame_rects = [Rect2i()]
	baked.events = resolver.resolve(anim, types.as_dictionary())
	baked.variables = SFVariables.merge(null, anim)
	return baked


func _check_variables_at_runtime() -> void:
	var player := SFSpritePlayer.new()
	var got: Array = []
	player.event_bus.event_fired.connect(func(_t: StringName, p: Dictionary, _f: Object) -> void: got.append(p[&"heat"]))
	player.play(_make_baked())
	player.variable_overrides = {&"heat_gain": 4}
	player.play(_make_baked())
	expect(got == [1, 4], "payload reads the baked variable, and the game's override wins (got %s)" % [got])
	player.free()


class Handlers:
	extends RefCounted
	var calls: Array = []

	func on_ignite(type: StringName, payload: Dictionary, _fighter: Object) -> void:
		calls.append([type, payload[&"heat"]])


func _check_handler_object() -> void:
	var player := SFSpritePlayer.new()
	var handlers := Handlers.new()
	player.event_bus.handler_object = handlers
	player.play(_make_baked())
	expect(handlers.calls == [[&"ignite", 1]], "the game's handler method named by the type is called (got %s)" % [handlers.calls])
	player.free()


func _check_no_code_in_payloads() -> void:
	var anim := SFAnimation.new()
	var key := SFKey.new()
	anim.add_key(key)
	var e := SFEvent.new()
	e.type = &"fx"
	e.start = SFEventAnchor.on_key(key.id)
	var script := GDScript.new()
	script.source_code = "extends RefCounted\nfunc _init(): print('should never run')\n"
	e.payload = {&"effect": script}
	var track := SFEventTrack.new()
	track.events = [e]
	anim.event_lanes = [track]
	var resolver := SFEventResolver.new()
	var events: Array[SFGameEvent] = resolver.resolve(anim)
	expect(events.is_empty() and resolver.errors.size() == 1 and resolver.errors[0].contains("script"), "a script in a payload is refused at bake")
