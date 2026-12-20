extends "res://tests/sf_test_suite.gd"
## The Bake workspace (#196): clips of the picked character from the library, the bake profile in
## fold cards bound to the character's SFBakeProfile, the Bake button and the preview. Headless
## for the UI; with a renderer (lavapipe under xvfb) it also bakes two clips and plays one:
##   godot --headless --path . --script res://tests/test_bake_workspace.gd
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/test_bake_workspace.gd

const LIB: String = "user://test_bake_workspace/lib"
const OUT: String = "user://test_bake_workspace/out/{character}"


func _initialize() -> void:
	SFUiKit.use(SFUiStyle.new())
	_write_library()
	var ws := SFBakeWorkspace.new()
	ws.settings = SFPosingSettings.new()
	ws.settings.library_root = LIB
	ws.theme = SFUiKit.make_theme()
	root.add_child(ws)
	ws.size = Vector2(1400, 800)
	await process_frame
	expect(ws.select_character(&"red"), "red can be picked")
	expect(ws.get_clip_paths().size() == 2, "red's two clips are listed, not blue's (%d)" % ws.get_clip_paths().size())
	expect(ws._bake_button.disabled, "nothing picked: Bake is off")
	for path in ws.get_clip_paths():
		ws.set_picked(path, true)
	expect(not ws._bake_button.disabled and ws._bake_button.text == "Bake 2 clips", "two picked: Bake 2 clips")
	expect(ws._all_toggle.button_pressed, "All clips shows that every clip is picked")
	var profile: SFBakeProfile = ws.get_profile()
	expect(profile != null and ws.get_profile() == (load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter).bake, "the profile is red's own")
	var canvas: SFFoldCard = ws.get_card(&"canvas")
	var width := canvas.find_child("canvas0", true, false) as HSlider
	width.value = 320.0
	expect(profile.canvas.x == 320 and canvas.get_summary().begins_with("320"), "the canvas width slider sets the profile and the folded summary (%s)" % canvas.get_summary())
	expect(not ws.get_card(&"output").is_open() and ws.get_card(&"output").get_summary().contains("red"), "Output is folded and shows where the files go")
	expect(ws.select_character(&"blue") and ws.get_clip_paths().size() == 1, "blue shows its own clip")
	ws.select_character(&"red")
	profile = ws.get_profile()
	if DisplayServer.get_name() == "headless":
		print("skip bake checks: no renderer (run under xvfb with --rendering-driver vulkan)")
	else:
		profile.effects_on = false
		profile.output_dir = OUT
		for path in ws.get_clip_paths():
			ws.set_picked(path, true)
		var written: PackedStringArray = await ws.bake_picked()
		expect(written.size() == 2 and FileAccess.file_exists(written[0]), "both picked clips are baked and written (%s)" % ", ".join(written))
		expect(ws._results.get_child_count() == 2, "one result row per clip")
		var shown: SFGameAnimation = ws.get_shown()
		expect(shown != null and ws._sprite.texture != null, "the last baked clip plays in the preview")
		ws._process(0.05)
		expect(ws._player.local_tick > 0, "the preview moves on game ticks")
		ws.set_show_sheet(true)
		expect(ws._sheet_rect.visible and not ws._sprite.visible and ws._sheet_rect.texture == shown.sheet, "Sheet shows the whole sheet")
	ws.queue_free()
	await process_frame
	finish()


func _write_library() -> void:
	DirAccess.make_dir_recursive_absolute(LIB + "/red")
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = red
	stickman.rebuild_now()
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), red.body)
	rig.reset_all()
	rig.put_on_ground()
	for spec: Array in [[&"red", &"idle_a"], [&"red", &"idle_b"], [&"blue", &"wave"]]:
		var clip := SFAnimation.new()
		clip.id = spec[1]
		clip.character = spec[0]
		for frame in [0, 6]:
			var key := SFKey.new()
			key.frame = frame
			key.pose = rig.capture()
			clip.add_key(key)
		ResourceSaver.save(clip, LIB.path_join("red" if spec[0] == &"red" else "").path_join(String(spec[1]) + ".tres"))
	stickman.queue_free()
