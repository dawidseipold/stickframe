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
	_check_smooth_data()
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("skip render checks: no renderer (run under xvfb with --rendering-driver vulkan)")
	else:
		await _check_bake()
		await _check_smooth_bake()
		await _check_explosion_bake()
		await _check_spark_bake()
		await _check_ice_bake()
		await _check_water_bake()
		await _check_wind_bake()
		await _check_exaggeration_bake()
		await _check_physics_bake()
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


## Smooth inbetween frames (#138): frame lookup between ticks, the player's smooth mode, JSON.
func _check_smooth_data() -> void:
	var frames := SFSmoothFrames.new()
	frames.steps_per_tick = 2
	for i in 8:
		frames.frame_rects.append(Rect2i(i * 10, 0, 10, 20))
		frames.pivots.append(Vector2(5, 19))
		frames.item_points.append({})
	expect(frames.get_rate() == 120, "2 steps per tick are 120 frames a second")
	expect(frames.get_frame_at(1) == 2 and frames.get_frame_at(1, 0.49) == 2 and frames.get_frame_at(1, 0.5) == 3 and frames.get_frame_at(1, 1.0) == 3, "a tick shows its first step, the second half of the tick the next")
	expect(frames.get_frame_at(99) == 7 and frames.get_frame_at(-1) == 0, "lookups clamp to the frames there are")

	var anim := SFGameAnimation.new()
	anim.id = &"smooth_test"
	anim.frame_ticks = PackedInt32Array([2, 2])
	anim.frame_rects = [Rect2i(0, 40, 10, 20), Rect2i(10, 40, 10, 20)]
	anim.pivots = PackedVector2Array([Vector2(5, 19), Vector2(5, 19)])
	anim.item_points = [{}, {}]
	anim.smooth = frames
	var player := SFSpritePlayer.new()
	var sprite := Sprite2D.new()
	player.sprite = sprite
	root.add_child(player)
	player.play(anim)
	player.set_fraction(0.6)
	expect(sprite.region_rect == Rect2(anim.frame_rects[0]), "stepped frames are the default, the fraction changes nothing")
	player.smooth = true
	expect(sprite.region_rect == Rect2(frames.frame_rects[1]), "smooth mode shows the step between ticks 0 and 1")
	player.advance()
	expect(sprite.region_rect == Rect2(frames.frame_rects[2]) and player.current_frame == 0, "the next tick shows its first step; the stepped frame count is unchanged")
	player.set_fraction(0.7)
	expect(player.get_smooth_frame() == 3 and sprite.region_rect == Rect2(frames.frame_rects[3]), "the render fraction picks the inbetween")
	player.smooth = false
	expect(sprite.region_rect == Rect2(anim.frame_rects[0]), "turning smooth off goes back to the held drawing")
	anim.smooth = null
	player.smooth = true
	player.advance()
	expect(sprite.region_rect == Rect2(anim.frame_rects[1]), "without smooth frames the player shows the stepped ones")
	player.queue_free()
	sprite.free()

	anim.smooth = frames
	var data: Variant = JSON.parse_string(JSON.stringify(SFSpriteBaker.to_game_data(anim, "smooth_test.png")))
	expect(data["smooth"]["sheet"] == "smooth_test_smooth.png" and int(data["smooth"]["steps_per_tick"]) == 2 and data["smooth"]["frames"].size() == 8, "the JSON carries the smooth frames and their own sheet")
	expect(data["smooth"]["frames"][3]["right"]["rect"] == [30.0, 0.0, 10.0, 20.0] and not data["smooth"]["frames"][0].has("left"), "smooth frames have rects per facing")
	anim.smooth = null
	expect(not SFSpriteBaker.to_game_data(anim, "x.png").has("smooth"), "no smooth section when none were baked")
	expect(SFSpriteBaker.smooth_sheet_path("res://baked/red/walk.png") == "res://baked/red/walk_smooth.png", "the smooth sheet sits next to the stepped one")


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


func _check_smooth_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var gaps: PackedInt32Array = SFSpriteBaker._drawing_gaps(clip, SFClipTiming.get_length_ticks(clip))
	expect(gaps[0] == 5 and gaps[7] == 5 and gaps[12] == 5 and gaps[20] == 8 and gaps[30] == 7, "a smooth frame's smear reaches back as far as the stepped drawing's (got %s)" % gaps)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	profile.smooth_steps_per_tick = 2
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var a: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	var anim: SFGameAnimation = a.animation
	expect(anim != null and anim.has_smooth_frames() and a.smooth_sheet != null, "the clip bakes with smooth frames (%s)" % "; ".join(a.warnings))
	if anim == null or not anim.has_smooth_frames():
		baker.queue_free()
		return
	var length: int = anim.get_length_ticks()
	var sm: SFSmoothFrames = anim.smooth
	expect(anim.frame_ticks == PackedInt32Array([5, 5, 8, 7, 15]), "the stepped frames stay as they were")
	expect(sm.steps_per_tick == 2 and sm.frame_rects.size() == length * 2 and sm.frame_rects_left.size() == length * 2 and sm.pivots.size() == length * 2, "two smooth frames per tick, both facings (%d)" % sm.frame_rects.size())
	var first_stepped: PackedByteArray = a.sheet.get_region(anim.frame_rects[0]).get_data()
	expect(a.smooth_sheet.get_region(sm.frame_rects[0]).get_data() == first_stepped, "the first smooth frame is the first drawing: no pop when switching")
	var distinct: Dictionary = {}
	for i in 10:
		distinct[a.smooth_sheet.get_region(sm.frame_rects[i]).get_data()] = true
	expect(distinct.size() >= 8, "between two drawings the smooth frames keep moving (%d different in 10)" % distinct.size())
	var feet := true
	for i in sm.frame_rects.size():
		var r: Rect2i = sm.frame_rects[i]
		var p: Vector2 = sm.pivots[i]
		feet = feet and p.y >= r.size.y - 4 and p.y <= r.size.y + 1
	expect(feet, "smooth frames keep the pivot at the feet")
	expect(sm.item_points[3].has(&"RightHand/tip"), "smooth frames carry weapon points")

	var png: String = OUT_DIR.path_join("smooth.png")
	var tres: String = OUT_DIR.path_join("smooth.tres")
	var json: String = OUT_DIR.path_join("smooth.json")
	var smooth_png: String = OUT_DIR.path_join("smooth_smooth.png")
	expect(SFSpriteBaker.save(a, png, tres, json) == OK and FileAccess.file_exists(smooth_png), "the smooth sheet is written next to the stepped one")
	var bytes: Array[PackedByteArray] = []
	for path in [png, smooth_png, tres, json]:
		bytes.append(FileAccess.get_file_as_bytes(path))
		DirAccess.remove_absolute(path)
	var b: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	SFSpriteBaker.save(b, png, tres, json)
	var same := true
	var paths: Array[String] = [png, smooth_png, tres, json]
	for i in paths.size():
		same = same and bytes[i].size() > 0 and bytes[i] == FileAccess.get_file_as_bytes(paths[i])
	expect(same, "re-bake with smooth frames: byte-identical files")
	var back: SFGameAnimation = ResourceLoader.load(tres, "", ResourceLoader.CACHE_MODE_IGNORE) as SFGameAnimation
	expect(back != null and back.has_smooth_frames() and back.smooth.sheet != null and back.smooth.sheet.resource_path == smooth_png, "the saved animation loads back with its smooth sheet")

	# Smears stay on the smooth frames (Dawid 2026-12-20).
	var fx := profile.duplicate() as SFBakeProfile
	fx.effects_on = true
	var c: SFSpriteBaker.Result = await baker.bake(red, clip, fx)
	var smeared: int = 0
	for i in sm.frame_rects.size():
		var plain: Image = a.smooth_sheet.get_region(sm.frame_rects[i])
		var with_fx: Image = c.smooth_sheet.get_region(c.animation.smooth.frame_rects[i])
		if plain.get_size() != with_fx.get_size() or plain.get_data() != with_fx.get_data():
			smeared += 1
	expect(smeared > 0, "smooth frames of the fast swing have smears (%d frames)" % smeared)
	baker.queue_free()


## An `fx` event with a simulated explosion (#34, #174) is baked behind the character.
func _check_explosion_bake() -> void:
	if not SFExplosionSim.is_supported():
		print("skip explosion bake: no GPU")
		return
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var boom := SFExplosionSettings.new()
	boom.cell_size = 0.2  # coarse, small and short: a quick test
	boom.area = Vector3(4.8, 6.4, 4.8)
	boom.length_ticks = 30
	boom.pressure_passes = 10
	boom.a_count = 600
	boom.b_count = 300
	boom.particle_radius = 0.3
	var lane := SFEventTrack.new()
	var e := SFEvent.new()
	e.type = &"fx"
	e.start = SFEventAnchor.on_frame(4)
	e.payload = {&"effect": boom, &"anchor_bone": "", &"seed": 0}
	lane.events.append(e)
	clip.event_lanes.append(lane)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var a: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	var anim: SFGameAnimation = a.animation
	expect(anim != null, "a clip with an explosion bakes (%s)" % "; ".join(a.warnings))
	if anim == null:
		baker.queue_free()
		return
	var event_tick: int = SFClipTiming.frame_to_tick(4, clip.authoring_rate)
	expect(anim.get_length_ticks() == maxi(SFClipTiming.get_length_ticks(clip), event_tick + 30), "the bake runs until the explosion is over (%d ticks)" % anim.get_length_ticks())
	var fire_frames: int = 0
	var bigger: bool = false
	var on_top: bool = true
	for i in anim.get_frame_count():
		var r: Rect2i = anim.frame_rects[i]
		var img: Image = a.sheet.get_region(r)
		var hot := false
		for y in range(0, img.get_height(), 2):
			for x in range(0, img.get_width(), 2):
				var px: Color = img.get_pixel(x, y)
				for c in boom.get_fire_colours():
					hot = hot or px.is_equal_approx(c)
		if hot:
			fire_frames += 1
			bigger = bigger or r.size.x > 60
			# The pixel just above the feet is the character's, not the fire's.
			var feet: Vector2 = anim.pivots[i]
			var px: Color = img.get_pixel(clampi(int(feet.x), 0, img.get_width() - 1), clampi(int(feet.y) - 6, 0, img.get_height() - 1))
			for c in boom.get_fire_colours():
				on_top = on_top and not px.is_equal_approx(c)
	expect(fire_frames >= 5, "the explosion's fire is in the frames after its event (%d frames)" % fire_frames)
	expect(bigger, "frames with the explosion grow to hold it")
	expect(on_top, "the character is drawn over the explosion")
	expect(anim.get_frame_count() > 5 and anim.frame_rects_left.size() == anim.get_frame_count(), "both facings get the explosion frames")
	var b: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(b.sheet.get_data() == a.sheet.get_data() and b.animation.frame_ticks == anim.frame_ticks, "re-bake with an explosion: the same sheet")
	baker.queue_free()


## An `fx` event with sparks (#180) at the sword tip is baked in front of the character.
func _check_spark_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var sparks := SFSparkSettings.new()
	var lane := SFEventTrack.new()
	var e := SFEvent.new()
	e.type = &"fx"
	e.start = SFEventAnchor.on_frame(4)
	e.payload = {&"effect": sparks, &"anchor_bone": "", &"anchor_point": "RightHand/tip", &"seed": 0}
	lane.events.append(e)
	clip.event_lanes.append(lane)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var a: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	var anim: SFGameAnimation = a.animation
	expect(anim != null, "a clip with sparks bakes (%s)" % "; ".join(a.warnings))
	if anim == null:
		baker.queue_free()
		return
	var event_tick: int = SFClipTiming.frame_to_tick(4, clip.authoring_rate)
	expect(anim.get_length_ticks() == maxi(SFClipTiming.get_length_ticks(clip), event_tick + sparks.length_ticks), "the bake runs until the last spark is gone (%d ticks)" % anim.get_length_ticks())
	var spark_frames: int = 0
	var near_tip: bool = false
	for i in anim.get_frame_count():
		var img: Image = a.sheet.get_region(anim.frame_rects[i])
		var found := false
		for y in img.get_height():
			for x in img.get_width():
				var px: Color = img.get_pixel(x, y)
				for col in sparks.get_colours():
					found = found or px.is_equal_approx(col)
		if found:
			spark_frames += 1
			if anim.get_frame_start_tick(i) <= event_tick + 1 and anim.item_points[i].has(&"RightHand/tip"):
				var tip: Vector2 = anim.item_points[i][&"RightHand/tip"]
				# The glow (#200) is small: its white-hot core is within a pixel of the tip.
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q: Vector2i = (Vector2i(tip.floor()) + Vector2i(dx, dy)).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)
						near_tip = near_tip or img.get_pixelv(q).is_equal_approx(sparks.get_colours()[0])
	expect(spark_frames >= 5, "the sparks are in the frames after their event (%d frames)" % spark_frames)
	expect(near_tip, "the flash is at the sword tip, drawn over the character")
	baker.queue_free()


## An `fx` event with ice (#182, #208) is baked behind the character, in front of it.
func _check_ice_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var ice := SFIceSettings.new()
	ice.hold_ticks = 6
	ice.steps = 2
	ice.density = 0.4
	var lane := SFEventTrack.new()
	var e := SFEvent.new()
	e.type = &"fx"
	e.start = SFEventAnchor.on_frame(2)
	e.payload = {&"effect": ice, &"anchor_bone": "", &"seed": 0}
	lane.events.append(e)
	clip.event_lanes.append(lane)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var a: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	var anim: SFGameAnimation = a.animation
	expect(anim != null, "a clip with ice bakes (%s)" % "; ".join(a.warnings))
	if anim == null:
		baker.queue_free()
		return
	var event_tick: int = SFClipTiming.frame_to_tick(2, clip.authoring_rate)
	expect(anim.get_length_ticks() == maxi(SFClipTiming.get_length_ticks(clip), event_tick + ice.length_ticks), "the bake runs until the ice is gone (%d ticks)" % anim.get_length_ticks())
	var ice_frames: int = 0
	var ahead: bool = false
	for i in anim.get_frame_count():
		var img: Image = a.sheet.get_region(anim.frame_rects[i])
		var feet: Vector2 = anim.pivots[i]
		var found := false
		for y in img.get_height():
			for x in img.get_width():
				var px: Color = img.get_pixel(x, y)
				for col in ice.get_colours():
					if px.is_equal_approx(col):
						found = true
						ahead = ahead or x > int(feet.x) + 20
		if found:
			ice_frames += 1
	expect(ice_frames >= 4, "the ice is in the frames after its event (%d frames)" % ice_frames)
	expect(ahead, "the spike wave is in front of the character")
	baker.queue_free()


## An `fx` event with water (#184) at the chest: a stream in front of the character.
func _check_water_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var water := SFWaterSettings.new()
	water.life = 24
	water.in_front = true
	var lane := SFEventTrack.new()
	var e := SFEvent.new()
	e.type = &"fx"
	e.start = SFEventAnchor.on_frame(2)
	e.payload = {&"effect": water, &"anchor_bone": "", &"seed": 0}
	lane.events.append(e)
	clip.event_lanes.append(lane)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var a: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	var anim: SFGameAnimation = a.animation
	expect(anim != null, "a clip with water bakes (%s)" % "; ".join(a.warnings))
	if anim == null:
		baker.queue_free()
		return
	var event_tick: int = SFClipTiming.frame_to_tick(2, clip.authoring_rate)
	expect(anim.get_length_ticks() == maxi(SFClipTiming.get_length_ticks(clip), event_tick + water.length_ticks), "the bake runs until the water is gone (%d ticks)" % anim.get_length_ticks())
	var water_frames: int = 0
	var ahead: bool = false
	var colours: PackedColorArray = water.get_colours()
	for i in anim.get_frame_count():
		var img: Image = a.sheet.get_region(anim.frame_rects[i])
		var feet: Vector2 = anim.pivots[i]
		var found := false
		for y in img.get_height():
			for x in img.get_width():
				var px: Color = img.get_pixel(x, y)
				if px.a > 0.0 and (px.is_equal_approx(colours[2]) or px.is_equal_approx(colours[3])):
					found = true
					ahead = ahead or x > int(feet.x) + 20
		if found:
			water_frames += 1
	expect(water_frames >= 4, "the water is in the frames after its event (%d frames)" % water_frames)
	expect(ahead, "the stream is in front of the character")
	baker.queue_free()


## An `fx` event with a tornado (#186): on the ground in front of the character.
func _check_wind_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var wind := SFWindSettings.new()
	wind.shape = SFWindSettings.Shape.TORNADO
	wind.start_distance = 1.2
	wind.count = 80
	wind.active_ticks = 20
	wind.dust_life = 10
	var lane := SFEventTrack.new()
	var e := SFEvent.new()
	e.type = &"fx"
	e.start = SFEventAnchor.on_frame(2)
	e.payload = {&"effect": wind, &"anchor_bone": "", &"seed": 0}
	lane.events.append(e)
	clip.event_lanes.append(lane)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var a: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	var anim: SFGameAnimation = a.animation
	expect(anim != null, "a clip with wind bakes (%s)" % "; ".join(a.warnings))
	if anim == null:
		baker.queue_free()
		return
	var event_tick: int = SFClipTiming.frame_to_tick(2, clip.authoring_rate)
	expect(anim.get_length_ticks() == maxi(SFClipTiming.get_length_ticks(clip), event_tick + wind.length_ticks), "the bake runs until the wind is gone (%d ticks)" % anim.get_length_ticks())
	var wind_frames: int = 0
	var ahead: bool = false
	var colours: PackedColorArray = wind.get_colours()
	for i in anim.get_frame_count():
		var img: Image = a.sheet.get_region(anim.frame_rects[i])
		var feet: Vector2 = anim.pivots[i]
		var found := false
		for y in img.get_height():
			for x in img.get_width():
				var px: Color = img.get_pixel(x, y)
				if px.a > 0.0 and (px.is_equal_approx(colours[0]) or px.is_equal_approx(colours[2])):
					found = true
					ahead = ahead or x > int(feet.x) + 20
		if found:
			wind_frames += 1
	expect(wind_frames >= 4, "the wind is in the frames after its event (%d frames)" % wind_frames)
	expect(ahead, "the tornado is in front of the character")
	baker.queue_free()


## Guard on 2s, sword raised on 3s, strike held: drawings on 0, 2, 4, 7, 10.
## #164: the exaggeration layer (#17) is in the sheet. A neck mark on drawing 4 settling over six
## frames: drawing 4 has the full stretch, drawing 7 half of it, the others none; ticks, the pivot
## at the feet and root motion stay; the layer switched off bakes the plain keys.
func _check_exaggeration_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	profile.both_facings = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var plain: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	var mark := SFExaggeration.new()
	mark.frame = 4
	mark.stretch[&"Neck"] = 1.8
	mark.settle = 6
	clip.exaggeration.append(mark)
	var cheat: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(plain.animation != null and cheat.animation != null, "both clips bake (%s)" % "; ".join(cheat.warnings))
	if plain.animation == null or cheat.animation == null:
		baker.queue_free()
		return
	var a: SFGameAnimation = plain.animation
	var b: SFGameAnimation = cheat.animation
	expect(a.frame_ticks == b.frame_ticks and b.root_motion.is_empty(), "the cheat changes no timing and no root motion (%s)" % b.frame_ticks)
	var extra: Array[int] = []
	var same: Array[bool] = []
	var feet := true
	for i in b.frame_rects.size():
		var before: Image = plain.sheet.get_region(a.frame_rects[i])
		var after: Image = cheat.sheet.get_region(b.frame_rects[i])
		extra.append(_opaque(after) - _opaque(before))
		same.append(before.get_data() == after.get_data())
		feet = feet and is_equal_approx(b.frame_rects[i].size.y - b.pivots[i].y, a.frame_rects[i].size.y - a.pivots[i].y)
	expect(same[0] and same[1] and same[4], "drawings before the mark and after it settles are the plain keys (%s)" % [same])
	expect(extra[2] > 0 and extra[3] > 0 and extra[3] < extra[2], "the neck is longest on its drawing and half settled on the next (extra pixels %s)" % [extra])
	expect(feet, "the pivot stays at the feet")
	clip.use_exaggeration = false
	var off: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(off.sheet != null and off.sheet.get_data() == plain.sheet.get_data(), "layer off: the sheet is the plain keys")
	baker.queue_free()


## #173: the physics layer (#21) is in the sheet. At 100 % the arm trails after the fast swing to
## the last key, so drawings after it differ from the plain keys while the first drawing doesn't;
## holds stay one frame; a re-bake is identical; 0 % bakes the plain keys.
func _check_physics_bake() -> void:
	var red := load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var clip: SFAnimation = _make_clip(red)
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	profile.both_facings = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var plain: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	clip.physics = SFPhysicsLayer.new()
	clip.physics.set_point(0, 1.0)
	var phys: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(plain.animation != null and phys.animation != null, "the clip bakes with its physics layer (%s)" % "; ".join(phys.warnings))
	if plain.animation == null or phys.animation == null:
		baker.queue_free()
		return
	var a: SFGameAnimation = plain.animation
	var b: SFGameAnimation = phys.animation
	expect(b.frame_ticks.size() == a.frame_ticks.size() and b.frame_ticks[-1] == a.frame_ticks[-1], "a held drawing holds its physics: still one frame per drawing (%s)" % b.frame_ticks)
	var same: Array[bool] = []
	for i in mini(a.frame_rects.size(), b.frame_rects.size()):
		same.append(plain.sheet.get_region(a.frame_rects[i]).get_data() == phys.sheet.get_region(b.frame_rects[i]).get_data())
	expect(same[0] and same.has(false), "the first drawing is the key, later ones carry the physics (%s)" % [same])
	var again: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(again.sheet != null and again.sheet.get_data() == phys.sheet.get_data(), "re-bake with physics: the same sheet")
	clip.physics.set_point(0, 0.0)
	var off: SFSpriteBaker.Result = await baker.bake(red, clip, profile)
	expect(off.sheet != null and off.sheet.get_data() == plain.sheet.get_data(), "0 %: the sheet is the plain keys")
	baker.queue_free()


## Pixels of [param image] that aren't transparent.
static func _opaque(image: Image) -> int:
	var n: int = 0
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				n += 1
	return n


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
