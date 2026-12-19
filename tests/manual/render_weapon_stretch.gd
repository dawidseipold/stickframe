extends SceneTree
## Renders the Weapon workspace with stretch zones (#94): blue's spear at its drawn length and with
## a longer shaft, red's sword with a longer blade. Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_weapon_stretch.gd
## Writes user://weapon_stretch_<n>.png.

## [weapon, character, zone, length (0 = drawn)].
const SHOTS: Array = [
	["blue_leaf_spear", "Blue", "Shaft", 0.0], ["blue_leaf_spear", "Blue", "Shaft", 2.1],
	["red_slab_sword", "Red", "Blade", 0.0], ["red_slab_sword", "Red", "Blade", 1.4],
]


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1400, 860))
	await process_frame
	var ws := SFWeaponWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	for n in SHOTS.size():
		var shot: Array = SHOTS[n]
		for i in ws._character.item_count:
			if ws._character.get_item_text(i) == shot[1]:
				ws._character.select(i)
		ws._hand.select(0)
		ws.open_weapon("res://addons/stickframe/core/model/weapons/%s.tres" % shot[0])
		ws.set_tool(SFWeaponCanvas.Tool.STRETCH)
		ws._load_character_lengths()
		var zones: Array[SFWeaponStretch] = ws.get_weapon().stretches
		for i in zones.size():
			if zones[i].name == shot[2]:
				ws.get_drawing().stretch_index = i
		if shot[3] > 0.0:
			ws.set_length(StringName(shot[2]), shot[3])
			ws._build_length_sliders()
		for _i in 3:
			await process_frame
		ws.get_drawing().fit()
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = "user://weapon_stretch_%d.png" % n
		root.get_texture().get_image().save_png(path)
		print("wrote ", ProjectSettings.globalize_path(path))
	quit()
