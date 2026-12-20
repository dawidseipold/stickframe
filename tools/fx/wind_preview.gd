extends SceneTree
## Wind variants (#186) side by side: one row per variant, selected ticks across, with a baked
## drawing of the character for scale. CPU wind; the figure needs a renderer.
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/fx/wind_preview.gd -- [out.png]

const NAMES: Array[String] = ["A gust (wind blade)", "B tornado with dust", "C shockwave ring", "D storm gust, wide", "E small nature whirlwind, in front"]
const HAND := Vector2(0.35, 1.25)  # point-anchored wind starts here from the figure's feet: forward, up (metres)
const TICKS: Array[int] = [2, 6, 12, 20, 30, 42, 56]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://wind_preview.png"
	await process_frame
	var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
	var figure: Dictionary = {}
	if DisplayServer.get_name() != "headless":
		figure = await _bake_figure(load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter)
	var variants: Array[SFWindSettings] = _variants()
	var cell := Vector2i(260, 150)
	var gap: int = 4
	var sheet := Image.create_empty(TICKS.size() * (cell.x + gap) + gap, variants.size() * (cell.y + gap) + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(Color8(20, 20, 24))
	var feet := Vector2(50, cell.y - 10)
	var start: int = Time.get_ticks_msec()
	for row in variants.size():
		var s: SFWindSettings = variants[row]
		var on_ground: bool = s.starts_on_ground()
		var sim := SFWindSim.new(s, 0.0 if on_ground else HAND.y)
		var point: Vector2 = feet if on_ground else feet + Vector2(HAND.x, -HAND.y) / pixel
		var scale: float = float(s.length_ticks) / 66.0
		for n in TICKS.size():
			sim.run_to(int(TICKS[n] * scale))
			var frame := Image.create_empty(cell.x, cell.y, false, Image.FORMAT_RGBA8)
			frame.fill(Color8(36, 37, 43))
			var wind: Image = sim.render(cell, pixel, point)
			if not s.in_front:
				frame.blend_rect(wind, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
			if not figure.is_empty():
				var img: Image = figure[&"image"]
				frame.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((feet - (figure[&"pivot"] as Vector2)).round()))
			if s.in_front:
				frame.blend_rect(wind, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, cell), Vector2i(gap + n * (cell.x + gap), gap + row * (cell.y + gap)))
	print("render ms ", Time.get_ticks_msec() - start)
	sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_path)
	print("rows ", NAMES, ", wrote ", ProjectSettings.globalize_path(out_path))
	quit()


func _variants() -> Array[SFWindSettings]:
	var a := SFWindSettings.new()
	var b := SFWindSettings.new()
	b.shape = SFWindSettings.Shape.TORNADO
	b.start_distance = 1.3
	b.count = 220
	b.active_ticks = 70
	b.grow_ticks = 16
	b.trail_ticks = 6
	b.dust_count = 40
	var c := SFWindSettings.new()
	c.shape = SFWindSettings.Shape.RING
	c.start_distance = 0.3
	c.count = 36
	c.active_ticks = 24
	c.ring_radius = 1.7
	c.fade_ticks = 14
	var d := SFWindSettings.new()
	d.colour = SFWindSettings.Colour.STORM
	d.count = 90
	d.gust_height = 1.6
	d.crescent = 0.6
	d.width = 2
	d.speed = 7.0
	d.trail_ticks = 7
	d.wobble = 0.1
	var e := SFWindSettings.new()
	e.shape = SFWindSettings.Shape.TORNADO
	e.colour = SFWindSettings.Colour.NATURE
	e.start_distance = 0.0
	e.count = 90
	e.tornado_height = 1.0
	e.top_radius = 0.5
	e.base_radius = 0.3
	e.drift = 0.0
	e.spin = 0.4
	e.dust_count = 0
	e.active_ticks = 60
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
	clip.id = &"wind_preview"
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
