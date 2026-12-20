extends "res://tests/sf_test_suite.gd"
## Transitions tester (#18): recipes (SFRecipe), how they play (SFRecipeTiming) and the Chain tab of
## the Pose workspace.
## Run: godot --headless --path . --script res://tests/test_transitions.gd

const OUT_DIR: String = "user://test_transitions"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_check_clip_range()
	_check_run_then_walk()
	_check_reverse()
	_check_turn_and_rates()
	_check_recipe_follows_clip()
	await _check_workspace_tab()
	finish()


## A clip whose root moves [param step_x] metres along X per frame, keys on [param frames] (hold 1).
func _make_clip(id: StringName, frames: Array, step_x: float, rate: int = 24, yaw: float = 0.0) -> SFAnimation:
	var anim := SFAnimation.new()
	anim.id = id
	anim.authoring_rate = rate
	var basis := Basis(Vector3.UP, yaw)
	for f: int in frames:
		var key := SFKey.new()
		key.frame = f
		key.hold = 1
		key.pose = SFPose.new()
		key.pose.root = Transform3D(basis, basis * Vector3(f * step_x, 1.0, 0.0))
		key.pose.bone_rotations[&"Spine"] = Quaternion(Vector3.FORWARD, 0.1 * f)
		anim.add_key(key)
	return anim


func _resolver(clips: Dictionary) -> Callable:
	return func(path: String) -> SFAnimation: return clips.get(path) as SFAnimation


func _root_x(timing: SFRecipeTiming, frame: int) -> float:
	return timing.sample(frame).root.origin.x


func _check_clip_range() -> void:
	var clip: SFAnimation = _make_clip(&"loop", [0, 4, 8], 0.1)
	expect(SFRecipeTiming.clip_range(clip) == Vector2i(0, 9), "without markers the whole clip plays (0..8)")
	var m_in := SFMarker.new()
	m_in.kind = &"in"
	m_in.frame = 2
	var m_out := SFMarker.new()
	m_out.kind = &"out"
	m_out.frame = 7
	clip.markers = [m_in, m_out]
	expect(SFRecipeTiming.clip_range(clip) == Vector2i(2, 8), "IN 2 and OUT 7 play frames 2..7")


## The issue's example: run ×3, then a walk.
func _check_run_then_walk() -> void:
	var run: SFAnimation = _make_clip(&"run", [0, 4], 0.2)  # 5 frames, 0.2 m per frame
	var walk: SFAnimation = _make_clip(&"walk", [0, 8], 0.1)  # 9 frames, 0.1 m per frame
	var recipe := SFRecipe.new()
	recipe.add_step("res://run.tres", 3, 4)
	recipe.add_step("res://walk.tres")
	var timing := SFRecipeTiming.new()
	timing.build(recipe, _resolver({"res://run.tres": run, "res://walk.tres": walk}))
	expect(timing.warnings.is_empty(), "both clips play (%s)" % [timing.warnings])
	expect(timing.length == 5 * 3 + 4 + 9, "run ×3 (15) + transition (4) + walk (9) = 28 frames (got %d)" % timing.length)
	expect(timing.joins.size() == 1 and timing.joins[0][&"frame"] == 15 and timing.joins[0][&"length"] == 4, "one join, at frame 15, 4 frames long")
	var even: bool = true
	for f in range(1, 15):
		if absf(_root_x(timing, f) - _root_x(timing, f - 1) - 0.2) > 1e-4:
			even = false
	expect(even, "the run keeps running forward over its repeats, 0.2 m every frame (frame 5 at %.2f)" % _root_x(timing, 5))
	var walk_start: float = 2.8 + (0.2 + 0.1) * 0.5 * 5
	expect(absf(_root_x(timing, 19) - walk_start) < 1e-4, "the walk starts where the run's speed carries the figure over the transition (%.2f, got %.2f)" % [walk_start, _root_x(timing, 19)])
	var forward: bool = true
	for f in range(15, 20):
		if _root_x(timing, f) <= _root_x(timing, f - 1):
			forward = false
	expect(forward, "during the transition the figure keeps moving forward")
	var eased: bool = true
	for f in range(15, 20):
		var d: float = _root_x(timing, f) - _root_x(timing, f - 1)
		if d < 0.1 - 0.01 or d > 0.2 + 0.01:
			eased = false
	expect(eased, "it slows from the run's speed to the walk's without braking in between (0.1..0.2 m per frame)")
	var mid: SFPose = timing.sample(17)
	var spine: float = mid.bone_rotations[&"Spine"].get_angle()
	expect(spine < 0.4 - 1e-3 and spine > 1e-3, "the transition blends the run's last drawing into the walk's first (spine %.2f between 0.4 and 0)" % spine)
	expect(timing.piece_at(16)[&"kind"] == SFRecipeTiming.Piece.TRANSITION and timing.piece_at(20)[&"step"] == 1, "pieces: transition at 16, the walk at 20")
	expect(absf(timing.sample(28).root.origin.x - timing.sample(27).root.origin.x) < 1e-6, "after the end the last frame holds")
	recipe.steps[0].transition = 0
	timing.build(recipe, _resolver({"res://run.tres": run, "res://walk.tres": walk}))
	expect(timing.length == 24 and timing.joins[0][&"length"] == 0, "transition 0 = a straight cut (24 frames)")


func _check_reverse() -> void:
	var recipe := SFRecipe.new()
	recipe.add_step("a", 1, 3)
	recipe.add_step("b", 2, 5)
	recipe.add_step("c", 1, 0)
	recipe.reverse()
	expect(recipe.steps[0].clip_path == "c" and recipe.steps[2].clip_path == "a", "reverse plays C, B, A")
	expect(recipe.steps[0].transition == 5 and recipe.steps[1].transition == 3, "each transition stays between its two clips (C→B 5, B→A 3)")
	expect(recipe.steps[1].repeats == 2, "repeats stay with their clip")


func _check_turn_and_rates() -> void:
	# A stance facing +X, then a clip authored facing -Z: it is turned to continue the facing.
	var stance: SFAnimation = _make_clip(&"stance", [0, 3], 0.0)
	var turned: SFAnimation = _make_clip(&"turned", [0, 6], 0.1, 12, -PI / 2)
	var recipe := SFRecipe.new()
	recipe.add_step("s")
	recipe.add_step("t")
	var timing := SFRecipeTiming.new()
	timing.build(recipe, _resolver({"s": stance, "t": turned}))
	expect(timing.rate == 24, "frames are at the first clip's rate (24)")
	expect(timing.length == 4 + 14, "a 12 fps clip of 7 frames takes 14 frames at 24 (got %d)" % (timing.length - 4))
	var a: SFPose = timing.sample(4)
	var b: SFPose = timing.sample(16)
	var travel: Vector3 = b.root.origin - a.root.origin
	expect(travel.x > 0.5 and absf(travel.z) < 1e-3, "the turned clip is turned to the stance's facing and moves along +X (%s)" % travel)
	expect(absf(a.root.origin.y - 1.0) < 1e-4, "the clip keeps its own height")


## Done when: the recipe updates when a source clip changes (saved files, nothing copied).
func _check_recipe_follows_clip() -> void:
	var run: SFAnimation = _make_clip(&"run", [0, 4], 0.2)
	var walk: SFAnimation = _make_clip(&"walk", [0, 8], 0.1)
	var run_path: String = OUT_DIR.path_join("run.tres")
	var walk_path: String = OUT_DIR.path_join("walk.tres")
	SFData.save_resource(run, run_path)
	SFData.save_resource(walk, walk_path)
	var recipe := SFRecipe.new()
	recipe.id = &"run_to_walk"
	recipe.add_step(run_path, 3, 2)
	recipe.add_step(walk_path)
	var recipe_path: String = OUT_DIR.path_join("run_to_walk.tres")
	expect(SFData.save_resource(recipe, recipe_path) == OK, "a recipe saves")
	var text: String = FileAccess.get_file_as_string(recipe_path)
	expect(text.contains("run.tres") and not text.contains("bone_rotations"), "the file names the clips and holds no poses")
	var loaded: SFRecipe = SFData.load_resource(recipe_path) as SFRecipe
	expect(loaded != null and loaded.steps.size() == 2 and loaded.steps[0].repeats == 3 and loaded.steps[0].transition == 2, "it loads with its steps")
	var resolve := func(path: String) -> SFAnimation: return SFData.load_resource(path) as SFAnimation
	var timing := SFRecipeTiming.new()
	timing.build(loaded, resolve)
	var before: float = timing.sample(timing.length - 1).bone_rotations[&"Spine"].get_angle()
	walk.keys[1].pose.bone_rotations[&"Spine"] = Quaternion(Vector3.FORWARD, 1.5)
	walk.add_key(_key_at(12, 0.1))
	SFData.save_resource(walk, walk_path)
	timing.build(loaded, resolve)
	expect(timing.length == 15 + 2 + 13, "a key added to the walk makes the result longer (%d)" % timing.length)
	var after: float = timing.sample(17 + 8).bone_rotations[&"Spine"].get_angle()
	expect(absf(after - 1.5) < 1e-3 and absf(before - after) > 0.1, "the changed walk key shows in the recipe (%.2f → %.2f)" % [before, after])
	var broken := SFRecipe.new()
	broken.add_step(OUT_DIR.path_join("missing.tres"))
	broken.add_step(walk_path)
	timing.build(broken, func(path: String) -> SFAnimation: return SFData.load_resource(path) as SFAnimation if FileAccess.file_exists(path) else null)
	expect(timing.warnings.size() == 1 and timing.warnings[0].contains("missing.tres") and timing.length == 13, "a missing clip is reported and the rest still plays")


func _key_at(frame: int, step_x: float) -> SFKey:
	var key := SFKey.new()
	key.frame = frame
	key.pose = SFPose.new()
	key.pose.root = Transform3D(Basis.IDENTITY, Vector3(frame * step_x, 1.0, 0.0))
	return key


func _check_workspace_tab() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	var run_path: String = OUT_DIR.path_join("run.tres")
	var walk_path: String = OUT_DIR.path_join("walk.tres")
	ws.load_clip(walk_path)
	var clip: SFAnimation = ws.get_clip()
	ws.set_frame(0)
	var clip_root: Vector3 = ws.get_rig().capture().root.origin
	var panel: SFTransitionsPanel = ws.get_transitions_panel()
	expect(panel != null, "the workspace has a transitions panel")
	panel.clip_list = func() -> Array: return [[run_path, "run"], [walk_path, "walk"]]
	ws._show_tab(SFPoseWorkspace.Tab.CHAIN)
	await process_frame
	expect(ws.is_showing_transitions(), "opening the Chain tab shows the tester on the stage")
	panel.add_step(run_path)
	panel.add_step(walk_path)
	panel.set_repeats(0, 3)
	panel.set_transition(0, 4)
	expect(panel.find_child("Step1", true, false) != null and panel.find_child("Join0", true, false) != null, "two clip cards with the transition between them")
	expect(panel.timing.length == 15 + 4 + 13 and panel.timing.joins.size() == 1, "run ×3 → walk plays (%d frames)" % panel.timing.length)
	panel.set_frame(12)
	var shown: Vector3 = ws.get_rig().capture().root.origin
	expect(absf(shown.x - 2.4) < 1e-3, "the stage shows the result's frame 12 (root x %.2f)" % shown.x)
	expect(panel.jump_join(1) == 15 and panel.frame == 15, "next join goes to frame 15")
	var keys_before: int = clip.keys.size()
	expect(ws.set_key() == null and clip.keys.size() == keys_before, "keying is off while the tester shows its result")
	# The clip open in the editor plays with its unsaved edits.
	clip.keys[0].pose.bone_rotations[&"Spine"] = Quaternion(Vector3.FORWARD, 0.9)
	panel.refresh()
	panel.set_frame(19)
	expect(absf(ws.get_rig().capture().bone_rotations.get(&"Spine", Quaternion()).get_angle() - 0.9) < 0.05, "an edit to the open clip shows in the tester")
	panel.reverse_order()
	expect(panel.recipe.steps[0].clip_path == walk_path and panel.timing.joins[0][&"frame"] == 13, "reverse: the walk first, the join at 13")
	panel.recipes_dir = OUT_DIR.path_join("recipes")
	panel.recipe.id = &"walk_to_run"
	expect(panel.save_recipe() == OK and FileAccess.file_exists(OUT_DIR.path_join("recipes/walk_to_run.tres")), "Save writes the recipe into the recipes folder")
	expect(panel.saved_recipes().size() == 1, "the saved recipe is listed to open")
	panel.new_recipe()
	expect(panel.recipe.steps.is_empty() and panel.timing.length == 0, "a new recipe is empty")
	expect(panel.load_recipe(OUT_DIR.path_join("recipes/walk_to_run.tres")) and panel.recipe.steps.size() == 2, "the recipe opens again")
	ws._show_tab(SFPoseWorkspace.Tab.POSE)
	expect(not ws.is_showing_transitions(), "another tab gives the stage back to the clip")
	expect(ws.get_rig().capture().root.origin.distance_to(clip_root) < 1e-3, "the clip's pose is back on the stage")
	ws.free()
