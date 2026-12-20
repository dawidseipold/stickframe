extends SceneTree
## Ice variants (#182) side by side: one row per variant, its growth, hold and ending across, with
## a baked drawing of the character for scale. CPU ice; the figure needs a renderer.
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/fx/ice_preview.gd -- [out.png]

const NAMES: Array[String] = ["A spike wave, shatter", "B cluster", "C ring (prison), melt", "D frost, big spikes", "E dark ice cluster in the air"]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://ice_preview.png"
	await process_frame
	var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
	var figure: Dictionary = {}
	if DisplayServer.get_name() != "headless":
		figure = await _bake_figure(load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter)
	var variants: Array[SFIceSettings] = _variants()
	var cols: int = 7
	var cell := Vector2i(230, 130)
	var gap: int = 4
	var sheet := Image.create_empty(cols * (cell.x + gap) + gap, variants.size() * (cell.y + gap) + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(Color8(20, 20, 24))
	var feet := Vector2(40, cell.y - 10)
	for row in variants.size():
		var s: SFIceSettings = variants[row]
		var sim := SFIceSim.new(s)
		var e: int = (s.count - 1) * s.stagger_ticks + s.grow_ticks + s.hold_ticks
		var grown: int = (s.count - 1) * s.stagger_ticks + s.grow_ticks
		var ticks: Array[int] = [1, grown / 3, grown * 2 / 3, grown + 4, e + 3, e + s.end_ticks / 3, e + s.end_ticks * 2 / 3]
		for n in cols:
			sim.run_to(ticks[n])
			var frame := Image.create_empty(cell.x, cell.y, false, Image.FORMAT_RGBA8)
			frame.fill(Color8(36, 37, 43))
			var ice: Image = sim.render(cell, pixel, feet)
			if not s.in_front:
				frame.blend_rect(ice, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
			if not figure.is_empty():
				var img: Image = figure[&"image"]
				frame.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((feet - (figure[&"pivot"] as Vector2)).round()))
			if s.in_front:
				frame.blend_rect(ice, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, cell), Vector2i(gap + n * (cell.x + gap), gap + row * (cell.y + gap)))
	sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_path)
	print("rows ", NAMES, ", wrote ", ProjectSettings.globalize_path(out_path))
	quit()


func _variants() -> Array[SFIceSettings]:
	var a := SFIceSettings.new()
	var b := SFIceSettings.new()
	b.layout = SFIceSettings.Layout.CLUSTER
	b.count = 14
	b.start_distance = 1.6
	b.length_range = Vector2(0.4, 1.3)
	b.stagger_ticks = 1
	b.lean_degrees = 20.0
	var c := SFIceSettings.new()
	c.layout = SFIceSettings.Layout.RING
	c.count = 10
	c.start_distance = 2.2
	c.radius = 0.6
	c.length_range = Vector2(1.2, 1.9)
	c.lean_degrees = 12.0
	c.lean_spread = 6.0
	c.ending = SFIceSettings.Ending.MELT
	c.stagger_ticks = 1
	var d := SFIceSettings.new()
	d.colour = SFIceSettings.Colour.FROST
	d.count = 6
	d.length_range = Vector2(0.9, 2.2)
	d.thickness = 0.18
	d.reach = 3.2
	d.stagger_ticks = 3
	var e := SFIceSettings.new()
	e.layout = SFIceSettings.Layout.CLUSTER
	e.colour = SFIceSettings.Colour.DARK_ICE
	e.cluster_height = 1.3
	e.start_distance = 1.8
	e.count = 16
	e.length_range = Vector2(0.3, 0.9)
	e.stagger_ticks = 1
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
