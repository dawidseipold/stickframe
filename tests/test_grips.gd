extends "res://tests/sf_test_suite.gd"
## Weapon grip while posing (#10): the weapon turns about the fist, slides inside its grip zone,
## the second hand follows it on the same zone, and all of it is saved with the pose.
## Run: godot --headless --path . --script res://tests/test_grips.gd

const SIDE := Vector3(0, 0, 1)
const R: StringName = &"RightHand"


func _initialize() -> void:
	_check_red()
	_check_green_fixed()
	await _check_workspace_drag()
	finish()


func _make(id: String) -> Array:
	var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
	var model := c.model.instantiate() as Node3D
	var rig: SFPoseRig = SFPoseRig.for_model(model, c.body)
	return [model, rig, SFGripRig.new(rig, model)]


func _check_red() -> void:
	var parts: Array = _make("red")
	var model: Node3D = parts[0]
	var rig: SFPoseRig = parts[1]
	var grips: SFGripRig = parts[2]
	expect(grips.get_hands() == [R], "red holds a weapon with a grip zone in the right hand")
	var zone: Vector2 = grips.get_zone(R)
	expect(zone.x < 0.0 and zone.y > 0.0, "the zone spans both sides of the rest grip")
	var fist: Vector3 = grips.get_grip_transform(R).origin
	var p0: Vector3 = grips.get_zone_point(R, 0.05)
	grips.set_slide(R, 0.05)
	expect(grips.get_zone_point(R, 0.05).distance_to(fist) < 1e-4, "sliding puts that zone point into the fist")
	expect(grips.get_grip_transform(R).origin.distance_to(fist) < 1e-5, "the fist does not move while the weapon slides")
	var weapon := model.get_node("Skeleton/RightHand/Grip/Weapon") as Node3D
	expect(weapon.position.is_equal_approx(-grips.get_handle_axis(R) * 0.05), "the weapon mesh slides along its handle")
	grips.set_slide(R, 99.0)
	expect(is_equal_approx(grips.get_slide(R), zone.y), "a slide stays inside the zone")
	grips.set_slide(R, 0.0)
	var tip: Vector3 = grips.get_handle_point(R, 0.3)
	grips.rotate_global(R, SIDE, PI / 2.0)
	var tip2: Vector3 = grips.get_handle_point(R, 0.3)
	expect(grips.get_grip_transform(R).origin.distance_to(fist) < 1e-5 and absf(tip.distance_to(fist) - tip2.distance_to(fist)) < 1e-4, "turning the weapon pivots it about the fist")
	expect(absf((tip - fist).angle_to(tip2 - fist) - PI / 2.0) < 0.05 or absf(tip.z - tip2.z) < 1e-4, "a side-view turn keeps the weapon's depth")
	grips.set_rotation(R, Quaternion.IDENTITY)
	# Second hand.
	expect(grips.can_support(R), "the left hand can join")
	# Bring the sword hand in front of the chest first, so the left hand can reach the handle.
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.12, -0.25, 0), SIDE)
	rig.pin(R)
	rig.drag_handle(R, Vector3(0.22, 1.05, 0.0), Vector3(1, 0, 0))  # front view: to the middle
	rig.drag_handle(R, Vector3(0.22, 1.05, 0.0), SIDE)
	rig.unpin(R)
	grips.set_support(R, true, zone.x)
	expect(_left_fist_gap(rig, grips, model) < 0.01, "the left fist goes to its place on the handle (%.3f m off)" % _left_fist_gap(rig, grips, model))
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(0.05, 0, 0), SIDE)
	expect(_left_fist_gap(rig, grips, model) < 0.01, "the left fist follows when the body moves (%.3f m off)" % _left_fist_gap(rig, grips, model))
	# Round trip.
	grips.set_slide(R, 0.03)
	grips.rotate(R, Vector3.UP, 0.4)
	var pose: SFPose = rig.capture()
	grips.capture_into(pose)
	expect(pose.grip_supports.has(R) and pose.grip_slides.has(R) and pose.grip_rotations.has(R), "the pose stores the grip")
	var path: String = "user://test_grip_pose.tres"
	ResourceSaver.save(pose, path)
	var loaded: SFPose = SFData.load_resource(path) as SFPose
	grips.set_support(R, false)
	grips.set_rotation(R, Quaternion.IDENTITY)
	grips.set_slide(R, 0.0)
	rig.reset_all()
	rig.apply(loaded)
	grips.apply_from(loaded)
	expect(grips.is_supported(R) and is_equal_approx(grips.get_slide(R), 0.03) and grips.get_rotation(R).is_equal_approx(pose.grip_rotations[R]), "a saved grip loads back")
	grips.set_support(R, false)
	expect(not rig.is_following(&"LeftHand"), "taking the second hand off frees it")
	model.free()


func _left_fist_gap(rig: SFPoseRig, grips: SFGripRig, model: Node3D) -> float:
	var fist: Vector3 = model.get_meta(&"fists")[&"LeftHand"]
	return (rig.get_bone_transform(&"LeftHand") * fist).distance_to(grips.get_zone_point(R, grips.get_support(R)))


func _check_green_fixed() -> void:
	var parts: Array = _make("green")
	var grips: SFGripRig = parts[2]
	expect(grips.get_hands().is_empty(), "green's claws are fixed to the forearms (no grip to turn)")
	(parts[0] as Node3D).free()
	for id in ["blue", "purple"]:
		var p: Array = _make(id)
		expect((p[2] as SFGripRig).can_support(R), "%s's weapon takes a second hand" % id)
		(p[0] as Node3D).free()


func _check_workspace_drag() -> void:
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
	ws._set_view(SFPoseWorkspace.View.SIDE)
	var handle: StringName = &"RightHandWeapon"
	expect(ws._handles().has(handle), "the workspace shows a weapon handle")
	var before: Quaternion = ws._grips.get_rotation(R)
	var start: Vector2 = ws._to_screen(ws._handle_pos(handle))
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = start
	ws._on_stage_input(e)
	var m := InputEventMouseMotion.new()
	m.position = start + Vector2(0, -60)
	m.relative = Vector2(0, -60)
	ws._on_stage_input(m)
	e.pressed = false
	ws._on_stage_input(e)
	expect(ws._selected == handle and not ws._grips.get_rotation(R).is_equal_approx(before), "dragging the weapon handle turns the weapon in the hand")
	ws._undo_step()
	expect(ws._grips.get_rotation(R).is_equal_approx(before), "undo restores the grip")
	ws.free()
