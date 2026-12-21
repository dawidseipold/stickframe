extends SceneTree
## Renders the Simple workspace (#228) at 1920×1080 with red's attack1, a few effects, picked keys
## and three onion ghosts each way. Needs a renderer:
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script res://tests/manual/render_simple_workspace.gd
## Writes user://simple_workspace.png.


func _initialize() -> void:
	var size := Vector2i(1920, 1080)
	DisplayServer.window_set_size(size)
	root.size = size
	await process_frame
	var screen: SFMainScreen = (load("res://addons/stickframe/editor/ui/sf_main_screen.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	var ws: SFSimpleWorkspace = screen.get_workspace(0)
	screen.show_workspace(0)
	ws.open_path("res://animations/legacy_2d/red/attack1.tres")
	ws.set_frame(30)
	ws.add_effect(&"weapon_trail")
	ws.set_effect_span(0, 20, 30)
	ws.add_effect(&"sparks")
	ws.select_keys(PackedInt32Array([4, 5, 6]))
	ws.set_onion_settings({&"back": 3, &"forward": 3, &"opacity": 0.4})
	ws.set_view(25.0, 15.0)
	for _i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = "user://simple_workspace.png"
	root.get_texture().get_image().save_png(path)
	print("wrote ", ProjectSettings.globalize_path(path))
	quit()
