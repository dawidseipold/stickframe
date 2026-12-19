extends SceneTree
## Generates the preset walk and run cycles of every character (#105) and saves them to
## addons/stickframe/core/model/locomotion/: <id>_walk.tres, <id>_run.tres (clips) and <id>.tres
## (the SFLocomotionSet the character preset points to). Run after changing a preset below or the
## generator:
##   godot --headless --path . --script res://tools/locomotion/make_presets.gd
## tests/test_locomotion.gd checks that the saved clips still match what this makes.

const DIR: String = "res://addons/stickframe/core/model/locomotion"
const CHARACTERS: PackedStringArray = ["red", "blue", "purple", "green"]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for id in CHARACTERS:
		var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
		var set := SFLocomotionSet.new()
		for params in presets(StringName(id)):
			var cycle: SFGaitCycle = SFGaitGenerator.generate(c, params)
			var clip_path: String = "%s/%s_%s.tres" % [DIR, id, params.gait]
			var err: Error = ResourceSaver.save(cycle.clip, clip_path)
			if err != OK:
				push_error("can't save %s (%d)" % [clip_path, err])
				quit(1)
				return
			cycle.clip = load(clip_path) as SFAnimation
			set.cycles.append(cycle)
			print("%s %s: %.2f m/s, step %.2f m, %.0f ticks a cycle, lift %.2f m, airborne %s" % [id, params.gait, cycle.speed, cycle.step_length, cycle.cycle_ticks, cycle.foot_lift, cycle.airborne])
		ResourceSaver.save(set, "%s/%s.tres" % [DIR, id])
	quit()


## The preset gaits of character [param id] (docs/animation/patterns/walk.md, run.md "Characters").
static func presets(id: StringName) -> Array[SFGaitParams]:
	var walk: SFGaitParams = SFGaitParams.make_walk()
	var run: SFGaitParams = SFGaitParams.make_run()
	match id:
		&"red":
			# Cocky, relaxed walk: natural extension, low foot lift. Low, long, aggressive run.
			# The right hand carries the sword on the shoulder; only the left arm swings.
			walk.foot_lift = 0.05
			walk.lean = 2.0
			walk.right_arm = SFGaitParams.Arm.HOLD
			run.step_length = 1.45
			run.crouch = 0.08
			run.lean = 14.0
			run.right_arm = SFGaitParams.Arm.HOLD
		&"blue":
			# Long legs: longer steps, a bit more air in the run. The right hand holds the spear.
			walk.right_arm = SFGaitParams.Arm.HOLD
			run.step_length = 1.45
			run.duty = 0.35
			run.right_arm = SFGaitParams.Arm.HOLD
		&"purple":
			# 180 kg: slower, wider, heavier down pose; the run barely leaves the ground.
			walk.froude = 0.2
			walk.width = 1.0
			walk.hip_bob = 0.045
			walk.crouch = 0.04
			walk.twist = 6.0
			walk.right_arm = SFGaitParams.Arm.HOLD
			run.froude = 1.0
			run.step_length = 1.15
			run.duty = 0.46
			run.low_at = 0.46
			run.hip_bob = 0.06
			run.crouch = 0.08
			run.width = 0.8
			run.lean = 10.0
			run.right_arm = SFGaitParams.Arm.HOLD
		&"green":
			# Short, quick steps with a little bounce; blades in both hands, so the arms swing
			# little and close to the body. Low, fast, forward run.
			walk.froude = 0.3
			walk.step_length = 0.65
			walk.hip_bob = 0.035
			walk.arm_swing = 8.0
			walk.elbow_bend = 25.0
			run.froude = 1.8
			run.step_length = 1.15
			run.crouch = 0.1
			run.lean = 18.0
			run.arm_swing = 15.0
			run.elbow_bend = 90.0
	return [walk, run]
