@tool
class_name SFCameraTarget
extends SFVersionedResource
## What a camera follows or looks at (docs/CAMERA_DIRECTOR.md §2): a part of one actor of the
## scene, with an offset and a damping. Used twice by [SFCameraData]: as its follow target and as
## its look-at target.

## Parts of a fighter a camera can aim at. The editor and the game turn them into points.
const PARTS: Array[StringName] = [&"root", &"hips", &"chest", &"head", &"weapon"]

## Off = the camera ignores this target.
@export var enabled: bool = false
## Index of the actor in [member SFScene.actors].
@export var actor: int = 0
## One of [constant PARTS]. "root" = the point on the ground under the hips.
@export var part: StringName = &"hips"
## Added to the part's point, world metres.
@export var offset: Vector3 = Vector3.ZERO
## How far behind the target the camera lags, seconds (0 = locked on). Deterministic: the same
## scene always gives the same lag.
@export_range(0.0, 3.0, 0.01, "or_greater", "suffix:s") var damping: float = 0.0
## Follow only: these world axes ignore the target and keep the keyed value (x, y, z).
@export var lock_x: bool = false
@export var lock_y: bool = false
@export var lock_z: bool = false


func get_current_version() -> int:
	return 1
