@tool
class_name SFCamera
extends Camera3D
## A Stickframe camera (docs/CAMERA_DIRECTOR.md §2). For now it carries its own pixel scale
## (docs/RENDERING.md §3, issue #24): a close-up renders with finer pixels than a wide shot, and
## within one shot the scale stays constant. [SFPixelView] reads it when it follows this camera.
## The director's fields (target, follow, rails, shake, filters) come with #35-#38.

## Art pixels per metre at the focus plane. 0 = the pixel look's value
## ([member SFPixelLook.pixels_per_metre], 39.1 for the game camera).
@export_range(0.0, 2000.0, 0.1, "or_greater", "suffix:px/m") var pixels_per_metre: float = 0.0
## Distance of the plane the pixel scale is measured at (perspective cameras; orthographic ones
## have the same scale everywhere), metres.
@export_range(0.05, 1000.0, 0.01, "or_greater", "suffix:m") var focus_distance: float = 3.0


## The pixel scale of this camera, or [param fallback] when it has none of its own.
func get_pixels_per_metre(fallback: float) -> float:
	return pixels_per_metre if pixels_per_metre > 0.0 else fallback


## Height of the view at the focus plane, metres.
func get_view_height() -> float:
	return view_height(self, focus_distance)


## Height in metres that [param camera] sees at [param distance] (orthographic: its size).
static func view_height(camera: Camera3D, distance: float) -> float:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return camera.size
	if camera.projection == Camera3D.PROJECTION_FRUSTUM:
		return camera.size * distance / maxf(camera.near, 1e-4)
	return 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5)
