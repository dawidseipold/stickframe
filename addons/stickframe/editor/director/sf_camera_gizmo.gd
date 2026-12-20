@tool
class_name SFCameraGizmo
extends MeshInstance3D
## A placed camera drawn on the Direct stage (#35): a small body and its view pyramid, a triangle
## on top marks up. Brighter when selected. Never seen by the camera it stands for.

## Length of the drawn pyramid, metres.
@export var depth: float = 0.6
@export var colour: Color = Color(0.55, 0.75, 1.0)
@export var selected_colour: Color = Color(1.0, 0.85, 0.35)

var _material := StandardMaterial3D.new()


func _init() -> void:
	mesh = ImmediateMesh.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.no_depth_test = true
	_material.render_priority = 2
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Redraws for a state: [param aspect] of the image, [param selected] highlight.
func show_state(state: SFCameraState, aspect: float, selected: bool) -> void:
	transform = state.transform  # gizmos sit at the root of the stage world
	var half_h: float
	var near_h: float
	if state.projection == SFCameraData.ProjectionKind.ORTHOGRAPHIC:
		half_h = state.size * 0.5
		near_h = half_h
	else:
		half_h = depth * tan(deg_to_rad(state.fov) * 0.5)
		near_h = 0.0
	var half_w: float = half_h * aspect
	var c: Color = selected_colour if selected else colour
	var m := mesh as ImmediateMesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_LINES)
	var far_pts: Array[Vector3] = [Vector3(-half_w, -half_h, -depth), Vector3(half_w, -half_h, -depth), Vector3(half_w, half_h, -depth), Vector3(-half_w, half_h, -depth)]
	var near_pts: Array[Vector3] = [Vector3(-near_h * aspect, -near_h, 0), Vector3(near_h * aspect, -near_h, 0), Vector3(near_h * aspect, near_h, 0), Vector3(-near_h * aspect, near_h, 0)]
	for i in 4:
		_line(m, c, near_pts[i], far_pts[i])
		_line(m, c, far_pts[i], far_pts[(i + 1) % 4])
		if near_h > 0.0:
			_line(m, c, near_pts[i], near_pts[(i + 1) % 4])
	# Up marker.
	var top: float = half_h * 1.35
	_line(m, c, Vector3(-half_w * 0.3, half_h, -depth), Vector3(0, top, -depth))
	_line(m, c, Vector3(0, top, -depth), Vector3(half_w * 0.3, half_h, -depth))
	# Body.
	var b: float = 0.08
	var body: Array[Vector3] = [Vector3(-b, -b, b * 2.5), Vector3(b, -b, b * 2.5), Vector3(b, b, b * 2.5), Vector3(-b, b, b * 2.5)]
	for i in 4:
		_line(m, c, body[i], body[(i + 1) % 4])
		_line(m, c, body[i], Vector3(body[i].x, body[i].y, 0))
	m.surface_end()


func _line(m: ImmediateMesh, c: Color, a: Vector3, b: Vector3) -> void:
	m.surface_set_color(c)
	m.surface_add_vertex(a)
	m.surface_set_color(c)
	m.surface_add_vertex(b)
