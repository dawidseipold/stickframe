extends "res://tests/sf_test_suite.gd"
## MuJoCo spike checks (issue #56): the editor-only extension loads, red's model has the masses
## from docs/PHYSICS.md, and stepping is deterministic. Prints the step cost and the final state
## hash so runs on Linux and Windows can be compared.

const FRAMES := 300
const SUBSTEPS := 10
## Total of the segment masses in red_spike.xml (80.8 kg body) plus the 5 kg sword.
const EXPECTED_MASS := 85.8


func _init() -> void:
	if not ClassDB.class_exists(&"SFMujocoWorld"):
		expect(false, "SFMujocoWorld is registered (build native/stickframe_mujoco first)")
		finish()
		return
	print("MuJoCo ", SFMujocoWorld.get_mujoco_version(), " on ", OS.get_name())

	var a := SFMujocoSpikeScenario.load_world(SUBSTEPS)
	expect(a != null, "red_spike.xml compiles")
	if a == null:
		finish()
		return
	expect(absf(a.get_total_mass() - EXPECTED_MASS) < 1e-6, "total mass is %.1f kg" % EXPECTED_MASS)
	expect(is_equal_approx(a.get_timestep(), 1.0 / 600.0), "60 Hz with 10 substeps = 1/600 s step")
	var pelvis := a.get_body_transform(1).origin
	expect(absf(pelvis.y - 0.965) < 1e-6 and absf(pelvis.z) < 1e-6, "MuJoCo z-up maps to Godot y-up")
	var names := a.get_actuator_names()
	expect(names.size() == 29 and names.has("sh_x_r"), "29 torque-limited muscles")

	var b := SFMujocoSpikeScenario.load_world(SUBSTEPS)
	var hashes := PackedStringArray()
	var same := true
	var max_effort := 0.0
	var start := Time.get_ticks_usec()
	for frame in FRAMES:
		a.set_controls(SFMujocoSpikeScenario.controls(a, frame))
		a.step_frame()
		hashes.append(a.get_state_hash())
		for e in a.get_actuator_efforts():
			max_effort = maxf(max_effort, absf(e))
	var usec := Time.get_ticks_usec() - start
	for frame in FRAMES:
		b.set_controls(SFMujocoSpikeScenario.controls(b, frame))
		b.step_frame()
		same = same and b.get_state_hash() == hashes[frame]
	expect(same, "two worlds give bit-identical states for %d frames" % FRAMES)

	a.reset()
	for frame in FRAMES:
		a.set_controls(SFMujocoSpikeScenario.controls(a, frame))
		a.step_frame()
	expect(a.get_state_hash() == hashes[FRAMES - 1], "reset and replay gives the same final state")
	expect(max_effort <= 1.0 + 1e-9, "muscle forces stay within their limits")

	var head_y := a.get_body_transform(_body(a, "head")).origin.y
	print("final hash %s, head height %.3f m, CoM %s" % [hashes[FRAMES - 1], head_y, a.get_center_of_mass()])
	# Raw doubles, so CI can measure how far Linux and Windows drift apart.
	print("final qpos ", a.get_qpos().to_byte_array().hex_encode())
	print("step cost: %.3f ms per 60 Hz frame (%d substeps)" % [usec / 1000.0 / FRAMES, SUBSTEPS])
	finish()


func _body(world: SFMujocoWorld, body_name: String) -> int:
	for i in world.get_body_count():
		if world.get_body_name(i) == body_name:
			return i
	return -1
