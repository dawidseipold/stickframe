extends "res://tests/sf_test_suite.gd"
## Stage viewport (#11): free-view camera, snaps, focus, fly, grid and the pixel preview toggle.
## Run: godot --headless --path . --script res://tests/test_stage.gd

var _ws: SFPoseWorkspace


func _initialize() -> void:
	_check_free_view()
	_check_grid()
	DisplayServer.window_set_size(Vector2i(1280, 760))
	_ws = SFPoseWorkspace.new()
	root.add_child(_ws)
	_ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	_check_snaps()
	_check_frame()
	_check_fly()
	_check_preview()
	_ws.free()
	finish()


func _key(code: Key, pressed: bool = true, ctrl: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	e.ctrl_pressed = ctrl
	_ws._on_stage_input(e)


func _check_free_view() -> void:
	var v := SFFreeView.new()
	v.focus = Vector3(0, 1, 0)
	v.distance = 4.0
	var cam := v.get_transform()
	expect(cam.origin.distance_to(v.focus) > 3.99 and cam.origin.distance_to(v.focus) < 4.01, "the camera sits at its distance from the focus")
	expect((-cam.basis.z).dot((v.focus - cam.origin).normalized()) > 0.999, "the camera looks at the focus")
	var before: Vector3 = cam.origin
	v.orbit(Vector2(0.5, 0.0))
	expect(v.get_position().distance_to(v.focus) > 3.99 and v.get_position().distance_to(before) > 0.5, "orbit moves around the focus")
	var eye: Vector3 = v.get_position()
	v.look(Vector2(0.3, 0.1))
	expect(v.get_position().distance_to(eye) < 1e-4 and v.focus.distance_to(Vector3(0, 1, 0)) > 0.1, "fly look turns in place")
	var forward: Vector3 = -v.get_transform().basis.z
	eye = v.get_position()
	v.fly(Vector3(0, 0, 1), 0.5)
	expect((v.get_position() - eye).normalized().dot(forward) > 0.999 and absf(v.get_position().distance_to(eye) - v.fly_speed * 0.5) < 1e-4, "W flies forward at fly speed")
	eye = v.get_position()
	v.fly(Vector3(0, 0, 1), 0.5, true)
	expect(absf(v.get_position().distance_to(eye) - v.fly_speed * v.fast_factor * 0.5) < 1e-4, "Shift flies faster")
	v.snap(Vector3(0, 1, 0))
	expect(v.get_back().y > 0.99, "snap to top looks straight down (up to the pitch limit)")
	v.snap(Vector3(1, 0, 0))
	expect(v.get_back().distance_to(Vector3(1, 0, 0)) < 1e-4, "snap to front puts the camera on +X")
	v.focus_on(Vector3(2, 1, 0), 0.5, 40.0)
	expect(v.focus == Vector3(2, 1, 0) and absf(v.distance - 0.5 / sin(deg_to_rad(20.0))) < 1e-4, "focus frames the sphere")


func _check_grid() -> void:
	var grid := SFStageGrid.new()
	expect(grid.line_count() == 33, "8 m grid at 0.5 m has 33 lines per axis (got %d)" % grid.line_count())
	expect(grid.mesh != null and grid.mesh.get_surface_count() == 1, "the grid builds one line surface")
	grid.free()


func _check_snaps() -> void:
	_ws._set_view(SFPoseWorkspace.View.FREE_3D)
	_key(KEY_KP_1)
	expect(_ws._view == SFPoseWorkspace.View.FRONT, "numpad 1 snaps to front")
	_key(KEY_KP_3)
	expect(_ws._view == SFPoseWorkspace.View.SIDE, "numpad 3 snaps to the side")
	_key(KEY_KP_3, true, true)
	expect(_ws._view == SFPoseWorkspace.View.OTHER_SIDE, "Ctrl + numpad 3 snaps to the other side")
	_key(KEY_KP_7)
	expect(_ws._view == SFPoseWorkspace.View.TOP, "numpad 7 snaps to top")
	var cam: Camera3D = _ws._camera
	expect(cam.global_basis.z.dot(Vector3.UP) > 0.999 and cam.global_basis.x.dot(Vector3(1, 0, 0)) > 0.999, "top view looks down with the facing direction to the right")
	var hips: Vector2 = _ws._to_screen(_ws.get_rig().get_handle_position(&"Hips"))
	expect(Rect2(Vector2.ZERO, _ws._stage.size).has_point(hips), "the figure is in the top view")
	_key(KEY_KP_5)
	expect(_ws._view == SFPoseWorkspace.View.FREE_3D and cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "numpad 5 goes back to 3D")


func _check_frame() -> void:
	_ws._set_view(SFPoseWorkspace.View.FREE_3D)
	_ws._selected = &"RightHand"
	_key(KEY_F)
	var hand: Vector3 = _ws._to_world(_ws._handle_pos(&"RightHand"))
	var free: SFFreeView = _ws.get_free_view()
	expect(free.focus.distance_to(hand) < 1e-4, "F frames the selected joint")
	expect(_ws._to_screen(_ws._handle_pos(&"RightHand")).distance_to(_ws._stage.size * 0.5) < 2.0, "the joint ends up in the middle of the stage")
	_ws._selected = &""
	_key(KEY_F)
	expect(free.distance > 2.0, "F with nothing selected frames the whole figure")


func _check_fly() -> void:
	_ws._set_view(SFPoseWorkspace.View.FREE_3D)
	var free: SFFreeView = _ws.get_free_view()
	var stage_centre: Vector2 = Vector2(30, 30)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	right.position = stage_centre
	_ws._on_stage_input(right)
	expect(_ws._flying, "holding the right button on empty space starts flying")
	var eye: Vector3 = free.get_position()
	var motion := InputEventMouseMotion.new()
	motion.position = stage_centre + Vector2(40, 0)
	motion.relative = Vector2(40, 0)
	_ws._on_stage_input(motion)
	expect(free.get_position().distance_to(eye) < 1e-4 and _ws._camera.global_position.distance_to(eye) < 1e-4, "mouse look while flying turns the camera in place")
	_key(KEY_W)
	_ws._process_fly(0.5)
	expect(free.get_position().distance_to(eye) > 0.5, "W flies while the right button is held")
	_key(KEY_W, false)
	right.pressed = false
	_ws._on_stage_input(right)
	expect(not _ws._flying, "releasing the right button stops flying")
	eye = free.get_position()
	_key(KEY_W)
	_ws._process_fly(0.5)
	_key(KEY_W, false)
	expect(free.get_position().distance_to(eye) < 1e-4, "W does nothing when not flying")


func _check_preview() -> void:
	_ws._set_view(SFPoseWorkspace.View.SIDE)
	expect(_ws.get_preview() == SFPoseWorkspace.Preview.OFF and not _ws._pixel_rect.visible, "the pixel look starts off")
	_key(KEY_TAB)
	expect(_ws.get_preview() == SFPoseWorkspace.Preview.PIXELS and _ws._pixel_rect.visible, "Tab shows the pixel look")
	var res: Vector2i = _ws.get_pixel_view().resolution
	var expected: float = _ws._camera.size * _ws.pixel_look.pixels_per_metre
	expect(absf(res.y - expected) <= 1.0, "the preview has the game's pixel density (%d vs %.1f)" % [res.y, expected])
	expect(absf(float(res.x) / res.y - _ws._stage.size.x / _ws._stage.size.y) < 0.02, "the preview has the stage's shape")
	expect(_ws._camera.cull_mask & _ws.pixel_look.layer_bit() == 0, "the clay camera never sees the pixel twins")
	var twins: int = 0
	for node: Node in _ws._stickman.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta(SFPixelView.TWIN_META):
			twins += 1
			expect(node.material_override is ShaderMaterial, "twins keep the pixel material (clay skips them)")
	expect(twins > 0, "the stickman has pixel twins")
	_ws.set_preview(SFPoseWorkspace.Preview.CORNER)
	expect(_ws._pixel_rect.size.x < _ws._stage.size.x * 0.5 and not _ws._pixel_back.visible, "corner preview is small and keeps the clay view")
	_ws.set_preview(SFPoseWorkspace.Preview.OVERLAY)
	expect(_ws._pixel_rect.modulate.a < 1.0 and _ws._pixel_rect.size == _ws._stage.size, "overlay covers the stage, see-through")
	_key(KEY_TAB)
	expect(_ws.get_preview() == SFPoseWorkspace.Preview.OFF and not _ws._pixel_rect.visible, "Tab hides it again")
