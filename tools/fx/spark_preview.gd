extends SceneTree
## Spark variants (#180) side by side: one row per variant, selected ticks across, with a baked
## drawing of the character for scale (burst at sword height in front of it). CPU sparks; the
## figure needs a renderer.
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/fx/spark_preview.gd -- [out.png]

const TICKS: Array[int] = [0, 2, 4, 7, 11, 16, 22]
const POINT := Vector2(0.55, 1.35)  # burst point from the figure's feet: forward, up (metres)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://spark_preview.png"
	await process_frame
	var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
	var figure: Dictionary = {}
	if DisplayServer.get_name() != "headless":
		figure = await _bake_figure(load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter)
	var variants: Array[SFSparkSettings] = _variants()
	var cell := Vector2i(150, 110)
	var gap: int = 4
	var sheet := Image.create_empty(TICKS.size() * (cell.x + gap) + gap, variants.size() * (cell.y + gap) + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(Color8(20, 20, 24))
	var feet := Vector2(cell.x * 0.35, cell.y - 8)
	var point: Vector2 = feet + Vector2(POINT.x, -POINT.y) / pixel
	for row in variants.size():
		var sim := SFSparkSim.new(variants[row], POINT.y)
		for n in TICKS.size():
			sim.run_to(TICKS[n])
			var frame := Image.create_empty(cell.x, cell.y, false, Image.FORMAT_RGBA8)
			frame.fill(Color8(36, 37, 43))
			if not figure.is_empty():
				var img: Image = figure[&"image"]
				var at: Vector2 = feet - (figure[&"pivot"] as Vector2)
				frame.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(at.round()))
			var sparks: Image = sim.render(cell, pixel, point)
			frame.blend_rect(sparks, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, cell), Vector2i(gap + n * (cell.x + gap), gap + row * (cell.y + gap)))
	sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_path)
	print("rows A clash, B burst up, C all around, D heavy shower, E blue clash; ticks ", TICKS, ", wrote ", ProjectSettings.globalize_path(out_path))
	quit()


func _variants() -> Array[SFSparkSettings]:
	var a := SFSparkSettings.new()
	var b := SFSparkSettings.new()
	b.direction_degrees = 0.0
	b.cone_degrees = 35.0
	b.count = 120
	b.speed = 10.0
	var c := SFSparkSettings.new()
	c.cone_degrees = 180.0
	c.count = 90
	c.speed = 5.0
	c.gravity = 4.0
	var d := SFSparkSettings.new()
	d.count = 220
	d.speed = 8.0
	d.life = 34
	d.bounce = 0.45
	d.cone_degrees = 50.0
	var e := SFSparkSettings.new()
	e.colour = SFSparkSettings.Colour.BLUE
	return [a, b, c, d, e]


func _bake_figure(character: SFCharacter) -> Dictionary:
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = character
	stickman.rebuild_now()
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), character.body)
	rig.reset_all()
	rig.put_on_ground()
	var key := SFKey.new()
	key.pose = rig.capture()
	var clip := SFAnimation.new()
	clip.id = &"explosion_preview"
	clip.add_key(key)
	stickman.queue_free()
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	profile.both_facings = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var result: SFSpriteBaker.Result = await baker.bake(character, clip, profile)
	baker.queue_free()
	if result.animation == null:
		return {}
	return {&"image": result.sheet.get_region(result.animation.frame_rects[0]), &"pivot": result.animation.pivots[0]}
