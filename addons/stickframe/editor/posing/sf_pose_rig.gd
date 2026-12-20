@tool
class_name SFPoseRig
extends RefCounted
## Posing operations on a stickman [Skeleton3D] (#12), without any UI: the viewport tools call these.
##
## Pivot-style dragging: every joint is a handle that turns the bone it ENDS (the knee turns the
## thigh, the ankle the shin, the wrist the forearm). The bone turns about the view axis through
## its own joint, so its length and its depth along the view axis never change. The hips handle
## moves the whole figure. Pinned hands and feet keep their place and orientation while the rest
## moves; their elbow or knee keeps its bend side, so a limb never flips.
##
## All positions are in the skeleton's space (the UI converts from world space). Bone names follow
## SkeletonProfileHumanoid; the rests must carry no rotation (as [SFStickmanBuilder] makes them),
## which keeps [method mirror] exact.

## Handle on the hips: moves the whole figure.
const HIPS: StringName = &"Hips"
## Handle on the neck: bends the spine chain (shares in [member SFPosingSettings.spine_shares]).
const NECK: StringName = &"Neck"
const SPINE: Array[StringName] = [&"Spine", &"Chest", &"UpperChest"]
const ROOT: StringName = &"Root"

## Handle (the joint at the end of a bone) → the bone it turns.
const TURNS: Dictionary[StringName, StringName] = {
	&"Head": &"Neck",
	&"LeftUpperArm": &"LeftShoulder", &"LeftLowerArm": &"LeftUpperArm", &"LeftHand": &"LeftLowerArm",
	&"RightUpperArm": &"RightShoulder", &"RightLowerArm": &"RightUpperArm", &"RightHand": &"RightLowerArm",
	&"LeftLowerLeg": &"LeftUpperLeg", &"LeftFoot": &"LeftLowerLeg", &"LeftToes": &"LeftFoot",
	&"RightLowerLeg": &"RightUpperLeg", &"RightFoot": &"RightLowerLeg", &"RightToes": &"RightFoot",
}

## Pinnable end bone → [upper bone, lower bone] of its limb.
const LIMBS: Dictionary[StringName, Array] = {
	&"LeftHand": [&"LeftUpperArm", &"LeftLowerArm"],
	&"RightHand": [&"RightUpperArm", &"RightLowerArm"],
	&"LeftFoot": [&"LeftUpperLeg", &"LeftLowerLeg"],
	&"RightFoot": [&"RightUpperLeg", &"RightLowerLeg"],
}

const EPSILON: float = 1e-6
## Bones with several children: which one gives the bone's direction (for its twist).
const MAIN_CHILD: Dictionary[StringName, StringName] = {&"UpperChest": &"Neck", &"Hips": &"Spine"}
## Direction of an end bone without a child or a tip handle.
const DEFAULT_DIRECTION: Dictionary[StringName, Vector3] = {
	&"LeftHand": Vector3.DOWN, &"RightHand": Vector3.DOWN, &"LeftToes": Vector3.RIGHT, &"RightToes": Vector3.RIGHT,
}

var skeleton: Skeleton3D
var settings: SFPosingSettings
## Height of the sole below the ankle joint, used by [method put_on_ground].
var sole_height: float = 0.0
## Joint limits (#93) every posing operation keeps to while [member use_limits] is on.
var limits: SFJointLimits = SFJointLimits.make_default()
var use_limits: bool = false
## Bisection steps that find how far an edit goes before a joint reaches its limit.
const LIMIT_STEPS: int = 10
## Degrees a joint may be past its limit and still count as inside (#107). A joint clamped onto
## its limit (Fix joints, a stopped drag) sits on the boundary; float noise from the next edit
## must not read as "it left its limits" and freeze every later edit that touches it.
const LIMIT_TOLERANCE: float = 0.25
## Length used for a bone with no child and no tip (limit fans only), metres.
const DEFAULT_BONE_LENGTH: float = 0.1
## Hinges (#107): with limits on, dragging the joint at their end bends them about their own hinge
## axis, towards the cursor's projection on the limb's bend plane, instead of about the view axis.
const HINGES: Array[StringName] = [&"LeftLowerLeg", &"RightLowerLeg", &"LeftLowerArm", &"RightLowerArm"]
## Steps of a quarter turn each way tried when the forearm turns to help the wrist hold (#124).
const FOREARM_TWIST_STEPS: int = 18
## Steps of half a turn tried when a pinned foot or hand must turn in the view plane to stay inside.
const END_TURN_STEPS: int = 90
var _in_edit: bool = false
## The joint that stopped (or was clamped in) the last edit made with joint limits on (#110):
## {bone, axis (&"bend", &"side" or &"twist"), value (where it stops), range (Vector2, degrees)}; empty when the
## edit went through freely.
var last_stop: Dictionary = {}
## While a drag runs: the view axis. Limbs solved onto their pins keep their elbow or knee at the
## same depth along it, so a 2D drag never moves anything out of the view plane.
var _lock_normal: Vector3 = Vector3.ZERO

## Tip handles on bones without a child joint (stump end, top of the head):
## handle → [bone, offset in the bone's frame]. They turn that bone.
var _tips: Dictionary[StringName, Array] = {}
## Pinned end bone → its kept transform (skeleton space).
var _pins: Dictionary[StringName, Transform3D] = {}
## Hand or foot that follows a moving target (the second hand on a weapon) → Callable returning
## the target position in skeleton space. Solved after the pins.
var _follows: Dictionary[StringName, Callable] = {}
## Contacts hands and feet attach to (#118), usually the clip's [member SFAnimation.contacts].
var contacts: Array[SFContact] = []
## Hand → fist centre in the hand bone's frame ("fists" body metadata): where a grip holds a bar.
var fists: Dictionary = {}
## Hand → the axis through the fist in the hand bone's frame (a bar or handle runs along it).
var grip_axes: Dictionary = {}
## Pinned end that is attached to a contact → that contact. Its pin slides along the contact.
var _attached: Dictionary[StringName, SFContact] = {}


func _init(p_skeleton: Skeleton3D, p_settings: SFPosingSettings = null) -> void:
	skeleton = p_skeleton
	settings = p_settings if p_settings != null else SFPosingSettings.new()


## A rig for a stickman made by [SFStickmanBuilder] from [param body]: tips on the hands and the
## head, sole height from the ankle height.
static func for_stickman(p_skeleton: Skeleton3D, body: SFBodyParams, p_settings: SFPosingSettings = null) -> SFPoseRig:
	var rig := SFPoseRig.new(p_skeleton, p_settings)
	var k: float = SFStickmanBuilder.scale_of(body)
	rig.add_tip(&"LeftHandTip", &"LeftHand", Vector3(0, -body.hand * k, 0))
	rig.add_tip(&"RightHandTip", &"RightHand", Vector3(0, -body.hand * k, 0))
	rig.add_tip(&"HeadTop", &"Head", Vector3(0, body.head_radius * k * 2.0, 0))
	rig.sole_height = body.ankle_height * k
	return rig


## A rig for whatever [SFStickman] shows: a ready-made body carries its tips and sole height as
## metadata ("pose_tips", "sole_height"); a generated one gets them from [param body].
static func for_model(model: Node3D, body: SFBodyParams, p_settings: SFPosingSettings = null) -> SFPoseRig:
	var skeleton: Skeleton3D = model.get_node_or_null(^"Skeleton") as Skeleton3D
	if skeleton == null:
		return null
	if not model.has_meta(&"pose_tips"):
		return for_stickman(skeleton, body, p_settings)
	var rig := SFPoseRig.new(skeleton, p_settings)
	var tips: Dictionary = model.get_meta(&"pose_tips")
	for handle: StringName in tips:
		rig.add_tip(handle, tips[handle][0], tips[handle][1])
	rig.sole_height = model.get_meta(&"sole_height", 0.0)
	rig.fists = model.get_meta(&"fists", {})
	# The weapon hand's handle axis, mirrored for the other hand (the bodies are symmetric).
	var grips: Dictionary = model.get_meta(&"grips", {})
	for hand: StringName in grips:
		var axis: Vector3 = grips[hand][&"axis"]
		rig.grip_axes[hand] = axis
		rig.grip_axes[_swap_side(hand)] = _mirror_v(axis)
	return rig


func add_tip(handle: StringName, bone: StringName, offset: Vector3) -> void:
	_tips[handle] = [bone, offset]


# --- Handles -------------------------------------------------------------------------------------

## Every handle the skeleton has.
func get_handles() -> Array[StringName]:
	var out: Array[StringName] = []
	if _has(HIPS):
		out.append(HIPS)
	if _has(NECK):
		out.append(NECK)
	for h: StringName in TURNS:
		if _has(h) and _has(TURNS[h]):
			out.append(h)
	for h: StringName in _tips:
		if _has(_tips[h][0]):
			out.append(h)
	return out


func get_handle_position(handle: StringName) -> Vector3:
	if _tips.has(handle):
		return _global(_idx(_tips[handle][0])) * (_tips[handle][1] as Vector3)
	return _global(_idx(handle)).origin


## Transform of [param bone] in the skeleton's space, up to date after every change.
func get_bone_transform(bone: StringName) -> Transform3D:
	var idx: int = _idx(bone)
	return _global(idx) if idx >= 0 else Transform3D.IDENTITY


## Joints that only the 3D rings use (#109): the hip joints, where the thighs start. They have no
## 2D drag (in the side view they sit on the hips handle).
const RING_ONLY: Array[StringName] = [&"LeftUpperLeg", &"RightUpperLeg"]


## The bone the 3D rings on [param handle] turn (#109): the bone that starts at that joint, so the
## rings sit on the clicked joint and turn about it (the knee's rings bend the shin, the ankle's turn
## the foot). The neck's rings turn the back (spread over the spine, like a neck drag), a tip's
## (stump end, top of the head, toe tip) turn the bone it ends, the hips' the hips. &"" for none.
func get_ring_bone(handle: StringName) -> StringName:
	if _tips.has(handle):
		return _tips[handle][0]
	if handle == NECK:
		return SPINE[SPINE.size() - 1]
	if handle == HIPS or TURNS.has(handle) or handle in RING_ONLY:
		return handle if _has(handle) else &""
	return &""


## The bone a drag on [param handle] turns, or &"" for the hips handle.
func get_turned_bone(handle: StringName) -> StringName:
	if _tips.has(handle):
		return _tips[handle][0]
	if handle == NECK:
		return SPINE[SPINE.size() - 1]
	return TURNS.get(handle, &"")


## Drags [param handle] towards [param target] in the plane whose normal is [param view_normal]
## (the camera's view axis). See the class description for what each handle does.
## With joint limits on, the drag stops where the first joint reaches its limit, so everything
## stays in the view plane (a limit never pushes a bone out of it).
func drag_handle(handle: StringName, target: Vector3, view_normal: Vector3) -> void:
	var n: Vector3 = view_normal.normalized()
	var start: Vector3 = _pins[handle].origin if _pins.has(handle) else get_handle_position(handle)
	_lock_normal = n
	_within_limits(func(f: float) -> void: _drag(handle, start.lerp(target, f), n), _driven_by(handle))
	_lock_normal = Vector3.ZERO


## The bone a drag of [param handle] turns directly (it is clamped onto its limit instead of
## stopping the drag, #107), or none for the hips, pinned ends and limbs solved onto a pin.
func _driven_by(handle: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if handle == HIPS or handle == NECK or _follows.has(handle) or _pins.has(handle):
		return out
	if not _pinned_limb_with_mid(handle).is_empty():
		return out
	var bone: StringName = get_turned_bone(handle)
	if not bone.is_empty():
		out.append(bone)
	return out


func _drag(handle: StringName, target: Vector3, n: Vector3) -> void:
	if handle == HIPS:
		var from: Vector3 = get_handle_position(HIPS)
		_move_figure(_flatten(target - from, n))
		return
	if _follows.has(handle):
		return  # it goes where its target is (the weapon decides)
	if _pins.has(handle):
		# Moving a pinned hand or foot moves its pin.
		var pin: Transform3D = _pins[handle]
		pin.origin += _flatten(target - pin.origin, n)
		_pins[handle] = pin
		_keep_on_contact(handle)
		_solve_limb(handle)
		return
	var pinned_end: StringName = _pinned_limb_with_mid(handle)
	if not pinned_end.is_empty():
		# Dragging the elbow or knee of a pinned limb swings its bend towards the cursor.
		var upper: Vector3 = _global(_idx(LIMBS[pinned_end][0])).origin
		var pole: Vector3 = get_handle_position(handle) + _flatten(target - get_handle_position(handle), n) - upper
		_solve_limb(pinned_end, pole)
		return
	if handle == NECK:
		_bend_spine(target, n)
	else:
		var bone: StringName = get_turned_bone(handle)
		if bone.is_empty():
			return
		var pivot: Vector3 = _global(_idx(bone)).origin
		var angle: float = _plane_angle(get_handle_position(handle) - pivot, target - pivot, n)
		if not (use_limits and HINGES.has(bone) and _bend_hinge(bone, Basis(n, angle))):
			_rotate_global(_idx(bone), Basis(n, angle))
		_refresh_pin(bone)
	solve_pins()


## Turns [param bone] by [param angle] (radians) about one of its own axes ([param local_axis] in
## the bone's frame). This is what a 3D ring does: the axis never depends on the camera.
func rotate_bone(bone: StringName, local_axis: Vector3, angle: float) -> void:
	_within_limits(func(f: float) -> void: _rotate_bone(bone, local_axis, angle * f), [bone])


func _rotate_bone(bone: StringName, local_axis: Vector3, angle: float) -> void:
	var idx: int = _idx(bone)
	if idx < 0:
		return
	var q: Quaternion = skeleton.get_bone_pose_rotation(idx)
	skeleton.set_bone_pose_rotation(idx, (q * Quaternion(local_axis.normalized(), angle)).normalized())
	_refresh_pin(bone)
	solve_pins()


## Turns [param bone] by [param angle] (radians) about [param axis] given in the skeleton's space,
## through its own joint (#105: the gait generator leans, twists and swings in body axes).
func rotate_bone_global(bone: StringName, axis: Vector3, angle: float) -> void:
	var idx: int = _idx(bone)
	if idx < 0 or axis.length() < EPSILON:
		return
	_within_limits(func(f: float) -> void:
		_rotate_global(idx, Basis(axis.normalized(), angle * f))
		_refresh_pin(bone)
		solve_pins(), [bone])


## Turns the torso about its own up axis by [param angle], spread over the hips and the three
## spine bones ([member SFPosingSettings.twist_shares]) so it twists like a real back (#20).
func twist_torso(angle: float) -> void:
	_within_limits(func(f: float) -> void: _twist_torso(angle * f))


func _twist_torso(angle: float) -> void:
	var bones: Array[StringName] = [HIPS, &"Spine", &"Chest", &"UpperChest"]
	var total: float = 0.0
	for share in settings.twist_shares:
		total += share
	if total <= 0.0:
		return
	for i in bones.size():
		var idx: int = _idx(bones[i])
		if idx < 0 or i >= settings.twist_shares.size():
			continue
		var q: Quaternion = skeleton.get_bone_pose_rotation(idx)
		skeleton.set_bone_pose_rotation(idx, (q * Quaternion(Vector3.UP, angle * settings.twist_shares[i] / total)).normalized())
	solve_pins()


## Puts every foot that is near the ground flat on it: sole level, heading kept, pinned there.
func put_feet_flat(tolerance: float) -> void:
	for foot: StringName in [&"LeftFoot", &"RightFoot"]:
		var idx: int = _idx(foot)
		if idx < 0:
			continue
		var t: Transform3D = _global(idx)
		if t.origin.y - sole_height > tolerance:
			continue
		var toes: Vector3 = _global(_idx(StringName(String(foot).replace("Foot", "Toes")))).origin
		var rest_dir: Vector3 = skeleton.get_bone_rest(_idx(StringName(String(foot).replace("Foot", "Toes")))).origin
		var heading := Vector2(toes.x - t.origin.x, toes.z - t.origin.z)
		var rest_heading := Vector2(rest_dir.x, rest_dir.z)
		var yaw: float = 0.0
		if heading.length() > 1e-4 and rest_heading.length() > 1e-4:
			yaw = -rest_heading.angle_to(heading)
		var flat := Transform3D(Basis(Vector3.UP, yaw), Vector3(t.origin.x, sole_height, t.origin.z))
		_pins[foot] = flat
	solve_pins()


## Moves the whole figure (the Root bone) by [param delta]; pins keep their place.
func move_figure(delta: Vector3) -> void:
	_within_limits(func(f: float) -> void: _move_figure(delta * f))


func _move_figure(delta: Vector3) -> void:
	var idx: int = _idx(ROOT)
	skeleton.set_bone_pose_position(idx, skeleton.get_bone_pose_position(idx) + delta)
	solve_pins()


## Turns the whole figure by [param angle] (radians) about [param axis] (skeleton space) through
## the hips joint (#108): the Root bone turns and moves, pins and followed targets go along, so no
## joint changes and no limit is involved. Lays the figure down on its back, side or front, and
## turning it back gives the same pose.
func rotate_figure(axis: Vector3, angle: float) -> void:
	var root: int = _idx(ROOT)
	var hips: int = _idx(HIPS)
	if root < 0 or axis.length() < EPSILON:
		return
	var turn := Basis(axis.normalized(), angle)
	var pivot: Vector3 = _global(hips).origin if hips >= 0 else skeleton.get_bone_pose_position(root)
	var at: Vector3 = skeleton.get_bone_pose_position(root)
	skeleton.set_bone_pose_position(root, pivot + turn * (at - pivot))
	var q: Quaternion = (turn * Basis(skeleton.get_bone_pose_rotation(root))).orthonormalized().get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(root, q)
	for end: StringName in _pins:
		var t: Transform3D = _pins[end]
		_pins[end] = Transform3D(turn * t.basis, pivot + turn * (t.origin - pivot))
	# The body turned as one piece, so every pinned end is still on its pin: no solve needed (a
	# solve could only bend a limb a little differently).


## Moves only the hips by [param delta] (#93): the pelvis and the legs go, the chest and the head
## stay where they are (the back bends to reach them), pinned hands and feet stay on their pins.
func move_hips(delta: Vector3) -> void:
	_within_limits(func(f: float) -> void: _move_hips(delta * f))


func _move_hips(delta: Vector3) -> void:
	var neck: int = _idx(NECK)
	var root: int = _idx(ROOT)
	if neck < 0 or root < 0:
		_move_figure(delta)
		return
	var neck_pos: Vector3 = _global(neck).origin
	var neck_basis: Basis = _global(neck).basis.orthonormalized()
	skeleton.set_bone_pose_position(root, skeleton.get_bone_pose_position(root) + delta)
	_aim_spine(neck_pos)
	_set_global_basis(neck, neck_basis)
	solve_pins()


## Tilts the pelvis by [param angle] (radians) about [param axis] (skeleton space) through the hips
## joint (#93). The chest keeps its orientation: the lowest back bone turns the other way. The legs
## go with the pelvis unless their feet are pinned.
func tilt_hips(axis: Vector3, angle: float) -> void:
	_within_limits(func(f: float) -> void: _tilt_hips(axis, angle * f))


func _tilt_hips(axis: Vector3, angle: float) -> void:
	var hips: int = _idx(HIPS)
	var spine: int = _idx(SPINE[0])
	if hips < 0:
		return
	var keep: Basis = _global(spine).basis.orthonormalized() if spine >= 0 else Basis.IDENTITY
	_rotate_global(hips, Basis(axis.normalized(), angle))
	if spine >= 0:
		_set_global_basis(spine, keep)
	solve_pins()


# --- Joint limits (#93) --------------------------------------------------------------------------

## Brings every joint inside [member limits] (also when [member use_limits] is off): fixes a pose
## made before the limits or with them off.
func limit_pose() -> void:
	_clamp_joints()
	solve_pins()
	_clamp_joints()


## Joints outside their limits: bone → [bend, side, twist] in degrees.
func get_joints_outside_limits() -> Dictionary:
	var out: Dictionary = {}
	for i in skeleton.get_bone_count():
		var name := StringName(skeleton.get_bone_name(i))
		var found: Array = limits.get_limit(name) if limits != null else [null, false]
		if found[0] == null:
			continue
		var q: Quaternion = skeleton.get_bone_pose_rotation(i)
		var d: Vector3 = _bone_direction(i)
		if found[1]:
			q = SFJointLimits.mirror_rotation(q)
			d = _mirror_v(d)
		if SFJointLimits.excess(q, d, found[0]) > LIMIT_TOLERANCE:
			out[name] = SFJointLimits.decompose(q, d)
	return out


## Runs [param op] (a Callable taking the share 0..1 of the edit to do) in full, or, with joint
## limits on, only as far as it goes before a joint that was inside its limits leaves them: the
## share is found by bisection. The bones in [param driven] are the ones the edit turns itself
## (#107): in 3D (rings, body-axis turns) one that passes its limit is clamped onto it (and the
## pins solved again) instead of stopping the edit, so the turn goes on as far as the joint can
## reach on its other axes. Any other joint the edit moves on the side (a pinned limb, a foot)
## still stops it, so joints the edit doesn't reach never jump.
func _within_limits(op: Callable, driven: Array = []) -> void:
	if not use_limits or limits == null or _in_edit:
		op.call(1.0)
		return
	_in_edit = true
	last_stop = {}
	var outside: Dictionary = get_joints_outside_limits()
	var snap: Array = _snapshot()
	var run := func(f: float) -> void:
		op.call(f)
		_clamp_driven(driven, outside)
	run.call(1.0)
	if not _left_limits(outside):
		_in_edit = false
		return
	for bone: StringName in get_joints_outside_limits():
		if not outside.has(bone):
			_note_stop(_idx(bone))
	var lo: float = 0.0
	var hi: float = 1.0
	for _i in LIMIT_STEPS:
		var mid: float = (lo + hi) * 0.5
		_restore(snap)
		run.call(mid)
		if _left_limits(outside):
			hi = mid
		else:
			lo = mid
	_restore(snap)
	if lo > 0.0:
		run.call(lo)
	_in_edit = false


## Clamps every bone of [param driven] that is outside its limit now but wasn't in [param before]
## onto its limit, then solves the pins again. Not during a 2D drag: a clamp can push a bone out of
## the view plane, so there the drag stops at the limit instead (the bisection finds where).
func _clamp_driven(driven: Array, before: Dictionary) -> void:
	if _lock_normal != Vector3.ZERO:
		return
	var clamped: bool = false
	for bone: StringName in driven:
		var i: int = _idx(bone)
		if i < 0 or before.has(bone) or not _is_outside(i):
			continue
		_note_stop(i)
		_clamp_bone(i)
		_refresh_pin(bone)
		clamped = true
	if clamped:
		solve_pins()


## Turns hinge [param bone] (a shin or forearm) so its end goes where [param turn] would take it
## (#107). The upper bone first turns about its own length until the hinge axis lies across the new
## bend, then the hinge only bends: the knee or elbow bends in its own plane and its end still
## follows the cursor in the view plane, instead of the bend tearing the joint sideways past its
## few degrees of side play. The upper bone turning about its own length moves no joint. Returns
## false (nothing done) when the limb stays straight.
func _bend_hinge(bone: StringName, turn: Basis) -> bool:
	var l: int = _idx(bone)
	var u: int = skeleton.get_bone_parent(l)
	var children: PackedInt32Array = skeleton.get_bone_children(l)
	if u < 0 or children.is_empty():
		return false
	var s: Vector3 = _global(u).origin
	var m: Vector3 = _global(l).origin
	var p: Vector3 = _global(children[0]).origin
	var new_p: Vector3 = m + turn * (p - m)
	if (m - s).cross(new_p - m).length() < 1e-4 * (m - s).length() * (new_p - m).length():
		return false
	var end_basis: Basis = _global(children[0]).basis.orthonormalized()
	var end_was_outside: bool = _is_outside(children[0])
	_bend_at_hinge(u, l, s, m, new_p, String(bone).ends_with("Leg"))
	# The hand or foot turns with the cursor as it did before (not with the upper bone's turn), so
	# its tip stays in the view plane too; where its wrist or ankle can't follow, it turns about
	# the view axis (still in the plane) just enough to be inside, like a pinned end.
	var carried: Quaternion = _global(children[0]).basis.orthonormalized().get_rotation_quaternion()
	_set_global_basis(children[0], turn * end_basis)
	if not end_was_outside and _is_outside(children[0]):
		_turn_end_inside(children[0], turn * end_basis, carried)
	return true


func _left_limits(before: Dictionary) -> bool:
	for bone: StringName in get_joints_outside_limits():
		if not before.has(bone):
			return true
	return false


func _snapshot() -> Array:
	var rotations: Array[Quaternion] = []
	# Every bone's position too, not only the root's: the exaggeration layer (#17) moves joints
	# out along stretched bones, and a look at another pose must not drop that.
	var positions: Array[Vector3] = []
	for i in skeleton.get_bone_count():
		rotations.append(skeleton.get_bone_pose_rotation(i))
		positions.append(skeleton.get_bone_pose_position(i))
	return [rotations, positions, _pins.duplicate(), _attached.duplicate()]


func _restore(snap: Array) -> void:
	var rotations: Array[Quaternion] = snap[0]
	var positions: Array[Vector3] = snap[1]
	for i in rotations.size():
		skeleton.set_bone_pose_rotation(i, rotations[i])
		skeleton.set_bone_pose_position(i, positions[i])
	_pins.clear()
	_pins.merge(snap[2] as Dictionary)
	_attached.clear()
	_attached.merge(snap[3] as Dictionary)


func _clamp_joints() -> void:
	if limits == null:
		return
	for i in skeleton.get_bone_count():
		_clamp_bone(i)
		_refresh_pin(StringName(skeleton.get_bone_name(i)))


## A pinned foot or hand keeps its place but turns only as far as its ankle or wrist allows (the
## heel comes up instead of the ankle bending past its range). In a 2D drag it turns only about the
## view axis, the least it needs, so it stays in the plane; otherwise it turns from its pinned turn
## towards the one the shin or forearm carried it to.
func _turn_end_inside(e: int, goal: Basis, carried: Quaternion) -> void:
	var want: Quaternion = goal.orthonormalized().get_rotation_quaternion()
	if _lock_normal != Vector3.ZERO:
		for k in range(1, END_TURN_STEPS + 1):
			for sign_ in [1.0, -1.0]:
				_set_global_basis(e, Basis(_lock_normal, sign_ * PI * k / END_TURN_STEPS) * goal)
				if not _is_outside(e):
					return
		_set_global_basis(e, goal)
		return
	var lo: float = 0.0
	var hi: float = 1.0
	for _i in LIMIT_STEPS:
		var mid: float = (lo + hi) * 0.5
		_set_global_basis(e, Basis(want.slerp(carried, mid)))
		if _is_outside(e):
			lo = mid
		else:
			hi = mid
	_set_global_basis(e, Basis(want.slerp(carried, hi)))


## Turns the forearm [param l] about its own length (pronation and supination, within its limit)
## so the wrist [param e] needs the least turn past its own limit to hold [param goal] (#124): a
## palm laid on a wall or a fist around a bar turns the forearm, not only the wrist. The wrist
## stays where it is (the turn is about the line to it).
func _twist_forearm_for(l: int, e: int, goal: Basis) -> void:
	var axis: Vector3 = _global(e).origin - _global(l).origin
	if axis.length() < EPSILON:
		return
	axis = axis.normalized()
	var start: Quaternion = skeleton.get_bone_pose_rotation(l)
	var lower_was_outside: bool = _is_outside(l)
	var best_angle: float = 0.0
	var best: float = INF
	for k in range(-FOREARM_TWIST_STEPS, FOREARM_TWIST_STEPS + 1):
		var angle: float = PI * 0.5 * float(k) / FOREARM_TWIST_STEPS
		skeleton.set_bone_pose_rotation(l, start)
		_rotate_global(l, Basis(axis, angle))
		if not lower_was_outside and _is_outside(l):
			continue
		_set_global_basis(e, goal)
		var score: float = _excess(e)
		if score < best - 1e-4 or (absf(score - best) <= 1e-4 and absf(angle) < absf(best_angle)):
			best = score
			best_angle = angle
	skeleton.set_bone_pose_rotation(l, start)
	_rotate_global(l, Basis(axis, best_angle))
	_set_global_basis(e, goal)


## Bend, side and twist of [param bone] in degrees with its limit (#110), measured the way the limits
## are (a left bone mirrored onto its right twin): {bend, side, twist, limit (SFJointLimit),
## mirrored}. Empty for a bone without a limit.
func get_joint_angles(bone: StringName) -> Dictionary:
	var i: int = _idx(bone)
	var found: Array = limits.get_limit(bone) if limits != null and i >= 0 else [null, false]
	if found[0] == null:
		return {}
	var q: Quaternion = skeleton.get_bone_pose_rotation(i)
	var d: Vector3 = _bone_direction(i)
	if found[1]:
		q = SFJointLimits.mirror_rotation(q)
		d = _mirror_v(d)
	var parts: Array = SFJointLimits.decompose(q, d)
	return {&"bend": parts[0], &"side": parts[1], &"twist": parts[2], &"limit": found[0], &"mirrored": found[1]}


## Where [param bone]'s end would be (skeleton space) across its whole range on one swing axis
## ([param axis] 0 = bend, 1 = side), the other angles as they are now: [param steps] + 1 points
## from the range's low end to its high end, at [param reach] of the bone's length from its joint
## (#110: the limit fan). Empty for a bone without a limit.
func get_limit_fan(bone: StringName, axis: int, steps: int, reach: float = 1.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	var angles: Dictionary = get_joint_angles(bone)
	if angles.is_empty() or axis < 0 or axis > 1:
		return out
	var i: int = _idx(bone)
	var limit: SFJointLimit = angles[&"limit"]
	var mirrored: bool = angles[&"mirrored"]
	var d0: Vector3 = _bone_direction(i)
	var d: Vector3 = _mirror_v(d0) if mirrored else d0
	var range: Vector2 = limit.bend if axis == 0 else limit.side
	var parent: int = skeleton.get_bone_parent(i)
	var parent_basis: Basis = _global(parent).basis if parent >= 0 else Basis.IDENTITY
	var origin: Vector3 = _global(i).origin
	var length: float = _bone_length(i) * reach
	for k in steps + 1:
		var v: float = lerpf(range.x, range.y, float(k) / float(maxi(steps, 1)))
		var q: Quaternion = SFJointLimits.compose(v if axis == 0 else angles[&"bend"], v if axis == 1 else angles[&"side"], angles[&"twist"], d)
		if mirrored:
			q = SFJointLimits.mirror_rotation(q)
		out.append(origin + parent_basis * (Basis(q) * d0) * length)
	return out


## Length of bone [param idx]: to its main child joint or its tip handle.
func _bone_length(idx: int) -> float:
	var name := StringName(skeleton.get_bone_name(idx))
	for h: StringName in _tips:
		if _tips[h][0] == name and (_tips[h][1] as Vector3).length() > EPSILON:
			return (_tips[h][1] as Vector3).length()
	var preferred: StringName = MAIN_CHILD.get(name, &"")
	var pick: int = -1
	for c in skeleton.get_bone_children(idx):
		if pick < 0 or StringName(skeleton.get_bone_name(c)) == preferred:
			pick = c
	return skeleton.get_bone_rest(pick).origin.length() if pick >= 0 else DEFAULT_BONE_LENGTH


## Records joint [param i] as the one that stopped the edit, on its worst axis.
func _note_stop(i: int) -> void:
	if i < 0:
		return
	var bone := StringName(skeleton.get_bone_name(i))
	var angles: Dictionary = get_joint_angles(bone)
	if angles.is_empty():
		return
	var limit: SFJointLimit = angles[&"limit"]
	var worst: float = -INF
	for axis: StringName in [&"bend", &"side", &"twist"]:
		var range: Vector2 = limit.get(axis)
		var v: float = angles[axis]
		var over: float = maxf(range.x - v, v - range.y)
		if over > worst:
			worst = over
			last_stop = {&"bone": bone, &"axis": axis, &"value": clampf(v, range.x, range.y), &"range": range}


## Degrees joint [param i] is past its limit (0 = inside or no limit).
func _excess(i: int) -> float:
	var found: Array = limits.get_limit(StringName(skeleton.get_bone_name(i))) if limits != null else [null, false]
	if found[0] == null:
		return 0.0
	var q: Quaternion = skeleton.get_bone_pose_rotation(i)
	var d: Vector3 = _bone_direction(i)
	if found[1]:
		q = SFJointLimits.mirror_rotation(q)
		d = _mirror_v(d)
	return SFJointLimits.excess(q, d, found[0])


func _is_outside(i: int) -> bool:
	var found: Array = limits.get_limit(StringName(skeleton.get_bone_name(i))) if limits != null else [null, false]
	if found[0] == null:
		return false
	var q: Quaternion = skeleton.get_bone_pose_rotation(i)
	var d: Vector3 = _bone_direction(i)
	if found[1]:
		q = SFJointLimits.mirror_rotation(q)
		d = _mirror_v(d)
	return SFJointLimits.excess(q, d, found[0]) > LIMIT_TOLERANCE


## Brings one joint inside its limit (no-op without one).
func _clamp_bone(i: int) -> void:
	if limits == null:
		return
	var name := StringName(skeleton.get_bone_name(i))
	var found: Array = limits.get_limit(name)
	if found[0] == null:
		return
	var q: Quaternion = skeleton.get_bone_pose_rotation(i)
	var d: Vector3 = _bone_direction(i)
	if found[1]:
		q = SFJointLimits.mirror_rotation(SFJointLimits.clamp_rotation(SFJointLimits.mirror_rotation(q), _mirror_v(d), found[0]))
	else:
		q = SFJointLimits.clamp_rotation(q, d, found[0])
	skeleton.set_bone_pose_rotation(i, q)


## The bone's own direction at rest, in its frame: towards its main child joint, or its tip handle.
func _bone_direction(idx: int) -> Vector3:
	var name := StringName(skeleton.get_bone_name(idx))
	for h: StringName in _tips:
		if _tips[h][0] == name:
			var tip: Vector3 = _tips[h][1]
			if tip.length() > EPSILON:
				return tip.normalized()
	var preferred: StringName = MAIN_CHILD.get(name, &"")
	var children: PackedInt32Array = skeleton.get_bone_children(idx)
	var pick: int = -1
	for c in children:
		if pick < 0 or StringName(skeleton.get_bone_name(c)) == preferred:
			pick = c
	if pick >= 0:
		var off: Vector3 = skeleton.get_bone_rest(pick).origin
		if off.length() > EPSILON:
			return off.normalized()
	return DEFAULT_DIRECTION.get(name, Vector3.UP)


## Snaps an angle in radians to [member SFPosingSettings.angle_snap].
func snap_angle(angle: float) -> float:
	return deg_to_rad(snappedf(rad_to_deg(angle), settings.angle_snap))


# --- Pins ----------------------------------------------------------------------------------------

func can_pin(bone: StringName) -> bool:
	return LIMBS.has(bone) and _has(bone)


func is_pinned(bone: StringName) -> bool:
	return _pins.has(bone)


## Pins [param bone] (a hand or a foot) where it is now.
func pin(bone: StringName) -> void:
	if can_pin(bone):
		_follows.erase(bone)
		_pins[bone] = _global(_idx(bone))
		# Pinned next to a contact that catches it: it attaches there (#118).
		var near: SFContact = _nearest_contact(bone)
		if near != null:
			_attach(bone, near)
			_solve_limb(bone)


func unpin(bone: StringName) -> void:
	_pins.erase(bone)
	_attached.erase(bone)


# --- Contacts (#118) -------------------------------------------------------------------------------

## The contact [param end] is attached to, or null.
func get_attached(end: StringName) -> SFContact:
	return _attached.get(end)


## Attaches every hand and foot that is near a contact catching it (within
## [member SFPosingSettings.attach_distance]) to the nearest one, and lets go of those that left
## theirs. Ends in [param off] (the key's [member SFKey.attach_off]) and ends the user pinned to a
## plain point stay as they are. Returns whether anything changed.
func attach_to_contacts(off: Array = []) -> bool:
	var changed: bool = false
	for end: StringName in LIMBS:
		if not _has(end) or _follows.has(end):
			continue
		if off.has(end):
			if _attached.has(end):
				unpin(end)
				changed = true
			continue
		if _pins.has(end) and not _attached.has(end):
			continue  # a plain pin the user set
		var best: SFContact = _nearest_contact(end)
		if best == null:
			if _attached.has(end):
				unpin(end)
				changed = true
			continue
		if _attached.get(end) != best or not _pins.has(end):
			changed = true
		_attach(end, best)
	if changed:
		solve_pins()
	return changed


## Whether any hand or foot is attached to a contact.
func has_attached() -> bool:
	return not _attached.is_empty()


## The contact catching [param end] nearest to it within [member SFPosingSettings.attach_distance],
## or null.
func _nearest_contact(end: StringName) -> SFContact:
	var best: SFContact = null
	var best_d: float = settings.attach_distance
	for c in contacts:
		if c == null or not c.catches_end(end):
			continue
		var at: Vector3 = _contact_point(end, c)
		var d: float = at.distance_to(c.closest_point(at))
		if d <= best_d + EPSILON:
			best = c
			best_d = d
	return best


## The point of [param end] that touches a contact: the sole under the ankle for a foot, the
## middle of the fist for a hand.
func _contact_point(end: StringName, contact: SFContact = null) -> Vector3:
	var t: Transform3D = _pins[end] if _pins.has(end) else _global(_idx(end))
	var hold: SFContact.Hold = contact.get_hold() if contact != null else SFContact.Hold.GRIP
	return t.origin + _contact_offset(end, t.basis, hold)


func _contact_offset(end: StringName, basis: Basis, hold: SFContact.Hold = SFContact.Hold.GRIP) -> Vector3:
	var b: Basis = basis.orthonormalized()
	if String(end).ends_with("Foot"):
		return b * Vector3(0, -sole_height, 0)
	var fist: Vector3 = _fist(end)
	if hold == SFContact.Hold.FLAT:
		return b * (fist + _palm_normal(end) * settings.palm_offset)
	return b * fist


## Fist centre of [param hand] in its bone's frame: from the body, else half way to the hand tip.
func _fist(hand: StringName) -> Vector3:
	if fists.has(hand):
		return fists[hand]
	var tip := StringName(String(hand) + "Tip")
	return (_tips[tip][1] as Vector3) * 0.5 if _tips.has(tip) else Vector3.ZERO


## The way the palm faces in the hand bone's frame: towards the body's middle for a hand hanging
## at rest (-Z for the right hand, +Z for the left).
func _palm_normal(hand: StringName) -> Vector3:
	return Vector3(0, 0, -1) if String(hand).begins_with("Right") else Vector3(0, 0, 1)


## The hand's turn that holds [param contact] the way its [member SFContact.hold] says, closest to
## [param basis]: a flat palm faces the surface, a grip lines its fist axis up with a bar.
func _hold_basis(hand: StringName, contact: SFContact, basis: Basis, at: Vector3) -> Basis:
	var b: Basis = basis.orthonormalized()
	if contact.get_hold() == SFContact.Hold.FLAT:
		var n: Vector3 = contact.normal_at(at)
		if n.length() < EPSILON:
			return b
		return (_arc(b * _palm_normal(hand), -n) * b).orthonormalized()
	if contact.kind == SFContact.Kind.LINE:
		var along: Vector3 = (contact.transform.basis * Vector3.RIGHT).normalized()
		var axis: Vector3 = b * (grip_axes.get(hand, Vector3.RIGHT) as Vector3).normalized()
		if axis.dot(along) < 0.0:
			along = -along
		return (_arc(axis, along) * b).orthonormalized()
	return b


## Pins [param end] onto the nearest point of [param contact]. A foot on a plane stands flat on
## it (sole along the plane, heading kept); a hand keeps its turn.
func _attach(end: StringName, contact: SFContact) -> void:
	var t: Transform3D = _pins[end] if _pins.has(end) else _global(_idx(end))
	var basis: Basis = t.basis.orthonormalized()
	var hold: SFContact.Hold = contact.get_hold()
	if String(end).ends_with("Foot"):
		if contact.kind == SFContact.Kind.PLANE:
			var n: Vector3 = contact.normal_at(t.origin)
			var up: Vector3 = basis * Vector3.UP
			basis = (_arc(up, n) * basis).orthonormalized()
	else:
		basis = _hold_basis(end, contact, basis, t.origin + _contact_offset(end, basis, hold))
	var at: Vector3 = t.origin + _contact_offset(end, basis, hold)
	var on: Vector3 = contact.closest_point(at)
	_follows.erase(end)
	_pins[end] = Transform3D(basis, on - _contact_offset(end, basis, hold))
	_attached[end] = contact


## After its pin moved: an attached end slides along its contact, or lets go when it was pulled
## further than [member SFPosingSettings.attach_distance] away.
func _keep_on_contact(end: StringName) -> void:
	if not _attached.has(end) or not _pins.has(end):
		return
	var contact: SFContact = _attached[end]
	var at: Vector3 = _contact_point(end, contact)
	if at.distance_to(contact.closest_point(at)) > settings.attach_distance:
		_attached.erase(end)  # stays pinned where it was dragged, free of the contact
		return
	_attach(end, contact)


## Contacts the pins of [param pose] lie on: their ends count as attached again after a load.
func _match_attached() -> void:
	_attached.clear()
	for end: StringName in _pins:
		for c in contacts:
			var at: Vector3 = _contact_point(end, c) if c != null else Vector3.ZERO
			if c != null and c.catches_end(end) and at.distance_to(c.closest_point(at)) < 1e-3:
				_attached[end] = c
				break


## Where a pinned hand or foot should be (it can't get there when the pin is out of reach).
func get_pin_position(bone: StringName) -> Vector3:
	return _pins[bone].origin if _pins.has(bone) else get_handle_position(bone)


func get_pins() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_pins.keys())
	return out


## Makes [param end] (a hand or foot) follow the position [param target] returns, after the pins
## are solved. Its orientation is kept. A following limb is not pinned.
func follow(end: StringName, target: Callable) -> void:
	if can_pin(end):
		_pins.erase(end)
		_follows[end] = target
		solve_pins()


func unfollow(end: StringName) -> void:
	_follows.erase(end)


func is_following(end: StringName) -> bool:
	return _follows.has(end)


## Puts every pinned hand and foot back on its pin, then moves the following ones to their targets.
func solve_pins() -> void:
	for end: StringName in _pins:
		_solve_limb(end)
	for end: StringName in _follows:
		var t := Transform3D(_global(_idx(end)).basis, _follows[end].call())
		_solve_limb_to(end, t)


# --- Whole pose ----------------------------------------------------------------------------------

## The current pose as a resource (rotations on top of the rests, the Root transform, the pins).
func capture() -> SFPose:
	var pose := SFPose.new()
	var root: int = _idx(ROOT)
	if root >= 0:
		pose.root = Transform3D(Basis(skeleton.get_bone_pose_rotation(root)), skeleton.get_bone_pose_position(root))
	for i in skeleton.get_bone_count():
		if i == root:
			continue
		var delta: Quaternion = skeleton.get_bone_rest(i).basis.get_rotation_quaternion().inverse() * skeleton.get_bone_pose_rotation(i)
		if not delta.is_equal_approx(Quaternion.IDENTITY):
			pose.bone_rotations[StringName(skeleton.get_bone_name(i))] = delta.normalized()
	for end: StringName in _pins:
		pose.pins[end] = _pins[end].origin
	return pose


## Shows [param pose]. Pins come back at the positions stored in the pose.
func apply(pose: SFPose) -> void:
	skeleton.reset_bone_poses()
	var root: int = _idx(ROOT)
	if root >= 0:
		skeleton.set_bone_pose_rotation(root, pose.root.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_position(root, pose.root.origin)
	for bone: StringName in pose.bone_rotations:
		var i: int = _idx(bone)
		if i >= 0 and i != root:
			skeleton.set_bone_pose_rotation(i, skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * pose.bone_rotations[bone])
	_pins.clear()
	for end: StringName in pose.pins:
		if can_pin(end):
			var t: Transform3D = _global(_idx(end))
			t.origin = pose.pins[end]
			_pins[end] = t
	solve_pins()
	_match_attached()


## Back to the rest pose, no pins.
func reset_all() -> void:
	skeleton.reset_bone_poses()
	_pins.clear()
	_attached.clear()


## Puts [param bone] back to its rest rotation.
func reset_bone(bone: StringName) -> void:
	var i: int = _idx(bone)
	if i < 0:
		return
	skeleton.set_bone_pose_rotation(i, skeleton.get_bone_rest(i).basis.get_rotation_quaternion())
	_refresh_pin(bone)
	solve_pins()


## Mirrors the pose left ↔ right across the body's middle plane (normal +Z).
func mirror() -> void:
	var pose: SFPose = capture()
	var out := SFPose.new()
	out.root = Transform3D(Basis(_mirror_q(pose.root.basis.get_rotation_quaternion())), _mirror_v(pose.root.origin))
	for bone: StringName in pose.bone_rotations:
		out.bone_rotations[_swap_side(bone)] = _mirror_q(pose.bone_rotations[bone])
	for end: StringName in pose.pins:
		out.pins[_swap_side(end)] = _mirror_v(pose.pins[end])
	apply(out)


## Moves the figure up or down so the lowest sole touches the ground (y = 0). Pins move with it.
func put_on_ground() -> void:
	var lowest: float = INF
	for side in ["Left", "Right"]:
		var foot: int = _idx(StringName(side + "Foot"))
		if foot >= 0:
			lowest = minf(lowest, _global(foot).origin.y - sole_height)
		var toes: int = _idx(StringName(side + "Toes"))
		if toes >= 0:
			lowest = minf(lowest, _global(toes).origin.y)
		var toe_tip := StringName(side + "ToeTip")
		if _tips.has(toe_tip):
			lowest = minf(lowest, get_handle_position(toe_tip).y)
	if lowest == INF:
		return
	var delta := Vector3(0, -lowest, 0)
	for end: StringName in _pins:
		var t: Transform3D = _pins[end]
		t.origin += delta
		_pins[end] = t
	move_figure(delta)


# --- Internals -----------------------------------------------------------------------------------

func _bend_spine(target: Vector3, n: Vector3) -> void:
	var chain: Array[int] = []
	var shares: Array[float] = []
	var total: float = 0.0
	for i in SPINE.size():
		var idx: int = _idx(SPINE[i])
		if idx < 0:
			continue
		var share: float = settings.spine_shares[i] if i < settings.spine_shares.size() else 1.0
		chain.append(idx)
		shares.append(share)
		total += share
	if chain.is_empty() or total <= 0.0:
		return
	var neck: int = _idx(NECK)
	for _iteration in settings.spine_iterations:
		var pivot: Vector3 = _global(chain[0]).origin
		var angle: float = _plane_angle(_global(neck).origin - pivot, target - pivot, n)
		if absf(angle) < EPSILON:
			break
		for j in chain.size():
			_rotate_global(chain[j], Basis(n, angle * shares[j] / total))


## Bends the spine (spread like [method _bend_spine]) so the neck points at [param target] from the
## lowest spine joint, in any direction.
func _aim_spine(target: Vector3) -> void:
	var chain: Array[int] = []
	var shares: Array[float] = []
	var total: float = 0.0
	for i in SPINE.size():
		var idx: int = _idx(SPINE[i])
		if idx < 0:
			continue
		var share: float = settings.spine_shares[i] if i < settings.spine_shares.size() else 1.0
		chain.append(idx)
		shares.append(share)
		total += share
	var neck: int = _idx(NECK)
	if chain.is_empty() or total <= 0.0 or neck < 0:
		return
	for _iteration in settings.spine_iterations:
		var pivot: Vector3 = _global(chain[0]).origin
		var from: Vector3 = _global(neck).origin - pivot
		var to: Vector3 = target - pivot
		var axis: Vector3 = from.cross(to)
		if axis.length() < EPSILON:
			break
		var angle: float = from.angle_to(to)
		for j in chain.size():
			_rotate_global(chain[j], Basis(axis.normalized(), angle * shares[j] / total))


## Two-bone solve of the limb ending in [param end] onto its pin. The bend side comes from
## [param pole] when given, else from where the elbow or knee is now.
func _solve_limb(end: StringName, pole: Vector3 = Vector3.ZERO) -> void:
	if _pins.has(end):
		_solve_limb_to(end, _pins[end], pole)


func _solve_limb_to(end: StringName, goal: Transform3D, pole: Vector3 = Vector3.ZERO) -> void:
	var u: int = _idx(LIMBS[end][0])
	var l: int = _idx(LIMBS[end][1])
	var e: int = _idx(end)
	if u < 0 or l < 0 or e < 0:
		return
	var target: Vector3 = goal.origin
	var s: Vector3 = _global(u).origin
	var m: Vector3 = _global(l).origin
	var p: Vector3 = _global(e).origin
	var a: float = s.distance_to(m)
	var b: float = m.distance_to(p)
	var to: Vector3 = target - s
	if to.length() < EPSILON or a < EPSILON or b < EPSILON:
		return
	var dir: Vector3 = to.normalized()
	var d: float = clampf(to.length(), absf(a - b) + EPSILON, (a + b) * settings.max_reach)
	var bend: Vector3
	if pole.length() > EPSILON:
		bend = pole - dir * pole.dot(dir)
	else:
		# Keep the plane the limb bends in now: its normal survives any change of the target
		# direction, so a nearly straight limb does not flip when the target swings past it.
		bend = dir.cross((m - s).cross(p - s))
	if bend.length() < EPSILON:
		bend = _bend_hint(end)
		bend -= dir * bend.dot(dir)
	if bend.length() < EPSILON:
		bend = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
	bend = bend.normalized()
	var cos_a: float = clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	if _lock_normal != Vector3.ZERO and pole.length() <= EPSILON:
		bend = _bend_at_depth(s, dir, bend, a * cos_a, a * sqrt(1.0 - cos_a * cos_a), m.dot(_lock_normal))
	var new_m: Vector3 = s + dir * (a * cos_a) + bend * (a * sqrt(1.0 - cos_a * cos_a))
	var new_p: Vector3 = s + dir * d
	# A knee or elbow already outside its limit (a pose made with limits off) keeps bending the way
	# it does: lining it up with its hinge here would snap the limb round and turn the foot or hand
	# past its own limit, which froze every drag of such a pose (#108). Fix joints lines it up.
	var hinge: bool = use_limits and not _is_outside(l)
	_rotate_global(u, _arc(m - s, new_m - s))
	if hinge:
		_bend_at_hinge(u, l, s, new_m, new_p, String(end).ends_with("Foot"))
	m = _global(l).origin
	p = _global(e).origin
	_rotate_global(l, _arc(p - m, new_p - m))
	var carried: Quaternion = _global(e).basis.orthonormalized().get_rotation_quaternion()
	_set_global_basis(e, goal.basis)
	if use_limits and _is_outside(e) and String(end).ends_with("Hand"):
		_twist_forearm_for(l, e, goal.basis)
	if use_limits and _is_outside(e):
		_turn_end_inside(e, goal.basis, carried)


## The bend direction (across [param dir], nearest to [param bend]) that puts the elbow or knee
## at [param depth] along the locked view axis: during a 2D drag a solved limb stays in its plane.
## Keeps [param bend] when no direction reaches that depth.
func _bend_at_depth(s: Vector3, dir: Vector3, bend: Vector3, along: float, out: float, depth: float) -> Vector3:
	if out < EPSILON:
		return bend
	var u: Vector3 = bend
	var v: Vector3 = dir.cross(u).normalized()
	var n: Vector3 = _lock_normal
	# (s + dir·along + (u cos φ + v sin φ)·out)·n = depth  →  A cos φ + B sin φ = C
	var a_: float = u.dot(n) * out
	var b_: float = v.dot(n) * out
	var c_: float = depth - (s + dir * along).dot(n)
	var r: float = sqrt(a_ * a_ + b_ * b_)
	if r < EPSILON or absf(c_) > r:
		return bend
	var base: float = atan2(b_, a_)
	var off: float = acos(clampf(c_ / r, -1.0, 1.0))
	var phi: float = base + off
	if absf(wrapf(base - off, -PI, PI)) < absf(wrapf(phi, -PI, PI)):
		phi = base - off
	return (u * cos(phi) + v * sin(phi)).normalized()


## With joint limits on, a solved limb bends at its hinge (#93): the upper bone turns about its own
## length until the elbow's or knee's bend axis lies across the bend, then the lower bone only
## bends about that axis (keeping its own twist). Without this the solve would bend the knee
## sideways and twist it, which the limits then undo.
func _bend_at_hinge(u: int, l: int, s: Vector3, new_m: Vector3, new_p: Vector3, is_leg: bool) -> void:
	var across: Vector3 = (new_m - s).cross(new_p - new_m)
	if across.length() < 1e-5:
		return  # straight: no bend to line up with
	var lower_dir: Vector3 = _bone_direction(l)
	var hinge: Vector3 = SFJointLimits.swing_axes(lower_dir)[0]
	# Knees bend about -hinge (the foot goes back), elbows about +hinge (the hand comes forward).
	var want: Vector3 = across.normalized() * (-1.0 if is_leg else 1.0)
	var axis: Vector3 = (new_m - s).normalized()
	var w: Vector3 = (new_p - new_m).normalized()
	# Turn the upper bone about its length by the angle that puts the hinge axis exactly across the
	# lower bone's new direction: C + A cos θ + B sin θ = 0. Of the two answers, the one bending the
	# right way (closest to [want]).
	var h0: Vector3 = _global(u).basis.orthonormalized() * hinge
	var h_par: Vector3 = axis * h0.dot(axis)
	var h_perp: Vector3 = h0 - h_par
	var a: float = h_perp.dot(w)
	var b: float = axis.cross(h_perp).dot(w)
	var c: float = h_par.dot(w)
	var r: float = sqrt(a * a + b * b)
	if r > EPSILON and absf(c) <= r:
		var base: float = atan2(b, a)
		var off: float = acos(clampf(-c / r, -1.0, 1.0))
		var best: float = base + off
		if (Basis(axis, base - off) * h0).dot(want) > (Basis(axis, best) * h0).dot(want):
			best = base - off
		_rotate_global(u, Basis(axis, best))
	else:
		var now: Vector3 = h_perp
		want -= axis * want.dot(axis)
		if now.length() > EPSILON and want.length() > EPSILON:
			_rotate_global(u, Basis(axis, now.signed_angle_to(want, axis)))
	var upper_basis: Basis = _global(u).basis.orthonormalized()
	var target: Vector3 = (upper_basis.inverse() * (new_p - new_m)).normalized()
	var flex: float = rad_to_deg(lower_dir.signed_angle_to(target, hinge))
	var parts: Array = SFJointLimits.decompose(skeleton.get_bone_pose_rotation(l), lower_dir)
	skeleton.set_bone_pose_rotation(l, SFJointLimits.compose(flex, 0.0, parts[2], lower_dir))


## Bend side for a straight limb: knees forward, elbows back, turned with the hips.
func _bend_hint(end: StringName) -> Vector3:
	var hint: Vector3 = settings.knee_hint if String(end).ends_with("Foot") else settings.elbow_hint
	var hips: int = _idx(HIPS)
	return _global(hips).basis * hint if hips >= 0 else hint


## The pinned end whose limb has [param handle] as its elbow or knee, or &"".
func _pinned_limb_with_mid(handle: StringName) -> StringName:
	for end: StringName in _pins:
		if LIMBS[end][1] == handle:
			return end
	return &""


## Keeps a pin's orientation in step when its own bone was turned directly.
func _refresh_pin(bone: StringName) -> void:
	if _pins.has(bone):
		var t: Transform3D = _pins[bone]
		t.basis = _global(_idx(bone)).basis
		_pins[bone] = t


func _has(bone: StringName) -> bool:
	return _idx(bone) >= 0


func _idx(bone: StringName) -> int:
	return skeleton.find_bone(String(bone))


## Global pose of a bone, computed from the local poses so it is right at once, also when the
## skeleton is outside the scene tree (Skeleton3D updates its own cache only on the next frame).
func _global(idx: int) -> Transform3D:
	var t := Transform3D.IDENTITY
	while idx >= 0:
		t = Transform3D(Basis(skeleton.get_bone_pose_rotation(idx)).scaled(skeleton.get_bone_pose_scale(idx)), skeleton.get_bone_pose_position(idx)) * t
		idx = skeleton.get_bone_parent(idx)
	return t


func _set_global_basis(idx: int, basis: Basis) -> void:
	var parent: int = skeleton.get_bone_parent(idx)
	var parent_basis: Basis = _global(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	skeleton.set_bone_pose_rotation(idx, (parent_basis.inverse() * basis.orthonormalized()).get_rotation_quaternion())


func _rotate_global(idx: int, rotation: Basis) -> void:
	_set_global_basis(idx, rotation * _global(idx).basis.orthonormalized())


## Signed angle from [param from] to [param to], both seen along [param n].
func _plane_angle(from: Vector3, to: Vector3, n: Vector3) -> float:
	var f: Vector3 = _flatten(from, n)
	var t: Vector3 = _flatten(to, n)
	if f.length() < settings.min_projected_length or t.length() < settings.min_projected_length:
		return 0.0
	return f.signed_angle_to(t, n)


static func _flatten(v: Vector3, n: Vector3) -> Vector3:
	return v - n * v.dot(n)


## Shortest rotation that turns [param from] into [param to].
static func _arc(from: Vector3, to: Vector3) -> Basis:
	if from.length() < EPSILON or to.length() < EPSILON:
		return Basis.IDENTITY
	var f: Vector3 = from.normalized()
	var t: Vector3 = to.normalized()
	var axis: Vector3 = f.cross(t)
	if axis.length() < EPSILON:
		return Basis.IDENTITY
	return Basis(axis.normalized(), f.angle_to(t))


static func _mirror_q(q: Quaternion) -> Quaternion:
	return Quaternion(-q.x, -q.y, q.z, q.w)


static func _mirror_v(v: Vector3) -> Vector3:
	return Vector3(v.x, v.y, -v.z)


static func _swap_side(bone: StringName) -> StringName:
	var s := String(bone)
	if s.begins_with("Left"):
		return StringName("Right" + s.substr(4))
	if s.begins_with("Right"):
		return StringName("Left" + s.substr(5))
	return bone
