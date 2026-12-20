extends "res://tests/sf_test_suite.gd"
## Sprite bake (#25). Headless: sheet packing, root motion, loop start, output paths, the
## character's bake profile. With a renderer (a GPU, or lavapipe under xvfb) it also bakes a clip
## with holds on 2s and 3s twice and checks that holds are durations (one frame per drawing) and
## that the two bakes are byte-identical:
##   godot --headless --path . --script res://tests/test_bake.gd
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/test_bake.gd

const SIDE := Vector3(0, 0, 1)
const OUT_DIR: String = "user://test_bake"


func _initialize() -> void:
	_check_pack()
	_check_root_motion()
	_check_profile()
	_check_game_data()
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("skip render checks: no renderer (run under xvfb with --rendering-driver vulkan)")
	else:
		await _check_bake()
	finish()


func _check_pack() -> void:
	var sizes: Array[Vector2i] = [Vector2i(30, 40), Vector2i(50, 60), Vector2i(20, 60), Vector2i(40, 10)]
	var images: Array[Image] = []
	for s in sizes:
		images.append(Image.create_empty(s.x, s.y, false, Image.FORMAT_RGBA8))
	var placed: Array[Rect2i] = SFSpriteBaker._pack(images, 80)
	var overlap := false
	var sized := true
	for i in placed.size():
		sized = sized and placed[i].size == sizes[i]
		for j in range(i + 1, placed.size()):
			overlap = overlap or placed[i].intersects(placed[j])
	expect(sized, "every picture keeps its size")
	expect(not overlap, "packed pictures don't overlap")
	expect(placed[1].position == Vector2i(0, 0) and placed[2].position == Vector2i(50, 0), "tallest first, ties in order")
	var wide := true
	for r in placed:
		wide = wide and r.end.x <= 80
	expect(wide, "rows stay within the sheet width")
	expect(SFSpriteBaker._pack(images, 80) == placed, "packing is deterministic")


func _check_root_motion() -> void:
	var ground := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(0.1, 0, 0), Vector3(0.1, 0, 0), Vector3(0.25, 0, 0)])
	var once: PackedVector2Array = SFSpriteBaker._root_motion(ground, 5, -1, 0.0)
	var sum := Vector2.ZERO
	for v in once:
		sum += v
	expect(once.size() == 5 and once[0] == Vector2.ZERO and is_equal_approx(sum.x, 0.25), "root motion adds up to the travel")
	expect(once[2].is_equal_approx(Vector2(0.1, 0)) and once[1] == Vector2.ZERO, "root motion moves on the drawing that moves (stepped)")
	var looped: PackedVector2Array = SFSpriteBaker._root_motion(ground, 5, 0, 0.3)
	expect(is_equal_approx(looped[0].x, 0.05), "a loop's first tick carries the way back plus the cycle's travel")
	expect(SFSpriteBaker._travels(ground, 0.02) and not SFSpriteBaker._travels(PackedVector3Array([Vector3.ZERO, Vector3(0.01, 0, 0)]), 0.02), "travel under one pixel is standing still")
	var loop := SFGameEvent.new()
	loop.type = &"phase"
	loop.tick = 12
	loop.payload = {&"phase": "loop_start"}
	var other := SFGameEvent.new()
	other.type = &"sound"
	expect(SFSpriteBaker._loop_start([other, loop]) == 12 and SFSpriteBaker._loop_start([other]) == -1, "a phase loop_start event marks the loop")


func _check_profile() -> void:
	var profile := SFBakeProfile.new()
	expect(profile.get_output_path(&"red", &"walk", "png") == "res://baked/red/walk.png", "default output is res://baked/<character>/<clip>.png")
	profile.output_dir = "res://game/{character}/moves"
	profile.file_name = "{character}_{clip}"
	expect(profile.get_output_path(&"blue", &"jab", "tres") == "res://game/blue/moves/blue_jab.tres", "output path fills both ids")
	var character := SFCharacter.new()
	character.bake = profile
	var path: String = "user://test_bake_character.tres"
	expect(SFData.save_resource(character, path) == OK, "a character with a bake profile saves")
	var back: SFCharacter = SFData.load_resource(path) as SFCharacter
	expect(back != null and back.bake != null and back.bake.file_name == "{character}_{clip}", "the bake profile loads back with the character")
	# A v1 character with the old untyped placeholder upgrades without warnings about it.
	var v1 := FileAccess.open("user://test_bake_v1.tres", FileAccess.WRITE)
	v1.store_string('[gd_resource type="Resource" script_class="SFCharacter" format=3]\n\n[ext_resource type="Script" path="res://addons/stickframe/core/data/sf_character.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\nformat_version = 1\nid = &"old"\nbake_profile = {}\n')
	v1.close()
	var old: SFCharacter = SFData.load_resource("user://test_bake_v1.tres") as SFCharacter
	expect(old != null and old.format_version == 2 and old.bake == null and old.legacy_properties.is_empty(), "a v1 character upgrades and drops the empty bake_profile")


## The plain JSON copy a game reads without Stickframe (#31).
func _check_game_data() -> void:
	var anim := SFGameAnimation.new()
	anim.id = &"jab"
	anim.frame_ticks = PackedInt32Array([3, 5])
	anim.frame_rects = [Rect2i(0, 0, 10, 20), Rect2i(10, 0, 12, 20)]
	anim.frame_rects_left = [Rect2i(22, 0, 10, 20), Rect2i(32, 0, 12, 20)]
	anim.pivots = PackedVector2Array([Vector2(5, 19), Vector2(6, 19)])
	anim.pivots_left = PackedVector2Array([Vector2(4, 19), Vector2(5, 19)])
	anim.item_points = [{&"RightHand/tip": Vector2(9, 2)}, {}]
	anim.item_points_left = [{}, {}]
	anim.root_motion = PackedVector2Array([Vector2.ZERO, Vector2(0.1, 0), Vector2.ZERO])
	var e := SFGameEvent.new()
	e.type = &"phase"
	e.tick = 3
	e.payload = {&"phase": "active", &"offset": Vector2(1, 2)}
	anim.events = [e]
	var data: Dictionary = SFSpriteBaker.to_game_data(anim, "jab.png")
	var back: Variant = JSON.parse_string(JSON.stringify(data))
	expect(back is Dictionary and back["format"] == "stickframe-game-animation" and back["sheet"] == "jab.png", "the JSON names its format and sheet")
	expect(back["frames"].size() == 2 and int(back["frames"][1]["ticks"]) == 5 and back["frames"][0]["right"]["rect"] == [0.0, 0.0, 10.0, 20.0], "frames carry ticks and rects")
	expect(back["frames"][0]["left"]["pivot"] == [4.0, 19.0] and back["frames"][0]["right"]["points"]["RightHand/tip"] == [9.0, 2.0], "both facings with pivots and weapon points")
	expect(back["events"][0]["type"] == "phase" and int(back["events"][0]["tick"]) == 3 and back["events"][0]["payload"]["offset"] == [1.0, 2.0], "events with plain payloads")
	expect(back["root_motion_x"].size() == 3 and is_equal_approx(back["root_motion_x"][1], 0.1), "root motion per tick")


func _check_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var profile := SFBakeProfile.new()
	profile.effects_on = false  # holds are only exact durations when no smear changes a held drawing
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var a: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(a.animation != null and a.sheet != null, "the clip bakes (%s)" % "; ".join(a.warnings))
	if a.animation == null:
		return
	var anim: SFGameAnimation = a.animation
	# Keys: 0 on 2s, 4 on 3s, 10 held 6 frames -> drawings 0, 2, 4, 7, 10; ticks at 24 fps.
	var expected := PackedInt32Array([5, 5, 8, 7, 15])
	expect(anim.frame_ticks == expected, "one frame per drawing, holds as ticks %s (got %s)" % [expected, anim.frame_ticks])
	expect(anim.get_length_ticks() == SFClipTiming.get_length_ticks(clip), "the bake is as long as the clip")
	expect(anim.frame_rects.size() == expected.size() and anim.frame_rects_left.size() == expected.size(), "both facings have every frame")
	expect(anim.pivots.size() == expected.size() and anim.pivots_left.size() == expected.size(), "every frame has a pivot")
	var inside := true
	for i in anim.frame_rects.size():
		var r: Rect2i = anim.frame_rects[i]
		inside = inside and Rect2i(Vector2i.ZERO, a.sheet.get_size()).encloses(r) and r.size.x > 4 and r.size.y > 40
		var p: Vector2 = anim.pivots[i]
		inside = inside and p.y >= r.size.y - 4 and p.y <= r.size.y + 1 and p.x > 0 and p.x < r.size.x
	expect(inside, "frames lie in the sheet, the pivot sits at the feet")
	expect(anim.item_points[0].has(&"RightHand/tip") and anim.item_points[0].has(&"RightHand/grip"), "the sword's tip and grip are baked per frame")
	var tip_right: Vector2 = anim.item_points[0][&"RightHand/tip"] - anim.pivots[0]
	var tip_left: Vector2 = anim.item_points_left[0][&"RightHand/tip"] - anim.pivots_left[0]
	expect(absf(tip_right.y - tip_left.y) <= 2.0 and absf(tip_right.x + tip_left.x) <= 2.0, "facing left sees the same tip from the other side (mirrored about the pivot)")
	expect(a.sheet.get_region(anim.frame_rects[0]).get_data() != a.sheet.get_region(anim.frame_rects_left[0]).get_data(), "facing left is rendered, not a copy of the right frame")
	expect(anim.root_motion.is_empty(), "a clip that stays in place has no root motion")

	var png: String = OUT_DIR.path_join("hold.png")
	var tres: String = OUT_DIR.path_join("hold.tres")
	var json: String = OUT_DIR.path_join("hold.json")
	expect(SFSpriteBaker.save(a, png, tres, json) == OK, "sheet, animation and JSON are written")
	var png_a: PackedByteArray = FileAccess.get_file_as_bytes(png)
	var tres_a: PackedByteArray = FileAccess.get_file_as_bytes(tres)
	var json_a: PackedByteArray = FileAccess.get_file_as_bytes(json)
	DirAccess.remove_absolute(png)
	DirAccess.remove_absolute(tres)
	DirAccess.remove_absolute(json)
	var b: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(SFSpriteBaker.save(b, png, tres, json) == OK, "the re-bake is written")
	expect(json_a.size() > 0 and json_a == FileAccess.get_file_as_bytes(json), "re-bake: byte-identical JSON")
	expect(png_a.size() > 0 and png_a == FileAccess.get_file_as_bytes(png), "re-bake: byte-identical PNG")
	expect(tres_a.size() > 0 and tres_a == FileAccess.get_file_as_bytes(tres), "re-bake: byte-identical SFGameAnimation")

	var fx := SFBakeProfile.new()
	var c: SFSpriteBaker.Result = await baker.bake(red, clip, fx)
	expect(c.animation != null and c.animation.get_length_ticks() == anim.get_length_ticks(), "with effects the bake keeps the clip's length")
	baker.queue_free()

	# The Bake button of the Pose workspace writes into the character's bake folder.
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	ws.set_character(red.duplicate() as SFCharacter)
	var mine: SFAnimation = clip.duplicate(true) as SFAnimation
	mine.id = &"button_test"
	ws.set_clip(mine)
	var character: SFCharacter = ws.get_stage_character()
	character.bake = SFBakeProfile.new()
	character.bake.output_dir = OUT_DIR
	character.bake.effects_on = false
	var written: String = await ws.bake_clip()
	expect(written == OUT_DIR.path_join("button_test.tres") and FileAccess.file_exists(written) and FileAccess.file_exists(OUT_DIR.path_join("button_test.png")) and FileAccess.file_exists(OUT_DIR.path_join("button_test.json")), "the workspace's Bake writes <clip>.png, .tres and .json (got %s)" % written)
	ws.queue_free()


## Guard on 2s, sword raised on 3s, strike held: drawings on 0, 2, 4, 7, 10.
func _make_clip(red: SFCharacter) -> SFAnimation:
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = red
	stickman.rebuild_now()
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), red.body)
	var clip := SFAnimation.new()
	clip.id = &"hold_test"
	clip.character = red.id
	var add := func(frame: int, hold: int) -> void:
		var key := SFKey.new()
		key.frame = frame
		key.hold = hold
		key.pose = rig.capture()
		clip.add_key(key)
	rig.reset_all()
	rig.put_on_ground()
	add.call(0, 2)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(-0.15, 0.2, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(-0.05, 0.25, 0), SIDE)
	add.call(4, 3)
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.3, 0.0, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.3, -0.02, 0), SIDE)
	add.call(10, 6)
	stickman.queue_free()
	return clip
