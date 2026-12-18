extends SceneTree
## Renders the Pose workspace with a short clip on the timeline (#14): red winds up and swings,
## with the forces over time charted under the keys. Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_timeline.gd
## Writes user://timeline_<frame>.png.

const SIDE := Vector3(0, 0, 1)


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 1000))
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
	var rig: SFPoseRig = ws.get_rig()
	var guard := func() -> void:
		rig.reset_all()
		rig.drag_handle(&"RightLowerLeg", rig.get_handle_position(&"RightUpperLeg") + Vector3(0.25, -0.35, 0), SIDE)
		rig.drag_handle(&"LeftLowerLeg", rig.get_handle_position(&"LeftUpperLeg") + Vector3(-0.15, -0.4, 0), SIDE)
		rig.put_on_ground()
		rig.put_feet_flat(0.1)
		rig.drag_handle(&"Hips", rig.get_handle_position(&"Hips") + Vector3(0.0, -0.1, 0), SIDE)
	# 0: guard, sword up.
	guard.call()
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.2, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.05, 0.25, 0), SIDE)
	ws.set_frame(0)
	ws.set_key()
	ws.set_hold(2)
	# 8: wind-up, sword back over the shoulder.
	ws.set_frame(8)
	guard.call()
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(-0.08, 0, 0), SIDE)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(-0.15, 0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.1, 0.2, 0), SIDE)
	ws.set_key()
	ws.set_hold(1)
	# 11: strike, arm and sword forward and down.
	ws.set_frame(11)
	guard.call()
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(0.15, -0.05, 0), SIDE)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.3, -0.05, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.3, -0.1, 0), SIDE)
	ws.set_key()
	ws.set_hold(2)
	# 20: recover.
	ws.set_frame(20)
	guard.call()
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.2, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.2, 0.1, 0), SIDE)
	ws.set_key()
	var m := SFMarker.new()
	m.kind = &"cancel"
	m.frame = 14
	m.end_frame = 18
	ws.get_clip().markers.append(m)
	ws.analyse_motion()
	for f in [10, 4]:
		ws.set_frame(f)
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = "user://timeline_%d.png" % f
		root.get_texture().get_image().save_png(path)
		print("wrote ", ProjectSettings.globalize_path(path))
	print("\n".join(SFMotionAnalysis.summary(ws.get_motion_analysis())))
	for w: Dictionary in ws.get_motion_analysis()[&"warnings"]:
		print("ticks %d-%d: %s" % [w[&"tick"], w[&"end_tick"], w[&"text"]])
	quit()
