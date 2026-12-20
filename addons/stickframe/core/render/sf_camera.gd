@tool
class_name SFCamera
extends Camera3D
## A Stickframe camera (docs/CAMERA_DIRECTOR.md §2). It carries its own pixel scale
## (docs/RENDERING.md §3, issue #24): a close-up renders with finer pixels than a wide shot, and
## within one shot the scale stays constant. [SFPixelView] reads it when it follows this camera.
## [method show_data] and [method apply_state] show a scene camera ([SFCameraData]) solved by
## [SFCameraSolver] (#35). The fisheye and letterbox of the state are kept here for the post pass
## and the overlay that draw them ([member fisheye], [member letterbox]).

## Art pixels per metre at the focus plane. 0 = the pixel look's value
## ([member SFPixelLook.pixels_per_metre], 39.1 for the game camera).
@export_range(0.0, 2000.0, 0.1, "or_greater", "suffix:px/m") var pixels_per_metre: float = 0.0
## Distance of the plane the pixel scale is measured at (perspective cameras; orthographic ones
## have the same scale everywhere), metres.
@export_range(0.05, 1000.0, 0.01, "or_greater", "suffix:m") var focus_distance: float = 3.0
## Barrel distortion 0..1 of the shown state (drawn by [constant FISHEYE_SHADER]).
var fisheye: float = 0.0
## Letterbox bars 0..1 of the shown state.
var letterbox: float = 0.0

## Post pass for [member fisheye]: put it on the SubViewportContainer (or TextureRect) showing
## this camera's view and set its `strength`.
const FISHEYE_SHADER: Shader = preload("res://addons/stickframe/core/render/sf_fisheye.gdshader")


## The pixel scale of this camera, or [param fallback] when it has none of its own.
func get_pixels_per_metre(fallback: float) -> float:
	return pixels_per_metre if pixels_per_metre > 0.0 else fallback


## Height of the view at the focus plane, metres.
func get_view_height() -> float:
	return view_height(self, focus_distance)


## Takes the camera-wide values of [param data] (pixel scale, clip planes, projection).
func show_data(data: SFCameraData) -> void:
	pixels_per_metre = data.pixels_per_metre
	focus_distance = data.focus_distance
	near = data.near
	far = data.far
	projection = PROJECTION_ORTHOGONAL if data.projection == SFCameraData.ProjectionKind.ORTHOGRAPHIC else PROJECTION_PERSPECTIVE


## Shows one solved tick.
func apply_state(state: SFCameraState) -> void:
	projection = PROJECTION_ORTHOGONAL if state.projection == SFCameraData.ProjectionKind.ORTHOGRAPHIC else PROJECTION_PERSPECTIVE
	fov = clampf(state.fov, 1.0, 179.0)
	size = maxf(state.size, 0.01)
	fisheye = state.fisheye
	letterbox = state.letterbox
	if is_inside_tree():
		global_transform = state.transform
	else:
		transform = state.transform


## Height in metres that [param camera] sees at [param distance] (orthographic: its size).
static func view_height(camera: Camera3D, distance: float) -> float:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return camera.size
	if camera.projection == Camera3D.PROJECTION_FRUSTUM:
		return camera.size * distance / maxf(camera.near, 1e-4)
	return 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5)


## Where the fisheye pass ([constant FISHEYE_SHADER]) reads the image for screen point [param uv]
## (0..1). Same formula as the shader.
static func fisheye_source(uv: Vector2, strength: float, aspect: float) -> Vector2:
	var p: Vector2 = (uv - Vector2(0.5, 0.5)) * Vector2(aspect, 1.0)
	var k: float = strength * 0.6
	var corner: float = aspect * aspect * 0.25 + 0.25
	p *= (1.0 + k * p.length_squared()) / (1.0 + k * corner)
	return p / Vector2(aspect, 1.0) + Vector2(0.5, 0.5)


## Where a point of the undistorted image ([param source], 0..1) shows after the fisheye pass:
## the inverse of [method fisheye_source], so overlays can follow the bent image.
static func fisheye_screen(source: Vector2, strength: float, aspect: float) -> Vector2:
	if strength <= 0.0:
		return source
	var uv: Vector2 = source
	for _i in 12:
		uv += source - fisheye_source(uv, strength, aspect)
	return uv


## Height of each letterbox bar as a share of the image height for [param amount] (0..1).
static func letterbox_bar(amount: float) -> float:
	return clampf(amount, 0.0, 1.0) * 0.25
