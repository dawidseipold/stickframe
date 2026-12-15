@tool
class_name SFEffortPreview
extends Node3D
## Effort map (docs/PHYSICS.md §3, issue #53): the stickman in a pose, every segment coloured by
## the effort of the muscles that hold it (green = easy, yellow = hard, red = over the limit),
## with the effort in % at each joint. Placeholder until the stage viewport (#11) draws it.

const BODY_GROUP := {
	"abdomen": &"trunk", "chest": &"trunk", "head": &"neck", "uarm": &"shoulder", "farm": &"elbow",
	"hand": &"wrist", "sword": &"wrist", "thigh": &"hip", "shin": &"knee", "foot": &"ankle",
}

## Joint angles in degrees, MuJoCo joint names (SFMujocoModelBuilder).
@export var pose: Dictionary[String, float] = {"sh_y_r": 90.0, "wr_y_r": -35.0}:
	set(value):
		pose = value
		_refresh()
@export_enum("both", "left", "right", "none") var stance: String = "both":
	set(value):
		stance = value
		_refresh()
@export var tuning: SFPhysicsTuning:
	set(value):
		tuning = value
		_refresh()
## Real human at Earth gravity instead of the stickman (×3.3, 1.8 g).
@export var human_reference: bool = false:
	set(value):
		human_reference = value
		_refresh()

var _mesh := ImmediateMesh.new()
var _labels: Node3D


func _ready() -> void:
	var lines := MeshInstance3D.new()
	lines.mesh = _mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	lines.material_override = mat
	add_child(lines)
	_labels = Node3D.new()
	add_child(_labels)
	_refresh()


static func effort_colour(effort: float) -> Color:
	if effort <= 0.5:
		return Color.GREEN.lerp(Color.YELLOW, effort / 0.5)
	if effort <= 1.0:
		return Color.YELLOW.lerp(Color.ORANGE, (effort - 0.5) / 0.5)
	return Color.RED


func _refresh() -> void:
	if not is_inside_tree() or _labels == null:
		return
	if not ClassDB.class_exists(&"SFMujocoWorld"):
		return
	var t := tuning if tuning != null else SFPhysicsTuning.new()
	if human_reference:
		t = t.duplicate()
		t.gravity_scale = 1.0
		t.strength_multiplier = 1.0
	var ev := SFMuscleEvaluator.new(t)
	var w := ev.world
	var q := ev.pose_to_qpos(pose)
	var zero := PackedFloat64Array()
	zero.resize(w.get_qvel().size())
	w.set_state(q, zero)
	var efforts := ev.static_efforts(q, stance)
	var names := ev.get_joint_names()

	for child in _labels.get_children():
		child.queue_free()
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for body in range(2, w.get_body_count()):
		var body_name := w.get_body_name(body)
		var group: StringName = BODY_GROUP.get(body_name.get_slice("_", 0), &"")
		var side := "r" if body_name == "sword" else _side(body_name)
		var effort := 0.0
		for i in names.size():
			var same_side := side == "" or _side(names[i]) == side
			if SFMujocoModelBuilder.group_of(names[i]) == group and same_side:
				effort = maxf(effort, efforts[i])
		var a := w.get_body_transform(w.get_body_parent(body)).origin
		var b := w.get_body_transform(body).origin
		if body_name == "sword":
			var sites := w.get_site_names()
			var pos := w.get_site_positions()
			a = pos[sites.find("hilt")]
			b = pos[sites.find("tip")]
		_mesh.surface_set_color(effort_colour(effort))
		_mesh.surface_add_vertex(a)
		_mesh.surface_add_vertex(b)
		if group != &"" and body_name != "sword" and body_name != "chest" and body_name != "head":
			var label := Label3D.new()
			label.text = "%d %%" % roundi(effort * 100.0)
			label.position = w.get_body_transform(body).origin + Vector3(0.0, 0.0, 0.05)
			label.pixel_size = 0.0025
			label.font_size = 28
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.modulate = effort_colour(effort)
			label.outline_size = 8
			_labels.add_child(label)
	_mesh.surface_end()


## "l" or "r" for names ending in _l / _r, else "".
static func _side(n: String) -> String:
	if n.ends_with("_l"):
		return "l"
	if n.ends_with("_r"):
		return "r"
	return ""
