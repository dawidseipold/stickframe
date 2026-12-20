@tool
class_name SFPoseStatics
extends RefCounted
## What gravity does to a held pose (#19, #20): centre of mass (weapon included), support area of
## the feet on the ground, how the weight splits between the feet, the torque each joint must hold
## and how much of its strength that is (effort), and an estimate of how high the character could
## jump from this crouch. Static only: no velocities, so a pose is judged as if frozen.
##
## Masses: [SFMassModel] (the character's body mass split by the standard table of
## [SFPhysicsTuning]); weapon masses from the body's "weapon_mass" metadata. Strength and gravity
## (1.8 × real) come from [SFPhysicsTuning], so superhuman characters show low efforts.

## A joint → the bones on its far side (away from the hips) and its strength group.
const ARM_CHAIN: Array[StringName] = [&"UpperArm", &"LowerArm", &"Hand"]
const LEG_CHAIN: Array[StringName] = [&"UpperLeg", &"LowerLeg", &"Foot"]
const GROUP_OF: Dictionary[StringName, StringName] = {
	&"Neck": &"neck", &"Spine": &"trunk", &"Chest": &"trunk", &"UpperChest": &"trunk",
	&"UpperArm": &"shoulder", &"LowerArm": &"elbow", &"Hand": &"wrist",
	&"UpperLeg": &"hip", &"LowerLeg": &"knee", &"Foot": &"ankle",
}

var rig: SFPoseRig
var grips: SFGripRig
var tuning: SFPhysicsTuning
var mass_model: SFMassModel
var settings: SFPosingSettings
## Hand → weapon mass in kg.
var weapon_mass: Dictionary = {}
## Hand → weapon centre of mass in the grip frame (rest grip, slide 0).
var _weapon_com: Dictionary = {}
var _model: Node3D


func _init(p_rig: SFPoseRig, p_grips: SFGripRig, model: Node3D, body: SFBodyParams, p_tuning: SFPhysicsTuning = null) -> void:
	rig = p_rig
	grips = p_grips
	settings = rig.settings
	tuning = p_tuning if p_tuning != null else SFPhysicsTuning.new()
	mass_model = SFMassModel.new(tuning, body)
	_model = model
	reload_weapons()


## Reads the weapons' masses and centres of mass again (after a hand-over or a stretch, #94).
func reload_weapons() -> void:
	var model: Node3D = _model
	_weapon_com = {}
	weapon_mass = model.get_meta(&"weapon_mass", {}) if model != null else {}
	# Weapons from the weapon creator know their real centre of mass (it may be shifted by the
	# balance setting); the bodies' own weapons are uniform, so their mesh centroid is it.
	var coms: Dictionary = model.get_meta(&"weapon_com", {}) if model != null else {}
	for hand: StringName in weapon_mass:
		if coms.has(hand):
			_weapon_com[hand] = coms[hand]
			continue
		var mesh_node: MeshInstance3D = rig.skeleton.get_node_or_null(NodePath("%s/Grip/Weapon" % hand)) as MeshInstance3D
		if mesh_node != null and mesh_node.mesh != null:
			_weapon_com[hand] = _volume_centroid(mesh_node.mesh)


# --- Masses --------------------------------------------------------------------------------------

## Every point mass of the pose: [{name, mass, pos}] in skeleton space.
func get_masses() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p := func(b: StringName) -> Vector3: return rig.get_bone_transform(b).origin
	var head_top: Vector3 = rig.get_handle_position(&"HeadTop") if rig.get_handles().has(&"HeadTop") else p.call(&"Head")
	out.append({&"name": &"head", &"mass": mass_model.get_segment_mass(&"head"), &"pos": (p.call(&"Head") + head_top) * 0.5})
	# Trunk: spread over the four torso segments by length.
	var torso: Array[StringName] = [&"Hips", &"Spine", &"Chest", &"UpperChest", &"Neck"]
	var lengths: Array[float] = []
	var total_len: float = 0.0
	for i in torso.size() - 1:
		var l: float = p.call(torso[i]).distance_to(p.call(torso[i + 1]))
		lengths.append(l)
		total_len += l
	for i in torso.size() - 1:
		var share: float = lengths[i] / total_len if total_len > 0.0 else 0.25
		out.append({&"name": torso[i], &"mass": mass_model.get_segment_mass(&"trunk") * share, &"pos": (p.call(torso[i]) + p.call(torso[i + 1])) * 0.5})
	for side in ["Left", "Right"]:
		var b := func(n: String) -> StringName: return StringName(side + n)
		var tip: Vector3 = rig.get_handle_position(b.call("HandTip")) if rig.get_handles().has(b.call("HandTip")) else p.call(b.call("Hand"))
		out.append({&"name": b.call("UpperArm"), &"mass": mass_model.get_segment_mass(&"upper_arm"), &"pos": (p.call(b.call("UpperArm")) + p.call(b.call("LowerArm"))) * 0.5})
		out.append({&"name": b.call("LowerArm"), &"mass": mass_model.get_segment_mass(&"forearm_hand"), &"pos": (p.call(b.call("LowerArm")) + tip) * 0.5})
		out.append({&"name": b.call("UpperLeg"), &"mass": mass_model.get_segment_mass(&"thigh"), &"pos": (p.call(b.call("UpperLeg")) + p.call(b.call("LowerLeg"))) * 0.5})
		var shin_foot: float = mass_model.get_segment_mass(&"shin_foot")
		out.append({&"name": b.call("LowerLeg"), &"mass": shin_foot * (1.0 - settings.foot_mass_share), &"pos": (p.call(b.call("LowerLeg")) + p.call(b.call("Foot"))) * 0.5})
		out.append({&"name": b.call("Foot"), &"mass": shin_foot * settings.foot_mass_share, &"pos": (p.call(b.call("Foot")) + p.call(b.call("Toes"))) * 0.5})
	for hand: StringName in weapon_mass:
		out.append({&"name": StringName(String(hand) + "Weapon"), &"mass": float(weapon_mass[hand]), &"pos": get_weapon_com(hand)})
	return out


func get_weapon_com(hand: StringName) -> Vector3:
	var local: Vector3 = _weapon_com.get(hand, Vector3.ZERO)
	if grips != null and grips.has_grip(hand):
		return grips.get_grip_transform(hand) * (local - grips.get_handle_axis(hand) * grips.get_slide(hand))
	var grip: Node3D = rig.skeleton.get_node_or_null(NodePath("%s/Grip" % hand)) as Node3D
	var offset: Transform3D = grip.transform if grip != null else Transform3D.IDENTITY
	return rig.get_bone_transform(hand) * offset * local


## Moment of inertia of [param hand]'s weapon about the wrist (kg·m²), the weapon taken as a point
## mass at its centre of mass. 0 when the hand holds nothing.
func get_weapon_inertia(hand: StringName) -> float:
	if not weapon_mass.has(hand):
		return 0.0
	var lever: float = get_weapon_com(hand).distance_to(rig.get_bone_transform(hand).origin)
	return float(weapon_mass[hand]) * lever * lever


func get_total_mass() -> float:
	var m: float = 0.0
	for e in get_masses():
		m += e[&"mass"]
	return m


func get_com() -> Vector3:
	var m: float = 0.0
	var sum := Vector3.ZERO
	for e in get_masses():
		m += e[&"mass"]
		sum += e[&"pos"] * e[&"mass"]
	return sum / m if m > 0.0 else Vector3.ZERO


# --- Support -------------------------------------------------------------------------------------

## Feet that touch the ground (sole within [member SFPosingSettings.contact_tolerance]).
func get_grounded_feet() -> Array[StringName]:
	var out: Array[StringName] = []
	for foot: StringName in [&"LeftFoot", &"RightFoot"]:
		if _contact_points(foot).size() > 0:
			out.append(foot)
	return out


## Ankle positions of the feet that touch the ground: foot → position (rig space), as
## [SFFootStep] wants them (#102).
func get_grounded_ankles() -> Dictionary:
	var out: Dictionary = {}
	for foot in get_grounded_feet():
		out[foot] = rig.get_bone_transform(foot).origin
	return out


## Ground contact corners of one foot (on y = 0), or none when it is in the air.
func _contact_points(foot: StringName) -> PackedVector2Array:
	var ankle: Transform3D = rig.get_bone_transform(foot)
	var toes: Vector3 = rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin
	var heel_y: float = ankle.origin.y - rig.sole_height
	var tol: float = settings.contact_tolerance
	var out := PackedVector2Array()
	var forward := Vector2(toes.x - ankle.origin.x, toes.z - ankle.origin.z)
	if forward.length() < 1e-4:
		forward = Vector2(1, 0)
	var side: Vector2 = forward.normalized().orthogonal() * settings.foot_half_width
	var heel := Vector2(ankle.origin.x, ankle.origin.z) - forward.normalized() * settings.heel_back
	if heel_y < tol:
		out.append(heel + side)
		out.append(heel - side)
	if toes.y < tol:
		var t := Vector2(toes.x, toes.z)
		out.append(t + side)
		out.append(t - side)
	return out


## Support area on the ground (x, z): the convex hull of every contact corner.
func get_support_polygon() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for foot in get_grounded_feet():
		pts.append_array(_contact_points(foot))
	if pts.size() < 3:
		return pts
	return Geometry2D.convex_hull(pts)


## Signed distance (m) of the centre of mass from the support edge: positive inside.
func get_balance_margin() -> float:
	var c3: Vector3 = get_com()
	return get_support_margin(Vector2(c3.x, c3.z))


## Signed distance (m) of a ground point (x, z) from the support edge: positive inside, -INF
## without a support area.
func get_support_margin(c: Vector2) -> float:
	var poly: PackedVector2Array = get_support_polygon()
	if poly.size() < 3:
		return -INF
	var d: float = INF
	for i in poly.size() - 1:
		d = minf(d, Geometry2D.get_closest_point_to_segment(c, poly[i], poly[i + 1]).distance_to(c))
	return d if Geometry2D.is_point_in_polygon(c, poly) else -d


func is_balanced() -> bool:
	return get_balance_margin() >= 0.0


## Share of the weight on each grounded foot (lever rule along the line between the feet).
func get_foot_loads() -> Dictionary[StringName, float]:
	var feet: Array[StringName] = get_grounded_feet()
	var out: Dictionary[StringName, float] = {}
	if feet.size() == 1:
		out[feet[0]] = 1.0
	elif feet.size() == 2:
		var a: Vector2 = _patch_centre(feet[0])
		var b: Vector2 = _patch_centre(feet[1])
		var c3: Vector3 = get_com()
		var ab: Vector2 = b - a
		var t: float = clampf((Vector2(c3.x, c3.z) - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		out[feet[0]] = 1.0 - t
		out[feet[1]] = t
	return out


func _patch_centre(foot: StringName) -> Vector2:
	var pts: PackedVector2Array = _contact_points(foot)
	var c := Vector2.ZERO
	for p in pts:
		c += p
	return c / maxf(pts.size(), 1)


# --- Joint loads ---------------------------------------------------------------------------------

## Torque (N·m) and effort (share of the joint's strength) for every joint:
## {bone: {torque, effort, group}}. Arms and head carry their own weight (and the weapon); the spine
## carries everything above it; legs carry the ground force minus their own weight.
## [param accelerations] (mass name from [method get_masses] → m/s²) makes it dynamic: each mass
## then also needs the force that accelerates it (d'Alembert), and the ground pushes with the whole
## body's weight plus its acceleration, split over the feet like the weight.
func get_joint_loads(accelerations: Dictionary = {}) -> Dictionary:
	var g: float = tuning.get_gravity()
	var masses: Array[Dictionary] = get_masses()
	var by_name: Dictionary = {}
	for e in masses:
		by_name[e[&"name"]] = e
	var out: Dictionary = {}
	var gravity := Vector3(0, -g, 0)
	# Neck and spine: everything above.
	var above: Dictionary = {
		&"Neck": [&"head"],
		&"UpperChest": [&"head", &"UpperChest"],
		&"Chest": [&"head", &"UpperChest", &"Chest"],
		&"Spine": [&"head", &"UpperChest", &"Chest", &"Spine"],
	}
	for joint: StringName in above:
		var names: Array = above[joint].duplicate()
		if joint != &"Neck":
			for side in ["Left", "Right"]:
				names.append_array([StringName(side + "UpperArm"), StringName(side + "LowerArm")])
			for hand: StringName in weapon_mass:
				names.append(StringName(String(hand) + "Weapon"))
		out[joint] = _torque(joint, names, by_name, gravity, {}, accelerations)
	# Arms: the weapon hangs on its hand (half on each hand when the second hand holds it).
	for side in ["Left", "Right"]:
		var hand := StringName(side + "Hand")
		var weapon_share: Dictionary = {}
		for wh: StringName in weapon_mass:
			var supported: bool = grips != null and grips.has_grip(wh) and grips.is_supported(wh)
			if wh == hand:
				weapon_share[StringName(String(wh) + "Weapon")] = 0.5 if supported else 1.0
			elif supported and SFGripRig.OTHER_HAND.get(wh, &"") == hand:
				weapon_share[StringName(String(wh) + "Weapon")] = 0.5
		var chain: Array = [StringName(side + "UpperArm"), StringName(side + "LowerArm")]
		for i in ARM_CHAIN.size():
			# Shoulder: upper arm + forearm; elbow: forearm; wrist: only what the hand holds.
			out[StringName(side + ARM_CHAIN[i])] = _torque(StringName(side + ARM_CHAIN[i]), chain.slice(i), by_name, gravity, weapon_share, accelerations)
	# Legs: ground force at the foot patch, minus the leg's own weight below the joint.
	var loads: Dictionary[StringName, float] = get_foot_loads()
	var ground_force := Vector3.ZERO
	for e in masses:
		ground_force += (accelerations.get(e[&"name"], Vector3.ZERO) - gravity) * float(e[&"mass"])
	for side in ["Left", "Right"]:
		var foot := StringName(side + "Foot")
		var grf: Vector3 = ground_force * loads.get(foot, 0.0)
		var cop2: Vector2 = _patch_centre(foot) if loads.has(foot) else Vector2.ZERO
		var cop := Vector3(cop2.x, 0.0, cop2.y)
		var segs: Array[StringName] = [StringName(side + "UpperLeg"), StringName(side + "LowerLeg"), StringName(side + "Foot")]
		for i in LEG_CHAIN.size():
			var joint := StringName(side + LEG_CHAIN[i])
			var names: Array = []
			for j in range(i, segs.size()):
				names.append(segs[j])
			var entry: Dictionary = _torque(joint, names, by_name, gravity, {}, accelerations)
			var j_pos: Vector3 = rig.get_bone_transform(joint).origin
			var tau: Vector3 = entry[&"vector"] + (cop - j_pos).cross(grf) if loads.has(foot) else entry[&"vector"]
			out[joint] = _entry(joint, tau)
	return out


func _torque(joint: StringName, names: Array, by_name: Dictionary, gravity: Vector3, extra: Dictionary, accelerations: Dictionary = {}) -> Dictionary:
	var j: Vector3 = rig.get_bone_transform(joint).origin
	var tau := Vector3.ZERO
	for n in names:
		if by_name.has(n):
			tau += (by_name[n][&"pos"] - j).cross((gravity - accelerations.get(n, Vector3.ZERO)) * float(by_name[n][&"mass"]))
	for n in extra:
		if by_name.has(n):
			tau += (by_name[n][&"pos"] - j).cross((gravity - accelerations.get(n, Vector3.ZERO)) * float(by_name[n][&"mass"]) * float(extra[n]))
	return _entry(joint, tau, by_name)


func _entry(joint: StringName, tau: Vector3, by_name: Dictionary = {}) -> Dictionary:
	var key := StringName(String(joint).trim_prefix("Left").trim_prefix("Right"))
	var group: StringName = GROUP_OF.get(key, &"trunk")
	var strength: float = tuning.get_strength(group)
	if key == &"Hand" and _wrist_works_ulnar(joint, tau, by_name):
		strength = tuning.get_wrist_ulnar_strength()
	return {&"vector": tau, &"torque": tau.length(), &"group": group, &"effort": tau.length() / strength if strength > 0.0 else 0.0}


## The wrist is stronger towards the little finger (ulnar: the blade tips down towards the
## forearm's line) than towards the thumb (radial). The muscle works against [param tau]; it is
## ulnar when it turns the weapon towards the forearm's direction.
func _wrist_works_ulnar(hand: StringName, tau: Vector3, by_name: Dictionary) -> bool:
	var weapon := StringName(String(hand) + "Weapon")
	if not by_name.has(weapon):
		return false
	var wrist: Vector3 = rig.get_bone_transform(hand).origin
	var forearm: Vector3 = wrist - rig.get_bone_transform(StringName(String(hand).replace("Hand", "LowerArm"))).origin
	var blade: Vector3 = by_name[weapon][&"pos"] - wrist
	var towards_forearm := blade.cross(forearm)
	if towards_forearm.length_squared() < 1e-12:
		return false
	return (-tau).dot(towards_forearm) > 0.0


# --- Balance assist ------------------------------------------------------------------------------

## Moves the hips (the whole figure, feet kept where they are) so the centre of mass comes over the
## middle of the support area (#20). Grounded feet are pinned for the move; feet that were not
## pinned before stay unpinned afterwards. Returns false when no foot touches the ground.
func balance() -> bool:
	var feet: Array[StringName] = get_grounded_feet()
	if feet.is_empty():
		return false
	var added: Array[StringName] = []
	for foot in feet:
		if not rig.is_pinned(foot):
			rig.pin(foot)
			added.append(foot)
	for _i in settings.balance_iterations:
		var poly: PackedVector2Array = get_support_polygon()
		var target := Vector2.ZERO
		for p in poly:
			target += p
		target /= maxf(poly.size(), 1)
		var c: Vector3 = get_com()
		var miss := Vector2(target.x - c.x, target.y - c.z)
		if miss.length() < settings.balance_tolerance:
			break
		rig.move_figure(Vector3(miss.x, 0.0, miss.y))
	for foot in added:
		rig.unpin(foot)
	return true


## What the physics layer's pelvis needs (#21): how far the hips must move (feet kept where they
## are) to bring the centre of mass at least [param margin] inside the support area, by the
## smallest move, and where the grounded feet are. Measured on the rig's current pose, which is
## left as it was. Empty when no foot touches the ground.
func balance_shift(margin: float) -> Dictionary:
	var feet: Array[StringName] = get_grounded_feet()
	if feet.is_empty():
		return {}
	var pins: Dictionary = {}
	for foot in feet:
		pins[foot] = rig.get_bone_transform(foot).origin
	var snap: Array = rig._snapshot()
	var start: Vector3 = rig.skeleton.get_bone_pose_position(rig._idx(SFPoseRig.ROOT))
	for foot in feet:
		if not rig.is_pinned(foot):
			rig.pin(foot)
	for _i in settings.balance_iterations:
		var miss: Vector2 = _miss_inside(margin)
		if miss.length() < settings.balance_tolerance:
			break
		rig.move_figure(Vector3(miss.x, 0.0, miss.y))
	var shift: Vector3 = rig.skeleton.get_bone_pose_position(rig._idx(SFPoseRig.ROOT)) - start
	rig._restore(snap)
	return {&"shift": Vector3(shift.x, 0.0, shift.z), &"pins": pins}


## Ground move that brings the centre of mass [param margin] inside the support area (zero when it
## already is, or when there is no area).
func _miss_inside(margin: float) -> Vector2:
	var poly: PackedVector2Array = get_support_polygon()
	if poly.size() < 3:
		return Vector2.ZERO
	var c3: Vector3 = get_com()
	var c := Vector2(c3.x, c3.z)
	var centre := Vector2.ZERO
	for p in poly:
		centre += p
	centre /= poly.size()
	var inside: bool = Geometry2D.is_point_in_polygon(c, poly)
	var edge := c
	var d: float = INF
	for i in poly.size():
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(c, poly[i], poly[(i + 1) % poly.size()])
		if q.distance_to(c) < d:
			d = q.distance_to(c)
			edge = q
	if inside and d >= margin:
		return Vector2.ZERO
	var inward: Vector2 = (centre - edge).normalized() if centre.distance_to(edge) > 1e-6 else Vector2.ZERO
	return edge + inward * minf(margin, centre.distance_to(edge)) - c


## Balance assist (#20, docs/PHYSICS.md §5): changes the rig's pose, by the smallest change, until
## the centre of mass is [member SFPosingSettings.assist_margin] inside the feet. Corrections in
## [member SFPosingSettings.assist_order]: move the hips (feet kept), lift and swing a free leg
## (a foot that carries less weight may leave the ground), lean the torso, swing the free arm (the
## one without a weapon). Grounded feet never slide. Leaves the rig in the suggested pose.
## Returns {&"balanced": bool, &"margin": float, &"used": [correction names], &"released": [feet
## that left the ground]}; balanced false with no feet on the ground.
func suggest_balance() -> Dictionary:
	var feet: Array[StringName] = get_grounded_feet()
	var used: Array[String] = []
	if feet.is_empty():
		return {&"balanced": false, &"margin": -INF, &"used": used, &"released": []}
	var target: float = settings.assist_margin
	for foot in feet:
		if not rig.is_pinned(foot):
			rig.pin(foot)
	for stage: String in settings.assist_order:
		if get_balance_margin() >= target - settings.balance_tolerance:
			break
		var before: float = get_balance_margin()
		match stage:
			"hips":
				var shift: Dictionary = balance_shift(target)
				if not shift.is_empty():
					rig.move_figure(shift[&"shift"])
			"free_leg":
				_lift_free_leg(target)
				_assist_bones(_free_leg_bones(), target)
			"torso":
				_assist_bones([&"Spine", &"Chest", &"UpperChest"], target)
			"free_arm":
				_assist_bones(_free_arm_bones(), target)
			"effort":
				pass
		if get_balance_margin() > before + 1e-4:
			used.append(stage)
	# Effort (#54): runs even when the pose is already balanced; it may not cost balance.
	if settings.assist_order.has("effort"):
		var over: float = get_over_effort()
		if over > 0.0:
			_relieve_effort(target)
			if get_over_effort() < over - 1e-4:
				used.append("effort")
	var released: Array[StringName] = []
	for foot in feet:
		if not get_grounded_feet().has(foot):
			released.append(foot)
			rig.unpin(foot)
	var margin: float = get_balance_margin()
	return {&"balanced": margin >= 0.0, &"margin": margin, &"used": used, &"released": released, &"max_effort": get_max_effort()}


## The highest joint effort of the held pose (share of strength; gravity only).
func get_max_effort() -> float:
	var loads: Dictionary = get_joint_loads()
	var most: float = 0.0
	for joint: StringName in loads:
		most = maxf(most, float(loads[joint][&"effort"]))
	return most


## How far the held pose's joints are over [member SFPosingSettings.assist_effort_limit], summed.
func get_over_effort() -> float:
	var loads: Dictionary = get_joint_loads()
	var over: float = 0.0
	for joint: StringName in loads:
		over += maxf(float(loads[joint][&"effort"]) - settings.assist_effort_limit, 0.0)
	return over


## Greedy small turns of the weapon arms (shoulder, elbow, wrist) that bring the effort over the
## limit down most for their size, keeping the balance margin where it was (or at [param target]).
func _relieve_effort(target: float) -> void:
	var bones: Array = []
	for hand: StringName in weapon_mass:
		bones.append_array(SFPoseRig.LIMBS[hand])
		bones.append(hand)
	if bones.is_empty():
		return
	var floor_margin: float = minf(get_balance_margin(), target) - settings.balance_tolerance
	var step: float = deg_to_rad(settings.assist_step)
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.UP, Vector3.DOWN]
	for _i in settings.assist_iterations:
		var base: float = get_over_effort()
		if base <= 0.0:
			return
		var best_score: float = -base + 1e-5
		var best_bone: StringName = &""
		var best_axis := Vector3.ZERO
		for bone: StringName in bones:
			if rig.skeleton.find_bone(String(bone)) < 0:
				continue
			for axis in axes:
				var snap: Array = rig._snapshot()
				rig.rotate_bone_global(bone, axis, step)
				var score: float = -get_over_effort() - settings.assist_change_cost * step
				if get_balance_margin() < floor_margin:
					score = -INF
				rig._restore(snap)
				if score > best_score:
					best_score = score
					best_bone = bone
					best_axis = axis
		if best_bone.is_empty():
			return
		rig.rotate_bone_global(best_bone, best_axis, step)


## Greedy search over small turns of [param bones] (about the ground's two axes) that raise the
## balance margin most for their size, until [param target] or no turn helps.
func _assist_bones(bones: Array, target: float) -> void:
	var step: float = deg_to_rad(settings.assist_step)
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
	for _i in settings.assist_iterations:
		var base: float = _assist_score(target)
		if get_balance_margin() >= target - settings.balance_tolerance:
			return
		var best_score: float = base + 1e-5
		var best_bone: StringName = &""
		var best_axis := Vector3.ZERO
		for bone: StringName in bones:
			if rig.skeleton.find_bone(String(bone)) < 0:
				continue
			for axis in axes:
				var snap: Array = rig._snapshot()
				var foot: StringName = _foot_of(bone)
				var was_pinned: bool = not foot.is_empty() and rig.is_pinned(foot)
				if was_pinned:
					rig.unpin(foot)
				var at: Vector3 = rig.get_bone_transform(foot).origin if was_pinned else Vector3.ZERO
				rig.rotate_bone_global(bone, axis, step)
				var score: float = _assist_score(target) - settings.assist_change_cost * step
				# A foot on the ground never slides: it either stays or is lifted off.
				if was_pinned and get_grounded_feet().has(foot) and rig.get_bone_transform(foot).origin.distance_to(at) > settings.balance_tolerance:
					score = -INF
				rig._restore(snap)
				if was_pinned:
					rig.pin(foot)
				if score > best_score:
					best_score = score
					best_bone = bone
					best_axis = axis
		if best_bone.is_empty():
			return
		var f: StringName = _foot_of(best_bone)
		if not f.is_empty() and rig.is_pinned(f):
			rig.unpin(f)
		rig.rotate_bone_global(best_bone, best_axis, step)


## Lifts the free leg off the ground (hip and knee bent forward or back) when that alone gives a
## better balance: its weight swings to the other side, the way a fighter lifts the front leg while
## the sword goes far back. Small turns can't do it, because a foot that is still down may not slide.
func _lift_free_leg(target: float) -> void:
	var bones: Array = _free_leg_bones()
	if bones.is_empty():
		return
	var foot: StringName = _foot_of(bones[0])
	if not get_grounded_feet().has(foot) or get_grounded_feet().size() < 2:
		return
	var best: float = _assist_score(target) + 1e-5
	var best_lift := Vector2.ZERO
	for angle: float in settings.assist_lift_angles:
		for sign: float in [1.0, -1.0]:
			var snap: Array = rig._snapshot()
			rig.unpin(foot)
			rig.rotate_bone_global(bones[0], Vector3.BACK, deg_to_rad(angle) * sign)
			rig.rotate_bone_global(bones[1], Vector3.BACK, -deg_to_rad(angle) * sign * settings.assist_knee_share)
			var lifted: bool = not get_grounded_feet().has(foot)
			# Standing on one leg: the hips go over the standing foot too.
			var shift: Dictionary = balance_shift(target) if lifted else {}
			if not shift.is_empty():
				rig.move_figure(shift[&"shift"])
			var score: float = _assist_score(target) - settings.assist_change_cost * deg_to_rad(angle) * (1.0 + settings.assist_knee_share)
			rig._restore(snap)
			rig.pin(foot)
			if lifted and score > best:
				best = score
				best_lift = Vector2(angle, sign)
	if best_lift == Vector2.ZERO:
		return
	rig.unpin(foot)
	rig.rotate_bone_global(bones[0], Vector3.BACK, deg_to_rad(best_lift.x) * best_lift.y)
	rig.rotate_bone_global(bones[1], Vector3.BACK, -deg_to_rad(best_lift.x) * best_lift.y * settings.assist_knee_share)
	var over: Dictionary = balance_shift(target)
	if not over.is_empty():
		rig.move_figure(over[&"shift"])


## Margin capped at [param target] (more balance than asked gives nothing); no support = very bad.
func _assist_score(target: float) -> float:
	var m: float = get_balance_margin()
	return minf(m, target) if m > -INF else -1000.0


## The leg whose foot carries the least weight (it may leave the ground), else a foot in the air.
func _free_leg_bones() -> Array:
	var grounded: Array[StringName] = get_grounded_feet()
	var foot: StringName = &""
	for f: StringName in [&"LeftFoot", &"RightFoot"]:
		if not grounded.has(f):
			foot = f
	if foot.is_empty() and grounded.size() == 2:
		var loads: Dictionary[StringName, float] = get_foot_loads()
		foot = &"LeftFoot" if loads.get(&"LeftFoot", 0.0) <= loads.get(&"RightFoot", 0.0) else &"RightFoot"
	if foot.is_empty():
		return []
	return SFPoseRig.LIMBS[foot]


## The arm without a weapon (none when both hands hold one).
func _free_arm_bones() -> Array:
	var out: Array = []
	for hand: StringName in [&"LeftHand", &"RightHand"]:
		if not weapon_mass.has(hand):
			out.append_array(SFPoseRig.LIMBS[hand])
	return out


static func _foot_of(bone: StringName) -> StringName:
	for end: StringName in [&"LeftFoot", &"RightFoot"]:
		if SFPoseRig.LIMBS[end].has(bone):
			return end
	return &""


# --- Jump estimate -------------------------------------------------------------------------------

## How high the character could jump straight up from this crouch (m), if the legs pushed with all
## their strength until straight: the push length is how much the hips can still rise, the push
## force is limited by the weaker of knees and hips. A rough, optimistic estimate.
func get_jump_estimate() -> Dictionary:
	var feet: Array[StringName] = get_grounded_feet()
	if feet.is_empty():
		return {&"height": 0.0, &"push": 0.0, &"force": 0.0}
	var m: float = get_total_mass()
	var g: float = tuning.get_gravity()
	var push: float = INF
	var force: float = 0.0
	for side in ["Left", "Right"]:
		if not feet.has(StringName(side + "Foot")):
			continue
		var hip: Vector3 = rig.get_bone_transform(StringName(side + "UpperLeg")).origin
		var knee: Vector3 = rig.get_bone_transform(StringName(side + "LowerLeg")).origin
		var ankle: Vector3 = rig.get_bone_transform(StringName(side + "Foot")).origin
		var leg: float = hip.distance_to(knee) + knee.distance_to(ankle)
		push = minf(push, maxf(leg * settings.max_reach - hip.distance_to(ankle), 0.0))
		# Vertical force a joint can make is its strength over the horizontal lever to the foot.
		var knee_lever: float = maxf(absf(Vector2(knee.x - ankle.x, knee.z - ankle.z).length()), settings.min_lever)
		var hip_lever: float = maxf(absf(Vector2(hip.x - ankle.x, hip.z - ankle.z).length()), settings.min_lever)
		force += minf(tuning.get_strength(&"knee") / knee_lever, tuning.get_strength(&"hip") / hip_lever)
	if push == INF:
		push = 0.0
	var height: float = maxf(push * (force - m * g) / (m * g), 0.0)
	return {&"height": height, &"push": push, &"force": force}


## Volume-weighted centroid of a closed mesh (falls back to the vertex average).
static func _volume_centroid(mesh: Mesh) -> Vector3:
	var arrays: Array = mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var vol: float = 0.0
	var c := Vector3.ZERO
	for i in range(0, idx.size(), 3):
		var a: Vector3 = v[idx[i]]
		var b: Vector3 = v[idx[i + 1]]
		var d: Vector3 = v[idx[i + 2]]
		if not (a.is_finite() and b.is_finite() and d.is_finite()):
			continue  # broken vertices (blue's weapon mesh has some) must not poison the centre of mass
		var tv: float = a.dot(b.cross(d)) / 6.0
		vol += tv
		c += (a + b + d) * (tv / 4.0)
	if absf(vol) > 1e-9:
		return c / vol
	var avg := Vector3.ZERO
	var count: int = 0
	for p in v:
		if p.is_finite():
			avg += p
			count += 1
	return avg / maxf(count, 1)
