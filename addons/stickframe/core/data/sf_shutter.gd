@tool
class_name SFShutter
extends SFVersionedResource
## A camera shutter closing or opening (docs/CAMERA_DIRECTOR.md §5, #37): an iris or a ring of
## blades that closes over the picture in one colour. Used as an ending ("he stands, looks, and the
## shutter closes") or to open a scene.

enum Shape { IRIS, BLADES }

## Scene tick it starts on.
@export var tick: int = 0
## True = closes (picture to colour), false = opens (colour to picture).
@export var closing: bool = true
@export var shape: Shape = Shape.BLADES
@export_range(3, 16) var blades: int = 6
## Scene ticks from fully open to fully closed.
@export_range(1, 240, 1, "or_greater") var duration: int = 18
## Eases the close: 0 = constant speed, 1 = slow start and end.
@export_range(0.0, 1.0, 0.01) var ease: float = 0.6
@export var colour: Color = Color.BLACK


func get_current_version() -> int:
	return 1


## How closed it is on scene [param tick]: 0 open … 1 closed. A closing shutter stays closed after
## its end; an opening one is closed before it starts.
func amount_at(tick: float) -> float:
	var u: float = clampf((tick - self.tick) / float(maxi(duration, 1)), 0.0, 1.0)
	var smooth: float = u * u * (3.0 - 2.0 * u)
	u = lerpf(u, smooth, ease)
	return u if closing else 1.0 - u
