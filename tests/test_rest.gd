extends "res://tests/sf_test_suite.gd"
## Rest pose, muscle tone at rest and endurance (#75): red's rest pose data, the sustainable effort
## and endurance time of the three-compartment fatigue model, and fatigue building up and recovering.
## Run: godot --headless --path . --script res://tests/test_rest.gd


func _initialize() -> void:
	_check_red_rest_pose()
	_check_endurance()
	_check_fatigue()
	_check_pose_rules()
	finish()


func _check_red_rest_pose() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var rest := red.rest_pose
	expect(rest != null, "red has a rest pose")
	if rest == null:
		return
	expect(rest.upper.get(&"el_r", 0.0) > 60.0 and rest.resting_on.has(&"wr_y_r"),
			"red's sword hand is in front of the chest and the wrist rests the blade on the shoulder")
	expect(rest.upper.get(&"el_l", 0.0) >= 8.0, "red's free arm hangs slightly bent")
	expect(rest.knee_bend >= 8.0 and rest.knee_bend <= 25.0, "knees slightly bent (%.0f deg)" % rest.knee_bend)
	expect(rest.pose != null and rest.pose.bone_rotations.has(&"RightLowerArm"), "red's rest pose exists on his MakeHuman body too")
	var full := rest.get_upper(PackedStringArray(["el_r", "knee_l"]))
	expect(full["knee_l"] == 0.0 and full["el_r"] == rest.upper[&"el_r"], "get_upper fills missing joints with 0")


func _check_endurance() -> void:
	var t := SFPhysicsTuning.new()
	for g in SFPhysicsTuning.GROUPS:
		var s := t.get_sustainable_effort(g)
		expect(s > 0.05 and s < 0.12, "%s can hold %.1f %% of its strength forever" % [g, s * 100.0])
		expect(is_inf(t.get_endurance_time(g, s * 0.9)), "%s holds under that level indefinitely" % g)
	# Frey-Law et al. 2012: the elbow holds 50 % of its strength for roughly two minutes.
	var elbow := t.get_endurance_time(&"elbow", 0.5)
	expect(elbow > 90.0 and elbow < 140.0, "elbow at 50 %% fails after %.0f s" % elbow)
	expect(t.get_endurance_time(&"shoulder", 0.5) < elbow, "the shoulder tires sooner than the elbow")
	# The end of the old get-up held the sword out at 83 % wrist effort: it could not last.
	expect(t.get_endurance_time(&"wrist", 0.83) < 30.0, "wrist at 83 %% fails after %.0f s" % t.get_endurance_time(&"wrist", 0.83))
	expect(t.stiffness[&"neck"] >= 120.0, "the neck is stiff enough to hold the head still")


func _check_fatigue() -> void:
	var t := SFPhysicsTuning.new()
	var f := SFMuscleFatigue.new(t)
	for i in 30:
		f.update({&"wrist": 0.5, &"neck": 0.02}, 1.0)
	expect(f.get_capacity(&"wrist") < 0.9, "30 s at 50 %% tires the wrist (capacity %.2f)" % f.get_capacity(&"wrist"))
	var tired := f.get_capacity(&"wrist")
	for i in 120:
		f.update({&"neck": 0.02}, 1.0)
	expect(f.get_capacity(&"wrist") > tired, "rest gives the wrist strength back")
	# A whole day of holding the head (2 % of the neck's strength) never runs the neck out.
	var low := 1.0
	for i in 24 * 3600:
		f.update({&"neck": 0.02}, 1.0)
		low = minf(low, f.get_capacity(&"neck"))
	expect(low > 0.5, "the neck holds the head all day (capacity never under %.2f)" % low)
	var g := SFMuscleFatigue.new(t)
	var failed := -1
	for i in 600:
		g.update({&"wrist": 0.5}, 1.0)
		if failed < 0 and g.get_capacity(&"wrist") < 0.5:
			failed = i
	expect(failed > 30 and failed < 200, "the wrist holding 50 %% gives out after %d s" % failed)


func _check_pose_rules() -> void:
	var t := SFPhysicsTuning.new()
	var rest := SFRestPose.new()
	var good := {"knee_l": 15.0, "knee_r": 12.0, "el_l": 18.0, "el_r": 20.0, "wr_y_l": 4.0, "wr_y_r": 2.0, "nk_y": 3.0}
	expect(rest.check_pose(t, good).is_empty(), "a relaxed pose passes")
	var locked := good.duplicate()
	locked["knee_l"] = 1.0
	locked["el_r"] = 0.0
	expect(rest.check_pose(t, locked).size() == 2, "locked knee and straight elbow fail")
	var deep := good.duplicate()
	deep["knee_r"] = 40.0
	expect(rest.check_pose(t, deep).size() == 1, "a deep knee bend fails")
