extends SceneTree
## Draws the playtest's clips (#234) with all their effects, tick by tick and in both facings, into
## playtest/baked/ (not in git), so the game only has to show pictures. The game draws a clip that
## has no up-to-date bake by itself, only slowly.
##   godot --headless --path . --script res://tools/playtest/bake_playtest.gd -- [part/parts] [name parts...]
## `part/parts` splits the work between processes. Clips with the 3D lightning need a renderer
## (no --headless; xvfb-run on a server).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part: int = 0
	var parts: int = 1
	var wanted := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.get_slice("/", 0).is_valid_int():
			part = arg.get_slice("/", 0).to_int()
			parts = arg.get_slice("/", 1).to_int()
		else:
			wanted.append(arg)
	DirAccess.make_dir_recursive_absolute(PTBake.DIR)
	var i: int = 0
	for character: StringName in PTMoves.CHARACTERS:
		for clip_name in PTMoves.all_clips(character):
			var id: String = "%s/%s" % [character, clip_name]
			if not wanted.is_empty() and not Array(wanted).any(func(w: String) -> bool: return id.contains(w)):
				continue
			i += 1
			if i % parts != part:
				continue
			var path: String = PTMoves.path_of(character, clip_name)
			if PTBake.is_fresh(character, path):
				continue
			var start: int = Time.get_ticks_msec()
			var clip: SFStickClip = load(path)
			var facings: Array[bool] = [false, true]
			if clip_name.begins_with("ult_"):
				facings = [false]
			var size: int = await PTBake.bake(character, path, clip, facings)
			print("%s  %d ticks  %d kB  %.1f s" % [id, SFStickTiming.length_ticks(clip), size / 1024, (Time.get_ticks_msec() - start) / 1000.0])
	quit()
