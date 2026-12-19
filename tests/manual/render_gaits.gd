extends SceneTree
## Renders the generated walk and run presets (#105) of every character in the side view, pixel
## look, the camera following the hips. Needs a GPU (or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/manual/render_gaits.gd
## Writes user://gaits/<character>_<gait>_<tick>.png, one image per game tick over one cycle.

const CHARACTERS: PackedStringArray = ["red", "blue", "purple", "green"]
const GAITS: PackedStringArray = ["walk", "run"]


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1400, 1000))
	await process_frame
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://gaits"))
	var only: String = OS.get_environment("SF_GAITS")
	for id in CHARACTERS:
		if only != "" and not only.split(",").has(id):
			continue
		var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
		ws.set_character(c)
		await process_frame
		ws._set_view(SFPoseWorkspace.View.SIDE)
		ws.set_preview(int(OS.get_environment("SF_PREVIEW")) if OS.get_environment("SF_PREVIEW") != "" else 1)
		# Pixels only, without the handles: what the bake will show.
		ws._stage.get_node(^"Overlay").modulate.a = 0.0
		for gait in GAITS:
			var cycle: SFGaitCycle = c.locomotion.find(StringName(gait)) if c.locomotion != null else null
			if cycle == null:
				cycle = SFGaitGenerator.generate(c, SFGaitParams.make_walk() if gait == "walk" else SFGaitParams.make_run())
			ws.set_clip(cycle.clip)
			var frames: int = SFClipTiming.get_length_frames(cycle.clip)
			var ticks: int = roundi(cycle.cycle_ticks)
			for tick in ticks:
				var f: float = SFClipTiming.tick_to_frame(tick, cycle.clip.authoring_rate)
				ws.set_frame(floori(f) % frames)
				ws._zoom = 1.45
				ws._focus = Vector3(_hips_x(ws), 0.95 * c.body.height / 1.8, 0)
				ws._update_camera()
				for _i in 2:
					await process_frame
				await RenderingServer.frame_post_draw
				ws._stage.get_viewport().get_texture().get_image().get_region(Rect2i(ws._stage.get_global_rect())).save_png("user://gaits/%s_%s_%03d.png" % [id, gait, tick])
			print("wrote ", id, " ", gait)
	quit()


func _hips_x(ws: SFPoseWorkspace) -> float:
	return ws._rig.get_bone_transform(&"Hips").origin.x if ws._rig != null else 0.0
