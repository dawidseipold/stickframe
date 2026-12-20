@tool
class_name SFRagdollSettings
extends SFVersionedResource
## A clip's ragdoll (#22, docs/PHYSICS.md §8): from [member start_frame] the body is handed over to
## physics, with the speed it had in the animation plus an optional hit. Simulated in the editor
## (MuJoCo), deterministic: same clip, same settings and same [member seed] give the same frames.
## The result is shown on top of the keys until it is baked into keys.

@export var enabled: bool = false
@export var start_frame: int = 0
## How many frames (at the clip's authoring rate) are simulated.
@export_range(1, 240) var length_frames: int = 36
## The hit: direction (skeleton space; normalised when used), force (N) and how long it pushes (s).
@export var hit_direction: Vector3 = Vector3(-1, 0.3, 0)
@export_range(0.0, 20000.0, 10.0, "suffix:N") var hit_force: float = 0.0
@export_range(0.005, 0.5, 0.005, "suffix:s") var hit_time: float = 0.05
## Bone the hit lands on.
@export var hit_bone: StringName = &"Chest"
## Joint friction: higher = the body is stiffer and settles faster (N·m·s/rad).
@export_range(0.0, 20.0, 0.1) var damping: float = 1.5
## Seed of the small random spin added at the handover (0 spin = exactly the animation's motion).
@export var seed: int = 1
@export_range(0.0, 2.0, 0.01, "suffix:rad/s") var jitter: float = 0.05
## The body collides with itself: arms against the trunk, leg against leg (#22 follow-up). Parts
## next to each other in the skeleton, or touching at rest, never do.
@export var self_collision: bool = true
## The weapon stays welded in its hand (false: it is left out of the body).
@export var keep_weapon: bool = true


func get_current_version() -> int:
	return 1


## The hit's impulse (N·s), skeleton space.
func get_impulse() -> Vector3:
	var d: Vector3 = hit_direction.normalized() if hit_direction.length() > 1e-6 else Vector3.ZERO
	return d * hit_force * hit_time


## Whether [param frame] is shown from the simulation.
func covers(frame: float) -> bool:
	return enabled and frame >= start_frame and frame <= start_frame + length_frames
