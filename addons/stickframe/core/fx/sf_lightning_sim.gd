class_name SFLightningSim
extends RefCounted
## A lightning strike (issue #213, docs/fx/lightning.md), ported from ChatGPT's `Fulgur_Soft`
## Blender scene: seeded 3D channels built by midpoint displacement, drawn as glowing tubes in an
## HDR viewport with bloom, then averaged down to art pixels and snapped to flat colour bands.
## [method build_effect] gives the raw 3D effect for previews; [method render] gives the baked
## pixels. Positions are relative to the impact point on the ground: x forward, y up, z towards the
## camera. Needs a renderer (not headless) for [method render].

const _FULGUR_GLOW: float = 9.0
const _CORONA_STRENGTHS: PackedFloat32Array = [0.55, 1.25, 2.35, 4.2]
const _ION_STRENGTHS: PackedFloat32Array = [0.25, 0.58, 1.12, 1.9, 3.1, 4.5]
const _TUBE_SIDES: int = 6
const _CAMERA_BACK: float = 200.0

var settings: SFLightningSettings
var tick: int = -1

var _viewport: SubViewport
var _camera: Camera3D
var _holder: Node3D
var _material: ShaderMaterial
var _debris_material: StandardMaterial3D


func _init(s: SFLightningSettings = null) -> void:
	settings = s if s != null else SFLightningSettings.new()


func reset() -> void:
	tick = -1


func run_to(to_tick: int) -> void:
	tick = to_tick


func step() -> void:
	tick += 1


func set_body(_capsules: Array) -> void:
	pass


func is_alive() -> bool:
	return tick < settings.length_ticks


## Frees the offscreen viewport.
func free_gpu() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		_viewport.queue_free()
	_viewport = null


## The tick shown at [param t] when drawn every [member SFLightningSettings.step_ticks].
static func shown_tick(t: int, s: SFLightningSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## The pixels the strike can cover, relative to the impact point (y down, like images).
static func get_bounds(s: SFLightningSettings, pixel_size: float) -> Rect2:
	var lean: float = absf(sin(deg_to_rad(s.direction_degrees)))
	var side: float = (maxf(s.fan_spread + s.branch_length, s.ground_arc_reach) + s.height * lean + 1.0) * s.scale
	var up: float = (s.height * maxf(cos(deg_to_rad(s.direction_degrees)), 0.2) + 1.0) * s.scale
	var down: float = 0.6 * s.scale
	return Rect2(-side / pixel_size, -up / pixel_size, side * 2.0 / pixel_size, (up + down) / pixel_size)


# --- Phases ---------------------------------------------------------------------------------------

## 0 leader, 1 strike, 2 fade, 3 over.
func phase(t: int) -> int:
	var s: SFLightningSettings = settings
	if t < s.leader_ticks:
		return 0
	if t < s.leader_ticks + s.strike_ticks:
		return 1
	if t < s.length_ticks:
		return 2
	return 3


## Brightness of the light the strike casts at tick [param t] (0 to about 1.5), for previews and
## lit surroundings.
func light_level(t: int) -> float:
	var s: SFLightningSettings = settings
	var flip: int = floori(float(t) / s.flip_ticks)
	var rng := _rng(flip, 9)
	match phase(t):
		0:
			return 0.15 + 0.1 * rng.randf()
		1:
			var into: float = float(t - s.leader_ticks) / s.strike_ticks
			var start: float = 1.0 if t - s.leader_ticks < s.flip_ticks * 2 else 0.0
			return 0.7 + 0.5 * rng.randf() + 0.5 * start - 0.3 * into
		2:
			return 0.2 * (1.0 - float(t - s.leader_ticks - s.strike_ticks) / maxf(s.fade_ticks, 1.0))
	return 0.0


# --- Geometry -------------------------------------------------------------------------------------

## The glowing channels at tick [param t]: each an Array [points, radii, colour, strength, soft],
## with soft 0 for a solid core and higher for a corona that fades at its edges.
func channels(t: int) -> Array:
	var s: SFLightningSettings = settings
	var out: Array = []
	var p: int = phase(t)
	if p == 3 or t < 0:
		return out
	var colours: Dictionary = s.layer_colours()
	var k: float = s.scale
	var glow_gain: float = s.glow_strength / _FULGUR_GLOW
	var flip: int = floori(float(t) / s.flip_ticks)
	var top: Vector3 = _top() * k
	if p == 0:
		var rng := _rng(flip, 1)
		var pts: PackedVector3Array = _path(rng, top, Vector3(0, 0.04 * k, 0), s.roughness * 0.12)
		out.append([pts, _radii(rng, pts.size(), s.leader_radius * k, 0.7), colours[&"core"], s.core_strength, 0.0])
	elif p == 1:
		var rng := _rng(flip, 2)
		var pts: PackedVector3Array = _path(rng, top, Vector3(0, 0.04 * k, 0), s.roughness)
		var r: float = rng.randf_range(s.core_radius_min, s.core_radius_max) * k
		out.append([pts, _radii(rng, pts.size(), r, 0.75), colours[&"core"], s.core_strength, 0.0])
		var layers: Array = [[colours[&"glow"], s.glow_strength], [colours[&"mid"], 6.0 * glow_gain], [colours[&"deep"], 2.0 * glow_gain]]
		for i in s.fan_bolts:
			var ang: float = rng.randf() * TAU
			var land: float = rng.randf_range(0.2, 1.0) * s.land_radius
			var b_end := Vector3(cos(ang) * land, 0.04, sin(ang) * land) * k
			var spread: float = s.fan_spread * rng.randf_range(0.3, 1.0)
			var b_top: Vector3 = top + Vector3(cos(ang) * spread, rng.randf_range(-0.15, 0.1) * s.height, sin(ang) * spread) * k
			var bolt: PackedVector3Array = _path(rng, b_top, b_end, s.roughness * 0.8)
			var layer: Array = layers[rng.randi() % layers.size()]
			out.append([bolt, _radii(rng, bolt.size(), rng.randf_range(0.013, 0.03) * k, 0.5), layer[0], layer[1], 0.0])
			for j in s.branches:
				var at: int = rng.randi_range(bolt.size() / 6, bolt.size() * 4 / 5)
				var dir: Vector3 = (bolt[mini(at + 2, bolt.size() - 1)] - bolt[maxi(at - 2, 0)]).normalized()
				var away := Vector3(bolt[at].x, 0.0, bolt[at].z)
				away = away.normalized() if away.length() > 0.01 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
				var turn: Vector3 = (dir + away * rng.randf_range(0.5, 1.4) + Vector3(0, -0.3, 0)).normalized()
				var end: Vector3 = bolt[at] + turn * s.branch_length * rng.randf_range(0.4, 1.0) * k
				end.y = maxf(end.y, 0.05 * k)
				var twig: PackedVector3Array = _path(rng, bolt[at], end, s.roughness * 1.3, 5)
				var tl: Array = layers[rng.randi() % layers.size()]
				out.append([twig, _radii(rng, twig.size(), rng.randf_range(0.011, 0.019) * k, 0.0), tl[0], tl[1] * 0.8, 0.0])
	if s.ground_arcs:
		_add_ground_arcs(out, t, colours)
	if s.ions and t >= s.leader_ticks:
		_add_ions(out, t, colours)
	return out


## The thrown rock chunks at tick [param t]: Array of [position, size].
func debris(t: int) -> Array:
	var s: SFLightningSettings = settings
	var out: Array = []
	var age: float = float(t - s.leader_ticks) / 60.0
	if not s.debris or age < 0.0:
		return out
	var rng := _rng(0, 5)
	for i in s.debris_count:
		var delay: float = rng.randf_range(0.0, 0.12)
		var a: float = age - delay
		var ang: float = rng.randf() * TAU
		var up: float = rng.randf_range(0.3, 1.0)
		var v := Vector3(cos(ang), up * 1.6, sin(ang)).normalized() * s.debris_speed * rng.randf_range(0.3, 1.0) * s.scale
		var size: float = rng.randf_range(0.04, 0.2) * s.scale
		var start := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.4, 1.2) * s.land_radius / 1.8 * s.scale
		if a < 0.0:
			continue
		var land: float = 2.0 * v.y / 9.81
		var tt: float = minf(a, land)
		var pos := start + Vector3(v.x * tt, maxf(v.y * tt - 4.905 * tt * tt, 0.0) + size * 0.3, v.z * tt)
		var left: float = float(s.length_ticks - t) / maxf(s.fade_ticks, 1.0)
		out.append([pos, size * clampf(left, 0.0, 1.0)])
	return out


func _add_ground_arcs(out: Array, t: int, colours: Dictionary) -> void:
	var s: SFLightningSettings = settings
	var k: float = s.scale
	var n: float
	var reach: float = s.ground_arc_reach
	match phase(t):
		0:
			var f: float = float(t) / maxf(s.leader_ticks, 1.0)
			n = lerpf(0.06, 0.3, f) * s.ground_arc_count
			reach *= lerpf(0.55, 0.7, f)
		1:
			n = s.ground_arc_count * (0.8 + 0.4 * _rng(floori(float(t) / s.step_ticks), 3).randf())
		2:
			n = s.ground_arc_count * 0.45 * (1.0 - float(t - s.leader_ticks - s.strike_ticks) / maxf(s.fade_ticks, 1.0))
		_:
			return
	var rng := _rng(floori(float(t) / s.step_ticks), 4)
	for i in int(n):
		var ang: float = rng.randf() * TAU
		var r0: float = rng.randf_range(0.3, 1.3) * s.land_radius / 1.8
		var r1: float = r0 + rng.randf_range(0.4, 1.0) * (reach - r0)
		var bend: float = rng.randf_range(-0.6, 0.6)
		var lift: float = pow(rng.randf(), 4.0) * 0.8
		var pts := PackedVector3Array()
		for j in 17:
			var f: float = float(j) / 16.0
			var rr: float = lerpf(r0, r1, f)
			var aa: float = ang + bend * f + rng.randf_range(-0.08, 0.08)
			var y: float = 0.03 + lift * sin(f * PI) + rng.randf_range(0.0, 0.03)
			pts.append(Vector3(cos(aa) * rr, y, sin(aa) * rr) * k)
		var strength: float = _CORONA_STRENGTHS[rng.randi() % _CORONA_STRENGTHS.size()]
		out.append([pts, _radii(rng, pts.size(), rng.randf_range(0.003, 0.012) * k, 0.0, true), colours[&"corona"], strength, 1.0])


func _add_ions(out: Array, t: int, colours: Dictionary) -> void:
	var s: SFLightningSettings = settings
	var k: float = s.scale
	var into: float = float(t - s.leader_ticks)
	var end: float = float(s.strike_ticks + s.fade_ticks)
	var n: float = s.ion_count * (1.6 if into < 24.0 else 1.0) * clampf(1.0 - (into - end * 0.75) / (end * 0.25), 0.0, 1.0)
	var rng := _rng(t, 6)
	for i in int(n):
		var ang: float = rng.randf() * TAU
		var rr: float = rng.randf_range(0.3, 3.2)
		var c := Vector3(cos(ang) * rr, rng.randf_range(0.05, 1.1), sin(ang) * rr) * k
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.2), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.05, 0.25) * k
		var pts := PackedVector3Array()
		for j in 6:
			pts.append(c + d * (float(j) / 5.0 - 0.5) + Vector3(0, rng.randf_range(-0.02, 0.02), 0) * k)
		var strength: float = _ION_STRENGTHS[rng.randi() % _ION_STRENGTHS.size()]
		out.append([pts, _radii(rng, 6, rng.randf_range(0.005, 0.013) * k, 0.0, true), colours[&"ion"], strength, 1.0])


## The top of the main channel (unscaled), leaning by the direction settings.
func _top() -> Vector3:
	var s: SFLightningSettings = settings
	var a: float = deg_to_rad(s.direction_degrees)
	var d: float = deg_to_rad(s.depth_degrees)
	return Vector3(-sin(a), cos(a) * cos(d), sin(d) * cos(a)).normalized() * s.height


func _rng(index: int, kind: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([settings.rng_seed, index, kind])
	return rng


## A jagged 3D channel from [param a] to [param b] by midpoint displacement (2^levels + 1 points).
static func _path(rng: RandomNumberGenerator, a: Vector3, b: Vector3, rough: float, levels: int = 7) -> PackedVector3Array:
	var pts := PackedVector3Array([a, b])
	var disp: float = a.distance_to(b) * 0.16 * rough
	var axis: Vector3 = (b - a).normalized()
	for level in levels:
		var next := PackedVector3Array()
		for i in pts.size() - 1:
			next.append(pts[i])
			var r := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			r -= axis * r.dot(axis)
			next.append((pts[i] + pts[i + 1]) * 0.5 + r * disp)
		next.append(pts[-1])
		pts = next
		disp *= 0.55
	return pts


## Radii along a channel: [param r] with flicker, thinning towards the end by [param taper]; a
## corona ([param both_ends]) thins to nothing at both ends.
static func _radii(rng: RandomNumberGenerator, n: int, r: float, taper: float, both_ends: bool = false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in n:
		var f: float = float(i) / maxf(n - 1, 1)
		var w: float = sin(f * PI) if both_ends else 1.0 - taper * f
		out.append(maxf(r * w * rng.randf_range(0.8, 1.15), 0.0005))
	return out


# --- 3D effect --------------------------------------------------------------------------------------

## The strike at tick [param t] as 3D nodes (glowing tubes and dark debris), impact at the origin.
func build_effect(t: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Lightning"
	var tubes := MeshInstance3D.new()
	tubes.mesh = _tube_mesh(channels(t))
	tubes.material_override = _glow_material()
	tubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tubes)
	var rocks: Array = debris(t)
	if not rocks.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		mm.mesh = box
		mm.instance_count = rocks.size()
		var rng := _rng(t, 8)
		for i in rocks.size():
			var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * float(rocks[i][1]))
			mm.set_instance_transform(i, Transform3D(b, rocks[i][0]))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _rock_material()
		root.add_child(mmi)
	return root


func _glow_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://addons/stickframe/core/fx/shaders/lightning_glow.gdshader") as Shader
	return _material


func _rock_material() -> StandardMaterial3D:
	if _debris_material == null:
		_debris_material = StandardMaterial3D.new()
		_debris_material.albedo_color = Color(0.03, 0.025, 0.05)
		_debris_material.roughness = 0.9
	return _debris_material


## One mesh of tubes for all channels; vertex colour = layer colour, UV.x = emission strength,
## UV.y = edge softness.
static func _tube_mesh(list: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for ch: Array in list:
		var pts: PackedVector3Array = ch[0]
		var radii: PackedFloat32Array = ch[1]
		var col: Color = ch[2]
		var uv := Vector2(float(ch[3]), float(ch[4]))
		if pts.size() < 2:
			continue
		var t0: Vector3 = (pts[1] - pts[0]).normalized()
		var n0: Vector3 = t0.cross(Vector3.UP if absf(t0.y) < 0.9 else Vector3.RIGHT).normalized()
		var base: int = verts.size()
		for i in pts.size():
			var tan: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			# Parallel transport keeps the ring from twisting.
			n0 = (n0 - tan * n0.dot(tan)).normalized()
			var b0: Vector3 = tan.cross(n0)
			for k in _TUBE_SIDES:
				var a: float = TAU * k / _TUBE_SIDES
				var dir: Vector3 = n0 * cos(a) + b0 * sin(a)
				verts.append(pts[i] + dir * radii[i])
				normals.append(dir)
				colours.append(col)
				uvs.append(uv)
		for i in pts.size() - 1:
			for k in _TUBE_SIDES:
				var a0: int = base + i * _TUBE_SIDES + k
				var a1: int = base + i * _TUBE_SIDES + (k + 1) % _TUBE_SIDES
				var b0i: int = a0 + _TUBE_SIDES
				var b1i: int = a1 + _TUBE_SIDES
				index.append_array([a0, b0i, a1, a1, b0i, b1i])
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The look of the glow: HDR bloom over a black sky, shared by previews and the bake.
func make_environment() -> Environment:
	var s: SFLightningSettings = settings
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_hdr_threshold = 0.9
	env.glow_intensity = s.bloom * 0.4
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var wide: float = s.bloom_size
	var levels: PackedFloat32Array = [0.2, 0.35, 0.5, 0.5, 0.35 * wide, 0.18 * wide, 0.08 * wide]
	for i in levels.size():
		env.set_glow_level(i, levels[i])
	return env


# --- Bake -----------------------------------------------------------------------------------------

## The strike now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the impact at [param origin] (pixels), seen through [param view] (the bake camera's
## basis); [param facing] -1 mirrors it. A coroutine: await it.
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1, view: Basis = Basis()) -> Image:
	var size := Vector2i(maxi(image_size.x, 1), maxi(image_size.y, 1))
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	if phase(tick) == 3 or tick < 0:
		return out
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or DisplayServer.get_name() == "headless":
		return out
	var ss: int = settings.supersample
	_ensure_viewport(tree)
	_viewport.size = size * ss
	_camera.size = size.y * pixel_size
	var centre := Vector2(size) * 0.5
	var shift: Vector2 = (centre - origin) * pixel_size
	_camera.transform = Transform3D(view, view.x * shift.x - view.y * shift.y + view.z * _CAMERA_BACK)
	for c in _holder.get_children():
		c.queue_free()
	var effect: Node3D = build_effect(tick)
	effect.scale = Vector3(float(signi(facing)) if facing != 0 else 1.0, 1.0, 1.0)
	_holder.add_child(effect)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shot: Image = _viewport.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	if ss > 1:
		shot.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR if ss == 2 else Image.INTERPOLATE_LANCZOS)
	return quantise(shot)


func _ensure_viewport(tree: SceneTree) -> void:
	if _viewport != null and is_instance_valid(_viewport):
		return
	_viewport = SubViewport.new()
	_viewport.name = "SFLightningBake"
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.use_hdr_2d = false
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = make_environment()
	world.environment.glow_intensity *= settings.bake_bloom
	_viewport.add_child(world)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = _CAMERA_BACK * 2.0
	_viewport.add_child(_camera)
	_camera.current = true
	_holder = Node3D.new()
	_viewport.add_child(_holder)
	tree.root.add_child(_viewport)


## Glow on black into flat bands: brightness picks one of [member SFLightningSettings.bands]
## colours from the deep layer colour up to white; below [member SFLightningSettings.alpha_cut]
## it is transparent. No dithering.
func quantise(shot: Image) -> Image:
	var s: SFLightningSettings = settings
	var ramp: PackedColorArray = band_colours()
	var out := Image.create_empty(shot.get_width(), shot.get_height(), false, Image.FORMAT_RGBA8)
	for y in shot.get_height():
		for x in shot.get_width():
			var c: Color = shot.get_pixel(x, y)
			var lum: float = maxf(c.r, maxf(c.g, c.b))
			if lum < s.alpha_cut:
				continue
			var f: float = (lum - s.alpha_cut) / maxf(1.0 - s.alpha_cut, 0.001)
			var band: int = clampi(floori(f * ramp.size()), 0, ramp.size() - 1)
			out.set_pixel(x, y, ramp[band])
	return out


## The flat colours of the bake, faintest glow to white-hot core.
func band_colours() -> PackedColorArray:
	var s: SFLightningSettings = settings
	var c: Dictionary = s.layer_colours()
	var glow: Color = c[&"glow"]
	var stops: Array = [glow.darkened(0.6), glow.darkened(0.3), glow, glow.lerp(Color.WHITE, 0.35), (c[&"corona"] as Color).lerp(Color.WHITE, 0.6), Color.WHITE]
	var out := PackedColorArray()
	for i in s.bands:
		var f: float = float(i) / maxf(s.bands - 1, 1) * (stops.size() - 1)
		var j: int = mini(floori(f), stops.size() - 2)
		out.append((stops[j] as Color).lerp(stops[j + 1], f - j))
	return out
