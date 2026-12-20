extends SceneTree
## Renders the development of a simulated explosion (#34, #174) as a sheet: selected ticks side by
## side, with a baked drawing of the character for scale. Needs a GPU; "draft" uses the cheap
## preview grid.
##   godot --path . --script res://tools/fx/explosion_preview.gd -- [settings.tres|-] [out.png] [seed] [draft]
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/fx/explosion_preview.gd

const TICKS: Array[int] = [10, 20, 30, 45, 60, 90, 120, 180, 240, 300, 390, 480]
const SIDE := Vector3(0, 0, 1)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var settings: SFExplosionSettings = null
	if args.size() > 0 and args[0] != "-":
		settings = load(args[0]) as SFExplosionSettings
	if settings == null:
		settings = SFExplosionSettings.new()
	var out_path: String = args[1] if args.size() > 1 else "user://explosion_preview.png"
	if args.size() > 2:
		settings.rng_seed = args[2].to_int()
	var draft: bool = args.size() > 3 and args[3] == "draft"
	await process_frame
	if not SFExplosionSim.is_supported():
		printerr("explosion preview needs a GPU (Forward+ or Mobile renderer)")
		quit(1)
		return
	var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
	var bounds: Rect2 = SFExplosionSim.get_bounds(settings, pixel)
	var cell := Vector2i(ceili(bounds.size.x) + 16, ceili(bounds.size.y) + 12)
	var origin := Vector2(-bounds.position.x + 8, -bounds.position.y + 6)
	var figure: Dictionary = {}
	if DisplayServer.get_name() != "headless":
		figure = await _bake_figure(load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter)
	var sim := SFExplosionSim.new(settings, draft)
	var cols: int = 6
	var gap: int = 6
	var rows: int = ceili(float(TICKS.size()) / cols)
	var sheet := Image.create_empty(cols * (cell.x + gap) + gap, rows * (cell.y + gap) + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(Color8(36, 37, 43))
	for n in TICKS.size():
		sim.run_to(TICKS[n])
		var frame := Image.create_empty(cell.x, cell.y, false, Image.FORMAT_RGBA8)
		frame.fill(Color8(36, 37, 43))
		if not figure.is_empty():
			var img: Image = figure[&"image"]
			var at: Vector2 = origin + Vector2(-34, 0) - (figure[&"pivot"] as Vector2)
			frame.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(at.round()))
		var boom: Image = sim.render(cell, pixel, origin)
		frame.blend_rect(boom, Rect2i(Vector2i.ZERO, cell), Vector2i.ZERO)
		sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, cell), Vector2i(gap + (n % cols) * (cell.x + gap), gap + (n / cols) * (cell.y + gap)))
	sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sim.free_gpu()
	sheet.save_png(out_path)
	print("ticks ", TICKS, ", cell ", cell, ", wrote ", ProjectSettings.globalize_path(out_path))
	quit()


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
