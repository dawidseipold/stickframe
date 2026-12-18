@tool
class_name SFMainScreen
extends Control
## The Stickframe main screen. For now it holds the Pose workspace (#12); the full layout from
## docs/EDITOR_UI.md comes with the UI kit (#6).


func _ready() -> void:
	var workspace := SFPoseWorkspace.new()
	workspace.name = "PoseWorkspace"
	workspace.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(workspace)
