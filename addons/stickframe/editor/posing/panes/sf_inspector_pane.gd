@tool
class_name SFInspectorPane
extends VBoxContainer
## One tab of the Pose workspace's inspector (#196 stage C). The workspace ([SFPoseWorkspace])
## keeps the state and the public API; a pane only builds its controls, wires them to the
## workspace's methods and shows the workspace's state again when asked (its sync methods).

var ws: SFPoseWorkspace


func _init(workspace: SFPoseWorkspace, pane_name: String) -> void:
	ws = workspace
	name = pane_name
	add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))


## An icon of the theme's size as a picture (for section heads and warning rows).
static func icon_rect(icon_name: StringName, colour: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = SFIcons.get_icon(icon_name, colour, SFUiKit.px(SFUiKit.style.icon_size))
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return r
