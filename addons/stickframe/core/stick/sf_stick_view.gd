@tool
class_name SFStickView
extends RefCounted
## How the stick model is seen (#228): turned by [member yaw] about the vertical axis (0 = the side
## view, the v44 picture; 180 = the other side; 90 = from the front; -90 from the back), then tilted
## by [member pitch] (90 = from the top), then moved so clip point [member camera] lands on canvas
## pixel [member anchor]. Orthographic. The move is rounded to whole pixels, so a side view is the
## v44 drawing pixel for pixel.

var yaw: float = 0.0
## Tilt over the figure, degrees: 0 level, 90 straight from above, -90 from below.
var pitch: float = 0.0
var camera: Vector3 = Vector3.ZERO
var anchor: Vector2 = Vector2.ZERO
## Round the move to whole pixels (on by default, so a moving camera never shimmers the drawing).
var snap: bool = true

var _cos: float = 1.0
var _sin: float = 0.0
var _cp: float = 1.0
var _sp: float = 0.0
var _offset: Vector2 = Vector2.ZERO


func _init(yaw_degrees: float = 0.0, camera_point: Vector3 = Vector3.ZERO, canvas_anchor: Vector2 = Vector2.ZERO, pitch_degrees: float = 0.0) -> void:
	yaw = yaw_degrees
	pitch = pitch_degrees
	camera = camera_point
	anchor = canvas_anchor
	update()


static func _clean(v: float) -> float:
	return 0.0 if absf(v) < 1e-6 else v


## Call after changing yaw, pitch, camera or anchor.
func update() -> void:
	_cos = _clean(cos(deg_to_rad(yaw)))
	_sin = _clean(sin(deg_to_rad(yaw)))
	_cp = _clean(cos(deg_to_rad(pitch)))
	_sp = _clean(sin(deg_to_rad(pitch)))
	var c: Vector2 = _turned(camera)
	_offset = (anchor - c).round() if snap else anchor - c


## How much of the side view's X is still seen (cos of the yaw): 1 side, -1 other side, 0 front.
## Flat details drawn on the side view (back bow, eyes, feet) are scaled by it.
func side_factor() -> float:
	return _cos


func _turned(p: Vector3) -> Vector2:
	var d1: float = p.x * _sin + p.z * _cos
	return Vector2(p.x * _cos - p.z * _sin, p.y * _cp + d1 * _sp)


func to_screen(p: Vector3) -> Vector2:
	return _turned(p) + _offset


## Towards the viewer of this view (bigger = nearer).
func depth(p: Vector3) -> float:
	var d1: float = p.x * _sin + p.z * _cos
	return d1 * _cp - p.y * _sp


## The clip point under canvas pixel [param screen] at view depth [param at_depth].
func from_screen(screen: Vector2, at_depth: float) -> Vector3:
	var s: Vector2 = screen - _offset
	var d1: float = s.y * _sp + at_depth * _cp
	var y: float = s.y * _cp - at_depth * _sp
	return Vector3(s.x * _cos + d1 * _sin, y, -s.x * _sin + d1 * _cos)


## A direction (clip space) as seen on the canvas (its length shrinks when it points at the viewer).
func direction_on_screen(dir: Vector3) -> Vector2:
	return _turned(dir)
