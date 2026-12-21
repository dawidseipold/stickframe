@tool
class_name SFMainScreen
extends VBoxContainer
## The Stickframe main screen (#6, docs/EDITOR_UI.md): one top bar with the Simple / Pose / Weapon / Direct /
## Bake switch and the tools of the workspace shown, and the workspace under it. Simple (#228) opens first. Builds the editor theme from
## [member style].

## Look of every Stickframe screen. Its ui_scale follows the editor's display scale in the editor.
@export var style: SFUiStyle

var _bar_row: HBoxContainer
var _modes: PanelContainer
var _workspaces: Array[Control] = []
var _toolbars: Array[Control] = []


func _ready() -> void:
	if style == null:
		style = SFUiStyle.new()
	if Engine.is_editor_hint() and ClassDB.class_exists(&"EditorInterface"):
		style.ui_scale = EditorInterface.get_editor_scale()
	SFUiKit.use(style)
	theme = SFUiKit.make_theme()
	add_theme_constant_override(&"separation", 0)

	var top := PanelContainer.new()
	top.name = "TopBar"
	top.theme_type_variation = &"SFTopBar"
	top.custom_minimum_size.y = SFUiKit.px(style.top_bar_height)
	add_child(top)
	_bar_row = HBoxContainer.new()
	_bar_row.add_theme_constant_override(&"separation", SFUiKit.px(6))
	top.add_child(_bar_row)
	_modes = SFUiKit.segmented([
		[&"joint", "Simple", "Animate the stick figure the easy way: drag joints, keys, play"],
		[&"person", "Pose", "Pose and animate a character"],
		[&"sword", "Weapon", "Draw and tune weapons"],
		[&"camera", "Direct", "Place, pilot and key cameras in a scene"],
		[&"bake", "Bake", "Bake clips into sprite sheets and game animations, with the character's bake profile"],
	], func(i: int) -> void: show_workspace(i))
	_bar_row.add_child(_modes)
	_bar_row.add_child(SFUiKit.separator())

	var simple := SFSimpleWorkspace.new()
	simple.name = "Simple"
	_add_workspace(simple)
	_toolbars.append(null)

	var pose := SFPoseWorkspace.new()
	pose.name = "Pose"
	_add_workspace(pose)
	var toolbar: HBoxContainer = pose.get_toolbar()
	toolbar.reparent(_bar_row)
	pose.hide_top_bar()
	_toolbars.append(toolbar)

	var weapons := SFWeaponWorkspace.new()
	weapons.name = "Weapon"
	_add_workspace(weapons)
	_toolbars.append(null)

	var direct := SFDirectWorkspace.new()
	direct.name = "Direct"
	_add_workspace(direct)
	var direct_bar: HBoxContainer = direct.get_toolbar()
	direct_bar.reparent(_bar_row)
	direct.hide_top_bar()
	_toolbars.append(direct_bar)

	var bake := SFBakeWorkspace.new()
	bake.name = "Bake"
	_add_workspace(bake)
	_toolbars.append(null)
	SFUiKit.center_row(_bar_row)
	show_workspace(0)


func _add_workspace(ws: Control) -> void:
	ws.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(ws)
	_workspaces.append(ws)


## Shows workspace [param index]: 0 Simple, 1 Pose, 2 Weapon, 3 Direct, 4 Bake.
func show_workspace(index: int) -> void:
	SFUiKit.select_segment(_modes, index)
	for i in _workspaces.size():
		_workspaces[i].visible = i == index
		if _toolbars[i] != null:
			_toolbars[i].visible = i == index


func get_workspace(index: int) -> Control:
	return _workspaces[index]
