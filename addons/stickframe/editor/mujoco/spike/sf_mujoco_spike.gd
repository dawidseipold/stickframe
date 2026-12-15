@tool
class_name SFMujocoSpike
extends Node3D
## Editor preview for the MuJoCo spike (issue #56). Steps red at 60 Hz inside the editor viewport,
## drives a Skeleton3D from the MuJoCo bodies and draws the stick figure plus the centre of mass.
## Throwaway: the real editor stage comes with #53.

@export var running: bool = false
@export_range(1, 50) var substeps: int = 10
@export var restart: bool = false:
	set(value):
		_restart()

var _world: SFMujocoWorld
var _frame: int = 0
var _skeleton: Skeleton3D
var _lines: MeshInstance3D
var _mesh: ImmediateMesh


func _ready() -> void:
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	_mesh = ImmediateMesh.new()
	_lines = MeshInstance3D.new()
	_lines.mesh = _mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	_lines.material_override = mat
	add_child(_lines)
	_restart()


func _restart() -> void:
	if not is_inside_tree():
		return
	if not ClassDB.class_exists(&"SFMujocoWorld"):
		push_warning("SFMujocoWorld missing: run tools/mujoco/fetch_mujoco.py and build native/stickframe_mujoco.")
		return
	_world = SFMujocoSpikeScenario.load_world(substeps)
	_frame = 0
	if _world == null:
		return
	_skeleton.clear_bones()
	for body in _world.get_body_count():
		_skeleton.add_bone(_world.get_body_name(body))
	for body in _world.get_body_count():
		_skeleton.set_bone_parent(body, _world.get_body_parent(body))
	_sync()


func _physics_process(_delta: float) -> void:
	if not running or _world == null:
		return
	_world.set_controls(SFMujocoSpikeScenario.controls(_world, _frame))
	_world.step_frame()
	_frame += 1
	_sync()


func _sync() -> void:
	for body in _world.get_body_count():
		_skeleton.set_bone_global_pose(body, _world.get_body_transform(body))
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for body in range(2, _world.get_body_count()):
		var parent := _world.get_body_parent(body)
		_line(_world.get_body_transform(parent).origin, _world.get_body_transform(body).origin, Color.BLACK)
	var sites := _world.get_site_names()
	var pos := _world.get_site_positions()
	_line(pos[sites.find("hilt")], pos[sites.find("tip")], Color.DIM_GRAY)
	var com := _world.get_center_of_mass()
	_line(com, Vector3(com.x, 0.0, com.z), Color.RED)
	_mesh.surface_end()


func _line(a: Vector3, b: Vector3, color: Color) -> void:
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(a)
	_mesh.surface_add_vertex(b)
