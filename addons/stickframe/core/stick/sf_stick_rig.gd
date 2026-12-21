@tool
class_name SFStickRig
extends RefCounted
## The stick model's skeleton (#228): v44's 11 points, their parents and posing helpers.
## Points are clip space (SFStickPose): X forward, Y down, Z towards the viewer of the side view.

const HEAD: int = 0
const TORSO: int = 1
const HIPS: int = 2
const COUNT: int = 11
## Parent of each point; -1 for the hips (the root).
const PARENT: PackedInt32Array = [1, 2, -1, 1, 3, 1, 5, 2, 7, 2, 9]
## Short names for the UI.
const NAMES: PackedStringArray = ["Head", "Torso", "Hips", "Left elbow", "Left hand", "Right elbow",
	"Right hand", "Knee A", "Foot A", "Knee B", "Foot B"]
## Ends of two-bone limbs → their middle joint.
const LIMB_MIDDLE: Dictionary = {4: 3, 6: 5, 8: 7, 10: 9}
## Hands and feet: the points that can be pinned to the floor or a wall.
const ENDS: PackedInt32Array = [4, 6, 8, 10]
## Where the other hand holds each weapon by default, pixels along it from the holding hand (v44
## `mounts` sockets: none, scythe, cleaver, spear, hammer, half-moons).
const GRIP_SOCKETS: PackedFloat32Array = [0.0, -8.0, -5.0, 13.0, -5.0, 0.0]
## Two pins this close (stick pixels) count as the same spot, so the point holds between keys.
const PIN_HOLD_DISTANCE: float = 1.0


## A neutral standing pose (red's v44 idle), feet on the ground.
static func rest_points() -> PackedVector3Array:
	var v44: Array = [[66, 60], [59, 66], [60, 81], [62, 77], [69, 81], [56, 76], [69, 82],
		[66.894, 93.643], [68, 108], [59.971, 95.4], [53, 108]]
	var depth: Array = [0, 0, 0, -3, -3, 3, 3, -3, -3, 3, 3]
	var out := PackedVector3Array()
	for i in COUNT:
		out.append(Vector3(v44[i][0] - 60.0, v44[i][1] - 108.0, depth[i]))
	return out


## Every point below [param index] in the tree (not the point itself).
static func descendants(index: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in COUNT:
		var p: int = PARENT[i]
		while p >= 0:
			if p == index:
				out.append(i)
				break
			p = PARENT[p]
	return out


## Moves the whole figure by [param delta].
static func move_all(pose: SFStickPose, delta: Vector3) -> void:
	for i in pose.points.size():
		pose.points[i] += delta
	pose.weapon_free += delta


## Turns [param index] about its parent towards [param target] (the bone keeps its length);
## everything below it turns along. The weapon turns with the hand holding it.
static func rotate_to(pose: SFStickPose, index: int, target: Vector3) -> void:
	var parent: int = PARENT[index]
	if parent < 0:
		move_all(pose, target - pose.points[index])
		return
	var pivot: Vector3 = pose.points[parent]
	var from: Vector3 = pose.points[index] - pivot
	var to: Vector3 = target - pivot
	if from.length_squared() < 1e-9 or to.length_squared() < 1e-9:
		return
	var turn := Quaternion(from.normalized(), to.normalized())
	var moved: PackedInt32Array = descendants(index)
	moved.append(index)
	for i in moved:
		pose.points[i] = pivot + turn * (pose.points[i] - pivot)
	if pose.weapon_hand in moved:
		pose.set_weapon_direction(turn * pose.weapon_direction())


## Two-bone IK: puts the end of a limb ([param end], a hand or foot) at [param target], keeping both
## bone lengths and the side the middle joint bends to. Out of reach, the limb stretches towards it.
static func reach(pose: SFStickPose, end: int, target: Vector3) -> void:
	var mid: int = LIMB_MIDDLE.get(end, -1)
	if mid < 0:
		rotate_to(pose, end, target)
		return
	var root: Vector3 = pose.points[PARENT[mid]]
	var a: float = pose.points[mid].distance_to(root)
	var b: float = pose.points[end].distance_to(pose.points[mid])
	var to: Vector3 = target - root
	var d: float = clampf(to.length(), absf(a - b) + 1e-3, a + b - 1e-3)
	if to.length_squared() < 1e-9:
		return
	var dir: Vector3 = to.normalized()
	var bend: Vector3 = pose.points[mid] - root
	bend -= dir * bend.dot(dir)
	if bend.length_squared() < 1e-9:
		bend = Vector3(-dir.y, dir.x, 0.0)
	bend = bend.normalized()
	var x: float = (a * a - b * b + d * d) / (2.0 * d)
	var h: float = sqrt(maxf(a * a - x * x, 0.0))
	var old_end_dir: Vector3 = pose.points[end] - pose.points[mid]
	var new_mid: Vector3 = root + dir * x + bend * h
	var new_end: Vector3 = root + dir * d
	pose.points[mid] = new_mid
	pose.points[end] = new_end
	if pose.weapon_hand == end and old_end_dir.length_squared() > 1e-9:
		var turn := Quaternion(old_end_dir.normalized(), (new_end - new_mid).normalized())
		pose.set_weapon_direction(turn * pose.weapon_direction())


## The pose between [param a] and [param b] at [param t] (0-1): every bone turns from its direction
## in a to its direction in b (lengths blend), the hips move straight. Flags come from a.
static func blend(a: SFStickPose, b: SFStickPose, t: float) -> SFStickPose:
	var out: SFStickPose = a.duplicate(true)
	if a.points.size() != COUNT or b.points.size() != COUNT:
		return out
	out.points[HIPS] = a.points[HIPS].lerp(b.points[HIPS], t)
	# Parents come before children when walking from the hips: torso, legs, then the arms and head.
	for i in [1, 7, 9, 0, 3, 5, 8, 10, 4, 6]:
		var p: int = PARENT[i]
		var da: Vector3 = a.points[i] - a.points[p]
		var db: Vector3 = b.points[i] - b.points[p]
		var length: float = lerpf(da.length(), db.length(), t)
		var dir: Vector3
		if da.length_squared() < 1e-9 or db.length_squared() < 1e-9:
			dir = da.lerp(db, t).normalized()
		else:
			dir = da.normalized().slerp(db.normalized(), t) if da.normalized().dot(db.normalized()) > -0.999 else da.lerp(db, t).normalized()
		out.points[i] = out.points[p] + dir * length
	out.weapon_angle = a.weapon_angle + wrapf(b.weapon_angle - a.weapon_angle, -180.0, 180.0) * t
	out.weapon_pitch = lerpf(a.weapon_pitch, b.weapon_pitch, t)
	out.weapon_size = lerpf(a.weapon_size, b.weapon_size, t)
	out.weapon_free = a.weapon_free.lerp(b.weapon_free, t)
	out.bend = lerpf(a.bend, b.bend, t)
	out.gaze = lerpf(a.gaze, b.gaze, t)
	out.look_y = lerpf(a.look_y, b.look_y, t)
	out.turn = lerpf(a.turn, b.turn, t)
	# A hand or foot pinned at the same place in both keys stays there in between (no sliding).
	for i in a.pinned:
		if b.pinned.has(i) and a.points[i].distance_to(b.points[i]) < PIN_HOLD_DISTANCE:
			reach(out, i, a.points[i])
	if a.toes.size() == 2 and b.toes.size() == 2:
		for k in 2:
			out.toes[k] = a.toes[k] + wrapf(b.toes[k] - a.toes[k], -180.0, 180.0) * t
	# Two hands on the weapon in both keys: the other hand stays on it in between (v44 grips13).
	if t > 0.0 and t < 1.0 and grips(a) and grips(b):
		apply_grip(out)
	return out


## The hand that is not holding the weapon (4 or 6), -1 when the weapon is free.
static func off_hand(pose: SFStickPose) -> int:
	if pose.weapon_hand == 6:
		return 4
	if pose.weapon_hand == 4:
		return 6
	return -1


## Whether the other hand holds the weapon too (the grip module).
static func grips(pose: SFStickPose) -> bool:
	return pose.both_hands and off_hand(pose) >= 0 and pose.weapon != SFStickPose.Weapon.NONE and pose.weapon != SFStickPose.Weapon.HALF_MOONS


## Pixels along the weapon from the holding hand to where the other hand holds it.
static func socket_of(pose: SFStickPose) -> float:
	if not is_nan(pose.grip_socket):
		return pose.grip_socket
	return GRIP_SOCKETS[clampi(int(pose.weapon), 0, GRIP_SOCKETS.size() - 1)]


## Where the other hand holds the weapon, clip space.
static func grip_point(pose: SFStickPose) -> Vector3:
	return pose.weapon_root() + pose.weapon_direction() * socket_of(pose) * pose.weapon_size


## Puts the other hand on the weapon (its arm reaches; out of reach it stretches towards it).
static func apply_grip(pose: SFStickPose) -> void:
	if grips(pose):
		reach(pose, off_hand(pose), grip_point(pose))


## Drags the other hand of a two-handed grip: the weapon turns about the holding hand so its grip
## heads for [param target], and the hand follows it.
static func swing_by_off_hand(pose: SFStickPose, target: Vector3) -> void:
	var socket: float = socket_of(pose)
	var to: Vector3 = target - pose.weapon_root()
	if absf(socket) > 1e-3 and to.length_squared() > 1e-6:
		pose.set_weapon_direction(to * signf(socket))
	apply_grip(pose)
