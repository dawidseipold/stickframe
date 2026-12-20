extends "res://tests/sf_test_suite.gd"
## Inbetween modes per body part and the second hand letting go between keys (#96).
## Run: godot --headless --path . --script res://tests/test_inbetweens.gd

const L: StringName = &"LeftHand"
const R: StringName = &"RightHand"


func _initialize() -> void:
	_check_curves()
	_check_parts()
	_check_charts()
	_check_chart_on_clip()
	_check_exaggeration_math()
	_check_physics_pass()
	_check_assist_in_pass()
	_check_weapon_momentum()
	_check_old_keys()
	await _check_second_hand()
	finish()


func _check_curves() -> void:
	expect(is_equal_approx(SFEasing.apply(SFEasing.EVEN, 0.3), 0.3), "even moves the same every frame")
	expect(is_equal_approx(SFEasing.apply(SFEasing.SMOOTH, 0.25), 0.15625) and is_equal_approx(SFEasing.apply(SFEasing.SMOOTH, 0.5), 0.5), "smooth is slow at both keys")
	expect(SFEasing.apply(SFEasing.EASE_IN, 0.5) < 0.3, "ease in starts slow")
	expect(SFEasing.apply(SFEasing.EASE_OUT, 0.5) > 0.7, "ease out ends slow")
	for mode in SFEasing.MODES:
		expect(is_zero_approx(SFEasing.apply(mode, 0.0)) and is_equal_approx(SFEasing.apply(mode, 1.0), 1.0), "%s starts on one key and ends on the next" % mode)


## One arm eases in, a leg moves smoothly, the rest evenly: each part follows its own curve.
func _check_parts() -> void:
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var model := red.model.instantiate() as Node3D
	var skeleton := model.get_node("Skeleton") as Skeleton3D
	var anim := SFAnimation.new()
	var a := SFKey.new()
	a.frame = 0
	a.pose = SFPose.new()
	var b := SFKey.new()
	b.frame = 10
	b.pose = SFPose.new()
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(80))
	for bone in [&"RightUpperArm", &"LeftUpperArm", &"LeftUpperLeg"]:
		b.pose.bone_rotations[bone] = turn
	b.pose.root = Transform3D(Basis.IDENTITY, Vector3(1, 0, 0))
	a.part_spacing[&"right_arm"] = SFEasing.EASE_IN
	a.part_spacing[&"left_leg"] = SFEasing.SMOOTH
	a.part_spacing[SFEasing.FIGURE] = SFEasing.EASE_OUT
	anim.add_key(a)
	anim.add_key(b)
	var mid: SFPose = SFClipTiming.sample(anim, 3.0, false, skeleton)
	var progress := func(bone: StringName) -> float:
		return rad_to_deg(SFClipTiming.sample(anim, 3.0, false, skeleton).bone_rotations.get(bone, Quaternion.IDENTITY).get_angle()) / 80.0
	expect(absf(progress.call(&"LeftUpperArm") - 0.3) < 0.01, "the left arm (whole pose: even) is 30 %% there at 30 %% of the way (%.2f)" % progress.call(&"LeftUpperArm"))
	expect(absf(progress.call(&"RightUpperArm") - 0.09) < 0.01, "the right arm (ease in) is only 9 %% there (%.2f)" % progress.call(&"RightUpperArm"))
	expect(absf(progress.call(&"LeftUpperLeg") - SFEasing.apply(SFEasing.SMOOTH, 0.3)) < 0.01, "the left leg (smooth) follows its own curve (%.2f)" % progress.call(&"LeftUpperLeg"))
	expect(absf(mid.root.origin.x - SFEasing.apply(SFEasing.EASE_OUT, 0.3)) < 1e-3, "the figure's place eases out (%.2f m)" % mid.root.origin.x)
	a.spacing = SFEasing.SMOOTH
	expect(absf(progress.call(&"LeftUpperArm") - SFEasing.apply(SFEasing.SMOOTH, 0.3)) < 0.01, "changing the whole pose's mode moves the parts without their own mode")
	expect(absf(progress.call(&"RightUpperArm") - 0.09) < 0.01, "a part with its own mode keeps it")
	model.free()


## #15: chart presets, resampling and reading a chart between keys.
func _check_charts() -> void:
	var close := func(a: PackedFloat32Array, b: Array) -> bool:
		if a.size() != b.size():
			return false
		for i in a.size():
			if absf(a[i] - float(b[i])) > 1e-4:
				return false
		return true
	expect(close.call(SFSpacing.halves(SFSpacing.FAVOUR_END, 3, 3), [0.5, 0.75, 0.875]), "halves to 1/8 towards the next key: 1/2, 3/4, 7/8 (%s)" % str(SFSpacing.halves(SFSpacing.FAVOUR_END, 3, 3)))
	expect(close.call(SFSpacing.halves(SFSpacing.FAVOUR_START, 3, 3), [0.125, 0.25, 0.5]), "towards this key: 1/8, 1/4, 1/2")
	var five: PackedFloat32Array = SFSpacing.halves(SFSpacing.FAVOUR_END, 2, 5)
	expect(close.call(five, [0.125, 0.25, 0.375, 0.5, 0.75]), "five drawings with halves to 1/4: even up to 1/2, then 3/4 (%s)" % str(five))
	var both: PackedFloat32Array = SFSpacing.halves(SFSpacing.FAVOUR_BOTH, 2, 5)
	expect(close.call(both, [0.125, 0.25, 0.5, 0.75, 0.875]), "both ends: slow out and slow in, the middle drawing halfway (%s)" % str(both))
	expect(close.call(SFSpacing.snap(3), [0.0625, 0.125, 0.25]), "snap: the motion is in the last drawing")
	expect(SFSpacing.inbetween_count(12, 2) == 5 and SFSpacing.inbetween_count(12, 1) == 11 and SFSpacing.inbetween_count(1, 1) == 0, "inbetweens counted on the key's holds")
	var hand: PackedFloat32Array = PackedFloat32Array([0.1, 0.2, 0.9])
	expect(SFSpacing.resample(hand, 3) == hand, "a chart keeps its ticks while the count is the same")
	var seven: PackedFloat32Array = SFSpacing.resample(hand, 7)
	expect(seven.size() == 7 and seven[1] < 0.15 and seven[5] > 0.75, "with more inbetweens the hand-made shape stays (slow start, late rush): %s" % str(seven))
	expect(is_equal_approx(SFSpacing.map(hand, 0.5, 4, 1), 0.2) and is_equal_approx(SFSpacing.map(hand, 0.75, 4, 1), 0.9), "on a drawn inbetween the chart is exact")
	expect(SFSpacing.tidy(PackedFloat32Array([0.5, 0.3, 1.4])) == PackedFloat32Array([0.5, 0.5, 1.0]), "a chart stays in order and inside the keys")


## #15: a key with a chart puts each drawn inbetween where its tick is; parts with their own mode keep it.
func _check_chart_on_clip() -> void:
	var red: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var model := red.model.instantiate() as Node3D
	var skeleton := model.get_node("Skeleton") as Skeleton3D
	var anim := SFAnimation.new()
	var a := SFKey.new()
	a.frame = 0
	a.hold = 2
	a.pose = SFPose.new()
	var b := SFKey.new()
	b.frame = 8
	b.pose = SFPose.new()
	b.pose.root = Transform3D(Basis.IDENTITY, Vector3(1, 0, 0))
	b.pose.bone_rotations[&"LeftUpperArm"] = Quaternion(Vector3(0, 0, 1), deg_to_rad(80))
	anim.add_key(a)
	anim.add_key(b)
	a.spacing = SFEasing.CHART
	a.spacing_chart = SFSpacing.halves(SFSpacing.FAVOUR_END, 3, 3)
	var xs: Array = []
	for f in [2, 3, 4, 6]:
		xs.append(snappedf(SFClipTiming.sample(anim, f, true, skeleton).root.origin.x, 0.0001))
	expect(xs == [0.5, 0.5, 0.75, 0.875], "on 2s the drawings sit at 1/2, 3/4, 7/8 of the way (%s)" % str(xs))
	a.part_spacing[&"left_arm"] = SFEasing.EVEN
	var arm: float = rad_to_deg(SFClipTiming.sample(anim, 2, true, skeleton).bone_rotations.get(&"LeftUpperArm", Quaternion.IDENTITY).get_angle()) / 80.0
	expect(absf(arm - 0.25) < 0.01, "an arm with its own mode keeps it (%.2f)" % arm)
	b.frame = 12
	var chart: PackedFloat32Array = SFSpacing.chart_of(a, 12)
	expect(chart.size() == 5 and chart[0] < chart[4] and chart[4] > 0.85, "moving the next key keeps the chart's shape for the new count (%s)" % str(chart))
	model.free()


func _check_old_keys() -> void:
	var key := SFKey.new()
	expect(SFEasing.mode_of(key, &"left_arm") == SFEasing.EVEN and is_equal_approx(key.release_at, 0.3), "keys without inbetween settings move evenly, as before")


## Key A holds red's sword with both hands, key B with one: the left hand stays on the handle
## until "lets go at", then travels to its pose in B without a jump.
func _check_second_hand() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	for i in ws._character_list.item_count:
		if ws._character_list.get_item_text(i) == "Red":
			ws._character_list.select(i)
			ws._on_character_selected(i)
	await process_frame
	ws.new_clip()
	var rig: SFPoseRig = ws.get_rig()
	var grips: SFGripRig = ws._grips
	expect(grips.can_support(R), "red can hold the sword with both hands")
	ws.set_frame(0)
	# Sword held in front of the chest, so the left hand can reach the handle.
	rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), deg_to_rad(50))
	rig.rotate_bone(&"RightUpperArm", Vector3(1, 0, 0), deg_to_rad(60))
	rig.rotate_bone(&"RightLowerArm", Vector3(0, 0, 1), deg_to_rad(50))
	grips.set_support(R, true)
	ws.set_key()
	ws.set_frame(10)
	grips.set_support(R, false)
	rig.drag_handle(&"LeftHand", rig.get_handle_position(&"LeftLowerArm") + Vector3(-0.2, -0.1, 0), Vector3(0, 0, 1))
	var free_b: Vector3 = rig.get_handle_position(L)
	ws.set_key()
	ws.set_frame(0)
	ws.set_hand_timing(0.4, NAN)
	var fist := func() -> Vector3: return rig.get_bone_transform(L) * (grips._fists[L] as Vector3)
	var on_handle := func() -> float: return (fist.call() as Vector3).distance_to(grips.get_zone_point(R, grips.get_support(R)))
	ws._stepped_box.button_pressed = false
	var path: Array[Vector3] = []
	for f in 11:
		ws.set_frame(f)
		path.append(rig.get_handle_position(L))
		if f == 3:
			expect(grips.is_supported(R) and on_handle.call() < 0.01, "before 'lets go at' the left hand is still on the handle (%.3f m off)" % on_handle.call())
		if f == 7:
			expect(grips.get_release(R) > 0.2 and grips.get_release(R) < 0.9, "after it the hand is on its way (%.2f off)" % grips.get_release(R))
	expect(path[10].distance_to(free_b) < 0.01, "on the next key the hand is at its own pose")
	var steps: Array[float] = []
	for f in 10:
		steps.append(path[f].distance_to(path[f + 1]))
	var biggest: float = steps.max()
	var total: float = path[4].distance_to(path[10])
	expect(biggest < total * 0.45, "the hand travels without a jump (biggest step %.3f m of %.3f m)" % [biggest, total])
	ws.set_frame(5)
	var captured: SFPose = ws._capture()
	expect(captured.grip_release.is_empty(), "a key made between keys doesn't store the half-released hand")
	ws.free()


## #17: stretch values between marks, the settle after the last one, none before the first.
func _check_exaggeration_math() -> void:
	var clip := SFAnimation.new()
	var m1 := SFExaggeration.new()
	m1.frame = 4
	m1.stretch[&"Neck"] = 1.4
	m1.settle = 4
	var m2 := SFExaggeration.new()
	m2.frame = 8
	m2.stretch[&"RightLowerArm"] = 2.0
	m2.settle = 0
	clip.exaggeration.append(m2)
	clip.exaggeration.append(m1)
	expect(SFDeform.stretch_at(clip, 3.0).is_empty(), "nothing before the first mark")
	expect(is_equal_approx(SFDeform.stretch_at(clip, 4.0)[&"Neck"], 1.4), "full value on the mark")
	var mid: Dictionary = SFDeform.stretch_at(clip, 6.0)
	expect(is_equal_approx(mid[&"Neck"], 1.2) and is_equal_approx(mid[&"RightLowerArm"], 1.5), "halfway between marks both bones blend (%s)" % str(mid))
	expect(is_equal_approx(SFDeform.stretch_at(clip, 8.0).get(&"RightLowerArm", 1.0), 2.0) and SFDeform.stretch_at(clip, 9.0).is_empty(), "settle 0: full on its frame, normal on the next")
	clip.use_exaggeration = false
	expect(SFDeform.stretch_at(clip, 4.0).is_empty(), "layer off: no stretch")
	expect(SFDeform.mark_at(clip, 8) == m2 and SFDeform.mark_at(clip, 5) == null, "marks are found by frame")


## #21: the physics pass. 0 % gives the keyed pose untouched; at 100 % an arm that stops trails
## and overshoots; the pelvis shift grows towards what balance asks for, feet pinned.
func _check_physics_pass() -> void:
	var clip := SFAnimation.new()
	var a := SFKey.new()
	a.frame = 0
	a.pose = SFPose.new()
	var b := SFKey.new()
	b.frame = 4
	b.pose = SFPose.new()
	b.pose.bone_rotations[&"RightUpperArm"] = Quaternion(Vector3(0, 0, 1), 1.6)
	var c := SFKey.new()
	c.frame = 16
	c.pose = b.pose.duplicate(true)
	for k in [a, b, c]:
		clip.add_key(k)
	clip.physics = SFPhysicsLayer.new()
	var sample := func(f: float) -> SFPose: return SFClipTiming.sample(clip, f, false)
	var shift_goal := Vector3(0.1, 0, 0)
	var balance := func(_p: SFPose) -> Dictionary: return {&"shift": shift_goal, &"pins": {&"LeftFoot": Vector3(0, 0.08, 0.1)}}
	var phys := SFPhysicsPass.new(clip.physics)
	phys.run(clip, sample, balance)
	expect(phys.get_tick_count() == ceili(SFClipTiming.get_length_frames(clip) * 60.0 / clip.authoring_rate) + 1, "one step per game tick over the clip (%d)" % phys.get_tick_count())
	var keyed: SFPose = sample.call(6.0)
	expect(phys.apply(keyed, 6.0) == keyed, "no blend point: the keyed pose itself")
	clip.physics.set_point(0, 0.0)
	expect(phys.apply(keyed, 6.0) == keyed, "0 %: the keyed pose itself")
	clip.physics.set_point(0, 1.0)
	var moved: SFPose = phys.apply(keyed, 6.0)
	var lag: float = rad_to_deg(moved.bone_rotations[&"RightUpperArm"].angle_to(keyed.bone_rotations[&"RightUpperArm"]))
	expect(lag > 3.0, "100 %%: two frames after the arm stops it is still off the key (%.1f deg)" % lag)
	expect(keyed.bone_rotations[&"RightUpperArm"].is_equal_approx(sample.call(6.0).bone_rotations[&"RightUpperArm"]), "and the keyed pose is not changed")
	var late: SFPose = phys.apply(sample.call(16.0), 16.0)
	expect(rad_to_deg(late.bone_rotations[&"RightUpperArm"].angle_to(c.pose.bone_rotations[&"RightUpperArm"])) < 1.0, "it settles on the key")
	expect(absf(late.root.origin.x - 0.1) < 0.01 and late.pins.has(&"LeftFoot"), "the pelvis reaches the balance shift with the grounded foot pinned (%.3f)" % late.root.origin.x)
	var early: SFPose = phys.apply(sample.call(1.0), 1.0)
	expect(early.root.origin.x > 0.0 and early.root.origin.x < 0.09, "and gets there over time (%.3f at frame 1)" % early.root.origin.x)
	clip.physics.set_point(0, 0.5)
	expect(absf(phys.apply(sample.call(16.0), 16.0).root.origin.x - 0.05) < 0.01, "50 % blend: half the shift")
	clip.physics.weights[SFPhysicsLayer.PART_PELVIS] = 0.0
	expect(is_zero_approx(phys.apply(sample.call(16.0), 16.0).root.origin.x), "pelvis share 0: no shift")
	var again := SFPhysicsPass.new(clip.physics)
	again.run(clip, sample, balance)
	clip.physics.weights[SFPhysicsLayer.PART_PELVIS] = 1.0
	expect(again.apply(sample.call(6.0), 6.0).bone_rotations[&"RightUpperArm"].is_equal_approx(phys.apply(sample.call(6.0), 6.0).bone_rotations[&"RightUpperArm"]), "deterministic: a second run gives the same pose")
	clip.physics.set_point(8, 0.0)
	expect(is_equal_approx(clip.physics.blend_at(4.0), 0.25) and clip.physics.blend_at(12.0) == 0.0, "the blend curve is linear between points and held after the last")


## #20: a balance assist in the physics layer fades in and out around its frame, with its own
## amount, also when the blend curve is at 0 %.
func _check_assist_in_pass() -> void:
	var clip := SFAnimation.new()
	for f in [0, 16]:
		var k := SFKey.new()
		k.frame = f
		k.pose = SFPose.new()
		clip.add_key(k)
	clip.physics = SFPhysicsLayer.new()
	var assist := SFBalanceAssist.new()
	assist.frame = 8
	assist.root_offset = Vector3(0.1, 0, 0)
	assist.rotations[&"Spine"] = Quaternion(Vector3(0, 0, 1), 0.4)
	assist.released = [&"RightFoot"]
	assist.holds[&"LeftFoot"] = Vector3(0, 0.08, -0.1)
	clip.physics.set_assist(assist)
	expect(clip.physics.has_work() and not clip.physics.is_active(), "an assist alone is work for the pass, with no blend")
	var sample := func(f: float) -> SFPose: return SFClipTiming.sample(clip, f, false)
	var phys := SFPhysicsPass.new(clip.physics)
	phys.run(clip, sample)
	var on: SFPose = phys.apply(sample.call(8.0), 8.0)
	expect(on.root.origin.is_equal_approx(Vector3(0.1, 0, 0)) and is_equal_approx(on.bone_rotations[&"Spine"].get_angle(), 0.4), "full on its frame")
	expect(on.pins.has(&"LeftFoot") and not on.pins.has(&"RightFoot"), "the standing foot is held, the lifted one free")
	var half: SFPose = phys.apply(sample.call(5.5), 5.5)
	expect(absf(half.root.origin.x - 0.05) < 0.005, "half way through the fade: half (%.3f)" % half.root.origin.x)
	var keyed: SFPose = sample.call(13.0)
	expect(phys.apply(keyed, 13.0) == keyed, "past the fade: the keyed pose itself")
	assist.amount = 0.5
	phys.run(clip, sample)
	expect(absf(phys.apply(sample.call(8.0), 8.0).root.origin.x - 0.05) < 1e-3, "amount 50 %: half")


## #53: the forearm and hand that hold a weapon follow the weapon spring: a heavy blade trails more,
## swings past the key after a stop and settles, and pulls the trunk the other way; strength cheat ranges merge and are found.
func _check_weapon_momentum() -> void:
	var clip := SFAnimation.new()
	var a := SFKey.new()
	a.frame = 0
	a.pose = SFPose.new()
	var b := SFKey.new()
	b.frame = 4
	b.pose = SFPose.new()
	b.pose.bone_rotations[&"RightHand"] = Quaternion(Vector3(0, 0, 1), 1.2)
	var c := SFKey.new()
	c.frame = 40
	c.pose = b.pose.duplicate(true)
	for k in [a, b, c]:
		clip.add_key(k)
	clip.physics = SFPhysicsLayer.new()
	clip.physics.set_point(0, 1.0)
	var sample := func(f: float) -> SFPose: return SFClipTiming.sample(clip, f, false)
	var bare := SFPhysicsPass.new(clip.physics)
	bare.run(clip, sample)
	var armed := SFPhysicsPass.new(clip.physics)
	armed.weapons[&"RightHand"] = 1.2
	armed.run(clip, sample)
	var heavy := SFPhysicsPass.new(clip.physics)
	heavy.weapons[&"RightHand"] = 4.8
	heavy.run(clip, sample)
	var angle_at := func(phys: SFPhysicsPass, f: float) -> float:
		var q: Quaternion = phys.apply(sample.call(f), f).bone_rotations[&"RightHand"]
		return q.get_angle() * signf(q.get_axis().z)
	var off_key := func(phys: SFPhysicsPass) -> float:
		var sum: float = 0.0
		for f in range(1, 24):
			sum += absf(angle_at.call(phys, float(f)) - (sample.call(float(f)) as SFPose).bone_rotations[&"RightHand"].get_angle())
		return sum
	var lag_bare: float = off_key.call(bare)
	var lag_armed: float = off_key.call(armed)
	var lag_heavy: float = off_key.call(heavy)
	expect(lag_armed > lag_bare and lag_heavy > lag_armed, "a weapon keeps the hand off its keys longer, a heavier one more still (%.1f < %.1f < %.1f rad over a second)" % [lag_bare, lag_armed, lag_heavy])
	var peak: float = 0.0
	var back: float = 0.0
	for f in range(4, 40):
		var x: float = angle_at.call(armed, float(f)) - 1.2
		peak = maxf(peak, x)
		back = minf(back, x)
	expect(peak > 0.1 and back < -0.02, "the blade swings past the key and back (%.2f, %.2f rad)" % [peak, back])
	expect(absf(angle_at.call(armed, 40.0) - 1.2) < absf(peak) * 0.5, "and settles towards it (%.2f rad at frame 40)" % (angle_at.call(armed, 40.0) - 1.2))
	expect(is_equal_approx(clip.physics.weapon_frequency_for(1.2), clip.physics.weapon_frequency) and clip.physics.weapon_frequency_for(4.8) < clip.physics.weapon_frequency and clip.physics.weapon_frequency_for(0.01) <= clip.physics.arm_frequency, "weapon spring: the reference weapon at its speed, heavier slower, light ones no faster than the arm")
	var trunk_turn := func(phys: SFPhysicsPass, f: float) -> float:
		var q: Quaternion = phys.apply(sample.call(f), f).bone_rotations.get(&"UpperChest", Quaternion.IDENTITY)
		return q.get_angle() * signf(q.get_axis().z)
	expect(trunk_turn.call(armed, 2.0) < -0.005, "the swing pulls the trunk the other way (%.3f rad at frame 2)" % trunk_turn.call(armed, 2.0))
	var trunk_peak: float = 0.0
	for f in range(1, 24):
		trunk_peak = maxf(trunk_peak, absf(trunk_turn.call(armed, float(f))))
	expect(absf(trunk_turn.call(armed, 40.0)) < trunk_peak * 0.3, "and the trunk swings back towards its key as the blade settles (%.3f of %.3f rad)" % [trunk_turn.call(armed, 40.0), trunk_peak])
	# The wrist's strength: a weaker wrist can't stop the blade as fast, so it runs further past.
	var weak := SFPhysicsPass.new(clip.physics)
	weak.weapons[&"RightHand"] = 1.2
	weak.weapon_strength[&"Hand"] = 20.0
	weak.weapon_strength[&"LowerArm"] = 20.0
	weak.run(clip, sample)
	var weak_peak: float = 0.0
	for f in range(4, 40):
		weak_peak = maxf(weak_peak, angle_at.call(weak, float(f)) - 1.2)
	expect(weak_peak > peak + 0.05, "a weak wrist lets the blade run further past the key (%.2f vs %.2f rad)" % [weak_peak, peak])
	clip.physics.weapon_strength_limit = false
	var free := SFPhysicsPass.new(clip.physics)
	free.weapons[&"RightHand"] = 1.2
	free.weapon_strength[&"Hand"] = 20.0
	free.weapon_strength[&"LowerArm"] = 20.0
	free.run(clip, sample)
	expect(is_equal_approx(angle_at.call(free, 6.0), angle_at.call(armed, 6.0)), "limit off: strength doesn't matter")
	clip.physics.weapon_strength_limit = true
	# The floor: here the blade's lowest point is 1.25 rad of hand turn above it (the keys stop at
	# 1.2, the follow-through would pass 1.25).
	var low := func(p: SFPose) -> Dictionary:
		var r: Quaternion = p.bone_rotations.get(&"RightHand", Quaternion.IDENTITY)
		return {&"RightHand": 1.25 - r.get_angle() * signf(r.get_axis().z)}
	var floored := SFPhysicsPass.new(clip.physics)
	floored.weapons[&"RightHand"] = 1.2
	floored.weapon_low = low
	floored.run(clip, sample)
	var floor_peak: float = -INF
	var hit_at: int = -1
	for f in range(4, 40):
		var turn: float = angle_at.call(floored, float(f))
		if turn > floor_peak:
			floor_peak = turn
			hit_at = f
	expect(floor_peak <= 1.26 and peak + 1.2 > 1.3, "the floor stops the blade (%.2f rad, free it reached %.2f)" % [floor_peak, peak + 1.2])
	expect(angle_at.call(floored, float(hit_at + 3)) < floor_peak - 0.02, "and it bounces back off it")
	clip.physics.weapon_hits_floor = false
	var through := SFPhysicsPass.new(clip.physics)
	through.weapons[&"RightHand"] = 1.2
	through.weapon_low = low
	through.run(clip, sample)
	expect(is_equal_approx(angle_at.call(through, 8.0), angle_at.call(armed, 8.0)), "switched off: it passes through")
	clip.physics.weapon_hits_floor = true
	clip.physics.weapon_pull = 0.0
	var still := SFPhysicsPass.new(clip.physics)
	still.weapons[&"RightHand"] = 1.2
	still.run(clip, sample)
	expect(absf(trunk_turn.call(still, 2.0)) < 1e-4, "pull 0: the trunk stays on its key")
	clip.physics.weights[SFPhysicsLayer.PART_WEAPON] = 0.0
	expect(armed.apply(sample.call(5.0), 5.0).bone_rotations[&"RightHand"].is_equal_approx(sample.call(5.0).bone_rotations[&"RightHand"]), "weapon share 0: the hand is on its key")
	var layer := SFPhysicsLayer.new()
	layer.add_cheat(10, 14)
	layer.add_cheat(2, 4)
	layer.add_cheat(13, 20)
	expect(layer.strength_cheats.size() == 2 and layer.cheat_at(12) == Vector2(10, 20) and layer.is_cheat(3.5) and not layer.is_cheat(7), "cheat ranges sort and merge when they touch")
	expect(layer.remove_cheat(15) and not layer.is_cheat(15) and layer.is_cheat(2), "a range is removed by a frame inside it")
