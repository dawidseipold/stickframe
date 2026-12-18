extends "res://tests/sf_test_suite.gd"
## Pixel look (#23): palettes and the pixel twins. The pictures themselves need a GPU:
## tests/manual/compare_pixel_look.gd and tests/manual/render_pixel_look.gd.
## Run: godot --headless --path . --script res://tests/test_render.gd


func _initialize() -> void:
	_check_palette()
	_check_snap()
	await _check_twins()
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
