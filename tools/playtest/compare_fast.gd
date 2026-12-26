extends SceneTree
## Compares the C++ loops (SFFast) with the GDScript ones, picture by picture (#236): same pixels, how fast.
## godot --headless --path . -s res://tools/playtest/compare_fast.gd -- <every nth tick> blue:<clip> red:<clip> ...


func _initialize() -> void:
	_compare.call_deferred()


func _compare() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var every: int = maxi(int(words[0]), 1)
	for word in words.slice(1):
		var clip: SFStickClip = load("res://animations/variants/%s.tres" % word.replace(":", "/"))
		var particles: Array[SFStickParticles] = [SFStickParticles.new(), SFStickParticles.new()]
		var cost := PackedFloat64Array([0.0, 0.0])
		var differ: int = 0
		var pictures: int = 0
		for tick in range(0, SFStickTiming.length_ticks(clip), every):
			var drawn: Array = []
			for fast in 2:
				SFFast.enabled = fast == 1
				var from: int = Time.get_ticks_usec()
				drawn.append(await PTBake.draw_tick(clip, tick, false, particles[fast]))
				cost[fast] += (Time.get_ticks_usec() - from) / 1000.0
			pictures += 1
			differ += int(drawn[0] != drawn[1])
		SFFast.enabled = true
		print("%s: %d of %d pictures differ, GDScript %.1f ms, C++ %.1f ms each" % [word, differ, pictures, cost[0] / pictures, cost[1] / pictures])
	quit()
