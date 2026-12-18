extends SceneTree
## Renders the stage (#11) with the pixel look (#23): side view with pixels only and as an overlay,
## 3D free view with the corner preview, and the top view with the grid. Needs a GPU (or lavapipe
## under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_stage.gd -- <out_dir>

const SIDE := Vector3(0, 0, 1)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else "user://"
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
	var rig: SFPoseRig = ws.get_rig()
	rig.drag_handle(&"RightLowerLeg", rig.get_handle_position(&"RightUpperLeg") + Vector3(0.25, -0.35, 0), SIDE)
	rig.drag_handle(&"LeftLowerLeg", rig.get_handle_position(&"LeftUpperLeg") + Vector3(-0.15, -0.4, 0), SIDE)
	rig.put_on_ground()
	rig.pin(&"LeftFoot")
	rig.pin(&"RightFoot")
	rig.drag_handle(&"Hips", rig.get_handle_position(&"Hips") + Vector3(0.0, -0.12, 0), SIDE)
	rig.drag_handle(&"Neck", rig.get_handle_position(&"Neck") + Vector3(0.12, 0, 0), SIDE)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.2, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.05, 0.25, 0), SIDE)
	rig.drag_handle(&"LeftLowerArm", rig.get_handle_position(&"LeftUpperArm") + Vector3(0.15, -0.25, 0), SIDE)
	rig.drag_handle(&"LeftHand", rig.get_handle_position(&"LeftLowerArm") + Vector3(0.25, 0.05, 0), SIDE)
	var shots: Array = [
		["side_pixels", SFPoseWorkspace.View.SIDE, SFPoseWorkspace.Preview.PIXELS],
		["side_overlay", SFPoseWorkspace.View.SIDE, SFPoseWorkspace.Preview.OVERLAY],
		["free_corner", SFPoseWorkspace.View.FREE_3D, SFPoseWorkspace.Preview.CORNER],
		["free_pixels", SFPoseWorkspace.View.FREE_3D, SFPoseWorkspace.Preview.PIXELS],
		["top_grid", SFPoseWorkspace.View.TOP, SFPoseWorkspace.Preview.OFF],
	]
	for shot: Array in shots:
		ws._set_view(shot[1])
		ws.set_preview(shot[2])
		for _i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = out_dir.path_join("stage_%s.png" % shot[0])
		root.get_texture().get_image().save_png(path)
		print("wrote ", ProjectSettings.globalize_path(path))
	quit()
