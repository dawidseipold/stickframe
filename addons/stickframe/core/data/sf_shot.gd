@tool
class_name SFShot
extends SFVersionedResource
## One shot of a scene (docs/CAMERA_DIRECTOR.md §3, #36): from [member tick] on, the picture comes
## from one camera until the next shot starts. The edge between two shots is the cut; how the
## picture gets there is [member transition].

enum Transition {
	## Hard cut on the shot's first tick.
	CUT,
	## The picture moves from the last camera to this one over [member transition_ticks] (position,
	## turn and lens blend on an eased curve).
	BLEND,
	## A fast pan: like a blend but sharply eased, with a motion smear across the move.
	WHIP,
	## Hard cut that opens on a flash ([member transition_ticks] long) for a hit.
	SMASH,
}

## Scene tick (60/s) the shot starts on.
@export var tick: int = 0
## [member SFCameraData.id] of the camera the shot shows.
@export var camera: StringName
@export var transition: Transition = Transition.CUT
## Length of a blend, whip or flash in scene ticks.
@export_range(1, 240, 1, "or_greater") var transition_ticks: int = 12


func get_current_version() -> int:
	return 1
