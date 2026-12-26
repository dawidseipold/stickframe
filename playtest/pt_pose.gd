class_name PTPose
extends RefCounted
## Pose helpers of the playtest's connections (#234): poses in world directions, how far two poses
## are from each other, and the drawings between them.

## How far (stick pixels) a foot has to go in a connection before it is lifted and put down.
const STEP_MIN: float = 5.0
const STEP_LIFT: float = 0.22
const STEP_LIFT_MAX: float = 5.0
## The two feet move one after the other: each takes this share of the connection.
const STEP_SHARE: float = 0.62


## [param pose] turned about the vertical by [param yaw] degrees, so that drawn from the side it looks
## like the pose seen through a view with that yaw. The hips go to [param at].
static func world(pose: SFStickPose, yaw: float, at: Vector2) -> SFStickPose:
	var out: SFStickPose = pose.duplicate(true)
	var c: float = cos(deg_to_rad(yaw))
	var s: float = sin(deg_to_rad(yaw))
	var root: Vector3 = pose.points[2]
	for i in out.points.size():
		out.points[i] = _turn(pose.points[i] - root, c, s) + Vector3(at.x, at.y, 0.0)
	out.weapon_free = _turn(pose.weapon_free - root, c, s) + Vector3(at.x, at.y, 0.0)
	out.set_weapon_direction(_turn(pose.weapon_direction(), c, s))
	out.bend *= c
	out.gaze *= c
	if c < 0.0:
		out.weapon_layer = SFStickRaster.LAYER_GRIPS - pose.weapon_layer
		out.mirror_feet = not pose.mirror_feet
		for k in out.toes.size():
			out.toes[k] = 180.0 - pose.toes[k]
	return out


static func _turn(p: Vector3, c: float, s: float) -> Vector3:
	return Vector3(p.x * c - p.z * s, p.y, p.x * s + p.z * c)


static func moved(pose: SFStickPose, by: Vector2) -> SFStickPose:
	var out: SFStickPose = pose.duplicate(true)
	SFStickRig.move_all(out, Vector3(by.x, by.y, 0.0))
	return out


## How different two poses are, whatever their places: the way of all points and the weapon.
static func distance(a: SFStickPose, b: SFStickPose) -> float:
	var sum: float = absf(wrapf(a.weapon_angle - b.weapon_angle, -180.0, 180.0)) * 0.3
	for i in a.points.size():
		sum += ((a.points[i] - a.points[2]) - (b.points[i] - b.points[2])).length()
	return sum


## Drawing at [param t] (0-1) from [param a] to [param b], both in clip space of the same figure.
## With [param steps] the feet stand on the ground and step over one after the other instead of sliding.
static func between(a: SFStickPose, b: SFStickPose, t: float, steps: bool) -> SFStickPose:
	var w: float = SFStickTiming.ease_in_out(t)
	var out: SFStickPose = SFStickRig.blend(a, b, w)
	# The rest of the pose belongs to the clip that is coming.
	if t > 0.5:
		out.weapon = b.weapon
		out.weapon_hand = b.weapon_hand
		out.weapon_layer = b.weapon_layer
		out.both_hands = b.both_hands
		out.grip_socket = b.grip_socket
		out.mirror_feet = b.mirror_feet
		out.airborne = b.airborne
		out.toes = b.toes.duplicate()
	if not steps:
		return out
	var way_a: float = absf(b.points[8].x - a.points[8].x)
	var way_b: float = absf(b.points[10].x - a.points[10].x)
	var order := PackedInt32Array([8, 10] if way_a >= way_b else [10, 8])
	for i in 2:
		var foot: int = order[i]
		var start: float = i * (1.0 - STEP_SHARE)
		var u: float = SFStickTiming.ease_in_out(clampf((t - start) / STEP_SHARE, 0.0, 1.0))
		var from: Vector3 = a.points[foot]
		var to: Vector3 = b.points[foot]
		var at: Vector3 = from.lerp(to, u)
		var way: float = absf(to.x - from.x)
		if way > STEP_MIN:
			at.y -= sin(u * PI) * minf(way * STEP_LIFT, STEP_LIFT_MAX)
		SFStickRig.reach(out, foot, at)
	return out


## [param pose] breathing: the body goes up and down by [param by] pixels over feet that stay put.
static func breathe(pose: SFStickPose, by: float) -> SFStickPose:
	var out: SFStickPose = pose.duplicate(true)
	var left: Vector3 = out.points[8]
	var right: Vector3 = out.points[10]
	for i in [0, 1, 2, 3, 4, 5, 6, 7, 9]:
		out.points[i].y += by
	out.weapon_free.y += by
	SFStickRig.reach(out, 8, left)
	SFStickRig.reach(out, 10, right)
	return out
