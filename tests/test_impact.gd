extends "res://tests/sf_test_suite.gd"
## Impact frames (#33). Headless: strength from the hit's facts, bands, presets, seeded variety,
## the view's sequence timing. With a renderer it also draws every block and checks the pixels
## are flat (only the palette's colours) and that the same plan draws the same pixels:
##   godot --headless --path . --script res://tests/test_impact.gd
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/test_impact.gd


func _initialize() -> void:
	_check_strength()
	_check_plans()
	await process_frame
	await _check_view()
	if DisplayServer.get_name() == "headless":
		print("skip render checks: no renderer (run under xvfb with --rendering-driver vulkan)")
	else:
		await _check_pixels()
	finish()


func _check_strength() -> void:
	var rules := SFImpactRules.make_default()
	var none := SFImpactContext.new()
	expect(rules.intensity_of(none) == 0.0, "a hit with no facts has no strength")
	var big := SFImpactContext.new()
	big.damage = 100.0
	big.combo = 20
	big.force = 9000.0
	big.velocity = 40.0
	big.heavy = true
	expect(rules.intensity_of(big) == 1.0, "everything at full is full strength (clamped)")
	var mid := SFImpactContext.new()
	mid.damage = 15.0
	mid.force = 1500.0
	var expected: float = 0.35 * 0.5 + 0.3 * 0.5
	expect(is_equal_approx(rules.intensity_of(mid), expected), "strength is the weighted sum of the facts (%.3f)" % rules.intensity_of(mid))
	mid.heavy = true
	expect(is_equal_approx(rules.intensity_of(mid), expected + 0.25), "a strong attack adds its bonus")
	var forced := SFImpactContext.from_event({&"strength": 0.8, &"preset": ""}, 7)
	expect(is_equal_approx(rules.intensity_of(forced), 0.8) and forced.rng_seed == 7, "an impact event's strength wins over the facts")
	expect(rules.band_for(0.1).name == &"light" and rules.band_for(0.5).name == &"medium" and rules.band_for(0.9).name == &"heavy", "strength picks the band")


func _check_plans() -> void:
	var rules := SFImpactRules.make_default()
	var c := SFImpactContext.new()
	c.strength = 0.9
	c.rng_seed = 42
	var a: SFImpactPlan = SFImpactDirector.plan(c, rules)
	var b: SFImpactPlan = SFImpactDirector.plan(c, rules)
	expect(a.get_blocks() == b.get_blocks() and a.frames == b.frames, "the same hit and seed give the same plan")
	expect(a.frames.size() >= 4 and a.frames.size() <= 6, "a heavy hit gets the full sequence (%d frames)" % a.frames.size())
	expect(["black", "white", "white_lines"].has(String(a.frames[0][&"block"])), "a heavy sequence opens with a flash (%s)" % a.get_blocks())
	var repeats := false
	var ticks_ok := true
	for i in a.frames.size():
		ticks_ok = ticks_ok and int(a.frames[i][&"ticks"]) >= 2 and int(a.frames[i][&"ticks"]) <= 3
		if i > 0:
			repeats = repeats or a.frames[i][&"block"] == a.frames[i - 1][&"block"]
	expect(not repeats, "a block never follows itself")
	expect(ticks_ok, "impact frames are on ones: 2-3 ticks each")
	expect(a.hitstop_ticks == 10 and a.shake_amount > 0.0, "a heavy hit suggests hitstop and shake")
	var differs := false
	for s in range(1, 8):
		c.rng_seed = 42 + s
		var other: SFImpactPlan = SFImpactDirector.plan(c, rules)
		differs = differs or other.get_blocks() != a.get_blocks() or other.frames[0][&"seed"] != a.frames[0][&"seed"]
	expect(differs, "another seed gives another sequence: no two hits look the same")
	var light := SFImpactContext.new()
	light.strength = 0.1
	var lp: SFImpactPlan = SFImpactDirector.plan(light, rules)
	expect(lp.frames.size() <= 1 and lp.band == &"light" and lp.shake_amount == 0.0, "a light hit gets at most one frame and no shake")
	var preset := SFImpactContext.from_event({&"strength": 0.2, &"preset": "heavy_classic"})
	var pp: SFImpactPlan = SFImpactDirector.plan(preset, rules)
	expect(pp.get_blocks() == PackedStringArray(["black", "white_lines", "black_spikes", "palette", "cone"]) and pp.band == &"heavy_classic", "a preset plays as it is")
	var all_known := true
	for band in rules.bands:
		for block in band.blocks + band.openers:
			all_known = all_known and SFImpactRules.BLOCKS.has(block)
	expect(all_known, "the default bands use only blocks the view can draw")


func _check_view() -> void:
	var view := SFImpactView.new()
	root.add_child(view)
	var shown: Array[StringName] = []
	var done: Array[bool] = [false]
	view.frame_shown.connect(func(_i: int, block: StringName) -> void: shown.append(block))
	view.finished.connect(func() -> void: done[0] = true)
	var p := SFImpactPlan.new()
	p.frames = [{&"block": &"black", &"ticks": 2, &"seed": 1}, {&"block": &"black_spikes", &"ticks": 3, &"seed": 2}]
	view.play(p, Vector2(100, 80), Vector2.RIGHT)
	expect(view.visible and view.is_playing and view.get_block() == &"black", "play shows the first frame")
	view.advance()
	expect(view.get_block() == &"black", "a frame holds for its ticks")
	view.advance()
	expect(view.get_block() == &"black_spikes" and shown == [&"black", &"black_spikes"], "then the next frame")
	view.advance(3)
	expect(done[0] and not view.visible and not view.is_playing, "the sequence ends after its ticks and hides")
	done[0] = false
	view.play(SFImpactPlan.new(), Vector2.ZERO)
	expect(done[0] and not view.visible, "an empty plan finishes right away")
	view.queue_free()
	await process_frame


## Draws each block into an art-pixel viewport and reads the pixels back.
func _check_pixels() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(240, 135)
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	var view := SFImpactView.new()
	view.size = viewport.size
	viewport.add_child(view)
	var figure := Image.create_empty(20, 40, false, Image.FORMAT_RGBA8)
	figure.fill_rect(Rect2i(6, 0, 8, 40), Color.RED)
	var silhouettes: Array[Dictionary] = [{&"texture": ImageTexture.create_from_image(figure), &"position": Vector2(60, 60)}]
	var c := SFImpactPalette.new()
	var allowed: Array[Color] = [c.ink, c.paper, c.hot, c.deep]
	var flat := true
	var drawn := true
	var bad: Array[String] = []
	for block in SFImpactRules.BLOCKS:
		var p := SFImpactPlan.new()
		p.frames = [{&"block": StringName(block), &"ticks": 2, &"seed": 5}]
		view.play(p, Vector2(110, 70), Vector2(1, -0.3), silhouettes)
		var image: Image = await _grab(viewport)
		var colours: Dictionary = {}
		for y in range(0, image.get_height(), 3):
			for x in range(0, image.get_width(), 3):
				var px: Color = image.get_pixel(x, y)
				var ok := false
				for a in allowed:
					ok = ok or (absf(px.r - a.r) < 0.02 and absf(px.g - a.g) < 0.02 and absf(px.b - a.b) < 0.02)
				if not ok:
					bad.append("%s %s" % [block, px])
				flat = flat and ok
				colours[px.to_html(false)] = true
		drawn = drawn and (block == "black" or block == "white" or colours.size() >= 2)
	expect(flat, "every block is flat: only the impact palette's colours, no blending (%s)" % ", ".join(bad.slice(0, 3)))
	expect(drawn, "every block draws a field and shapes")
	var p2 := SFImpactPlan.new()
	p2.frames = [{&"block": &"lightning", &"ticks": 2, &"seed": 9}]
	view.play(p2, Vector2(110, 70), Vector2.RIGHT, silhouettes)
	var first: Image = await _grab(viewport)
	view.play(p2, Vector2(110, 70), Vector2.RIGHT, silhouettes)
	var second: Image = await _grab(viewport)
	expect(first.get_data() == second.get_data(), "the same plan draws the same pixels")
	var p3 := SFImpactPlan.new()
	p3.frames = [{&"block": &"white_lines", &"ticks": 2, &"seed": 9}]
	view.play(p3, Vector2(110, 70), Vector2.RIGHT, silhouettes)
	var lines: Image = await _grab(viewport)
	expect(lines.get_pixel(70, 80).is_equal_approx(c.ink), "the fighter shows as a flat silhouette")
	viewport.queue_free()


func _grab(viewport: SubViewport) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image
