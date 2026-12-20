extends "res://tests/sf_test_suite.gd"
## Pose workspace (#12): mouse drags in a 2D view, a drag that leaves the stage, right-click pins,
## rings in 3D that win over joints, undo/redo; the timeline under the stage (#14): keys from the
## stage, inbetweens on scrub, dragging a key, holds, playback, forces over time.
## Run: godot --headless --path . --script res://tests/test_pose_workspace.gd

var _ws: SFPoseWorkspace


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	_ws = SFPoseWorkspace.new()
	root.add_child(_ws)
	_ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	expect(_ws.get_rig() != null, "the workspace builds a rig for the first preset")
	_check_side_drag()
	_check_drag_outside()
	_check_pin_click()
	_check_ring_priority()
	_check_undo()
	_check_hips_only()
	_check_hips_rings()
	_check_rings_on_clicked_joint()
	_check_reference_photo()
	_check_timeline()
	_check_stretch_keys()
	_check_copy_paste()
	_check_mirror_keeps_weapon()
	_check_onion_skin()
	_check_limit_view()
	await _check_problems()
	await _check_scrollbar_space()
	_check_playback()
	_check_compare()
	_check_spacing_card()
	_check_exaggeration()
	_check_physics_layer()
	_check_balance_assist()
	_check_stabilise_clip()
	_check_effort_stage()
	_check_ragdoll()
	_check_body_stabiliser()
	_check_undo_on_keys()
	_check_still_keys()
	_check_lost_key_clip()
	await _check_character_switch_keeps_pose()
	_ws.free()
	finish()


func _screen(handle: StringName) -> Vector2:
	return _ws._to_screen(_ws.get_rig().get_handle_position(handle))


func _press(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, pressed: bool = true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = at
	_ws._on_stage_input(e)


func _move(from: Vector2, to: Vector2, ctrl: bool = false, shift: bool = false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.relative = to - from
	e.ctrl_pressed = ctrl
	e.shift_pressed = shift
	_ws._on_stage_input(e)


func _check_side_drag() -> void:
	_ws._set_view(SFPoseWorkspace.View.SIDE)
	var rig: SFPoseRig = _ws.get_rig()
	var knee: Vector3 = rig.get_handle_position(&"RightLowerLeg")
	var hip: Vector3 = rig.get_handle_position(&"RightUpperLeg")
	var start: Vector2 = _screen(&"RightLowerLeg")
	_press(start)
	_move(start, start + Vector2(80, -40))
	_press(start + Vector2(80, -40), MOUSE_BUTTON_LEFT, false)
	var now: Vector3 = rig.get_handle_position(&"RightLowerLeg")
	expect(now.x > knee.x + 0.1, "dragging the knee right in the side view lifts it forward")
	expect(absf(now.z - knee.z) < 1e-3 and absf(now.distance_to(hip) - knee.distance_to(hip)) < 1e-3, "depth and thigh length stay")
	expect(_screen(&"RightLowerLeg").distance_to(start + Vector2(80, -40)) < 30.0, "the knee follows the cursor's direction")


func _check_drag_outside() -> void:
	var rig: SFPoseRig = _ws.get_rig()
	var start: Vector2 = _screen(&"RightHand")
	_press(start)
	# Far outside the stage, then back; forward and up, where the elbow can bend (joint limits, #93).
	_move(start, Vector2(5000, start.y - 100))
	var after: Vector3 = rig.get_handle_position(&"RightHand")
	_move(Vector2(5000, start.y - 100), start + Vector2(40, -60))
	expect(rig.get_handle_position(&"RightHand") != after, "a drag keeps working after the cursor left the stage")
	_press(start, MOUSE_BUTTON_LEFT, false)


func _check_pin_click() -> void:
	var rig: SFPoseRig = _ws.get_rig()
	_press(_screen(&"LeftFoot"), MOUSE_BUTTON_RIGHT)
	expect(rig.is_pinned(&"LeftFoot") and _ws._pose_pane.pin_figure.is_pinned(&"LeftFoot"), "right click pins a foot and the pin figure shows it")
	var foot: Vector3 = rig.get_handle_position(&"LeftFoot")
	var hips: Vector2 = _screen(&"Hips")
	_press(hips)
	_move(hips, hips + Vector2(10, 40))
	_press(hips + Vector2(10, 40), MOUSE_BUTTON_LEFT, false)
	expect(rig.get_handle_position(&"LeftFoot").distance_to(foot) < 1e-3, "the pinned foot stays while the hips are dragged down")


func _check_ring_priority() -> void:
	_ws._set_view(SFPoseWorkspace.View.FREE_3D)
	var rig: SFPoseRig = _ws.get_rig()
	_press(Vector2(5, 5))  # click on empty space: nothing selected, no rings
	_press(Vector2(5, 5), MOUSE_BUTTON_LEFT, false)
	expect(not _ws._rings_visible(), "a click on empty space deselects")
	_press(_screen(&"RightLowerArm"))
	_press(_screen(&"RightLowerArm"), MOUSE_BUTTON_LEFT, false)
	expect(_ws._selected == &"RightLowerArm" and _ws._rings_visible(), "clicking the elbow in 3D shows rings for the forearm")
	expect(_ws._selection_label.text.contains("rings turn the right forearm"), "the status line says the rings turn the forearm (%s)" % _ws._selection_label.text)
	var pts: PackedVector2Array = _ws._ring_points(2)
	var on_ring: Vector2 = pts[8]
	expect(_ws._pick_ring(on_ring) == 2, "the Z ring is picked under the cursor")
	var before: Quaternion = rig.skeleton.get_bone_pose_rotation(rig.skeleton.find_bone(&"RightLowerArm"))
	_press(on_ring)
	_move(on_ring, on_ring + _ws._drag_ring_tangent * 40.0)
	_press(on_ring, MOUSE_BUTTON_LEFT, false)
	var after: Quaternion = rig.skeleton.get_bone_pose_rotation(rig.skeleton.find_bone(&"RightLowerArm"))
	var delta: Quaternion = before.inverse() * after
	expect(delta.get_angle() > 0.1 and absf(delta.get_axis().dot(Vector3.BACK)) > 0.999, "dragging the Z ring bends the forearm about its own Z axis (%.2f rad)" % delta.get_angle())
	expect(_ws._selected == &"RightLowerArm", "the ring drag did not select the joint behind it")


## "Moves only the hips" (#93): the pelvis goes, the chest stays; Shift flips the mode.
func _check_hips_only() -> void:
	_ws._set_view(SFPoseWorkspace.View.SIDE)
	var rig: SFPoseRig = _ws.get_rig()
	_ws.set_hips_mode(SFPoseWorkspace.HipsMode.HIPS_ONLY)
	var neck: Vector3 = rig.get_handle_position(&"Neck")
	var hips: Vector3 = rig.get_handle_position(&"Hips")
	var at: Vector2 = _screen(&"Hips")
	_press(at)
	_move(at, at + Vector2(30, 0))
	_press(at + Vector2(30, 0), MOUSE_BUTTON_LEFT, false)
	expect(rig.get_handle_position(&"Hips").x > hips.x + 0.03 and absf(rig.get_handle_position(&"Neck").x - neck.x) < 0.02, "with 'Moves only the hips' the pelvis goes forward and the chest stays")
	neck = rig.get_handle_position(&"Neck")
	at = _screen(&"Hips")
	_press(at)
	_move(at, at + Vector2(30, 0), false, true)
	_press(at + Vector2(30, 0), MOUSE_BUTTON_LEFT, false)
	expect(rig.get_handle_position(&"Neck").x > neck.x + 0.03, "Shift moves the whole figure instead")
	_ws.set_hips_mode(SFPoseWorkspace.HipsMode.WHOLE_FIGURE)


func _check_undo() -> void:
	var rig: SFPoseRig = _ws.get_rig()
	var pose: SFPose = rig.capture()
	_ws._edit(func() -> void: rig.mirror())
	_ws._undo_step()
	expect(_same(rig.capture(), pose), "undo restores the pose")
	_ws._redo_step()
	expect(not _same(rig.capture(), pose), "redo applies it again")


## #108: in Whole figure mode the hips rings turn the whole figure (no joint changes); in Hips only
## mode they tilt the pelvis.
func _check_hips_rings() -> void:
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws._selected = SFPoseRig.HIPS
	_ws.set_hips_mode(SFPoseWorkspace.HipsMode.WHOLE_FIGURE)
	var before: SFPose = rig.capture()
	_ws._ring_rotate(2, PI * 0.5)
	var after: SFPose = rig.capture()
	expect(after.bone_rotations.size() == before.bone_rotations.size() and not after.root.basis.is_equal_approx(before.root.basis), "the hips ring turns the whole figure in Whole figure mode")
	var spine: Vector3 = (rig.get_handle_position(&"Neck") - rig.get_handle_position(&"Hips")).normalized()
	expect(absf(spine.y) < 0.2, "a quarter turn lays the figure down (spine %s)" % spine)
	_ws._ring_rotate(2, -PI * 0.5)
	_ws.set_hips_mode(SFPoseWorkspace.HipsMode.HIPS_ONLY)
	var root: Transform3D = rig.capture().root
	_ws._ring_rotate(2, 0.2)
	expect(rig.capture().root.is_equal_approx(root) and rig.capture().bone_rotations.has(&"Hips"), "in Hips only mode the ring tilts the pelvis, the figure stays")
	_ws.set_hips_mode(SFPoseWorkspace.HipsMode.WHOLE_FIGURE)
	_ws._selected = &""
	rig.reset_all()
	rig.put_on_ground()


## #111: undo pressed on another key used to write the remembered pose (often the rest pose from
## before posing) into the key under the playhead. Undo goes back to the frame it was edited on.
func _check_undo_on_keys() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key()
	var rest: SFPose = _ws._capture()
	_ws._edit(func() -> void: rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.2))
	var posed: SFPose = _ws._capture()
	_ws.set_frame(11)
	var second: SFKey = _ws.set_key()
	expect(_same(second.pose, posed), "the second key keeps the pose shown without moving the figure")
	_ws._undo_step()
	expect(_ws.get_timeline().frame == 0, "undo goes back to the frame the edit was made on")
	expect(_same(_ws.get_clip().key_at(0).pose, rest), "undo restores the key it was edited on")
	expect(_same(second.pose, posed), "the key under the playhead is not overwritten by undo")
	_ws._redo_step()
	expect(_same(_ws.get_clip().key_at(0).pose, posed) and _same(second.pose, posed), "redo puts the edit back on its key")
	_ws.load_clip("res://tests/data/red_fall_v3.tres")
	expect(_ws._undo.is_empty(), "another clip starts with an empty undo history")
	_ws.new_clip()


## #111: two keys set without moving the figure play still.
func _check_still_keys() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws._edit(func() -> void: rig.rotate_bone(&"LeftUpperArm", Vector3(0, 0, 1), 0.9))
	_ws.set_frame(0)
	_ws.set_key()
	var shown: SFPose = _ws._capture()
	_ws.set_frame(11)
	_ws.set_key()
	var still: bool = true
	for f in SFClipTiming.get_length_frames(_ws.get_clip()):
		_ws.set_frame(f)
		if not _same(_ws._capture(), shown):
			still = false
	expect(still, "two keys of the same pose play without a jump")
	_ws.new_clip()


## #111: an old clip whose key lost its pose warns on that key and doesn't snap to the rest pose.
func _check_lost_key_clip() -> void:
	expect(_ws.load_clip("res://tests/data/red_fall_v3.tres"), "the #111 clip loads in the workspace")
	expect(_ws._status.text.contains("#111"), "loading says which keys lost their pose")
	_ws.analyse_motion()
	var tick: int = SFClipTiming.frame_to_tick(11, _ws.get_clip().authoring_rate)
	var warned: bool = false
	for w in _ws.get_timeline().warnings:
		if int(w[&"tick"]) == tick and String(w[&"text"]).contains("#111"):
			warned = true
	expect(warned, "the lost key has a warning on the timeline")
	_ws.set_frame(11)
	expect(_ws._capture().bone_rotations.size() > 10, "the lost key shows a pose, not the rest pose")
	_ws.set_key()
	_ws.analyse_motion()
	var still_warned: bool = false
	for w in _ws.get_timeline().warnings:
		if String(w[&"text"]).contains("#111"):
			still_warned = true
	expect(not _ws.get_clip().key_at(11).pose_lost and not still_warned, "keying the pose again clears the warning")
	_ws.new_clip()


func _check_reference_photo() -> void:
	var image := Image.create(100, 200, false, Image.FORMAT_RGBA8)
	image.fill(Color.ORANGE)
	var path: String = ProjectSettings.globalize_path("user://reference_test.png")
	image.save_png(path)
	var ref: SFPoseReference = _ws._reference
	expect(not ref.visible, "no reference photo at first")
	expect(_ws.load_reference(path) and ref.has_picture(), "a photo from disk loads as the reference")
	_ws._set_view(SFPoseWorkspace.View.SIDE)
	expect(ref.visible and ref.transform.basis.z.is_equal_approx(Vector3(0, 0, 1)), "it faces the side camera")
	ref.picture_height = 1.8
	expect(is_equal_approx(ref.pixel_size * 200.0, 1.8) and is_equal_approx(ref.transform.origin.y, 0.9), "its height is set in metres and it stands on the ground")
	expect(ref.transform.origin.z < 0.0 and not ref.no_depth_test, "behind the character by default")
	ref.in_front = true
	expect(ref.no_depth_test and is_zero_approx(ref.transform.origin.z), "in front: drawn over the character")
	ref.offset_m = Vector2(0.3, -0.1)
	expect(is_equal_approx(ref.transform.origin.x, 0.3) and is_equal_approx(ref.transform.origin.y, 0.8), "offsets move it on the view plane")
	_ws._set_view(SFPoseWorkspace.View.FRONT)
	expect(ref.transform.basis.z.is_equal_approx(Vector3(1, 0, 0)), "it turns to face the front view")
	_ws._set_view(SFPoseWorkspace.View.FREE_3D)
	expect(not ref.visible, "it hides in the 3D view")
	ref.mirrored = true
	expect(ref.flip_h, "flip mirrors it")


## A key can stretch a blade (#94); between keys the length blends.
func _check_stretch_keys() -> void:
	var red: SFCharacter = (SFData.load_resource("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter).duplicate()
	var sword: SFWeapon = (load("res://addons/stickframe/core/model/weapons/red_slab_sword.tres") as SFWeapon).duplicate()
	var zone := SFWeaponStretch.new()
	zone.name = "Blade"
	zone.from = 0.3
	zone.to = 0.8
	zone.min_length = 0.3
	zone.max_length = 1.5
	sword.stretches = [zone]
	red.right_hand = sword
	_ws.set_character(red)
	_ws.new_clip()
	expect(_ws._pose_pane.stretch_sliders.has([&"RightHand", "Blade"]), "the weapon panel has a length slider for the blade")
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(12)
	var slider: HSlider = _ws._pose_pane.stretch_sliders[[&"RightHand", "Blade"]][0]
	slider.value = 1.1
	_ws.set_key()
	var model: Node3D = _ws._stickman.get_model()
	expect(is_equal_approx(_ws._grips.get_length(&"RightHand", "Blade"), 1.1), "the slider stretches the blade on this key")
	var heavy: float = model.get_meta(&"weapon_mass")[&"RightHand"]
	_ws.set_frame(6)
	expect(absf(_ws._grips.get_length(&"RightHand", "Blade") - 0.8) < 0.01, "halfway between the keys the blade is halfway (%.3f)" % _ws._grips.get_length(&"RightHand", "Blade"))
	expect(absf(float(slider.value) - _ws._grips.get_length(&"RightHand", "Blade")) < 0.01, "the slider follows the frame")
	_ws.set_frame(0)
	expect(is_equal_approx(_ws._grips.get_length(&"RightHand", "Blade"), 0.5), "the first key keeps the drawn blade")
	expect(float(model.get_meta(&"weapon_mass")[&"RightHand"]) < heavy - 0.5 and _ws._statics.weapon_mass[&"RightHand"] < heavy - 0.5, "and its lighter weight (statics too)")


func _check_character_switch_keeps_pose() -> void:
	var rig: SFPoseRig = _ws.get_rig()
	var pose: SFPose = rig.capture()
	_ws._character_list.select(1)
	_ws._on_character_selected(1)
	await process_frame
	expect(_ws.get_rig() != null and _ws.get_rig() != rig, "switching the character builds a new rig")
	var carried: SFPose = _ws.get_rig().capture()
	var same_rotations: bool = true
	for bone in pose.bone_rotations:
		if absf(carried.bone_rotations.get(bone, Quaternion.IDENTITY).dot(pose.bone_rotations[bone])) < 0.999:
			same_rotations = false
	expect(same_rotations or not carried.pins.is_empty(), "the pose carries over to the other character")


## #13: Ctrl+C / Ctrl+V copy a pose to another key; undo brings the key's old pose back.
func _check_copy_paste() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws._edit(func() -> void: rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.0))
	_ws.set_key()
	var posed: SFPose = _ws._capture()
	var ctrl_c := InputEventKey.new()
	ctrl_c.keycode = KEY_C
	ctrl_c.ctrl_pressed = true
	ctrl_c.pressed = true
	_ws._on_key(ctrl_c)
	expect(_ws.has_copied_pose(), "Ctrl+C copies the pose")
	_ws.set_frame(10)
	_ws._edit(func() -> void: rig.reset_all())
	var target: SFKey = _ws.set_key()
	var rest: SFPose = _ws._capture()
	var ctrl_v := ctrl_c.duplicate() as InputEventKey
	ctrl_v.keycode = KEY_V
	_ws._on_key(ctrl_v)
	expect(_same(target.pose, posed), "Ctrl+V puts the copied pose on the key under the playhead")
	expect(_same(_ws._capture(), posed), "and on the stage")
	_ws._undo_step()
	expect(_same(target.pose, rest), "undo brings the key's old pose back")
	_ws.new_clip()


## #13: mirror swaps left and right, but the sword stays in red's right hand.
func _check_mirror_keeps_weapon() -> void:
	var rig: SFPoseRig = _ws.get_rig()
	expect(_ws._grips != null and Array(_ws._grips.get_hands()) == [&"RightHand"], "red holds his sword in the right hand")
	rig.reset_all()
	rig.put_on_ground()
	_ws._edit(func() -> void: rig.rotate_bone(&"LeftUpperArm", Vector3(0, 0, 1), 1.1))
	var before: SFPose = _ws._capture()
	_ws.mirror_pose()
	var after: SFPose = _ws._capture()
	var left: Quaternion = before.bone_rotations.get(&"LeftUpperArm", Quaternion.IDENTITY)
	var right: Quaternion = after.bone_rotations.get(&"RightUpperArm", Quaternion.IDENTITY)
	expect(right.is_equal_approx(SFPoseRig._mirror_q(left)), "the right arm takes the left arm's mirrored turn")
	expect(Array(_ws._grips.get_hands()) == [&"RightHand"] and not _ws._handles().has(&"LeftHandWeapon"), "the sword stays in the right hand")
	var hand: Vector3 = rig.get_handle_position(&"RightHand")
	expect(_ws._handle_pos(&"RightHandWeapon").distance_to(hand) < 2.0 and _ws._grips.get_rotation(&"RightHand").is_equal_approx(before.grip_rotations.get(&"RightHand", Quaternion.IDENTITY)), "and keeps its grip in that hand")
	_ws.mirror_pose()
	expect(_same(_ws._capture(), before), "mirroring twice gives the pose back")


## #13: onion skin shows the frames before (red) and after (green), fading with distance.
func _check_onion_skin() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	var first: SFKey = _ws.set_key()
	first.hold = 1
	_ws.set_frame(12)
	_ws._edit(func() -> void: rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.4))
	_ws.set_key()
	_ws.set_frame(6)
	var shown: SFPose = _ws._capture()
	_ws.set_onion_frames(3, 2)
	expect(_ws.get_onion().is_empty(), "onion skin is off until switched on")
	_ws.set_onion(true)
	var ghosts: Array[Dictionary] = _ws.get_onion()
	var frames: Array = ghosts.map(func(g: Dictionary) -> int: return g[&"frame"])
	expect(frames == [5, 4, 3, 7, 8], "three frames before and two after (%s)" % str(frames))
	expect(_same(_ws._capture(), shown), "the stage still shows the playhead's pose")
	var c0: Color = ghosts[0][&"colour"]
	var c2: Color = ghosts[2][&"colour"]
	var c3: Color = ghosts[3][&"colour"]
	expect(c0.r > c0.g and c3.g > c3.r, "before is red, after is green")
	expect(c0.a > c2.a, "farther frames are fainter")
	var lines0: PackedVector3Array = ghosts[0][&"lines"]
	var lines4: PackedVector3Array = ghosts[4][&"lines"]
	expect(lines0.size() > 20 and lines0 != lines4, "each ghost has the figure's bones, posed at its own frame")
	_ws.set_frame(1)
	expect(_ws.get_onion().map(func(g: Dictionary) -> int: return g[&"frame"]) == [0, 2, 3], "no ghosts before the first frame")
	_ws.set_onion_frames(MAX_ONION_TEST, 0)
	expect(_ws._onion_before == SFPoseWorkspace.MAX_ONION, "onion skin goes up to 12 frames")
	_ws.set_onion(false)
	expect(_ws.get_onion().is_empty(), "switching it off clears the ghosts")
	_ws.new_clip()


const MAX_ONION_TEST: int = 40


## #16: playback shows the bake's ticks at game speed (or slower), loops a range or stops, and
## steps by game tick.
func _check_playback() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key().hold = 2
	_ws.set_frame(12)
	_ws._edit(func() -> void: rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.2))
	_ws.set_key()
	var clip: SFAnimation = _ws.get_clip()
	var ticks: int = SFClipTiming.get_length_ticks(clip)
	_ws.set_frame(0)
	_ws.set_loop(false)
	_ws.set_play_speed(1.0)
	_ws.play()
	var same: bool = true
	for t in range(1, ticks):
		_ws._process(SFClock.FIXED_STEP)
		var baked: int = floori(SFClipTiming.tick_to_frame(t, clip.authoring_rate) + 1e-6)
		same = same and _ws.shown_tick() == t and _ws.get_timeline().frame == baked
	expect(same, "every playback tick shows the frame the bake draws on that tick")
	_ws._process(SFClock.FIXED_STEP * 5.0)
	expect(not _ws.is_playing() and _ws.shown_tick() == ticks - 1, "with loop off it stops on the last tick")
	_ws.set_frame(0)
	_ws.set_play_speed(0.5)
	_ws.play()
	_ws._process(SFClock.FIXED_STEP)
	var half: int = _ws.shown_tick()
	_ws._process(SFClock.FIXED_STEP)
	expect(half == 0 and _ws.shown_tick() == 1, "at half speed a tick takes two game ticks of time")
	_ws.stop()
	_ws.set_play_speed(1.0)
	_ws.set_loop(true)
	_ws.set_loop_range(4, 7)
	_ws.set_frame(0)
	_ws.play()
	var first: int = SFClipTiming.frame_to_tick(4, clip.authoring_rate)
	var end: int = SFClipTiming.frame_to_tick(8, clip.authoring_rate)
	var inside: bool = true
	for t in 40:
		_ws._process(SFClock.FIXED_STEP)
		inside = inside and _ws.shown_tick() >= first and _ws.shown_tick() < end
	expect(inside and _ws.is_playing(), "a loop range plays only its frames, over and over")
	expect(_ws.get_timeline().loop_range == Vector2i(4, 7), "the range is drawn on the timeline")
	_ws.stop()
	_ws.set_loop_range(-1, -1)
	_ws.set_frame(3)
	var alt := InputEventKey.new()
	alt.keycode = KEY_RIGHT
	alt.alt_pressed = true
	alt.pressed = true
	var before: int = _ws.shown_tick()
	_ws._on_timeline_key(alt)
	expect(_ws.shown_tick() == before + 1 and _ws._frame_info.text.contains("tick %d" % (before + 1)), "Alt+Right steps one game tick")
	_ws._stepped_box.button_pressed = false
	_ws.set_frame(5)
	var a: SFPose = _ws._capture()
	_ws.step_tick(1)
	expect(not _same(_ws._capture(), a), "between frames the smooth motion moves on every tick")
	_ws._stepped_box.button_pressed = true
	_ws.new_clip()


## #15: the spacing card shows the transition's chart; presets and dragged ticks become the key's chart.
func _check_spacing_card() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	var a: SFKey = _ws.set_key()
	a.hold = 2
	_ws.set_frame(8)
	_ws._edit(func() -> void: rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.0))
	_ws.set_key()
	_ws.set_frame(0)
	var card: SFSpacingCard = _ws._timing_pane.spacing_card
	expect(card.chart_line.chart.size() == 3 and card.chart_line.editable, "the card shows the three drawn inbetweens on 2s")
	card.pick_preset(SFSpacing.FAVOUR_END, 3)
	expect(a.spacing == SFEasing.CHART and a.spacing_chart == SFSpacing.halves(SFSpacing.FAVOUR_END, 3, 3), "a preset becomes the key's chart")
	expect(_ws._timing_pane.ease_whole.selected == SFEasing.MODES.size(), "the whole-pose list says it follows the chart")
	card.chart_line.drag_tick(0, 0.1)
	expect(is_equal_approx(a.spacing_chart[0], 0.1), "dragging a tick moves that drawing")
	card.chart_line.drag_tick(1, 0.95)
	expect(a.spacing_chart[1] <= a.spacing_chart[2] + 1e-6, "a tick can't pass its neighbour")
	_ws.set_spacing(&"", SFEasing.SMOOTH)
	expect(card.chart_line.chart.size() == 3 and card.chart_line.chart[0] < 0.2, "a mode shows its own chart (smooth starts slow)")
	# #196: a body part's own mode is picked on the figure.
	_ws._timing_pane.part_figure.pick(&"left_leg")
	SFUiKit.segment_buttons(_ws._timing_pane.part_strip)[1 + SFEasing.MODES.find(SFEasing.EASE_IN)].pressed.emit()
	expect(a.part_spacing.get(&"left_leg", &"") == SFEasing.EASE_IN, "picking the left leg and Ease in gives it its own mode")
	expect(_ws._timing_pane.part_figure.is_marked(&"left_leg") and not _ws._timing_pane.part_figure.is_marked(&"right_arm"), "the figure marks the leg as having its own mode")
	expect(_ws._timing_pane.parts_card.get_summary() == "1 with their own", "the folded card says one part has its own mode")
	SFUiKit.segment_buttons(_ws._timing_pane.part_strip)[0].pressed.emit()
	expect(not a.part_spacing.has(&"left_leg") or a.part_spacing[&"left_leg"] == &"", "Like pose takes the own mode away")
	_ws.set_frame(8)
	expect(not card.chart_line.editable, "the last key has no transition to chart")
	_ws.new_clip()


## #21: the physics layer on the stage: off it shows the keys exactly, on it the arm trails and the
## pelvis balances; Key and edits work on the keyed pose, never on the physics on top.
func _check_physics_layer() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(4)
	_ws._edit(func() -> void:
		rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.6)
		rig.rotate_bone(&"Spine", Vector3(0, 0, 1), -0.5))
	_ws.set_key()
	_ws.set_frame(16)
	_ws.set_key()
	var clip: SFAnimation = _ws.get_clip()
	_ws.set_frame(6)
	var keyed: Quaternion = rig.capture().bone_rotations.get(&"RightUpperArm", Quaternion.IDENTITY)
	var card: SFPhysicsCard = _ws._physics_pane.physics_card
	expect(clip.physics == null and is_zero_approx(card.blend_slider.value) and not card.share_sliders[SFPhysicsLayer.PART_ARMS].editable, "a new clip has no physics: the card shows 0 % and its parts are off")
	_ws.set_frame(0)
	card.blend_slider.value = 1.0
	expect(clip.physics != null and clip.physics.has_point(0) and is_equal_approx(clip.physics.blend_at(10), 1.0), "the blend slider puts a 100 % point on the playhead's frame")
	_ws.set_frame(6)
	var shown: Quaternion = rig.capture().bone_rotations.get(&"RightUpperArm", Quaternion.IDENTITY)
	var lag: float = rad_to_deg(shown.angle_to(keyed))
	expect(lag > 3.0 and _ws._physics_shown, "two frames after the arm stops it still trails the key (%.1f deg)" % lag)
	var tail: StringName = &"RightUpperArm"
	var key: SFKey = _ws.set_key()
	expect(key.pose.bone_rotations.get(tail, Quaternion.IDENTITY).angle_to(keyed) < 1e-3, "Key between keys keeps the keyed pose, not the physics on top")
	_ws.delete_key()
	_ws.set_frame(6)
	_ws._edit(func() -> void: pass)
	expect(rig.capture().bone_rotations.get(tail, Quaternion.IDENTITY).angle_to(keyed) < 1e-3 and not _ws._physics_shown, "an edit starts from the keyed pose")
	_ws.set_frame(6)
	_ws.set_physics_part(SFPhysicsLayer.PART_ARMS, 0.0, 3.0, 0.35)
	_ws.set_physics_part(SFPhysicsLayer.PART_SPINE, 0.0, 2.5, 0.45)
	expect(rig.capture().bone_rotations.get(tail, Quaternion.IDENTITY).angle_to(keyed) < 1e-3, "arms share 0: the arm is on its key")
	_ws.set_frame(0)
	card.blend_slider.value = 0.0
	_ws.set_frame(6)
	expect(not _ws._physics_shown, "blend 0 %: the figure shows the keys")
	_ws.set_frame(0)
	_ws.remove_physics_point()
	expect(clip.physics.blend_points.is_empty(), "the point can be removed")
	# #53: the weapon arm row and the anime cheat between the keys around the playhead.
	expect(card.share_sliders.has(SFPhysicsLayer.PART_WEAPON), "the card has a Weapon row")
	_ws.set_weapon_pull(0.5)
	expect(is_equal_approx(clip.physics.weapon_pull, 0.5) and is_equal_approx(card.pull_slider.value, 0.5), "Swing pulls body sets the layer's pull")
	_ws.set_weapon_strength_limit(false)
	expect(not clip.physics.weapon_strength_limit and not card.strength_toggle.button_pressed, "Wrist strength can be switched off")
	_ws.set_weapon_strength_limit(true)
	_ws.set_weapon_floor(false, 0.5)
	expect(not clip.physics.weapon_hits_floor and is_equal_approx(clip.physics.blade_bounce, 0.5) and not card.floor_toggle.button_pressed, "Floor stops weapon and its bounce are set from the card")
	_ws.set_weapon_floor(true, 0.3)
	# A wall placed as a plane contact counts as a surface for the weapon (#53).
	var wall := SFContact.make(SFContact.Kind.PLANE, Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90.0)), Vector3(1.0, 1.0, 0)), "wall", Vector2(2.0, 2.0))
	clip.contacts.append(wall)
	var n: Vector3 = wall.normal_at(Vector3.ZERO)
	var clearance := func(p: Vector3) -> float: return SFPhysicsRunner.plane_clearance(clip, p, _ws.settings.surface_depth)
	expect(is_equal_approx(clearance.call(Vector3(1.0, 1.0, 0) + n * 0.1), 0.1) and is_equal_approx(clearance.call(Vector3(1.0, 1.0, 0) - n * 0.05), -0.05), "a point 10 cm in front of the wall is clear, 5 cm behind it is inside")
	expect(clearance.call(Vector3(1.0, 1.0, 0) - n * 0.5) == INF and clearance.call(Vector3(1.0, 3.5, 0) + n * 0.05) == INF, "past the wall's depth or beside it, the wall doesn't count")
	clip.contacts.erase(wall)
	expect(_ws._physics_pass == null or _ws._physics_pass.weapon_strength.get(&"Hand", 0.0) > 0.0 or _ws._statics.weapon_mass.is_empty(), "the pass gets the wrist's strength")
	_ws.set_frame(6)
	var range_frames: Vector2 = _ws.add_strength_cheat()
	expect(range_frames == Vector2(4, 16) and card.cheat_button.disabled, "Allow here covers the keys around the playhead (%s)" % range_frames)
	_ws.remove_strength_cheat()
	expect(clip.physics.strength_cheats.is_empty() and not card.cheat_button.disabled, "and can be removed")
	# The pelvis's measure: on one foot with the other leg raised, the centre of mass is outside.
	rig.reset_all()
	rig.put_on_ground()
	rig.rotate_bone(&"RightUpperLeg", Vector3(0, 0, 1), 1.2)
	var statics: SFPoseStatics = _ws._statics
	var before: Vector3 = statics.get_com()
	var hips: Vector3 = rig.get_bone_transform(SFPoseRig.HIPS).origin
	var off: float = statics.get_balance_margin()
	var measured: Dictionary = statics.balance_shift(0.02)
	var shift: Vector3 = measured.get(&"shift", Vector3.ZERO)
	expect(statics.get_balance_margin() < 0.0 and shift.length() > 0.05 and measured[&"pins"].size() == 1, "balance asks the hips over the standing foot (%.3f m, margin %.3f)" % [shift.length(), statics.get_balance_margin()])
	expect(statics.get_com().is_equal_approx(before) and rig.get_bone_transform(SFPoseRig.HIPS).origin.is_equal_approx(hips), "measuring leaves the pose as it was")
	rig.pin(&"LeftFoot")
	rig.move_figure(shift)
	expect(statics.get_balance_margin() > off + 0.07, "and moving them by it brings the centre of mass towards the foot, as far as the hip limits allow (%.3f -> %.3f)" % [off, statics.get_balance_margin()])
	_ws.new_clip()


## #54: the effort stage turns the weapon arm until no joint is over its strength, keeping balance;
## Stabilise clip also corrects balanced frames that are too heavy to hold.
func _check_effort_stage() -> void:
	var statics: SFPoseStatics = _ws._statics
	if statics.weapon_mass.is_empty():
		expect(false, "the default character holds a weapon")
		return
	var hand: StringName = statics.weapon_mass.keys()[0]
	var arm: StringName = SFPoseRig.LIMBS[hand][0]
	var strength: float = statics.tuning.strength_multiplier
	statics.tuning.strength_multiplier = 0.8
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws._edit(func() -> void: rig.rotate_bone(arm, Vector3(0, 0, 1), 1.57))
	var before: float = statics.get_max_effort()
	expect(before > 1.0 and statics.get_balance_margin() > 0.0, "a weak fighter holding the weapon straight out: balanced but over strength (%.0f %%)" % (before * 100.0))
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(8)
	_ws.set_key()
	var result: Dictionary = _ws.suggest_balance()
	var after: float = result.get(&"max_effort", INF)
	expect((result.get(&"used", []) as Array).has("effort") and after < before - 0.1 and result.get(&"balanced", false), "Suggest turns the weapon arm in: less effort (%.0f %% -> %.0f %%), still balanced" % [before * 100.0, after * 100.0])
	var stab: Dictionary = _ws.stabilise_clip()
	expect((stab[&"corrected"] as Array).size() >= 2, "Stabilise clip corrects the heavy frames too (%s)" % [stab[&"corrected"]])
	expect((stab[&"second_hand"] as Array).is_empty(), "no second hand needed when the arm can manage")
	statics.tuning.strength_multiplier = 0.25
	stab = _ws.stabilise_clip()
	expect(not (stab[&"second_hand"] as Array).is_empty() and _ws._stabilise_note.contains("second hand"), "far too weak: the second hand on the grip is proposed (%s)" % [stab[&"second_hand"]])
	statics.tuning.strength_multiplier = strength
	_ws.new_clip()


## #54: Stabilise clip balances every standing frame that falls, keeps hand-made corrections, and
## its own are replaced by a new run or removed.
func _check_stabilise_clip() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	var statics: SFPoseStatics = _ws._statics
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(4)
	_ws._edit(func() -> void: rig.rotate_bone(&"RightUpperLeg", Vector3(0, 0, 1), 1.2))
	_ws.set_key()
	_ws.set_frame(16)
	_ws.set_key()
	var clip: SFAnimation = _ws.get_clip()
	_ws.set_frame(10)
	_ws.suggest_balance()
	var manual: SFBalanceAssist = _ws.apply_balance_assist()
	var result: Dictionary = _ws.stabilise_clip()
	var corrected: Array = result[&"corrected"]
	expect(corrected.size() >= 3 and corrected.has(SFClipTiming.get_length_frames(clip)) and not corrected.has(0) and not corrected.has(10), "corrections on the standing one-foot frames, none where it is balanced or already corrected (%s)" % [corrected])
	var all: Array = corrected.duplicate()
	all.append(10)
	all.sort()
	var gaps_ok: bool = true
	for i in range(1, all.size()):
		gaps_ok = gaps_ok and all[i] - all[i - 1] <= _ws.settings.stabilise_spacing
	expect(gaps_ok, "one every %d frames" % _ws.settings.stabilise_spacing)
	expect(clip.physics.assists.has(manual) and clip.physics.assists.size() == corrected.size() + 1, "the hand-made correction stays")
	_ws.set_frame(14)
	var margin: float = statics.get_balance_margin()
	expect(margin > -0.01, "between corrections the shown figure stands balanced (%.3f)" % margin)
	expect(clip.keys[2].pose.bone_rotations.get(&"RightUpperLeg", Quaternion.IDENTITY).get_angle() > 1.0, "the keys are not changed")
	var again: Dictionary = _ws.stabilise_clip()
	expect((again[&"corrected"] as Array).size() == corrected.size() and clip.physics.assists.size() == corrected.size() + 1, "a second run replaces its own corrections")
	expect(not _ws._physics_pane.physics_card._stabilise_clear.disabled, "the card can remove them")
	_ws.clear_stabilise()
	expect(clip.physics.assists.size() == 1 and clip.physics.assists[0] == manual, "removing keeps only the hand-made one")
	# Frames no correction can balance become step proposals on the timeline: one marker per
	# stretch, named after the foot farther from the centre of mass. (The solver balances every
	# test pose we tried by itself, so the frames are given here.)
	var other := SFMarker.new()
	other.kind = &"apex"
	clip.markers.append(other)
	var poses: Array[SFPose] = []
	for f in SFClipTiming.get_length_frames(clip) + 1:
		poses.append(SFClipTiming.sample(clip, float(f), false, rig.skeleton))
	_ws._mark_steps([2, 3, 4, 9], poses, 2)
	var steps: Array = []
	for m in clip.markers:
		if SFPoseWorkspace.STEP_MARKERS.has(m.kind):
			steps.append(m)
	expect(steps.size() == 2 and steps[0].frame == 2 and steps[0].end_frame == 4 and steps[1].frame == 9 and steps[1].end_frame == -1 and clip.markers.has(other), "step proposals: one marker per stretch, other markers stay")
	expect(steps[1].kind == &"step_right", "on one foot (the right leg raised) the raised foot comes down")
	_ws._mark_steps([7], poses, 2, {7: Vector3(0.6, 0, 0.1)})
	var spot: SFMarker = null
	for m in clip.markers:
		if SFPoseWorkspace.STEP_MARKERS.has(m.kind):
			spot = m
	expect(spot != null and spot.position.is_equal_approx(Vector3(0.6, 0, 0.1)), "the step marker keeps where the foot should land")
	_ws._mark_steps([5], poses, 2)
	# A fast lean forward with the feet planted: the capture point runs out of the feet, a step.
	_ws.new_clip()
	rig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(2)
	_ws._edit(func() -> void:
		for b in [&"Spine", &"Chest", &"UpperChest"]:
			rig.rotate_bone(b, Vector3(0, 0, 1), -0.5)
		rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.5)
		rig.rotate_bone(&"LeftUpperArm", Vector3(0, 0, 1), 1.5))
	_ws.set_key()
	clip = _ws.get_clip()
	var lunge: Dictionary = _ws.stabilise_clip()
	var falling: Array = lunge.get(&"falling", [])
	var mark: SFMarker = null
	for m in clip.markers:
		if SFPoseWorkspace.STEP_MARKERS.has(m.kind):
			mark = m
	expect(not falling.is_empty() and mark != null and mark.position.x > 0.2, "a fast lean: the capture point leaves the feet, a step is proposed ahead (%s, x %.2f)" % [falling, mark.position.x if mark != null else 0.0])
	# Key the step: the named foot lands on the ring, the other stays.
	if mark != null:
		var foot: StringName = &"LeftFoot" if mark.kind == SFPoseWorkspace.STEP_MARKERS[0] else &"RightFoot"
		var other_foot: StringName = &"RightFoot" if foot == &"LeftFoot" else &"LeftFoot"
		var spot_at: Vector3 = mark.position
		_ws.set_frame(mark.frame)
		var stays: Vector3 = rig.get_bone_transform(other_foot).origin
		expect(not _ws._physics_pane.physics_card.step_button.disabled, "Key the step is offered on the marker")
		var stepped: SFKey = _ws.key_step()
		var landed: Vector3 = rig.get_bone_transform(foot).origin
		expect(stepped != null and Vector2(landed.x - spot_at.x, landed.z - spot_at.z).length() < 0.1 and _ws.step_marker_at(mark.frame) == null, "Key the step keys the foot on its ring (%.2f m off) and takes the marker away" % Vector2(landed.x - spot_at.x, landed.z - spot_at.z).length())
		expect(rig.get_bone_transform(other_foot).origin.distance_to(stays) < 0.02, "the other foot stays where it stands")
	clip.markers.clear()
	var other2 := SFMarker.new()
	other2.kind = &"apex"
	clip.markers.append(other2)
	_ws._mark_steps([1], poses, 2)
	other = other2
	var count: int = 0
	for m in clip.markers:
		if SFPoseWorkspace.STEP_MARKERS.has(m.kind):
			count += 1
	expect(count == 1, "a new run replaces them")
	_ws.clear_stabilise()
	expect(clip.markers.size() == 1 and clip.markers[0] == other, "removing takes the step markers away too")
	_ws.new_clip()


## #20: the balance assist suggests a balanced ghost of a pose on one foot, Apply keeps it in the
## physics layer around its frame, the keys never change.
func _check_balance_assist() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	var statics: SFPoseStatics = _ws._statics
	rig.reset_all()
	rig.put_on_ground()
	rig.rotate_bone(&"RightUpperLeg", Vector3(0, 0, 1), 1.2)
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(12)
	_ws.set_key()
	var clip: SFAnimation = _ws.get_clip()
	var key_pose: Dictionary = clip.keys[0].pose.bone_rotations.duplicate()
	_ws.set_frame(6)
	var off: float = statics.get_balance_margin()
	expect(off < -0.05, "on one foot the pose falls (%.3f)" % off)
	var result: Dictionary = _ws.suggest_balance()
	expect(result.get(&"balanced", false) and not _ws._assist_lines.is_empty(), "Suggest finds a balanced pose and draws it as a ghost (%s)" % str(result.get(&"used", [])))
	expect((result.get(&"used", []) as Array).has("free_leg") or (result.get(&"used", []) as Array).has("torso"), "the free leg or the torso counter the weight")
	expect(absf(statics.get_balance_margin() - off) < 1e-4, "the figure still shows the keys")
	expect(not _ws._physics_pane.physics_card.apply_button.disabled and _ws._physics_pane.physics_card._assist_note.text.begins_with("Balanced by"), "the card offers Apply and says what changed (%s)" % _ws._physics_pane.physics_card._assist_note.text)
	var assist: SFBalanceAssist = _ws.apply_balance_assist()
	expect(assist != null and clip.physics.assist_at(6) == assist and _ws._assist_lines.is_empty(), "Apply keeps the correction on the frame and the ghost goes")
	expect(statics.get_balance_margin() >= -0.005, "the frame now shows the balanced pose (%.3f)" % statics.get_balance_margin())
	expect(clip.keys[0].pose.bone_rotations == key_pose and clip.keys.size() == 2, "the keys are unchanged")
	_ws.set_frame(4)
	var fading: float = statics.get_balance_margin()
	expect(fading > off + 0.01 and fading < statics.get_balance_margin() + 1.0, "it fades in before its frame (%.3f)" % fading)
	_ws.set_frame(12)
	expect(absf(statics.get_balance_margin() - off) < 1e-3, "and is gone past the fade")
	_ws.set_frame(6)
	_ws.set_balance_assist_amount(0.0)
	expect(absf(statics.get_balance_margin() - off) < 1e-3, "amount 0: the keys")
	_ws.remove_balance_assist()
	expect(clip.physics.assists.is_empty(), "the correction can be removed")
	_ws.new_clip()


## #22: the ragdoll takes the body over from a frame (MuJoCo), deterministic per seed, a hit pushes
## it, and the result bakes into keys.
func _check_ragdoll() -> void:
	if not SFRagdoll.is_available():
		expect(false, "MuJoCo is registered for the ragdoll (build native/stickframe_mujoco)")
		return
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(12)
	_ws.set_key()
	var clip: SFAnimation = _ws.get_clip()
	var keyed_hips: Vector3 = rig.get_bone_transform(SFPoseRig.HIPS).origin
	_ws.set_frame(2)
	_ws.set_ragdoll(true)
	expect(clip.ragdoll != null and clip.ragdoll.enabled and clip.ragdoll.start_frame == 2, "the switch hands the body over from the playhead's frame")
	_ws.set_frame(2)
	expect(rig.get_bone_transform(SFPoseRig.HIPS).origin.distance_to(keyed_hips) < 0.01, "on its first frame the body is where the keys put it")
	_ws.set_frame(12)
	var limp: Vector3 = rig.get_bone_transform(SFPoseRig.HIPS).origin
	expect(limp.y < keyed_hips.y - 0.05 and _ws._physics_shown, "ten frames later it has sagged (hips %.2f -> %.2f m)" % [keyed_hips.y, limp.y])
	var first: Array[SFPose] = _ws._ragdoll_frames.duplicate()
	_ws.run_ragdoll()
	expect(_ws._ragdoll_frames.size() == first.size() and _ws._ragdoll_frames[-1].root.is_equal_approx(first[-1].root), "a second run gives the same frames")
	_ws.set_ragdoll_setting(&"seed", 7)
	_ws.set_frame(12)
	expect(not _ws._ragdoll_frames[-1].root.is_equal_approx(first[-1].root), "another seed falls a little differently")
	_ws.set_ragdoll_setting(&"seed", 1)
	_ws.set_ragdoll_setting(&"hit_angle", 180.0)
	_ws.set_ragdoll_setting(&"hit_force", 4000.0)
	_ws.set_frame(12)
	var hit: Vector3 = rig.get_bone_transform(SFPoseRig.HIPS).origin
	expect(hit.x < limp.x - 0.1, "a hit from the front throws it back (x %.2f vs %.2f)" % [hit.x, limp.x])
	var shown: SFPose = rig.capture()
	var count: int = _ws.bake_ragdoll(true)
	expect(count == clip.ragdoll.length_frames + 1 and not clip.ragdoll.enabled, "Bake writes every simulated frame as a key and switches the ragdoll off (%d)" % count)
	expect(clip.key_at(12) != null and clip.key_at(12).pose.root.origin.distance_to(shown.root.origin) < 1e-3, "the baked key holds the pose that was shown")
	_check_ragdoll_body(rig)
	_ws.new_clip()


## #54: the MuJoCo stabiliser on the real body plays the clip balanced (legs, hips, steps from the
## controller), marks its steps, and bakes into keys.
func _check_body_stabiliser() -> void:
	if not SFBodyStabiliseTool.is_available():
		expect(false, "MuJoCo is registered for the body stabiliser (build native/stickframe_mujoco)")
		return
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key()
	_ws.set_frame(24)
	_ws.set_key()
	var clip: SFAnimation = _ws.get_clip()
	var keyed_foot: Vector3 = rig.get_bone_transform(&"LeftFoot").origin
	_ws.set_body_stabiliser(true)
	expect(_ws._body_tool.is_on() and not _ws._body_tool.frames.is_empty(), "the switch runs the clip on the body (%d ticks)" % _ws._body_tool.frames.size())
	_ws.set_frame(20)
	var shown: Vector3 = rig.get_bone_transform(&"LeftFoot").origin
	expect(_ws._physics_shown and shown.distance_to(keyed_foot) < 0.05 and absf(shown.y - keyed_foot.y) < 0.01, "standing still: the body keeps its feet where the keys put them (%.3f m)" % shown.distance_to(keyed_foot))
	expect(_ws._body_tool.note.begins_with("Balanced without a step"), "standing still needs no step (%s)" % _ws._body_tool.note)
	var first: Array[SFPose] = _ws._body_tool.frames.duplicate()
	_ws._body_tool.run()
	expect(_ws._body_tool.frames[-1].root.is_equal_approx(first[-1].root), "a second run gives the same frames")
	# Bend far forward with both arms out on the last key: the body has to step.
	_ws.set_body_stabiliser(false)
	_ws.set_frame(24)
	var key: SFKey = clip.key_at(24)
	key.pose.bone_rotations[&"Spine"] = Quaternion(Vector3(0, 0, -1), deg_to_rad(35.0))
	key.pose.bone_rotations[&"Chest"] = Quaternion(Vector3(0, 0, -1), deg_to_rad(35.0))
	for side in ["Left", "Right"]:
		key.pose.bone_rotations[StringName(side + "UpperArm")] = Quaternion(Vector3(0, 0, 1), deg_to_rad(90.0))
	_ws._clip_changed()
	_ws.set_body_stabiliser(true)
	var steps: int = 0
	for m in clip.markers:
		if m != null and SFPoseWorkspace.STEP_MARKERS.has(m.kind):
			steps += 1
	print("     body stabiliser, bend forward: %s" % _ws._body_tool.note)
	expect(steps >= 1 and _ws._body_tool.note.begins_with("Steps:"), "bent far forward: the body steps and the step is marked on the timeline (%d)" % steps)
	var frames: int = SFClipTiming.get_length_frames(clip) + 1
	var count: int = _ws.bake_body_stabiliser(true)
	expect(count == frames and not _ws._body_tool.is_on(), "Bake writes every frame as a key and switches it off (%d)" % count)
	_ws.new_clip()
	expect(not _ws._body_tool.is_on(), "a new clip starts with the stabiliser off")


## Ragdoll body: narrow joints are three hinges inside the rig's limits (twist too), poses go in and
## come out unchanged, and the body collides with itself except where parts touch at rest.
func _check_ragdoll_body(rig: SFPoseRig) -> void:
	rig.reset_all()
	rig.put_on_ground()
	var settings := SFRagdollSettings.new()
	settings.jitter = 0.0
	var sim := SFRagdoll.new(settings)
	expect(sim.build(rig, _ws._statics), "the body builds (%s)" % sim.get_last_error())
	var xml: String = sim.build_xml(rig, _ws._statics)
	expect(xml.contains('name="Spine_twist"') and xml.contains('name="RightHand_side"') and xml.contains('name="RightUpperArm" type="ball"'), "spine and wrist are bend/side/twist hinges, the shoulder stays a ball")
	expect(xml.contains('conaffinity="3"') and xml.contains('<exclude body1="Hips" body2="Spine"/>') and not xml.contains('body1="LeftHand" body2="RightHand"'), "self-collision: on, except close parts")
	var held: bool = not _ws._statics.weapon_mass.is_empty()
	expect(not held or (xml.contains('Weapon" type="capsule"') and xml.contains('contype="4" conaffinity="2"')), "the held weapon is a capsule on its hand that hits the floor only")
	settings.keep_weapon = false
	expect(not SFRagdoll.new(settings).build_xml(rig, _ws._statics).contains('Weapon" type="capsule"'), "without the weapon there is no weapon capsule")
	settings.keep_weapon = true
	settings.self_collision = false
	expect(not SFRagdoll.new(settings).build_xml(rig, _ws._statics).contains("<exclude"), "switched off: only the floor collides")
	settings.self_collision = true
	sim.build(rig, _ws._statics)
	var pose: SFPose = rig.capture()
	pose.bone_rotations[&"Spine"] = SFJointLimits.compose(-20.0, 10.0, 15.0, rig._bone_direction(rig.skeleton.find_bone("Spine")))
	pose.bone_rotations[&"LeftHand"] = SFJointLimits.mirror_rotation(SFJointLimits.compose(40.0, -20.0, 10.0, Vector3.DOWN))
	var frames: Array[SFPose] = sim.simulate(pose, null, 0)
	var worst: float = 0.0
	for bone: StringName in [&"Spine", &"LeftHand", &"Head"]:
		worst = maxf(worst, rad_to_deg(frames[0].bone_rotations[bone].angle_to(pose.bone_rotations.get(bone, Quaternion.IDENTITY))))
	expect(worst < 0.5, "a pose goes into the hinges and comes out the same (%.2f deg)" % worst)
	# Twist over the limit is pushed back inside it while the body falls.
	pose.bone_rotations[&"Head"] = SFJointLimits.compose(0.0, 0.0, 60.0, rig._bone_direction(rig.skeleton.find_bone("Head")))
	frames = sim.simulate(pose, null, 30)
	var head_limit: SFJointLimit = rig.limits.get_limit(&"Head")[0]
	var twist: float = SFJointLimits.decompose(frames[-1].bone_rotations[&"Head"], rig._bone_direction(rig.skeleton.find_bone("Head")))[2]
	expect(twist < head_limit.twist.y + 5.0, "a head twisted past its limit is turned back (%.0f deg, limit %.0f)" % [twist, head_limit.twist.y])


## #17: the exaggeration layer stretches a bone on top of the keys and never changes them.
func _check_exaggeration() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	var a: SFKey = _ws.set_key()
	_ws.set_frame(10)
	_ws.set_key()
	var sk: Skeleton3D = rig.skeleton
	var neck: int = sk.find_bone("Neck")
	var head: int = sk.find_bone("Head")
	var normal: float = sk.get_bone_global_pose(neck).origin.distance_to(sk.get_bone_global_pose(head).origin)
	var key_before: Dictionary = a.pose.bone_rotations.duplicate()
	_ws.set_frame(4)
	_ws.set_exaggeration(&"Neck", 1.5)
	var clip: SFAnimation = _ws.get_clip()
	expect(clip.exaggeration.size() == 1 and clip.exaggeration[0].frame == 4, "a stretch makes a mark on the playhead's frame")
	var long: float = sk.get_bone_global_pose(neck).origin.distance_to(sk.get_bone_global_pose(head).origin)
	expect(absf(long - normal * 1.5) < 1e-3, "the neck is 1.5x longer (%.3f -> %.3f)" % [normal, long])
	_ws.analyse_motion()
	expect(absf(sk.get_bone_global_pose(neck).origin.distance_to(sk.get_bone_global_pose(head).origin) - long) < 1e-4, "the forces analysis (which poses the rig itself) keeps the stretch on screen")
	var body: MeshInstance3D = null
	for n: Node in sk.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).skin != null and body == null:
			body = n
	var original_skin: Skin = body.get_meta(SFDeform.SKIN_META, null) if body != null else null
	expect(original_skin != null and body.skin != original_skin, "the body's skin is a stretched copy")
	var bind: int = -1
	if original_skin != null:
		for b in body.skin.get_bind_count():
			if body.skin.get_bind_name(b) == &"Neck" or body.skin.get_bind_bone(b) == neck:
				bind = b
	expect(bind >= 0 and body.skin.get_bind_pose(bind).basis.get_scale().y > 1.4 * original_skin.get_bind_pose(bind).basis.get_scale().y - 1e-3, "its neck bind pose is longer")
	var arm: int = sk.find_bone("RightLowerArm")
	expect(sk.get_bone_pose_scale(arm).is_equal_approx(Vector3.ONE) and sk.get_bone_pose_scale(head).is_equal_approx(Vector3.ONE), "no bone is scaled, so nothing below shears")
	expect(a.pose.bone_rotations == key_before and clip.keys.size() == 2, "the keys stay as they were")
	_ws.set_frame(5)
	var settling: float = sk.get_bone_global_pose(neck).origin.distance_to(sk.get_bone_global_pose(head).origin)
	expect(settling < long - 1e-4 and settling > normal + 1e-4, "after the mark it settles back")
	_ws.set_frame(4 + clip.exaggeration[0].settle)
	expect(absf(sk.get_bone_global_pose(neck).origin.distance_to(sk.get_bone_global_pose(head).origin) - normal) < 1e-4, "and is normal after the settle frames")
	_ws.set_frame(4)
	_ws.set_exaggeration_layer(false)
	expect(absf(sk.get_bone_global_pose(neck).origin.distance_to(sk.get_bone_global_pose(head).origin) - normal) < 1e-4 and body.skin == original_skin, "layer off: the figure is the keys exactly")
	expect(clip.exaggeration.size() == 1, "and the mark stays saved")
	_ws.set_exaggeration_layer(true)
	_ws._sync_exaggeration_card()
	expect(_ws._pose_pane.exaggeration_card.layer_button.button_pressed, "the card shows the layer on")
	_ws.set_exaggeration(&"Neck", 1.0)
	expect(clip.exaggeration.is_empty(), "back to 100 % removes the empty mark")
	_ws.new_clip()


## #16: A/B compare draws the other version's figure and names the joints that differ.
func _check_compare() -> void:
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	_ws.set_key()
	var path: String = "user://sf_compare_test.tres"
	expect(SFData.save_resource(_ws.get_clip(), path) == OK, "the clip saves")
	_ws._clip_path = path
	expect(_ws.compare_with_saved(), "compare with the saved version")
	expect(_ws.get_compare_diff().is_empty() and not _ws._compare_lines.is_empty(), "unchanged: B's figure is drawn and nothing differs")
	_ws._edit(func() -> void: rig.rotate_bone(&"RightUpperArm", Vector3(0, 0, 1), 1.0))
	_ws.set_frame(0)
	var diff: Array[Dictionary] = _ws.get_compare_diff()
	expect(not diff.is_empty() and String(diff[0][&"joint"]).begins_with("RightHand") and diff.all(func(d: Dictionary) -> bool: return String(d[&"joint"]).begins_with("Right")), "after an edit the right arm's joints differ, the hand most (%s)" % (str(diff[0][&"joint"]) if not diff.is_empty() else "none"))
	expect(_ws._compare_info.text.contains("%d joint" % diff.size()) and _ws._compare_info.text.contains(SFPoseWorkspace._nice(diff[0][&"joint"]).to_lower()), "and the readout says so (%s)" % _ws._compare_info.text)
	var overlay_line: Vector3 = _ws._compare_lines[0]
	_ws.set_compare_mode(SFPoseWorkspace.Compare.SIDE_BY_SIDE)
	expect(absf(_ws._compare_lines[0].distance_to(overlay_line) - _ws.compare_side_offset) < 1e-3, "side by side moves B beside A")
	_ws.set_compare_mode(SFPoseWorkspace.Compare.OFF)
	expect(_ws._compare_lines.is_empty() and not _ws._compare_button.button_pressed, "the switch hides B")
	expect(_ws.get_clip().keys[0].pose.bone_rotations.has(&"RightUpperArm"), "the open clip keeps its edits")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_ws.set_compare_clip(null)
	_ws._clip_path = ""
	_ws.new_clip()


## #112: a scrollbar appearing never moves the panel's content sideways.
func _check_scrollbar_space() -> void:
	# Godot's own menu pop-ups scroll on their own; only the editor's panels count.
	var scrolls: Array[Node] = _ws.find_children("*", "ScrollContainer", true, false).filter(func(n: Node) -> bool: return not String(_ws.get_path_to(n)).contains("PopupMenu"))
	expect(not scrolls.is_empty() and scrolls.all(func(n: ScrollContainer) -> bool: return n.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_RESERVE),
			"every scroll area keeps the scrollbar's width free (%d)" % scrolls.size())
	var main: ScrollContainer = _ws.find_child("MainColumn", true, false) as ScrollContainer
	if main == null:
		expect(false, "the main column scrolls")
		return
	var content: Control = main.get_child(0) as Control
	for i in 4:
		await process_frame
	var short: float = content.size.x
	var column: Control = content.get_child(0) as Control
	var filler := VBoxContainer.new()
	for i in 80:
		filler.add_child(Label.new())
		(filler.get_child(i) as Label).text = "line %d" % i
	column.add_child(filler)
	for i in 4:
		await process_frame
	expect(main.get_v_scroll_bar().max_value > main.size.y, "long content scrolls")
	expect(is_equal_approx(content.size.x, short), "and the content keeps its width (%.0f → %.0f)" % [short, content.size.x])
	filler.free()


## #106/#113: every problem in one list with its frame; a click goes there.
func _check_problems() -> void:
	_ws.load_clip("res://tests/data/red_fall_v3.tres")
	var rig: SFPoseRig = _ws.get_rig()
	# A key with the knee bent forward past its limit, made with the limits off.
	_ws.set_use_limits(false)
	_ws.set_frame(6)
	_ws._edit(func() -> void: rig.rotate_bone(&"RightLowerLeg", Vector3(0, 0, 1), deg_to_rad(40)))
	_ws.set_key()
	_ws.set_use_limits(true)
	_ws.analyse_motion()
	var problems: Array[Dictionary] = _ws.get_problems()
	var lost: Array = problems.filter(func(p: Dictionary) -> bool: return p[&"group"] == "Keys")
	var limit: Array = problems.filter(func(p: Dictionary) -> bool: return p[&"group"] == "Joint limits")
	expect(lost.size() == 1 and lost[0][&"frame"] == 11, "the lost key is listed on frame 11 (%s)" % str(lost))
	var at_six: Array = limit.filter(func(p: Dictionary) -> bool: return p[&"frame"] == 6)
	expect(at_six.size() == 1 and String(at_six[0][&"text"]).begins_with("Right knee"), "the knee past its limit is listed once, on its key (%s)" % str(at_six))
	expect(limit.size() == 3, "one limit problem per key, not one per joint (%d)" % limit.size())
	expect(problems[0][&"group"] == "Keys" and problems.size() == _ws.get_timeline().warnings.size(), "grouped in a fixed order, the same problems as the timeline lane")
	expect(_ws._problems_badge.visible and _ws._problems_badge.text == str(problems.size()), "the toolbar badge shows the count")
	_ws.open_problems()
	await process_frame
	var rows: Array[Button] = _ws._problems_list.get_rows()
	expect(rows.size() == problems.size(), "the list has a row per problem")
	_ws.set_frame(0)
	rows[problems.find(at_six[0])].pressed.emit()
	expect(_ws.get_timeline().frame == 6 and _ws._selected == at_six[0][&"joint"], "clicking a row goes to its frame and selects its worst joint (%d, %s)" % [_ws.get_timeline().frame, _ws._selected])
	expect(not _ws._problems_panel.visible, "and closes the list")
	expect(_ws._status.text.contains("past their limits") and _ws._status.text.begins_with("Frame 6"), "the status line says what is wrong (%s)" % _ws._status.text)
	var readout_link: Node = _ws.find_child("ShowProblems", true, false)
	expect(readout_link != null, "the forces readout links to the list instead of saying 'see the timeline'")
	_ws.new_clip()
	_ws.analyse_motion()
	expect(not _ws._problems_badge.visible, "no badge without problems")


## #110: Show limits gives the selected joint's bend, side and twist with its range and state.
func _check_limit_view() -> void:
	var rig: SFPoseRig = _ws.get_rig()
	rig.reset_all()
	rig.put_on_ground()
	_ws._selected = &"RightLowerLeg"
	_ws.set_show_limits(true)
	expect(_ws._pose_pane.limits_view_button.button_pressed, "the Show limits chip shows it is on")
	var readout: Dictionary = _ws.get_limit_readout()
	expect(readout.get(&"bone") == &"RightLowerLeg", "the knee's limits are shown")
	var rows: Array = readout.get(&"rows", [])
	var angles: Dictionary = rig.get_joint_angles(&"RightLowerLeg")
	expect(rows.size() == 3 and rows[0][&"axis"] == &"bend" and is_equal_approx(rows[0][&"value"], angles[&"bend"]), "bend, side and twist with the rig's angles")
	expect(_ws.limit_state(0.0, Vector2(-10, 10)) == 0 and _ws.limit_state(8.0, Vector2(-10, 10)) == 1 and _ws.limit_state(0.0, Vector2(-3, 3)) == 0 and _ws.limit_state(10.0, Vector2(-10, 10)) == 2, "inside, near the end, at the end")
	_ws._redraw()
	_ws.set_show_limits(false)
	_ws._selected = &""


func _same(a: SFPose, b: SFPose) -> bool:
	for bone in a.bone_rotations:
		if absf(a.bone_rotations[bone].dot(b.bone_rotations.get(bone, Quaternion.IDENTITY))) < 0.99999:
			return false
	return a.bone_rotations.size() == b.bone_rotations.size() and a.root.is_equal_approx(b.root)


func _timeline_mouse(tl: SFTimeline, at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	tl._gui_input(e)


func _timeline_move(tl: SFTimeline, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	tl._gui_input(e)


func _check_timeline() -> void:
	_ws._set_view(SFPoseWorkspace.View.SIDE)
	_ws.new_clip()
	var rig: SFPoseRig = _ws.get_rig()
	var tl: SFTimeline = _ws.get_timeline()
	expect(tl != null and _ws.get_clip().keys.is_empty(), "the workspace has a timeline with an empty clip")
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_frame(0)
	var first: SFKey = _ws.set_key()
	expect(first != null and first.frame == 0, "Key keeps the stage's pose on frame 0")
	var hand0: Vector3 = rig.get_handle_position(&"RightHand")
	# Editing the pose on a key updates that key.
	var start: Vector2 = _screen(&"RightLowerArm")
	_press(start)
	_move(start, start + Vector2(60, -60))
	_press(start + Vector2(60, -60), MOUSE_BUTTON_LEFT, false)
	var hand_a: Vector3 = rig.get_handle_position(&"RightHand")
	expect(hand_a.distance_to(hand0) > 0.05 and first.pose.bone_rotations.has(&"RightUpperArm"), "a drag on a key's frame updates that key")
	_ws.set_frame(12)
	rig.reset_all()
	rig.put_on_ground()
	_ws.set_key()
	var hand_b: Vector3 = rig.get_handle_position(&"RightHand")
	_ws.set_frame(6)
	var mid: Vector3 = rig.get_handle_position(&"RightHand")
	expect(mid.distance_to(hand_a) > 0.01 and mid.distance_to(hand_b) > 0.01, "between the keys the stage shows an inbetween")
	_ws.set_frame(0)
	expect(rig.get_handle_position(&"RightHand").distance_to(hand_a) < 1e-3, "back on the key the stage shows the key's pose")
	# Holds.
	_ws.set_hold(2)
	_ws.set_frame(4)
	var on4: Vector3 = rig.get_handle_position(&"RightHand")
	_ws.set_frame(5)
	expect(rig.get_handle_position(&"RightHand").distance_to(on4) < 1e-4, "on 2s frame 5 shows the drawing of frame 4")
	# Drag the second key from frame 12 to 16 on the timeline.
	tl.size = Vector2(900, 200)
	var y: float = tl.ruler_height + tl.lane_height * 0.5
	var key2: SFKey = _ws.get_clip().key_at(12)
	_timeline_mouse(tl, Vector2(tl.frame_to_x(12), y), true)
	_timeline_move(tl, Vector2(tl.frame_to_x(16), y))
	_timeline_mouse(tl, Vector2(tl.frame_to_x(16), y), false)
	expect(key2.frame == 16 and tl.frame == 16, "dragging a key on the timeline moves it (frame %d)" % key2.frame)
	# Click on the ruler moves the playhead.
	_timeline_mouse(tl, Vector2(tl.frame_to_x(3), 10), true)
	_timeline_mouse(tl, Vector2(tl.frame_to_x(3), 10), false)
	expect(tl.frame == 3, "clicking the ruler moves the playhead")
	# Forces over time.
	var r: Dictionary = _ws.analyse_motion()
	expect(int(r.get(&"ticks", 0)) == SFClipTiming.get_length_ticks(_ws.get_clip()) + 1 and tl.charts.size() >= 3, "the clip is measured: %d ticks, %d charts" % [r.get(&"ticks", 0), tl.charts.size()])
	# Playback.
	_ws.set_frame(0)
	_ws.play()
	_ws._process(0.25)
	expect(_ws.is_playing() and tl.frame == 6, "a quarter second plays 6 frames at 24/s (frame %d)" % tl.frame)
	_ws.stop()
	_ws.new_clip()


## #109: the rings sit on the clicked joint for every handle (both sides, hips, neck, head, hands,
## feet, toes, tips, the hip joints and the weapon grip), also with the figure moved and turned, and
## turn the bone that starts there.
func _check_rings_on_clicked_joint() -> void:
	_ws._set_view(SFPoseWorkspace.View.FREE_3D)
	var rig: SFPoseRig = _ws.get_rig()
	for placed in 2:
		rig.reset_all()
		rig.put_on_ground()
		if placed == 1:
			rig.move_figure(Vector3(0.4, 0.2, -0.3))
			rig.rotate_figure(Vector3(1, 1, 0).normalized(), 0.8)
		var worst: float = 0.0
		var culprit: StringName = &""
		for h: StringName in _ws._handles():
			_ws._selected = h
			if not _ws._rings_visible():
				worst = INF
				culprit = h
				continue
			# The weapon's rings sit on the fist that holds it, the point it turns about.
			var at: Vector3 = _ws._grips.get_grip_transform(_ws._weapon_hand(h)).origin if not _ws._weapon_hand(h).is_empty() else _ws._handle_pos(h)
			var off: float = _ws._to_screen(_ws._ring_frame().origin).distance_to(_ws._to_screen(at))
			if off > worst:
				worst = off
				culprit = h
		expect(worst < 0.5, "the rings are centred on the clicked joint for every handle%s (worst %.2f px, %s)" % [" with the figure moved and turned" if placed == 1 else "", worst, culprit])
	expect(&"RightUpperLeg" in _ws._handles() and &"LeftUpperLeg" in _ws._handles(), "the hip joints have handles in 3D")
	rig.reset_all()
	rig.put_on_ground()
	_ws._selected = &"RightLowerLeg"
	var shin: int = rig.skeleton.find_bone(&"RightLowerLeg")
	var thigh: int = rig.skeleton.find_bone(&"RightUpperLeg")
	var knee: Vector3 = rig.get_handle_position(&"RightLowerLeg")
	var thigh_before: Quaternion = rig.skeleton.get_bone_pose_rotation(thigh)
	_ws._ring_rotate(2, -0.5)
	expect(rig.get_handle_position(&"RightLowerLeg").distance_to(knee) < 1e-5 and rig.skeleton.get_bone_pose_rotation(thigh).is_equal_approx(thigh_before) and rig.skeleton.get_bone_pose_rotation(shin).angle_to(Quaternion.IDENTITY) > 0.4, "the knee's rings bend the shin about the knee; the thigh stays")
	_ws._selected = &"RightUpperLeg"
	_ws._ring_rotate(2, 0.3)
	expect(not rig.skeleton.get_bone_pose_rotation(thigh).is_equal_approx(thigh_before), "the hip joint's rings turn the thigh")
	_ws._set_view(SFPoseWorkspace.View.SIDE)
	expect(not &"RightUpperLeg" in _ws._handles(), "the hip joints have no handle in the 2D views")
	_ws._selected = &""
	rig.reset_all()
	rig.put_on_ground()
