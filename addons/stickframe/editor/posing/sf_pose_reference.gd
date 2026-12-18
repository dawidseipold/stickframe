@tool
class_name SFPoseReference
extends Sprite3D
## A reference photo on the stage (#42): faces the current 2D view, stands on the ground through the
## character's middle, scaled to a height in metres. Behind the character, or in front of it
## (drawn over the model, semi-transparent) to match joints exactly.

## Distance behind the character's plane when the photo is behind it, in metres.
const BEHIND_DEPTH: float = 1.5

@export_range(0.0, 1.0, 0.01) var opacity: float = 0.5:
	set(value):
		opacity = value
		modulate.a = value
## Height of the whole picture in metres.
@export_range(0.1, 10.0, 0.01, "suffix:m") var picture_height: float = 2.0:
	set(value):
		picture_height = value
		_refresh()
## Offset on the view plane (right, up) in metres.
@export var offset_m: Vector2 = Vector2.ZERO:
	set(value):
		offset_m = value
		_refresh()
@export var mirrored: bool = false:
	set(value):
		mirrored = value
		flip_h = value
@export var in_front: bool = false:
	set(value):
		in_front = value
		no_depth_test = value
		render_priority = 10 if value else 0
		_refresh()

var _view_dir: Vector3 = Vector3(0, 0, 1)
var _through: Vector3 = Vector3.ZERO
var _source: String = ""


func _init() -> void:
	shaded = false
	double_sided = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	centered = true
	modulate.a = opacity
	visible = false


## Loads a picture from anywhere on disk (png, jpg, webp...). Returns false when it can't be read.
func load_picture(path: String) -> bool:
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		push_warning("SFPoseReference: cannot read %s." % path)
		return false
	texture = ImageTexture.create_from_image(image)
	_source = path
	visible = true
	_refresh()
	return true


func clear() -> void:
	texture = null
	_source = ""
	visible = false


func has_picture() -> bool:
	return texture != null


func get_source() -> String:
	return _source


## Turns the picture to face [param view_dir] (from the scene towards the camera), centred on the
## vertical line through [param through] (the character's root, on the ground).
func face_view(view_dir: Vector3, through: Vector3) -> void:
	_view_dir = view_dir.normalized()
	_through = through
	_refresh()


func _refresh() -> void:
	if texture == null:
		return
	pixel_size = picture_height / maxf(float(texture.get_height()), 1.0)
	var right: Vector3 = Vector3.UP.cross(_view_dir).normalized()
	if right.length() < 0.5:
		right = Vector3.RIGHT
	var depth: float = 0.0 if in_front else -BEHIND_DEPTH
	var base: Vector3 = Vector3(_through.x, 0.0, _through.z) + _view_dir * depth
	transform = Transform3D(Basis(right, Vector3.UP, _view_dir), base + right * offset_m.x + Vector3.UP * (picture_height * 0.5 + offset_m.y))
