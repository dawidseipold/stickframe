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
const MAX_SEGMENTS: int = 40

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
var _trail_material: ShaderMaterial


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
	for hand: StringName in _trail_meshes.keys():
		if not weapons.has(hand):
			_trail_meshes[hand].queue_free()
			_trail_meshes.erase(hand)
	_trail_material.set_shader_parameter(&"now_tick", history.get_now())
	for hand: StringName in weapons:
		var weapon: SFWeapon = weapons[hand]
		var mesh: ArrayMesh = SFWeaponTrail.build(history, hand, weapon.edge_points[0], weapon.edge_points[1], settings, pixel_view.get_pixel_size())
		var node: MeshInstance3D = _trail_meshes.get(hand)
		if node == null:
			node = MeshInstance3D.new()
			node.name = "Trail" + String(hand)
			node.layers = 1 << (fx_layer - 1)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.material_override = _trail_material
			node.top_level = true
			add_child(node, false, Node.INTERNAL_MODE_BACK)
			_trail_meshes[hand] = node
		node.mesh = mesh
		node.global_transform = Transform3D.IDENTITY


# --- Body smear -----------------------------------------------------------------------------------

func _update_body(on: bool) -> void:
	var samples: Array[Dictionary] = history.get_samples()
	var stickman := _subject()
	if not on or samples.size() < 2 or stickman == null or history.get_hold_age() >= settings.body_max_hold:
		_composite.set_shader_parameter(&"smear_on", false)
		return
	var skeleton: Skeleton3D = stickman.get_skeleton()
	var a: Dictionary = samples[-2]
	var b: Dictionary = samples[-1]
	var dt: float = maxf(1.0, float(int(b[&"tick"]) - int(a[&"tick"])))
	var pa: PackedVector2Array = _project_joints(a[&"bones"], skeleton, stickman.get_model())
	var pb: PackedVector2Array = _project_joints(b[&"bones"], skeleton, stickman.get_model())
	var pairs: Array[Vector2i] = _segments(skeleton, stickman.get_model())
	var points: Array[Vector4] = []
	var velocities: Array[Vector4] = []
	for pair in pairs:
		if points.size() >= MAX_SEGMENTS:
			break
		var va: Vector2 = (pb[pair.x] - pa[pair.x]) / dt
		var vb: Vector2 = (pb[pair.y] - pa[pair.y]) / dt
		points.append(Vector4(pb[pair.x].x, pb[pair.x].y, pb[pair.y].x, pb[pair.y].y))
		velocities.append(Vector4(va.x, va.y, vb.x, vb.y))
	while points.size() < MAX_SEGMENTS:
		points.append(Vector4.ZERO)
		velocities.append(Vector4.ZERO)
	var palette: SFPalette = pixel_view.get_active_palette()
	_composite.set_shader_parameter(&"smear_on", true)
	_composite.set_shader_parameter(&"segment_count", mini(pairs.size(), MAX_SEGMENTS))
	_composite.set_shader_parameter(&"segment_points", points)
	_composite.set_shader_parameter(&"segment_velocities", velocities)
	_composite.set_shader_parameter(&"threshold", settings.body_threshold)
	_composite.set_shader_parameter(&"full_speed", settings.body_threshold + settings.body_full_speed)
	_composite.set_shader_parameter(&"max_length", settings.body_max_length)
	_composite.set_shader_parameter(&"max_cut", settings.body_max_cut)
	_composite.set_shader_parameter(&"streak_width", settings.body_streak_width)
	_composite.set_shader_parameter(&"gaps", settings.body_gaps)
	_composite.set_shader_parameter(&"dark_tail", settings.body_dark_tail)
	_composite.set_shader_parameter(&"drawing", history.get_now() / maxi(settings.body_step_ticks, 1))
	_composite.set_shader_parameter(&"seed", settings.rng_seed)
	_composite.set_shader_parameter(&"item_colour", palette.item_colour)
	_composite.set_shader_parameter(&"eye_colour", palette.eye_colour)
	_composite.set_shader_parameter(&"dark_colour", palette.ramp[0] if not palette.ramp.is_empty() else Color.BLACK)


## Joint i's art-pixel position for every bone, then the body's tip points (hands, head) after them.
func _project_joints(bones: Array, skeleton: Skeleton3D, model: Node3D) -> PackedVector2Array:
	var camera: Camera3D = pixel_view.get_camera()
	var scale: float = float(maxi(pixel_view.look.supersample, 1))
	var out := PackedVector2Array()
	for t in bones:
		out.append(camera.unproject_position((t as Transform3D).origin) / scale)
	var tips: Dictionary = model.get_meta(&"pose_tips", {}) if model != null else {}
	for key: StringName in tips:
		var entry: Array = tips[key]
		var bone: int = skeleton.find_bone(entry[0])
		var world: Vector3 = (bones[bone] as Transform3D) * (entry[1] as Vector3) if bone >= 0 else Vector3.ZERO
		out.append(camera.unproject_position(world) / scale)
	return out


## Bone segments as joint index pairs (parent → child), then each tip from its bone.
static func _segments(skeleton: Skeleton3D, model: Node3D) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in skeleton.get_bone_count():
		var parent: int = skeleton.get_bone_parent(i)
		if parent > 0:
			out.append(Vector2i(parent, i))
	var tips: Dictionary = model.get_meta(&"pose_tips", {}) if model != null else {}
	var n: int = skeleton.get_bone_count()
	for key: StringName in tips:
		var bone: int = skeleton.find_bone((tips[key] as Array)[0])
		if bone >= 0:
			out.append(Vector2i(bone, n))
		n += 1
	return out
