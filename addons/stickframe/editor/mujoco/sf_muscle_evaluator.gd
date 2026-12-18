class_name SFMuscleEvaluator
extends RefCounted
## Muscle load and effort for keyed poses and motions (docs/PHYSICS.md §2-3, issue #53).
## Load = torque a joint's muscles need: gravity on everything the joint carries plus inertia ×
## angular acceleration. Effort = load / the joint's strength. Poses are joint angles in degrees,
## keyed by the MuJoCo joint names of SFMujocoModelBuilder.

## One problem found in a motion.
class Finding:
	var frame: int
	var joint: String
	## Effort of the full load (gravity + motion).
	var effort: float
	## Effort of the same pose held still: over the limit = the pose itself is impossible.
	var static_effort: float
	## true when only the speed makes it impossible: the swing time check.
	var too_fast: bool

var tuning: SFPhysicsTuning
var world: SFMujocoWorld
var builder: SFMujocoModelBuilder
var _joints: PackedStringArray
var _qpos_adr: PackedInt32Array
var _dof_adr: PackedInt32Array
## Per joint: torque limit on the negative side (x) and the positive side (y), N·m.
var _limits: PackedVector2Array
var _feet: PackedInt32Array


func _init(p_tuning: SFPhysicsTuning, p_body: SFBodyParams = null, p_weapon: SFWeapon = null) -> void:
	tuning = p_tuning
	builder = SFMujocoModelBuilder.new(p_tuning, p_body, p_weapon)
	world = SFMujocoWorld.new()
	world.frame_rate = p_tuning.ticks_per_second
	world.substeps = p_tuning.substeps
	if world.load_xml(builder.build_xml()) != OK:
		push_error("SFMuscleEvaluator: %s" % world.get_last_error())
		return
	_joints = builder.get_joint_names()
	_qpos_adr = world.get_actuator_qpos_addresses()
	_dof_adr = world.get_actuator_dof_addresses()
	_limits = PackedVector2Array()
	for n in _joints:
		_limits.append(p_tuning.get_joint_strength_range(n, SFMujocoModelBuilder.group_of(n)))
	_feet = PackedInt32Array([world.find_body("foot_l"), world.find_body("foot_r")])


func get_joint_names() -> PackedStringArray:
	return _joints


## qpos for a pose: joint angles in degrees (missing joints stay 0), root at the model's start.
func pose_to_qpos(pose_deg: Dictionary, root_position := Vector3.INF) -> PackedFloat64Array:
	world.reset()
	var q := world.get_qpos()
	for i in _joints.size():
		q[_qpos_adr[i]] = float(pose_deg.get(_joints[i], 0.0)) * (PI / 180.0)
	if root_position != Vector3.INF:
		q[0] = root_position.x
		q[1] = root_position.y
		q[2] = root_position.z
	return q


## Which feet carry the body, as body ids: [code]stance[/code] is "both", "left", "right" or "none".
func stance_bodies(stance: String) -> PackedInt32Array:
	match stance:
		"both": return _feet
		"left": return PackedInt32Array([_feet[0]])
		"right": return PackedInt32Array([_feet[1]])
	return PackedInt32Array()


## Load per joint (N·m) for one state, in joint order.
func loads(qpos: PackedFloat64Array, qvel: PackedFloat64Array, qacc: PackedFloat64Array, stance: String = "both") -> PackedFloat64Array:
	var tau := world.compute_loads(qpos, qvel, qacc, stance_bodies(stance))
	var out := PackedFloat64Array()
	out.resize(_joints.size())
	for i in _joints.size():
		out[i] = tau[_dof_adr[i]]
	return out


## Effort per joint (|load| / strength on the side the load pushes), in joint order.
func efforts(joint_loads: PackedFloat64Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(joint_loads.size())
	for i in joint_loads.size():
		var l := joint_loads[i]
		out[i] = l / _limits[i].y if l >= 0.0 else -l / _limits[i].x
	return out


## Effort of a pose held still.
func static_efforts(qpos: PackedFloat64Array, stance: String = "both") -> PackedFloat64Array:
	var zero := PackedFloat64Array()
	zero.resize(world.get_qvel().size())
	return efforts(loads(qpos, zero, zero, stance))


## Highest effort per muscle group, for the effort map.
func group_efforts(joint_efforts: PackedFloat64Array) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for i in _joints.size():
		var g := SFMujocoModelBuilder.group_of(_joints[i])
		out[g] = maxf(out.get(g, 0.0), joint_efforts[i])
	return out


## Checks a motion sampled every tick: every frame where a joint goes over the effort limit.
## Velocity and acceleration come from central differences. [param stances] gives the stance per
## frame (default "both"). With [param anime_cheat], frames that are only too fast are allowed.
func check_motion(frames_qpos: Array[PackedFloat64Array], stances: PackedStringArray = PackedStringArray(), anime_cheat: bool = false) -> Array[Finding]:
	var out: Array[Finding] = []
	var dt := 1.0 / float(tuning.ticks_per_second)
	var n := frames_qpos.size()
	for f in n:
		var prev := frames_qpos[maxi(f - 1, 0)]
		var next := frames_qpos[mini(f + 1, n - 1)]
		var v_in := world.differentiate_qpos(prev, frames_qpos[f], dt) if f > 0 else _zeros()
		var v_out := world.differentiate_qpos(frames_qpos[f], next, dt) if f < n - 1 else _zeros()
		var qvel := PackedFloat64Array()
		var qacc := PackedFloat64Array()
		qvel.resize(v_in.size())
		qacc.resize(v_in.size())
		for i in v_in.size():
			qvel[i] = (v_in[i] + v_out[i]) * 0.5
			qacc[i] = (v_out[i] - v_in[i]) / dt
		var stance := stances[f] if f < stances.size() else "both"
		var full := efforts(loads(frames_qpos[f], qvel, qacc, stance))
		var still := static_efforts(frames_qpos[f], stance)
		for i in _joints.size():
			if full[i] <= tuning.effort_limit:
				continue
			var finding := Finding.new()
			finding.frame = f
			finding.joint = _joints[i]
			finding.effort = full[i]
			finding.static_effort = still[i]
			finding.too_fast = still[i] <= tuning.effort_limit
			if finding.too_fast and anime_cheat:
				continue
			out.append(finding)
	return out


func _zeros() -> PackedFloat64Array:
	var z := PackedFloat64Array()
	z.resize(world.get_qvel().size())
	return z
