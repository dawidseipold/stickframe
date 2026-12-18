extends "res://tests/sf_test_suite.gd"
## Automatic stabilisation (issue #54): quiet stance holds without steps and planted feet never
## slide, pushes are caught with a step proposal, runs are deterministic, a load in front sets the
## feet first (anticipation). Prints the thrust case.

const GUARD := {"sh_y_r": 20.0, "el_r": 80.0, "wr_y_r": -15.0, "sh_x_r": 8.0, "sh_y_l": 15.0, "el_l": 40.0, "sh_x_l": 10.0}
const THRUST := {"sh_y_r": 88.0, "el_r": 0.0, "wr_y_r": -35.0, "sh_x_r": 0.0, "sh_z_r": 0.0, "sh_y_l": -20.0, "el_l": 30.0, "sh_x_l": 25.0}
const TICKS := 156 # 2.6 s, as the prototype's push scenes


func _init() -> void:
	if not ClassDB.class_exists(&"SFMujocoBalance"):
		expect(false, "SFMujocoBalance is registered (build native/stickframe_mujoco first)")
		finish()
		return
	_check_quiet_stance()
	_check_pushes()
	_report_thrust()
	_check_anticipation()
	finish()


func _hold(pose: Dictionary, ticks: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in ticks:
		out.append(pose)
	return out


func _check_quiet_stance() -> void:
	var st := SFStabiliser.new(SFPhysicsTuning.new())
	var sites := st.world.get_site_names()
	var ankle := sites.find("ankle_l")
	st.balance.set_stance(0.12, 0.22, 0.05, GUARD)
	var start := st.world.get_site_positions()[ankle]
	var drift := 0.0
	for i in 120:
		st.balance.set_upper(GUARD)
		st.balance.step_frame()
		var p := st.world.get_site_positions()[ankle]
		drift = maxf(drift, Vector2(p.x - start.x, p.z - start.z).length())
	expect(st.balance.get_steps().is_empty(), "quiet guard stance: no steps")
	expect(drift < 0.002, "a planted foot never slides (%.1f mm)" % (drift * 1000.0))

	var a := SFStabiliser.new(SFPhysicsTuning.new()).run(_hold(GUARD, 120))
	var b := SFStabiliser.new(SFPhysicsTuning.new()).run(_hold(GUARD, 120))
	expect(a.state_hash == b.state_hash and not a.fell(), "same keys give the same result (%s)" % a.state_hash)
	expect(a.poses.size() == 120 and a.poses[0].has("knee_l"), "stabilised pose per tick, legs included")


func _check_pushes() -> void:
	var cases := {
		"back 800 N": Vector3(-800, 0, 0), "free side 500 N": Vector3(0, 0, -500),
		"sword side 1100 N": Vector3(0, 0, 1100), "forward 800 N": Vector3(800, 0, 0),
	}
	var caught := 0
	for name in cases:
		var push: Dictionary = {"body": "chest", "force": cases[name], "start": 0.25, "duration": 0.08}
		var r := SFStabiliser.new(SFPhysicsTuning.new()).run(_hold(GUARD, TICKS), 0.12, 0.22, 0.05, [push])
		var sides := []
		for s in r.steps:
			sides.append("%s@%d" % [s.side, s.tick])
		print("     push %s: steps %s, %s" % [name, sides, "fell" if r.fell() else "standing"])
		if not r.fell():
			caught += 1
		if name == "back 800 N":
			expect(not r.fell() and r.steps.size() >= 1, "shoved back: catches himself with a step")
			var s: Dictionary = r.steps[0] if not r.steps.is_empty() else {}
			expect(s.has("from") and s.has("to") and (s.to as Vector3).x < (s.from as Vector3).x, "the step is a proposal with from/to, backwards")
		if name == "free side 500 N":
			expect(not r.fell() and r.steps.size() >= 1 and r.steps[0].side == "l", "shoved to his left: the left foot steps out")
	print("     caught %d of %d pushes" % [caught, cases.size()])


func _report_thrust() -> void:
	for human in [false, true]:
		_thrust(18, human)
		_thrust(7, human)


## Thrust from guard to the straight sword arm. Stickman (x3.3, the design) or a real human (x1).
func _thrust(ticks: int, human: bool) -> void:
	var keys: Array[Dictionary] = []
	for i in TICKS:
		var u := clampf(float(i - 12) / float(ticks), 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		var pose := {}
		for k in GUARD.keys() + THRUST.keys():
			pose[k] = lerpf(GUARD.get(k, 0.0), THRUST.get(k, 0.0), u)
		keys.append(pose)
	var t := SFPhysicsTuning.new()
	if human:
		t.strength_multiplier = 1.0
	var r := SFStabiliser.new(t).run(keys)
	var peak := 0.0
	for e in r.efforts:
		peak = maxf(peak, e.get(&"shoulder", 0.0))
	var who := "human x1" if human else "stickman x3.3"
	print("     %s, thrust in %d ticks: %d steps, %s, peak shoulder effort %d %%"
			% [who, ticks, r.steps.size(), "fell" if r.fell() else "standing", roundi(peak * 100.0)])
	if human and ticks == 18:
		expect(not r.fell() and peak > 0.9, "a human holds the straight sword arm at the edge of the shoulder's strength")


## Arm from hanging to straight forward with the sword, in [param ticks] after a short wait.
## [param side] "r" or "l" is the arm that lifts.
func _lift(side: String, ticks := 40) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in 150:
		var u := clampf(float(i - 40) / float(ticks), 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		out.append({"sh_y_" + side: 90.0 * u, "el_r": 10.0 * (1.0 - u), "wr_y_r": -35.0, "el_l": 10.0})
	return out


func _check_anticipation() -> void:
	var human := SFPhysicsTuning.new()
	human.strength_multiplier = 1.0
	# Red's guard already has the left foot forward: nothing to plan for his 5 kg sword.
	var red := SFStabiliser.new(SFPhysicsTuning.new()).plan_anticipation(_lift("r"), 0.12)
	expect(red.is_empty(), "red (x3.3) lifting his 5 kg sword: no change of stance needed")
	# A real person with feet side by side: the load in front costs the ankles ~11 %: step first.
	var st := SFStabiliser.new(human)
	var plan := st.plan_anticipation(_lift("r"), 0.0)
	expect(not plan.is_empty() and plan.side == "l" and plan.loaded == "r", "a human lifting the sword with the right arm puts the left foot forward first (%s)" % [plan])
	if not plan.is_empty():
		expect(plan.peak_effort > human.anticipation_effort and is_equal_approx(plan.front, human.anticipation_stagger / 2.0), "planned stance: left foot leads by %.2f m" % human.anticipation_stagger)
		expect(plan.to.x > plan.from.x and is_equal_approx(plan.to.z, plan.from.z) and plan.twist < 0.0, "step proposal goes straight forward; the right shoulder turns back")
	var keys := _lift("r")
	var planned := st._with_twist(keys, plan)
	var last := keys.size() - 1
	expect(planned[last]["sh_y_l"] < float(keys[last].get("sh_y_l", 0.0)) - 30.0 and planned[last]["sh_x_l"] > 15.0, "the free left arm swings back and out as a counterweight")
	var guard := SFStabiliser.new(human).plan_anticipation(keys, 0.12)
	expect(not guard.is_empty() and guard.side == "", "already in a guard with the left foot forward: no step, but the counterweight and twist stay planned")
	# The free left arm is light (no sword): lower the threshold to see the mirror case.
	var low := SFPhysicsTuning.new()
	low.strength_multiplier = 1.0
	low.anticipation_effort = 0.02
	var left := SFStabiliser.new(low).plan_anticipation(_lift("l"), 0.0)
	expect(not left.is_empty() and left.side == "r" and left.front < 0.0, "a load on the left arm puts the right foot forward")
	var r := SFStabiliser.new(human).run(_lift("r"), 0.0)
	expect(not r.plan.is_empty() and r.steps.size() == 1 and r.steps[0].planned and not r.fell(), "the run starts from the planned stance, reports the step as a proposal and stays up")
	expect(SFStabiliser.new(human).run(_lift("r"), 0.0, 0.22, 0.05, [], false).plan.is_empty(), "anticipation can be switched off")
