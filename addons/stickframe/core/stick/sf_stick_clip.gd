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
## A wall at this X (stick pixels, clip space), or NAN for none. Hands and feet stick to it.
@export var wall_x: float = NAN
## Height of the wall's top edge (Y, negative = above the ground); NAN = no top edge. Hands
## stick to the edge too (a ledge).
@export var wall_top: float = NAN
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


func has_wall() -> bool:
	return not is_nan(wall_x)


## [param p] moved onto the floor, the wall or the wall's edge when it is within [param margin] of
## one (the nearest wins); otherwise [param p] unchanged.
func snap_point(p: Vector3, margin: float) -> Vector3:
	var candidates: Array[Vector3] = []
	if absf(p.y) <= margin:
		candidates.append(Vector3(p.x, 0.0, p.z))
	if has_wall():
		var has_top: bool = not is_nan(wall_top)
		if absf(p.x - wall_x) <= margin and (not has_top or p.y >= wall_top - margin):
			candidates.append(Vector3(wall_x, maxf(p.y, wall_top) if has_top else p.y, p.z))
		if has_top:
			var corner := Vector3(wall_x, wall_top, p.z)
			if corner.distance_to(p) <= margin:
				# The edge wins over the wall face and floor near it: hands grab ledges.
				return corner
	var best: Vector3 = p
	var best_d: float = INF
	for c in candidates:
		if c.distance_to(p) < best_d:
			best_d = c.distance_to(p)
			best = c
	return best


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
