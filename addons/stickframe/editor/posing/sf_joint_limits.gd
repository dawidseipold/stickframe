@tool
class_name SFJointLimits
extends Resource
## How far each joint of a humanoid stickman turns (#93), so a pose can't twist a knee or a foot
## round or bend a joint the wrong way. Limits are given for the right side and the middle; a
## left bone uses its right twin, mirrored. Bones without an entry (Root, Hips) turn freely.
## See [SFJointLimit] for the axes and signs.
##
## The defaults are the usual active ranges of motion of an adult (AAOS / Norkin & White tables),
## rounded and spread over the rig's bones: the back's range over its three segments, forearm
## turning (pronation and supination) mostly in the forearm, so the wrist itself twists little.
## The shoulder only limits its twist: its swing is a cone wider than these boxes can describe.

## Bone (right side or middle) → its limit.
@export var limits: Dictionary[StringName, SFJointLimit] = {}

const _MIRROR_PREFIX: String = "Left"


static func make_default() -> SFJointLimits:
	var out := SFJointLimits.new()
	var add := func(bone: StringName, bend: Vector2, side: Vector2, twist: Vector2) -> void:
		out.limits[bone] = SFJointLimit.make(bend, side, twist)
	# Back: forward bend is negative about +Z for a bone pointing up. Per segment, three segments.
	for bone: StringName in [&"Spine", &"Chest", &"UpperChest"]:
		add.call(bone, Vector2(-30, 20), Vector2(-20, 20), Vector2(-25, 25))
	add.call(&"Neck", Vector2(-45, 40), Vector2(-35, 35), Vector2(-50, 50))
	add.call(&"Head", Vector2(-35, 30), Vector2(-20, 20), Vector2(-30, 30))
	add.call(&"RightShoulder", Vector2(-20, 20), Vector2(-25, 25), Vector2(-10, 10))
	add.call(&"RightUpperArm", Vector2(-180, 180), Vector2(-180, 180), Vector2(-95, 95))
	add.call(&"RightLowerArm", Vector2(-3, 155), Vector2(-5, 5), Vector2(-90, 90))
	add.call(&"RightHand", Vector2(-80, 80), Vector2(-35, 35), Vector2(-25, 25))
	add.call(&"RightUpperLeg", Vector2(-45, 150), Vector2(-35, 120), Vector2(-50, 50)) # side 120: Dawid 2026-12-20
	add.call(&"RightLowerLeg", Vector2(-160, 3), Vector2(-4, 4), Vector2(-15, 15))
	add.call(&"RightFoot", Vector2(-65, 30), Vector2(-25, 25), Vector2(-15, 15))
	add.call(&"RightToes", Vector2(-35, 70), Vector2(-5, 5), Vector2(-5, 5))
	return out


## The limit for [param bone] and whether it is mirrored (a left bone using its right twin), as
## [limit or null, mirrored].
func get_limit(bone: StringName) -> Array:
	if limits.has(bone):
		return [limits[bone], false]
	var s := String(bone)
	if s.begins_with(_MIRROR_PREFIX):
		var twin := StringName("Right" + s.substr(_MIRROR_PREFIX.length()))
		if limits.has(twin):
			return [limits[twin], true]
	return [null, false]


## [param q] (a joint's turn on top of an unrotated rest, in the parent's frame) brought inside
## [param limit]. [param direction] is the bone's own direction at rest (towards its child).
## Returns [param q] itself when it is already inside.
static func clamp_rotation(q: Quaternion, direction: Vector3, limit: SFJointLimit) -> Quaternion:
	var parts: Array = decompose(q, direction)
	var bend: float = parts[0]
	var side: float = parts[1]
	var twist: float = parts[2]
	var b: float = clampf(bend, limit.bend.x, limit.bend.y)
	var s: float = clampf(side, limit.side.x, limit.side.y)
	var t: float = clampf(twist, limit.twist.x, limit.twist.y)
	if is_equal_approx(b, bend) and is_equal_approx(s, side) and is_equal_approx(t, twist):
		return q
	return compose(b, s, t, direction)


## How many degrees [param q] is past [param limit] on its worst axis (0 = inside). Compares the
## decomposed angles, so [param q] and [code]-q[/code] (the same turn) give the same answer.
static func excess(q: Quaternion, direction: Vector3, limit: SFJointLimit) -> float:
	var parts: Array = decompose(q, direction)
	var worst: float = 0.0
	var ranges: Array[Vector2] = [limit.bend, limit.side, limit.twist]
	for i in 3:
		var v: float = parts[i]
		worst = maxf(worst, maxf(ranges[i].x - v, v - ranges[i].y))
	return worst


## [bend, side, twist] in degrees of [param q] for a bone pointing along [param direction].
static func decompose(q: Quaternion, direction: Vector3) -> Array:
	var d: Vector3 = direction.normalized()
	var axes: Array[Vector3] = swing_axes(d)
	var v := Vector3(q.x, q.y, q.z)
	var p: Vector3 = d * v.dot(d)
	var twist := Quaternion(p.x, p.y, p.z, q.w)
	twist = twist.normalized() if twist.length_squared() > 1e-12 else Quaternion.IDENTITY
	var swing: Quaternion = (q * twist.inverse()).normalized()
	var twist_angle: float = wrapf(2.0 * atan2(Vector3(twist.x, twist.y, twist.z).dot(d), twist.w), -PI, PI)
	var sv: Vector3 = _rotation_vector(swing)
	return [rad_to_deg(sv.dot(axes[0])), rad_to_deg(sv.dot(axes[1])), rad_to_deg(twist_angle)]


## The turn with [param bend], [param side] and [param twist] (degrees) for a bone pointing along
## [param direction]: twist about the bone first, then the swing.
static func compose(bend: float, side: float, twist: float, direction: Vector3) -> Quaternion:
	var d: Vector3 = direction.normalized()
	var axes: Array[Vector3] = swing_axes(d)
	var sv: Vector3 = axes[0] * deg_to_rad(bend) + axes[1] * deg_to_rad(side)
	var swing: Quaternion = Quaternion(sv.normalized(), sv.length()) if sv.length() > 1e-9 else Quaternion.IDENTITY
	return (swing * Quaternion(d, deg_to_rad(twist))).normalized()


## The bend axis (the side axis +Z across the bone) and the side axis (across bone and bend axis).
## A bone that points along +Z itself (the collarbones) bends about +X instead.
static func swing_axes(d: Vector3) -> Array[Vector3]:
	var a1: Vector3 = Vector3(0, 0, 1) - d * d.z
	if a1.length() < 0.3:
		a1 = Vector3(1, 0, 0) - d * d.x
	a1 = a1.normalized()
	return [a1, d.cross(a1).normalized()]


## Axis × angle (radians) of [param q] along its shorter way round.
static func _rotation_vector(q: Quaternion) -> Vector3:
	var r: Quaternion = q if q.w >= 0.0 else -q
	var s: float = sqrt(maxf(1.0 - r.w * r.w, 0.0))
	if s < 1e-9:
		return Vector3.ZERO
	return Vector3(r.x, r.y, r.z) / s * (2.0 * acos(clampf(r.w, -1.0, 1.0)))


## Mirrors a turn across the body's middle plane (normal +Z), like [method SFPoseRig.mirror].
static func mirror_rotation(q: Quaternion) -> Quaternion:
	return Quaternion(-q.x, -q.y, q.z, q.w)
