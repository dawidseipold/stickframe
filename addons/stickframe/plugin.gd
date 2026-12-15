@tool
extends EditorPlugin
## Editor entry point. Registers the Stickframe main screen (a tab next to 2D / 3D / Script).
## Editor-only: an exported game never loads this file (see docs/ARCHITECTURE.md).

const MAIN_SCREEN_SCENE: PackedScene = preload("res://addons/stickframe/editor/ui/sf_main_screen.tscn")
const PLUGIN_NAME: String = "Stickframe"
## Built-in editor icon used for the main screen tab until the UI kit (#6) ships its own.
const TAB_ICON_NAME: StringName = &"Skeleton3D"

var _main_screen: Control


func _enter_tree() -> void:
	_main_screen = MAIN_SCREEN_SCENE.instantiate() as Control
	EditorInterface.get_editor_main_screen().add_child(_main_screen)
	_make_visible(false)


func _exit_tree() -> void:
	if is_instance_valid(_main_screen):
		_main_screen.queue_free()
	_main_screen = null


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if is_instance_valid(_main_screen):
		_main_screen.visible = visible


func _get_plugin_name() -> String:
	return PLUGIN_NAME


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(TAB_ICON_NAME, &"EditorIcons")
