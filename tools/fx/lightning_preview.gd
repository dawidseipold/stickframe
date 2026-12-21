extends SceneTree
## Lightning preview (#213): renders the strike as PNG frames, either the raw 3D effect with glow,
## a dark grid floor and the strike's light, from the camera of ChatGPT's Fulgur_Soft scene
## (mode "fulgur", to compare with its render), or from the side ("side"), or the baked flat bands
## ("bake").
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/fx/lightning_preview.gd -- <out_dir> [mode] [colour] [direction] [seed] [width] [height]
## mode: fulgur | side | bake (default fulgur); colour: a SFLightningSettings.Colour name.

const FULGUR_FPS: int = 30


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://lightning_preview"
	var mode: String = args[1] if args.size() > 1 else "fulgur"
	var s := SFLightningSettings.new()
	if args.size() > 2:
		s.colour = SFLightningSettings.Colour.keys().find(args[2].to_upper()) as SFLightningSettings.Colour
	if args.size() > 3:
		s.direction_degrees = float(args[3])
	if args.size() > 4:
		s.rng_seed = int(args[4])
	var w: int = int(args[5]) if args.size() > 5 else 960
	var h: int = int(args[6]) if args.size() > 6 else 540
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var sim := SFLightningSim.new(s)
	var started: int = Time.get_ticks_msec()
	if mode == "bake":
		var pixel: float = 1.0 / SFPixelLook.new().pixels_per_metre
		var bounds: Rect2 = SFLightningSim.get_bounds(s, pixel)
		var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
		var frame: int = -1
		var only_b: int = int(OS.get_environment("SF_LT_FRAME")) if OS.has_environment("SF_LT_FRAME") else -1
		for t in range(0, s.length_ticks, s.step_ticks):
			frame += 1
			if only_b >= 0 and frame != only_b:
				continue
			sim.run_to(t)
			var img: Image = await sim.render(size, pixel, -bounds.position, 1, Basis())
			var bg := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
			bg.fill(Color(0.1, 0.1, 0.11))
			bg.blend_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
			bg.save_png("%s/%04d.png" % [out_dir, frame])
		sim.free_gpu()
		print("lightning bake: %d frames in %d ms" % [frame, Time.get_ticks_msec() - started])
		quit()
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = sim.make_environment()
	env.environment.background_color = Color(0.02, 0.02, 0.025)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.35, 0.35, 0.4)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	if mode == "side":
		cam.fov = 40.0
		cam.position = Vector3(0, 5, 26)
		cam.look_at_from_position(cam.position, Vector3(0, 5, 0))
	else:
		# Fulgur's camera: Blender (-3, -17, 16), lens 44 mm on a 36 mm sensor; Blender z up -> Godot y up.
		cam.fov = rad_to_deg(2.0 * atan(18.0 / 44.0))
		var pos := Vector3(-3.0, 16.0, 17.0)
		cam.look_at_from_position(pos, pos + Vector3(0.1386, -0.6030, -0.7856) * 10.0)
	cam.far = 400.0
	vp.add_child(cam)
	cam.current = true
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	floor_mesh.mesh = plane
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = _floor_shader()
	floor_mesh.material_override = floor_mat
	vp.add_child(floor_mesh)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.6, 0)
	light.omni_range = 14.0
	light.omni_attenuation = 1.6
	light.light_color = (s.layer_colours()[&"corona"] as Color).lerp(Color.WHITE, 0.3)
	light.shadow_enabled = false
	vp.add_child(light)
	var holder := Node3D.new()
	vp.add_child(holder)
	var frames: int = int(ceil(s.length_ticks / 2.0))
	var only: int = int(OS.get_environment("SF_LT_FRAME")) if OS.has_environment("SF_LT_FRAME") else -1
	for f in frames:
		if only >= 0 and f != only:
			continue
		var t: int = f * 2  # Fulgur's 30 fps = 2 ticks per frame
		sim.run_to(t)
		for c in holder.get_children():
			c.queue_free()
		holder.add_child(sim.build_effect(t))
		var lvl: float = sim.light_level(t)
		light.light_energy = lvl * 9.0
		floor_mat.set_shader_parameter("pool", lvl)
		floor_mat.set_shader_parameter("pool_colour", s.layer_colours()[&"glow"])
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%04d.png" % [out_dir, f])
	print("lightning %s: %d frames in %d ms" % [mode, frames, Time.get_ticks_msec() - started])
	quit()


static func _floor_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform float pool = 0.0;
uniform vec3 pool_colour = vec3(0.33, 0.25, 1.0);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = abs(fract(wpos.xz + 0.5) - 0.5);
	float line = 1.0 - smoothstep(0.0, 0.03, min(g.x, g.y));
	ALBEDO = mix(vec3(0.07, 0.07, 0.08), vec3(0.2, 0.2, 0.23), line);
	ROUGHNESS = 0.55;
	float r = length(wpos.xz);
	EMISSION = pool_colour * pool * (5.0 * exp(-r * r / 1.6) + 0.35 * exp(-r / 3.0));
}
"""
	return sh
