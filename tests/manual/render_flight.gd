extends SceneTree
## Renders Dawid's blue jump (tests/data/jump_blue_dawid.tres, #89) in the side view, every frame
## from 0 to 40: once with straight inbetweens (old) and once with the Momentum flight, before and
## after "Move landing key here". Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_flight.gd
## Writes user://flight/<variant>_<frame>.png.


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await process_frame
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	ws.set_character(load("res://addons/stickframe/core/model/presets/blue.tres") as SFCharacter)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://flight"))
	ws._set_view(SFPoseWorkspace.View.SIDE)
	ws._zoom = 4.2
	ws._focus = Vector3(8.0, 2.6, 0)
	ws._update_camera()
	for variant in ["old", "momentum", "moved"]:
		var a: SFAnimation = SFData.load_resource("res://tests/data/jump_blue_dawid.tres") as SFAnimation
		ws.set_clip(a)
		if variant == "old":
			for k in a.keys:
				k.airborne = false
		if variant == "moved":
			ws.set_frame(10)
			ws.move_landing_key()
		ws._stepped_box.button_pressed = true
		var length: int = SFClipTiming.get_length_frames(a)
		for f in range(0, 41):
			ws.set_frame(mini(f, length - 1))
			for _i in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://flight/%s_%02d.png" % [variant, f])
		print("wrote ", variant)
	quit()
