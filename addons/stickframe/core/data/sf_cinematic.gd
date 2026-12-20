@tool
class_name SFCinematic
extends SFVersionedResource
## A pre-rendered scene (docs/ULTS.md, #38): the edited picture as numbered PNG frames next to this
## resource, how many shown ticks each frame stays, and where the actors end up so the game can
## resume from there. Played by [SFCinematicPlayer]. The live path ([SFCameraTrackPlayer]) plays an
## [SFScene]'s cameras with the game's own camera instead; which one an ult uses is #39.

## Id of the scene it was rendered from.
@export var scene_id: StringName
## Frame images, in order. Paths relative to this resource's folder, or absolute res:// paths.
@export var frame_paths: PackedStringArray = PackedStringArray()
## Shown ticks (60/s) each frame stays on screen (1 = every tick, 2 = on 2s / 30 fps).
@export_range(1, 12) var ticks_per_frame: int = 1
## Size of every frame in pixels.
@export var size: Vector2i = Vector2i(640, 360)
## Rendered in the pixel look (show with nearest filtering).
@export var pixel_look: bool = true
## Where each actor stands at the end, scene metres (x along the stage, z depth), by actor index.
@export var end_positions: PackedVector3Array = PackedVector3Array()
## Which way each actor faces at the end: 1 right (+X), -1 left.
@export var end_facings: PackedInt32Array = PackedInt32Array()


func get_current_version() -> int:
	return 1


## Length in shown ticks.
func get_length_ticks() -> int:
	return frame_paths.size() * ticks_per_frame


## The frame index on shown [param tick] (clamped to the last frame).
func frame_at(tick: int) -> int:
	if frame_paths.is_empty():
		return -1
	return clampi(tick / maxi(ticks_per_frame, 1), 0, frame_paths.size() - 1)


## Full path of frame [param index].
func frame_path(index: int) -> String:
	var p: String = frame_paths[index]
	if p.begins_with("res://") or p.begins_with("user://") or p.is_absolute_path():
		return p
	return resource_path.get_base_dir().path_join(p)
