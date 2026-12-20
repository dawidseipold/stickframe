extends SceneTree
## Bakes one clip into a sprite sheet and an SFGameAnimation (#25), without opening the editor.
## Needs a renderer (a GPU, or lavapipe under xvfb on Linux):
##   godot --path . --script res://tools/bake/bake.gd -- <character.tres> <clip.tres | walk | run> [out_dir] [--smooth=N]
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/bake/bake.gd -- \
##     res://addons/stickframe/core/model/presets/red.tres walk
## A gait name bakes that cycle of the character's locomotion library as a loop (root motion with
## the cycle's travel). Files go where the character's bake profile says (default
## res://baked/<character>/<clip>.png and .tres), or into [out_dir] when given. --smooth=N also bakes
## N smooth inbetween frames per tick (#138, 2 = 120/s) into <clip>_smooth.png.


func _initialize() -> void:
	var args := PackedStringArray()
	var smooth: int = -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smooth="):
			smooth = a.trim_prefix("--smooth=").to_int()
		else:
			args.append(a)
	if args.size() < 2:
		printerr("usage: -- <character.tres> <clip.tres | walk | run> [out_dir] [--smooth=N]")
		quit(2)
		return
	var character: SFCharacter = SFData.load_resource(args[0]) as SFCharacter
	if character == null:
		printerr("not a character: ", args[0])
		quit(2)
		return
	var clip: SFAnimation
	var loop_from: int = -1
	var travel: float = 0.0
	if args[1].ends_with(".tres"):
		clip = SFData.load_resource(args[1]) as SFAnimation
	elif character.locomotion != null and character.locomotion.find(StringName(args[1])) != null:
		var cycle: SFGaitCycle = character.locomotion.find(StringName(args[1]))
		clip = cycle.clip
		loop_from = 0
		travel = cycle.travel
	if clip == null:
		printerr("no clip: ", args[1])
		quit(2)
		return
	var profile: SFBakeProfile = character.bake if character.bake != null else SFBakeProfile.new()
	if args.size() > 2 or smooth >= 0:
		profile = profile.duplicate() as SFBakeProfile
	if args.size() > 2:
		profile.output_dir = args[2]
	if smooth >= 0:
		profile.smooth_steps_per_tick = smooth

	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	# The root joins the tree only after _initialize returns.
	await process_frame
	var started: int = Time.get_ticks_msec()
	var result: SFSpriteBaker.Result = await baker.bake(character, clip, profile, loop_from, travel)
	for w in result.warnings:
		push_warning(w)
	if result.animation == null:
		printerr("bake failed")
		quit(1)
		return
	var png: String = profile.get_output_path(character.id, clip.id, "png")
	var tres: String = profile.get_output_path(character.id, clip.id, "tres")
	var err: Error = SFSpriteBaker.save(result, png, tres, profile.get_output_path(character.id, clip.id, "json") if profile.write_json else "")
	if err != OK:
		printerr("could not write %s: %s" % [tres, error_string(err)])
		quit(1)
		return
	var anim: SFGameAnimation = result.animation
	print("baked %s: %d frames, %d ticks, sheet %dx%d, %.1f s -> %s" % [clip.id, anim.get_frame_count(), anim.get_length_ticks(),
		result.sheet.get_width(), result.sheet.get_height(), (Time.get_ticks_msec() - started) / 1000.0, ProjectSettings.globalize_path(tres)])
	if anim.has_smooth_frames():
		print("  smooth: %d frames (%d/s), sheet %dx%d" % [anim.smooth.get_frame_count(), anim.smooth.get_rate(),
			result.smooth_sheet.get_width(), result.smooth_sheet.get_height()])
	quit()
