@tool
class_name SFStickman
extends Node3D
## Shows the parametric stickman of [member character] and rebuilds it whenever the character or
## its body parameters change, so Inspector sliders change the model live (in the editor and in
## a running game). The generated nodes are not saved with the scene.

@export var character: SFCharacter:
	set(value):
		_disconnect()
		character = value
		_connect()
		rebuild()

## Show the eyes. Off at game distance (no character shows eyes from afar); close-up shots and
## cameras turn it on (Dawid, 2026-12-15).
@export var show_eyes: bool = false:
	set(value):
		show_eyes = value
		if _model != null:
			SFStickmanBuilder.set_eyes_visible(_model, value)

## Emitted before a rebuild frees the current skeleton (read its pose now).
signal about_to_rebuild
## Emitted after every rebuild: the skeleton is a new node, so tools holding the old one re-attach.
signal rebuilt

var _model: Node3D
var _rebuild_queued: bool = false
var _watched_body: SFBodyParams


## The model node (generated or instanced from [member SFCharacter.model]), or null.
func get_model() -> Node3D:
	return _model


## The generated Skeleton3D, or null before the first build.
func get_skeleton() -> Skeleton3D:
	return _model.get_node_or_null(^"Skeleton") as Skeleton3D if _model != null else null


## Rebuilds at the end of the frame (several changes in one frame build once).
func rebuild() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild_if_queued.call_deferred()


## Rebuilds immediately.
func rebuild_now() -> void:
	_rebuild_now()


func _rebuild_if_queued() -> void:
	if _rebuild_queued:
		_rebuild_now()


func _rebuild_now() -> void:
	_rebuild_queued = false
	if _model != null:
		about_to_rebuild.emit()
		remove_child(_model)
		_model.free()
		_model = null
	_watch_body()
	if character == null:
		return
	if character.model != null:
		_model = character.model.instantiate() as Node3D
	else:
		_model = SFStickmanBuilder.build(character, show_eyes)
	if _model != null:
		SFWeaponMount.apply_loadout(_model, character)
		add_child(_model)  # No owner: generated, never saved into the scene.
	rebuilt.emit()


func _connect() -> void:
	if character != null and not character.changed.is_connected(rebuild):
		character.changed.connect(rebuild)
	_watch_body()


func _disconnect() -> void:
	if character != null and character.changed.is_connected(rebuild):
		character.changed.disconnect(rebuild)
	if _watched_body != null and _watched_body.changed.is_connected(rebuild):
		_watched_body.changed.disconnect(rebuild)
	_watched_body = null


## Follows the body resource the character points at (it can be swapped).
func _watch_body() -> void:
	var body: SFBodyParams = character.body if character != null else null
	if body == _watched_body:
		return
	if _watched_body != null and _watched_body.changed.is_connected(rebuild):
		_watched_body.changed.disconnect(rebuild)
	_watched_body = body
	if body != null and not body.changed.is_connected(rebuild):
		body.changed.connect(rebuild)
