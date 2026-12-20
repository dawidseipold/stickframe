extends SceneTree
## Water variants (#184) side by side: one row per variant, selected ticks across, with a baked
## drawing of the character for scale. CPU water; the figure needs a renderer.
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/fx/water_preview.gd -- [out.png]

const NAMES: Array[String] = ["A stream (water whip)", "B geyser", "C wave (sea)", "D splash (clear)", "E orb burst (poison)"]
const HAND := Vector2(0.35, 1.25)  # point-anchored water starts here from the figure's feet: forward, up (metres)
const TICKS: Array[int] = [2, 8, 14, 22, 32, 44, 58]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://water_preview.png"
	await process_frame
	var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
	var figure: Dictionary = {}
	if DisplayServer.get_name() != "headless":
		figure = await _bake_figure(load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter)
	var variants: Array[SFWaterSettings] = _variants()
	var cell := Vector2i(260, 150)
	var gap: int = 4
	var sheet := Image.create_empty(TICKS.size() * (cell.x + gap) + gap, variants.size() * (cell.y + gap) + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(Color8(20, 20, 24))
	var feet := Vector2(50, cell.y - 10)
	var start: int = Time.get_ticks_msec()
	for row in variants.size():
		var s: SFWaterSettings = variants[row]
		var on_ground: bool = s.starts_on_ground()
		var sim := SFWaterSim.new(s, 0.0 if on_ground else HAND.y)
		var point: Vector2 = feet if on_ground else feet + Vector2(HAND.x, -HAND.y) / pixel
		var scale: float = float(s.length_ticks) / 66.0
		for n in TICKS.size():
			sim.run_to(int(TICKS[n] * scale))
			var frame := Image.create_empty(cell.x, cell.y, false, Image.FORMAT_RGBA8)
			frame.fill(Color8(36, 37, 43))
			var water: Image = sim.render(cell, pixel, point)
			if not s.in_front:
				frame.blend_rect(water, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
			if not figure.is_empty():
				var img: Image = figure[&"image"]
				frame.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((feet - (figure[&"pivot"] as Vector2)).round()))
			if s.in_front:
				frame.blend_rect(water, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, cell), Vector2i(gap + n * (cell.x + gap), gap + row * (cell.y + gap)))
	print("render ms ", Time.get_ticks_msec() - start)
	sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_path)
	print("rows ", NAMES, ", wrote ", ProjectSettings.globalize_path(out_path))
	quit()


func _variants() -> Array[SFWaterSettings]:
	var a := SFWaterSettings.new()
	var b := SFWaterSettings.new()
	b.shape = SFWaterSettings.Shape.GEYSER
	b.start_distance = 1.4
	b.direction_degrees = 0.0
	b.spread_degrees = 5.0
	b.speed = 8.5
	b.count = 900
	b.emit_ticks = 30
	b.life = 70
	var c := SFWaterSettings.new()
	c.shape = SFWaterSettings.Shape.WAVE
	c.colour = SFWaterSettings.Colour.SEA
	c.start_distance = 0.5
	c.count = 1400
	c.emit_ticks = 36
	c.life = 40
	var d := SFWaterSettings.new()
	d.shape = SFWaterSettings.Shape.SPLASH
	d.colour = SFWaterSettings.Colour.CLEAR
	d.start_distance = 0.6
	d.direction_degrees = 0.0
	d.speed = 4.5
	d.count = 400
	d.emit_ticks = 4
	d.life = 45
	d.drop_radius = 0.08
	var e := SFWaterSettings.new()
	e.shape = SFWaterSettings.Shape.ORB
	e.colour = SFWaterSettings.Colour.POISON
	e.start_distance = 0.7
	e.count = 500
	e.emit_ticks = 12
	e.life = 35
	e.in_front = true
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
	clip.id = &"water_preview"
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
