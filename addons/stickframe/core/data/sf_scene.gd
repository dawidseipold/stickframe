@tool
class_name SFScene
extends SFVersionedResource
## A cinematic or multi-actor scene (docs/DATA_FORMATS.md §2, docs/CAMERA_DIRECTOR.md): actors
## playing their clips, the cameras that film them and (later) the shots that cut between them.
## Shots and the time track are #36; FX and audio formats come with #38 (dictionaries until then).

@export var id: StringName
@export var actors: Array[SFActor] = []
## Cameras placed in the scene (#35). Named `scene_cameras` because v1 files used `cameras` for an
## untyped placeholder.
@export var scene_cameras: Array[SFCameraData] = []
## Length in game ticks (60/s). 0 = as long as the longest actor clip.
@export var length_ticks: int = 0
## Shots sorted by tick (#36): which camera the picture comes from, and how it cuts.
@export var shots: Array[SFShot] = []
## Speed spans and holds (#36). Named `time_spans` because v2 files used `time_track` for an untyped
## placeholder (and `shot_track` for the shots).
@export var time_spans: Array[SFTimeSpan] = []
## Shutters closing or opening over the picture (#37).
@export var shutters: Array[SFShutter] = []
@export var fx: Array[Dictionary] = []
@export var audio_cues: Array[Dictionary] = []


func get_current_version() -> int:
	return 3


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2 (#35): cameras became SFCameraData. v1 had untyped placeholders nobody could edit.
			var old: Variant = take_legacy(&"cameras", [])
			if old is Array and not (old as Array).is_empty():
				push_warning("SFScene %s: %d placeholder camera(s) from format 1 dropped; place them again." % [id, (old as Array).size()])
			return true
		2:
			# v3 (#36): shots and the time track became SFShot / SFTimeSpan.
			for old_name: StringName in [&"shot_track", &"time_track"]:
				var old_list: Variant = take_legacy(old_name, [])
				if old_list is Array and not (old_list as Array).is_empty():
					push_warning("SFScene %s: %d placeholder entr(ies) of %s from format 2 dropped; add them again." % [id, (old_list as Array).size(), old_name])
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


## How closed the shutter is on scene [param tick] (0 open … 1 closed) and the shutter doing it
## (the last one started); {amount, shutter}.
func shutter_at(tick: float) -> Dictionary:
	var best: SFShutter = null
	for s in shutters:
		if s != null and s.tick <= tick and (best == null or s.tick >= best.tick):
			best = s
	if best == null:
		# Before any shutter: an opening one keeps the picture closed until it starts.
		for s in shutters:
			if s != null and not s.closing and (best == null or s.tick < best.tick):
				best = s
		if best == null:
			return {&"amount": 0.0, &"shutter": null}
	return {&"amount": best.amount_at(tick), &"shutter": best}


## Keeps [member shots] sorted by tick.
func sort_shots() -> void:
	shots.sort_custom(func(a: SFShot, b: SFShot) -> bool: return a.tick < b.tick)


## The camera with [param camera_id], or null.
func find_camera(camera_id: StringName) -> SFCameraData:
	for cam in scene_cameras:
		if cam != null and cam.id == camera_id:
			return cam
	return null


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
