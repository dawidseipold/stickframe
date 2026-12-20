class_name SFRagdoll
extends RefCounted
## Ragdoll simulation for authoring (#22, docs/PHYSICS.md §8), editor only (MuJoCo).
##
## The physical body is built from the rig's own skeleton: one MuJoCo body per bone at its rest
## place, a capsule to its child, the segment masses of [SFPoseStatics], knees and elbows as hinges
## about their bend axis within their bend range. Joints whose ranges all stay well under 90° (spine,
## neck, head, collarbones, wrists, ankles) are three hinges (bend, side, twist) inside the rig's
## own limits, twist included; the wide shoulders and hips are balls within a cone. Its joint
## angles are the poses' bone rotations, so a simulated frame turns back into an [SFPose] exactly.
## The weapon is a capsule on its hand (from its mesh) with its own mass; it collides with the floor
## only. The floor collides with the body and, with [member SFRagdollSettings.self_collision], the body
## with itself (arms against the trunk, leg against leg), except parts that are close in the
## skeleton or already touch at rest. Fixed step (60 ticks/s with substeps), a seeded spin at the
## handover: the same input gives the same frames.

const TICK_RATE: int = 60
## Bones that are hinges (bend only).
const HINGES: Array[StringName] = [&"LeftLowerArm", &"RightLowerArm", &"LeftLowerLeg", &"RightLowerLeg"]
## Bones left out (folded into their parent).
const SKIP: Array[StringName] = [&"Root", &"LeftToes", &"RightToes"]
const LIMB_RADIUS: float = 0.045
const TRUNK_RADIUS: float = 0.09
const HEAD_RADIUS: float = 0.1
const MIN_MASS: float = 0.2
const MAX_CONE: float = 170.0
## Bones that stay balls even when their limits are narrow enough for hinges: their bend reaches
## past 90°, where three hinges lock up (gimbal).
const WIDE: Array[StringName] = [&"LeftUpperArm", &"RightUpperArm", &"LeftUpperLeg", &"RightUpperLeg"]
## A joint is split into three hinges when its side range (the middle hinge) stays under this (°).
const MAX_EULER_SIDE: float = 60.0
## Thickness of a weapon's collision capsule (m): half its mesh's width across the blade, within this.
const WEAPON_MIN_RADIUS: float = 0.01
const WEAPON_MAX_RADIUS: float = 0.06
## Bodies this many steps apart in the skeleton never collide with each other.
const NEAR_STEPS: int = 2
## Parts closer than this at rest (m, between their surfaces) never collide with each other.
const REST_GAP: float = 0.01
## Smallest radius of gyration used for the hit's turn (m).
const MIN_GYRATION: float = 0.15

var settings: SFRagdollSettings
var substeps: int = 8
var _world: Object
## Bone order of the MuJoCo bodies (index + 1 = MuJoCo body id; 0 is the world).
var _bones: Array[StringName] = []
## Bone → {&"type": "free"|"ball"|"hinge"|"euler", &"axis": Vector3 (Godot, hinge),
## &"axes": [bend, side, twist axes] (Godot, euler)}.
var _joints: Dictionary = {}
var _hips_rest := Vector3.ZERO
## Bone → capsule at rest in skeleton space: [from, to, radius] (self-collision filter).
var _shapes: Dictionary = {}
## Hand → its weapon as a capsule in the hand's frame: [from, to, radius, mass].
var _weapons: Dictionary = {}
var _error: String = ""


func _init(p_settings: SFRagdollSettings = null) -> void:
	settings = p_settings if p_settings != null else SFRagdollSettings.new()


static func is_available() -> bool:
	return ClassDB.class_exists(&"SFMujocoWorld")


func get_last_error() -> String:
	return _error


## Builds the body from [param rig] (its skeleton, joint limits) and [param statics] (masses).
func build(rig: SFPoseRig, statics: SFPoseStatics) -> bool:
	_error = ""
	if not is_available():
		_error = "MuJoCo is not available (build native/stickframe_mujoco)."
		return false
	var xml: String = build_xml(rig, statics)
	map_parents(rig.skeleton)
	_world = ClassDB.instantiate(&"SFMujocoWorld")
	if _world.load_xml(xml) != OK:
		_error = _world.get_last_error()
		return false
	_world.set_frame_rate(TICK_RATE)
	_world.set_substeps(substeps)
	return true


## The MJCF document of the body (MuJoCo is z-up: Godot x, y, z = MuJoCo x, z, -y).
func build_xml(rig: SFPoseRig, statics: SFPoseStatics) -> String:
	var sk: Skeleton3D = rig.skeleton
	_bones.clear()
	_joints.clear()
	var masses: Dictionary = {}
	for e in statics.get_masses():
		var n := String(e[&"name"])
		if n == "head":
			n = "Head"
		if n.ends_with("Weapon"):
			continue
		masses[StringName(n)] = float(masses.get(StringName(n), 0.0)) + float(e[&"mass"])
	var hips: int = sk.find_bone("Hips")
	_hips_rest = sk.get_bone_rest(hips).origin
	_shapes.clear()
	_weapons = _weapon_shapes(rig, statics) if settings.keep_weapon else {}
	for hand: StringName in statics.weapon_mass:
		if settings.keep_weapon and not _weapons.has(hand):
			# No mesh to give it a shape: its mass stays welded into the hand.
			masses[hand] = float(masses.get(hand, 0.0)) + float(statics.weapon_mass[hand])
	var body: String = _body_xml(rig, hips, masses, 2)
	var contact: String = _contact_xml(sk) if settings.self_collision else ""
	return """<mujoco model="stickframe_ragdoll">
  <compiler angle="degree" inertiafromgeom="true" autolimits="true"/>
  <option timestep="%s" gravity="0 0 %s" integrator="implicitfast"/>
  <default>
    <joint damping="%s" armature="0.02"/>
    <geom contype="1" conaffinity="%d" friction="0.9 0.02 0.01" condim="3"/>
  </default>
  <worldbody>
    <geom name="floor" type="plane" size="40 40 0.1" contype="2" conaffinity="1"/>
%s  </worldbody>
%s</mujoco>
""" % [_f(1.0 / float(TICK_RATE * substeps), 8), _f(-statics.tuning.get_gravity()), _f(settings.damping), 3 if settings.self_collision else 2, body, contact]


## Each held weapon with a mesh as a capsule in its hand's frame, along the mesh's longest side:
## {hand: [from, to, radius, mass]}. Rounded to the millimetre so the body doesn't depend on float
## noise of the current pose.
func _weapon_shapes(rig: SFPoseRig, statics: SFPoseStatics) -> Dictionary:
	var out: Dictionary = {}
	var sk: Skeleton3D = rig.skeleton
	for hand: StringName in statics.weapon_mass:
		var mesh: MeshInstance3D = sk.get_node_or_null(NodePath("%s/Grip/Weapon" % hand)) as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.is_inside_tree():
			continue
		var to_hand: Transform3D = rig.get_bone_transform(hand).affine_inverse() * sk.global_transform.affine_inverse() * mesh.global_transform
		var box: AABB = mesh.mesh.get_aabb()
		var axis: int = box.get_longest_axis_index()
		var size: Vector3 = box.size
		var across: float = 0.0
		for k in 3:
			if k != axis:
				across = maxf(across, size[k])
		var radius: float = clampf(across * 0.5, WEAPON_MIN_RADIUS, WEAPON_MAX_RADIUS)
		var centre: Vector3 = box.get_center()
		var half := Vector3.ZERO
		half[axis] = maxf(size[axis] * 0.5 - radius, 0.0)
		var a: Vector3 = (to_hand * (centre - half)).snappedf(0.001)
		var b: Vector3 = (to_hand * (centre + half)).snappedf(0.001)
		out[hand] = [a, b, snappedf(radius, 0.001), snappedf(maxf(float(statics.weapon_mass[hand]), 0.01), 0.001)]
	return out


## Pairs of bodies that must not collide: close in the skeleton, or touching at rest (the trunk's
## capsules overlap the shoulders and hips there).
func _contact_xml(sk: Skeleton3D) -> String:
	var lines: String = ""
	for i in _bones.size():
		for j in range(i + 1, _bones.size()):
			var a: StringName = _bones[i]
			var b: StringName = _bones[j]
			if _steps_between(sk, a, b) <= NEAR_STEPS or _touch_at_rest(a, b):
				lines += '    <exclude body1="%s" body2="%s"/>\n' % [a, b]
	return "  <contact>\n%s  </contact>\n" % lines if lines != "" else ""


## Steps between two bones in the skeleton (through their common ancestor).
func _steps_between(sk: Skeleton3D, a: StringName, b: StringName) -> int:
	var up: Dictionary = {}
	var i: int = sk.find_bone(String(a))
	var n: int = 0
	while i >= 0:
		up[i] = n
		i = sk.get_bone_parent(i)
		n += 1
	i = sk.find_bone(String(b))
	n = 0
	while i >= 0:
		if up.has(i):
			return up[i] + n
		i = sk.get_bone_parent(i)
		n += 1
	return 1 << 20


func _touch_at_rest(a: StringName, b: StringName) -> bool:
	if not _shapes.has(a) or not _shapes.has(b):
		return false
	var sa: Array = _shapes[a]
	var sb: Array = _shapes[b]
	var pts: PackedVector3Array = Geometry3D.get_closest_points_between_segments(sa[0], sa[1], sb[0], sb[1])
	return pts[0].distance_to(pts[1]) < float(sa[2]) + float(sb[2]) + REST_GAP


func _body_xml(rig: SFPoseRig, i: int, masses: Dictionary, depth: int) -> String:
	var sk: Skeleton3D = rig.skeleton
	var bone := StringName(sk.get_bone_name(i))
	_bones.append(bone)
	var pad: String = "  ".repeat(depth)
	var pos: Vector3 = Vector3.ZERO if bone == &"Hips" else sk.get_bone_rest(i).origin
	var out: String = '%s<body name="%s" pos="%s">\n' % [pad, bone, _v(pos)]
	if bone == &"Hips":
		out += '%s  <freejoint name="root"/>\n' % pad
		_joints[bone] = {&"type": "free"}
	else:
		out += pad + "  " + _joint_xml(rig, i, bone) + "\n"
	# Rounded: the masses are measured on the posed figure and carry float noise; the body must be
	# the same whatever pose the rig is in, or runs would differ.
	var mass: float = snappedf(maxf(float(masses.get(bone, 0.0)), MIN_MASS), 0.001)
	out += pad + "  " + _geom_xml(sk, i, bone, mass) + "\n"
	if _weapons.has(bone):
		# The weapon hits the floor (contype 4 against the floor's affinity) but not the body it
		# is held across.
		var w: Array = _weapons[bone]
		out += pad + '  <geom name="%sWeapon" type="capsule" fromto="%s %s" size="%s" mass="%s" contype="4" conaffinity="2"/>\n' % [bone, _v(w[0]), _v(w[1]), _f(w[2]), _f(w[3])]
	for c in sk.get_bone_children(i):
		if SKIP.has(StringName(sk.get_bone_name(c))):
			continue
		out += _body_xml(rig, c, masses, depth + 1)
	return out + pad + "</body>\n"


func _joint_xml(rig: SFPoseRig, i: int, bone: StringName) -> String:
	var found: Array = rig.limits.get_limit(bone) if rig.limits != null else [null, false]
	var limit: SFJointLimit = found[0]
	if HINGES.has(bone) and limit != null:
		var axis: Vector3 = _bend_axis(rig.skeleton, i, found[1])
		_joints[bone] = {&"type": "hinge", &"axis": axis}
		return '<joint name="%s" type="hinge" axis="%s" range="%s %s"/>' % [bone, _v(axis), _f(limit.bend.x), _f(limit.bend.y)]
	if limit != null and not WIDE.has(bone) and maxf(absf(limit.side.x), absf(limit.side.y)) < MAX_EULER_SIDE:
		var axes: Array[Vector3] = _euler_axes(rig, i, found[1])
		_joints[bone] = {&"type": "euler", &"axes": axes}
		var ranges: Array[Vector2] = [limit.bend, limit.side, limit.twist]
		var parts: PackedStringArray = []
		for k in 3:
			parts.append('<joint name="%s_%s" type="hinge" axis="%s" range="%s %s"/>' % [bone, ["bend", "side", "twist"][k], _v(axes[k]), _f(ranges[k].x), _f(ranges[k].y)])
		return "\n".join(parts)
	var cone: float = MAX_CONE
	if limit != null:
		cone = minf(MAX_CONE, maxf(maxf(absf(limit.bend.x), absf(limit.bend.y)), maxf(absf(limit.side.x), absf(limit.side.y))))
	_joints[bone] = {&"type": "ball"}
	return '<joint name="%s" type="ball" range="0 %s"/>' % [bone, _f(maxf(cone, 1.0))]


## Bend axis of a hinge bone in its own (rest) frame, as the rig's joint limits measure bend.
static func _bend_axis(sk: Skeleton3D, i: int, mirrored: bool) -> Vector3:
	var children: PackedInt32Array = sk.get_bone_children(i)
	var d: Vector3 = sk.get_bone_rest(children[0]).origin.normalized() if not children.is_empty() else Vector3.DOWN
	if mirrored:
		d = Vector3(d.x, d.y, -d.z)
	var a: Vector3 = SFJointLimits.swing_axes(d)[0]
	return Vector3(-a.x, -a.y, a.z) if mirrored else a


## Bend, side and twist axes of a bone in its own (rest) frame, as [SFJointLimits] measures them
## (mirrored for a left bone that uses its right twin's limits).
static func _euler_axes(rig: SFPoseRig, i: int, mirrored: bool) -> Array[Vector3]:
	var d: Vector3 = rig._bone_direction(i)
	if mirrored:
		d = Vector3(d.x, d.y, -d.z)
	var sw: Array[Vector3] = SFJointLimits.swing_axes(d)
	var out: Array[Vector3] = [sw[0], sw[1], d]
	if mirrored:
		for k in 3:
			out[k] = Vector3(-out[k].x, -out[k].y, out[k].z)
	return out


func _geom_xml(sk: Skeleton3D, i: int, bone: StringName, mass: float) -> String:
	var children: PackedInt32Array = sk.get_bone_children(i)
	if bone == &"Head" or children.is_empty() and not String(bone).ends_with("Hand"):
		var centre: Vector3 = sk.get_bone_global_rest(i) * Vector3(0, HEAD_RADIUS * 1.1, 0)
		_shapes[bone] = [centre, centre, HEAD_RADIUS]
		return '<geom type="sphere" pos="%s" size="%s" mass="%s"/>' % [_v(Vector3(0, HEAD_RADIUS * 1.1, 0)), _f(HEAD_RADIUS), _f(mass)]
	var to: Vector3
	if String(bone).ends_with("Hand"):
		var parent_dir: Vector3 = sk.get_bone_rest(i).origin.normalized()
		to = parent_dir * 0.09
	else:
		to = sk.get_bone_rest(children[0]).origin
		if bone == &"UpperChest":
			to = sk.get_bone_rest(sk.find_bone("Neck")).origin
	var trunk: bool = [&"Hips", &"Spine", &"Chest", &"UpperChest"].has(bone)
	var r: float = TRUNK_RADIUS if trunk else LIMB_RADIUS
	if to.length() < 1e-3:
		to = Vector3(0, 0.05, 0)
	var g: Transform3D = sk.get_bone_global_rest(i)
	_shapes[bone] = [g.origin, g * to, r]
	return '<geom type="capsule" fromto="%s %s" size="%s" mass="%s"/>' % [_v(Vector3.ZERO), _v(to), _f(r), _f(mass)]


## Simulates from [param start] (the pose at the handover) moving like it moved from
## [param before] one tick earlier, for [param ticks] ticks. Returns one pose per tick, the first
## being [param start] itself as the body takes it.
func simulate(start: SFPose, before: SFPose, ticks: int) -> Array[SFPose]:
	var out: Array[SFPose] = []
	if _world == null:
		return out
	var q1: PackedFloat64Array = pose_to_qpos(start)
	var q0: PackedFloat64Array = pose_to_qpos(before) if before != null else q1
	var qvel: PackedFloat64Array = _world.differentiate_qpos(q0, q1, 1.0 / TICK_RATE)
	_add_hit(qvel, start)
	var rng := RandomNumberGenerator.new()
	rng.seed = settings.seed
	for k in range(3, qvel.size()):
		qvel[k] += rng.randf_range(-settings.jitter, settings.jitter)
	_world.reset()
	_world.set_state(q1, qvel)
	out.append(read_pose(start))
	for t in ticks:
		_world.step_frame()
		out.append(read_pose(start))
	return out


## The hit as a change of the body's speed: the impulse over the whole mass, and its turn about
## the centre of mass over a rough body inertia.
func _add_hit(qvel: PackedFloat64Array, start: SFPose) -> void:
	var j: Vector3 = settings.get_impulse()
	if j.length() < 1e-9:
		return
	var mass: float = _world.get_total_mass()
	var dv: Vector3 = j / mass
	var mj := _to_mj(dv)
	qvel[0] += mj.x
	qvel[1] += mj.y
	qvel[2] += mj.z
	var body: int = _bones.find(settings.hit_bone) + 1
	if body <= 0:
		return
	var c: Vector3 = _world.get_center_of_mass()
	var r: Vector3 = _world.get_body_transform(body).origin - c
	var torque: Vector3 = r.cross(j)
	if torque.length() < 1e-9:
		return
	# The body's inertia about the turn's axis through the centre of mass, segment by segment
	# (as if it were stiff for the instant of the hit).
	var n: Vector3 = torque.normalized()
	var inertia: float = 0.0
	for k in _bones.size():
		var d: Vector3 = _world.get_body_center_of_mass(k + 1) - c
		inertia += _world.get_body_mass(k + 1) * (d - n * d.dot(n)).length_squared()
	inertia = maxf(inertia, mass * MIN_GYRATION * MIN_GYRATION)
	var w_world: Vector3 = torque / inertia
	var hips: Transform3D = _world.get_body_transform(1)
	var w_local: Vector3 = _to_mj(hips.basis.inverse() * w_world)
	qvel[3] += w_local.x
	qvel[4] += w_local.y
	qvel[5] += w_local.z


## The body's joint positions for [param pose].
func pose_to_qpos(pose: SFPose) -> PackedFloat64Array:
	var q := PackedFloat64Array()
	for bone in _bones:
		var j: Dictionary = _joints[bone]
		match j[&"type"]:
			"free":
				var hips_rot: Quaternion = pose.root.basis.get_rotation_quaternion() * pose.bone_rotations.get(&"Hips", Quaternion.IDENTITY)
				var hips_pos: Vector3 = pose.root * _hips_rest
				var p := _to_mj(hips_pos)
				var r := _quat_to_mj(hips_rot)
				q.append_array([p.x, p.y, p.z, r.w, r.x, r.y, r.z])
			"ball":
				var r := _quat_to_mj(pose.bone_rotations.get(bone, Quaternion.IDENTITY))
				q.append_array([r.w, r.x, r.y, r.z])
			"hinge":
				var rot: Quaternion = pose.bone_rotations.get(bone, Quaternion.IDENTITY)
				var a: Vector3 = j[&"axis"]
				q.append(wrapf(2.0 * atan2(Vector3(rot.x, rot.y, rot.z).dot(a), rot.w), -PI, PI))
			"euler":
				# Three hinges turn the body by R(bend) R(side) R(twist) about fixed axes: in the
				# axes' own basis that is an XYZ Euler turn.
				var axes: Array = j[&"axes"]
				var basis := Basis(axes[0] as Vector3, axes[1] as Vector3, axes[2] as Vector3)
				var rot := Basis(pose.bone_rotations.get(bone, Quaternion.IDENTITY))
				var e: Vector3 = (basis.inverse() * rot * basis).get_euler(EULER_ORDER_XYZ)
				q.append_array([e.x, e.y, e.z])
	return q


## The simulated body now, as a pose ([param template] gives the parts physics doesn't move:
## weapon grips, items).
func read_pose(template: SFPose) -> SFPose:
	var pose: SFPose = template.duplicate(true) as SFPose
	pose.pins.clear()
	var globals: Dictionary = {}
	for k in _bones.size():
		globals[_bones[k]] = _world.get_body_transform(k + 1)
	var hips: Transform3D = globals[&"Hips"]
	pose.root = Transform3D(hips.basis.orthonormalized(), hips.origin - hips.basis.orthonormalized() * _hips_rest)
	pose.bone_rotations[&"Hips"] = Quaternion.IDENTITY
	for k in range(1, _bones.size()):
		var bone: StringName = _bones[k]
		var parent: StringName = _parent_of(bone)
		var local: Basis = (globals[parent] as Transform3D).basis.orthonormalized().inverse() * (globals[bone] as Transform3D).basis.orthonormalized()
		pose.bone_rotations[bone] = local.get_rotation_quaternion()
	return pose


var _parents: Dictionary = {}


func _parent_of(bone: StringName) -> StringName:
	return _parents.get(bone, &"Hips")


## Remembers each body's parent (from the rig's skeleton) for [method read_pose].
func map_parents(sk: Skeleton3D) -> void:
	_parents.clear()
	for bone in _bones:
		var p: int = sk.get_bone_parent(sk.find_bone(String(bone)))
		while p >= 0 and not _bones.has(StringName(sk.get_bone_name(p))):
			p = sk.get_bone_parent(p)
		if p >= 0:
			_parents[bone] = StringName(sk.get_bone_name(p))


## Hash of the simulation state (determinism checks).
func get_state_hash() -> String:
	return _world.get_state_hash() if _world != null else ""


static func _to_mj(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.z, v.y)


static func _quat_to_mj(q: Quaternion) -> Quaternion:
	var a := _to_mj(Vector3(q.x, q.y, q.z))
	return Quaternion(a.x, a.y, a.z, q.w)


static func _v(v: Vector3) -> String:
	var m := _to_mj(v)
	return "%s %s %s" % [_f(m.x), _f(m.y), _f(m.z)]


static func _f(x: float, digits: int = 6) -> String:
	return String.num(x, digits)
