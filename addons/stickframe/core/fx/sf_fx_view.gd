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
## The clip's resolved events ([SFEventResolver]); its `smear` ranges steer the smears by hand.
var events: Array[SFGameEvent] = []

## Settings in force at the current tick (after `smear` events) and the parts they allow.
var _active: SFSmearSettings
## Weapon triangles in the weapon frame, by mesh instance id (blade smear copies).
var _shapes: Dictionary[int, PackedVector3Array] = {}
var _parts: PackedStringArray = PackedStringArray()

var _trail_viewport: SubViewport
var _trail_camera: Camera3D
var _composite_viewport: SubViewport
var _composite_rect: ColorRect
var _composite: ShaderMaterial
var _trail_meshes: Dictionary[StringName, MeshInstance3D] = {}
var _blade_meshes: Dictionary[StringName, MeshInstance3D] = {}
var _trail_material: ShaderMaterial
var _blade_material: ShaderMaterial
var _style_in_use: SFTrailStyle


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
	if on:
		_activate(history.get_now())
	else:
		_active = settings
	_update_trails(on and _active.trail_enabled)
	_update_body(on and _active.body_enabled)


## The `smear` events covering [param tick], merged in order (a later one wins).
func get_smear_overrides(tick: int) -> Dictionary:
	var out: Dictionary = {}
	for e: SFGameEvent in events:
		if e.type != &"smear":
			continue
		var last: int = e.end_tick if e.end_tick >= 0 else e.tick
		if tick >= e.tick and tick <= last:
			out.merge(e.payload, true)
	return out


## Applies the `smear` events at [param tick] to a copy of [member settings].
func _activate(tick: int) -> void:
	var o: Dictionary = get_smear_overrides(tick)
	_parts = PackedStringArray()
	if o.is_empty():
		_active = settings
		_use_style(settings.trail_style)
		return
	var s: SFSmearSettings = settings.duplicate() as SFSmearSettings
	var mode: String = String(o.get(&"mode", "auto"))
	var size: float = maxf(float(o.get(&"size", 1.0)), 0.0)
	var trail_size: float = maxf(float(o.get(&"trail_size", 1.0)), 0.0)
	if mode == "off":
		s.body_enabled = false
		s.blade_enabled = false
		s.trail_enabled = false
	elif mode == "force":
		# Any motion at all smears at full strength.
		s.body_threshold = 0.0
		s.body_full_speed = 0.05
		s.blade_threshold = 0.0
		s.trail_threshold = 0.0
		s.trail_full_speed = 0.05
	s.body_tail = maxi(roundi(s.body_tail * size), 1)
	s.blade_life = maxi(roundi(s.blade_life * size), 1)
	s.trail_life = maxi(roundi(s.trail_life * trail_size), 1)
	var style: SFTrailStyle = o.get(&"style") as SFTrailStyle
	if style != null:
		s.trail_style = style
	_use_style(s.trail_style)
	var parts: String = String(o.get(&"parts", "")).strip_edges()
	if parts != "":
		for p in parts.split(",", false):
			_parts.append(p.strip_edges())
	_active = s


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
	_style_in_use = settings.trail_style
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


## Switches the trail material when a `smear` event changes the style (and back after it).
func _use_style(style: SFTrailStyle) -> void:
	if style == _style_in_use:
		return
	_style_in_use = style
	var shown: SFTrailStyle = style if style != null else SFTrailStyle.make_wind()
	_trail_material = shown.make_material()
	_trail_material.set_shader_parameter(&"seed", settings.rng_seed)
	for mesh: MeshInstance3D in _trail_meshes.values():
		mesh.material_override = _trail_material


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
		out[hand] = _fresh_global(node as Node3D) * to_grip
	return out


## [param node]'s world transform from the skeleton's current pose. A BoneAttachment3D only
## catches up with a new pose on the next frame, so its global_transform lags right after a pose
## change (a trail would then be one drawing late).
static func _fresh_global(node: Node3D) -> Transform3D:
	var local := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n is Node3D:
		if n is BoneAttachment3D:
			var attachment := n as BoneAttachment3D
			var skeleton := attachment.get_parent() as Skeleton3D
			var bone: int = attachment.bone_idx
			if skeleton == null or bone < 0 or attachment.use_external_skeleton:
				return node.global_transform
			var to_world: Transform3D = skeleton.global_transform if skeleton.is_inside_tree() else skeleton.transform
			return to_world * skeleton.get_bone_global_pose(bone) * local
		local = (n as Node3D).transform * local
		n = n.get_parent()
	return node.global_transform


# --- Trails ---------------------------------------------------------------------------------------

func _update_trails(on: bool) -> void:
	_composite.set_shader_parameter(&"use_trail", on)
	var stickman := _subject()
	var weapons: Dictionary[StringName, SFWeapon] = {}
	var shapes: Dictionary[StringName, PackedVector3Array] = {}
	if on and stickman != null and stickman.get_model() != null:
		var model: Node3D = stickman.get_model()
		for node: Node in model.find_children("Weapon", "MeshInstance3D", true, false):
			var weapon: SFWeapon = node.get_meta(&"weapon") as SFWeapon if node.has_meta(&"weapon") else null
			var hand: StringName = node.get_parent().get_parent().name
			if weapon != null and weapon.edge_points.size() >= 2 and (_parts.is_empty() or _parts.has("item:" + String(hand))):
				weapons[hand] = weapon
				shapes[hand] = _shape(node as MeshInstance3D, SFWeaponMount.get_weapon_to_grip(model, hand, weapon))
	for meshes: Dictionary in [_trail_meshes, _blade_meshes]:
		for hand: StringName in meshes.keys():
			if not weapons.has(hand):
				(meshes[hand] as Node).queue_free()
				meshes.erase(hand)
	var palette: SFPalette = pixel_view.get_active_palette()
	_blade_material.set_shader_parameter(&"blade_colour", palette.item_colour)
	for m: ShaderMaterial in [_trail_material, _blade_material]:
		m.set_shader_parameter(&"now_tick", history.get_now())
	var blade_settings: SFSmearSettings = _active.duplicate() as SFSmearSettings
	blade_settings.trail_life = _active.blade_life
	blade_settings.trail_threshold = _active.blade_threshold
	blade_settings.trail_full_speed = maxf(_active.trail_full_speed, _active.blade_threshold + 1.0)
	blade_settings.trail_inner = 0.0
	blade_settings.trail_outer = 0.0
	for hand: StringName in weapons:
		var weapon: SFWeapon = weapons[hand]
		var a: Vector3 = weapon.edge_points[0]
		var b: Vector3 = weapon.edge_points[1]
		_set_ribbon(_trail_meshes, hand, "Trail", _trail_material, SFWeaponTrail.build(history, hand, a, b, settings, pixel_view.get_pixel_size()))
		var blade: ArrayMesh = SFWeaponTrail.build_copies(history, hand, shapes[hand], a, b, blade_settings, pixel_view.get_pixel_size()) if _active.blade_enabled else null
		_set_ribbon(_blade_meshes, hand, "Blade", _blade_material, blade)


## The weapon's triangles in its own frame (cached per mesh).
func _shape(node: MeshInstance3D, to_grip: Transform3D) -> PackedVector3Array:
	var key: int = node.mesh.get_instance_id() if node.mesh != null else 0
	if not _shapes.has(key):
		if _shapes.size() > 8:
			_shapes.clear()
		_shapes[key] = SFWeaponTrail.mesh_triangles(node.mesh, to_grip.affine_inverse())
	return _shapes[key]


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

## Joints the body smear reads (the composite shader's array size).
const MAX_STATIONS: int = 32


## Feeds the composite the joints' places and speeds on the art grid (v44 edge17 stations): every
## bone's head, its speed since the previous drawing and the speed before that (for the bend).
func _update_body(on: bool) -> void:
	var samples: Array[Dictionary] = history.get_samples()
	var camera: Camera3D = pixel_view.get_camera()
	if not on or camera == null or samples.size() < 2 or history.get_hold_age() >= _active.body_max_hold:
		_composite.set_shader_parameter(&"station_count", 0)
		return
	var skeleton: Skeleton3D = _subject().get_skeleton()
	var to_art: Vector2 = Vector2(pixel_view.resolution) / camera.get_viewport().get_visible_rect().size
	var gap: float = maxf(1.0, float(int(samples[-1][&"tick"]) - int(samples[-2][&"tick"])))
	var gap_before: float = gap
	if samples.size() > 2:
		gap_before = maxf(1.0, float(int(samples[-2][&"tick"]) - int(samples[-3][&"tick"])))
	var now: Array = samples[-1][&"bones"]
	var before: Array = samples[-2][&"bones"]
	var older: Array = samples[-3][&"bones"] if samples.size() > 2 else before
	var stations: Array[Vector4] = []
	var previous: Array[Vector2] = []
	for i in mini(now.size(), MAX_STATIONS):
		var weight: float = _part_weight(skeleton.get_bone_name(i))
		var p0: Vector2 = camera.unproject_position((now[i] as Transform3D).origin) * to_art
		var p1: Vector2 = camera.unproject_position((before[i] as Transform3D).origin) * to_art
		var p2: Vector2 = camera.unproject_position((older[i] as Transform3D).origin) * to_art
		var v: Vector2 = (p0 - p1) / gap * weight
		stations.append(Vector4(p0.x, p0.y, v.x, v.y))
		previous.append((p1 - p2) / gap_before * weight)
	var palette: SFPalette = pixel_view.get_active_palette()
	_composite.set_shader_parameter(&"stations", stations)
	_composite.set_shader_parameter(&"station_before", previous)
	_composite.set_shader_parameter(&"station_count", stations.size())
	_composite.set_shader_parameter(&"item_colour", palette.item_colour)
	_composite.set_shader_parameter(&"eye_colour", palette.eye_colour)
	_composite.set_shader_parameter(&"threshold", _active.body_threshold)
	_composite.set_shader_parameter(&"full_speed", _active.body_full_speed)
	_composite.set_shader_parameter(&"tail", _active.body_tail)
	_composite.set_shader_parameter(&"cut", _active.body_cut)
	_composite.set_shader_parameter(&"wave", _active.body_wave)
	_composite.set_shader_parameter(&"dark_end", _active.body_dark_end)
	_composite.set_shader_parameter(&"dark_colour", palette.sample(0.0))
	_composite.set_shader_parameter(&"now_tick", history.get_now())


## How much [param part] may smear now: its weight, or with a `smear` event's parts list, 1 for the
## listed parts and 0 for the rest.
func _part_weight(part: StringName) -> float:
	if not _parts.is_empty():
		return 1.0 if _parts.has(String(part)) else 0.0
	return _active.body_weights.get(part, _active.body_default_weight)
