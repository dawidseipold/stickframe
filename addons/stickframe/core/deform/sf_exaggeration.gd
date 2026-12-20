@tool
class_name SFExaggeration
extends SFVersionedResource
## One mark on a clip's exaggeration layer (#17): 2D cheats on top of the pose from [member frame]
## on, e.g. a longer neck on an uppercut. Never part of a key's pose: switching the layer off
## shows the keys as they are ([SFDeform]).

## Frame on the clip's authoring grid where the cheat is full.
@export var frame: int = 0
## Bone → stretch along its length (1 = none, 1.4 = 40 % longer, 0.8 = squashed). The bone gets
## thinner as it stretches (volume kept) when [member keep_volume] is on.
@export var stretch: Dictionary[StringName, float] = {}
## Frames after [member frame] over which the cheat goes back to normal when no mark follows.
@export_range(0, 24) var settle: int = 3
## Thinner when longer, thicker when shorter (squash and stretch).
@export var keep_volume: bool = true


func get_current_version() -> int:
	return 1
