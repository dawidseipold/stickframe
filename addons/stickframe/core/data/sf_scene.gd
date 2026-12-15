@tool
class_name SFScene
extends SFVersionedResource
## A cinematic or multi-actor scene (docs/DATA_FORMATS.md §2, docs/CAMERA_DIRECTOR.md).
## Camera, shot, time, FX and audio formats are fixed by #35-#38; until then they are dictionaries.

@export var id: StringName
@export var actors: Array[SFActor] = []
@export var cameras: Array[Dictionary] = []
@export var shot_track: Array[Dictionary] = []
@export var time_track: Array[Dictionary] = []
@export var fx: Array[Dictionary] = []
@export var audio_cues: Array[Dictionary] = []


func get_current_version() -> int:
	return 1
