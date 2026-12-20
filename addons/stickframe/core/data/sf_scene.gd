@tool
class_name SFScene
extends SFVersionedResource
## A cinematic or multi-actor scene (docs/DATA_FORMATS.md §2, docs/CAMERA_DIRECTOR.md): actors
## playing their clips, the cameras that film them and (later) the shots that cut between them.
## Shot, time, FX and audio formats are fixed by #36-#38; until then they are dictionaries.

@export var id: StringName
@export var actors: Array[SFActor] = []
## Cameras placed in the scene (#35). Named `scene_cameras` because v1 files used `cameras` for an
## untyped placeholder.
@export var scene_cameras: Array[SFCameraData] = []
## Length in game ticks (60/s). 0 = as long as the longest actor clip.
@export var length_ticks: int = 0
@export var shot_track: Array[Dictionary] = []
@export var time_track: Array[Dictionary] = []
@export var fx: Array[Dictionary] = []
@export var audio_cues: Array[Dictionary] = []


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2 (#35): cameras became SFCameraData. v1 had untyped placeholders nobody could edit.
			var old: Variant = take_legacy(&"cameras", [])
			if old is Array and not (old as Array).is_empty():
				push_warning("SFScene %s: %d placeholder camera(s) from format 1 dropped; place them again." % [id, (old as Array).size()])
			return true
	return super(from)


## Length in ticks: [member length_ticks], or the longest actor clip (at least one second).
func get_length() -> int:
	if length_ticks > 0:
		return length_ticks
	var longest: int = SFClock.TICKS_PER_SECOND
	for actor in actors:
		if actor != null and actor.animation != null:
			longest = maxi(longest, SFClipTiming.get_length_ticks(actor.animation))
	return longest


## A camera id not used yet ("cam_1", "cam_2"...).
func next_camera_id() -> StringName:
	var n: int = 1
	while true:
		var id_try := StringName("cam_%d" % n)
		var used := false
		for cam in scene_cameras:
			if cam != null and cam.id == id_try:
				used = true
		if not used:
			return id_try
		n += 1
	return &""
