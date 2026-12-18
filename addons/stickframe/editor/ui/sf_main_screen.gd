@tool
class_name SFMainScreen
extends Control
## The Stickframe main screen: the Pose workspace (#12) and the Weapon workspace (#10) as tabs.
## The full layout from docs/EDITOR_UI.md comes with the UI kit (#6).


func _ready() -> void:
	var tabs := TabContainer.new()
	tabs.name = "Workspaces"
	tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tabs)
	var workspace := SFPoseWorkspace.new()
	workspace.name = "Pose"
	tabs.add_child(workspace)
	var weapons := SFWeaponWorkspace.new()
	weapons.name = "Weapon"
	tabs.add_child(weapons)
