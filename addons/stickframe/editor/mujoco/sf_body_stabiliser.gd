class_name SFBodyStabiliser
extends SFStabiliser
## The MuJoCo stabiliser (#54, docs/PHYSICS.md §4) on the character's real body: the balance
## controller of [SFStabiliser] (SFMujocoBalance) runs on a body built from the rig's own skeleton
## (bone lengths, the segment masses of [SFPoseStatics], the held weapon), not on the prototype
## humanoid. Keyed poses go in as [SFPose]s, one per tick; the stabilised poses come back as
## [SFPose]s, with the legs, the hips and the steps made by the controller.
##
## The body uses the prototype's joint names and axes (fighter frame: x forward, y up, z to the
## right), so the controller, the effort groups and the anticipation plan work unchanged. Every bone
## of the rig has an identity rest rotation and faces +x, so a bone's rotation is the product of its
## hinges' turns about those axes, in order. Joints the prototype doesn't have get their own names
## in the same groups: the chest and upper chest (sp_*_c, sp_*_u), the head (nk_*_h), the
## collarbones (sh_c*_l/r) and the twists of the neck and wrists (nk_z, wr_x).

## Hinge axes of each bone in the Godot frame, in order (the bone turns about the first, then the
## second, then the third). Sides: L = left bone, R = right bone, "" = both. A null axis is filled
## with the rig's own bend axis (elbows, knees), turned so that a positive angle bends the joint.
const FLEX := Vector3(0, 0, 1)  # prototype "0 -1 0": forward flexion
const BACK := Vector3(0, 0, -1)  # prototype "0 1 0"
const UP := Vector3(0, 1, 0)  # prototype "0 0 1": twist about the vertical
const FWD := Vector3(1, 0, 0)

## Bone → joints: [name, axis, range (degrees)]. "%s" in a name is the side (l / r); an axis of
## FWD is mirrored for right bones (abduction away from the body on both sides).
const JOINTS: Dictionary[StringName, Array] = {
	&"Spine": [["sp_y", BACK, Vector2(-30, 70)], ["sp_x", FWD, Vector2(-35, 35)], ["sp_z", UP, Vector2(-45, 45)]],
	&"Chest": [["sp_y_c", BACK, Vector2(-30, 70)], ["sp_x_c", FWD, Vector2(-35, 35)], ["sp_z_c", UP, Vector2(-45, 45)]],
	&"UpperChest": [["sp_y_u", BACK, Vector2(-30, 70)], ["sp_x_u", FWD, Vector2(-35, 35)], ["sp_z_u", UP, Vector2(-45, 45)]],
	&"Neck": [["nk_y", BACK, Vector2(-40, 50)], ["nk_x", FWD, Vector2(-30, 30)], ["nk_z", UP, Vector2(-60, 60)]],
	&"Head": [["nk_y_h", BACK, Vector2(-40, 50)], ["nk_x_h", FWD, Vector2(-30, 30)], ["nk_z_h", UP, Vector2(-60, 60)]],
	&"Shoulder": [["sh_cy_%s", FLEX, Vector2(-30, 30)], ["sh_cx_%s", FWD, Vector2(-30, 30)], ["sh_cz_%s", UP, Vector2(-30, 30)]],
	&"UpperArm": [["sh_y_%s", FLEX, Vector2(-180, 180)], ["sh_x_%s", FWD, Vector2(-90, 180)], ["sh_z_%s", UP, Vector2(-180, 180)]],
	&"LowerArm": [["el_%s", null, Vector2(0, 160)]],
	&"Hand": [["wr_y_%s", FLEX, Vector2(-90, 90)], ["wr_z_%s", UP, Vector2(-45, 45)], ["wr_x_%s", FWD, Vector2(-90, 90)]],
	&"UpperLeg": [["hip_y_%s", FLEX, Vector2(-30, 120)], ["hip_x_%s", FWD, Vector2(-30, 60)], ["hip_z_%s", UP, Vector2(-40, 40)]],
	&"LowerLeg": [["knee_%s", BACK, Vector2(0, 150)]],
	&"Foot": [["an_y_%s", FLEX, Vector2(-45, 35)], ["an_x_%s", FWD, Vector2(-25, 25)]],
}
## Which way a positive elbow / knee angle bends (prototype: elbow "0 -1 0", knee "0 1 0").
const BEND_SENSE: Dictionary[StringName, Vector3] = {&"LowerArm": FLEX, &"LowerLeg": BACK}
## Groups whose stiffness is shared by several bones in a row: bones per group.
const SERIES: Dictionary[StringName, int] = {&"trunk": 3, &"neck": 2}
## Bones the controller drives (not keyed): the legs.
const LEG_BONES: Array[StringName] = [&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"RightUpperLeg", &"RightLowerLeg", &"RightFoot"]
## Body names the controller looks for.
const BODY_NAMES: Dictionary[StringName, String] = {
	&"Hips": "pelvis", &"Head": "head", &"LeftFoot": "foot_l", &"RightFoot": "foot_r",
	&"LeftHand": "hand_l", &"RightHand": "hand_r",
}
const LIMB_RADIUS: float = 0.045
const TRUNK_RADIUS: float = 0.09
const HEAD_RADIUS: float = 0.1
const MIN_MASS: float = 0.2
## Shin capsule length as a share of the shin, so it never touches the floor in front of the ankle.
const SHIN_SHARE: float = 0.8
## Foot box half height (m).
const FOOT_HALF_HEIGHT: float = 0.025
## Narrowest and widest stance the run starts from (m between the ankles, sideways).
const MIN_WIDTH: float = 0.1
const MAX_WIDTH: float = 0.6
## Lowest the hips may start under their straight-leg height (m).
const MAX_DROP: float = 0.3
## Highest the hips may start: knees soft, never locked (the controller needs bent knees to step,
## and the rest pose rule says so too, PHYSICS.md §4.1). The prototype's stance drop.
const MIN_DROP: float = 0.05
## The body has fallen when its hips end lower than this share of their standing height (the head
## alone says nothing: a deep bow puts it low too).
const FALLEN_HIPS_SHARE: float = 0.55

## Bone order of the MuJoCo bodies (index + 1 = body id).
var bones: Array[StringName] = []
## Bone → [[joint name, axis (Godot)], ...] in hinge order.
var bone_joints: Dictionary[StringName, Array] = {}
var _parents: Dictionary[StringName, StringName] = {}
var _hips_rest := Vector3.ZERO
## The pelvis body sits between the hip joints, not at the Hips bone (which is behind them on the
## rig): the controller assumes the legs hang straight under it. Hips bone → pelvis origin.
var _pelvis_offset := Vector3.ZERO
var _rest_height: float = 0.0
var _sole: float = 0.0
var _error: String = ""


## Builds the body from [param rig] and [param statics] (masses, weapon, tuning).
func _init(rig: SFPoseRig = null, statics: SFPoseStatics = null) -> void:
	super(null)
	if rig == null or statics == null:
		_error = "No figure to build the body from."
		return
	if not SFRagdoll.is_available():
		_error = "MuJoCo is not available (build native/stickframe_mujoco)."
		return
	tuning = statics.tuning
	var xml: String = build_xml(rig, statics)
	var sk: Skeleton3D = rig.skeleton
	var params: Dictionary = tuning.to_balance_params()
	params["thigh"] = sk.get_bone_rest(sk.find_bone("LeftLowerLeg")).origin.length()
	params["shin"] = sk.get_bone_rest(sk.find_bone("LeftFoot")).origin.length()
	params["hip_width"] = sk.get_bone_global_rest(sk.find_bone("LeftUpperLeg")).origin.distance_to(sk.get_bone_global_rest(sk.find_bone("RightUpperLeg")).origin)
	if not _load(xml, params):
		_error = "The body did not load into MuJoCo."


func is_ready() -> bool:
	return balance != null


func get_last_error() -> String:
	return _error


## The MJCF document of the body (MuJoCo is z-up: Godot x, y, z = MuJoCo x, -z, y).
func build_xml(rig: SFPoseRig, statics: SFPoseStatics) -> String:
	var sk: Skeleton3D = rig.skeleton
	bones.clear()
	bone_joints.clear()
	_parents.clear()
	_sole = rig.sole_height
	var masses: Dictionary = {}
	for e in statics.get_masses():
		var n := String(e[&"name"])
		if n == "head":
			n = "Head"
		if n.ends_with("Weapon"):
			continue
		masses[StringName(n)] = float(masses.get(StringName(n), 0.0)) + float(e[&"mass"])
	var dummy := SFRagdoll.new()
	var weapons: Dictionary = dummy._weapon_shapes(rig, statics)
	for hand: StringName in statics.weapon_mass:
		if not weapons.has(hand):
			masses[hand] = float(masses.get(hand, 0.0)) + float(statics.weapon_mass[hand])
	var hips: int = sk.find_bone("Hips")
	_hips_rest = sk.get_bone_rest(hips).origin
	var hip_l: Vector3 = sk.get_bone_rest(sk.find_bone("LeftUpperLeg")).origin
	var hip_r: Vector3 = sk.get_bone_rest(sk.find_bone("RightUpperLeg")).origin
	_pelvis_offset = (hip_l + hip_r) * 0.5
	var ankle: float = sk.get_bone_global_rest(sk.find_bone("LeftFoot")).origin.y
	_rest_height = sk.get_bone_global_rest(hips).origin.y - (ankle - _sole)
	var acts := PackedStringArray()
	var body: String = _body_xml(rig, hips, masses, weapons, 2, acts)
	return """<mujoco model="stickframe_balance">
  <compiler angle="degree" inertiafromgeom="true"/>
  <option timestep="%s" gravity="0 0 %s" integrator="implicitfast" noslip_iterations="%d"/>
  <default><geom friction="0.9 0.02 0.01" condim="3" contype="1" conaffinity="2"/></default>
  <worldbody>
    <geom name="floor" type="plane" size="40 40 0.1" contype="2" conaffinity="1"/>
%s  </worldbody>
  <actuator>%s</actuator>
</mujoco>
""" % [_f(1.0 / float(tuning.ticks_per_second * tuning.substeps), 8), _f(-tuning.get_gravity()), tuning.noslip_iterations, body, "".join(acts)]


func _body_xml(rig: SFPoseRig, i: int, masses: Dictionary, weapons: Dictionary, depth: int, acts: PackedStringArray) -> String:
	var sk: Skeleton3D = rig.skeleton
	var bone := StringName(sk.get_bone_name(i))
	bones.append(bone)
	var pad: String = "  ".repeat(depth)
	var name: String = BODY_NAMES.get(bone, String(bone))
	var pos: Vector3 = Vector3(0, _rest_height + 0.05, 0) if bone == &"Hips" else sk.get_bone_rest(i).origin
	if _parents.get(bone, &"") == &"Hips":
		pos -= _pelvis_offset
	var out: String = '%s<body name="%s" pos="%s">\n' % [pad, name, _v(pos)]
	if bone == &"Hips":
		out += '%s  <freejoint name="root"/>\n' % pad
	else:
		for j: Array in _joints_of(rig, i, bone):
			out += '%s  <joint name="%s" type="hinge" axis="%s" range="%s %s" damping="0.5" armature="0.01" limited="true"/>\n' % [pad, j[0], _v(j[1]), _f(j[2].x), _f(j[2].y)]
			var group: StringName = SFMujocoModelBuilder.group_of(j[0])
			# Joints in a row of the same group (three spine bones, neck and head) act as springs in
			# series: each gets the stiffness × their count, so the chain is as stiff as one joint.
			var kp: float = tuning.get_stiffness(group) * float(SERIES.get(group, 1))
			var f: Vector2 = tuning.get_joint_strength_range(j[0], group)
			acts.append('<position name="%s" joint="%s" kp="%s" kv="%s" forcerange="%s %s" ctrlrange="-3.2 3.2" ctrllimited="true" forcelimited="true"/>'
					% [j[0], j[0], _f(kp), _f(tuning.damping_ratio_kv * kp), _f(-f.x), _f(f.y)])
	var mass: float = snappedf(maxf(float(masses.get(bone, 0.0)), MIN_MASS), 0.001)
	out += pad + "  " + _geom_xml(rig, i, bone, mass) + "\n"
	out += _sites_xml(rig, i, bone, pad + "  ")
	if weapons.has(bone):
		var w: Array = weapons[bone]
		# The weapon is its own body (welded to the hand) so the controller can measure its inertia
		# for the wrist's wobble damping; it touches nothing.
		var wname: String = "sword" if bone == &"RightHand" else "%sWeapon" % bone
		out += '%s  <body name="%s"><geom type="capsule" fromto="%s %s" size="%s" mass="%s" contype="0" conaffinity="0"/></body>\n' % [pad, wname, _v(w[0]), _v(w[1]), _f(w[2]), _f(w[3])]
	for c in sk.get_bone_children(i):
		var cn := StringName(sk.get_bone_name(c))
		if cn == &"LeftToes" or cn == &"RightToes":
			continue
		_parents[cn] = bone
		out += _body_xml(rig, c, masses, weapons, depth + 1, acts)
	return out + pad + "</body>\n"


## The hinges of one bone: [name, axis (Godot), range].
func _joints_of(rig: SFPoseRig, i: int, bone: StringName) -> Array:
	var b := String(bone)
	var side: String = "l" if b.begins_with("Left") else ("r" if b.begins_with("Right") else "")
	var kind := StringName(b.trim_prefix("Left").trim_prefix("Right"))
	var out: Array = []
	var list: Array[Array] = []
	if JOINTS.has(kind):
		list.assign(JOINTS[kind])
	for j: Array in list:
		var n: String = String(j[0]) % side if String(j[0]).contains("%s") else String(j[0])
		var axis: Variant = j[1]
		if axis == null:
			axis = SFRagdoll._bend_axis(rig.skeleton, i, side == "l" and _mirrored(rig, bone))
			if (axis as Vector3).dot(BEND_SENSE[kind]) < 0.0:
				axis = -(axis as Vector3)
		elif axis == FWD and side == "r":
			axis = -FWD
		out.append([n, axis, j[2]])
	bone_joints[bone] = out.map(func(e: Array) -> Array: return [e[0], e[1]])
	return out


static func _mirrored(rig: SFPoseRig, bone: StringName) -> bool:
	return rig.limits != null and bool(rig.limits.get_limit(bone)[1])


func _geom_xml(rig: SFPoseRig, i: int, bone: StringName, mass: float) -> String:
	var sk: Skeleton3D = rig.skeleton
	var children: PackedInt32Array = sk.get_bone_children(i)
	if bone == &"Head":
		return '<geom type="sphere" pos="%s" size="%s" mass="%s"/>' % [_v(Vector3(0, HEAD_RADIUS * 1.1, 0)), _f(HEAD_RADIUS), _f(mass)]
	if bone == &"LeftFoot" or bone == &"RightFoot":
		# The sole as a box from the heel to the toe joint (the support area SFPoseStatics uses), on
		# the floor when the ankle is at sole height.
		var toes: Vector3 = sk.get_bone_rest(sk.find_bone(String(bone).replace("Foot", "Toes"))).origin
		var back: float = rig.settings.heel_back if rig.settings != null else 0.05
		var half_w: float = rig.settings.foot_half_width if rig.settings != null else 0.045
		var tip: float = toes.x
		var half_l: float = (tip + back) * 0.5
		var centre := Vector3(tip - half_l, -_sole + FOOT_HALF_HEIGHT, 0.0)
		var name: String = BODY_NAMES[bone]
		return '<geom name="%s" type="box" pos="%s" size="%s %s %s" mass="%s" friction="1.0 0.02 0.01"/>' % [name, _v(centre), _f(half_l), _f(half_w), _f(FOOT_HALF_HEIGHT), _f(mass)]
	var to: Vector3
	if String(bone).ends_with("Hand"):
		to = sk.get_bone_rest(i).origin.normalized() * 0.09
	elif children.is_empty():
		to = Vector3(0, 0.05, 0)
	else:
		to = sk.get_bone_rest(children[0]).origin
		if bone == &"UpperChest":
			to = sk.get_bone_rest(sk.find_bone("Neck")).origin
		elif String(bone).ends_with("LowerLeg"):
			to *= SHIN_SHARE
	var trunk: bool = [&"Hips", &"Spine", &"Chest", &"UpperChest"].has(bone)
	var r: float = TRUNK_RADIUS if trunk else LIMB_RADIUS
	if to.length() < 1e-3:
		to = Vector3(0, 0.05, 0)
	var from := Vector3.ZERO
	if bone == &"Hips":
		from -= _pelvis_offset
		to -= _pelvis_offset
	return '<geom type="capsule" fromto="%s %s" size="%s" mass="%s"/>' % [_v(from), _v(to), _f(r), _f(mass)]


## Sites the controller and the anticipation plan read: ankles, soles, hands, head.
func _sites_xml(rig: SFPoseRig, i: int, bone: StringName, pad: String) -> String:
	var sk: Skeleton3D = rig.skeleton
	match bone:
		&"LeftFoot", &"RightFoot":
			var s: String = "l" if bone == &"LeftFoot" else "r"
			return '%s<site name="ankle_%s" pos="0 0 0"/>\n%s<site name="sole_%s" pos="%s"/>\n' % [pad, s, pad, s, _v(Vector3(0, -_sole, 0))]
		&"LeftHand", &"RightHand":
			var s: String = "l" if bone == &"LeftHand" else "r"
			return '%s<site name="hand_%s" pos="%s"/>\n' % [pad, s, _v(sk.get_bone_rest(i).origin.normalized() * 0.05)]
		&"Head":
			return '%s<site name="head" pos="%s"/>\n' % [pad, _v(Vector3(0, HEAD_RADIUS * 1.1, 0))]
	return ""


# --- Poses in and out ----------------------------------------------------------------------------

## Hinge angles (degrees) of the keyed upper body of [param pose]: every joint but the legs'. The
## controller keeps the pelvis upright, so the keyed tilt of the hips is carried by the spine: the
## trunk leans in the world as keyed.
func upper_of(pose: SFPose) -> Dictionary:
	var out: Dictionary = {}
	var tilt: Basis = _hips_tilt(pose)
	for bone: StringName in bone_joints:
		if LEG_BONES.has(bone):
			continue
		var rot := Basis(pose.bone_rotations.get(bone, Quaternion.IDENTITY))
		if bone == &"Spine":
			rot = tilt * rot
		var angles: Array[float] = decompose(rot, bone)
		var joints: Array = bone_joints[bone]
		for k in joints.size():
			out[joints[k][0]] = angles[k]
	return out


## The hips' rotation without their heading (yaw): what the keys tilt them by.
static func _hips_tilt(pose: SFPose) -> Basis:
	var world: Basis = pose.root.basis.orthonormalized() * Basis(pose.bone_rotations.get(&"Hips", Quaternion.IDENTITY))
	return Basis(UP, _yaw_of(world)).inverse() * world


static func _yaw_of(b: Basis) -> float:
	var x: Vector3 = b.x
	return atan2(-x.z, x.x)


## Angles (degrees) of [param bone]'s hinges that turn it by [param rot] (their turns in order).
func decompose(rot: Basis, bone: StringName) -> Array[float]:
	var joints: Array = bone_joints[bone]
	var out: Array[float] = []
	if joints.size() == 1:
		var a: Vector3 = joints[0][1]
		var q := rot.get_rotation_quaternion()
		out.append(rad_to_deg(wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(a), q.w), -PI, PI)))
		return out
	var a1: Vector3 = joints[0][1]
	var a2: Vector3 = joints[1][1]
	var a3: Vector3 = joints[2][1] if joints.size() > 2 else a1.cross(a2)
	# A left-handed axis set (a mirrored side) is made right-handed by flipping the last axis; its
	# angle flips with it.
	var s: float = 1.0 if a1.cross(a2).dot(a3) > 0.0 else -1.0
	var basis := Basis(a1, a2, a3 * s)
	var e: Vector3 = (basis.inverse() * rot.orthonormalized() * basis).get_euler(EULER_ORDER_XYZ)
	out.append(rad_to_deg(e.x))
	out.append(rad_to_deg(e.y))
	if joints.size() > 2:
		out.append(rad_to_deg(e.z) * s)
	return out


## The rotation of [param bone] made by its hinges at [param degrees] (joint name → degrees).
func compose(degrees: Dictionary, bone: StringName) -> Quaternion:
	var b := Basis.IDENTITY
	for j: Array in bone_joints[bone]:
		b = b * Basis(j[1] as Vector3, deg_to_rad(float(degrees.get(j[0], 0.0))))
	return b.get_rotation_quaternion()


## The pose of tick [param t] of [param run], placed by [param place] (the stance frame → the
## figure's place), with [param template] giving what the body doesn't move (toes, grips, items).
func pose_of(run: Run, t: int, template: SFPose, place: Transform3D) -> SFPose:
	var pose: SFPose = template.duplicate(true) as SFPose
	pose.pins.clear()
	var pelvis: Transform3D = place * run.roots[t]
	var hb: Basis = pelvis.basis.orthonormalized()
	pose.root = Transform3D(hb, pelvis.origin - hb * (_pelvis_offset + _hips_rest))
	pose.bone_rotations[&"Hips"] = Quaternion.IDENTITY
	for bone: StringName in bone_joints:
		pose.bone_rotations[bone] = compose(run.poses[t], bone)
	return pose


## Where the figure of [param pose] stands, as the stance the run starts from: {front, width, drop
## (for [method SFStabiliser.run]), place (stance frame → the figure's place: the point between the
## ankles on the floor, turned to the hips' heading)}.
func stance_of(pose: SFPose, rig: SFPoseRig) -> Dictionary:
	rig.apply(pose)
	var la: Vector3 = rig.get_bone_transform(&"LeftFoot").origin
	var ra: Vector3 = rig.get_bone_transform(&"RightFoot").origin
	var hips: Transform3D = rig.get_bone_transform(&"Hips")
	var yaw: float = _yaw_of(hips.basis.orthonormalized())
	var mid := Vector3((la.x + ra.x) * 0.5, 0.0, (la.z + ra.z) * 0.5)
	var place := Transform3D(Basis(UP, yaw), mid)
	var l: Vector3 = place.affine_inverse() * la
	var r: Vector3 = place.affine_inverse() * ra
	var floor_y: float = minf(la.y, ra.y) - _sole
	return {
		&"front": (l.x - r.x) * 0.5,
		&"width": clampf(r.z - l.z, MIN_WIDTH, MAX_WIDTH),
		&"drop": clampf(_rest_height - (hips.origin.y - floor_y), MIN_DROP, MAX_DROP),
		&"place": place,
	}


## Stabilises [param keyed] (one keyed pose per tick) on the body: the run starts from the first
## pose's stance; [param pushes] as in [method SFStabiliser.run]. Returns {&"run": Run, &"poses":
## Array[SFPose] (placed like the keys), &"steps": [{tick, side, from, to, planned}] (Godot, placed),
## &"place": Transform3D, &"fell": bool}.
func stabilise(keyed: Array[SFPose], rig: SFPoseRig, pushes: Array[Dictionary] = [], anticipate: Variant = null) -> Dictionary:
	var out: Dictionary = {&"run": null, &"poses": [] as Array[SFPose], &"steps": [], &"place": Transform3D.IDENTITY, &"fell": false}
	if balance == null or keyed.is_empty():
		return out
	var snap: Array = rig._snapshot()
	var stance: Dictionary = stance_of(keyed[0], rig)
	rig._restore(snap)
	var upper: Array[Dictionary] = []
	for p in keyed:
		upper.append(upper_of(p))
	var r: Run = run(upper, stance[&"front"], stance[&"width"], stance[&"drop"], pushes, anticipate)
	var place: Transform3D = stance[&"place"]
	var poses: Array[SFPose] = []
	for t in r.poses.size():
		poses.append(pose_of(r, t, keyed[t], place))
	var steps: Array = []
	for s: Dictionary in r.steps:
		var e: Dictionary = s.duplicate()
		if e.has("from"):
			e["from"] = place * (e["from"] as Vector3)
		if e.has("to"):
			e["to"] = place * (e["to"] as Vector3)
		steps.append(e)
	out[&"run"] = r
	out[&"poses"] = poses
	out[&"steps"] = steps
	out[&"place"] = place
	out[&"fell"] = not r.roots.is_empty() and r.roots[-1].origin.y < FALLEN_HIPS_SHARE * _rest_height
	return out


static func _v(v: Vector3) -> String:
	return "%s %s %s" % [_f(v.x), _f(-v.z), _f(v.y)]


static func _f(x: float, digits: int = 6) -> String:
	return String.num(x, digits)
