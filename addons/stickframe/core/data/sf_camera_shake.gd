@tool
class_name SFCameraShake
extends SFVersionedResource
## A procedural shake of one camera (docs/CAMERA_DIRECTOR.md §2): starts on a tick, shakes with an
## amplitude and a frequency and dies away. The same values always give the same shake.
## TODO(#36): `camera` events and impacts add shakes when a scene or a skill plays.

@export var tick: int = 0
## How far the camera moves at the start, metres.
@export_range(0.0, 2.0, 0.001, "or_greater", "suffix:m") var amplitude: float = 0.05
## How far it turns at the start, degrees.
@export_range(0.0, 30.0, 0.1, "or_greater", "suffix:°") var turn: float = 1.0
## Shakes per second.
@export_range(0.5, 60.0, 0.1, "suffix:Hz") var frequency: float = 12.0
## How fast it dies away: the amplitude halves every 1/decay seconds.
@export_range(0.1, 30.0, 0.1, "suffix:/s") var decay: float = 4.0
@export var rng_seed: int = 1


func get_current_version() -> int:
	return 1


## Ticks after which the shake is too small to see (1 % of its amplitude).
func get_length_ticks() -> int:
	return ceili(log(100.0) / log(2.0) / maxf(decay, 0.1) * SFClock.TICKS_PER_SECOND)
