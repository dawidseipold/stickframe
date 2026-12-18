@tool
class_name SFFreeView
extends RefCounted
## The free-view work camera of the stage (docs/CAMERA_DIRECTOR.md §1, issue #11).
##
## One state serves both ways of moving: orbiting around [member focus] and flying. The camera
## sits [member distance] behind the focus along the view direction given by [member yaw] and
## [member pitch]. Orbit turns around the focus; fly turns around the camera itself and moves both.
## It never renders into a bake; it only places the stage camera.

## Point the camera looks at and orbits around.
var focus: Vector3 = Vector3(0, 1, 0)
## Turn around the vertical axis (0 = camera on +Z, looking at the fighter's right side).
var yaw: float = 0.6
## Up and down: negative looks down on the focus.
var pitch: float = -0.2
var distance: float = 4.5
## Fly speed in metres per second; the wheel changes it while flying, Shift multiplies it by
## [member fast_factor].
var fly_speed: float = 2.0
var fast_factor: float = 3.0
var min_distance: float = 0.2
var max_distance: float = 60.0
const PITCH_LIMIT: float = 1.55


## Direction from the focus to the camera.
func get_back() -> Vector3:
	return Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw))


func get_position() -> Vector3:
	return focus + get_back() * distance


## Camera transform looking at the focus.
func get_transform() -> Transform3D:
	var back: Vector3 = get_back()
	var right: Vector3 = Vector3.UP.cross(back).normalized()
	if right.length_squared() < 1e-6:
		right = Vector3.RIGHT
	var up: Vector3 = back.cross(right).normalized()
	return Transform3D(Basis(right, up, back), get_position())


func apply(camera: Camera3D) -> void:
	camera.global_transform = get_transform()


## Orbits around the focus by [param angles] (x = yaw, y = pitch), radians.
func orbit(angles: Vector2) -> void:
	yaw -= angles.x
	pitch = clampf(pitch + angles.y, -PITCH_LIMIT, PITCH_LIMIT)


## Slides camera and focus in the view plane by [param pixels] at [param metres_per_pixel].
func pan(pixels: Vector2, metres_per_pixel: float) -> void:
	var b: Basis = get_transform().basis
	focus += (-b.x * pixels.x + b.y * pixels.y) * metres_per_pixel


## Moves closer (factor < 1) or further away.
func zoom(factor: float) -> void:
	distance = clampf(distance * factor, min_distance, max_distance)


## Turns the camera in place (fly look): the focus moves, the camera stays.
func look(angles: Vector2) -> void:
	var eye: Vector3 = get_position()
	orbit(angles)
	focus = eye - get_back() * distance


## Flies by [param input] (x = right, y = up, z = forward; each -1..1) for [param delta] seconds.
func fly(input: Vector3, delta: float, fast: bool = false) -> void:
	if input == Vector3.ZERO:
		return
	var b: Basis = get_transform().basis
	var move: Vector3 = b.x * input.x + Vector3.UP * input.y - b.z * input.z
	focus += move.normalized() * fly_speed * (fast_factor if fast else 1.0) * delta


## Frames [param point] so a sphere of [param radius] fills the view (F).
func focus_on(point: Vector3, radius: float, fov_degrees: float) -> void:
	focus = point
	var half: float = deg_to_rad(maxf(fov_degrees, 1.0)) * 0.5
	distance = clampf(maxf(radius, 0.05) / sin(half), min_distance, max_distance)


## Looks along [param back] (direction from the focus to the camera), keeping focus and distance.
func snap(back: Vector3) -> void:
	var b: Vector3 = back.normalized()
	pitch = clampf(-asin(clampf(b.y, -1.0, 1.0)), -PITCH_LIMIT, PITCH_LIMIT)
	if Vector2(b.x, b.z).length() > 1e-4:
		yaw = atan2(b.x, b.z)
