extends "res://tests/sf_test_suite.gd"
## Muscle strength model (issue #53): mass table, strengths, joint loads against hand-computed
## gravity moments, stance legs carrying the body, and the swing time check.


func _init() -> void:
	_check_mass_model()
	if not ClassDB.class_exists(&"SFMujocoWorld"):
		expect(false, "SFMujocoWorld is registered (build native/stickframe_mujoco first)")
		finish()
		return
	_check_static_loads()
	_check_wrist_asymmetry()
	_check_stance()
	_check_swing_time()
	finish()


func _check_mass_model() -> void:
	var t := SFPhysicsTuning.new()
	var m := SFMassModel.new(t)
	expect(is_equal_approx(m.get_fraction_sum(), 1.0), "standard segment shares add up to 100 %")
	expect(is_equal_approx(m.get_segment_mass(&"trunk"), 40.0), "80 kg body: trunk 40 kg")
	var body := SFBodyParams.new()
	body.mass = 120.0
	body.thigh = 0.5
	body.mass_distribution = {&"head": 0.1}
	var heavy := SFMassModel.new(t, body)
	expect(is_equal_approx(heavy.get_segment_mass(&"head"), 12.0), "body params override mass and shares")
	expect(is_equal_approx(heavy.get_length(&"thigh"), 0.5) and is_equal_approx(heavy.get_length(&"shin"), 0.43), "lengths: body params where set, defaults otherwise")
	expect(is_equal_approx(t.get_strength(&"shoulder"), 70.0 * 3.3 * 1.8), "shoulder strength = 70 N·m × 3.3 × gravity 1.8")


## Human reference: Earth gravity, no superhuman factor (docs/PHYSICS.md §3 dumbbell test).
func _human() -> SFPhysicsTuning:
	var t := SFPhysicsTuning.new()
	t.gravity_scale = 1.0
	t.strength_multiplier = 1.0
	return t


func _check_static_loads() -> void:
	var ev := SFMuscleEvaluator.new(_human())
	var w := ev.world
	expect(absf(w.get_total_mass() - 85.0) < 0.05, "model mass 80 kg + 5 kg sword (%.2f kg)" % w.get_total_mass())

	# Sword arm straight forward, wrist tipping the blade forward as far as the grip allows.
	var q := ev.pose_to_qpos({"sh_y_r": 90.0, "wr_y_r": -35.0})
	var still := PackedFloat64Array()
	still.resize(w.get_qvel().size())
	w.set_state(q, still)
	var joint_loads := ev.loads(q, still, still)
	var names := ev.get_joint_names()
	var shoulder := absf(joint_loads[names.find("sh_y_r")])
	var wrist := absf(joint_loads[names.find("wr_y_r")])

	# By hand: gravity moment of everything beyond the shoulder about its axis (Godot z here).
	var anchor := w.get_body_transform(w.find_body("uarm_r")).origin
	var expected := 0.0
	for body_name in ["uarm_r", "farm_r", "hand_r", "sword"]:
		var b := w.find_body(body_name)
		expected += w.get_body_mass(b) * 9.81 * (w.get_body_center_of_mass(b).x - anchor.x)
	expect(absf(shoulder - expected) / expected < 0.01, "shoulder load %.1f N·m = gravity moment by hand %.1f N·m" % [shoulder, expected])
	var effort := ev.efforts(joint_loads)
	print("     human, arm forward with the 5 kg sword: shoulder %.0f N·m (%.0f %%), wrist %.0f N·m (%.0f %%)"
			% [shoulder, effort[names.find("sh_y_r")] * 100.0, wrist, effort[names.find("wr_y_r")] * 100.0])
	expect(effort[names.find("wr_y_r")] > 1.0, "a human wrist can't hold the blade out alone (docs/PHYSICS.md §3)")

	var game := SFMuscleEvaluator.new(SFPhysicsTuning.new())
	var e := game.static_efforts(game.pose_to_qpos({"sh_y_r": 90.0, "wr_y_r": -35.0}))
	print("     stickman (×3.3, gravity 1.8): shoulder %.0f %%, wrist %.0f %%" % [e[names.find("sh_y_r")] * 100.0, e[names.find("wr_y_r")] * 100.0])
	expect(e[names.find("wr_y_r")] < 1.0, "a stickman holds it (strength ×3.3)")
	var groups := game.group_efforts(e)
	expect(groups.has(&"shoulder") and groups[&"shoulder"] == maxf(e[names.find("sh_y_r")], groups[&"shoulder"]), "effort map: highest effort per muscle group")


## Wrist (Dawid 2026-12-18, PHYSICS_REFERENCES §5): radial (tips the blade up) 15 N·m, ulnar
## (tips it down) 27 N·m. wr_y: + is radial, - is ulnar.
func _check_wrist_asymmetry() -> void:
	var t := SFPhysicsTuning.new()
	expect(is_equal_approx(t.get_wrist_ulnar_strength(), 27.0 * 3.3 * 1.8), "ulnar wrist strength = 27 N·m × 3.3 × gravity 1.8")
	var r := t.get_joint_strength_range("wr_y_r", &"wrist")
	expect(is_equal_approx(r.x, t.get_wrist_ulnar_strength()) and is_equal_approx(r.y, t.get_strength(&"wrist")), "wr_y: ulnar limit on the negative side, radial on the positive")
	var side := t.get_joint_strength_range("wr_z_r", &"wrist")
	expect(is_equal_approx(side.x, side.y), "sideways wrist (wr_z) stays symmetric")
	var ev := SFMuscleEvaluator.new(t)
	var xml := ev.builder.build_xml()
	var at := xml.find('<position name="wr_y_r"')
	var tag := xml.substr(at, xml.find("/>", at) - at)
	var lo := tag.get_slice('forcerange="', 1).get_slice(" ", 0).to_float()
	var hi := tag.get_slice('forcerange="', 1).get_slice(" ", 1).get_slice('"', 0).to_float()
	expect(absf(lo + r.x) < 0.01 and absf(hi - r.y) < 0.01, "MuJoCo motor on wr_y_r has forcerange %.1f %.1f" % [lo, hi])
	var names := ev.get_joint_names()
	var loads := PackedFloat64Array()
	loads.resize(names.size())
	var i := names.find("wr_y_r")
	loads[i] = r.y
	var up := ev.efforts(loads)[i]
	loads[i] = -r.y
	var down := ev.efforts(loads)[i]
	expect(is_equal_approx(up, 1.0) and absf(down - 15.0 / 27.0) < 1e-6, "same torque: 100 %% lifting the blade, %.0f %% pushing it down" % (down * 100.0))
	# The simulated motor really pushes harder downwards: hold the arm forward, key the blade far down.
	var w := ev.world
	var still := PackedFloat64Array()
	still.resize(w.get_qvel().size())
	w.set_state(ev.pose_to_qpos({"sh_y_r": 90.0, "wr_y_r": 30.0}), still)
	var ctrl := PackedFloat64Array()
	ctrl.resize(names.size())
	ctrl[i] = -3.0
	w.set_controls(ctrl)
	w.step_frame()
	var e := w.get_actuator_efforts()[i]
	expect(e < -0.99 and e >= -1.0 - 1e-6, "a motor at its ulnar limit reports effort -100 %% (%.3f)" % e)


func _check_stance() -> void:
	var ev := SFMuscleEvaluator.new(_human())
	var q := ev.pose_to_qpos({})
	var zero := PackedFloat64Array()
	zero.resize(ev.world.get_qvel().size())
	var tau := ev.world.compute_loads(q, zero, zero, ev.stance_bodies("both"))
	var residual := 0.0
	for i in 6:
		residual = maxf(residual, absf(tau[i]))
	expect(residual < 1e-6, "both feet carry the body: nothing left on the root")
	var joint_loads := ev.loads(q, zero, zero, "both")
	var names := ev.get_joint_names()
	expect(absf(joint_loads[names.find("knee_l")]) < 20.0, "straight standing: small knee load (%.1f N·m)" % joint_loads[names.find("knee_l")])
	var one := ev.loads(q, zero, zero, "left")
	expect(absf(one[names.find("hip_x_l")]) > absf(joint_loads[names.find("hip_x_l")]) + 10.0, "on one leg the stance hip works harder sideways")
	var again := ev.loads(q, zero, zero, "left")
	expect(one == again, "loads are deterministic")


func _swing(frames: int, ease: bool) -> Array[PackedFloat64Array]:
	var ev := SFMuscleEvaluator.new(SFPhysicsTuning.new())
	var out: Array[PackedFloat64Array] = []
	for f in frames + 1:
		var u := float(f) / float(frames)
		if ease:
			u = u * u * (3.0 - 2.0 * u)
		out.append(ev.pose_to_qpos({"sh_y_r": 90.0 * u, "wr_y_r": -35.0}))
	return out


func _check_swing_time() -> void:
	var ev := SFMuscleEvaluator.new(SFPhysicsTuning.new())
	expect(ev.check_motion(_swing(60, true)).is_empty(), "a one-second eased raise of the sword arm is possible")
	var half := ev.check_motion(_swing(30, true))
	var wrist_only := not half.is_empty()
	for f in half:
		wrist_only = wrist_only and f.joint == "wr_y_r" and f.too_fast
	expect(wrist_only, "in half a second only the rigid wrist is overloaded, by the blade's momentum (%d frames)" % half.size())
	var fast_frames := _swing(2, false)
	var fast := ev.check_motion(fast_frames)
	var flagged := false
	for f in fast:
		flagged = flagged or (f.joint == "sh_y_r" and f.too_fast)
	expect(flagged, "a 2-tick swing of the 5 kg sword is flagged as too fast for the shoulder")
	expect(ev.check_motion(fast_frames, PackedStringArray(), true).is_empty(), "the anime cheat override allows it")
