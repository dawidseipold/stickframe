extends "res://tests/sf_test_suite.gd"
## Data resources (#7): every resource round-trips through .tres without loss, and old files
## are upgraded by migrations. Run: godot --headless --path . --script res://tests/test_data.gd

const OUT_DIR: String = "user://test_data"
const TestVersioned: GDScript = preload("res://tests/data/sf_test_versioned.gd")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_check_new_resources_start_at_current_version()
	_check_diff_detects_changes()
	_check_round_trips()
	_check_migration_from_old_version()
	_check_future_version_is_refused()
	_check_animation_v1_upgrade()
	_check_lost_key_poses()
	finish()


func _check_new_resources_start_at_current_version() -> void:
	var anim := SFAnimation.new()
	expect(anim.format_version == anim.get_current_version(), "new SFAnimation starts at its current version")
	var path: String = OUT_DIR.path_join("default_anim.tres")
	SFData.save_resource(anim, path)
	expect(FileAccess.get_file_as_string(path).contains("format_version = %d" % anim.get_current_version()), "format_version is written even at its value")


func _check_round_trips() -> void:
	for res in _sample_resources():
		var name: String = res.get_script().get_global_name()
		var path: String = OUT_DIR.path_join(name.to_snake_case() + ".tres")
		expect(SFData.save_resource(res, path) == OK, "%s saves as .tres" % name)
		var loaded: SFVersionedResource = SFData.load_resource(path)
		expect(loaded != null, "%s loads back" % name)
		if loaded == null:
			continue
		var diff: String = _diff(res, loaded, name)
		expect(diff.is_empty(), "%s round-trips without loss%s" % [name, "" if diff.is_empty() else ": " + diff])


func _check_migration_from_old_version() -> void:
	var res: SFVersionedResource = SFData.load_resource("res://tests/data/fake_v1.tres")
	expect(res != null, "version 1 file loads and upgrades")
	if res == null:
		return
	expect(res.format_version == 3, "upgraded to version 3")
	expect(is_equal_approx(res.get(&"velocity"), 150.0), "speed 1.5 m/s became velocity 150 cm/s")
	expect(res.get(&"label") == "parent", "untouched field kept")
	expect(res.legacy_properties.get(&"mystery") == 42, "unknown field kept, not dropped")
	expect(not res.legacy_properties.has(&"speed"), "consumed legacy field removed")
	var child: SFVersionedResource = res.get(&"children")[0]
	expect(child.format_version == 3 and is_equal_approx(child.get(&"velocity"), 200.0), "nested resource upgraded too")
	var path: String = OUT_DIR.path_join("migrated.tres")
	SFData.save_resource(res, path)
	var text: String = FileAccess.get_file_as_string(path)
	expect(text.contains("format_version = 3") and not text.contains("speed ="), "re-saved file is version 3")
	expect(text.contains("mystery = 42"), "unknown field written back on save")


func _check_diff_detects_changes() -> void:
	var a := SFKey.new()
	a.pose = SFPose.new()
	var b := SFKey.new()
	b.pose = SFPose.new()
	b.pose.bone_rotations = {&"Head": Quaternion(Vector3.UP, 0.1)}
	expect(not _diff(a, b, "key").is_empty(), "round-trip comparison notices a nested change")


func _check_future_version_is_refused() -> void:
	print("(an error about format_version 99 is expected below)")
	expect(SFData.load_resource("res://tests/data/fake_future.tres") == null, "file from a newer plugin is refused")


func _check_animation_v1_upgrade() -> void:
	print("(a warning about v1 event tracks is expected below)")
	var anim: SFAnimation = SFData.load_resource("res://tests/data/anim_v1.tres") as SFAnimation
	expect(anim != null and anim.format_version == anim.get_current_version(), "SFAnimation v1 file upgrades to the current version")
	if anim == null:
		return
	var ids: Array = anim.keys.map(func(k: SFKey) -> int: return k.id)
	expect(ids == [1, 2] and anim.next_key_id == 3, "v1 keys get ids 1, 2 (got %s)" % [ids])
	expect(anim.notes.contains("[v1 event tracks]") and anim.legacy_properties.is_empty(), "v1 placeholder event tracks are kept in the notes, not lost")


func _sample_resources() -> Array[SFVersionedResource]:
	var body := SFBodyParams.new()
	body.height = 1.75
	body.upper_arm = 0.31
	body.limb_thickness = {&"upper_arm": 0.05}
	body.mass = 72.0

	var sword := SFWeapon.new()
	sword.id = &"slab_sword"
	sword.mass = 6.5
	sword.centre_of_mass = Vector3(0, 0.4, 0)
	sword.grip_a = Vector3(0, 0.05, 0)
	sword.tip_points = PackedVector3Array([Vector3(0, 1.3, 0)])

	var red := SFCharacter.new()
	red.id = &"red"
	red.display_name = "Red"
	red.body = body
	red.colour = Color(0.85, 0.1, 0.1)
	red.weapons = [sword]
	red.variables = {&"heat_gain": 1}

	var pose := SFPose.new()
	pose.root = Transform3D(Basis.from_euler(Vector3(0, 0.3, 0)), Vector3(0, 1, 0))
	pose.bone_rotations = {&"Hips": Quaternion(Vector3.UP, 0.2), &"RightUpperArm": Quaternion(Vector3.FORWARD, -1.1)}
	pose.item_attachments = {&"slab_sword": SFPose.Attachment.HAND_A}
	pose.pins = {&"LeftFoot": Vector3(-0.1, 0, 0)}

	var spacing := Curve.new()
	spacing.add_point(Vector2(0, 0))
	spacing.add_point(Vector2(1, 1))
	var key := SFKey.new()
	key.frame = 4
	key.kind = SFKey.Kind.BREAKDOWN
	key.pose = pose
	key.hold = 2
	key.spacing = &"custom"
	key.spacing_curve = spacing

	var marker := SFMarker.new()
	marker.kind = &"cancel"
	marker.frame = 10
	marker.end_frame = 14

	var anim := SFAnimation.new()
	anim.id = &"red_overhead"
	anim.authoring_rate = 24
	anim.add_key(key)
	anim.markers = [marker]
	var hit := SFEvent.new()
	hit.type = &"cancel_window"
	hit.start = SFEventAnchor.on_key(1, 2)
	hit.end = SFEventAnchor.on_frame(9)
	hit.payload = {&"into": "specials"}
	hit.bone = &"WeaponTip"
	var track := SFEventTrack.new()
	track.name = &"hits"
	track.events = [hit]
	anim.event_lanes = [track]
	anim.notes = "test"

	var actor := SFActor.new()
	actor.character = red
	actor.animation = anim
	actor.transform = Transform3D(Basis(), Vector3(2, 0, 0))
	var scene := SFScene.new()
	scene.id = &"red_ult"
	scene.actors = [actor]
	var shot := SFShot.new()
	shot.camera = &"cam_1"
	shot.tick = 30
	shot.transition = SFShot.Transition.BLEND
	scene.shots = [shot]
	var span := SFTimeSpan.new()
	span.tick = 40
	scene.time_spans = [span]

	var param := SFEventParam.new()
	param.name = &"heat"
	param.type = SFEventParam.ParamType.INT
	param.default_value = 3
	var event_type := SFEventType.new()
	event_type.name = &"ignite"
	event_type.colour = Color.ORANGE
	event_type.params = [param]
	event_type.is_range = true
	event_type.handler_name = &"on_ignite"

	var ramp := Gradient.new()
	ramp.set_color(0, Color.YELLOW)
	var effect := SFEffect.new()
	effect.simulation_type = &"fire"
	effect.rng_seed = 1234
	effect.parameters = {&"size": 1.5}
	effect.palette_ramp = ramp

	return [body, sword, red, pose, key, marker, anim, actor, scene, param, event_type, effect, hit, track]


## Empty when [param a] and [param b] hold the same stored data, else the first difference.
func _diff(a: Variant, b: Variant, where: String) -> String:
	if a is Resource and b is Resource:
		if a.get_class() != b.get_class() or a.get_script() != b.get_script():
			return "%s: type differs" % where
		for info in (a as Object).get_property_list():
			if not (int(info["usage"]) & PROPERTY_USAGE_STORAGE) or info["name"] in ["resource_path", "script"]:
				continue
			var d: String = _diff(a.get(info["name"]), b.get(info["name"]), where + "." + info["name"])
			if not d.is_empty():
				return d
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: size %d vs %d" % [where, a.size(), b.size()]
		for i in a.size():
			var d: String = _diff(a[i], b[i], "%s[%d]" % [where, i])
			if not d.is_empty():
				return d
		return ""
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return "%s: size %d vs %d" % [where, a.size(), b.size()]
		for k in a:
			if not b.has(k):
				return "%s: missing key %s" % [where, k]
			var d: String = _diff(a[k], b[k], "%s[%s]" % [where, k])
			if not d.is_empty():
				return d
		return ""
	if typeof(a) != typeof(b) or a != b:
		return "%s: %s vs %s" % [where, a, b]
	return ""


## #111: Dawid's clip whose second key lost its pose (empty bone rotations, an undo wrote the rest
## pose into it). Loading recovers it from the key before and flags it; a v4 rest key stays.
func _check_lost_key_poses() -> void:
	var clip: SFAnimation = SFData.load_resource("res://tests/data/red_fall_v3.tres") as SFAnimation
	expect(clip != null and clip.format_version == clip.get_current_version(), "the #111 clip loads and upgrades to the current version")
	if clip == null:
		return
	var first: SFKey = clip.keys[0]
	var second: SFKey = clip.keys[1]
	expect(not first.pose_lost and second.pose_lost, "only the key without a pose is flagged as lost")
	expect(second.pose.bone_rotations.size() == first.pose.bone_rotations.size() and second.pose.root.is_equal_approx(first.pose.root), "the lost key shows the key before it instead of the rest pose")
	var before: Array[SFPose] = _sampled(clip)
	var still: bool = true
	for pose in before:
		if not _same_pose(pose, before[0]):
			still = false
	expect(still, "the clip plays without a jump")
	# Save, load, play: same frames, flag kept until the key is posed again.
	var path: String = OUT_DIR.path_join("red_fall_v4.tres")
	SFData.save_resource(clip, path)
	var again: SFAnimation = SFData.load_resource(path) as SFAnimation
	expect(again != null and again.keys[1].pose_lost, "the lost flag survives save and load")
	var after: Array[SFPose] = _sampled(again)
	var same: bool = after.size() == before.size()
	for i in mini(after.size(), before.size()):
		if not _same_pose(after[i], before[i]):
			same = false
	expect(same, "save -> load -> play gives the same frames (%d)" % after.size())
	# From v4 on an empty pose is a rest pose keyed on purpose.
	var rest := SFAnimation.new()
	var k1 := SFKey.new()
	k1.pose = first.pose.duplicate(true) as SFPose
	rest.add_key(k1)
	var k2 := SFKey.new()
	k2.frame = 8
	k2.pose = SFPose.new()
	rest.add_key(k2)
	var rest_path: String = OUT_DIR.path_join("rest_key_v4.tres")
	SFData.save_resource(rest, rest_path)
	var rest_loaded: SFAnimation = SFData.load_resource(rest_path) as SFAnimation
	expect(rest_loaded.keys[1].pose.bone_rotations.is_empty() and not rest_loaded.keys[1].pose_lost, "a v4 rest key is kept as the rest pose")


func _sampled(clip: SFAnimation) -> Array[SFPose]:
	var out: Array[SFPose] = []
	for f in SFClipTiming.get_length_frames(clip):
		out.append(SFClipTiming.sample(clip, f))
	return out


func _same_pose(a: SFPose, b: SFPose) -> bool:
	if a.bone_rotations.size() != b.bone_rotations.size() or not a.root.origin.is_equal_approx(b.root.origin):
		return false
	for bone in a.bone_rotations:
		if absf(a.bone_rotations[bone].dot(b.bone_rotations.get(bone, Quaternion.IDENTITY))) < 0.99999:
			return false
	return true
