@tool
class_name SFStickImporter
extends RefCounted
## Imports v44 prototype clips 1:1 as stick clips (#228, docs/STICK_MODEL.md). Editor only.
##
## Each v44 frame becomes one SFStickKey holding v44's 11 points and weapon unchanged, so the side
## view draws the same pixels as v44. Only depth is added: the arm and leg v44 draws in front get
## Z + [member limb_depth], the others Z - [member limb_depth]. Timing as in the 3D import (#226):
## keys on the running sum of v44's frame times at [member rate] drawings/s, each held until the
## next key, so nothing is inbetweened. Effects, camera and gameplay data are left out.

## v44 `lock` values: 6 right hand, 4 left hand, 0 free.
const LOCK_FREE: int = 0

## Drawings per second of the imported clips (one per game tick).
var rate: int = 60
## Depth of the near / far arm and leg, stick pixels.
var limb_depth: float = 3.0
## Ult movie frames are this high and stand on y = [member movie_ground]; every other frame stands
## on H - [member ground_margin] (docs/legacy/V45.md §4).
var movie_height: int = 200
var movie_ground: float = 177.0
var ground_margin: float = 4.0
## A hand or foot this close to the floor or the wall (stick pixels) is pinned there.
var pin_margin: float = 0.6
## Bring v44's own effects along as effect lanes: the steel trail and body smears it drew on every
## clip, and the fire on red's cleaver where v44 had it (Dawid 2026-12-21: red must burn).
var with_effects: bool = true

var _character: StringName
var _color: Color


func _init(character_id: StringName = &"red", color: Color = Color("#ff394b")) -> void:
	_character = character_id
	_color = color


## Imports every clip of [param data] (the v44 dump, tools/legacy_import/) into [param out_dir] as
## `<source>.tres`. [param only] limits it to these sources. Returns the written paths.
func import_all(data: Dictionary, out_dir: String, only: Array = []) -> PackedStringArray:
	if data.has("hex"):
		_color = Color(String(data["hex"]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var written := PackedStringArray()
	for c: Dictionary in data.get("clips", []):
		var source: String = c.get("source", "")
		if source.is_empty() or (not only.is_empty() and not only.has(source)):
			continue
		var clip: SFStickClip = import_clip(c)
		if clip == null:
			continue
		var path: String = out_dir.path_join(source + ".tres")
		if ResourceSaver.save(clip, path) == OK:
			written.append(path)
		else:
			push_error("SFStickImporter: could not save %s" % path)
	return written


func import_clip(c: Dictionary) -> SFStickClip:
	var frames: Array = c.get("frames", [])
	if frames.is_empty():
		return null
	var source: String = c.get("source", "clip")
	var clip := SFStickClip.new()
	clip.id = StringName(source)
	clip.character = _character
	clip.color = _color
	clip.rate = rate
	var frame_at: PackedInt32Array = SFLegacyImporter._key_frames(frames, rate)
	# A whole-pixel origin keeps v44's sub-pixel positions, so the drawing stays pixel-exact.
	var origin_x: float = floorf(float(frames[0]["p"][2][0]) + float(frames[0].get("worldX", 0.0)))
	var step_x: float = 0.0
	for i in frames.size():
		var f: Dictionary = frames[i]
		var key := SFStickKey.new()
		key.frame = frame_at[i]
		key.hold = frame_at[i + 1] - frame_at[i]
		key.pose = pose_of(f, origin_x, step_x)
		clip.keys.append(key)
		step_x += float(f.get("step", 0.0))
	var temp := SFAnimation.new()
	SFLegacyImporter._add_markers(temp, frames, frame_at)
	clip.markers = temp.markers
	var v44_fps: int = roundi(float(c.get("fps", 20)))
	clip.notes = "Imported 1:1 from the v44 prototype (#228): %s \"%s\", %d frames (v44 %d fps), one key per frame with v44's frame time at %d drawings/s. v44's trail, smears and weapon fire come as effect lanes." % [source, c.get("name", ""), frames.size(), v44_fps, rate]
	var phases: String = SFLegacyImporter._phase_notes(frames, frame_at)
	if not phases.is_empty():
		clip.notes += "\nPhases (v44): " + phases
	var walled: Array = frames.filter(func(q: Dictionary) -> bool: return q.has("wall31"))
	if not walled.is_empty():
		var w: Dictionary = walled[0]
		var j: int = frames.find(w)
		var wall_step: float = 0.0
		for k in j:
			wall_step += float(frames[k].get("step", 0.0))
		clip.wall_x = float(w["wall31"]) + float(w.get("worldX", 0.0)) + wall_step - origin_x
		if w.has("lip31"):
			clip.wall_top = float(w["lip31"]) - ground_of(w)
	# Hands and feet resting on the floor or the wall are pinned there, so posing keeps them put.
	for key in clip.keys:
		var pins := PackedInt32Array()
		for i in SFStickRig.ENDS:
			var p: Vector3 = key.pose.points[i]
			if clip.snap_point(p, pin_margin).distance_to(p) <= pin_margin and (absf(p.y) <= pin_margin or clip.has_wall()):
				if not (key.pose.airborne and absf(p.y) > pin_margin):
					pins.append(i)
		key.pose.pinned = pins
	clip.loop = not source.begins_with("ult")
	if with_effects:
		_add_effects(clip, c, frame_at)
	return clip


## v44's effects of clip [param c] as effect lanes. v44 trails every weapon swing (its `physics`
## sets the trail's life, width and speed threshold), smears fast limbs unless `edgeOff`, and puts
## flames on the cleaver on frames with `fire` (strength fire × flames %).
func _add_effects(clip: SFStickClip, c: Dictionary, frame_at: PackedInt32Array) -> void:
	var frames: Array = c["frames"]
	var physics: Dictionary = c.get("physics", {})
	var armed: bool = frames.any(func(f: Dictionary) -> bool: return int(f.get("w", 0)) != 0)
	if armed:
		var t := SFStickEffect.make(&"weapon_trail", 0)
		t.length = 0
		t.size = float(physics.get("width", 100.0)) / 100.0
		t.life_ms = float(physics.get("life", 0.0))
		t.threshold = float(physics.get("threshold", 0.0))
		clip.effects.append(t)
	if not bool(c.get("edgeOff", false)):
		var sm := SFStickEffect.make(&"body_smear", 0)
		sm.length = 0
		clip.effects.append(sm)
	var flames: float = float(physics.get("flames", 100.0)) / 100.0
	var first: int = -1
	var last: int = -1
	for j in frames.size():
		var f: Dictionary = frames[j]
		if float(f.get("fire", 0.0)) > 0.0 and int(f.get("w", 0)) == SFStickPose.Weapon.CLEAVER and not f.get("muteArt", false):
			if first < 0:
				first = j
			last = j
	if first < 0:
		return
	var fire := SFStickEffect.make(&"fire_trail", frame_at[first])
	fire.length = frame_at[last + 1] - frame_at[first]
	var track := PackedVector2Array()
	var prev: float = -1.0
	for j in range(first, last + 1):
		var strength: float = float(frames[j].get("fire", 0.0)) * flames / SFStickFx.FIRE_ENERGY
		if not is_equal_approx(strength, prev):
			track.append(Vector2(frame_at[j] - frame_at[first], snappedf(strength, 0.001)))
			prev = strength
	fire.size = track[0].y
	if track.size() > 1:
		fire.size_track = track
	clip.effects.append(fire)


func ground_of(f: Dictionary) -> float:
	var h: int = int(f.get("H", 64))
	return movie_ground if h == movie_height else h - ground_margin


## One v44 frame as a stick pose: the frame's points moved so the clip starts at x 0 and the ground
## is y 0, plus depth for the near and far limbs.
func pose_of(f: Dictionary, origin_x: float, step_x: float) -> SFStickPose:
	var pose := SFStickPose.new()
	var dx: float = float(f.get("worldX", 0.0)) + step_x - origin_x
	var dy: float = -ground_of(f)
	var front: int = 3 if f.get("arm", false) else 5
	var near_leg: int = 7 if f.get("leg", false) else 9
	var pts := PackedVector3Array()
	var p: Array = f["p"]
	for i in SFStickRig.COUNT:
		var z: float = 0.0
		if i in [3, 4]:
			z = limb_depth if front == 3 else -limb_depth
		elif i in [5, 6]:
			z = limb_depth if front == 5 else -limb_depth
		elif i in [7, 8]:
			z = limb_depth if near_leg == 7 else -limb_depth
		elif i in [9, 10]:
			z = limb_depth if near_leg == 9 else -limb_depth
		pts.append(Vector3(float(p[i][0]) + dx, float(p[i][1]) + dy, z))
	pose.points = pts
	pose.weapon = clampi(int(f.get("w", 0)), 0, 5) as SFStickPose.Weapon
	pose.weapon_angle = float(f.get("a", 0.0))
	pose.weapon_size = float(f.get("size", 1.0))
	if f.has("second"):
		pose.weapon_second_angle = float(f["second"])
	var lock: int = int(f.get("lock", 6))
	pose.weapon_hand = -1 if lock == LOCK_FREE else lock
	if f.has("free"):
		var free: Array = f["free"]
		var hand_z: float = pts[6].z
		pose.weapon_free = Vector3(float(free[0]) + dx, float(free[1]) + dy, hand_z)
	pose.both_hands = bool(f.get("both", false))
	if f.has("socket"):
		pose.grip_socket = float(f["socket"])
	if f.get("behind24", false):
		pose.weapon_layer = -1.0
	elif f.get("frontProp", false):
		pose.weapon_layer = 5.5
	else:
		pose.weapon_layer = 4.0
	pose.bend = float(f.get("bend", 0.0))
	pose.gaze = float(f.get("gaze", 0.0))
	pose.look_y = float(f.get("lookY33", 0.0))
	pose.turn = float(f.get("turnDepth", 0.0))
	if f.has("toes"):
		pose.toes = PackedFloat32Array(f["toes"])
	pose.mirror_feet = bool(f.get("mirrorFeet", false))
	pose.airborne = bool(f.get("air", false))
	return pose
