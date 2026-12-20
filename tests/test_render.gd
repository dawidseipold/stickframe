extends "res://tests/sf_test_suite.gd"
## Pixel look (#23): palettes and the pixel twins. The pictures themselves need a GPU:
## tests/manual/compare_pixel_look.gd and tests/manual/render_pixel_look.gd.
## Run: godot --headless --path . --script res://tests/test_render.gd


func _initialize() -> void:
	_check_palette()
	_check_snap()
	_check_camera_scale()
	await _check_twins()
	if DisplayServer.get_name() != "headless":
		await _check_outline()
	finish()


func _check_palette() -> void:
	var red := SFPalette.from_colour(Color8(255, 57, 75))
	expect(red.ramp.size() == 5 and red.stops.size() == 5, "a ramp has five colours at five stops")
	var dark: Color = red.ramp[0]
	expect(absf(dark.r8 - 69) <= 1 and absf(dark.g8 - 15) <= 1, "the darkest red is 0.27 of the base (got %s)" % dark.to_html())
	expect(red.ramp[3].is_equal_approx(Color8(255, 57, 75)), "the fourth stop is the base colour")
	expect(red.ramp[4].g > red.ramp[3].g and red.ramp[4].b > red.ramp[3].b, "the top stop goes towards white")
	expect(red.sample(0.0).is_equal_approx(red.ramp[0]) and red.sample(1.0).is_equal_approx(red.ramp[4]), "sample() reaches both ends")
	var mid: Color = red.sample(0.85)
	expect(mid.is_equal_approx(red.ramp[3]), "sample() hits the stops")
	var neg: SFPalette = red.negative()
	expect(neg.ramp[0].is_equal_approx(red.ramp[0].inverted()) and neg.item_colour.is_equal_approx(red.item_colour.inverted()), "the mirror-match palette is the negative")
	var character: SFCharacter = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var from_character: SFPalette = SFPalette.for_character(character)
	expect(from_character.ramp[3].is_equal_approx(character.colour) and from_character.eye_colour == character.eye_colour, "a character's palette uses its colour and eye colour")


func _check_snap() -> void:
	var xform := Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.123, 1.391, 10.0))
	var pixel: float = 1.0 / 39.1
	var snapped: Vector3 = SFPixelView.snap_position(xform, pixel)
	var local: Vector3 = xform.basis.inverse() * snapped
	expect(absf(fposmod(local.x / pixel + 0.5, 1.0) - 0.5) < 0.001, "snapped x is a whole pixel")
	expect(absf(fposmod(local.y / pixel + 0.5, 1.0) - 0.5) < 0.001, "snapped y is a whole pixel")
	expect(absf(local.z - (xform.basis.inverse() * xform.origin).z) < 0.00001, "depth is not snapped")
	expect(snapped.distance_to(xform.origin) <= pixel, "snapping moves less than a pixel")


func _check_twins() -> void:
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	stickman.rebuild_now()
	var view := SFPixelView.new()
	root.add_child(view)
	view.subject = stickman
	await process_frame
	var originals: Array[MeshInstance3D] = []
	var twins: Array[MeshInstance3D] = []
	for node: Node in stickman.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta(SFPixelView.TWIN_META):
			twins.append(node)
		else:
			originals.append(node)
	expect(not originals.is_empty() and twins.size() == originals.size(), "every mesh gets one pixel twin (%d meshes, %d twins)" % [originals.size(), twins.size()])
	var bit: int = view.look.layer_bit()
	var ok_layers := true
	for m in originals:
		ok_layers = ok_layers and (m.layers & bit) == 0
	for t in twins:
		ok_layers = ok_layers and t.layers == bit
	expect(ok_layers, "twins live only on the pixel layer, the originals never")
	var item_twins: int = 0
	for t in twins:
		if t.material_override.get_shader_parameter(&"part") == SFPixelView.PART_ITEM:
			item_twins += 1
	expect(item_twins == 1, "red's sword is drawn as the item (got %d)" % item_twins)
	var body: MeshInstance3D = stickman.get_model().get_node("Skeleton/Body") as MeshInstance3D
	var body_twin: MeshInstance3D = body.get_child(0) as MeshInstance3D
	expect(body_twin.get_node_or_null(body_twin.skeleton) == stickman.get_skeleton(), "the body twin is skinned to the same skeleton")
	# A rebuild (new character or body) re-creates them.
	stickman.character = load("res://addons/stickframe/core/model/presets/blue.tres") as SFCharacter
	stickman.rebuild_now()
	var after: int = 0
	for node: Node in stickman.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta(SFPixelView.TWIN_META):
			after += 1
	expect(after > 0, "twins come back after a rebuild")
	expect(view.get_active_palette().ramp[3].is_equal_approx(stickman.character.colour), "the palette follows the character")
	view.negative = true
	expect(view.get_active_palette().ramp[3].is_equal_approx(stickman.character.colour.inverted()), "negative switches to the mirror-match palette")
	view.free()
	var left: int = 0
	for node: Node in stickman.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta(SFPixelView.TWIN_META) and not node.is_queued_for_deletion():
			left += 1
	expect(left == 0, "removing the view removes its twins")
	stickman.free()


## Pixel scale per camera (#24).
func _check_camera_scale() -> void:
	var view := SFPixelView.new()
	var plain := Camera3D.new()
	plain.projection = Camera3D.PROJECTION_ORTHOGONAL
	plain.size = 2.0
	view.follow_camera = plain
	expect(is_equal_approx(view.get_pixels_per_metre(), view.look.pixels_per_metre), "a plain camera uses the look's pixel scale")
	var close := SFCamera.new()
	close.projection = Camera3D.PROJECTION_ORTHOGONAL
	close.size = 1.0
	close.pixels_per_metre = 160.0
	view.follow_camera = close
	view.resolution = Vector2i(200, 100)
	expect(is_equal_approx(view.get_pixels_per_metre(), 160.0), "an SFCamera brings its own pixel scale")
	expect(view.get_fitted_resolution() == Vector2i(320, 160), "fit to camera: 1 m × 160 px/m high, the width from the aspect (got %s)" % view.get_fitted_resolution())
	var wide := SFCamera.new()
	wide.projection = Camera3D.PROJECTION_PERSPECTIVE
	wide.fov = 90.0
	wide.focus_distance = 2.0
	view.follow_camera = wide
	expect(view.get_fitted_resolution().y == roundi(4.0 * view.look.pixels_per_metre), "a perspective camera measures at its focus distance")
	view.max_fit_height = 64
	expect(view.get_fitted_resolution().y == 64, "the fitted height is capped")
	for n: Object in [view, plain, close, wide]:
		n.free()


## The optional outline adds a ring of one colour around the silhouette, nothing else (#24).
func _check_outline() -> void:
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	stickman.rebuild_now()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0.2, 1.0, 10)
	camera.size = 2.6
	root.add_child(camera)
	var view := SFPixelView.new()
	view.resolution = Vector2i(100, 100)
	view.follow_camera = camera
	root.add_child(view)
	view.subject = stickman
	await process_frame
	var plain: Image = await view.render_image()
	var outlined := view.look.duplicate() as SFPixelLook
	outlined.outline_enabled = true
	outlined.outline_colour = Color(0, 1, 0)
	view.look = outlined
	var lined: Image = await view.render_image()
	var added: int = 0
	var changed: int = 0
	var green: bool = true
	for y in plain.get_height():
		for x in plain.get_width():
			var a: Color = plain.get_pixel(x, y)
			var b: Color = lined.get_pixel(x, y)
			if a.a < 0.5 and b.a >= 0.5:
				added += 1
				green = green and b.is_equal_approx(Color(0, 1, 0))
			elif a.a >= 0.5 and not a.is_equal_approx(b):
				changed += 1
	expect(added > 50 and green and changed == 0, "the outline adds %d green pixels around the body and changes none of it (%d)" % [added, changed])
	view.queue_free()
	camera.queue_free()
	stickman.queue_free()
