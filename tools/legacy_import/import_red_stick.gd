extends SceneTree
## Imports red's v44 clips 1:1 as stick clips into res://animations/legacy_2d/red/ (#228).
##   godot --headless --path . --script res://tools/legacy_import/import_red_stick.gd [-- source1 source2 ...]
## No sources = every clip. Overwrites the files it writes.

const DATA: String = "res://tools/legacy_import/v44_red.json"
const OUT: String = "res://animations/legacy_2d/red"


func _initialize() -> void:
	var only: Array = Array(OS.get_cmdline_user_args())
	var importer := SFStickImporter.new(&"red")
	var written: PackedStringArray = importer.import_all(SFLegacyImporter.read_file(DATA), OUT, only)
	print("%d clips written to %s" % [written.size(), OUT])
	quit(0 if not written.is_empty() else 1)
