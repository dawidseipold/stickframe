@tool
class_name SFExplosionSim
extends RefCounted
## A simulated explosion (docs/FX.md §4, issues #34 and #174): a 3D fluid on the GPU (stable fluids
## on a collocated grid: MacCormack advection, a pressure projection, buoyancy, vorticity
## confinement, seeded turbulence) carrying heat, fuel and soot. Two bursts of fast particles from
## the emitter write their velocity, heat and fuel into the gas, which gives the violent growth and
## the mushroom; fuel burns where it is hot, heats the gas and leaves soot. A character's side
## silhouette can push the gas ([method set_body]). [method render] ray-marches the volume and
## shades it into the flat colour bands of the pixel look.
##
## Needs a GPU rendering device (Forward+ or Mobile renderer; Dawid 2026-12-20 accepted no CPU
## fallback): check [method is_supported]. Deterministic: one step per tick, seeded randomness.
##
## Grid: x forward (mirrored for a left-facing character by [method render]), y up from the
## ground, z towards the camera of a side view. The emitter is on the ground in the middle.

const _SHADER_DIR := "res://addons/stickframe/core/fx/shaders/"
const _MAX_SPLATS: int = 20000
const _MAX_CAPSULES: int = 64
const _PRESSURE_KEEP: float = 0.9
const _FIXED_DT: float = 1.0 / 60.0

var settings: SFExplosionSettings
## Where the emitter is on each tick relative to where it started (metres, turned as it turns);
## empty = it stays put. Set before running.
var emitter_path: Array[Transform3D] = []
## The cheap editor grid ([member SFExplosionSettings.preview_cell_size]) instead of the bake's.
var preview: bool = false
var tick: int = -1
## Cells along x, y, z, and the size of one cell in metres.
var size: Vector3i
var cell: float

var _rd: RenderingDevice
var _fluid: RID
var _fluid_pipe: RID
var _render: RID
var _render_pipe: RID
var _bufs: Dictionary = {}
var _sets: Dictionary = {}
var _render_sets: Dictionary = {}
var _out: RID
var _out_bytes: int = 0
var _vc: int = 0
var _dc: int = 0
var _pc: int = 0
# particles (metres, m/s)
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _born := PackedInt32Array()
var _life := PackedInt32Array()
var _caps := PackedFloat32Array()
var _cap_count: int = 0

static var _supported: int = -1


func _init(s: SFExplosionSettings = null, use_preview: bool = false) -> void:
	settings = s if s != null else SFExplosionSettings.new()
	preview = use_preview
	reset()


func _notification(what: int) -> void:
	# Methods can't be called while the object is being deleted: free inline (as free_gpu does).
	if what == NOTIFICATION_PREDELETE and _rd != null:
		for rid: RID in _render_sets.values() + _sets.values():
			if rid.is_valid() and _rd.uniform_set_is_valid(rid):
				_rd.free_rid(rid)
		for rid: RID in _bufs.values() + [_out, _fluid_pipe, _render_pipe, _fluid, _render]:
			if rid.is_valid():
				_rd.free_rid(rid)
		_rd.free()
		_rd = null


## Whether this machine can run the simulation (a local GPU rendering device exists).
static func is_supported() -> bool:
	if _supported < 0:
		var rd: RenderingDevice = RenderingServer.create_local_rendering_device()
		_supported = 1 if rd != null else 0
		if rd != null:
			rd.free()
	return _supported == 1


## Starts again from still air.
func reset() -> void:
	free_gpu()
	tick = -1
	var s: SFExplosionSettings = settings
	cell = s.preview_cell_size if preview else s.cell_size
	size = Vector3i(_cells(s.area.x), _cells(s.area.y), _cells(s.area.z))
	_spawn()
	if not is_supported():
		push_error("SFExplosionSim: no GPU rendering device (use the Forward+ or Mobile renderer).")
		return
	_rd = RenderingServer.create_local_rendering_device()
	_fluid = _load_shader("explosion_fluid.glsl")
	_render = _load_shader("explosion_render.glsl")
	_fluid_pipe = _rd.compute_pipeline_create(_fluid)
	_render_pipe = _rd.compute_pipeline_create(_render)
	var n: int = size.x * size.y * size.z
	for nm: String in ["v0", "v1", "curl", "inj"]:
		_bufs[nm] = _zeros(n * 16)
	for nm: String in ["d0", "d1"]:
		_bufs[nm] = _zeros(n * 8)
	for nm: String in ["p0", "p1", "div", "injt"]:
		_bufs[nm] = _zeros(n * 4)
	_bufs["parts"] = _zeros(_MAX_SPLATS * 32)
	_bufs["caps"] = _zeros(_MAX_CAPSULES * 32)
	_bufs["view"] = _zeros(64 * 16)
	for a in 2:
		for b in 2:
			for c in 2:
				var order: Array[String] = ["v%d" % a, "v%d" % (1 - a), "d%d" % b, "d%d" % (1 - b), "p%d" % c, "p%d" % (1 - c), "div", "curl", "inj", "injt", "parts", "caps"]
				_sets[Vector3i(a, b, c)] = _uniform_set(order, _fluid)
	_vc = 0
	_dc = 0
	_pc = 0


## Runs the simulation up to [param to_tick] (from the start when time goes back).
func run_to(to_tick: int) -> void:
	if to_tick < tick:
		reset()
	while tick < to_tick:
		step()


## The character's side silhouette for the next steps, as capsules in metres relative to the
## emitter's ground point (x forward, y up): each [a: Vector2, b: Vector2, radius: float,
## velocity: Vector2 in m/s]. It pushes the gas over the whole depth. Empty = no character.
func set_body(capsules: Array) -> void:
	_caps = PackedFloat32Array()
	_cap_count = 0
	if not settings.pushed_by_character:
		return
	var per_tick: float = _FIXED_DT / cell
	for capsule: Array in capsules:
		if _cap_count >= _MAX_CAPSULES:
			break
		var a: Vector2 = _to_cells2(capsule[0])
		var b: Vector2 = _to_cells2(capsule[1])
		var v: Vector2 = (capsule[3] as Vector2) * per_tick
		_caps.append_array([a.x, a.y, b.x, b.y, float(capsule[2]) / cell, v.x, v.y, settings.push_strength])
		_cap_count += 1


## One tick.
func step() -> void:
	tick += 1
	if _rd == null:
		return
	var splats: PackedFloat32Array = _move_particles(tick)
	var count: int = splats.size() / 8
	if count > 0:
		var bytes: PackedByteArray = splats.to_byte_array()
		_rd.buffer_update(_bufs["parts"], 0, bytes.size(), bytes)
		_dispatch(8, count)
	_dispatch(0)
	if _cap_count > 0:
		var cb: PackedByteArray = _caps.to_byte_array()
		_rd.buffer_update(_bufs["caps"], 0, cb.size(), cb)
		_dispatch(10)
	_dispatch(1)
	_dispatch(2)
	_vc = 1 - _vc
	_dispatch(3)
	for k in settings.pressure_passes:
		_dispatch(4)
		_pc = 1 - _pc
	_dispatch(5)
	_vc = 1 - _vc
	_dispatch(6)
	_vc = 1 - _vc
	_dc = 1 - _dc
	_rd.submit()
	_rd.sync()


## Whether anything is left to draw (a coarse render of the side view has a coloured pixel).
func is_alive() -> bool:
	if tick < maxi(settings.a_end, settings.b_end):
		return true
	var pixel: float = cell * 2.0
	var bounds: Rect2 = get_bounds(settings, pixel)
	var image: Image = render(Vector2i(ceili(bounds.size.x), ceili(bounds.size.y)), pixel, -bounds.position)
	return not image.get_used_rect().size == Vector2i.ZERO


## The explosion now as an image of [param image_size] art pixels at [param pixel_size] metres per
## pixel, the emitter's ground point at [param origin] (pixels). [param facing] -1 turns it round;
## [param view] is the camera's basis (side view by default). Draw it on twos by running to
## [method shown_tick] of the tick on screen.
func render(image_size: Vector2i, pixel_size: float, origin: Vector2, facing: int = 1, view: Basis = Basis()) -> Image:
	var image_bytes: int = image_size.x * image_size.y * 4
	if _rd == null or image_bytes == 0:
		return Image.create_empty(maxi(image_size.x, 1), maxi(image_size.y, 1), false, Image.FORMAT_RGBA8)
	var s: SFExplosionSettings = settings
	if _out_bytes != image_bytes:
		if _out.is_valid():
			_rd.free_rid(_out)
		_out = _zeros(image_bytes)
		_out_bytes = image_bytes
		_render_sets.clear()
	var key := Vector2i(_vc, _dc)
	if not _render_sets.has(key):
		_render_sets[key] = _uniform_set(["v%d" % _vc, "d%d" % _dc, "view", "__out"], _render)
	var fire: PackedColorArray = s.get_fire_colours()
	var nf: int = mini(fire.size(), s.fire_stops.size())
	var ns: int = mini(s.smoke_colours.size(), s.smoke_stops.size())
	var v := PackedFloat32Array()
	var fwd: Vector3 = -view.z
	v.append_array([pixel_size / cell, float(facing), origin.x, origin.y])
	v.append_array([size.x * 0.5 - 0.5 - s.area_shift / cell, -0.5, size.z * 0.5 - 0.5, 0.8])
	v.append_array([view.x.x, view.x.y, view.x.z, s.smoke_density * cell])
	v.append_array([view.y.x, view.y.y, view.y.z, 0.0])
	v.append_array([fwd.x, fwd.y, fwd.z, cell])
	v.append_array([s.glow_start, s.glow_full, s.glow_power, s.core])
	var light: Vector3 = s.light_direction.normalized() if s.light_direction != Vector3.ZERO else Vector3.UP
	v.append_array([light.x, light.y, light.z, s.light])
	v.append_array([s.ambient, s.smoke_threshold, s.get_glow(), 0.0])
	for k in nf:
		v.append_array([fire[k].r, fire[k].g, fire[k].b, s.fire_stops[k]])
	for k in ns:
		v.append_array([s.smoke_colours[k].r, s.smoke_colours[k].g, s.smoke_colours[k].b, s.smoke_stops[k]])
	var vb: PackedByteArray = v.to_byte_array()
	_rd.buffer_update(_bufs["view"], 0, vb.size(), vb)
	var pc := PackedByteArray()
	pc.resize(32)
	for k in 8:
		pc.encode_s32(k * 4, [size.x, size.y, size.z, image_size.x, image_size.y, nf, ns, 8][k])
	var cl: int = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(cl, _render_pipe)
	_rd.compute_list_bind_uniform_set(cl, _render_sets[key], 0)
	_rd.compute_list_set_push_constant(cl, pc, pc.size())
	_rd.compute_list_dispatch(cl, ceili(image_size.x / 8.0), ceili(image_size.y / 8.0), 1)
	_rd.compute_list_end()
	_rd.submit()
	_rd.sync()
	var data: PackedByteArray = _rd.buffer_get_data(_out, 0, image_bytes)
	return Image.create_from_data(image_size.x, image_size.y, false, Image.FORMAT_RGBA8, data)


## The simulation tick shown at [param t] when drawn on twos ([member SFExplosionSettings.step_ticks]).
static func shown_tick(t: int, s: SFExplosionSettings) -> int:
	return t - posmod(t, maxi(s.step_ticks, 1))


## The area the whole simulation can cover, in pixels relative to the emitter's ground point
## (y down, like images): a bake canvas this big clips nothing (docs/FX.md §4).
static func get_bounds(s: SFExplosionSettings, pixel_size: float) -> Rect2:
	var w: float = s.area.x / pixel_size
	var h: float = s.area.y / pixel_size
	return Rect2(-w * 0.5 + s.area_shift / pixel_size, -h, w, h)


# --- Inside ---------------------------------------------------------------------------------------

func _cells(metres: float) -> int:
	return maxi(4, ceili(metres / cell / 4.0) * 4)


func _to_cells2(p: Vector2) -> Vector2:
	return Vector2((p.x - settings.area_shift) / cell + size.x * 0.5 - 0.5, p.y / cell - 0.5)


func _to_cells(p: Vector3) -> Vector3:
	return Vector3((p.x - settings.area_shift) / cell + size.x * 0.5 - 0.5, p.y / cell - 0.5, p.z / cell + size.z * 0.5 - 0.5)


## Both bursts, fixed by the seed: start points on the emitter and launch velocities.
func _spawn() -> void:
	var s: SFExplosionSettings = settings
	_pos.clear()
	_vel.clear()
	_born.clear()
	_life.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.rng_seed, "explosion particles"])
	var tilt := Basis(Vector3.UP, -deg_to_rad(s.turn_degrees)) * Basis(Vector3.BACK, -deg_to_rad(s.tilt_degrees))
	var shift := Vector3(s.offset.x, s.offset.y, 0.0)
	var r: float = s.emitter_radius
	var hh: float = s.emitter_height
	var top_area: float = PI * r * r
	var side_area: float = TAU * r * hh * s.side_emission
	for burst: Array in [[s.a_count, s.a_start, s.a_end, s.a_life, s.a_speed, s.a_spread],
			[s.b_count, s.b_start, s.b_end, s.b_life, s.b_speed, s.b_spread]]:
		for k in int(burst[0]):
			var p: Vector3
			var nrm: Vector3
			if s.shape == SFExplosionSettings.Shape.SPHERE:
				nrm = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
				p = nrm * r
			elif rng.randf() * (top_area + side_area) < top_area:
				var rr: float = r * sqrt(rng.randf())
				var an: float = rng.randf() * TAU
				p = Vector3(cos(an) * rr, hh, sin(an) * rr)
				nrm = Vector3.UP
			else:
				var an2: float = rng.randf() * TAU
				nrm = Vector3(cos(an2), 0.0, sin(an2))
				p = nrm * r + Vector3(0.0, rng.randf() * hh, 0.0)
			var jitter := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			_pos.append(tilt * p + shift)
			_vel.append(tilt * (nrm * float(burst[4]) + jitter * float(burst[5])))
			_born.append(int(burst[1]) + int(rng.randf() * float(maxi(int(burst[2]) - int(burst[1]), 0))))
			_life.append(maxi(1, int(float(burst[3]) * (1.0 - rng.randf()))))


## Moves the live particles one tick and returns their splats (two per particle along its path):
## position in cells, radius in cells, velocity in cells per tick, heat.
func _move_particles(t: int) -> PackedFloat32Array:
	var s: SFExplosionSettings = settings
	var out := PackedFloat32Array()
	var g := Vector3(0.0, -s.particle_gravity * _FIXED_DT, 0.0)
	var radius: float = maxf(s.particle_radius / cell, 1.5)  # a coarse preview grid still gets hit
	for k in _pos.size():
		if t < _born[k] or t >= _born[k] + _life[k]:
			continue
		if t == _born[k] and not emitter_path.is_empty():
			# A moving, turning emitter: each particle leaves from where it was when it was born.
			var tr: Transform3D = emitter_path[mini(t, emitter_path.size() - 1)]
			_pos[k] = tr * _pos[k]
			_vel[k] = tr.basis * _vel[k]
		var prev: Vector3 = _pos[k]
		_vel[k] += g
		_pos[k] += _vel[k] * _FIXED_DT
		if _pos[k].y < 0.0:
			if s.stop_on_ground:
				_life[k] = 0
				continue
			_pos[k].y = 0.0
			_vel[k].y = absf(_vel[k].y) * 0.2
		var vc: Vector3 = _vel[k] * _FIXED_DT / cell
		for half in 2:
			var q: Vector3 = _to_cells(prev.lerp(_pos[k], 0.5 + 0.5 * half))
			out.append_array([q.x, q.y, q.z, radius, vc.x, vc.y, vc.z, 1.0])
		if out.size() / 8 >= _MAX_SPLATS - 1:
			break
	return out


func _dispatch(mode: int, count: int = 0) -> void:
	var s: SFExplosionSettings = settings
	var to_cells_acc: float = _FIXED_DT * _FIXED_DT / cell
	var f := PackedFloat32Array()
	f.resize(24)
	f[4] = s.buoyancy * to_cells_acc
	f[5] = s.smoke_weight * to_cells_acc
	f[6] = s.curl
	f[7] = 1.0 - s.cooling
	f[8] = float(posmod(s.rng_seed, 997)) * 13.37
	f[9] = 1.0 - s.smoke_fade
	f[10] = float(count)
	f[11] = _PRESSURE_KEEP
	f[12] = s.soot_from_fire
	f[13] = s.soot_at_source
	f[14] = s.ground_grip
	f[15] = s.wind * _FIXED_DT / cell
	f[16] = s.turbulence
	f[17] = float(tick)
	f[18] = maxf(s.turbulence_size / cell, 0.5)
	f[19] = float(_cap_count)
	f[20] = s.burn_rate
	f[21] = s.burn_heat
	f[22] = s.ignite_heat
	f[23] = s.fuel
	var b: PackedByteArray = f.to_byte_array()
	b.encode_s32(0, size.x)
	b.encode_s32(4, size.y)
	b.encode_s32(8, size.z)
	b.encode_s32(12, mode)
	var cl: int = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(cl, _fluid_pipe)
	_rd.compute_list_bind_uniform_set(cl, _sets[Vector3i(_vc, _dc, _pc)], 0)
	_rd.compute_list_set_push_constant(cl, b, b.size())
	if mode == 8:
		_rd.compute_list_dispatch(cl, maxi(1, ceili(count / 64.0)), 1, 1)
	else:
		_rd.compute_list_dispatch(cl, ceili(size.x / 4.0), ceili(size.y / 4.0), ceili(size.z / 4.0))
	_rd.compute_list_end()


func _load_shader(file: String) -> RID:
	var source := load(_SHADER_DIR + file) as RDShaderFile
	return _rd.shader_create_from_spirv(source.get_spirv())


func _zeros(bytes: int) -> RID:
	var z := PackedByteArray()
	z.resize(bytes)
	return _rd.storage_buffer_create(bytes, z)


func _uniform_set(names: Array[String], shader: RID) -> RID:
	var uniforms: Array[RDUniform] = []
	for k in names.size():
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = k
		u.add_id(_out if names[k] == "__out" else _bufs[names[k]])
		uniforms.append(u)
	return _rd.uniform_set_create(uniforms, shader, 0)


## Frees the GPU device and everything on it now (it is also freed with the simulation).
func free_gpu() -> void:
	if _rd == null:
		return
	for rid: RID in _render_sets.values() + _sets.values():
		if rid.is_valid() and _rd.uniform_set_is_valid(rid):
			_rd.free_rid(rid)
	for rid: RID in _bufs.values() + [_out]:
		if rid.is_valid():
			_rd.free_rid(rid)
	for rid: RID in [_fluid_pipe, _render_pipe, _fluid, _render]:
		if rid.is_valid():
			_rd.free_rid(rid)
	_rd.free()
	_rd = null
	_bufs.clear()
	_sets.clear()
	_render_sets.clear()
	_out = RID()
	_out_bytes = 0
