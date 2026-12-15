extends SceneTree
## Headless checks for the plugin skeleton (#4). Run from the repo root:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits with code 0 when every check passes, 1 otherwise.

const ADDON_DIR: String = "res://addons/stickframe"
const EDITOR_DIR: String = "res://addons/stickframe/editor"
## Folders required by docs/ARCHITECTURE.md ("Big picture").
const REQUIRED_DIRS: PackedStringArray = [
	"editor/ui", "editor/stage", "editor/posing", "editor/timeline", "editor/director",
	"editor/bake", "editor/mcp", "editor/legacy_import",
	"core/model", "core/anim", "core/physics", "core/deform", "core/fx", "core/render", "core/events",
	"runtime",
]
## Folders a game exports; they must not reach into editor code or editor APIs.
const RUNTIME_DIRS: PackedStringArray = ["core", "runtime"]

var _failures: int = 0


func _initialize() -> void:
	_check_plugin_cfg()
	_check_layout()
	_check_runtime_has_no_editor_dependencies()
	_check_main_screen_scene()
	if _failures == 0:
		print("ALL CHECKS PASSED")
	else:
		printerr("%d CHECK(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   ", message)
	else:
		printerr("FAIL ", message)
		_failures += 1


func _check_plugin_cfg() -> void:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load(ADDON_DIR.path_join("plugin.cfg"))
	_expect(err == OK, "plugin.cfg loads")
	if err != OK:
		return
	_expect(cfg.get_value("plugin", "name", "") == "Stickframe", "plugin.cfg name is Stickframe")
	var script_path: String = ADDON_DIR.path_join(cfg.get_value("plugin", "script", ""))
	_expect(ResourceLoader.exists(script_path), "plugin script exists")
	_expect(cfg.get_value("plugin", "version", "") == Stickframe.VERSION,
		"plugin.cfg version matches Stickframe.VERSION")


func _check_layout() -> void:
	for dir in REQUIRED_DIRS:
		_expect(DirAccess.dir_exists_absolute(ADDON_DIR.path_join(dir)), "folder %s exists" % dir)


func _check_runtime_has_no_editor_dependencies() -> void:
	var editor_api := RegEx.create_from_string("\\b(Editor[A-Z]\\w*|EditorInterface)\\b")
	var scanned: int = 0
	for dir in RUNTIME_DIRS:
		for path in _list_files(ADDON_DIR.path_join(dir), ["gd", "tscn", "tres"]):
			scanned += 1
			var text: String = FileAccess.get_file_as_string(path)
			_expect(not text.contains(EDITOR_DIR), "%s does not reference editor/" % path)
			_expect(editor_api.search(text) == null, "%s uses no editor API" % path)
	_expect(scanned > 0, "runtime scan found files")


func _check_main_screen_scene() -> void:
	var scene: PackedScene = load(EDITOR_DIR.path_join("ui/sf_main_screen.tscn")) as PackedScene
	_expect(scene != null, "main screen scene loads")
	if scene == null:
		return
	var node: Node = scene.instantiate()
	_expect(node is Control, "main screen root is a Control")
	node.free()


func _list_files(dir_path: String, extensions: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for file in dir.get_files():
		if file.get_extension() in extensions:
			out.append(dir_path.path_join(file))
	for sub in dir.get_directories():
		out.append_array(_list_files(dir_path.path_join(sub), extensions))
	return out
