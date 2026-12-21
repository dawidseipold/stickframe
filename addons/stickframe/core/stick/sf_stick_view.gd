@tool
class_name SFStickView
extends RefCounted
## How the stick model is seen (#228): turned by [member yaw] about the vertical axis (0 = the side
## view, the v44 picture; 180 = the other side; 90 = from the front), then moved so clip point
## [member camera] lands on canvas pixel [member anchor]. Orthographic, no pitch.
## The move is rounded to whole pixels, so a side view is the v44 drawing pixel for pixel.

var yaw: float = 0.0
var camera: Vector3 = Vector3.ZERO
var anchor: Vector2 = Vector2.ZERO
## Round the move to whole pixels (on by default, so a moving camera never shimmers the drawing).
var snap: bool = true

var _cos: float = 1.0
var _sin: float = 0.0
var _offset: Vector2 = Vector2.ZERO


func _init(yaw_degrees: float = 0.0, camera_point: Vector3 = Vector3.ZERO, canvas_anchor: Vector2 = Vector2.ZERO) -> void:
	yaw = yaw_degrees
	camera = camera_point
	anchor = canvas_anchor
	update()


## Call after changing yaw, camera or anchor.
func update() -> void:
	_cos = cos(deg_to_rad(yaw))
	_sin = sin(deg_to_rad(yaw))
	if absf(_cos) < 1e-6:
		_cos = 0.0
	if absf(_sin) < 1e-6:
		_sin = 0.0
	var c: Vector2 = _turned(camera)
	_offset = (anchor - c).round() if snap else anchor - c


## How much of the side view's X is still seen (cos of the yaw): 1 side, -1 other side, 0 front.
## Flat details drawn on the side view (back bow, eyes, feet) are scaled by it.
func side_factor() -> float:
	return _cos


func _turned(p: Vector3) -> Vector2:
	return Vector2(p.x * _cos - p.z * _sin, p.y)


func to_screen(p: Vector3) -> Vector2:
	return _turned(p) + _offset


## Towards the viewer of this view (bigger = nearer).
func depth(p: Vector3) -> float:
	return p.x * _sin + p.z * _cos


## The clip point under canvas pixel [param screen] at view depth [param at_depth].
func from_screen(screen: Vector2, at_depth: float) -> Vector3:
	var s: Vector2 = screen - _offset
	return Vector3(s.x * _cos + at_depth * _sin, s.y, -s.x * _sin + at_depth * _cos)


## A direction (clip space) as seen on the canvas (its length shrinks when it points at the viewer).
func direction_on_screen(dir: Vector3) -> Vector2:
	return _turned(dir)
