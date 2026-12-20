@tool
class_name SFBalanceAssist
extends Resource
## One balance correction from the balance assist (#20, docs/PHYSICS.md §5), kept in the clip's
## physics layer: on its frame it moves the pose from the keys to the balanced pose the assist
## suggested, fading in and out over [member fade] frames. The keys are never changed.

@export var frame: int = 0
## Hips move (skeleton space, m).
@export var root_offset: Vector3 = Vector3.ZERO
## Bone → turn from the keyed rotation to the balanced one (keyed * turn).
@export var rotations: Dictionary[StringName, Quaternion] = {}
## Feet that stay on the ground: foot → where it stands (pinned there while the hips move).
@export var holds: Dictionary[StringName, Vector3] = {}
## Feet the correction lifts off the ground (their pins are dropped while it holds).
@export var released: Array[StringName] = []
## How much of the correction is used (0..1).
@export_range(0.0, 1.0, 0.01) var amount: float = 1.0
## Frames before and after its frame over which it fades in and out.
@export_range(0, 24) var fade: int = 4
## Made by Stabilise clip (#54), not by hand: a new run replaces these.
@export var auto: bool = false


## Its weight at [param frame] (fractional): [member amount] on its frame, 0 past the fade.
func weight_at(at: float) -> float:
	return amount * clampf(1.0 - absf(at - frame) / float(fade + 1), 0.0, 1.0)
