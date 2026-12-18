@tool
class_name SFGripRig
extends RefCounted
## How the hands hold the weapon while posing (#10). The weapon is never fixed in the fist:
## - it turns freely in the hand about the fist centre (side, back, front, reversed...);
## - it slides along its handle inside the grip zone the weapon marks;
## - a second hand can hold the same zone (two-handed): that hand follows the weapon.
##
## Body layout (tools/bodies): hand bone → BoneAttachment3D → "Grip" (fist centre) → "Weapon".
## The body's "grips" metadata gives, per hand, the handle axis in the hand's frame, the zone along
## that axis (metres from the fist centre in the rest grip) and the second hand's default place.
## Weapons without a zone (green's claws) are fixed to the forearm and are not listed.

const OTHER_HAND: Dictionary[StringName, StringName] = {&"RightHand": &"LeftHand", &"LeftHand": &"RightHand"}

var rig: SFPoseRig
## Hand → {axis: Vector3, zone: Vector2, support: float, radius: float}.
var _info: Dictionary = {}
## Hand → fist centre in the hand bone's frame (where it holds a handle).
var _fists: Dictionary = {}
## Hand → how far the weapon reaches along its handle axis from the rest grip (metres).
var _tips: Dictionary = {}
## Hand → its "Grip" node.
var _nodes: Dictionary[StringName, Node3D] = {}
## Hand → grip origin in the hand bone's frame (rest).
var _origins: Dictionary[StringName, Vector3] = {}
## Hand → turn of the weapon in the hand.
var _rotations: Dictionary[StringName, Quaternion] = {}
## Hand → which point of the zone is in the fist.
var _slides: Dictionary[StringName, float] = {}
## Hand holding the weapon → where on the zone the second hand holds it (or no entry).
var _supports: Dictionary[StringName, float] = {}


func _init(p_rig: SFPoseRig, model: Node3D) -> void:
	rig = p_rig
	var skeleton: Skeleton3D = rig.skeleton
	var info: Dictionary = model.get_meta(&"grips", {}) if model != null else {}
	_fists = model.get_meta(&"fists", {}) if model != null else {}
	for hand: StringName in info:
		var grip: Node3D = skeleton.get_node_or_null(NodePath("%s/Grip" % hand)) as Node3D
		if grip == null:
			continue
		_info[hand] = info[hand]
		_nodes[hand] = grip
		_origins[hand] = grip.position
		_rotations[hand] = Quaternion.IDENTITY
		_slides[hand] = 0.0
		var weapon: MeshInstance3D = grip.get_node_or_null(^"Weapon") as MeshInstance3D
		var axis: Vector3 = info[hand][&"axis"]
		var far: float = 0.0
		if weapon != null and weapon.mesh != null and weapon.mesh.get_surface_count() > 0:
			for v: Vector3 in weapon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				far = maxf(far, v.dot(axis))
		_tips[hand] = far


## Hands that hold a weapon with a grip zone.
func get_hands() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_info.keys())
	return out


func has_grip(hand: StringName) -> bool:
	return _info.has(hand)


func get_zone(hand: StringName) -> Vector2:
	return _info[hand][&"zone"] if _info.has(hand) else Vector2.ZERO


func get_slide(hand: StringName) -> float:
	return _slides.get(hand, 0.0)


## Slides the weapon so the point [param value] of its zone is in the fist.
func set_slide(hand: StringName, value: float) -> void:
	if not _info.has(hand):
		return
	var zone: Vector2 = get_zone(hand)
	_slides[hand] = clampf(value, zone.x, zone.y)
	_update(hand)


func get_rotation(hand: StringName) -> Quaternion:
	return _rotations.get(hand, Quaternion.IDENTITY)


func set_rotation(hand: StringName, rotation: Quaternion) -> void:
	if _info.has(hand):
		_rotations[hand] = rotation.normalized()
		_update(hand)


## Turns the weapon in the hand by [param angle] about [param axis] given in the grip's own frame
## (the 3D rings), or about the handle itself with [method get_handle_axis].
func rotate(hand: StringName, axis: Vector3, angle: float) -> void:
	if _info.has(hand):
		set_rotation(hand, get_rotation(hand) * Quaternion(axis.normalized(), angle))


## Turns the weapon by [param angle] about [param world_axis] in skeleton space (2D drags).
func rotate_global(hand: StringName, world_axis: Vector3, angle: float) -> void:
	if not _info.has(hand):
		return
	var frame: Basis = get_grip_transform(hand).basis.orthonormalized()
	var local_axis: Vector3 = frame.inverse() * world_axis.normalized()
	rotate(hand, local_axis, angle)


## The handle axis in the grip frame (rest grip).
func get_handle_axis(hand: StringName) -> Vector3:
	return _info[hand][&"axis"] if _info.has(hand) else Vector3.UP


## Grip frame in skeleton space: the fist centre, turned with the weapon.
func get_grip_transform(hand: StringName) -> Transform3D:
	var bone: Transform3D = rig.get_bone_transform(hand)
	return bone * Transform3D(Basis(get_rotation(hand)), _origins.get(hand, Vector3.ZERO))


## A point of the zone (metres along the handle from the rest grip) in skeleton space.
func get_zone_point(hand: StringName, at: float) -> Vector3:
	return get_grip_transform(hand) * (get_handle_axis(hand) * (at - get_slide(hand)))


## Where the drag handle of the weapon sits: on its axis, [param inset] metres short of the far end
## of the weapon (the tip of the blade, the head of the hammer), so it never sits on a joint.
func get_handle_point(hand: StringName, inset: float) -> Vector3:
	return get_zone_point(hand, maxf(_tips.get(hand, 0.0) - inset, get_zone(hand).y))


# --- Second hand ---------------------------------------------------------------------------------

func can_support(hand: StringName) -> bool:
	return _info.has(hand) and rig.can_pin(OTHER_HAND[hand])


func is_supported(hand: StringName) -> bool:
	return _supports.has(hand)


func get_support(hand: StringName) -> float:
	return _supports.get(hand, _info[hand][&"support"] if _info.has(hand) else 0.0)


## Puts the other hand on the weapon at zone point [param at] (default: the weapon's own place for
## it), or takes it off with [param on] false.
func set_support(hand: StringName, on: bool, at: float = NAN) -> void:
	if not can_support(hand):
		return
	var other: StringName = OTHER_HAND[hand]
	if not on:
		_supports.erase(hand)
		rig.unfollow(other)
		return
	var zone: Vector2 = get_zone(hand)
	_supports[hand] = clampf(get_support(hand) if is_nan(at) else at, zone.x, zone.y)
	# The other hand's fist centre goes onto the handle, not its wrist.
	var fist: Vector3 = _fists.get(other, Vector3.ZERO)
	rig.follow(other, func() -> Vector3:
		return get_zone_point(hand, _supports.get(hand, 0.0)) - rig.get_bone_transform(other).basis * fist)


# --- Pose ----------------------------------------------------------------------------------------

## Writes the grips into [param pose].
func capture_into(pose: SFPose) -> void:
	for hand: StringName in _info:
		if not get_rotation(hand).is_equal_approx(Quaternion.IDENTITY):
			pose.grip_rotations[hand] = get_rotation(hand)
		if not is_zero_approx(get_slide(hand)):
			pose.grip_slides[hand] = get_slide(hand)
		if is_supported(hand):
			pose.grip_supports[hand] = get_support(hand)


## Shows the grips stored in [param pose] (missing entries = rest grip, one hand).
func apply_from(pose: SFPose) -> void:
	for hand: StringName in _info:
		_rotations[hand] = pose.grip_rotations.get(hand, Quaternion.IDENTITY)
		_slides[hand] = pose.grip_slides.get(hand, 0.0)
		_update(hand)
		if pose.grip_supports.has(hand):
			set_support(hand, true, pose.grip_supports[hand])
		else:
			set_support(hand, false)
	rig.solve_pins()


func _update(hand: StringName) -> void:
	var grip: Node3D = _nodes[hand]
	grip.transform = Transform3D(Basis(get_rotation(hand)), _origins[hand])
	var weapon: Node3D = grip.get_node_or_null(^"Weapon") as Node3D
	if weapon != null:
		weapon.position = -get_handle_axis(hand) * get_slide(hand)
	rig.solve_pins()
