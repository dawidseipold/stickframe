extends SceneTree
## Imports red's v44 clips into res://animations/legacy_import/red/ (#226).
##   godot --headless --path . --script res://tools/legacy_import/import_red.gd [-- source1 source2 ...]
## No sources = every clip. Overwrites the files it writes.

const DATA: String = "res://tools/legacy_import/v44_red.json"
const OUT: String = "res://animations/legacy_import/red"
const CHARACTER: String = "res://addons/stickframe/core/model/presets/red.tres"


func _initialize() -> void:
	var only: Array = Array(OS.get_cmdline_user_args())
	var importer := SFLegacyImporter.new(load(CHARACTER) as SFCharacter)
	var written: PackedStringArray = importer.import_all(SFLegacyImporter.read_file(DATA), OUT, only)
	for source: String in importer.report:
		var r: Dictionary = importer.report[source]
		print("%-16s keys %4d  sword off by up to %5.1f°  %s" % [source, r[&"keys"], r[&"weapon_error"], "; ".join(r[&"notes"])])
	print("%d clips written to %s" % [written.size(), OUT])
	importer.free_model()
	quit(0 if not written.is_empty() else 1)
