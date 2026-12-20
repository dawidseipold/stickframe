extends SceneTree
## Sparks at random places and in random directions, like a fight without the fighters (#200):
## writes one PNG per tick for a GIF. CPU sparks, runs headless.
##   godot --headless --path . --script res://tools/fx/spark_fight_gif.gd -- <out_dir> [seconds]

const CANVAS := Vector2i(320, 180)
const GROUND_Y: int = 168
const CLASHES_PER_SECOND: float = 2.5


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://spark_fight"
	var seconds: float = float(args[1]) if args.size() > 1 else 6.0
	DirAccess.make_dir_recursive_absolute(out_dir)
	var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var ticks: int = int(seconds * 60.0)
	var clashes: Array[Dictionary] = []
	var next: float = 0.0
	while next < ticks:
		var s := SFSparkSettings.new()
		s.rng_seed = rng.randi()
		s.mode = SFSparkSettings.Mode.SCRAPE if rng.randf() < 0.35 else SFSparkSettings.Mode.IMPACT
		if s.mode == SFSparkSettings.Mode.SCRAPE:
			s.cone_degrees = 40.0
			s.burst_ticks = rng.randi_range(5, 9)
			s.count = rng.randi_range(50, 90)
			s.speed = rng.randf_range(11.0, 15.0)
		else:
			s.count = rng.randi_range(30, 70)
			s.speed = rng.randf_range(8.0, 13.0)
		s.second_spray = 0.0 if rng.randf() < 0.3 else rng.randf_range(0.3, 0.5)
		var at := Vector2(rng.randf_range(60.0, CANVAS.x - 60.0), rng.randf_range(50.0, GROUND_Y - 40.0))
		var angle: float = rng.randf_range(-PI, PI)
		var aim := Vector2(sin(angle), cos(angle))
		var ground_below: float = (GROUND_Y - at.y) * pixel
		if rng.randf() < 0.2:
			# A blade striking the floor: the spray bounces off the ground.
			at.y = GROUND_Y - 1
			ground_below = pixel
			aim = Vector2(rng.randf_range(-1.0, 1.0), -1.0).normalized()
			s.reflect = true
			s.second_spray = 0.0
		clashes.append({&"tick": int(next), &"at": at, &"sim": SFSparkSim.new(s, ground_below, aim)})
		next += rng.randf_range(0.4, 1.6) * 60.0 / CLASHES_PER_SECOND
	for t in ticks:
		var frame := Image.create_empty(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
		frame.fill(Color8(36, 37, 43))
		frame.fill_rect(Rect2i(0, GROUND_Y + 1, CANVAS.x, CANVAS.y - GROUND_Y - 1), Color8(28, 28, 33))
		for c in clashes:
			var sim: SFSparkSim = c[&"sim"]
			var local: int = t - int(c[&"tick"])
			if local < 0 or local >= sim.settings.length_ticks:
				continue
			sim.run_to(local)
			var img: Image = sim.render(CANVAS, pixel, c[&"at"])
			frame.blend_rect(img, Rect2i(Vector2i.ZERO, CANVAS), Vector2i.ZERO)
		frame.resize(CANVAS.x * 3, CANVAS.y * 3, Image.INTERPOLATE_NEAREST)
		frame.save_png(out_dir.path_join("f%04d.png" % t))
	print("clashes ", clashes.size(), ", wrote ", ticks, " frames to ", ProjectSettings.globalize_path(out_dir))
	quit()
