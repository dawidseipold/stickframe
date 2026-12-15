class_name SFStabiliser
extends RefCounted
## Automatic stabilisation (docs/PHYSICS.md §4, issue #54). Runs the keyed upper body through
## MuJoCo with the balance controller (SFMujocoBalance, port of the PR #60 prototype): legs hold
## the planted feet, ankles and hips push the centre of mass back over the support, and a step is
## taken when the capture point leaves it. Steps come out as proposals for the animator.
## Upper-body keys are degrees per joint (SFMujocoModelBuilder names), one dictionary per tick.

## Result of one run.
class Run:
	## Joint angles in degrees per tick (all joints, legs included): the stabilised pose.
	var poses: Array[Dictionary] = []
	## Pelvis transform per tick, Godot frame.
	var roots: Array[Transform3D] = []
	## Centre of mass and capture point per tick, Godot frame (capture point on the floor).
	var com: PackedVector3Array = PackedVector3Array()
	var capture_point: PackedVector3Array = PackedVector3Array()
	## Highest muscle effort per group per tick.
	var efforts: Array[Dictionary] = []
	## Step proposals: { time, tick, side, from, to }.
	var steps: Array[Dictionary] = []
	## Head height at the last tick; under [constant FALLEN_HEAD_HEIGHT] counts as fallen.
	var final_head_height: float = 0.0
	var state_hash: String = ""

	func fell() -> bool:
		return final_head_height < FALLEN_HEAD_HEIGHT

const FALLEN_HEAD_HEIGHT := 1.2

var tuning: SFPhysicsTuning
var builder: SFMujocoModelBuilder
var world: SFMujocoWorld
var balance: SFMujocoBalance
var _joints: PackedStringArray
var _qpos_adr: PackedInt32Array


func _init(p_tuning: SFPhysicsTuning, p_body: SFBodyParams = null, p_weapon: SFWeapon = null) -> void:
	tuning = p_tuning
	builder = SFMujocoModelBuilder.new(p_tuning, p_body, p_weapon)
	world = SFMujocoWorld.new()
	world.frame_rate = p_tuning.ticks_per_second
	world.substeps = p_tuning.substeps
	if world.load_xml(builder.build_xml()) != OK:
		push_error("SFStabiliser: %s" % world.get_last_error())
		return
	var params := p_tuning.to_balance_params()
	params["thigh"] = builder.mass.get_length(&"thigh")
	params["shin"] = builder.mass.get_length(&"shin")
	params["hip_width"] = builder.mass.get_length(&"hip_width")
	balance = SFMujocoBalance.new()
	balance.setup(world, params)
	_joints = builder.get_joint_names()
	_qpos_adr = world.get_actuator_qpos_addresses()


## Runs [param upper_per_tick] (one dictionary of degrees per tick) from a stance: front foot
## [param front] m ahead, feet [param width] m apart, pelvis [param drop] m lower.
## [param pushes]: { body, force (Vector3, N, Godot frame), start (s), duration (s) }.
func run(upper_per_tick: Array[Dictionary], front := 0.12, width := 0.22, drop := 0.05, pushes: Array[Dictionary] = []) -> Run:
	var out := Run.new()
	if balance == null:
		return out
	var first: Dictionary = upper_per_tick[0] if not upper_per_tick.is_empty() else {}
	balance.set_stance(front, width, drop, first)
	for p in pushes:
		balance.push(p.body, p.force, p.start, p.duration)
	var head := world.find_body("head")
	var limits := world.get_actuator_force_limits()
	for tick in upper_per_tick.size():
		balance.set_upper(upper_per_tick[tick])
		balance.step_frame()
		var q := world.get_qpos()
		var pose := {}
		for i in _joints.size():
			pose[_joints[i]] = q[_qpos_adr[i]] * (180.0 / PI)
		out.poses.append(pose)
		out.roots.append(world.get_body_transform(1))
		out.com.append(world.get_center_of_mass())
		out.capture_point.append(balance.get_capture_point())
		var efforts: Dictionary[StringName, float] = {}
		var e := world.get_actuator_efforts()
		for i in _joints.size():
			var g := SFMujocoModelBuilder.group_of(_joints[i])
			efforts[g] = maxf(efforts.get(g, 0.0), absf(e[i]))
		out.efforts.append(efforts)
	for s in balance.get_steps():
		var step: Dictionary = s
		step["tick"] = int(step.time * tuning.ticks_per_second)
		out.steps.append(step)
	var sites := world.get_site_names()
	out.final_head_height = world.get_site_positions()[sites.find("head")].y if head >= 0 else 0.0
	out.state_hash = world.get_state_hash()
	return out
