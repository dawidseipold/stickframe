@tool
class_name SFStickClip
extends SFVersionedResource
## An animation of the stick model (#228, docs/STICK_MODEL.md): keys of SFStickPose on a frame grid,
## markers, and the look of the figure. Plays and bakes with SFStickTiming / SFStickRaster.

@export var id: StringName
## Character this clip belongs to (a tag, e.g. &"red").
@export var character: StringName
## Body and near-side colour of the figure; the far side is a darker shade (v44).
@export var color: Color = Color("#ff394b")
## Drawings per second of the frame grid; 60 = one drawing per game tick.
@export_range(1, 60) var rate: int = 60
@export var keys: Array[SFStickKey] = []
## Phase markers (in, out, air_cut, return, impact, cancel ranges...).
@export var markers: Array[SFMarker] = []
## Effects drawn on top of the figure (Effects window of the Simple workspace).
@export var effects: Array[SFStickEffect] = []
## The clip loops in the editor's player (the game decides on its own).
@export var loop: bool = true
@export_multiline var notes: String = ""


func get_current_version() -> int:
	return 1


## Keys sorted by frame (call after moving keys).
func sort_keys() -> void:
	keys.sort_custom(func(a: SFStickKey, b: SFStickKey) -> bool: return a.frame < b.frame)


## Length in frames: the last key's frame plus its hold.
func get_length_frames() -> int:
	if keys.is_empty():
		return 0
	var last: SFStickKey = keys[-1]
	return last.frame + maxi(last.hold, 1)


## Index of the key at exactly [param frame], or -1.
func key_at(frame: int) -> int:
	for i in keys.size():
		if keys[i].frame == frame:
			return i
	return -1


## Index of the last key at or before [param frame], or -1.
func key_before(frame: int) -> int:
	var found: int = -1
	for i in keys.size():
		if keys[i].frame <= frame:
			found = i
	return found


func add_key(key: SFStickKey) -> void:
	keys.append(key)
	sort_keys()


static func make_new(character_id: StringName = &"stick", tint: Color = Color("#ff394b")) -> SFStickClip:
	var clip := SFStickClip.new()
	clip.id = &"new_clip"
	clip.character = character_id
	clip.color = tint
	var key := SFStickKey.new()
	key.frame = 0
	key.hold = 12
	key.pose = SFStickPose.make_default()
	clip.keys.append(key)
	return clip
