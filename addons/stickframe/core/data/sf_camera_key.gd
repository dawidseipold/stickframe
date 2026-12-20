@tool
class_name SFCameraKey
extends SFVersionedResource
## One key of a camera (docs/CAMERA_DIRECTOR.md §2): where it is and what its lens does on a game
## tick. Between keys the camera moves on a smooth path (or holds, see [member ease]).

## How the camera goes from this key to the next one.
enum Ease {
	## Smooth path through the keys, slow in and out.
	SMOOTH,
	## Constant speed in a straight line.
	LINEAR,
	## Stays on this key until the next one (a hard cut inside one camera).
	HOLD,
}

## Game tick (60/s) of the scene.
@export var tick: int = 0
## Position and turn in the world. With a follow target the position is the offset from the target;
## with a look-at target only the roll of the turn is used.
@export var transform: Transform3D = Transform3D.IDENTITY
## Perspective field of view, degrees (vertical).
@export_range(1.0, 179.0, 0.1, "suffix:°") var fov: float = 40.0
## Orthographic height of the view, metres.
@export_range(0.05, 1000.0, 0.01, "or_greater", "suffix:m") var size: float = 3.0
## Barrel distortion 0..1, drawn as a post pass.
@export_range(0.0, 1.0, 0.01) var fisheye: float = 0.0
## Letterbox bars 0..1 (1 = the bars cover a quarter of the height each, like v45 cinema40.bar).
@export_range(0.0, 1.0, 0.01) var letterbox: float = 0.0
## Where the camera is on its rail, 0..1 (only with a rail).
@export_range(0.0, 1.0, 0.001) var rail_t: float = 0.0
@export var ease: Ease = Ease.SMOOTH


func get_current_version() -> int:
	return 1
