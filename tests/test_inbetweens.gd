extends "res://tests/sf_test_suite.gd"
## Inbetween modes per body part and the second hand letting go between keys (#96).
## Run: godot --headless --path . --script res://tests/test_inbetweens.gd

const L: StringName = &"LeftHand"
const R: StringName = &"RightHand"


func _initialize() -> void:
	_check_curves()
	_check_parts()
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
