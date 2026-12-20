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
## Hand → the near end of its weapon along the handle axis (the butt, the pommel), like _tips.
var _butts: Dictionary = {}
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
## Hand holding the weapon → [how far the second hand is off the handle 0..1, where its fist is in
## its own pose (skeleton space)], while it lets go or grabs between keys (#96).
var _release: Dictionary[StringName, Array] = {}
## Hand holding a weapon now → the hand the body gave it to (after a hand-over they differ).
var _home: Dictionary[StringName, StringName] = {}
## Stretch changes of this pose (#94): SFPose.stretch_key → metres added to the character's length.
var _stretch: Dictionary[StringName, float] = {}
var _model: Node3D


func _init(p_rig: SFPoseRig, model: Node3D) -> void:
	rig = p_rig
	_model = model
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
		_home[hand] = hand
		var weapon: MeshInstance3D = grip.get_node_or_null(^"Weapon") as MeshInstance3D
		var axis: Vector3 = info[hand][&"axis"]
		var far: float = 0.0
		var near: float = 0.0
		if weapon != null and weapon.mesh != null and weapon.mesh.get_surface_count() > 0:
			for v: Vector3 in weapon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				far = maxf(far, v.dot(axis))
				near = minf(near, v.dot(axis))
		_tips[hand] = far
		_butts[hand] = near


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
		_rotations[hand] = limit_rotation(hand, rotation.normalized())
		_update(hand)


## Grip rules (#10): when the weapon limits the wrist, its turn in the drawing plane stays inside
## the range around the rest grip (and around the reversed grip, if the weapon allows it); rolls
## about the handle stay free. Returns [param rotation] clamped.
func limit_rotation(hand: StringName, rotation: Quaternion) -> Quaternion:
	var info: Dictionary = _info.get(hand, {})
	if not info.has(&"limit"):
		return rotation
	var n: Vector3 = (info[&"plane"] as Vector3).normalized()
	var v := Vector3(rotation.x, rotation.y, rotation.z)
	var twist := Quaternion(n.x * v.dot(n), n.y * v.dot(n), n.z * v.dot(n), rotation.w)
	if twist.length_squared() < 1e-12:
		return rotation
	twist = twist.normalized()
	var swing: Quaternion = rotation * twist.inverse()
	var angle: float = wrapf(2.0 * atan2(Vector3(twist.x, twist.y, twist.z).dot(n), twist.w), -PI, PI)
	var limit: Vector2 = info[&"limit"]
	var ranges: Array[Vector2] = [limit]
	if info.get(&"reverse", false):
		ranges.append(limit + Vector2(PI, PI))
		ranges.append(limit - Vector2(PI, PI))
	var best: float = angle
	var best_d: float = INF
	for r in ranges:
		var c: float = clampf(angle, r.x, r.y)
		if absf(c - angle) < best_d:
			best_d = absf(c - angle)
			best = c
	return (swing * Quaternion(n, best)).normalized()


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


## Both ends of the weapon along its axis, in rig space: [near end (butt, pommel), far end (tip)].
func get_weapon_ends(hand: StringName) -> Array[Vector3]:
	return [get_zone_point(hand, _butts.get(hand, 0.0)), get_zone_point(hand, _tips.get(hand, 0.0))]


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
## [param release] (0..1) with [param free_fist] puts the hand that far from the handle towards
## [param free_fist] (its fist centre in its own pose, skeleton space): a hand letting go or
## grabbing between keys (#96).
func set_support(hand: StringName, on: bool, at: float = NAN, release: float = 0.0, free_fist: Vector3 = Vector3.ZERO) -> void:
	if not can_support(hand):
		return
	var other: StringName = OTHER_HAND[hand]
	if not on:
		_supports.erase(hand)
		_release.erase(hand)
		rig.unfollow(other)
		return
	var zone: Vector2 = get_zone(hand)
	_supports[hand] = clampf(get_support(hand) if is_nan(at) else at, zone.x, zone.y)
	if release > 0.0:
		_release[hand] = [clampf(release, 0.0, 1.0), free_fist]
	else:
		_release.erase(hand)
	# The other hand's fist centre goes onto the handle, not its wrist.
	var fist: Vector3 = _fists.get(other, Vector3.ZERO)
	rig.follow(other, func() -> Vector3:
		var target: Vector3 = get_zone_point(hand, _supports.get(hand, 0.0))
		if _release.has(hand):
			target = target.lerp(_release[hand][1], _release[hand][0])
		return target - rig.get_bone_transform(other).basis * fist)


## Stops every second hand following its weapon (the supports stay listed); [method apply_from]
## sets them up again from a pose.
func drop_follows() -> void:
	for hand: StringName in _supports:
		rig.unfollow(OTHER_HAND[hand])


## How far the second hand is off the handle (0 = on it), while it lets go or grabs between keys.
func get_release(hand: StringName) -> float:
	return _release[hand][0] if _release.has(hand) else 0.0


# --- Hand-over -----------------------------------------------------------------------------------

## Whether the weapon in [param hand] can go to the other hand (that hand is free).
func can_hand_over(hand: StringName) -> bool:
	var other: StringName = OTHER_HAND[hand]
	return _info.has(hand) and not _nodes.has(other) and rig.can_pin(other) \
		and rig.skeleton.get_node_or_null(NodePath("%s/Grip" % other)) == null


## The hand the body gave the weapon now in [param hand] to.
func get_home(hand: StringName) -> StringName:
	return _home.get(hand, hand)


## Passes the weapon from [param hand] to the other hand without moving it (v44 "Przełóż"): the
## other hand goes to the weapon (and is pinned there), the weapon keeps its place and turn.
## Returns the distance the weapon had to move when the other hand can't reach it (0 = none).
func hand_over(hand: StringName) -> float:
	if not can_hand_over(hand):
		return -1.0
	var other: StringName = OTHER_HAND[hand]
	var frame: Transform3D = get_grip_transform(hand)
	set_support(hand, false)
	_move_weapon(hand, other)
	# The receiving hand's fist goes onto the grip point; its turn absorbs the difference.
	var fist: Vector3 = _fists.get(other, Vector3.ZERO)
	rig.follow(other, func() -> Vector3: return frame.origin - rig.get_bone_transform(other).basis * fist)
	rig.unfollow(other)
	rig.pin(other)
	var bone: Transform3D = rig.get_bone_transform(other)
	_rotations[other] = Quaternion(bone.basis.orthonormalized().inverse() * frame.basis.orthonormalized()).normalized()
	_update(other)
	return get_grip_transform(other).origin.distance_to(frame.origin)


## Moves the weapon's nodes and bookkeeping from [param from] to [param to] (no posing).
func _move_weapon(from: StringName, to: StringName) -> void:
	var skeleton: Skeleton3D = rig.skeleton
	var grip: Node3D = _nodes[from]
	var holder: BoneAttachment3D = skeleton.get_node_or_null(NodePath(to)) as BoneAttachment3D
	if holder == null:
		holder = BoneAttachment3D.new()
		holder.name = to
		holder.bone_name = to
		skeleton.add_child(holder)
	grip.get_parent().remove_child(grip)
	holder.add_child(grip)
	for d: Dictionary in [_info, _tips, _butts, _rotations, _slides, _home]:
		d[to] = d[from]
		d.erase(from)
	_nodes[to] = grip
	_nodes.erase(from)
	_origins[to] = _fists.get(to, Vector3.ZERO)
	_origins.erase(from)
	if _model != null:
		for key: StringName in [&"grips", &"weapon_mass", &"weapon_com"]:
			if _model.has_meta(key):
				var m: Dictionary = (_model.get_meta(key) as Dictionary).duplicate()
				if m.has(from):
					m[to] = m[from]
					m.erase(from)
				_model.set_meta(key, m)
	_update(to)


# --- Stretch zones (#94) --------------------------------------------------------------------------

## Hands holding a weapon with stretch zones (fist-mounted ones too).
func get_stretch_hands() -> Array[StringName]:
	var out: Array[StringName] = []
	for hand: StringName in [&"RightHand", &"LeftHand"]:
		var w: SFWeapon = SFWeaponMount.get_weapon(_model, hand)
		if w != null and not w.stretches.is_empty():
			out.append(hand)
	return out


## Stretch zones of the weapon [param hand] holds.
func get_stretch_zones(hand: StringName) -> Array[SFWeaponStretch]:
	var out: Array[SFWeaponStretch] = []
	var w: SFWeapon = SFWeaponMount.get_weapon(_model, hand)
	if w != null:
		for z in w.stretches:
			if z != null:
				out.append(z)
	return out


## The character's length of [param zone_name] on the weapon in [param hand] (before the pose's
## change): the loadout's length, or the drawn one.
func get_base_length(hand: StringName, zone_name: String) -> float:
	var w: SFWeapon = SFWeaponMount.get_weapon(_model, hand)
	var zone: SFWeaponStretch = w.get_stretch(zone_name) if w != null else null
	if zone == null:
		return 0.0
	return zone.clamp_length(float(_base_lengths(hand).get(zone_name, zone.get_rest_length())))


## Length of [param zone_name] on the weapon in [param hand] in this pose.
func get_length(hand: StringName, zone_name: String) -> float:
	var w: SFWeapon = SFWeaponMount.get_weapon(_model, hand)
	var zone: SFWeaponStretch = w.get_stretch(zone_name) if w != null else null
	if zone == null:
		return 0.0
	return zone.clamp_length(get_base_length(hand, zone_name) + _stretch.get(SFPose.stretch_key(get_home(hand), zone_name), 0.0))


## Sets the length of [param zone_name] on the weapon in [param hand] (kept in the zone's limits) and
## reshapes the weapon: the grip zone, the slide and the second hand follow.
func set_length(hand: StringName, zone_name: String, length: float) -> void:
	var w: SFWeapon = SFWeaponMount.get_weapon(_model, hand)
	var zone: SFWeaponStretch = w.get_stretch(zone_name) if w != null else null
	if zone == null:
		return
	var key: StringName = SFPose.stretch_key(get_home(hand), zone_name)
	var offset: float = zone.clamp_length(length) - get_base_length(hand, zone_name)
	if is_zero_approx(offset):
		_stretch.erase(key)
	else:
		_stretch[key] = offset
	_reshape(hand)


## The weapon of [param hand] with the character's lengths plus this pose's changes.
func _reshape(hand: StringName) -> void:
	var lengths: Dictionary = _base_lengths(hand).duplicate()
	for zone in get_stretch_zones(hand):
		var key: StringName = SFPose.stretch_key(get_home(hand), zone.name)
		if _stretch.has(key):
			lengths[zone.name] = float(lengths.get(zone.name, zone.get_rest_length())) + _stretch[key]
	if not SFWeaponMount.set_lengths(_model, hand, lengths):
		return
	if not _info.has(hand):
		return
	_info[hand] = (_model.get_meta(&"grips", {}) as Dictionary).get(hand, _info[hand])
	var node: MeshInstance3D = SFWeaponMount.get_weapon_node(_model, hand)
	var axis: Vector3 = _info[hand][&"axis"]
	var far: float = 0.0
	var near: float = 0.0
	if node != null and node.mesh != null and node.mesh.get_surface_count() > 0:
		for v: Vector3 in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			far = maxf(far, v.dot(axis))
			near = minf(near, v.dot(axis))
	_tips[hand] = far
	_butts[hand] = near
	var zone_range: Vector2 = get_zone(hand)
	_slides[hand] = clampf(_slides[hand], zone_range.x, zone_range.y)
	if _supports.has(hand):
		set_support(hand, true, clampf(_supports[hand], zone_range.x, zone_range.y))
	_update(hand)


## The character's lengths for the weapon in [param hand] (kept on the node when it was mounted).
func _base_lengths(hand: StringName) -> Dictionary:
	var node: MeshInstance3D = SFWeaponMount.get_weapon_node(_model, hand)
	return node.get_meta(&"base_lengths", {}) if node != null else {}


# --- Pose ----------------------------------------------------------------------------------------

## Writes the grips into [param pose].
func capture_into(pose: SFPose) -> void:
	for hand: StringName in _info:
		if not get_rotation(hand).is_equal_approx(Quaternion.IDENTITY):
			pose.grip_rotations[hand] = get_rotation(hand)
		if not is_zero_approx(get_slide(hand)):
			pose.grip_slides[hand] = get_slide(hand)
		# A hand more than half way off the handle counts as having let go.
		if is_supported(hand) and get_release(hand) < 0.5:
			pose.grip_supports[hand] = get_support(hand)
		if get_home(hand) != hand:
			pose.weapon_hands[get_home(hand)] = hand
	for key: StringName in _stretch:
		pose.weapon_stretch[key] = _stretch[key]


## Shows the grips stored in [param pose] (missing entries = rest grip, one hand).
func apply_from(pose: SFPose) -> void:
	# Weapons handed over in the pose go to that hand first (and back when the pose has none).
	for hand: StringName in _info.keys():
		var home: StringName = get_home(hand)
		var want: StringName = pose.weapon_hands.get(home, home)
		if want != hand and not _nodes.has(want):
			set_support(hand, false)
			_move_weapon(hand, want)
	# Stretch first, so the slide and the second hand land on the zone as long as the pose had it.
	if pose.weapon_stretch != _stretch:
		_stretch = pose.weapon_stretch.duplicate()
		for hand: StringName in get_stretch_hands():
			_reshape(hand)
	for hand: StringName in _info:
		_rotations[hand] = pose.grip_rotations.get(hand, Quaternion.IDENTITY)
		_slides[hand] = pose.grip_slides.get(hand, 0.0)
		_update(hand)
		if pose.grip_supports.has(hand) and pose.grip_release.get(hand, 0.0) > 0.0:
			set_support(hand, true, pose.grip_supports[hand], pose.grip_release[hand], _free_fist(OTHER_HAND[hand], pose))
		elif pose.grip_supports.has(hand):
			set_support(hand, true, pose.grip_supports[hand])
		else:
			set_support(hand, false)
	rig.solve_pins()


## Where [param hand]'s fist centre is with its arm as [param pose] has it (no following): the arm
## bones are put back to the pose's turns first.
func _free_fist(hand: StringName, pose: SFPose) -> Vector3:
	rig.unfollow(hand)
	var side: String = String(hand).trim_suffix("Hand")
	var skeleton: Skeleton3D = rig.skeleton
	for part in ["Shoulder", "UpperArm", "LowerArm", "Hand"]:
		var i: int = skeleton.find_bone(side + part)
		if i >= 0:
			var q: Quaternion = pose.bone_rotations.get(StringName(side + part), Quaternion.IDENTITY)
			skeleton.set_bone_pose_rotation(i, skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * q)
	return rig.get_bone_transform(hand) * (_fists.get(hand, Vector3.ZERO) as Vector3)


func _update(hand: StringName) -> void:
	var grip: Node3D = _nodes[hand]
	grip.transform = Transform3D(Basis(get_rotation(hand)), _origins[hand])
	var weapon: Node3D = grip.get_node_or_null(^"Weapon") as Node3D
	if weapon != null:
		weapon.position = -get_handle_axis(hand) * get_slide(hand)
	rig.solve_pins()
