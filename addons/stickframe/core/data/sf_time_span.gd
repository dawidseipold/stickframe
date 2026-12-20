@tool
class_name SFTimeSpan
extends SFVersionedResource
## A piece of the scene's time track (docs/CAMERA_DIRECTOR.md §3, #36): it slows or speeds the
## scene clock between two scene ticks (slow-mo on a hit), or stops it on one tick for a while
## (a hold on the smirk). Animation keys never change; only the order in which ticks are shown.

enum Kind {
	## The scene runs at [member speed] from [member tick] to [member end_tick].
	SPEED,
	## The scene stops on [member tick] for [member hold_ticks] shown ticks.
	HOLD,
}

@export var kind: Kind = Kind.SPEED
## Scene tick it starts on.
@export var tick: int = 0
## Scene tick a speed span ends on.
@export var end_tick: int = 30
## Scene ticks per shown tick: 0.25 = four times slower, 2 = twice as fast.
@export_range(0.05, 8.0, 0.01) var speed: float = 0.25
## Scene ticks over which the speed eases in and out of 1 at both ends (0 = a jump).
@export_range(0, 120, 1) var ramp: int = 6
## Shown ticks a hold lasts.
@export_range(1, 600, 1) var hold_ticks: int = 30


func get_current_version() -> int:
	return 1
