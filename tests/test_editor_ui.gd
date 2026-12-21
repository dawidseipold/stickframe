extends "res://tests/sf_test_suite.gd"
## Editor theme and UI kit (#6): icons, theme, the library of clips and poses with their
## characters, the pin figure, the ultrawide layout of the Pose workspace and the main screen.
## Run: godot --headless --path . --script res://tests/test_editor_ui.gd

const DEMO_DIR: String = "user://sf_test_library"


func _initialize() -> void:
	_check_icons()
	_check_theme()
	_check_pin_figure()
	_check_library()
	await _check_workspace_layout()
	await _check_main_screen()
	finish()


func _check_icons() -> void:
	var all_drawn: bool = true
	for name in SFIcons.get_names():
		var t: Texture2D = SFIcons.get_icon(name, Color.WHITE, 24)
		var img: Image = t.get_image() if t != null else null
		if img == null or img.get_width() != 24 or img.is_invisible():
			all_drawn = false
			print("  icon not drawn: ", name)
	expect(all_drawn, "every icon draws at the asked size")
	expect(SFIcons.get_icon(&"play", Color.WHITE, 24) == SFIcons.get_icon(&"play", Color.WHITE, 24), "icons are cached")


func _check_theme() -> void:
	var style := SFUiStyle.new()
	style.ui_scale = 2.0
	SFUiKit.use(style)
	var t: Theme = SFUiKit.make_theme()
	expect(t.default_font_size == style.font_size * 2, "theme font size follows the UI scale")
	expect(t.has_stylebox(&"normal", &"SFTile") and t.has_stylebox(&"panel", &"SFTopBar"), "theme has the kit's variations")
	SFUiKit.use(SFUiStyle.new())


func _check_pin_figure() -> void:
	var fig := SFPinFigure.new()
	fig.size = Vector2(150, 180)
	var got: Array = []
	fig.pin_toggled.connect(func(end: StringName, on: bool) -> void: got.append([end, on]))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = fig._to_local(SFPinFigure.LAYOUT[&"LeftFoot"])
	fig._gui_input(click)
	expect(got == [[&"LeftFoot", true]] and fig.is_pinned(&"LeftFoot"), "clicking a foot on the figure pins it")
	fig._gui_input(click)
	expect(not fig.is_pinned(&"LeftFoot"), "clicking it again frees it")
	fig.free()


func _save_clip(name: String, character: StringName) -> void:
	var clip := SFAnimation.new()
	clip.id = StringName(name)
	clip.character = character
	SFData.save_resource(clip, DEMO_DIR.path_join("clips/%s.tres" % name))


func _clear(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_clear(dir_path.path_join(sub))
		DirAccess.remove_absolute(dir_path.path_join(sub))
	for file in dir.get_files():
		DirAccess.remove_absolute(dir_path.path_join(file))


func _check_library() -> void:
	_clear(DEMO_DIR)
	DirAccess.make_dir_recursive_absolute(DEMO_DIR.path_join("clips/old"))
	DirAccess.make_dir_recursive_absolute(DEMO_DIR.path_join("poses"))
	_save_clip("jab", &"red")
	_save_clip("idle", &"blue")
	_save_clip("old/walk", &"red")
	var pose := SFPose.new()
	pose.character = &"blue"
	ResourceSaver.save(pose, DEMO_DIR.path_join("poses/crouch.tres"))
	var lib := SFLibrary.new()
	lib.root = DEMO_DIR
	lib.characters = [{&"id": &"red", &"name": "Red", &"colour": Color.RED}, {&"id": &"blue", &"name": "Blue", &"colour": Color.BLUE}]
	lib.refresh()
	var clips: PackedStringArray = lib.get_listed(SFLibrary.Tab.CLIPS)
	expect(clips.size() == 3, "clips are found in sub-folders too")
	expect(lib.get_listed(SFLibrary.Tab.POSES).size() == 1, "poses are listed apart from clips")
	lib._filter.select(1)
	expect(lib.get_listed(SFLibrary.Tab.CLIPS).size() == 2, "the character filter keeps only that character's clips")
	lib._filter.select(0)
	lib._search.text = "jA"
	expect(lib.get_listed(SFLibrary.Tab.CLIPS) == PackedStringArray([DEMO_DIR.path_join("clips/jab.tres")]), "search finds clips by name, any case")
	lib.free()


func _check_workspace_layout() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	expect(not ws.is_wide(), "a normal window keeps Forces as a tab")
	expect(ws._physics_pane.get_parent() == ws._panes[0].get_parent(), "Forces sits with the other tabs")
	ws._show_tab(SFPoseWorkspace.Tab.PHYSICS)
	expect(ws._physics_pane.visible and not ws._panes[0].visible, "the Forces tab shows only Forces")
	var pressed: int = SFUiKit.segment_buttons(ws._tab_strip).filter(func(b: Button) -> bool: return b.button_pressed).size()
	expect(pressed == 1 and SFUiKit.segment_buttons(ws._tab_strip)[SFPoseWorkspace.Tab.PHYSICS].button_pressed, "only the shown tab is lit")
	ws.size = Vector2(3440, 1400)
	ws._update_wide()
	expect(ws.is_wide() and ws._physics_pane.get_parent() == ws._forces_column, "an ultrawide workspace moves Forces into its own column")
	expect(ws._physics_pane.visible and ws._panes[0].visible, "pose tools and Forces show side by side")
	ws.size = Vector2(1280, 760)
	ws._update_wide()
	expect(not ws.is_wide() and ws._physics_pane.get_parent() == ws._panes[0].get_parent(), "narrow again: Forces goes back to the tabs")

	var red: int = -1
	for i in ws._character_list.item_count:
		if ws._character_list.get_item_text(i) == "Red":
			red = i
	ws._character_list.select(red)
	ws._on_character_selected(red)
	ws.new_clip()
	expect(ws.get_clip().character == &"red", "a new clip gets the character on the stage")
	var blue: int = (red + 1) % ws._character_list.item_count
	ws._character_list.select(blue)
	ws._on_character_selected(blue)
	expect(ws.get_clip().character != &"red" and ws.get_clip().character == ws.get_character_id(), "picking another character reassigns the clip")
	var path: String = DEMO_DIR.path_join("clips/reassigned.tres")
	expect(ws._save_clip_to(path) == OK, "the clip saves")
	ws._character_list.select(red)
	ws._on_character_selected(red)
	expect(ws.load_clip(path) and ws.get_character_id() == ws.get_clip().character, "loading a clip brings its character to the stage")
	ws.add_marker(&"apex")
	expect(ws.get_clip().markers.size() == 1 and ws.get_clip().markers[0].kind == &"apex", "the marker menu adds the chosen marker")
	ws.add_marker(&"apex")
	expect(ws.get_clip().markers.is_empty(), "the same marker again removes it")
	ws.free()


func _check_main_screen() -> void:
	var screen: SFMainScreen = (load("res://addons/stickframe/editor/ui/sf_main_screen.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	var pose: SFPoseWorkspace = screen.get_workspace(1)
	expect(pose.get_toolbar().get_parent() != pose._top and not pose._top.visible, "the Pose tools move into the main top bar")
	screen.show_workspace(2)
	expect(not pose.visible and screen.get_workspace(2).visible and not pose.get_toolbar().visible, "the switch shows the Weapon workspace and hides the Pose tools")
	screen.free()
