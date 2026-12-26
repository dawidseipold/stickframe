extends SceneTree
## Can the ice be computed while the game runs (#236)? Every distinct ice effect of blue's clips from its first
## tick on, on one thread that may be [constant AHEAD] ticks ahead of the game: how late its worst picture is.
## godot --headless --path . -s res://tools/playtest/ice_pace.gd -- <part> <of how many parts>

const TICK_MS: float = 1000.0 / 60.0
const AHEAD: int = 12


func _initialize() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var part: int = int(words[0]) if words.size() > 0 else 0
	var parts: int = int(words[1]) if words.size() > 1 else 1
	var found: Dictionary = {}
	for name in PTMoves.all_clips(&"blue"):
		var clip: SFStickClip = load(PTMoves.path_of(&"blue", name))
		for e in clip.effects:
			if SFStickEffect.simulation_of(e.kind) == &"ice":
				found["%s size %.2f reach %.2f amount %.2f" % [e.kind, e.size, e.reach, e.amount]] = [clip, e]
	var names: Array = found.keys()
	for i in range(part, names.size(), parts):
		_time(names[i], found[names[i]][0], found[names[i]][1])
	quit()


func _time(name: String, clip: SFStickClip, e: SFStickEffect) -> void:
	var from: int = Time.get_ticks_usec()
	var sim: SFIceSim = SFStickParticles.new()._run_for(clip, e)[&"sim"]
	var setup: float = (Time.get_ticks_usec() - from) / 1000.0
	var ppm: float = SFStickParticles.pixels_per_metre(e)
	var bounds: Rect2 = SFStickParticles.bounds_of_settings(sim.settings, ppm)
	var clock: float = 0.0
	var late: float = 0.0
	var worst: float = 0.0
	var last: int = -1
	for tick in SFStickParticles.length_ticks(e):
		clock = maxf(clock, (tick - AHEAD) * TICK_MS)
		var shown: int = SFIceSim.shown_tick(tick, sim.settings)
		if shown == last:
			continue
		last = shown
		from = Time.get_ticks_usec()
		sim.run_to(shown)
		sim.render(Vector2i(bounds.size.ceil()), 1.0 / ppm, -bounds.position)
		var ms: float = (Time.get_ticks_usec() - from) / 1000.0
		clock += ms
		worst = maxf(worst, ms)
		late = maxf(late, clock - tick * TICK_MS)
	print("%s: setup %.0f ms, worst picture %.0f ms, latest %.0f ms%s" % [name, setup, worst, late, "  LATE" if late > TICK_MS else ""])
