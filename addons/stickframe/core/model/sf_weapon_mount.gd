@tool
class_name SFWeaponMount
extends RefCounted
## Puts a character's weapons into its hands (#10). Each hand is a slot
## ([member SFCharacter.right_hand], [member SFCharacter.left_hand]); dual wield is one weapon per
## slot, and a two-handed weapon takes its slot and leaves the other hand for its second grip.
## Runtime-safe: no editor code.
##
## Layout on the model (the same as the ready-made bodies, so the pose and grip rigs read it):
## Skeleton → BoneAttachment3D named after the hand → "Grip" (fist centre, or the wrist for a
## fist-mounted weapon) → "Weapon" mesh, in the grip frame. The model's metadata is updated:
## "grips" (handle axis, grip zone, second hand's place), "weapon_mass" and "weapon_com".
##
## How the weapon frame sits in the hand at rest: X (towards the tip) along the hand's handle axis
## from the body's "grips" metadata (the other hand's mirrored when only one is known, else forward);
## a fist-mounted weapon's X runs along the forearm to the stump. Y lies in the side-view plane,
## Z (the thickness) faces the side camera, so the drawn outline is what the game camera sees.

const SLOTS: Dictionary[StringName, StringName] = {&"right_hand": &"RightHand", &"left_hand": &"LeftHand"}
const OTHER_HAND: Dictionary[StringName, StringName] = {&"RightHand": &"LeftHand", &"LeftHand": &"RightHand"}
## Hand's handle axis when the body says nothing about it: straight forward.
const DEFAULT_AXIS: Vector3 = Vector3.RIGHT
## Forearm direction when the body has no hand tip: straight down.
const DEFAULT_FOREARM: Vector3 = Vector3.DOWN


## Mounts every weapon of [param character]'s loadout on [param model]. Slots without a weapon keep
## what the body already holds.
static func apply_loadout(model: Node3D, character: SFCharacter) -> void:
	if model == null or character == null:
		return
	var right: SFWeapon = character.right_hand
	var left: SFWeapon = character.left_hand
	if right != null and left != null and (right.allows_second_hand() or left.allows_second_hand()):
		push_warning("SFWeaponMount: %s holds a weapon for both hands and a second one; the left hand's is left out." % character.id)
		left = null
	if right != null:
		attach(model, &"RightHand", right, character.right_hand_lengths)
	if left != null:
		attach(model, &"LeftHand", left, character.left_hand_lengths)


## Puts [param weapon] in [param hand] (bone name), replacing whatever that hand held, with its
## stretch zones at [param lengths] (zone name → metres, see [method SFWeaponBuilder.stretched]).
## Returns the weapon's mesh node, or null when the model has no skeleton. The node keeps the drawn
## weapon ("weapon"), the lengths it was given here ("base_lengths", the character's), the lengths
## it has now ("lengths"), the weapon as shaped ("shape") and its frame in the grip ("to_grip") as
## metadata.
static func attach(model: Node3D, hand: StringName, weapon: SFWeapon, lengths: Dictionary = {}) -> MeshInstance3D:
	var skeleton: Skeleton3D = model.get_node_or_null(^"Skeleton") as Skeleton3D
	if skeleton == null or skeleton.find_bone(hand) < 0:
		push_warning("SFWeaponMount: no %s bone to hold %s." % [hand, weapon.id])
		return null
	detach(model, hand)
	var holder: BoneAttachment3D = skeleton.get_node_or_null(NodePath(hand)) as BoneAttachment3D
	if holder == null:
		holder = BoneAttachment3D.new()
		holder.name = hand
		holder.bone_name = hand
		skeleton.add_child(holder)
	var grip := Node3D.new()
	grip.name = "Grip"
	var fists: Dictionary = model.get_meta(&"fists", {})
	grip.position = Vector3.ZERO if weapon.is_fist_mounted() else fists.get(hand, Vector3.ZERO)
	holder.add_child(grip)

	var node := MeshInstance3D.new()
	node.name = "Weapon"
	node.set_meta(&"weapon", weapon)
	node.set_meta(&"to_grip", get_weapon_to_grip(model, hand, weapon))
	node.set_meta(&"base_lengths", lengths.duplicate())
	grip.add_child(node)
	_shape(model, hand, node, lengths)
	return node


## Gives the weapon [param hand] holds new stretch lengths (zone name → metres), in place: the
## mesh, the grip zone, the mass and the centre of mass follow; the grip and its turn stay. False
## when the hand holds no weapon.
static func set_lengths(model: Node3D, hand: StringName, lengths: Dictionary) -> bool:
	var node: MeshInstance3D = get_weapon_node(model, hand)
	if node == null or not node.has_meta(&"weapon"):
		return false
	_shape(model, hand, node, lengths)
	return true


## The mesh node of the weapon [param hand] holds, or null.
static func get_weapon_node(model: Node3D, hand: StringName) -> MeshInstance3D:
	return model.get_node_or_null(NodePath("Skeleton/%s/Grip/Weapon" % hand)) as MeshInstance3D if model != null else null


## The drawn weapon [param hand] holds (before stretching), or null.
static func get_weapon(model: Node3D, hand: StringName) -> SFWeapon:
	var node: MeshInstance3D = get_weapon_node(model, hand)
	return node.get_meta(&"weapon") as SFWeapon if node != null and node.has_meta(&"weapon") else null


## The stretch lengths the weapon in [param hand] has now (zone name → metres; unlisted = drawn).
static func get_lengths(model: Node3D, hand: StringName) -> Dictionary:
	var node: MeshInstance3D = get_weapon_node(model, hand)
	return (node.get_meta(&"lengths", {}) as Dictionary).duplicate() if node != null else {}


static func _shape(model: Node3D, hand: StringName, node: MeshInstance3D, lengths: Dictionary) -> void:
	var source: SFWeapon = node.get_meta(&"weapon")
	var weapon: SFWeapon = SFWeaponBuilder.stretched(source, lengths)
	var to_grip: Transform3D = node.get_meta(&"to_grip")
	node.mesh = SFWeaponBuilder.build_mesh(weapon, to_grip)
	node.set_meta(&"lengths", lengths.duplicate())
	node.set_meta(&"shape", weapon)

	var props: Dictionary = _props(weapon)
	var grips: Dictionary = model.get_meta(&"grips", {}).duplicate()
	if weapon.is_fist_mounted():
		grips.erase(hand)
	else:
		var x: Vector3 = to_grip.basis.x.normalized()
		var zone: Vector2 = weapon.grip_zone - Vector2(weapon.grip_a.x, weapon.grip_a.x)
		if zone.x > zone.y:
			zone = Vector2(zone.y, zone.x)
		grips[hand] = {
			&"axis": x,
			&"zone": Vector2(minf(zone.x, 0.0), maxf(zone.y, 0.0)),
			&"support": weapon.grip_b.x - weapon.grip_a.x,
			&"radius": get_handle_radius(weapon),
		}
		if weapon.grip_limited:
			grips[hand][&"limit"] = Vector2(deg_to_rad(weapon.grip_turn_min), deg_to_rad(weapon.grip_turn_max))
			grips[hand][&"reverse"] = weapon.grip_reverse
			grips[hand][&"plane"] = to_grip.basis.z.normalized()
	model.set_meta(&"grips", grips)
	var masses: Dictionary = model.get_meta(&"weapon_mass", {}).duplicate()
	masses[hand] = props[&"mass"]
	model.set_meta(&"weapon_mass", masses)
	var coms: Dictionary = model.get_meta(&"weapon_com", {}).duplicate()
	coms[hand] = to_grip * (props[&"centre_of_mass"] as Vector3)
	model.set_meta(&"weapon_com", coms)


## Takes whatever [param hand] holds off the model.
static func detach(model: Node3D, hand: StringName) -> void:
	var grip: Node = model.get_node_or_null(NodePath("Skeleton/%s/Grip" % hand))
	if grip != null:
		grip.get_parent().remove_child(grip)
		grip.free()
	for key: StringName in [&"grips", &"weapon_mass", &"weapon_com"]:
		if model.has_meta(key):
			var d: Dictionary = model.get_meta(key).duplicate()
			d.erase(hand)
			model.set_meta(key, d)


## Weapon frame → grip frame of [param hand] at rest (grip A at the grip origin).
static func get_weapon_to_grip(model: Node3D, hand: StringName, weapon: SFWeapon) -> Transform3D:
	var x: Vector3
	if weapon.is_fist_mounted():
		var tips: Dictionary = model.get_meta(&"pose_tips", {})
		var tip: Array = tips.get(StringName("%sTip" % hand), [])
		x = (tip[1] as Vector3).normalized() if tip.size() > 1 and not (tip[1] as Vector3).is_zero_approx() else DEFAULT_FOREARM
	else:
		x = get_handle_axis(model, hand)
	# Y in the side plane (perpendicular to the camera's Z), Z towards the camera's side.
	var y: Vector3 = Vector3.BACK.cross(x)
	if y.length_squared() < 1e-6:
		y = Vector3.UP
	y = y.normalized()
	var z: Vector3 = x.cross(y).normalized()
	var basis := Basis(x, y, z)
	return Transform3D(basis, -(basis * weapon.grip_a))


## The handle axis the body gives [param hand] (mirrored from the other hand, or forward).
static func get_handle_axis(model: Node3D, hand: StringName) -> Vector3:
	var grips: Dictionary = model.get_meta(&"grips", {})
	if grips.has(hand):
		return (grips[hand][&"axis"] as Vector3).normalized()
	var other: StringName = OTHER_HAND[hand]
	if grips.has(other):
		var a: Vector3 = grips[other][&"axis"]
		return Vector3(a.x, a.y, -a.z).normalized()
	return DEFAULT_AXIS


## Half the thickness of the part under grip A: how thick the handle is in the fist.
static func get_handle_radius(weapon: SFWeapon) -> float:
	var p := Vector2(weapon.grip_a.x, weapon.grip_a.y)
	var best: float = INF
	for part in weapon.parts:
		if part != null and part.is_valid() and Geometry2D.is_point_in_polygon(p, part.outline):
			best = minf(best, part.thickness * 0.5)
	return best if best < INF else 0.0


## Mass and centre of mass: the baked values, or computed now when the weapon was never baked.
static func _props(weapon: SFWeapon) -> Dictionary:
	if weapon.computed_mass > 0.0 or weapon.parts.is_empty():
		return {&"mass": weapon.computed_mass if weapon.computed_mass > 0.0 else weapon.mass, &"centre_of_mass": weapon.centre_of_mass}
	return SFWeaponBuilder.compute_mass(weapon)
