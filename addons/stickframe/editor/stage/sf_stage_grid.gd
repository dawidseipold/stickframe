@tool
class_name SFStageGrid
extends MeshInstance3D
## Ground grid of the stage (issue #11): a line every [member step] metres, a stronger one every
## [member major_every] lines, and the two axes through the origin in their own colours (+X is
## where the fighter faces, +Z his right side). Unshaded, so it reads the same from any angle.

@export_range(0.05, 10.0, 0.05, "suffix:m") var step: float = 0.5:
	set(value):
		step = value
		_rebuild()
@export_range(1.0, 200.0, 0.5, "suffix:m") var extent: float = 8.0:
	set(value):
		extent = value
		_rebuild()
@export_range(1, 20) var major_every: int = 2:
	set(value):
		major_every = value
		_rebuild()
@export var minor_colour: Color = Color(1, 1, 1, 0.06):
	set(value):
		minor_colour = value
		_rebuild()
@export var major_colour: Color = Color(1, 1, 1, 0.14):
	set(value):
		major_colour = value
		_rebuild()
@export var x_axis_colour: Color = Color(0.95, 0.3, 0.3, 0.5):
	set(value):
		x_axis_colour = value
		_rebuild()
@export var z_axis_colour: Color = Color(0.35, 0.55, 1.0, 0.5):
	set(value):
		z_axis_colour = value
		_rebuild()
## Lifted a little above the ground so the lines never fight with it.
@export var lift: float = 0.002


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rebuild()


## Number of lines along one axis.
func line_count() -> int:
	return int(floor(extent / step)) * 2 + 1


func _rebuild() -> void:
	var m := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var n: int = int(floor(extent / step))
	for i in range(-n, n + 1):
		var t: float = i * step
		var colour_x: Color = z_axis_colour if i == 0 else (major_colour if i % major_every == 0 else minor_colour)
		var colour_z: Color = x_axis_colour if i == 0 else (major_colour if i % major_every == 0 else minor_colour)
		# Line along Z at x = t (the Z axis when t = 0), then along X at z = t.
		m.surface_set_color(colour_x)
		m.surface_add_vertex(Vector3(t, lift, -extent))
		m.surface_set_color(colour_x)
		m.surface_add_vertex(Vector3(t, lift, extent))
		m.surface_set_color(colour_z)
		m.surface_add_vertex(Vector3(-extent, lift, t))
		m.surface_set_color(colour_z)
		m.surface_add_vertex(Vector3(extent, lift, t))
	m.surface_end()
	mesh = m
