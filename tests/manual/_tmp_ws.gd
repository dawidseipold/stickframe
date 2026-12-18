extends SceneTree
func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	await process_frame
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	for i in ws._character_list.item_count:
		if ws._character_list.get_item_text(i) == "Red":
			ws._character_list.select(i)
			ws._on_character_selected(i)
	await process_frame
	for view: int in [SFPoseWorkspace.View.SIDE, SFPoseWorkspace.View.FRONT]:
		ws._set_view(view)
		ws._redraw()
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/rp/ws_%d.png" % view)
	quit()
