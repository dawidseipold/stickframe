extends "res://tests/sf_test_suite.gd"
## Film filters and shutter (#37): keyed strengths, filters that break the style are flagged, the
## shutter's close and open, the film pass's values, scene data, and the Direct workspace.
## Run: godot --headless --path . --script res://tests/test_film.gd

var _ws: SFDirectWorkspace


func _initialize() -> void:
	_check_filters()
	_check_shutter()
	_check_uniforms()
	_check_data()
	DisplayServer.window_set_size(Vector2i(1400, 820))
	_ws = SFDirectWorkspace.new()
	root.add_child(_ws)
	_ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	await _check_workspace_filters()
	_check_workspace_shutter()
	_ws.free()
	finish()


func _check_filters() -> void:
	var f := SFFilter.new()
	f.strength = 0.3
	expect(f.strength_at(50) == 0.3, "without keys the strength is constant")
	f.set_key(10, 0.0)
	f.set_key(30, 1.0)
	expect(f.strength_at(0) == 0.0 and absf(f.strength_at(20) - 0.5) < 1e-4 and f.strength_at(90) == 1.0, "keyed strength is linear between keys and held outside")
	f.set_key(30, 0.8)
	expect(f.keys.size() == 2 and absf(f.strength_at(30) - 0.8) < 1e-4, "a key on the same tick replaces the old one")
	f.enabled = false
	expect(f.strength_at(20) == 0.0, "a filter switched off draws nothing")
	var safe: Array[SFFilter.Kind] = [SFFilter.Kind.NEGATIVE, SFFilter.Kind.THRESHOLD, SFFilter.Kind.SPEED_LINES]
	var unsafe: Array[SFFilter.Kind] = [SFFilter.Kind.GRAIN, SFFilter.Kind.VIGNETTE, SFFilter.Kind.GRADE, SFFilter.Kind.CHROMATIC, SFFilter.Kind.RADIAL_BLUR]
	var ok := true
	for k in safe:
		ok = ok and not SFFilter.kind_breaks_style(k)
	for k in unsafe:
		ok = ok and SFFilter.kind_breaks_style(k) and not SFFilter.style_reason(k).is_empty()
	expect(ok, "flat filters (negative, threshold, speed lines) are allowed; grain, vignette, grade, chromatic and radial blur break the style, each with a reason")
	var cam := SFCameraData.new()
	var v := SFFilter.new()
	v.kind = SFFilter.Kind.VIGNETTE
	var n := SFFilter.new()
	n.kind = SFFilter.Kind.NEGATIVE
	cam.filters = [v, n]
	expect(cam.style_warnings().size() == 1 and cam.style_warnings()[0] == v, "the camera lists its filters that break the style")


func _check_shutter() -> void:
	var s := SFShutter.new()
	s.tick = 100
	s.duration = 20
	s.ease = 0.0
	expect(s.amount_at(90) == 0.0 and absf(s.amount_at(110) - 0.5) < 1e-4 and s.amount_at(120) == 1.0 and s.amount_at(200) == 1.0, "a closing shutter goes from open to closed and stays closed")
	s.ease = 1.0
	expect(s.amount_at(102) < 0.1 and absf(s.amount_at(110) - 0.5) < 1e-4, "eased, it starts slowly")
	s.closing = false
	expect(s.amount_at(90) == 1.0 and s.amount_at(130) == 0.0, "an opening shutter goes from closed to open")
	var scene := SFScene.new()
	scene.shutters = [s]
	expect(float(scene.shutter_at(10)[&"amount"]) == 1.0, "before an opening shutter the picture is closed")
	var close := SFShutter.new()
	close.tick = 300
	close.duration = 10
	scene.shutters = [s, close]
	expect(float(scene.shutter_at(200)[&"amount"]) == 0.0 and float(scene.shutter_at(320)[&"amount"]) == 1.0, "open then close: open in the middle, closed at the end")


func _check_uniforms() -> void:
	var cam := SFCameraData.new()
	var a := SFFilter.new()
	a.kind = SFFilter.Kind.GRAIN
	a.strength = 0.4
	var b := SFFilter.new()
	b.kind = SFFilter.Kind.GRAIN
	b.strength = 0.8
	var t := SFFilter.new()
	t.kind = SFFilter.Kind.THRESHOLD
	t.strength = 1.0
	t.cut = 0.3
	cam.filters = [a, b, t]
	var u: Dictionary = SFFilm.uniforms(cam, null, 0)
	expect(float(u[&"grain"]) == 1.0 and float(u[&"threshold"]) == 1.0 and float(u[&"threshold_cut"]) == 0.3 and float(u[&"vignette"]) == 0.0, "filters of one kind add up to at most 1, each sets its own values")
	expect(SFFilm.is_active(u) and not SFFilm.is_active(SFFilm.uniforms(SFCameraData.new(), null, 0)), "no filters, nothing drawn")
	var scene := SFScene.new()
	var s := SFShutter.new()
	s.tick = 0
	s.duration = 10
	s.blades = 8
	s.colour = Color.RED
	scene.shutters = [s]
	var su: Dictionary = SFFilm.uniforms(null, scene, 20)
	expect(float(su[&"shutter"]) == 1.0 and int(su[&"shutter_blades"]) == 8 and su[&"shutter_colour"] == Color.RED, "the shutter's amount, blades and colour reach the film pass")


func _check_data() -> void:
	var scene := SFScene.new()
	var cam := SFCameraData.new()
	var f := SFFilter.new()
	f.kind = SFFilter.Kind.SPEED_LINES
	f.set_key(5, 0.7)
	cam.filters = [f]
	scene.scene_cameras = [cam]
	var s := SFShutter.new()
	s.blades = 9
	s.closing = false
	scene.shutters = [s]
	var path := "user://test_scene_film.tres"
	expect(SFData.save_resource(scene, path) == OK, "a scene with filters and a shutter saves")
	var back := SFData.load_resource(path) as SFScene
	expect(back != null and back.scene_cameras[0].filters.size() == 1 and back.scene_cameras[0].filters[0].kind == SFFilter.Kind.SPEED_LINES and absf(back.scene_cameras[0].filters[0].strength_at(5) - 0.7) < 1e-4, "filters and their keys load back")
	expect(back != null and back.shutters.size() == 1 and back.shutters[0].blades == 9 and not back.shutters[0].closing, "the shutter loads back")


func _check_workspace_filters() -> void:
	var cam: SFCameraData = _ws.add_camera_from_view()
	var card: SFCameraCard = _ws._card
	var vignette: SFFilter = card.add_filter(SFFilter.Kind.VIGNETTE)
	card.add_filter(SFFilter.Kind.NEGATIVE)
	await process_frame
	var rows: Array[SFFilterRow] = card.get_filter_rows()
	expect(cam.filters.size() == 2 and rows.size() == 2, "the + menu adds filters as rows")
	expect(rows[0].find_child("StyleFlag", true, false) != null and rows[1].find_child("StyleFlag", true, false) == null, "a vignette is flagged 'Preview only', a negative is not")
	_ws.look_through(-1)
	expect(not _ws._film_rect.visible, "the free view shows no filters")
	_ws.look_through(0)
	expect(_ws._film_rect.visible and float(_ws._film_material.get_shader_parameter(&"negative")) == 1.0 and absf(float(_ws._film_material.get_shader_parameter(&"vignette")) - 0.5) < 1e-4, "looking through the camera shows its filters")
	_ws.set_tick(0)
	card.filter_key_requested.emit(vignette, 0.0)
	_ws.set_tick(60)
	card.filter_key_requested.emit(vignette, 1.0)
	_ws.set_tick(30)
	expect(absf(float(_ws._film_material.get_shader_parameter(&"vignette")) - 0.5) < 1e-4, "a keyed filter fades between its keys on the stage")
	_ws.undo()
	expect(vignette.keys.size() <= 1 or _ws.get_selected_camera().filters[0].keys.size() == 1, "undo takes the last filter key back")
	_ws.look_through(-1)


func _check_workspace_shutter() -> void:
	var shutter: SFShutter = _ws.add_shutter_end()
	var length: int = _ws.get_scene().get_length()
	expect(shutter.closing and shutter.tick + shutter.duration == length - 1, "Shutter end closes the shutter on the last tick")
	expect(_ws._shutter_card != null, "the shutter has a card")
	_ws.set_tick(0)
	_ws.add_shot()
	_ws.set_program(true)
	_ws.set_tick(length - 1)
	expect(_ws._film_rect.visible and float(_ws._film_material.get_shader_parameter(&"shutter")) == 1.0, "in Program the picture is closed at the end")
	_ws.set_tick(shutter.tick - 5)
	expect(float(_ws.get_film().get(&"shutter", 0.0)) == 0.0, "and open before the shutter")
	var way: PanelContainer = _ws._shutter_card.find_child("Way", true, false) as PanelContainer
	SFUiKit.segment_buttons(way)[1].emit_signal(&"pressed")
	expect(not shutter.closing, "the card's switch makes it open instead")
	var tl: SFSceneTimeline = _ws._timeline
	_ws.select_shutter(-1)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = Vector2(tl.tick_to_x(shutter.tick + 2), tl._time_top() + tl.time_lane_height * 0.5)
	tl._gui_input(down)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	tl._gui_input(up)
	expect(_ws._selected_shutter == 0, "clicking the shutter on the Time lane selects it")
	_ws.remove_shutter(0)
	expect(_ws.get_scene().shutters.is_empty(), "removing the shutter")
	_ws.set_program(false)
