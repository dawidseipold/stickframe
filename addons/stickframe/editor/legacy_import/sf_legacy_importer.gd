@tool
class_name SFLegacyImporter
extends RefCounted
## Turns clips of the v44 browser prototype into [SFAnimation]s (#226, docs/legacy/V45.md).
##
## Input: the JSON written by tools/legacy_import/dump_v44.js (red's clips: 11 2D points per frame,
## sword angle, timing, markers). Output: one clip per v44 clip, one key per v44 frame.
##
## v44 draws a rigid 2D figure: every limb has the same 2D length in every frame, so nothing in the
## data says how far a limb goes towards or away from the camera. The importer therefore takes
## only the DIRECTIONS of the 2D bones and lays them on the character's own 3D body (its lengths,
## its shoulder and hip width), in the plane the game camera looks at. What v44 does encode about
## depth is used: facing (`mirrorFeet`), how far the torso is turned to the camera (`turnDepth`), where
## the head looks (`gaze`, `lookY33`) and the foot angles (`toes`). Joint limits then bring every
## joint into the body's natural range. The result is a starting point the animator fixes by hand.
##
## Not carried over: effects, smears, camera, gameplay events (#123).

## Bones in the order they are aimed: each entry is [bone, joint at its end, from point, to point]
## (v44 point indices, docs/legacy/V45.md §2). Points 3-4 are the free (left) arm, 5-6 the sword
## (right) arm; 9-10 is the leg drawn nearer the camera by default, i.e. the right leg.
const LIMB_AIMS: Array = [
	[&"LeftUpperArm", &"LeftLowerArm", 1, 3], [&"LeftLowerArm", &"LeftHand", 3, 4],
	[&"RightUpperArm", &"RightLowerArm", 1, 5], [&"RightLowerArm", &"RightHand", 5, 6],
	[&"LeftUpperLeg", &"LeftLowerLeg", 2, 7], [&"LeftLowerLeg", &"LeftFoot", 7, 8],
	[&"RightUpperLeg", &"RightLowerLeg", 2, 9], [&"RightLowerLeg", &"RightFoot", 9, 10],
]
## Back bones and the joint each one ends at, from the hips up.
const SPINE_AIMS: Array = [[&"Spine", &"Chest"], [&"Chest", &"UpperChest"], [&"UpperChest", &"Neck"]]
## Foot bone → [its toes joint, ankle point, knee point, index in v44 `toes`].
const FEET: Dictionary = {
	&"LeftFoot": [&"LeftToes", 8, 7, 0],
	&"RightFoot": [&"RightToes", 10, 9, 1],
}
## v44 attachment of the sword: 6 = right hand (red's sword hand), 4 = left hand, 0 = free.
const LOCK_RIGHT: int = 6
const WEAPON_HAND: StringName = &"RightHand"
const EPSILON: float = 1e-6

## Art pixels per metre of the v44 drawings (the game's pixel density, SFPixelLook).
var pixels_per_metre: float = 39.1
## Ult movie frames are this high and stand on y = [member movie_ground] (V45.md §4); every other
## frame stands on H - [member ground_margin].
var movie_height: int = 200
var movie_ground: float = 177.0
var ground_margin: float = 4.0
## Drawings per second of the imported clips. v44 frames last their own time (often 12-25 ms,
## shorter than one drawing at v44's nominal 20 fps), so only the game rate keeps every frame on
## screen for as long as in v44.
var authoring_rate: int = 60
## Head turn towards the camera per step of v44 `gaze` away from "looking ahead" (1 → 0 → -1).
var gaze_turn_degrees: float = 60.0
## Head pitch for v44 `lookY33` = ±1 (positive looks down).
var look_pitch_degrees: float = 20.0
## How far the back leans on its own; a v44 body leaning further tilts the whole figure (hips too).
var back_lean_degrees: float = 25.0
## Longest hold a key may get (SFKey.hold); a longer v44 frame gets an extra copy of its key.
var max_hold: int = 12
## Bring every joint inside the body's joint limits after posing.
var use_limits: bool = true
## Give every clip a floor (and walls / ledges where v44 has them) so feet and hands attach.
var add_contacts: bool = true

## Per clip, filled by [method import_clip]: the sword's angle error after posing (degrees, max
## over the frames) and notes on what could not be carried over.
var report: Dictionary = {}

var _character: SFCharacter
var _model: Node3D
var _skeleton: Skeleton3D
var _rig: SFPoseRig
var _grip: SFGripRig


func _init(character: SFCharacter) -> void:
	_character = character
	if character.model != null:
		_model = character.model.instantiate() as Node3D
	else:
		_model = SFStickmanBuilder.build(character, false)
	SFWeaponMount.apply_loadout(_model, character)
	_rig = SFPoseRig.for_model(_model, character.body)
	_skeleton = _rig.skeleton
	_grip = SFGripRig.new(_rig, _model)


## Frees the model the poses are made on. Call when done.
func free_model() -> void:
	if _model != null:
		_model.free()
		_model = null


## Reads the JSON of tools/legacy_import/dump_v44.js. Empty on error.
static func read_file(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Legacy import: cannot read %s" % path)
		return {}
	var data: Variant = JSON.parse_string(text)
	return data if data is Dictionary else {}


## Imports every clip of [param data] (or only the sources in [param only]) into [param out_dir] as
## `<source>.tres`. Returns the paths written.
func import_all(data: Dictionary, out_dir: String, only: Array = []) -> PackedStringArray:
	var written := PackedStringArray()
	DirAccess.make_dir_recursive_absolute(out_dir)
	for clip: Dictionary in data.get("clips", []):
		if not only.is_empty() and not only.has(clip.get("source", "")):
			continue
		var anim: SFAnimation = import_clip(clip)
		if anim == null:
			continue
		var path: String = out_dir.path_join("%s.tres" % clip["source"])
		if ResourceSaver.save(anim, path) == OK:
			written.append(path)
		else:
			push_error("Legacy import: cannot save %s" % path)
	return written


## One v44 clip as an animation of the character.
func import_clip(clip: Dictionary) -> SFAnimation:
	var frames: Array = clip.get("frames", [])
	if frames.is_empty():
		return null
	var source: String = clip.get("source", "clip")
	var anim := SFAnimation.new()
	anim.id = StringName("%s_%s" % [_character.id, source])
	anim.character = _character.id
	var v44_fps: int = roundi(float(clip.get("fps", 20)))
	var fps: int = clampi(authoring_rate, 1, 60)
	anim.authoring_rate = fps
	var origin: Vector2 = clip_origin(frames)
	var notes := PackedStringArray()
	var worst_angle: float = 0.0
	var frame_at: PackedInt32Array = _key_frames(frames, fps)
	var step_x: float = 0.0
	for i in frames.size():
		var f: Dictionary = frames[i]
		var pose: SFPose = _pose(f, origin, step_x)
		pose.character = _character.id
		worst_angle = maxf(worst_angle, _last_weapon_error)
		var length: int = frame_at[i + 1] - frame_at[i]
		var at: int = frame_at[i]
		# A drawing held longer than max_hold gets copies of its key, so nothing moves in between.
		while length > 0:
			var key := SFKey.new()
			key.frame = at
			key.pose = pose if at == frame_at[i] else pose.duplicate(true)
			key.hold = mini(length, max_hold)
			key.airborne = bool(f.get("air", false))
			anim.add_key(key)
			at += key.hold
			length -= key.hold
		step_x += float(f.get("step", 0.0))
	_add_markers(anim, frames, frame_at)
	if add_contacts:
		_add_contacts(anim, frames, origin)
	var phases: String = _phase_notes(frames, frame_at)
	anim.notes = "Imported from the v44 prototype (#226): %s \"%s\", %d frames (v44 %d fps), keyed at %d drawings/s with v44's frame times. A starting point to fix by hand." % [source, clip.get("name", ""), frames.size(), v44_fps, fps]
	if not phases.is_empty():
		anim.notes += "\nPhases (v44): " + phases
	if frames.any(func(q: Dictionary) -> bool: return int(q.get("lock", LOCK_RIGHT)) != LOCK_RIGHT):
		notes.append("v44 lets go of the sword in some frames; the import keeps it in the right hand")
	if not notes.is_empty():
		anim.notes += "\n" + "; ".join(notes) + "."
	report[source] = {&"weapon_error": worst_angle, &"notes": notes, &"keys": anim.keys.size()}
	return anim


## Authoring frame of each v44 frame (and the end of the clip as the last entry): the running sum
## of the v44 durations, rounded on the clip's grid, so the rhythm stays and errors never add up.
static func _key_frames(frames: Array, fps: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var ms: float = 0.0
	for f: Dictionary in frames:
		var at: int = roundi(ms * fps / 1000.0)
		if not out.is_empty():
			at = maxi(at, out[-1] + 1)
		out.append(at)
		ms += float(f.get("ms", 1000.0 / fps))
	out.append(maxi(roundi(ms * fps / 1000.0), out[-1] + 1))
	return out


## Where the clip starts: the first frame's hips on its ground (v44 pixels).
func clip_origin(frames: Array) -> Vector2:
	var f: Dictionary = frames[0]
	var hips: Array = f["p"][2]
	return Vector2(float(hips[0]) + float(f.get("worldX", 0.0)), ground_of(f))


func ground_of(f: Dictionary) -> float:
	var h: int = int(f.get("H", 64))
	return movie_ground if h == movie_height else h - ground_margin


## Which way the figure faces in a v44 frame: +1 right, -1 left. v44 has no single flag for it:
## the foot angles (`toes`) say it best where they exist; otherwise a frame drawn mirrored has
## `mirrorFeet`, and a figure turned round mid-clip (walk turn) draws its sword arm and right leg
## behind (`arm` and `leg`).
static func facing_of(f: Dictionary) -> float:
	var toes: Array = f.get("toes", [])
	if not toes.is_empty():
		var x: float = 0.0
		for angle: Variant in toes:
			x += cos(deg_to_rad(float(angle)))
		if absf(x) / toes.size() > 0.3:
			return signf(x)
	if f.get("mirrorFeet", false) or (f.get("arm", false) and f.get("leg", false)):
		return -1.0
	return 1.0


## A v44 point in stage space (metres, Y up, the clip's start at x 0, the ground at y 0).
func to_stage(f: Dictionary, q: Array, origin: Vector2, step_x: float) -> Vector3:
	var x: float = float(q[0]) + float(f.get("worldX", 0.0)) + step_x
	return Vector3((x - origin.x) / pixels_per_metre, (ground_of(f) - float(q[1])) / pixels_per_metre, 0.0)


var _last_weapon_error: float = 0.0


## The pose of one v44 frame on the character.
func _pose(f: Dictionary, origin: Vector2, step_x: float) -> SFPose:
	_rig.reset_all()
	_grip.apply_from(SFPose.new())
	_rig.use_limits = false
	var pts: Array[Vector3] = []
	for q: Array in f["p"]:
		pts.append(to_stage(f, q, origin, step_x))
	var facing: float = facing_of(f)
	# Whole figure: faces +X (or -X), turned towards the camera (+Z) as far as v44 widens the
	# shoulders and hips (`turnDepth`, 0 = profile, 1 = facing the camera), hips on the v44 hips.
	var turn: float = asin(clampf(float(f.get("turnDepth", 0.0)), 0.0, 1.0))
	var yaw: float = (PI if facing < 0.0 else 0.0) - facing * turn
	var root: int = _skeleton.find_bone("Root")
	_skeleton.set_bone_pose_rotation(root, Quaternion(Vector3.UP, yaw))
	_skeleton.set_bone_pose_position(root, _skeleton.get_bone_pose_position(root) + pts[2] - _rig.get_bone_transform(&"Hips").origin)
	# A body leaning further than the back can bend (lying, diving, crawling) tilts as a whole.
	var back: Vector3 = pts[1] - pts[2]
	var lean: float = Vector3.UP.signed_angle_to(back, Vector3(0, 0, 1)) if back.length() > EPSILON else 0.0
	var tilt: float = signf(lean) * maxf(0.0, absf(lean) - deg_to_rad(back_lean_degrees))
	if absf(tilt) > EPSILON:
		_rig.rotate_figure(Vector3(0, 0, 1), tilt)
	# Back: the curve v44 draws from the hips to the chest, bowed by `bend` pixels.
	var bow: Vector3 = _bow(f, pts)
	for i in SPINE_AIMS.size():
		var a: float = float(i) / SPINE_AIMS.size()
		var b: float = float(i + 1) / SPINE_AIMS.size()
		_aim(SPINE_AIMS[i][0], SPINE_AIMS[i][1], _spine_point(pts, bow, b) - _spine_point(pts, bow, a))
	_aim(&"Neck", &"Head", pts[0] - pts[1])
	for aim: Array in LIMB_AIMS:
		_aim(aim[0], aim[1], pts[aim[3]] - pts[aim[2]])
	_aim_feet(f, pts, facing)
	_turn_head(f, facing)
	# Sword: in the right hand at v44's angle (0 = right, +90 = down); held with both hands if v44 says so.
	var weapon_dir := Vector3(cos(deg_to_rad(float(f.get("a", 0.0)))), -sin(deg_to_rad(float(f.get("a", 0.0)))), 0.0)
	if _grip.has_grip(WEAPON_HAND):
		_aim_weapon(weapon_dir)
	if use_limits:
		_rig.limit_pose()
		if _grip.has_grip(WEAPON_HAND):
			_aim_weapon(weapon_dir, false)
			_rig.limit_pose()
	if _grip.has_grip(WEAPON_HAND) and f.get("both", false) and _grip.can_support(WEAPON_HAND):
		_grip.set_support(WEAPON_HAND, true)
		_rig.solve_pins()
	_last_weapon_error = rad_to_deg(_weapon_axis().angle_to(weapon_dir)) if _grip.has_grip(WEAPON_HAND) else 0.0
	_put_feet_at_height(f, pts)
	var pose: SFPose = _rig.capture()
	_grip.capture_into(pose)
	pose.pins.clear()
	return pose


## The control point v44 bows the back towards (its spine()).
func _bow(f: Dictionary, pts: Array[Vector3]) -> Vector3:
	var mid: Vector3 = (pts[1] + pts[2]) * 0.5
	var up: Vector3 = pts[1] - pts[2]
	# v44: polar(mid, bend, angleOf(hips, chest) + 90°) in screen space (Y down) = the back's
	# direction turned a quarter clockwise on screen, i.e. counter-clockwise here with Y up.
	var side := Vector3(up.y, -up.x, 0.0).normalized() if up.length() > EPSILON else Vector3.ZERO
	return mid - side * float(f.get("bend", 0.0)) / pixels_per_metre


## Point at share [param t] of the back, from the hips (0) to the chest (1).
static func _spine_point(pts: Array[Vector3], bow: Vector3, t: float) -> Vector3:
	var mid: Vector3 = (pts[1] + pts[2]) * 0.5
	return pts[2].lerp(pts[1], t) + (bow - mid) * 4.0 * t * (1.0 - t)


## Turns [param bone] (shortest turn, through its own joint) so the joint [param child] lies along
## [param dir] from it.
func _aim(bone: StringName, child: StringName, dir: Vector3) -> void:
	if dir.length() < EPSILON or _skeleton.find_bone(String(bone)) < 0 or _skeleton.find_bone(String(child)) < 0:
		return
	var from: Vector3 = _rig.get_bone_transform(child).origin - _rig.get_bone_transform(bone).origin
	_turn_global(bone, _arc(from, dir))


func _aim_feet(f: Dictionary, pts: Array[Vector3], facing: float) -> void:
	var toes: Array = f.get("toes", [])
	for foot: StringName in FEET:
		var info: Array = FEET[foot]
		var dir: Vector3
		if toes.size() > int(info[3]):
			var angle: float = deg_to_rad(float(toes[info[3]]))
			dir = Vector3(cos(angle), -sin(angle), 0.0)
		elif f.get("air", false):
			# In the air v44 points the foot square to the shin, forwards.
			var shin: Vector3 = pts[info[1]] - pts[info[2]]
			dir = Vector3(-shin.y, shin.x, 0.0)
			if dir.x * facing < 0.0:
				dir = -dir
		else:
			dir = Vector3(facing, 0.0, 0.0)
		# The toes joint sits a little below the ankle in the rest: aim along the rest slope.
		var rest: Vector3 = _skeleton.get_bone_rest(_skeleton.find_bone(String(info[0]))).origin
		var slope: float = atan2(-rest.y, Vector2(rest.x, rest.z).length())
		dir = Basis(Vector3(0, 0, 1), -slope * signf(dir.x if absf(dir.x) > EPSILON else facing)) * dir
		_aim(foot, info[0], dir)


## Head turn from v44 `gaze` (1 ahead, 0 at the camera, -1 back) and `lookY33` (down +).
func _turn_head(f: Dictionary, facing: float) -> void:
	var gaze: float = float(f.get("gaze", facing)) * facing
	var yaw: float = deg_to_rad(gaze_turn_degrees) * (1.0 - clampf(gaze, -1.0, 1.0))
	if absf(yaw) > EPSILON:
		_turn_global(&"Head", Basis(Vector3.UP, -facing * yaw))
	var look: float = float(f.get("lookY33", 0.0))
	if absf(look) > EPSILON:
		var side: Vector3 = _rig.get_bone_transform(&"Head").basis * Vector3(0, 0, 1)
		_turn_global(&"Head", Basis(side.normalized(), -deg_to_rad(look_pitch_degrees) * look))


## Turns the sword towards [param dir]: first in the hand (the grip rules limit it), the rest with
## the wrist ([param wrist] false: only the grip, after the limits moved the wrist).
func _aim_weapon(dir: Vector3, wrist: bool = true) -> void:
	var axis: Vector3 = _weapon_axis()
	var turn: Vector3 = axis.cross(dir)
	if turn.length() > EPSILON:
		_grip.rotate_global(WEAPON_HAND, turn.normalized(), axis.angle_to(dir))
	if wrist:
		_turn_global(WEAPON_HAND, _arc(_weapon_axis(), dir))


func _weapon_axis() -> Vector3:
	return (_grip.get_grip_transform(WEAPON_HAND).basis * _grip.get_handle_axis(WEAPON_HAND)).normalized()


## Moves the figure up or down so its lowest ankle is as high above the ground as v44's lowest
## ankle: the body's legs are not v44's length, so the hips height follows the feet, not v44.
func _put_feet_at_height(f: Dictionary, pts: Array[Vector3]) -> void:
	var wanted: float = minf(pts[8].y, pts[10].y) + _rig.sole_height
	var lowest: float = minf(_rig.get_bone_transform(&"LeftFoot").origin.y, _rig.get_bone_transform(&"RightFoot").origin.y)
	_rig.move_figure(Vector3(0.0, wanted - lowest, 0.0))


func _turn_global(bone: StringName, turn: Basis) -> void:
	var idx: int = _skeleton.find_bone(String(bone))
	if idx < 0:
		return
	var parent: int = _skeleton.get_bone_parent(idx)
	var parent_basis: Basis = _rig.get_bone_transform(_skeleton.get_bone_name(parent)).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var now: Basis = _rig.get_bone_transform(bone).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(idx, (parent_basis.inverse() * (turn * now)).orthonormalized().get_rotation_quaternion())


static func _arc(from: Vector3, to: Vector3) -> Basis:
	if from.length() < EPSILON or to.length() < EPSILON:
		return Basis.IDENTITY
	var axis: Vector3 = from.normalized().cross(to.normalized())
	if axis.length() < EPSILON:
		# Opposite directions: half a turn about the camera axis keeps the bone in the view plane.
		return Basis(Vector3(0, 0, 1), PI) if from.dot(to) < 0.0 else Basis.IDENTITY
	return Basis(axis.normalized(), from.angle_to(to))


## Phase markers from the v44 frame flags: in, out, air cut, return, impact, cancel windows.
static func _add_markers(anim: SFAnimation, frames: Array, frame_at: PackedInt32Array) -> void:
	var singles: Dictionary = {"cutIn": &"in", "cutOut": &"out", "airCut": &"air_cut", "return36": &"return", "impact": &"impact"}
	var cancel_start: int = -1
	for i in frames.size():
		var f: Dictionary = frames[i]
		for flag: String in singles:
			if f.get(flag, false):
				var m := SFMarker.new()
				m.kind = singles[flag]
				m.frame = frame_at[i]
				anim.markers.append(m)
		var cancel: bool = f.get("cancel36", false)
		if cancel and cancel_start < 0:
			cancel_start = i
		if cancel_start >= 0 and (not cancel or i == frames.size() - 1):
			var m := SFMarker.new()
			m.kind = &"cancel"
			m.frame = frame_at[cancel_start]
			m.end_frame = frame_at[i if cancel else i - 1]
			anim.markers.append(m)
			cancel_start = -1


## A floor, plus a wall and its top edge where v44 draws one (`wall31` x, `lip31` y).
func _add_contacts(anim: SFAnimation, frames: Array, origin: Vector2) -> void:
	anim.contacts.append(SFContact.make(SFContact.Kind.PLANE, Transform3D.IDENTITY, "Floor"))
	for f: Dictionary in frames:
		if not f.has("wall31"):
			continue
		var x: float = (float(f["wall31"]) + float(f.get("worldX", 0.0)) - origin.x) / pixels_per_metre
		var hips_x: float = (float(f["p"][2][0]) + float(f.get("worldX", 0.0)) - origin.x) / pixels_per_metre
		var towards: float = signf(hips_x - x) if not is_equal_approx(hips_x, x) else -1.0
		# A plane's normal is its local +Y: turn it to face the figure.
		var wall_basis := Basis(Vector3(0, 0, 1), -towards * PI * 0.5)
		anim.contacts.append(SFContact.make(SFContact.Kind.PLANE, Transform3D(wall_basis, Vector3(x, 0, 0)), "Wall"))
		if f.has("lip31"):
			var y: float = (ground_of(f) - float(f["lip31"])) / pixels_per_metre
			anim.contacts.append(SFContact.make(SFContact.Kind.LINE, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, y, 0)), "Ledge"))
		break


## "0-5 Rozbieg, 6-9 Odbicie, ..." from v44's phase names, in authoring frames.
static func _phase_notes(frames: Array, frame_at: PackedInt32Array) -> String:
	var parts := PackedStringArray()
	var name: String = ""
	var start: int = 0
	for i in frames.size() + 1:
		var n: String = ""
		if i < frames.size():
			var f: Dictionary = frames[i]
			n = str(f.get("phase", ""))
			if n.is_empty():
				n = str(f.get("part35", ""))
		if i == frames.size() or n != name:
			if not name.is_empty():
				parts.append("%d-%d %s" % [frame_at[start], frame_at[i] - 1, name])
			name = n
			start = i
	return ", ".join(parts)
