@tool
class_name SFActor
extends SFVersionedResource
## A character playing an animation inside an [SFScene].

@export var character: SFCharacter
@export var animation: SFAnimation
@export var transform: Transform3D = Transform3D.IDENTITY


func get_current_version() -> int:
	return 1
