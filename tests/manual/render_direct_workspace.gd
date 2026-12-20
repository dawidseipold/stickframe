extends SceneTree
## Renders the Direct workspace (#35): two actors, a camera placed from the free view, a second one
## piloted closer, in the free view and through the camera. Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_direct_workspace.gd
## Writes user://direct_free.png, user://direct_through.png and user://direct_program.png (two shots,
## a slow-mo, the edited picture in the middle of a whip) and user://direct_film.png (speed lines and a
## vignette through camera 2, the shutter half closed).


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	await process_frame
	var ws := SFDirectWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	ws.add_camera_from_view()
	ws._free.yaw = -0.6
	ws._free.distance = 4.0
	ws._sync_view()
	var cam: SFCameraData = ws.add_camera_from_view()
	ws._card._letterbox.value = 0.4
	ws._free.yaw = 0.9
	ws._free.distance = 9.0
	ws._free.pitch = -0.35
	ws.set_tick(0)
	ws._thirds_button.button_pressed = true
	await _shot("direct_free")
	ws.look_through(1)
	ws._card._fisheye.value = 0.35
	await _shot("direct_through")
	ws.look_through(-1)
	ws.set_tick(0)
	ws.select_camera(0)
	ws.add_shot()
	ws.set_tick(70)
	ws.select_camera(1)
	var shot: SFShot = ws.add_shot()
	shot.transition = SFShot.Transition.WHIP
	shot.transition_ticks = 14
	ws.set_tick(110)
	ws.add_speed_span()
	ws.set_program(true)
	ws.set_tick(77)
	await _shot("direct_program")
	ws.select_camera(1)
	ws._card.add_filter(SFFilter.Kind.SPEED_LINES)
	ws._card.add_filter(SFFilter.Kind.VIGNETTE)
	var shutter: SFShutter = ws.add_shutter_end()
	ws.set_tick(shutter.tick + shutter.duration / 2)
	await _shot("direct_film")
	quit()


func _shot(file_name: String) -> void:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = "user://%s.png" % file_name
	root.get_texture().get_image().save_png(path)
	print("wrote ", ProjectSettings.globalize_path(path))
