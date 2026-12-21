@tool
class_name SFStickKey
extends SFVersionedResource
## A key of a stick clip (#228): a drawing at [member frame], on screen for [member hold] frames.
## Between the end of the hold and the next key the bones turn from this pose to the next one.

@export var frame: int = 0
## Frames this drawing stays on screen before the inbetweens to the next key start (at least 1).
@export var hold: int = 1
@export var pose: SFStickPose


func get_current_version() -> int:
	return 1
