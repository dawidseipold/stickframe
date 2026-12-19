extends "res://tests/sf_test_suite.gd"
## Locomotion library (#105): generated walk and run cycles of every character, their measurements,
## the saved presets, and picking a cycle by speed.
## Run: godot --headless --path . --script res://tests/test_locomotion.gd

const CHARACTERS: PackedStringArray = ["red", "blue", "purple", "green"]
const PRESETS := preload("res://tools/locomotion/make_presets.gd")
## Largest drift of a standing foot on the drawings (metres): the ankle while flat, the ball
## while the heel is up. The hand-over from flat to ball shows ~2 mm of roll, not a slide.
const MAX_SLIDE: float = 0.002


func _initialize() -> void:
	for id in CHARACTERS:
		_check_character(id)
	_check_params()
	_check_pick()
	finish()


func _check_character(id: String) -> void:
	var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
	expect(c.locomotion != null and c.locomotion.find(&"walk") != null and c.locomotion.find(&"run") != null, "%s has preset walk and run cycles" % id)
	if c.locomotion == null:
		return
	var model: Node3D = c.model.instantiate() as Node3D
	var rig: SFPoseRig = SFPoseRig.for_model(model, c.body)
	for params: SFGaitParams in PRESETS.presets(StringName(id)):
		var saved: SFGaitCycle = c.locomotion.find(params.gait)
		var fresh: SFGaitCycle = SFGaitGenerator.generate(c, params)
		var name: String = "%s %s" % [id, params.gait]
		var r: Dictionary = SFGaitMeasure.analyse(fresh.clip, rig)
		expect(r[&"slide"] < MAX_SLIDE, "%s: a standing foot never slides (%.1f mm)" % [name, r[&"slide"] * 1000.0])
		var leg: float = fresh.leg_length
		expect(absf(fresh.step_length - params.step_length * leg) < 0.01, "%s: step length %.2f m as asked (%.2f m)" % [name, fresh.step_length, params.step_length * leg])
		var want: float = params.get_speed(leg)
		expect(absf(fresh.speed - want) / want < 0.06, "%s: speed %.2f m/s from the leg and the Froude number (%.2f m/s, whole drawings)" % [name, fresh.speed, want])
		expect(absf(fresh.duty - params.duty) < 0.08, "%s: each foot stands %.0f %% of the cycle (asked %.0f %%)" % [name, fresh.duty * 100.0, params.duty * 100.0])
		if params.duty > 0.5:
			expect(not fresh.airborne, "%s: a walk always has a foot down" % name)
		elif params.duty < 0.45:
			expect(fresh.airborne, "%s: the run has an airborne moment" % name)
		var hips: Array[float] = []
		for key: SFKey in [fresh.clip.keys[0], fresh.clip.keys[fresh.clip.keys.size() - 1]]:
			rig.apply(key.pose)
			hips.append(rig.get_bone_transform(&"Hips").origin.y)
		expect(absf(hips[0] - hips[1]) < params.hip_bob * leg + 0.005, "%s: the loop closes (hips height %.3f → %.3f m)" % [name, hips[1], hips[0]])
		var reach_ok: bool = true
		for key in fresh.clip.keys:
			rig.apply(key.pose)
			for foot: StringName in key.pose.pins:
				if rig.get_bone_transform(foot).origin.distance_to(key.pose.pins[foot]) > 1e-3:
					reach_ok = false
		expect(reach_ok, "%s: every standing foot reaches its footprint" % name)
		expect(saved != null and _same_clip(saved.clip, fresh.clip), "%s: the saved preset matches the generator (run tools/locomotion/make_presets.gd)" % name)
		expect(saved != null and absf(saved.speed - fresh.speed) < 1e-4, "%s: the saved measurements are current" % name)
		_check_arms(name, fresh, params)
	model.free()


func _check_arms(name: String, cycle: SFGaitCycle, params: SFGaitParams) -> void:
	for side in ["Left", "Right"]:
		var mode: SFGaitParams.Arm = params.left_arm if side == "Left" else params.right_arm
		var bone := StringName(side + "UpperArm")
		var first: Quaternion = cycle.clip.keys[0].pose.bone_rotations.get(bone, Quaternion.IDENTITY)
		var spread: float = 0.0
		for key in cycle.clip.keys:
			spread = maxf(spread, first.angle_to(key.pose.bone_rotations.get(bone, Quaternion.IDENTITY)))
		if mode == SFGaitParams.Arm.HOLD:
			expect(spread < deg_to_rad(params.twist * 2.0 + 1.0), "%s: the %s arm holds (turns only with the chest, %.1f°)" % [name, side.to_lower(), rad_to_deg(spread)])
		else:
			expect(spread > deg_to_rad(params.arm_swing), "%s: the %s arm swings (%.1f°)" % [name, side.to_lower(), rad_to_deg(spread)])


func _same_clip(a: SFAnimation, b: SFAnimation) -> bool:
	if a == null or b == null or a.keys.size() != b.keys.size() or a.authoring_rate != b.authoring_rate:
		return false
	for i in a.keys.size():
		var ka: SFKey = a.keys[i]
		var kb: SFKey = b.keys[i]
		if ka.frame != kb.frame or ka.kind != kb.kind or ka.airborne != kb.airborne:
			return false
		if not ka.pose.root.origin.is_equal_approx(kb.pose.root.origin) or ka.pose.pins.size() != kb.pose.pins.size():
			return false
		for bone: StringName in kb.pose.bone_rotations:
			if not ka.pose.bone_rotations.get(bone, Quaternion.IDENTITY).is_equal_approx(kb.pose.bone_rotations[bone]):
				return false
	return true


func _check_params() -> void:
	var walk: SFGaitParams = SFGaitParams.make_walk()
	var run: SFGaitParams = SFGaitParams.make_run()
	expect(absf(walk.get_speed(0.9) - 1.49) < 0.01, "a 0.9 m leg walks at ~1.5 m/s (Froude 0.25)")
	expect(run.get_speed(0.9) > 2.0 * walk.get_speed(0.9), "the run is more than twice as fast")
	expect(walk.get_speed(1.0) > walk.get_speed(0.75), "longer legs walk faster at the same Froude number")
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var a: SFGaitCycle = SFGaitGenerator.generate(red, walk)
	var b: SFGaitCycle = SFGaitGenerator.generate(red, walk)
	expect(_same_clip(a.clip, b.clip), "generating twice gives the same clip (deterministic)")
	var loops: bool = false
	for m in a.clip.markers:
		loops = loops or m.kind == &"loop"
	expect(loops and a.clip.character == &"red", "the clip is red's and marked as a loop")
	var keys: int = 0
	for k in a.clip.keys:
		keys += 1 if k.kind == SFKey.Kind.KEY else 0
	expect(keys == 8, "contact, down, passing and up of both steps are keys, the rest breakdowns (%d keys)" % keys)


func _check_pick() -> void:
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var set: SFLocomotionSet = red.locomotion
	var walk: SFGaitCycle = set.find(&"walk")
	var run: SFGaitCycle = set.find(&"run")
	var mid: Dictionary = set.pick(0.5 * (walk.speed + run.speed))
	expect(mid[&"a"] == walk and mid[&"b"] == run and absf(mid[&"t"] - 0.5) < 1e-4, "half-way between walk and run speeds blends them 50/50")
	var slow: Dictionary = set.pick(walk.speed * 0.5)
	expect(slow[&"a"] == walk and absf(slow[&"over"] - 0.5) < 1e-4, "slower than the walk: the walk, at half its speed")
	var fast: Dictionary = set.pick(run.speed * 2.0)
	expect(fast[&"a"] == run and fast[&"over"] > 1.9, "faster than the run: the run, flagged as twice its speed")
