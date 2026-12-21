extends "res://tests/sf_test_suite.gd"
## Legacy import (#226): red's v44 clips become clips of the plugin with one key per v44 frame,
## the v44 rhythm, the sword at v44's angle, facing, travel, markers and contacts.
## Run: godot --headless --path . --script res://tests/test_legacy_import.gd

const DATA: String = "res://tools/legacy_import/v44_red.json"
const RED: String = "res://addons/stickframe/core/model/presets/red.tres"
const IMPORTED: String = "res://animations/legacy_import/red"

var _importer: SFLegacyImporter
var _data: Dictionary


func _initialize() -> void:
	_importer = SFLegacyImporter.new(load(RED) as SFCharacter)
	_data = SFLegacyImporter.read_file(DATA)
	expect(_data.get("clips", []).size() == 98, "the v44 dump holds red's 98 clips")
	_check_timing()
	_check_pose()
	_check_facing_and_travel()
	_check_markers_and_contacts()
	_check_imported_files()
	_importer.free_model()
	finish()


func _clip(source: String) -> Dictionary:
	for c: Dictionary in _data["clips"]:
		if c["source"] == source:
			return c
	return {}


func _check_timing() -> void:
	var clip: Dictionary = _clip("run")
	var anim: SFAnimation = _importer.import_clip(clip)
	var ms: float = 0.0
	for f: Dictionary in clip["frames"]:
		ms += float(f["ms"])
	var length_ms: float = SFClipTiming.get_length_frames(anim) * 1000.0 / anim.authoring_rate
	expect(anim.authoring_rate == 60 and anim.keys.size() == 16, "run: 16 keys at the game rate (%d keys)" % anim.keys.size())
	expect(absf(length_ms - ms) <= 1000.0 / anim.authoring_rate, "run lasts as in v44 (%.0f vs %.0f ms)" % [length_ms, ms])
	var held: bool = true
	for k in anim.keys.size() - 1:
		held = held and anim.keys[k].hold == anim.keys[k + 1].frame - anim.keys[k].frame
	expect(held, "every key holds until the next one, so nothing is inbetweened")
	var frames: PackedInt32Array = SFLegacyImporter._key_frames([{"ms": 50}, {"ms": 1000}, {"ms": 50}], 60)
	expect(frames == PackedInt32Array([0, 3, 63, 66]), "a long v44 frame keeps its time (%s)" % frames)
	var long: SFAnimation = _importer.import_clip({"source": "t", "fps": 20, "frames": [_frame({"ms": 1000}), _frame({"ms": 50})]})
	expect(long.keys.size() == 6 and long.keys[0].hold == 12 and long.keys[4].hold == 12 and long.keys[5].hold == 3, "a hold longer than 12 drawings gets a copy of its key")


func _check_pose() -> void:
	# Sword straight up (a = -90), arm along the body: the blade must point up.
	var anim: SFAnimation = _importer.import_clip({"source": "t", "fps": 20, "frames": [_frame({"a": -90})]})
	expect(_importer.report["t"][&"weapon_error"] < 5.0, "the sword lies at v44's angle (off by %.1f°)" % _importer.report["t"][&"weapon_error"])
	var pose: SFPose = anim.keys[0].pose
	expect(pose.character == &"red" and not pose.bone_rotations.is_empty(), "the key holds a pose of red")
	# Standing frame: the feet stand on the floor, whatever red's leg length is.
	var rig := _rig()
	rig.apply(pose)
	var ankle: float = minf(rig.get_bone_transform(&"LeftFoot").origin.y, rig.get_bone_transform(&"RightFoot").origin.y)
	expect(absf(ankle - rig.sole_height) < 0.01, "red's lowest ankle sits at v44's ankle height (%.3f m)" % ankle)
	_free_rig(rig)


func _check_facing_and_travel() -> void:
	expect(SFLegacyImporter.facing_of(_frame({})) == 1.0, "a plain frame faces right")
	expect(SFLegacyImporter.facing_of(_frame({"mirrorFeet": true})) == -1.0, "a mirrored frame faces left")
	expect(SFLegacyImporter.facing_of(_frame({"arm": true, "leg": true})) == -1.0, "sword arm and right leg behind: turned round")
	expect(SFLegacyImporter.facing_of(_frame({"toes": [170, 180]})) == -1.0, "feet pointing left face left")
	var turn: SFAnimation = _importer.import_clip(_clip("walkTurn"))
	var first: Vector3 = turn.keys[0].pose.root.basis * Vector3.RIGHT
	var last: Vector3 = turn.keys[-1].pose.root.basis * Vector3.RIGHT
	expect(first.x > 0.9 and last.x < -0.9, "walkTurn starts facing right and ends facing left")
	var run: SFAnimation = _importer.import_clip(_clip("run"))
	var travelled: float = run.keys[-1].pose.root.origin.x - run.keys[0].pose.root.origin.x
	expect(absf(travelled - 15.0 * 12.0 / _importer.pixels_per_metre) < 0.1, "run travels by v44's step (%.2f m)" % travelled)


func _check_markers_and_contacts() -> void:
	var anim: SFAnimation = _importer.import_clip(_clip("attack1"))
	var kinds: Array = anim.markers.map(func(m: SFMarker) -> StringName: return m.kind)
	expect(kinds.has(&"in") and kinds.has(&"out") and kinds.has(&"impact") and kinds.has(&"cancel"), "attack1 keeps in, out, impact and its cancel window (%s)" % [kinds])
	var cancel: SFMarker = anim.markers[kinds.find(&"cancel")]
	expect(cancel.end_frame > cancel.frame, "a cancel window is a range")
	expect(anim.contacts.size() == 1 and anim.contacts[0].label == "Floor", "a ground clip gets a floor")
	expect(anim.notes.contains("Phases (v44)"), "v44's phase names go into the notes")
	var wall: SFAnimation = _importer.import_clip(_clip("wallClimb"))
	var labels: Array = wall.contacts.map(func(c: SFContact) -> String: return c.label)
	expect(labels.has("Wall"), "a wall clip gets its wall (%s)" % [labels])


func _check_imported_files() -> void:
	var dir := DirAccess.open(IMPORTED)
	expect(dir != null, "imported clips are in %s" % IMPORTED)
	if dir == null:
		return
	var files: PackedStringArray = dir.get_files()
	var tres: Array = Array(files).filter(func(f: String) -> bool: return f.ends_with(".tres"))
	expect(tres.size() == 98, "all 98 clips are imported (%d)" % tres.size())
	var idle := SFData.load_resource(IMPORTED.path_join("idle.tres")) as SFAnimation
	expect(idle != null and idle.keys.size() == 23 and idle.character == &"red", "an imported clip loads as red's clip")


func _frame(extra: Dictionary) -> Dictionary:
	# Red standing in v44's default frame (128×64, ground at y 60), sword in the right hand.
	var f: Dictionary = {
		"p": [[61, 3.5], [60, 16.2], [60, 31.2], [59, 26.2], [59, 36.2], [61, 26.2], [61, 36.2], [62, 45.6], [62, 60], [58, 45.6], [58, 60]],
		"a": -45, "lock": 6, "W": 128, "H": 64, "ms": 50,
	}
	f.merge(extra, true)
	return f


func _rig() -> SFPoseRig:
	var red := load(RED) as SFCharacter
	var model: Node3D = red.model.instantiate()
	return SFPoseRig.for_model(model, red.body)


func _free_rig(rig: SFPoseRig) -> void:
	rig.skeleton.get_parent().free()
