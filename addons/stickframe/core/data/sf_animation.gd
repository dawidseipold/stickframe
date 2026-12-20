@tool
class_name SFAnimation
extends SFVersionedResource
## One clip of one character (docs/DATA_FORMATS.md §2, docs/ANIMATION_SYSTEM.md).

## Default drawings per second (docs/DATA_FORMATS.md §4).
const DEFAULT_AUTHORING_RATE: int = 24

@export var id: StringName
## Id of the character this clip is for ([member SFCharacter.id]); the editor's library shows it
## and loads that character with the clip. Empty = not assigned yet.
@export var character: StringName
## Drawings per second for keys and holds. Game time is always 60 ticks/s.
@export_range(1, 60) var authoring_rate: int = DEFAULT_AUTHORING_RATE
@export var keys: Array[SFKey] = []
## Named curves (root, item angles, physics blend, exaggeration). Format fixed by #15, #17, #21.
@export var curves: Dictionary[StringName, Curve] = {}
## Layer data (physics, exaggeration, overrides, draw order). Format fixed by #17, #21.
@export var layers: Dictionary[StringName, Variant] = {}
## Event tracks, shown as lanes on the timeline (docs/EVENTS.md). Named `event_lanes` because
## v1 files used `event_tracks` for an untyped placeholder.
@export var event_lanes: Array[SFEventTrack] = []
@export var markers: Array[SFMarker] = []
## Variables readable by events as $name (docs/EVENTS.md §3).
@export var variables: Dictionary[StringName, Variant] = {}
@export_multiline var notes: String = ""
## Things hands and feet hold on to or stand on (#118): floor, walls, bars, points.
@export var contacts: Array[SFContact] = []
## Exaggeration layer (#17): 2D cheats (bone stretch) on top of the keys, never part of them.
@export var exaggeration: Array[SFExaggeration] = []
## The exaggeration layer is shown (and baked). Off: the keys as they are.
@export var use_exaggeration: bool = true
## Physics layer (#21): lag chains and pelvis balance on top of the keys, mixed in by a blend
## curve. Null = none.
@export var physics: SFPhysicsLayer
## Ragdoll (#22): from a frame on, physics takes the body over (simulated in the editor). Null = none.
@export var ragdoll: SFRagdollSettings
## Walks and runs filling the way between keys (#105): proposed drawings, never keys.
@export var travels: Array[SFTravel] = []
## Id the next key added with [method add_key] gets.
@export var next_key_id: int = 1


func get_current_version() -> int:
	return 9


## Adds [param key] with a fresh [member SFKey.id] and keeps [member keys] sorted by frame.
func add_key(key: SFKey) -> SFKey:
	key.id = next_key_id
	next_key_id += 1
	keys.append(key)
	sort_keys()
	return key


## The key with [param id], or null.
func find_key(id: int) -> SFKey:
	for key in keys:
		if key != null and key.id == id:
			return key
	return null


## The key on [param frame], or null.
func key_at(frame: int) -> SFKey:
	for key in keys:
		if key != null and key.frame == frame:
			return key
	return null


## Moves key [param id] to [param frame]. Events bound to the key follow it (their anchors name the
## key, not a frame). Refused (false) when another key is already there or the frame is negative.
func move_key(id: int, frame: int) -> bool:
	var key: SFKey = find_key(id)
	if key == null or frame < 0:
		return false
	var other: SFKey = key_at(frame)
	if other != null and other != key:
		return false
	key.frame = frame
	sort_keys()
	return true


## Removes key [param id]. Events still bound to it are reported by the event resolver, not
## dropped, so nothing disappears silently. Returns false when there is no such key.
func remove_key(id: int) -> bool:
	var key: SFKey = find_key(id)
	if key == null:
		return false
	keys.erase(key)
	return true


## Ids of the keys that events are bound to.
func get_bound_key_ids() -> Dictionary:
	var out: Dictionary = {}
	for track in event_lanes:
		if track == null:
			continue
		for event in track.events:
			if event == null:
				continue
			for anchor: SFEventAnchor in [event.start, event.end]:
				if anchor != null and anchor.is_on_key():
					out[anchor.key_id] = true
	return out


## Shifts everything at or after [param at] by [param count] frames (negative removes frames; keys
## that would land before [param at] are refused). Keys, frame-bound events and markers move; events
## bound to keys move with their keys. Returns false and changes nothing when keys would collide.
func shift_frames(at: int, count: int) -> bool:
	if count == 0:
		return true
	if count < 0:
		for key in keys:
			if key != null and key.frame >= at and key.frame < at - count:
				return false
	for key in keys:
		if key != null and key.frame >= at:
			key.frame += count
	for track in event_lanes:
		if track == null:
			continue
		for event in track.events:
			if event == null:
				continue
			for anchor: SFEventAnchor in [event.start, event.end]:
				if anchor != null and not anchor.is_on_key() and anchor.frame >= at:
					anchor.frame = maxi(anchor.frame + count, at)
	for marker in markers:
		if marker == null:
			continue
		if marker.frame >= at:
			marker.frame = maxi(marker.frame + count, at)
		if marker.end_frame >= at:
			marker.end_frame = maxi(marker.end_frame + count, at)
	sort_keys()
	return true


## The travel that starts at key [param key_id], or null.
func find_travel(key_id: int) -> SFTravel:
	for travel in travels:
		if travel != null and travel.from_key == key_id:
			return travel
	return null


func sort_keys() -> void:
	keys.sort_custom(func(a: SFKey, b: SFKey) -> bool: return a.frame < b.frame)


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2: keys get ids (events bind to them); typed event_lanes replace the v1 placeholder.
			for key in keys:
				if key != null and key.id == 0:
					key.id = next_key_id
					next_key_id += 1
			var old_tracks: Variant = take_legacy(&"event_tracks", [])
			if old_tracks is Array and not (old_tracks as Array).is_empty():
				push_warning("SFAnimation %s: %d untyped v1 event tracks can't be converted; kept as notes." % [id, (old_tracks as Array).size()])
				notes += "\n[v1 event tracks] " + var_to_str(old_tracks)
			return true
		2:
			# v3: optional [member character]; older clips stay unassigned.
			return true
		3:
			# v4 (#111): undo could write a pose from another frame into a key, often the empty
			# rest pose kept before the figure was posed. A key without any bone rotation in an
			# older clip is taken as lost: it gets the pose of the key before it (else the next
			# one), so playback doesn't snap to the rest pose, and is flagged for the editor.
			_recover_lost_poses()
			return true
		4:
			# v5: contacts (#118). Older clips have none.
			return true
		5:
			# v6: exaggeration layer (#17). Older clips have none.
			return true
		6:
			# v7: physics layer (#21). Older clips have none (keys exactly as authored).
			return true
		7:
			# v8: ragdoll (#22). Older clips have none.
			return true
		8:
			# v9: travels (#105). Older clips have none.
			return true
	return super(from)


## Gives every key whose pose has no bone rotation the nearest posed key's pose and flags it
## ([member SFKey.pose_lost]). Only for clips older than format v4: from v4 on an empty pose is
## a rest pose the user keyed on purpose.
func _recover_lost_poses() -> void:
	var posed: Array[SFKey] = []
	for key in keys:
		if key != null and key.pose != null and not key.pose.bone_rotations.is_empty():
			posed.append(key)
	if posed.is_empty():
		return
	for key in keys:
		if key == null or key.pose == null or not key.pose.bone_rotations.is_empty():
			continue
		var source: SFKey = posed[0]
		for other in posed:
			if other.frame < key.frame:
				source = other
		key.pose = source.pose.duplicate(true) as SFPose
		key.pose_lost = true
		push_warning("SFAnimation %s: key at frame %d had no pose stored (#111); it now shows the key at frame %d." % [id, key.frame, source.frame])
