@tool
class_name SFCinematic
extends SFVersionedResource
## A pre-rendered scene (docs/ULTS.md, #38): the edited picture as numbered PNG frames next to this
## resource, how many shown ticks each frame stays, and where the actors end up so the game can
## resume from there. Played by [SFCinematicPlayer]. Ults use it as the cutscene cut into live play
## (#39): rendered on a transparent background ("green screen") with the camera of every frame, so
## the game can draw the frames over its own map filmed through the same camera (format v2).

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
## Rendered on a transparent background: only the actors and effects (v2). The game shows its own
## map behind the frames.
@export var transparent: bool = false
## The camera of each frame, scene space (v2): where it stands and looks.
@export var camera_transforms: Array[Transform3D] = []
## Vertical field of view of each frame's camera in degrees, 0 for an orthographic frame (v2).
@export var camera_fovs: PackedFloat32Array = PackedFloat32Array()
## Height in metres an orthographic frame's camera sees, 0 for a perspective frame (v2).
@export var camera_sizes: PackedFloat32Array = PackedFloat32Array()


func get_current_version() -> int:
	return 2


## v1 → v2: transparent background and per-frame cameras added; a v1 render has neither (opaque, no
## cameras), which the defaults already say.
func _migrate_step(from: int) -> bool:
	return from == 1


## Whether every frame carries its camera.
func has_cameras() -> bool:
	return not frame_paths.is_empty() and camera_transforms.size() == frame_paths.size() and camera_fovs.size() == frame_paths.size() and camera_sizes.size() == frame_paths.size()


## Puts frame [param index]'s camera on [param camera] ([param origin] = where the scene's origin is
## in the game's world). Does nothing when the cinematic has no cameras.
func apply_camera(index: int, camera: Camera3D, origin: Transform3D = Transform3D.IDENTITY) -> void:
	if camera == null or not has_cameras():
		return
	var i: int = clampi(index, 0, frame_paths.size() - 1)
	if camera_fovs[i] > 0.0:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = camera_fovs[i]
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = camera_sizes[i]
	var t: Transform3D = origin * camera_transforms[i]
	if camera.is_inside_tree():
		camera.global_transform = t
	else:
		camera.transform = t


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
