@tool
class_name SFPixelView
extends Node
## Renders one character in the pixel look (docs/RENDERING.md, issue #23).
##
## Each mesh of [member subject] gets a twin on [member SFPixelLook.render_layer] with the light
## shader; a camera that copies [member follow_camera] renders only that layer at
## [member resolution] × [member SFPixelLook.supersample] (light pass), and a second small
## viewport turns every block into one palette pixel (post pass). [method get_texture] is the
## result at [member resolution]: show it with nearest filtering, never smoothed.
##
## One view per character: the palette and the light belong to that character. Works the same in
## the editor, in a bake and in game (SFLiveFighter), so they all show the same pixels.

const LIGHT_SHADER: Shader = preload("res://addons/stickframe/core/render/sf_pixel_light.gdshader")
const POST_SHADER: Shader = preload("res://addons/stickframe/core/render/sf_pixel_post.gdshader")
## Marks the generated pixel twins (other tools skip them).
const TWIN_META: StringName = &"sf_pixel_twin"
## Part ids written by the light pass (green channel).
const PART_BODY: float = 0.0
const PART_EYE: float = 0.5
const PART_ITEM: float = 1.0

## The character: an [SFStickman] (followed through rebuilds, palette from its character) or any
## Node3D model. Its basis gives the light: +X is where it faces, +Z its right side.
@export var subject: Node3D:
	set(value):
		_unwatch()
		subject = value
		_watch()
		_attach_later()
## The camera whose view is rendered (position, projection, size or FOV are copied every frame).
@export var follow_camera: Camera3D
@export var look: SFPixelLook:
	set(value):
		look = value
		_apply_settings()
## Empty = made from the subject's character ([method SFPalette.for_character]).
@export var palette: SFPalette:
	set(value):
		palette = value
		_apply_settings()
## Mirror-match colours (game rule): the palette's negative.
@export var negative: bool = false:
	set(value):
		negative = value
		_apply_settings()
## Output size in art pixels.
@export var resolution: Vector2i = Vector2i(128, 112):
	set(value):
		resolution = Vector2i(maxi(value.x, 1), maxi(value.y, 1))
		_apply_settings()
## Orthographic cameras move in whole art pixels, so a still character never shimmers.
@export var snap_to_pixels: bool = true
## Size [member resolution] from the followed camera's pixel scale (#24): the view's height at the
## camera's focus plane × [method get_pixels_per_metre], the width from the camera viewport's
## aspect. Off = [member resolution] is set by hand.
@export var fit_to_camera: bool = false
## Largest height [member fit_to_camera] may give, art pixels (a close-up with very fine pixels
## would otherwise ask for a huge render).
@export_range(8, 4096) var max_fit_height: int = 1024

var _light_viewport: SubViewport
var _camera: Camera3D
var _post_viewport: SubViewport
var _post_rect: ColorRect
var _post_material: ShaderMaterial
var _materials: Dictionary[float, ShaderMaterial] = {}
var _twins: Array[MeshInstance3D] = []


func _init() -> void:
	look = SFPixelLook.new()
	for part: float in [PART_BODY, PART_EYE, PART_ITEM]:
		var material := ShaderMaterial.new()
		material.shader = LIGHT_SHADER
		material.set_shader_parameter(&"part", part)
		_materials[part] = material


func _ready() -> void:
	_build()
	_apply_settings()
	_attach_later()


func _process(_delta: float) -> void:
	sync()


## The pixel image, [member resolution] in size, transparent around the character.
func get_texture() -> ViewportTexture:
	return _post_viewport.get_texture() if _post_viewport != null else null


## The light pass (for debugging and tests).
func get_light_texture() -> ViewportTexture:
	return _light_viewport.get_texture() if _light_viewport != null else null


## The palette in use (after [member negative]).
func get_active_palette() -> SFPalette:
	var p: SFPalette = palette
	if p == null:
		var character: SFCharacter = (subject as SFStickman).character if subject is SFStickman else null
		p = SFPalette.for_character(character)
	return p.negative() if negative else p


## The camera of the light pass.
func get_camera() -> Camera3D:
	return _camera


## Metres per art pixel at the camera's focus plane (orthographic: exact).
func get_pixel_size() -> float:
	if _camera == null:
		return 1.0 / get_pixels_per_metre()
	var distance: float = (follow_camera as SFCamera).focus_distance if follow_camera is SFCamera else 3.0
	return SFCamera.view_height(_camera, distance) / float(resolution.y)


## Art pixels per metre of this view: the followed [SFCamera]'s own scale, else the look's (#24).
func get_pixels_per_metre() -> float:
	var fallback: float = look.pixels_per_metre if look != null else SFPixelLook.new().pixels_per_metre
	return (follow_camera as SFCamera).get_pixels_per_metre(fallback) if follow_camera is SFCamera else fallback


## The resolution [member fit_to_camera] gives for the followed camera.
func get_fitted_resolution() -> Vector2i:
	if follow_camera == null:
		return resolution
	var distance: float = (follow_camera as SFCamera).focus_distance if follow_camera is SFCamera else 3.0
	var h: int = clampi(roundi(SFCamera.view_height(follow_camera, distance) * get_pixels_per_metre()), 1, max_fit_height)
	var aspect: float = float(resolution.x) / float(resolution.y)
	if follow_camera.is_inside_tree():
		var area: Vector2 = follow_camera.get_viewport().get_visible_rect().size
		if area.y > 0.0:
			aspect = area.x / area.y
	return Vector2i(maxi(roundi(h * aspect), 1), h)


## Copies the followed camera and the subject's facing into the passes. Runs every frame; call it
## yourself before reading a texture in the same frame.
func sync() -> void:
	if _camera == null:
		return
	if follow_camera != null and fit_to_camera:
		var fitted: Vector2i = get_fitted_resolution()
		if fitted != resolution:
			resolution = fitted
	if follow_camera != null:
		_camera.projection = follow_camera.projection
		_camera.fov = follow_camera.fov
		_camera.size = follow_camera.size
		_camera.near = follow_camera.near
		_camera.far = follow_camera.far
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		var xform: Transform3D = follow_camera.global_transform
		if snap_to_pixels and _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			xform.origin = snap_position(xform, get_pixel_size())
		_camera.global_transform = xform
	var forward := Vector3(1, 0, 0)
	var right := Vector3(0, 0, 1)
	if subject != null and subject.is_inside_tree():
		forward = subject.global_basis.x.normalized()
		right = subject.global_basis.z.normalized()
	for material: ShaderMaterial in _materials.values():
		material.set_shader_parameter(&"character_forward", forward)
		material.set_shader_parameter(&"character_right", right)


## [param xform]'s origin moved onto the art-pixel grid of its own view plane.
static func snap_position(xform: Transform3D, pixel: float) -> Vector3:
	if pixel <= 0.0:
		return xform.origin
	var local: Vector3 = xform.basis.inverse() * xform.origin
	local.x = roundf(local.x / pixel) * pixel
	local.y = roundf(local.y / pixel) * pixel
	return xform.basis * local


## Renders now and returns the pixel image (bakes, screenshots). Waits for the frame to draw.
func render_image() -> Image:
	sync()
	_light_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_post_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_light_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_post_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_light_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_post_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return _post_viewport.get_texture().get_image()


## Re-creates the twins (call after changing the subject's meshes by hand).
func refresh() -> void:
	_detach()
	_attach()
	_apply_settings()


# --- Building -------------------------------------------------------------------------------------

func _build() -> void:
	if _light_viewport != null:
		return
	_light_viewport = SubViewport.new()
	_light_viewport.name = "LightPass"
	_light_viewport.transparent_bg = true
	_light_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_light_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_light_viewport.use_taa = false
	_light_viewport.use_debanding = false
	_light_viewport.scaling_3d_scale = 1.0
	_light_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_light_viewport, false, Node.INTERNAL_MODE_FRONT)
	_camera = Camera3D.new()
	_camera.name = "PixelCamera"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_camera.environment = environment
	_light_viewport.add_child(_camera)
	_camera.current = true

	_post_viewport = SubViewport.new()
	_post_viewport.name = "PostPass"
	_post_viewport.transparent_bg = true
	_post_viewport.disable_3d = true
	_post_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_post_viewport, false, Node.INTERNAL_MODE_FRONT)
	_post_material = ShaderMaterial.new()
	_post_material.shader = POST_SHADER
	_post_rect = ColorRect.new()
	_post_rect.material = _post_material
	_post_viewport.add_child(_post_rect)
	_post_material.set_shader_parameter(&"light_pass", _light_viewport.get_texture())


func _apply_settings() -> void:
	if look == null:
		look = SFPixelLook.new()
		return
	for material: ShaderMaterial in _materials.values():
		material.set_shader_parameter(&"fill", look.fill)
		material.set_shader_parameter(&"key_strength", look.key_strength)
		material.set_shader_parameter(&"key_up", look.key_up)
		material.set_shader_parameter(&"key_side", look.key_side)
		material.set_shader_parameter(&"key_range", look.key_range)
		material.set_shader_parameter(&"form_strength", look.form_strength)
		material.set_shader_parameter(&"form_direction", look.form_direction)
	if _light_viewport == null:
		return
	_light_viewport.size = resolution * look.supersample
	_post_viewport.size = resolution
	_post_rect.size = Vector2(resolution)
	_camera.cull_mask = look.layer_bit()
	for twin in _twins:
		if is_instance_valid(twin):
			twin.layers = look.layer_bit()
	var p: SFPalette = get_active_palette()
	var colours: Array[Color] = []
	for i in SFPalette.STOPS.size():
		colours.append(p.ramp[mini(i, p.ramp.size() - 1)] if not p.ramp.is_empty() else Color.WHITE)
	_post_material.set_shader_parameter(&"ramp_colours", colours)
	_post_material.set_shader_parameter(&"ramp_stops", p.stops)
	_post_material.set_shader_parameter(&"item_colour", p.item_colour)
	_post_material.set_shader_parameter(&"eye_colour", p.eye_colour)
	_post_material.set_shader_parameter(&"factor", look.supersample)
	_post_material.set_shader_parameter(&"levels", look.levels)
	_post_material.set_shader_parameter(&"light_power", look.light_power)
	_post_material.set_shader_parameter(&"light_scale", look.light_scale)
	_post_material.set_shader_parameter(&"outline_enabled", look.outline_enabled)
	_post_material.set_shader_parameter(&"outline_colour", look.outline_colour if look.outline_colour.a > 0.0 else colours[0])


# --- Twins ----------------------------------------------------------------------------------------

func _watch() -> void:
	var stickman := subject as SFStickman
	if stickman == null:
		return
	if not stickman.rebuilt.is_connected(_on_rebuilt):
		stickman.rebuilt.connect(_on_rebuilt)
	if not stickman.about_to_rebuild.is_connected(_detach):
		stickman.about_to_rebuild.connect(_detach)


func _unwatch() -> void:
	_detach()
	var stickman := subject as SFStickman
	if stickman == null:
		return
	if stickman.rebuilt.is_connected(_on_rebuilt):
		stickman.rebuilt.disconnect(_on_rebuilt)
	if stickman.about_to_rebuild.is_connected(_detach):
		stickman.about_to_rebuild.disconnect(_detach)


func _on_rebuilt() -> void:
	_twins.clear()
	_attach()
	_apply_settings()


func _attach_later() -> void:
	if is_inside_tree():
		refresh.call_deferred()


func _attach() -> void:
	if subject == null or _light_viewport == null:
		return
	_light_viewport.world_3d = subject.get_world_3d() if subject.is_inside_tree() else null
	for node: Node in subject.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.has_meta(TWIN_META) or mesh.mesh == null:
			continue
		var twin := MeshInstance3D.new()
		twin.name = "PixelTwin"
		twin.set_meta(TWIN_META, true)
		twin.mesh = mesh.mesh
		twin.skin = mesh.skin
		twin.layers = look.layer_bit()
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		twin.material_override = _materials[_part_of(mesh)]
		# A child follows the original's transform and visibility (eyes are shown per shot).
		mesh.add_child(twin)
		var skeleton: Node = mesh.get_node_or_null(mesh.skeleton)
		if skeleton != null:
			twin.skeleton = twin.get_path_to(skeleton)
		mesh.layers &= ~look.layer_bit()
		_twins.append(twin)


func _detach() -> void:
	for twin in _twins:
		if is_instance_valid(twin):
			twin.get_parent().remove_child(twin)
			twin.queue_free()
	_twins.clear()


func _exit_tree() -> void:
	_detach()


## Which part a mesh is: held items (anything under a Grip or named Weapon), eyes, or the body.
static func _part_of(mesh: MeshInstance3D) -> float:
	var node: Node = mesh
	while node != null:
		var n := String(node.name)
		if n == "Weapon" or n == "Grip":
			return PART_ITEM
		if n.ends_with("Eye"):
			return PART_EYE
		if node is Skeleton3D:
			break
		node = node.get_parent()
	return PART_BODY
