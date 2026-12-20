extends SceneTree
## Ice attack preview (#208): renders one attack frame by frame (on its step ticks) as PNGs, the
## anchor's ground point a little in from the left, with a baked drawing of a test character for
## scale when a renderer is available. CPU ice; the figure needs a renderer.
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/fx/ice_preview.gd -- <out_dir> [attack] [push] [palette] [seed]
## attack: wave | stepped | crown | wall | rain | lance | barrage (default wave); push: fall | side;
## palette: cyan | natural | glacier | dark_teal | frost | cursed.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://ice_preview"
	var attack: String = args[1] if args.size() > 1 else "wave"
	await process_frame
	var s := SFIceSettings.new()
	match attack:
		"stepped":
			s.rhythm = SFIceSettings.Rhythm.STEPPED
		"crown":
			s.attack = SFIceSettings.Attack.CROWN
		"wall":
			s.attack = SFIceSettings.Attack.WALL
		"rain":
			s.attack = SFIceSettings.Attack.RAIN
		"lance":
			s.attack = SFIceSettings.Attack.LANCE
		"barrage":
			s.attack = SFIceSettings.Attack.BARRAGE
	if args.size() > 2 and args[2] == "side":
		s.push = SFIceSettings.Push.SIDE
	if args.size() > 3:
		s.palette = SFIceSettings.Palette.keys().find(args[3].to_upper()) as SFIceSettings.Palette
	if args.size() > 4:
		s.rng_seed = int(args[4])
	var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
	var figure: Dictionary = {}
	if DisplayServer.get_name() != "headless":
		figure = await _bake_figure(load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter)
	var bounds: Rect2 = SFIceSim.get_bounds(s, pixel)
	# Show from a little behind the caster to the far end, full height.
	var size := Vector2i(int(bounds.end.x + 60.0), int(-bounds.position.y + 24.0))
	var feet := Vector2(60.0, size.y - 12.0)
	if s.attack == SFIceSettings.Attack.CROWN:
		size.x = int(bounds.size.x)
		feet.x = size.x * 0.5
	var view := Basis.from_euler(Vector3(deg_to_rad(-14.0), 0.0, 0.0))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var sim := SFIceSim.new(s)
	var frame: int = 0
	var started: int = Time.get_ticks_msec()
	for t in range(0, s.length_ticks, s.step_ticks):
		sim.run_to(t)
		var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		var ice: Image = sim.render(size, pixel, feet, 1, view)
		if not s.in_front:
			img.blend_rect(ice, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
		if not figure.is_empty():
			var fig: Image = figure[&"image"]
			img.blend_rect(fig, Rect2i(Vector2i.ZERO, fig.get_size()), Vector2i((feet - (figure[&"pivot"] as Vector2)).round()))
		if s.in_front:
			img.blend_rect(ice, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
		img.save_png("%s/%03d.png" % [out_dir, frame])
		frame += 1
	print("%s: %d frames %s in %.1f s, wrote %s" % [attack, frame, size, (Time.get_ticks_msec() - started) / 1000.0, ProjectSettings.globalize_path(out_dir)])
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
	clip.id = &"ice_preview"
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
