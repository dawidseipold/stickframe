@tool
class_name SFGaitCycle
extends SFVersionedResource
## One locomotion cycle of a character (#105): the clip, how it was made and what it measures.
##
## The clip holds one whole cycle (two steps) travelling forward along +X; it starts at the right
## foot's contact. Its last drawing is followed by the first one again, moved forward by
## [member travel]. The measured values come from the clip itself ([SFGaitMeasure]), so a
## hand-made cycle that replaces a preset is measured the same way.

@export var gait: StringName = &"walk"
## The parameters the clip was generated from. Null = a hand-made cycle.
@export var params: SFGaitParams
@export var clip: SFAnimation
@export_group("Measured")
## Leg length of the character the cycle was measured on (hip joint to ankle), metres.
@export var leg_length: float = 0.0
## Average forward speed, m/s.
@export var speed: float = 0.0
## Distance from one foot's contact to the other's, metres.
@export var step_length: float = 0.0
## Game ticks of one cycle (two steps).
@export var cycle_ticks: float = 0.0
## Forward distance the body covers in one cycle, metres.
@export var travel: float = 0.0
## Share of the cycle each foot is on the ground.
@export var duty: float = 0.0
## Highest lift of a swinging foot, metres.
@export var foot_lift: float = 0.0
## Up-and-down of the hips, metres.
@export var hip_bob: float = 0.0
## Whether both feet leave the ground at some point.
@export var airborne: bool = false
@export_group("")


func get_current_version() -> int:
	return 1
