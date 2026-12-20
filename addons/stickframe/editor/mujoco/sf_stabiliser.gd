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
	## Step proposals: { time, tick, side, from, to, planned }. planned = true: the anticipation
	## step, to be keyed before the move (the run already starts from where it lands).
	var steps: Array[Dictionary] = []
	## The anticipation plan used for this run (empty when no step was needed).
	var plan: Dictionary = {}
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


## [param p_tuning] null leaves the stabiliser empty, for a subclass that builds another body
## ([SFBodyStabiliser], the character's real body).
func _init(p_tuning: SFPhysicsTuning = null, p_body: SFBodyParams = null, p_weapon: SFWeapon = null) -> void:
	if p_tuning == null:
		return
	tuning = p_tuning
	builder = SFMujocoModelBuilder.new(p_tuning, p_body, p_weapon)
	var params := p_tuning.to_balance_params()
	params["thigh"] = builder.mass.get_length(&"thigh")
	params["shin"] = builder.mass.get_length(&"shin")
	params["hip_width"] = builder.mass.get_length(&"hip_width")
	_load(builder.build_xml(), params)


## Loads [param xml] into a new world and binds the balance controller to it with [param params].
func _load(xml: String, params: Dictionary) -> bool:
	world = SFMujocoWorld.new()
	world.frame_rate = tuning.ticks_per_second
	world.substeps = tuning.substeps
	if world.load_xml(xml) != OK:
		push_error("SFStabiliser: %s" % world.get_last_error())
		world = null
		return false
	balance = SFMujocoBalance.new()
	if balance.setup(world, params) != OK:
		balance = null
		return false
	_joints = PackedStringArray()
	for n in world.get_actuator_names():
		_joints.append(n)
	_qpos_adr = world.get_actuator_qpos_addresses()
	return true


## Runs [param upper_per_tick] (one dictionary of degrees per tick) from a stance: front foot
## [param front] m ahead, feet [param width] m apart, pelvis [param drop] m lower.
## [param pushes]: { body, force (Vector3, N, Godot frame), start (s), duration (s) }.
## With [param anticipate] (default: the tuning's setting) the run starts from a better stance when
## the keys load the front too much, and proposes that step (see [method plan_anticipation]).
func run(upper_per_tick: Array[Dictionary], front := 0.12, width := 0.22, drop := 0.05, pushes: Array[Dictionary] = [], anticipate: Variant = null) -> Run:
	var out := Run.new()
	if balance == null:
		return out
	var use_plan: bool = tuning.anticipation_enabled if anticipate == null else bool(anticipate)
	if use_plan:
		out.plan = plan_anticipation(upper_per_tick, front, width)
		if not out.plan.is_empty():
			upper_per_tick = _with_twist(upper_per_tick, out.plan)
			if out.plan.side != "":
				front = out.plan.front
				out.steps.append({"time": 0.0, "tick": 0, "side": out.plan.side, "from": out.plan.from, "to": out.plan.to, "planned": true})
	var first: Dictionary = upper_per_tick[0] if not upper_per_tick.is_empty() else {}
	balance.set_stance(front, width, drop, first)
	for p in pushes:
		balance.push(p.body, p.force, p.start, p.duration)
	var head := world.find_body("head")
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
		step["planned"] = false
		out.steps.append(step)
	var sites := world.get_site_names()
	out.final_head_height = world.get_site_positions()[sites.find("head")].y if head >= 0 else 0.0
	out.state_hash = world.get_state_hash()
	return out


## Looks ahead through the keys (legs straight, statics only): how far the upper body moves the
## centre of mass forward and what that costs the ankles. When the extra ankle effort passes
## [member SFPhysicsTuning.anticipation_effort], the loaded shoulder turns back and the free arm
## goes back and out as a counterweight; when the foot opposite the loaded arm doesn't already lead
## by [member SFPhysicsTuning.anticipation_stagger], that foot is planned forward too. Returns {}
## when not needed, else { side (foot, "" = no step), loaded (arm), front (stance value for
## [method run]: + = left foot forward), from, to (foot, Godot frame), tick (threshold),
## peak_effort, twist (deg, sp_z) }.
## Stance as in [method run]: left foot at +[param front], right foot at -[param front].
func plan_anticipation(upper_per_tick: Array[Dictionary], front := 0.12, width := 0.22) -> Dictionary:
	if upper_per_tick.is_empty():
		return {}
	var sites := world.get_site_names()
	var hand_l := sites.find("hand_l")
	var hand_r := sites.find("hand_r")
	var zero := world.get_qvel()
	zero.fill(0.0)
	var shift := PackedFloat64Array()
	var hands := PackedVector2Array()
	for pose in upper_per_tick:
		world.reset()
		var q := world.get_qpos()
		for i in _joints.size():
			if pose.has(_joints[i]):
				q[_qpos_adr[i]] = float(pose[_joints[i]]) * (PI / 180.0)
		world.set_state(q, zero)
		var root_x := q[0]
		shift.append(world.get_center_of_mass().x - root_x)
		var sp := world.get_site_positions()
		hands.append(Vector2(sp[hand_l].x - root_x, sp[hand_r].x - root_x))
	world.reset()
	var weight := world.get_total_mass() * tuning.get_gravity()
	var ankles := 2.0 * tuning.get_strength(&"ankle")
	var cross := -1
	var peak := 0
	for t in shift.size():
		if shift[t] > shift[peak]:
			peak = t
		if cross < 0 and weight * (shift[t] - shift[0]) / ankles > tuning.anticipation_effort:
			cross = t
	if cross < 0:
		return {}
	var moved := hands[peak] - hands[0]
	var loaded := "l" if moved.x > moved.y else "r"
	var foot := "r" if loaded == "l" else "l"
	# Lead of the stepping foot over the other one now, and the stance that gives the wanted lead.
	var lead := 2.0 * front if foot == "l" else -2.0 * front
	var twist := tuning.anticipation_twist * (1.0 if loaded == "l" else -1.0)
	var peak_effort := weight * (shift[peak] - shift[0]) / ankles
	if lead >= tuning.anticipation_stagger - 0.01:
		return {"side": "", "loaded": loaded, "front": front, "tick": cross, "peak_effort": peak_effort, "twist": twist}
	var new_front := tuning.anticipation_stagger / 2.0 * (1.0 if foot == "l" else -1.0)
	var lateral := -width / 2.0 if foot == "l" else width / 2.0  # Godot z: left is -z
	# Seen from the other foot, which stays: the stepping foot moves forward by (stagger - lead).
	var old_x := front if foot == "l" else -front
	var new_x := old_x + tuning.anticipation_stagger - lead
	return {
		"side": foot,
		"loaded": loaded,
		"front": new_front,
		"from": Vector3(old_x, 0.0, lateral),
		"to": Vector3(new_x, 0.0, lateral),
		"tick": cross,
		"peak_effort": peak_effort,
		# sp_z turns the chest left (right shoulder forward) when positive: the loaded shoulder goes back.
		"twist": twist,
	}


# The loaded shoulder turns back and the free arm swings back and out as a counterweight while the
# load comes (over the step duration before the threshold); both stay. Added to the keys.
func _with_twist(upper_per_tick: Array[Dictionary], plan: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var end := float(plan.tick) / float(tuning.ticks_per_second)
	var start := maxf(0.0, end - tuning.step_duration)
	for t in upper_per_tick.size():
		var time := float(t) / float(tuning.ticks_per_second)
		var u := 1.0 if end <= start else clampf((time - start) / (end - start), 0.0, 1.0)
		var pose: Dictionary = upper_per_tick[t].duplicate()
		var w := u * u * (3.0 - 2.0 * u)
		pose["sp_z"] = float(pose.get("sp_z", 0.0)) + float(plan.twist) * w
		var free := "l" if plan.loaded == "r" else "r"
		for joint: String in tuning.anticipation_free_arm:
			var key := "%s_%s" % [joint, free]
			pose[key] = float(pose.get(key, 0.0)) + float(tuning.anticipation_free_arm[joint]) * w
		out.append(pose)
	return out
