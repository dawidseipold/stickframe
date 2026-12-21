extends SceneTree
## Renders the Stickframe main screen (#6) at 1920×1080 and on an ultrawide 3440×1440, with red in
## a guard pose, a few keys and a demo library (clips and poses for several characters).
## Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a -s "-screen 0 3440x1440x24" godot --path . --rendering-driver vulkan --script res://tests/manual/render_editor_layout.gd
## Writes user://editor_layout_<width>.png.

const SIDE := Vector3(0, 0, 1)
const DEMO_DIR: String = "user://sf_layout_demo"


func _initialize() -> void:
	_make_demo_library()
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(3440, 1440)]:
		DisplayServer.window_set_size(size)
		root.size = size
		await process_frame
		var screen: SFMainScreen = (load("res://addons/stickframe/editor/ui/sf_main_screen.tscn") as PackedScene).instantiate()
		root.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await process_frame
		var ws: SFPoseWorkspace = screen.get_workspace(1)
		screen.show_workspace(1)
		ws._library.root = DEMO_DIR
		ws._library.refresh()
		for i in ws._character_list.item_count:
			if ws._character_list.get_item_text(i) == "Red":
				ws._character_list.select(i)
				ws._on_character_selected(i)
		await process_frame
		_pose(ws)
		var guard: SFPose = ws._capture()
		ws.load_clip(DEMO_DIR.path_join("clips/guard.tres"))
		for key in ws.get_clip().keys:
			key.pose = guard.duplicate(true)
		ws.set_frame(12)
		ws._sync_pins()
		ws._selected = &"RightLowerArm"
		ws._redraw()
		for _i in 6:
			await process_frame
		ws.analyse_motion()
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = "user://editor_layout_%d.png" % size.x
		root.get_texture().get_image().save_png(path)
		print("wrote ", ProjectSettings.globalize_path(path))
		screen.free()
	quit()


func _pose(ws: SFPoseWorkspace) -> void:
	var rig: SFPoseRig = ws.get_rig()
	rig.put_on_ground()
	rig.pin(&"LeftFoot")
	rig.pin(&"RightFoot")
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.18, -0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.22, 0.08, 0), SIDE)


## Clips and poses for several characters, the guard clip with keys of the current pose.
func _make_demo_library() -> void:
	DirAccess.make_dir_recursive_absolute(DEMO_DIR.path_join("clips"))
	DirAccess.make_dir_recursive_absolute(DEMO_DIR.path_join("poses"))
	var clips: Array = [["guard", &"red", true], ["jab_light", &"red", false], ["slash_heavy", &"red", false], ["jump_up", &"red", false], ["idle", &"blue", true], ["walk", &"blue", true], ["claw_swipe", &"green", false], ["slam", &"purple", false]]
	for c: Array in clips:
		var clip := SFAnimation.new()
		clip.id = StringName(c[0])
		clip.character = c[1]
		for f: int in [0, 6, 12, 20, 30, 36]:
			var key := SFKey.new()
			key.frame = f
			key.hold = 2
			key.kind = SFKey.Kind.BREAKDOWN if f == 6 or f == 30 else SFKey.Kind.KEY
			key.pose = SFPose.new()
			clip.add_key(key)
		if c[2]:
			var loop := SFMarker.new()
			loop.kind = &"loop"
			loop.frame = 0
			clip.markers.append(loop)
		for m: Array in [[&"in", 0], [&"apex", 20], [&"out", 36]]:
			var marker := SFMarker.new()
			marker.kind = m[0]
			marker.frame = m[1]
			clip.markers.append(marker)
		SFData.save_resource(clip, DEMO_DIR.path_join("clips/%s.tres" % c[0]))
	for p: Array in [["guard_low", &"red"], ["victory", &"red"], ["crouch", &"blue"]]:
		var pose := SFPose.new()
		pose.character = p[1]
		ResourceSaver.save(pose, DEMO_DIR.path_join("poses/%s.tres" % p[0]))
