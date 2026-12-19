@tool
class_name SFContact
extends SFVersionedResource
## Something a hand or foot can hold on to or stand on (#118): a point, a line (a pipe, a bar, a
## ledge edge) or a plane (the floor, a wall). Placed by the user in a clip
## ([member SFAnimation.contacts]). A hand or foot that comes within [member SFPosingSettings.attach_distance]
## of a contact that [method catches] it attaches by itself (unless its key switches that off,
## [member SFKey.attach_off]): it is pinned to the nearest point of the contact and can slide along
## it. The pose still stores plain pins ([member SFPose.pins]), so inbetweens, steps (#102) and
## flights (#89) work as for any pin.

enum Kind { POINT, LINE, PLANE }

@export var kind: Kind = Kind.PLANE
## Shown in the editor's list.
@export var label: String = ""
## Where it is (skeleton space of the stage = metres, Y up). A point is the origin; a line runs
## along the local X axis through the origin; a plane is the local XZ plane, its normal local +Y.
@export var transform: Transform3D = Transform3D.IDENTITY
## Line: its length (x). Plane: its width along local X (x) and depth along local Z (y).
## 0 = endless.
@export var size: Vector2 = Vector2.ZERO
## Hands and feet it catches (&"LeftFoot", &"RightHand"...). Empty = all four.
@export var catches: Array[StringName] = []


static func make(p_kind: Kind, p_transform: Transform3D, p_label: String = "", p_size: Vector2 = Vector2.ZERO) -> SFContact:
	var c := SFContact.new()
	c.kind = p_kind
	c.transform = p_transform
	c.label = p_label
	c.size = p_size
	return c


## Whether it catches [param end] (a hand or foot bone name).
func catches_end(end: StringName) -> bool:
	return catches.is_empty() or catches.has(end)


## The nearest point of the contact to [param p].
func closest_point(p: Vector3) -> Vector3:
	var local: Vector3 = transform.affine_inverse() * p
	match kind:
		Kind.POINT:
			local = Vector3.ZERO
		Kind.LINE:
			var x: float = local.x
			if size.x > 0.0:
				x = clampf(x, -size.x * 0.5, size.x * 0.5)
			local = Vector3(x, 0, 0)
		Kind.PLANE:
			var x: float = local.x
			var z: float = local.z
			if size.x > 0.0:
				x = clampf(x, -size.x * 0.5, size.x * 0.5)
			if size.y > 0.0:
				z = clampf(z, -size.y * 0.5, size.y * 0.5)
			local = Vector3(x, 0, z)
	return transform * local


## The plane's normal (its local +Y) in stage space; for a point or line the direction from the
## contact to [param p] (zero when on it).
func normal_at(p: Vector3) -> Vector3:
	if kind == Kind.PLANE:
		return (transform.basis * Vector3.UP).normalized()
	var away: Vector3 = p - closest_point(p)
	return away.normalized() if away.length() > 1e-6 else Vector3.ZERO


func get_current_version() -> int:
	return 1
