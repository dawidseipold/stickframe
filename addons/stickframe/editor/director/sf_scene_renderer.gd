@tool
class_name SFSceneRenderer
extends Node
## Renders the edited picture of a Direct scene to PNG frames and an [SFCinematic] (#38,
## docs/ULTS.md "pre-rendered"). It films the workspace's own stage world with a camera of its own at
## [member size], through the same lens pass (fisheye, whip smear, smash flash), the pixel look and
## the film pass (filters, shutter), one frame per [member ticks_per_frame] shown ticks of the time
## track. Overlays (distance, gizmos, thirds) never show. Deterministic: the same scene renders the
## same pixels.

signal progress(done: int, total: int)

## Frame size in pixels.
@export var size: Vector2i = Vector2i(640, 360)
## Shown ticks per frame: 1 = 60 fps, 2 = on 2s.
@export_range(1, 12) var ticks_per_frame: int = 2
## Render the actors in the pixel look (each actor's palette, the camera's pixel scale). Off = clay.
@export var pixel_look: bool = true
## Green screen (docs/ULTS.md, decided 2026-12-20): no ground, grid or background, only the actors and
## effects on a transparent background, and each frame's camera stored so the game can draw its own
## map behind the frames through the same camera. Letterbox bars and a closed shutter stay opaque.
@export var transparent_background: bool = true

var _outer: SubViewport
var _inner: SubViewport
var _camera: SFCamera
var _lens: ShaderMaterial
var _film: ShaderMaterial
var _back: ColorRect
var _pixel_rects: Array[TextureRect] = []
var _cancel: bool = false


## Stops a render that is running after its current frame.
func cancel() -> void:
	_cancel = true


## Renders [param ws]'s scene into [param out_dir] (frame_0000.png, …, and <scene id>.tres). Returns
## the cinematic, or null when the scene has no shots or the render was cancelled. Await it.
func render(ws: SFDirectWorkspace, out_dir: String) -> SFCinematic:
	var scene: SFScene = ws.get_scene()
	if scene.shots.is_empty():
		push_warning("SFSceneRenderer: the scene has no shots (Cut) to render.")
		return null
	_cancel = false
	DirAccess.make_dir_recursive_absolute(out_dir)
	_build(ws)
	var shown: PackedFloat32Array = SFShotSolver.shown_times(scene, scene.get_length())
	var cinematic := SFCinematic.new()
	cinematic.scene_id = scene.id
	cinematic.size = size
	cinematic.ticks_per_frame = ticks_per_frame
	cinematic.pixel_look = pixel_look
	cinematic.transparent = transparent_background
	if transparent_background:
		ws.set_backdrop_visible(false)
	var keep_tick: int = ws.get_tick()
	var total: int = ceili(shown.size() / float(ticks_per_frame))
	var views: Array[SFPixelView] = ws.get_pixel_views()
	var keep_follow: Array[Camera3D] = []
	for v in views:
		keep_follow.append(v.follow_camera)
		if pixel_look:
			v.follow_camera = _camera
	var n: int = 0
	for i in range(0, shown.size(), ticks_per_frame):
		if _cancel:
			break
		var time: float = shown[i]
		var tick: int = clampi(floori(time + 1e-4), 0, maxi(scene.get_length() - 1, 0))
		for p in ws.get_posers():
			p.show_tick(tick)
		var picture: Dictionary = ws.get_picture(time)
		var cam: SFCameraData = scene.find_camera(picture[&"camera"])
		if cam != null and picture[&"state"] != null:
			_camera.show_data(cam)
			_camera.apply_state(picture[&"state"])
		_lens.set_shader_parameter(&"strength", _camera.fisheye)
		_lens.set_shader_parameter(&"aspect", size.x / float(size.y))
		_lens.set_shader_parameter(&"smear", picture[&"smear"])
		_lens.set_shader_parameter(&"flash", picture[&"flash"])
		var film: Dictionary = SFFilm.uniforms(cam, scene, time)
		SFFilm.apply(_film, film)
		_film.set_shader_parameter(&"from_texture", true)
		_film.set_shader_parameter(&"aspect", size.x / float(size.y))
		for v in views:
			if pixel_look:
				v.sync()
		# Pixel views render through two nested viewports: let every pass draw before reading back.
		for _f in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		cinematic.camera_transforms.append(_camera.transform)
		var ortho: bool = _camera.projection == Camera3D.PROJECTION_ORTHOGONAL
		cinematic.camera_fovs.append(0.0 if ortho else _camera.fov)
		cinematic.camera_sizes.append(_camera.size if ortho else 0.0)
		var image: Image = _outer.get_texture().get_image()
		_letterbox(image, _camera.letterbox)
		var file: String = "frame_%04d.png" % n
		image.save_png(out_dir.path_join(file))
		cinematic.frame_paths.append(file)
		n += 1
		progress.emit(n, total)
	for k in views.size():
		views[k].follow_camera = keep_follow[k]
	var last_tick: int = maxi(scene.get_length() - 1, 0)
	for p in ws.get_posers():
		var at: Vector3 = p.point(&"root", last_tick)
		cinematic.end_positions.append(at)
		cinematic.end_facings.append(1 if p.actor.transform.basis.x.x >= 0.0 else -1)
	_teardown()
	if transparent_background:
		ws.set_backdrop_visible(true)
	ws.set_tick(keep_tick)
	if _cancel:
		return null
	var path: String = out_dir.path_join("%s.tres" % (String(scene.id) if not String(scene.id).is_empty() else "cinematic"))
	SFData.save_resource(cinematic, path)
	cinematic.take_over_path(path)
	return cinematic


## Letterbox bars are drawn into the frame (the stage draws them as an overlay).
static func _letterbox(image: Image, amount: float) -> void:
	var bar: int = roundi(SFCamera.letterbox_bar(amount) * image.get_height())
	if bar <= 0:
		return
	image.fill_rect(Rect2i(0, 0, image.get_width(), bar), Color.BLACK)
	image.fill_rect(Rect2i(0, image.get_height() - bar, image.get_width(), bar), Color.BLACK)


func _build(ws: SFDirectWorkspace) -> void:
	_teardown()
	_outer = SubViewport.new()
	_outer.name = "RenderOut"
	_outer.size = size
	_outer.transparent_bg = transparent_background
	_outer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_outer)
	# The picture is drawn into its own viewport and the film pass reads that texture, so a transparent
	# render keeps its alpha (a screen read would come back opaque).
	var content := SubViewport.new()
	content.name = "RenderContent"
	content.size = size
	content.transparent_bg = transparent_background
	content.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_outer.add_child(content)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.size = Vector2(size)
	_lens = ShaderMaterial.new()
	_lens.shader = SFCamera.FISHEYE_SHADER
	container.material = _lens
	content.add_child(container)
	_inner = SubViewport.new()
	_inner.world_3d = ws.get_stage_world()
	_inner.size = size
	_inner.msaa_3d = Viewport.MSAA_4X
	_inner.transparent_bg = transparent_background
	container.add_child(_inner)
	_camera = SFCamera.new()
	_camera.name = "RenderCamera"
	_camera.cull_mask &= ~(ws.pixel_look.layer_bit() | SFDirectWorkspace.GIZMO_LAYER_BIT)
	_inner.add_child(_camera)
	_camera.make_current()
	if pixel_look and transparent_background:
		# The pixel views carry the actors; the 3D picture under them is only backdrop.
		container.visible = false
	if pixel_look:
		_back = ColorRect.new()
		_back.color = ws.background_colour
		_back.size = Vector2(size)
		_back.material = _lens
		_back.visible = not transparent_background
		content.add_child(_back)
		for v in ws.get_pixel_views():
			var rect := TextureRect.new()
			rect.texture = v.get_texture()
			rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_SCALE
			rect.size = Vector2(size)
			rect.material = _lens
			content.add_child(rect)
			_pixel_rects.append(rect)
			v.process_mode = Node.PROCESS_MODE_INHERIT
	_film = ShaderMaterial.new()
	_film.shader = SFFilm.SHADER
	var film_rect := TextureRect.new()
	film_rect.texture = content.get_texture()
	film_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	film_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	film_rect.stretch_mode = TextureRect.STRETCH_SCALE
	film_rect.material = _film
	film_rect.size = Vector2(size)
	film_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outer.add_child(film_rect)


func _teardown() -> void:
	if _outer != null and is_instance_valid(_outer):
		remove_child(_outer)
		_outer.queue_free()
	_outer = null
	_inner = null
	_camera = null
	_pixel_rects.clear()
