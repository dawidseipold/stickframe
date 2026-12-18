extends SceneTree
## Renders the Weapon workspace (#10) with each roster weapon open and in its owner's hand.
## Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_weapon_workspace.gd
## Writes user://weapon_workspace_<weapon>.png.

const SHOTS: Array = [
	["red_slab_sword", "Red", 0], ["blue_leaf_spear", "Blue", 0], ["purple_blacksmith_hammer", "Purple", 0],
	["green_claw_a", "Green", 2], ["green_claw_b", "Green", 2],
]


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1400, 860))
	await process_frame
	var ws := SFWeaponWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	for shot: Array in SHOTS:
		for i in ws._character.item_count:
			if ws._character.get_item_text(i) == shot[1]:
				ws._character.select(i)
		ws._hand.select(shot[2])
		ws.open_weapon("res://addons/stickframe/core/model/weapons/%s.tres" % shot[0])
		for _i in 3:
			await process_frame
		ws.get_drawing().fit()
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = "user://weapon_workspace_%s.png" % shot[0]
		root.get_texture().get_image().save_png(path)
		print("wrote ", ProjectSettings.globalize_path(path))
	quit()
