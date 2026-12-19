@tool
class_name SFFxView
extends Node
## Adds the motion smears to an [SFPixelView] (docs/FX.md §2, issue #32): weapon trails drawn by
## their style shader behind the character, and the body smear pulled out of the character's own
## pixels. Feed it with [method record] once per tick (or per scrub, with continuous = false); read
## [method get_texture]. Works in the editor, in a bake and in game alike, and the same records
## always give the same pixels.
##
## Trail ribbons live on [member fx_layer]; only this view's camera renders it, so other cameras
## should leave that layer out of their cull mask (like the pixel layer).

const COMPOSITE_SHADER: Shader = preload("res://addons/stickframe/core/fx/shaders/sf_fx_composite.gdshader")

@export var pixel_view: SFPixelView:
	set(value):
		pixel_view = value
		_connect_source()
@export var settings: SFSmearSettings:
	set(value):
		settings = value
		_apply_style()
## Render layer (1-20) of the trail ribbons.
@export_range(1, 20) var fx_layer: int = 19
## Show the body smear and the trails (off = the clean character, for checking without effects).
@export var effects_on: bool = true

var history := SFMotionHistory.new()

var _trail_viewport: SubViewport
var _trail_camera: Camera3D
var _composite_viewport: SubViewport
var _composite_rect: ColorRect
var _composite: ShaderMaterial
var _trail_meshes: Dictionary[StringName, MeshInstance3D] = {}
var _blade_meshes: Dictionary[StringName, MeshInstance3D] = {}
var _trail_material: ShaderMaterial
var _blade_material: ShaderMaterial


func _init() -> void:
	settings = SFSmearSettings.new()
	settings.trail_style = SFTrailStyle.make_wind()


func _ready() -> void:
	_build()
	_connect_source()


## The character with its smears, in art pixels ([member SFPixelView.resolution]).
func get_texture() -> ViewportTexture:
	return _composite_viewport.get_texture() if _composite_viewport != null else null


## Only the trails (FX layer for a separate sprite layer, docs/FX.md §6).
func get_trail_texture() -> ViewportTexture:
	return _trail_viewport.get_texture() if _trail_viewport != null else null


## Records the subject's pose and items at [param tick] and updates the smears.
## [param continuous] false after a jump in time (scrub, cut, new clip): no smear bridges it.
func record(tick: int, continuous: bool = true) -> void:
	var stickman := _subject()
	if stickman == null or stickman.get_skeleton() == null:
		return
	var skeleton: Skeleton3D = stickman.get_skeleton()
	history.max_age = maxi(settings.trail_life + 2, settings.body_max_hold + 2) * 4
	history.record(tick, skeleton, _items(stickman), continuous)
	update()


## Rebuilds the trail ribbons and the smear inputs from [member history] (after a camera move).
func update() -> void:
	if _composite == null or pixel_view == null:
		return
	pixel_view.sync()
	_sync_camera()
	var on: bool = effects_on and settings != null
	_update_trails(on and settings.trail_enabled)
	_update_body(on and settings.body_enabled)


## Renders now and returns the composite image (bakes, previews).
func render_image() -> Image:
	update()
	var viewports: Array[SubViewport] = [_trail_viewport, _composite_viewport]
	for i in 2:
		await pixel_view.render_image()
		for v in viewports:
			v.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	for v in viewports:
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return _composite_viewport.get_texture().get_image()


# --- Building -------------------------------------------------------------------------------------

func _build() -> void:
	if _trail_viewport != null:
		return
	_trail_viewport = SubViewport.new()
	_trail_viewport.name = "TrailPass"
	_trail_viewport.transparent_bg = true
	_trail_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_trail_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_trail_viewport.use_taa = false
	_trail_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_trail_viewport, false, Node.INTERNAL_MODE_FRONT)
	_trail_camera = Camera3D.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_trail_camera.environment = environment
	_trail_viewport.add_child(_trail_camera)
	_trail_camera.current = true

	_composite_viewport = SubViewport.new()
	_composite_viewport.name = "FxComposite"
	_composite_viewport.transparent_bg = true
	_composite_viewport.disable_3d = true
	_composite_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_composite_viewport, false, Node.INTERNAL_MODE_FRONT)
	_composite = ShaderMaterial.new()
	_composite.shader = COMPOSITE_SHADER
	_composite_rect = ColorRect.new()
	_composite_rect.material = _composite
	_composite_viewport.add_child(_composite_rect)
	_composite.set_shader_parameter(&"trail_tex", _trail_viewport.get_texture())
	_apply_style()


func _connect_source() -> void:
	if _composite == null or pixel_view == null:
		return
	_composite.set_shader_parameter(&"character_tex", pixel_view.get_texture())
	var size: Vector2i = pixel_view.resolution
	_trail_viewport.size = size
	_composite_viewport.size = size
	_composite_rect.size = Vector2(size)


func _apply_style() -> void:
	if settings == null:
		return
	var style: SFTrailStyle = settings.trail_style if settings.trail_style != null else SFTrailStyle.make_wind()
	_trail_material = style.make_material()
	_trail_material.set_shader_parameter(&"seed", settings.rng_seed)
	for mesh: MeshInstance3D in _trail_meshes.values():
		mesh.material_override = _trail_material
	_blade_material = SFTrailStyle.make_blade(Color.BLACK).make_material()
	_blade_material.render_priority = 1
	_blade_material.set_shader_parameter(&"seed", settings.rng_seed)
	for mesh: MeshInstance3D in _blade_meshes.values():
		mesh.material_override = _blade_material


func _subject() -> SFStickman:
	return pixel_view.subject as SFStickman if pixel_view != null else null


func _sync_camera() -> void:
	var source: Camera3D = pixel_view.get_camera()
	if source == null:
		return
	_trail_viewport.world_3d = source.get_world_3d()
	_trail_camera.projection = source.projection
	_trail_camera.size = source.size
	_trail_camera.fov = source.fov
	_trail_camera.near = source.near
	_trail_camera.far = source.far
	_trail_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_trail_camera.global_transform = source.global_transform
	_trail_camera.cull_mask = 1 << (fx_layer - 1)
	var size: Vector2i = pixel_view.resolution
	if _trail_viewport.size != size:
		_connect_source()


## Held items: hand name → world transform of the weapon frame (the frame its points are drawn in).
static func _items(stickman: SFStickman) -> Dictionary[StringName, Transform3D]:
	var out: Dictionary[StringName, Transform3D] = {}
	var model: Node3D = stickman.get_model()
	if model == null:
		return out
	for node: Node in model.find_children("Weapon", "MeshInstance3D", true, false):
		var weapon: SFWeapon = node.get_meta(&"weapon") as SFWeapon if node.has_meta(&"weapon") else null
		var hand: StringName = node.get_parent().get_parent().name if node.get_parent() != null and node.get_parent().get_parent() != null else &""
		if weapon == null or hand == &"":
			continue
		var to_grip: Transform3D = SFWeaponMount.get_weapon_to_grip(model, hand, weapon)
		out[hand] = (node as Node3D).global_transform * to_grip
	return out


# --- Trails ---------------------------------------------------------------------------------------

func _update_trails(on: bool) -> void:
	_composite.set_shader_parameter(&"use_trail", on)
	var stickman := _subject()
	var weapons: Dictionary[StringName, SFWeapon] = {}
	if on and stickman != null and stickman.get_model() != null:
		for node: Node in stickman.get_model().find_children("Weapon", "MeshInstance3D", true, false):
			var weapon: SFWeapon = node.get_meta(&"weapon") as SFWeapon if node.has_meta(&"weapon") else null
			if weapon != null and weapon.edge_points.size() >= 2:
				weapons[node.get_parent().get_parent().name] = weapon
	for meshes: Dictionary in [_trail_meshes, _blade_meshes]:
		for hand: StringName in meshes.keys():
			if not weapons.has(hand):
				(meshes[hand] as Node).queue_free()
				meshes.erase(hand)
	var palette: SFPalette = pixel_view.get_active_palette()
	_blade_material.set_shader_parameter(&"blade_colour", palette.item_colour)
	for m: ShaderMaterial in [_trail_material, _blade_material]:
		m.set_shader_parameter(&"now_tick", history.get_now())
	var blade_settings: SFSmearSettings = settings.duplicate() as SFSmearSettings
	blade_settings.trail_life = settings.blade_life
	blade_settings.trail_threshold = settings.blade_threshold
	blade_settings.trail_full_speed = maxf(settings.trail_full_speed, settings.blade_threshold + 1.0)
	blade_settings.trail_inner = 0.0
	blade_settings.trail_outer = 0.0
	for hand: StringName in weapons:
		var weapon: SFWeapon = weapons[hand]
		var a: Vector3 = weapon.edge_points[0]
		var b: Vector3 = weapon.edge_points[1]
		_set_ribbon(_trail_meshes, hand, "Trail", _trail_material, SFWeaponTrail.build(history, hand, a, b, settings, pixel_view.get_pixel_size()))
		var blade: ArrayMesh = SFWeaponTrail.build(history, hand, a, b, blade_settings, pixel_view.get_pixel_size()) if settings.blade_enabled else null
		_set_ribbon(_blade_meshes, hand, "Blade", _blade_material, blade)


func _set_ribbon(meshes: Dictionary[StringName, MeshInstance3D], hand: StringName, prefix: String, material: ShaderMaterial, mesh: ArrayMesh) -> void:
	var node: MeshInstance3D = meshes.get(hand)
	if node == null:
		node = MeshInstance3D.new()
		node.name = prefix + String(hand)
		node.layers = 1 << (fx_layer - 1)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = material
		node.top_level = true
		add_child(node, false, Node.INTERNAL_MODE_BACK)
		meshes[hand] = node
	node.mesh = mesh
	node.global_transform = Transform3D.IDENTITY


# --- Body smear -----------------------------------------------------------------------------------

## Steps back along the motion the light pass gets (smooth arcs from 4).
const SMEAR_STEPS: int = 4
const SMEAR_STRIDE: int = 32


func _update_body(on: bool) -> void:
	var samples: Array[Dictionary] = history.get_samples()
	if not on or samples.size() < 2 or history.get_hold_age() >= settings.body_max_hold:
		pixel_view.set_smear({})
		return
	var t0: float = float(int(samples[-1][&"tick"]))
	var gap: float = t0 - float(int(samples[-2][&"tick"]))
	var reach: float = gap * settings.body_length
	if reach <= 0.0:
		pixel_view.set_smear({})
		return
	var now_bones: Array = samples[-1][&"bones"]
	var now_items: Dictionary = samples[-1][&"items"]
	var keys: Array[StringName] = pixel_view.get_rigid_keys()
	var rigid: Dictionary[StringName, int] = {}
	var past: Array[Projection] = []
	past.resize(SMEAR_STEPS * SMEAR_STRIDE)
	past.fill(Projection.IDENTITY)
	for j in range(1, SMEAR_STEPS + 1):
		var t: float = t0 - reach * float(j) / float(SMEAR_STEPS)
		var base: int = (j - 1) * SMEAR_STRIDE
		var bones: Array[Transform3D] = _bones_at(samples, t)
		for i in mini(bones.size(), 24):
			past[base + i] = Projection(bones[i] * (now_bones[i] as Transform3D).affine_inverse())
		var slot: int = 24
		for key: StringName in keys:
			if slot >= SMEAR_STRIDE:
				break
			var then: Transform3D
			var now: Transform3D
			if String(key).begins_with("bone:"):
				var bone: int = _subject().get_skeleton().find_bone(String(key).substr(5))
				if bone < 0 or bone >= bones.size():
					continue
				then = bones[bone]
				now = now_bones[bone]
			elif now_items.has(key):
				then = _item_at(samples, key, t)
				now = now_items[key]
			else:
				continue
			past[base + slot] = Projection(then * now.affine_inverse())
			rigid[key] = slot
			slot += 1
	var weights := PackedFloat32Array()
	weights.resize(SMEAR_STRIDE)
	weights.fill(settings.body_default_weight)
	var skeleton: Skeleton3D = _subject().get_skeleton()
	for i in mini(skeleton.get_bone_count(), 24):
		weights[i] = settings.body_weights.get(skeleton.get_bone_name(i), settings.body_default_weight)
	for key: StringName in rigid:
		var name: StringName = StringName(String(key).substr(5)) if String(key).begins_with("bone:") else StringName("item:" + String(key))
		weights[rigid[key]] = settings.body_weights.get(name, settings.body_default_weight)
	var pixel: float = pixel_view.get_pixel_size()
	var camera: Camera3D = pixel_view.get_camera()
	var params: Dictionary = {
		&"smear_steps": SMEAR_STEPS,
		&"smear_step_time": reach / float(SMEAR_STEPS),
		&"smear_pixel": pixel,
		&"smear_threshold": settings.body_threshold,
		&"smear_full": settings.body_threshold + settings.body_full_speed,
		&"smear_tooth": settings.body_tooth_width * pixel,
		&"smear_jag": settings.body_jag,
		&"smear_bias": settings.body_trailing_bias,
		&"smear_drawing": history.get_now() / maxi(settings.body_step_ticks, 1),
		&"smear_seed": settings.rng_seed,
		&"smear_view": camera.global_basis.z.normalized() if camera != null else Vector3.BACK,
		&"smear_weight": weights,
		&"smear_max": settings.body_max_pull * pixel,
	}
	pixel_view.set_smear(params, past, rigid)


## Every bone's world transform at [param tick] (between drawings: lerp and slerp).
static func _bones_at(samples: Array[Dictionary], tick: float) -> Array[Transform3D]:
	var pair: Array = _bracket(samples, tick)
	var a: Array = samples[pair[0]][&"bones"]
	var b: Array = samples[pair[1]][&"bones"]
	var out: Array[Transform3D] = []
	for i in a.size():
		out.append((a[i] as Transform3D).interpolate_with(b[i], pair[2]))
	return out


static func _item_at(samples: Array[Dictionary], key: StringName, tick: float) -> Transform3D:
	var pair: Array = _bracket(samples, tick)
	var a: Dictionary = samples[pair[0]][&"items"]
	var b: Dictionary = samples[pair[1]][&"items"]
	if not a.has(key) or not b.has(key):
		return b.get(key, a.get(key, Transform3D.IDENTITY))
	return (a[key] as Transform3D).interpolate_with(b[key], pair[2])


## [older index, newer index, weight] of the samples around [param tick].
static func _bracket(samples: Array[Dictionary], tick: float) -> Array:
	for k in range(samples.size() - 1, 0, -1):
		var ta: float = float(int(samples[k - 1][&"tick"]))
		var tb: float = float(int(samples[k][&"tick"]))
		if tick >= ta:
			return [k - 1, k, clampf((tick - ta) / maxf(tb - ta, 1e-6), 0.0, 1.0)]
	return [0, 0, 0.0]
