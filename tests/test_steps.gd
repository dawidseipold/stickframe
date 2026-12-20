extends "res://tests/sf_test_suite.gd"
## Steps between keys (#102): a foot on the ground in two keys at different places lifts on the way.
## Run: godot --headless --path . --script res://tests/test_steps.gd

const LF: StringName = &"LeftFoot"
const RF: StringName = &"RightFoot"
const EPS: float = 1e-4


func _initialize() -> void:
	_check_one_step()
	_check_two_feet()
	_check_modes()
	_check_height_rule()
	await _check_workspace()
	finish()


## Two keys 20 frames apart at 24 fps with both feet pinned; [param right_to] is where the right
## foot ends up.
func _clip(left_from: Vector3, left_to: Vector3, right_from: Vector3, right_to: Vector3) -> SFAnimation:
	var anim := SFAnimation.new()
	anim.authoring_rate = 24
	var a := SFKey.new()
	a.frame = 0
	a.pose = SFPose.new()
	a.pose.pins[LF] = left_from
	a.pose.pins[RF] = right_from
	var b := SFKey.new()
	b.frame = 20
	b.pose = SFPose.new()
	b.pose.pins[LF] = left_to
	b.pose.pins[RF] = right_to
	b.pose.root = Transform3D(Basis.IDENTITY, Vector3(0.3, 0, 0))
	anim.add_key(a)
	anim.add_key(b)
	return anim


func _check_one_step() -> void:
	var left := Vector3(0, 0.08, -0.1)
	var anim: SFAnimation = _clip(left, left, Vector3(0, 0.08, 0.1), Vector3(0.6, 0.08, 0.1))
	var plan: Array[Dictionary] = SFFootStep.plan(anim.keys[0], anim.keys[1], 24)
	var height: float = 0.0
	for step in plan:
		if step[&"foot"] == RF:
			height = step[&"height"]
	expect(height > 0.05 and height < 0.4, "the right foot steps 0.6 m and lifts %.2f m" % height)
	var top: float = 0.0
	var last_x: float = -1.0
	var forward: bool = true
	var left_still: bool = true
	for f in 21:
		var p: SFPose = SFClipTiming.sample(anim, f, false)
		var foot: Vector3 = p.pins[RF]
		top = maxf(top, foot.y - 0.08)
		forward = forward and foot.x >= last_x - EPS
		last_x = foot.x
		left_still = left_still and p.pins[LF].distance_to(left) < EPS
		if f == 1:
			expect(foot.distance_to(Vector3(0, 0.08, 0.1)) < EPS, "before it lifts (10 %) the foot is still on its spot")
		if f == 10:
			expect(foot.y - 0.08 > height * 0.7, "half-way it is in the air (%.2f m up)" % (foot.y - 0.08))
		if f == 19:
			expect(foot.distance_to(Vector3(0.6, 0.08, 0.1)) < EPS, "after it lands (90 %) it is on its new spot")
	expect(absf(top - height) < 0.02, "the arc is as high as planned (%.3f of %.3f m)" % [top, height])
	expect(forward, "the foot never moves back")
	expect(left_still, "the other foot stays planted")
	var mid: SFPose = SFClipTiming.sample(anim, 10, false)
	expect(mid.root.origin.distance_to(Vector3(0.15, 0, 0)) < EPS, "the body moves as before")


## Both feet change place: the rear one steps first, then the front one; one is always down.
func _check_two_feet() -> void:
	var anim: SFAnimation = _clip(Vector3(0.3, 0, -0.1), Vector3(0.9, 0, -0.1), Vector3(0, 0, 0.1), Vector3(0.6, 0, 0.1))
	var plan: Array[Dictionary] = SFFootStep.plan(anim.keys[0], anim.keys[1], 24)
	var first: StringName = &""
	for step in plan:
		if is_equal_approx(step[&"lift_at"], 0.1):
			first = step[&"foot"]
	expect(first == RF, "the rear foot (right, behind) steps first")
	var both_up: bool = false
	for f in 21:
		var p: SFPose = SFClipTiming.sample(anim, f, false)
		both_up = both_up or (p.pins[LF].y > EPS and p.pins[RF].y > EPS)
	expect(not both_up, "never both feet in the air")
	var p6: SFPose = SFClipTiming.sample(anim, 6, false)
	expect(p6.pins[RF].y > 0.03 and p6.pins[LF].distance_to(Vector3(0.3, 0, -0.1)) < EPS, "at 30 % the right foot is up, the left one waits")
	var p14: SFPose = SFClipTiming.sample(anim, 14, false)
	expect(p14.pins[LF].y > 0.03 and p14.pins[RF].distance_to(Vector3(0.6, 0, 0.1)) < EPS, "at 70 % the right foot is down on its spot, the left one is up")


func _check_modes() -> void:
	var anim: SFAnimation = _clip(Vector3(0, 0, -0.1), Vector3(0, 0, -0.1), Vector3(0, 0, 0.1), Vector3(0.6, 0, 0.1))
	var a: SFKey = anim.keys[0]
	a.step_mode = SFKey.StepMode.SLIDE
	var p: SFPose = SFClipTiming.sample(anim, 10, false)
	expect(is_zero_approx(p.pins[RF].y) and absf(p.pins[RF].x - 0.3) < EPS, "Slide: the foot glides along the ground")
	a.step_mode = SFKey.StepMode.CUSTOM
	a.step_height = 0.3
	a.step_lift_at = 0.0
	a.step_land_at = 1.0
	a.step_peak_at = 0.5
	a.part_spacing[&"right_leg"] = SFEasing.EVEN
	p = SFClipTiming.sample(anim, 10, false)
	expect(absf(p.pins[RF].y - 0.3) < EPS and absf(p.pins[RF].x - 0.3) < EPS, "Custom: 0.3 m high at its peak (%.3f m), half-way on an even leg" % p.pins[RF].y)
	a.part_spacing[&"right_leg"] = SFEasing.EASE_IN
	p = SFClipTiming.sample(anim, 10, false)
	expect(absf(p.pins[RF].x - 0.6 * 0.25) < EPS, "the leg's own inbetween mode times the swing (ease in: %.3f m)" % p.pins[RF].x)
	a.part_spacing.clear()
	a.step_mode = SFKey.StepMode.AUTO
	a.airborne = true
	p = SFClipTiming.sample(anim, 10, false)
	expect(is_zero_approx(SFFootStep.plan(a, anim.keys[1], 24).size()), "no steps out of an airborne key (a flight moves the body)")
	a.airborne = false
	(anim.keys[1] as SFKey).pose.pins[RF] = Vector3(0.05, 0, 0.1)
	p = SFClipTiming.sample(anim, 10, false)
	expect(is_zero_approx(p.pins[RF].y), "a foot that moves less than a step shuffles on the ground")
	var old := SFKey.new()
	expect(old.step_mode == SFKey.StepMode.AUTO, "keys step automatically unless told otherwise")


func _check_height_rule() -> void:
	var walk: float = SFFootStep.auto_height(0.6, 0.6)
	var run: float = SFFootStep.auto_height(0.6, 0.1)
	expect(run > walk, "the same step lifts higher when it is fast (%.2f > %.2f m)" % [run, walk])
	expect(SFFootStep.auto_height(1.0, 0.6) > walk, "a longer step lifts higher")
	expect(SFFootStep.auto_height(5.0, 0.05) <= SFStepSettings.new().max_height + EPS, "the height has a ceiling")
	expect(is_zero_approx(SFFootStep.arc(0.0, 0.4)) and is_zero_approx(SFFootStep.arc(1.0, 0.4)) and is_equal_approx(SFFootStep.arc(0.4, 0.4), 1.0), "the arc starts and ends on the ground and peaks where it should")


## Red in the editor: both feet flat in key A, the right foot 0.4 m forward in key B (hips lower). The
## inbetween on the rig lifts the right ankle and bends the knee; the left foot stays put.
func _check_workspace() -> void:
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
	ws.set_frame(0)
	rig.unpin(LF)
	rig.unpin(RF)
	rig.put_feet_flat(0.1)
	var left_a: Vector3 = rig.get_bone_transform(LF).origin
	var right_a: Vector3 = rig.get_bone_transform(RF).origin
	ws.set_key()
	ws.set_frame(12)
	rig.move_figure(Vector3(0.2, -0.1, 0))
	rig.drag_handle(RF, right_a + Vector3(0.4, 0, 0), Vector3(0, 0, 1))
	var right_b: Vector3 = rig.get_bone_transform(RF).origin
	ws.set_key()
	expect(right_b.distance_to(right_a + Vector3(0.4, 0, 0)) < 0.01, "key B has the right foot 0.4 m forward")
	ws._stepped_box.button_pressed = false
	ws.set_frame(6)
	var ankle: Vector3 = rig.get_bone_transform(RF).origin
	expect(ankle.y - right_a.y > 0.05, "half-way the right ankle is %.2f m up" % (ankle.y - right_a.y))
	expect(rig.get_bone_transform(LF).origin.distance_to(left_a) < 0.01, "the left foot stays on its spot")
	expect(ankle.x > right_a.x + 0.1 and ankle.x < right_b.x - 0.1, "and the right one is on its way (x %.2f)" % ankle.x)
	expect(absf(ankle.z - right_a.z) < 0.01, "in the side view's plane (no sideways drift, %.4f m)" % absf(ankle.z - right_a.z))
	expect(ws._step_plan.size() == 2 and ws._motion_pane.step_label.text.begins_with("Right foot steps"), "the Key tab says what the step does: %s" % ws._motion_pane.step_label.text)
	ws.set_frame(3)
	var auto_height: float = ws._step_plan[1][&"height"] if not ws._step_plan[1][&"planted"] else ws._step_plan[0][&"height"]
	ws.set_step_mode(SFKey.StepMode.CUSTOM)
	var key: SFKey = ws._clip.keys[0]
	expect(key.step_mode == SFKey.StepMode.CUSTOM and is_equal_approx(key.step_height, auto_height), "Custom starts from the automatic arc (%.2f m)" % key.step_height)
	ws.set_step_value(&"step_height", 0.3)
	ws.set_frame(6)
	var higher: float = rig.get_bone_transform(RF).origin.y - right_a.y
	expect(higher > ankle.y - right_a.y + 0.05, "a higher custom arc lifts the foot higher (%.2f m)" % higher)
	ws.set_step_mode(SFKey.StepMode.SLIDE)
	expect(absf(rig.get_bone_transform(RF).origin.y - right_a.y) < 0.01, "Slide keeps the foot on the ground")
	ws.free()
