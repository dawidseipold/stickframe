extends SceneTree
## Renders the Pose workspace (#12) with red in a sample pose, in the side, front and 3D views.
## Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_pose_workspace.gd
## Writes user://pose_workspace_<view>.png. Optional: `-- <picture>` shows it as the reference photo.

const SIDE := Vector3(0, 0, 1)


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
	var rig: SFPoseRig = ws.get_rig()
	# Guard stance: front foot forward, hips down with both feet pinned, torso leaning in.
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
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		ws.load_reference(args[0])
		ws._reference.picture_height = 2.2
		ws._reference.opacity = 0.6
	for view: int in [SFPoseWorkspace.View.SIDE, SFPoseWorkspace.View.FRONT, SFPoseWorkspace.View.FREE_3D]:
		ws._set_view(view)
		ws._selected = &"RightLowerArm" if view == SFPoseWorkspace.View.FREE_3D else &""
		ws._redraw()
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = "user://pose_workspace_%s.png" % SFPoseWorkspace.VIEW_NAMES[view].to_lower().replace(" ", "_")
		root.get_texture().get_image().save_png(path)
		print("wrote ", ProjectSettings.globalize_path(path))
	quit()
