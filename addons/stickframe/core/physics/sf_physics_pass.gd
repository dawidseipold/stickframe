@tool
class_name SFPhysicsPass
extends RefCounted
## Runs a clip's physics layer (#21, docs/PHYSICS.md §6) and puts it on sampled poses.
##
## [method run] steps the clip at game ticks (60/s, fixed step, so it is deterministic) from its
## first frame: spine and arm bones follow the keyed rotations through damped springs (heavy parts
## trail and settle after a stop), and the pelvis moves the centre of mass back over the feet with
## the feet kept where they are. It stores, per tick, how far physics is from the keys.
## [method apply] then mixes that difference in by the blend curve and the part weights, so 0 %
## returns the keyed pose untouched.

const TICK_RATE: int = 60
const SPINE: Array[StringName] = [&"Spine", &"Chest", &"UpperChest", &"Neck", &"Head"]
const ARMS: Array[StringName] = [&"LeftShoulder", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand",
		&"RightShoulder", &"RightUpperArm", &"RightLowerArm", &"RightHand"]
## Parent of each simulated bone (humanoid skeleton), to turn a local turn into a world one.
const PARENTS: Dictionary[StringName, StringName] = {
	&"Spine": &"Hips", &"Chest": &"Spine", &"UpperChest": &"Chest", &"Neck": &"UpperChest", &"Head": &"Neck",
	&"LeftShoulder": &"UpperChest", &"LeftUpperArm": &"LeftShoulder", &"LeftLowerArm": &"LeftUpperArm", &"LeftHand": &"LeftLowerArm",
	&"RightShoulder": &"UpperChest", &"RightUpperArm": &"RightShoulder", &"RightLowerArm": &"RightUpperArm", &"RightHand": &"RightLowerArm",
}
## Trunk bones that take the swing's reaction (#53), shared evenly.
const TRUNK: Array[StringName] = [&"Spine", &"Chest", &"UpperChest"]

var layer: SFPhysicsLayer
## Hands that hold a weapon → its moment of inertia about the wrist (kg·m²). Their forearm and hand
## follow the weapon spring (#53); set before [method run].
var weapons: Dictionary[StringName, float] = {}
## Strongest torque each weapon arm bone can put on its weapon (N·m; "LowerArm" = elbow, "Hand" =
## wrist), when [member SFPhysicsLayer.weapon_strength_limit] is on. Missing = unlimited.
var weapon_strength: Dictionary[StringName, float] = {}
## Lowest point of each held weapon for a pose: (SFPose) -> {hand: height above the floor (m)}.
## With it the floor stops the weapon's follow-through (#53).
var weapon_low: Callable = Callable()
## How many halvings the floor stop uses to find where the blade touches.
const FLOOR_STEPS: int = 8
var authoring_rate: int = SFAnimation.DEFAULT_AUTHORING_RATE
## Per tick: {&"rot": {bone: Quaternion (keys → physics, local)}, &"root": Vector3, &"pins": {foot: Vector3}}.
var _ticks: Array[Dictionary] = []


func _init(p_layer: SFPhysicsLayer = null) -> void:
	layer = p_layer


## Ticks computed by the last [method run].
func get_tick_count() -> int:
	return _ticks.size()


## Simulates [param anim]. [param sample] gives the keyed pose at a fractional frame:
## (float) -> SFPose. [param balance_of] (optional) measures a pose: (SFPose) -> {&"shift":
## Vector3 the hips must move to bring the centre of mass over the feet, &"pins": {foot: position
## of each grounded foot}}; empty when no foot is on the ground.
func run(anim: SFAnimation, sample: Callable, balance_of: Callable = Callable()) -> void:
	_ticks.clear()
	if anim == null or layer == null or anim.keys.is_empty():
		return
	authoring_rate = anim.authoring_rate
	var length: int = SFClipTiming.get_length_frames(anim)
	var n: int = maxi(1, ceili(float(length) * TICK_RATE / authoring_rate) + 1)
	var dt: float = 1.0 / TICK_RATE
	var bones: Array[StringName] = []
	bones.append_array(SPINE)
	bones.append_array(ARMS)
	var weapon_bones: Dictionary = _weapon_bones()
	var q: Dictionary = {}
	var w: Dictionary = {}
	# The swing's reaction on the trunk from the last tick (world space, rad/s²).
	var pull := Vector3.ZERO
	var offset := Vector3.ZERO
	var offset_v := Vector3.ZERO
	for t in n:
		var frame: float = float(t) * authoring_rate / TICK_RATE
		var keyed: SFPose = sample.call(frame)
		if keyed == null:
			_ticks.append({})
			continue
		var rot: Dictionary = {}
		var reaction := Vector3.ZERO
		for bone in bones:
			var target: Quaternion = keyed.bone_rotations.get(bone, Quaternion.IDENTITY)
			if not q.has(bone):
				q[bone] = target
				w[bone] = Vector3.ZERO
			var spine: bool = SPINE.has(bone)
			var f: float = (layer.spine_frequency if spine else layer.arm_frequency) * TAU
			var zeta: float = layer.spine_damping if spine else layer.arm_damping
			if weapon_bones.has(bone):
				f = layer.weapon_frequency_for(weapon_bones[bone]) * TAU
				zeta = layer.weapon_damping
			var cur: Quaternion = q[bone]
			var err: Quaternion = (target * cur.inverse()).normalized()
			if err.w < 0.0:
				err = -err
			var e: Vector3 = err.get_axis() * err.get_angle() if err.get_angle() > 1e-7 else Vector3.ZERO
			var vel: Vector3 = w[bone]
			var acc: Vector3 = e * f * f - vel * 2.0 * zeta * f
			if weapon_bones.has(bone) and layer.weapon_strength_limit:
				# The muscles can't turn the weapon faster than their strength allows: a heavy
				# blade runs on past the key and settles slower (#53).
				var part: StringName = &"Hand" if String(bone).ends_with("Hand") else &"LowerArm"
				if weapon_strength.has(part) and weapon_bones[bone] > 0.0:
					var most: float = weapon_strength[part] / weapon_bones[bone]
					if acc.length() > most:
						acc = acc.normalized() * most
			if TRUNK.has(bone) and pull != Vector3.ZERO:
				# The weapon's swing pushes back on the trunk (in this bone's parent space).
				acc += _world_of(PARENTS[bone], q, keyed).inverse() * pull / TRUNK.size()
			vel += acc * dt
			w[bone] = vel
			if weapon_bones.has(bone):
				# Newton's third law: what accelerates the weapon pushes the body the other way.
				reaction -= _world_of(PARENTS[bone], q, keyed) * (acc * weapon_bones[bone])
			var step: Vector3 = vel * dt
			if step.length() > 1e-9:
				cur = (Quaternion(step.normalized(), step.length()) * cur).normalized()
			q[bone] = cur
			rot[bone] = (target.inverse() * cur).normalized()
		if layer.weapon_hits_floor and weapon_low.is_valid() and not weapon_bones.is_empty():
			_stop_on_floor(keyed, rot, q, w, weapon_bones)
		# Forearm and hand turns add up to the weapon's own turn, so their reactions add up too.
		pull = reaction * layer.weapon_pull / maxf(layer.trunk_inertia, 1e-3)
		var pins: Dictionary = {}
		var assists: Array = []
		for a in layer.assists:
			if a != null and a.weight_at(frame) > 0.0:
				assists.append([a, a.weight_at(frame)])
		if balance_of.is_valid():
			var lagged: SFPose = keyed.duplicate(true) as SFPose
			for bone: StringName in rot:
				lagged.bone_rotations[bone] = keyed.bone_rotations.get(bone, Quaternion.IDENTITY) * rot[bone]
			# The pelvis balances what the assists leave over.
			_put_assists(lagged, assists)
			var measured: Dictionary = balance_of.call(lagged)
			var goal := Vector3.ZERO
			if not measured.is_empty():
				goal = measured.get(&"shift", Vector3.ZERO)
				pins = measured.get(&"pins", {})
			var pf: float = layer.pelvis_frequency * TAU
			offset_v += ((goal - offset) * pf * pf - offset_v * 2.0 * layer.pelvis_damping * pf) * dt
			offset += offset_v * dt
			offset.y = 0.0
			if measured.is_empty():
				# In the air the pelvis can't push against anything: let the offset fade.
				offset = offset.lerp(Vector3.ZERO, 0.1)
		_ticks.append({&"rot": rot, &"root": offset, &"pins": pins, &"assists": assists})


## [param pose] (the keyed pose at [param frame]) with the physics mixed in. The same object when
## the blend there is 0 % or nothing was run.
func apply(pose: SFPose, frame: float) -> SFPose:
	if pose == null or layer == null or _ticks.is_empty():
		return pose
	var blend: float = layer.blend_at(frame)
	var t: int = clampi(roundi(frame * TICK_RATE / authoring_rate), 0, _ticks.size() - 1)
	var data: Dictionary = _ticks[t]
	if data.is_empty() or (blend <= 0.0 and (data[&"assists"] as Array).is_empty()):
		return pose
	var out: SFPose = pose.duplicate(true) as SFPose
	_put_assists(out, data[&"assists"])
	if blend <= 0.0:
		return out
	var spine_w: float = blend * layer.weight_of(SFPhysicsLayer.PART_SPINE)
	var arm_w: float = blend * layer.weight_of(SFPhysicsLayer.PART_ARMS)
	var weapon_w: float = blend * layer.weight_of(SFPhysicsLayer.PART_WEAPON)
	var weapon_bones: Dictionary = _weapon_bones()
	var rot: Dictionary = data[&"rot"]
	for bone: StringName in rot:
		var k: float = spine_w if SPINE.has(bone) else (weapon_w if weapon_bones.has(bone) else arm_w)
		if k <= 0.0:
			continue
		var now: Quaternion = out.bone_rotations.get(bone, Quaternion.IDENTITY)
		out.bone_rotations[bone] = now * Quaternion.IDENTITY.slerp(rot[bone], k)
	var pelvis_w: float = blend * layer.weight_of(SFPhysicsLayer.PART_PELVIS)
	var shift: Vector3 = data[&"root"] * pelvis_w
	if pelvis_w > 0.0 and shift.length() > 1e-6:
		out.root.origin += shift
		# Feet on the ground stay where they are: pin them so the legs bend to follow the pelvis.
		var pins: Dictionary = data[&"pins"]
		for foot: StringName in pins:
			if not out.pins.has(foot):
				out.pins[foot] = pins[foot]
	return out


## When the follow-through pushes a weapon into the floor (and the keys don't), takes back as much of
## the weapon arm's lag as it needs to rest on the floor, and bounces its turn back.
func _stop_on_floor(keyed: SFPose, rot: Dictionary, q: Dictionary, w: Dictionary, weapon_bones: Dictionary) -> void:
	var low: Dictionary = weapon_low.call(_lagged(keyed, rot, {}, 1.0))
	var hit: Array[StringName] = []
	for hand: StringName in low:
		if float(low[hand]) < 0.0:
			hit.append(hand)
	if hit.is_empty():
		return
	var at_keys: Dictionary = weapon_low.call(keyed)
	var bones: Array[StringName] = []
	for bone: StringName in weapon_bones:
		var side: String = "Left" if String(bone).begins_with("Left") else "Right"
		for hand in hit:
			if String(hand).begins_with(side) and float(at_keys.get(hand, 0.0)) >= 0.0 and not bones.has(bone):
				bones.append(bone)
	if bones.is_empty():
		return
	# Largest share of the lag that keeps every hit weapon above the floor.
	var lo: float = 0.0
	var hi: float = 1.0
	for _i in FLOOR_STEPS:
		var mid: float = (lo + hi) * 0.5
		var check: Dictionary = weapon_low.call(_lagged(keyed, rot, _only(bones), mid))
		var above: bool = true
		for hand in hit:
			above = above and float(check.get(hand, 0.0)) >= 0.0
		if above:
			lo = mid
		else:
			hi = mid
	for bone in bones:
		var target: Quaternion = keyed.bone_rotations.get(bone, Quaternion.IDENTITY)
		rot[bone] = Quaternion.IDENTITY.slerp(rot[bone], lo)
		q[bone] = (target * rot[bone]).normalized()
		w[bone] = -(w[bone] as Vector3) * layer.blade_bounce


static func _only(bones: Array[StringName]) -> Dictionary:
	var out: Dictionary = {}
	for b in bones:
		out[b] = true
	return out


## [param keyed] with the lag [param rot] on it; bones in [param scaled] get only [param share] of it.
static func _lagged(keyed: SFPose, rot: Dictionary, scaled: Dictionary, share: float) -> SFPose:
	var out: SFPose = keyed.duplicate(true) as SFPose
	for bone: StringName in rot:
		var r: Quaternion = rot[bone]
		if scaled.has(bone):
			r = Quaternion.IDENTITY.slerp(r, share)
		out.bone_rotations[bone] = keyed.bone_rotations.get(bone, Quaternion.IDENTITY) * r
	return out


## World rotation of [param bone]: the simulated rotations where there are some, the keys elsewhere.
func _world_of(bone: StringName, q: Dictionary, keyed: SFPose) -> Quaternion:
	var out: Quaternion = Quaternion.IDENTITY
	var b: StringName = bone
	while b != &"":
		var local: Quaternion = q[b] if q.has(b) else keyed.bone_rotations.get(b, Quaternion.IDENTITY)
		out = local * out
		b = PARENTS.get(b, &"")
	return (keyed.root.basis.get_rotation_quaternion() * out).normalized()


## Forearm and hand bones of the arms that hold a weapon → the weapon's inertia.
func _weapon_bones() -> Dictionary:
	var out: Dictionary = {}
	for hand: StringName in weapons:
		var side: String = "Left" if String(hand).begins_with("Left") else "Right"
		out[StringName(side + "LowerArm")] = weapons[hand]
		out[StringName(side + "Hand")] = weapons[hand]
	return out


## Puts balance assists ([assist, weight] pairs) on [param pose]: their turns, hips move and lifted
## feet (no pin while the correction holds most).
static func _put_assists(pose: SFPose, assists: Array) -> void:
	for pair: Array in assists:
		var a: SFBalanceAssist = pair[0]
		var w: float = pair[1]
		for bone: StringName in a.rotations:
			pose.bone_rotations[bone] = pose.bone_rotations.get(bone, Quaternion.IDENTITY) * Quaternion.IDENTITY.slerp(a.rotations[bone], w)
		pose.root.origin += a.root_offset * w
		for foot: StringName in a.holds:
			if not pose.pins.has(foot):
				pose.pins[foot] = a.holds[foot]
		if w >= 0.5:
			for foot: StringName in a.released:
				pose.pins.erase(foot)
