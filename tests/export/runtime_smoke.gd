extends Node
## Runs inside an exported pack that contains only core/ and runtime/ (#4).
## Prints a result line and quits with 0 on success, 1 on failure.

const EDITOR_FILES: PackedStringArray = [
	"res://addons/stickframe/plugin.gd",
	"res://addons/stickframe/editor/ui/sf_main_screen.tscn",
]


func _ready() -> void:
	var ok: bool = Stickframe.VERSION != ""
	for path in EDITOR_FILES:
		if ResourceLoader.exists(path):
			printerr("editor file leaked into the export: ", path)
			ok = false
	print("RUNTIME SMOKE ", "OK" if ok else "FAILED", " (Stickframe ", Stickframe.VERSION, ")")
	get_tree().quit(0 if ok else 1)
