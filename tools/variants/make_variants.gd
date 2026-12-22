extends SceneTree
## Writes blue's (#231) and red's (#43) variant clips from the key lists next to this script.
##   godot --headless --path . --script res://tools/variants/make_variants.gd -- [set or clip name part...]
## Without a name it writes every set. Prints what looks wrong (spear under the ground...).

const OUT: String = "res://animations/variants"
const FOLDER: String = "res://tools/variants"
const Kit := preload("res://tools/variants/variant_kit.gd")


func _initialize() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var failed: int = 0
	var made: int = 0
	for file in DirAccess.get_files_at(FOLDER):
		var who: String = file.get_slice("_", 0)
		if who not in ["blue", "red"] or not file.ends_with(".gd"):
			continue
		Kit.use(Kit.RED if who == "red" else Kit.BLUE)
		var out: String = OUT.path_join(who)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
		for spec: Dictionary in load(FOLDER.path_join(file)).clips():
			var wanted: bool = only.is_empty()
			for part in only:
				wanted = wanted or String(spec["id"]).contains(part)
			if not wanted:
				continue
			var kit := Kit.new()
			var clip: SFStickClip = kit.build(spec)
			for w in kit.warnings:
				print("  ! ", w)
			var err: Error = ResourceSaver.save(clip, out.path_join("%s.tres" % spec["id"]))
			failed += int(err != OK)
			made += 1
			print("%s: %d drawings, %d frames" % [spec["id"], clip.keys.size(), clip.get_length_frames()])
	print("wrote %d clips, %d failed" % [made, failed])
	quit(0 if failed == 0 else 1)
