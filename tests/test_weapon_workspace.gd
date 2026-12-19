extends "res://tests/sf_test_suite.gd"
## Weapon workspace (#10): drawing with the mouse, points, undo, balance, preview in the hand, save.
## Run: godot --headless --path . --script res://tests/test_weapon_workspace.gd

var _ws: SFWeaponWorkspace


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	_ws = SFWeaponWorkspace.new()
	root.add_child(_ws)
	_ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	_check_draw()
	_check_points()
	_check_undo()
	_check_balance()
	_check_paint()
	_check_library_and_preview()
	_check_stretch()
	_check_save()
	_ws.free()
	finish()


func _click(at: Vector2, ctrl: bool = false, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_press(at, ctrl, button)
	_press(at, ctrl, button, false)


func _press(at: Vector2, ctrl: bool = false, button: MouseButton = MOUSE_BUTTON_LEFT, pressed: bool = true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = at
	e.ctrl_pressed = ctrl
	_ws.get_drawing()._gui_input(e)


func _move(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	_ws.get_drawing()._gui_input(e)


func _s(p: Vector2) -> Vector2:
	return _ws.get_drawing().to_screen(p)


func _check_draw() -> void:
	_ws.new_weapon()
	var c: SFWeaponCanvas = _ws.get_drawing()
	c.snap = true
	_ws.set_tool(SFWeaponCanvas.Tool.SHAPE)
	for p: Vector2 in [Vector2(0, -0.1), Vector2(0.6, -0.1), Vector2(0.6, 0.1), Vector2(0, 0.1)]:
		_click(_s(p), true)
	var part: SFWeaponPart = _ws.get_weapon().parts[0]
	expect(part.outline.size() == 4 and part.is_valid(), "Ctrl+click draws a four-corner outline")
	expect(float(_ws.get_props().get(&"mass", 0.0)) > 0.0, "mass appears as soon as the outline closes")
	# Drag a corner with snap: lands on the grid.
	_press(_s(Vector2(0.6, 0.1)))
	_move(_s(Vector2(0.805, 0.1)))
	_press(_s(Vector2(0.805, 0.1)), false, MOUSE_BUTTON_LEFT, false)
	var x: float = part.outline[2].x
	expect(is_equal_approx(fmod(x / _ws.settings.snap_size, 1.0), 0.0) or is_equal_approx(fmod(x / _ws.settings.snap_size, 1.0), 1.0), "dragged corner snaps to the pixel grid (%.4f)" % x)
	expect(absf(x - 0.8) < 0.02, "the corner follows the drag")
	# Drag an edge adds a corner.
	_press(_s(Vector2(0.3, -0.1)))
	_move(_s(Vector2(0.3, -0.2)))
	_press(_s(Vector2(0.3, -0.2)), false, MOUSE_BUTTON_LEFT, false)
	expect(part.outline.size() == 5, "dragging an edge adds a corner")
	# Right click deletes it.
	_click(_s(part.outline[1]), false, MOUSE_BUTTON_RIGHT)
	expect(part.outline.size() == 4, "right click deletes a corner")
	# Drag inside moves the whole part.
	var before: Vector2 = part.outline[0]
	_press(_s(Vector2(0.3, 0.0)))
	_move(_s(Vector2(0.4, 0.0)))
	_press(_s(Vector2(0.4, 0.0)), false, MOUSE_BUTTON_LEFT, false)
	expect(absf(part.outline[0].x - before.x - 0.1) < 0.02, "dragging inside moves the part")


func _check_points() -> void:
	var w: SFWeapon = _ws.get_weapon()
	_ws.set_tool(SFWeaponCanvas.Tool.GRIP_ZONE)
	_press(_s(Vector2(0.1, 0.0)))
	_move(_s(Vector2(0.3, 0.0)))
	_press(_s(Vector2(0.3, 0.0)), false, MOUSE_BUTTON_LEFT, false)
	expect(absf(w.grip_zone.x - 0.1) < 0.02 and absf(w.grip_zone.y - 0.3) < 0.02, "grip zone dragged along the handle (%s)" % w.grip_zone)
	_ws.set_tool(SFWeaponCanvas.Tool.TIP)
	_click(_s(Vector2(0.9, 0.0)))
	expect(w.tip_points.size() == 1, "click adds a tip")
	_click(_s(Vector2(0.9, 0.0)), false, MOUSE_BUTTON_RIGHT)
	expect(w.tip_points.is_empty(), "right click removes it")
	_ws.set_tool(SFWeaponCanvas.Tool.EDGE)
	_press(_s(Vector2(0.2, 0.1)))
	_move(_s(Vector2(0.8, 0.1)))
	_press(_s(Vector2(0.8, 0.1)), false, MOUSE_BUTTON_LEFT, false)
	expect(w.edge_points.size() == 2 and absf(w.edge_points[1].x - 0.8) < 0.02, "drag draws an edge")
	_click(_s(Vector2(0.5, 0.5)))
	expect(w.edge_points.size() == 2, "a click without a drag leaves no edge")
	_ws.set_tool(SFWeaponCanvas.Tool.GRIP_A)
	_click(_s(Vector2(0.2, 0.0)))
	expect(absf(w.grip_a.x - 0.2) < 0.02, "grip A placed")


func _check_undo() -> void:
	var parts: int = _ws.get_weapon().parts.size()
	_ws.add_part(true)
	expect(_ws.get_weapon().parts.size() == parts + 1, "Add box adds a part")
	_ws.undo()
	expect(_ws.get_weapon().parts.size() == parts, "undo removes it")
	_ws.redo()
	expect(_ws.get_weapon().parts.size() == parts + 1, "redo brings it back")
	_ws.get_drawing().part_index = _ws.get_weapon().parts.size() - 1
	_ws.delete_part()
	expect(_ws.get_weapon().parts.size() == parts and _ws.get_weapon().parts[0].outline.size() == 4, "Delete removes the selected part only")


func _check_balance() -> void:
	var w: SFWeapon = _ws.get_weapon()
	var natural: float = (_ws.get_props()[&"centre_of_mass"] as Vector3).x
	_ws.set_tool(SFWeaponCanvas.Tool.BALANCE)
	_press(_s(Vector2(natural + 0.1, 0.0)))
	_press(_s(Vector2(natural + 0.1, 0.0)), false, MOUSE_BUTTON_LEFT, false)
	var now: float = (_ws.get_props()[&"centre_of_mass"] as Vector3).x
	expect(w.balance_enabled and absf(now - (natural + 0.1)) < 0.02, "Balance tool moves the centre of mass (%.3f -> %.3f)" % [natural, now])


func _check_paint() -> void:
	var w: SFWeapon = _ws.get_weapon()
	w.balance_enabled = false
	_ws._recompute()
	var before: float = (_ws.get_props()[&"centre_of_mass"] as Vector3).x
	_ws.set_tool(SFWeaponCanvas.Tool.PAINT)
	_press(_s(Vector2(0.8, 0.0)))
	_move(_s(Vector2(0.83, 0.0)))
	_press(_s(Vector2(0.83, 0.0)), false, MOUSE_BUTTON_LEFT, false)
	var after: float = (_ws.get_props()[&"centre_of_mass"] as Vector3).x
	expect(w.density_paint.size() >= 1 and after > before + 0.001, "painting heavier pulls the centre of mass (%.3f -> %.3f)" % [before, after])
	_click(_s(Vector2(0.8, 0.0)), false, MOUSE_BUTTON_RIGHT)
	expect(w.density_paint.is_empty(), "right click wipes the dabs under the cursor")


func _check_library_and_preview() -> void:
	expect(_ws.open_weapon("res://addons/stickframe/core/model/weapons/red_slab_sword.tres"), "opens red's sword from the library")
	expect(is_equal_approx(_ws.get_props()[&"mass"], 5.0), "red's sword weighs 5 kg")
	var model: Node3D = _ws._preview_stickman.get_model()
	var node: MeshInstance3D = model.get_node_or_null(^"Skeleton/RightHand/Grip/Weapon") as MeshInstance3D
	expect(node != null and node.has_meta(&"weapon"), "the preview character holds the weapon")
	expect(not _ws._effort.text.is_empty(), "effort to hold it is shown")
	expect(_ws._swing_label.text.contains("Arm 180°"), "swing times are shown")
	_ws.play_test_swing()
	var skeleton: Skeleton3D = _ws._preview_stickman.get_skeleton()
	var arm: int = skeleton.find_bone(&"RightUpperArm")
	_ws._process(_ws._swing_anim[&"time"] * 0.5)
	expect(skeleton.get_bone_pose_rotation(arm).get_angle() > 1.4, "test swing turns the arm (halfway ~90°)")
	_ws._process(10.0)
	expect(_ws._swing_anim.is_empty() and skeleton.get_bone_pose_rotation(arm).is_equal_approx(Quaternion.IDENTITY), "the arm goes back to rest")
	_ws.get_weapon().handling = SFWeapon.Handling.ONE_HANDED
	_ws._hand.select(2)
	_ws._refresh_preview()
	model = _ws._preview_stickman.get_model()
	expect(model.get_node_or_null(^"Skeleton/LeftHand/Grip/Weapon") != null, "dual wield preview")


func _check_stretch() -> void:
	_ws._hand.select(0)
	_ws._refresh_preview()
	var w: SFWeapon = _ws.get_weapon()
	expect(w.get_stretch("Handle") != null and w.get_stretch("Blade") != null, "red's sword comes with handle and blade zones")
	w.stretches = []
	_ws.get_drawing().stretch_index = -1
	_ws._sync_stretch()
	_ws.set_tool(SFWeaponCanvas.Tool.STRETCH)
	_press(_s(Vector2(0.3, 0.0)))
	_move(_s(Vector2(0.7, 0.0)))
	_press(_s(Vector2(0.7, 0.0)), false, MOUSE_BUTTON_LEFT, false)
	expect(w.stretches.size() == 1 and absf(w.stretches[0].from - 0.3) < 0.02 and absf(w.stretches[0].to - 0.7) < 0.02, "Stretch tool marks a zone along the weapon")
	var z: SFWeaponStretch = w.stretches[0]
	expect(absf(z.min_length - z.get_rest_length() * 0.5) < 1e-3 and absf(z.max_length - z.get_rest_length() * 2.0) < 1e-3, "a new zone may go from half to twice its length")
	expect(_ws._stretch_list.item_count == 1 and _ws._length_box.get_child_count() == 3, "the zone is listed, with a length slider in the preview")
	_press(_s(Vector2(z.to, 0.0)))
	_move(_s(Vector2(0.8, 0.0)))
	_press(_s(Vector2(0.8, 0.0)), false, MOUSE_BUTTON_LEFT, false)
	expect(absf(z.to - 0.8) < 0.02 and w.stretches.size() == 1, "dragging an end resizes the zone")
	_ws.undo()
	expect(absf(_ws.get_weapon().stretches[0].to - 0.7) < 0.02, "undo restores the zone's end")
	_ws.redo()
	w = _ws.get_weapon()
	z = w.stretches[0]
	var model: Node3D = _ws._preview_stickman.get_model()
	var before: float = model.get_meta(&"weapon_mass")[&"RightHand"]
	_ws.set_length(StringName(z.name), z.get_rest_length() + 0.3)
	model = _ws._preview_stickman.get_model()
	var after: float = model.get_meta(&"weapon_mass")[&"RightHand"]
	expect(after > before + 0.5, "a longer zone on this character makes the preview weapon heavier (%.2f -> %.2f kg)" % [before, after])
	expect(_ws._swing_label.text.contains("On this character"), "the preview says what it weighs on this character")
	expect(_ws._saved_lengths(w).size() == 1, "Give to this character would save the length")
	expect(is_equal_approx(w.computed_mass, 5.0) or w.computed_mass == 0.0 or is_equal_approx(float(_ws.get_props()[&"mass"]), 5.0), "the drawing itself keeps its weight")
	_ws.set_length(StringName(z.name), z.get_rest_length())
	expect(_ws._saved_lengths(w).is_empty(), "the drawn length is not saved as a change")
	_click(_s(Vector2(0.5, 0.0)), false, MOUSE_BUTTON_RIGHT)
	expect(w.stretches.is_empty(), "right click deletes the zone")
	_ws.set_tool(SFWeaponCanvas.Tool.SHAPE)


func _check_save() -> void:
	var path: String = "user://test_ws_weapon.tres"
	expect(_ws.save_weapon(path) == OK, "saves")
	var back: SFWeapon = SFData.load_resource(path) as SFWeapon
	expect(back != null and back.mesh != null and is_equal_approx(back.computed_mass, 5.0), "saved weapon is baked")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
