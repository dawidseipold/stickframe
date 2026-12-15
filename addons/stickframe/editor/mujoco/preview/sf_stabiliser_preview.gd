@tool
class_name SFStabiliserPreview
extends Node3D
## Stabiliser preview (issue #54): the fighter in a guard stance, a scripted push or thrust, the
## balance controller at work. Black sticks, grey sword, red line = centre of mass to the floor,
## orange cross = capture point, blue = planted feet, green = step proposals (from → to).
## Placeholder until the stage viewport (#11) and the physics layer (#21) exist.

enum Scene { QUIET, PUSH_BACK, PUSH_FORWARD, PUSH_FREE_SIDE, PUSH_SWORD_SIDE, THRUST }

const GUARD := {"sh_y_r": 20.0, "el_r": 80.0, "wr_y_r": -15.0, "sh_x_r": 8.0, "sh_y_l": 15.0, "el_l": 40.0, "sh_x_l": 10.0}
const THRUST := {"sh_y_r": 88.0, "el_r": 0.0, "wr_y_r": -35.0, "sh_x_r": 0.0, "sh_z_r": 0.0, "sh_y_l": -20.0, "el_l": 30.0, "sh_x_l": 25.0}
## Push direction per scene, Godot frame (red faces +x, his left is -z).
const PUSH_DIR := {
	Scene.PUSH_BACK: Vector3(-1, 0, 0), Scene.PUSH_FORWARD: Vector3(1, 0, 0),
	Scene.PUSH_FREE_SIDE: Vector3(0, 0, -1), Scene.PUSH_SWORD_SIDE: Vector3(0, 0, 1),
}

@export var scene: Scene = Scene.PUSH_FORWARD:
	set(value):
		scene = value
		_restart()
@export_range(0.0, 3000.0, 10.0, "suffix:N") var push_force: float = 800.0
@export_range(0.01, 0.5, 0.01, "suffix:s") var push_duration: float = 0.08
## Ticks the thrust takes from guard to the straight arm.
@export_range(1, 60) var thrust_ticks: int = 7
@export var tuning: SFPhysicsTuning
@export var running: bool = false
@export var restart: bool = false:
	set(value):
		_restart()

var _stabiliser: SFStabiliser
var _tick: int = 0
var _mesh := ImmediateMesh.new()


func _ready() -> void:
	var lines := MeshInstance3D.new()
	lines.mesh = _mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	lines.material_override = mat
	add_child(lines)
	_restart()


func _restart() -> void:
	if not is_inside_tree() or not ClassDB.class_exists(&"SFMujocoBalance"):
		return
	_stabiliser = SFStabiliser.new(tuning if tuning != null else SFPhysicsTuning.new())
	_stabiliser.balance.set_stance(0.12, 0.22, 0.05, GUARD)
	if PUSH_DIR.has(scene):
		_stabiliser.balance.push("chest", PUSH_DIR[scene] * push_force, 0.25, push_duration)
	_tick = 0
	_draw()


func upper_at(tick: int) -> Dictionary:
	if scene != Scene.THRUST:
		return GUARD
	var u := clampf(float(tick - 15) / float(thrust_ticks), 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var pose := {}
	for k in GUARD.keys() + THRUST.keys():
		pose[k] = lerpf(GUARD.get(k, 0.0), THRUST.get(k, 0.0), u)
	return pose


func _physics_process(_delta: float) -> void:
	if not running or _stabiliser == null:
		return
	_stabiliser.balance.set_upper(upper_at(_tick))
	_stabiliser.balance.step_frame()
	_tick += 1
	_draw()


func _draw() -> void:
	var w := _stabiliser.world
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for body in range(2, w.get_body_count()):
		if w.get_body_name(body) == "sword":
			continue
		_line(w.get_body_transform(w.get_body_parent(body)).origin, w.get_body_transform(body).origin, Color.BLACK)
	var sites := w.get_site_names()
	var pos := w.get_site_positions()
	_line(pos[sites.find("hilt")], pos[sites.find("tip")], Color.DIM_GRAY)
	_line(pos[sites.find("neck")], pos[sites.find("head")], Color.BLACK)
	var com := w.get_center_of_mass()
	_line(com, Vector3(com.x, 0.0, com.z), Color.RED)
	var xi := _stabiliser.balance.get_capture_point()
	_line(xi + Vector3(-0.05, 0, -0.05), xi + Vector3(0.05, 0, 0.05), Color.ORANGE)
	_line(xi + Vector3(-0.05, 0, 0.05), xi + Vector3(0.05, 0, -0.05), Color.ORANGE)
	for side in ["l", "r"]:
		if _stabiliser.balance.is_foot_planted(side):
			var a: Vector3 = pos[sites.find("sole_" + side)]
			_line(a + Vector3(-0.07, 0.005, 0), a + Vector3(0.17, 0.005, 0), Color.DODGER_BLUE)
	for s in _stabiliser.balance.get_steps():
		_line((s.from as Vector3) + Vector3(0, 0.01, 0), (s.to as Vector3) + Vector3(0, 0.01, 0), Color.GREEN)
	_mesh.surface_end()


func _line(a: Vector3, b: Vector3, color: Color) -> void:
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(a)
	_mesh.surface_add_vertex(b)
