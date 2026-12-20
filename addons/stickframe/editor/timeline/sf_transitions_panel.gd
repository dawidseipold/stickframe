@tool
class_name SFTransitionsPanel
extends VBoxContainer
## The Transitions tab of the Pose workspace (#18, docs/EDITOR_UI.md "Transitions tester"): pick the
## clips (A, B, more), how often each repeats and how long each transition is, play the result on
## the stage, turn the order round, jump to a join, and save it as a recipe ([SFRecipe]) that only
## references the clips. While the tab is open the stage shows the result, not the clip being edited.

## The result was built again (other clips, repeats, transitions, a changed clip).
signal rebuilt
## The frame of the result on the stage changed.
signal frame_changed(frame: int)

## Longest transition the field offers by dragging; typing more is allowed.
const MAX_TRANSITION: int = 2000
const MAX_REPEATS: int = 99

var recipe: SFRecipe = SFRecipe.new()
## Path the recipe was loaded from or saved to ("" = not saved).
var recipe_path: String = ""
## Folder recipes are saved in and listed from.
var recipes_dir: String = "res://stickframe/recipes"
## () -> Array of [path, name]: the clips to choose from.
var clip_list: Callable = func() -> Array: return []
## (path: String) -> SFAnimation: the clip of a path, as it is now.
var resolve: Callable = func(path: String) -> SFAnimation: return SFData.load_resource(path) as SFAnimation
## (SFAnimation, frame: float, stepped: bool) -> SFPose; empty = [method SFRecipeTiming.default_sampler].
var sampler: Callable = Callable()
## Character new recipes are for: () -> StringName.
var character: Callable = func() -> StringName: return &""
var timing := SFRecipeTiming.new()
## Frame of the result on the stage.
var frame: int = 0
## The stage camera follows the figure while the result plays.
var follow: bool = true

var _playing: bool = false
var _clock := SFClock.new()
var _play_start: int = 0
var _steps_box: VBoxContainer
var _name_edit: LineEdit
var _open_menu: MenuButton
var _play_button: Button
var _scrub: HSlider
var _frame_label: Label
var _joins_row: HFlowContainer
var _problems: Label


func _ready() -> void:
	add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))
	var reverse: Button = SFUiKit.icon_button(&"swap", "Reverse the order (B → A). Each transition stays between the same two clips.", reverse_order)
	reverse.name = "ReverseButton"
	var add: Button = SFUiKit.icon_button(&"plus", "Add a clip at the end.", func() -> void: add_step(""))
	add.name = "AddStepButton"
	_steps_box = SFUiKit.section(self, "Clips", [reverse, add])

	_play_button = SFUiKit.icon_button(&"play", "Play the result on the stage, looping.", toggle_play)
	_play_button.name = "PlayButton"
	_play_button.theme_type_variation = &"SFAccentButton"
	var preview: VBoxContainer = SFUiKit.section(self, "Preview", [_play_button])
	var well := PanelContainer.new()
	well.theme_type_variation = &"SFWell"
	preview.add_child(well)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	well.add_child(box)
	var scrub_row := HBoxContainer.new()
	box.add_child(scrub_row)
	scrub_row.add_child(SFUiKit.icon_button(&"prev", "Previous frame of the result.", func() -> void: set_frame(frame - 1)))
	_scrub = HSlider.new()
	_scrub.name = "Scrub"
	_scrub.step = 1
	_scrub.tooltip_text = "Frame of the result."
	_scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scrub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scrub.value_changed.connect(func(v: float) -> void: set_frame(int(v)))
	scrub_row.add_child(_scrub)
	scrub_row.add_child(SFUiKit.icon_button(&"next", "Next frame of the result.", func() -> void: set_frame(frame + 1)))
	_frame_label = SFUiKit.label("", &"SFDimLabel")
	_frame_label.custom_minimum_size.x = SFUiKit.px(64)
	_frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	scrub_row.add_child(_frame_label)
	SFUiKit.center_row(scrub_row)
	var join_head := HBoxContainer.new()
	box.add_child(join_head)
	join_head.add_child(SFUiKit.label("Joins", &"SFDimLabel"))
	join_head.add_child(SFUiKit.spacer())
	join_head.add_child(SFUiKit.icon_button(&"pk", "Previous join.", func() -> void: jump_join(-1)))
	join_head.add_child(SFUiKit.icon_button(&"nk", "Next join.", func() -> void: jump_join(1)))
	var follow_button: Button = SFUiKit.icon_button(&"follow", "The camera follows the figure (a run ×3 leaves the view otherwise).", Callable(), true)
	follow_button.button_pressed = follow
	follow_button.toggled.connect(func(on: bool) -> void:
		follow = on
		frame_changed.emit(frame))
	join_head.add_child(follow_button)
	SFUiKit.center_row(join_head)
	_joins_row = HFlowContainer.new()
	_joins_row.name = "Joins"
	box.add_child(_joins_row)

	var new_button: Button = SFUiKit.icon_button(&"reset", "Start a new recipe.", new_recipe)
	_open_menu = SFUiKit.menu_button("", &"open", "Open a saved recipe.")
	_open_menu.get_popup().about_to_popup.connect(_fill_open_menu)
	_open_menu.get_popup().index_pressed.connect(func(i: int) -> void: load_recipe(_open_menu.get_popup().get_item_metadata(i)))
	var save_button: Button = SFUiKit.icon_button(&"save", "Save as a recipe: only the clips' names, repeats and transitions, never copies of the clips.", save_recipe)
	save_button.name = "SaveRecipeButton"
	var saving: VBoxContainer = SFUiKit.section(self, "Recipe", [new_button, _open_menu, save_button])
	_name_edit = LineEdit.new()
	_name_edit.name = "RecipeName"
	_name_edit.placeholder_text = "Name, e.g. run_to_walk"
	_name_edit.text_changed.connect(func(t: String) -> void: recipe.id = StringName(t.strip_edges().to_snake_case()))
	saving.add_child(_name_edit)

	_problems = SFUiKit.label("", &"SFDimLabel")
	_problems.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problems.add_theme_color_override(&"font_color", SFUiKit.style.caution)
	add_child(_problems)
	set_process(false)
	_rebuild_steps()
	refresh()


# --- The recipe ----------------------------------------------------------------------------------

## Adds a step with [param clip_path] (empty: the clip of the step before, else the first clip).
func add_step(clip_path: String) -> SFRecipeStep:
	if clip_path.is_empty():
		if not recipe.steps.is_empty() and recipe.steps[recipe.steps.size() - 1] != null:
			clip_path = recipe.steps[recipe.steps.size() - 1].clip_path
		else:
			var clips: Array = clip_list.call()
			clip_path = clips[0][0] if not clips.is_empty() else ""
	var step: SFRecipeStep = recipe.add_step(clip_path)
	if recipe.character.is_empty():
		recipe.character = character.call()
	_changed()
	return step


func remove_step(index: int) -> void:
	if index < 0 or index >= recipe.steps.size():
		return
	recipe.steps.remove_at(index)
	_changed()


func set_step_clip(index: int, clip_path: String) -> void:
	recipe.steps[index].clip_path = clip_path
	_changed(false)


func set_repeats(index: int, repeats: int) -> void:
	recipe.steps[index].repeats = maxi(repeats, 1)
	_changed(false)


## Frames of the transition after step [param index] (into the next one).
func set_transition(index: int, frames: int) -> void:
	recipe.steps[index].transition = maxi(frames, 0)
	_changed(false)


func reverse_order() -> void:
	recipe.reverse()
	_changed()


func new_recipe() -> void:
	stop()
	recipe = SFRecipe.new()
	recipe.character = character.call()
	recipe_path = ""
	_changed()


## Saves the recipe in [member recipes_dir] under its name (or where it was opened from).
func save_recipe() -> Error:
	if recipe.id.is_empty():
		recipe.id = StringName(_default_name())
	var path: String = recipe_path
	if path.is_empty() or path.get_file().get_basename() != String(recipe.id):
		path = recipes_dir.path_join(String(recipe.id) + ".tres")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = SFData.save_resource(recipe, path)
	if err == OK:
		recipe_path = path
	_problems.text = "" if err == OK else "Could not save %s (error %d)." % [path, err]
	_sync_name()
	return err


func load_recipe(path: String) -> bool:
	var loaded: SFRecipe = SFData.load_resource(path) as SFRecipe
	if loaded == null:
		_problems.text = "%s is not a recipe." % path.get_file()
		return false
	stop()
	recipe = loaded
	recipe_path = path
	_changed()
	return true


## Names of the saved recipes: path → name.
func saved_recipes() -> Dictionary:
	var out: Dictionary = {}
	var dir := DirAccess.open(recipes_dir)
	if dir == null:
		return out
	for file in dir.get_files():
		if file.ends_with(".tres"):
			var path: String = recipes_dir.path_join(file)
			if ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) is SFRecipe:
				out[path] = file.get_basename()
	return out


func _fill_open_menu() -> void:
	var popup: PopupMenu = _open_menu.get_popup()
	popup.clear()
	var saved: Dictionary = saved_recipes()
	for path: String in saved:
		popup.add_item(saved[path])
		popup.set_item_metadata(popup.item_count - 1, path)
	if saved.is_empty():
		popup.add_item("No recipes saved yet")
		popup.set_item_disabled(0, true)


func _default_name() -> String:
	var names: PackedStringArray = []
	for step in recipe.steps:
		if step != null and not step.clip_path.is_empty():
			names.append(step.clip_path.get_file().get_basename())
	return "_to_".join(names) if not names.is_empty() else "recipe"


# --- The result ----------------------------------------------------------------------------------

## Builds the result again from the clips as they are now (call after a clip changed).
func refresh() -> void:
	timing.build(recipe, resolve, sampler)
	frame = clampi(frame, 0, maxi(timing.length - 1, 0))
	if not is_node_ready():
		return
	_scrub.max_value = maxi(timing.length - 1, 0)
	_scrub.set_value_no_signal(frame)
	_rebuild_joins()
	_problems.text = "\n".join(timing.warnings)
	_sync_frame_label()
	rebuilt.emit()


## The pose of the result on [member frame] (null when there is nothing to play).
func current_pose(stepped: bool = true) -> SFPose:
	return timing.sample(frame, stepped)


func set_frame(f: int) -> void:
	var last: int = maxi(timing.length - 1, 0)
	f = clampi(f, 0, last)
	if f == frame and is_node_ready() and int(_scrub.value) == f:
		return
	frame = f
	if is_node_ready():
		_scrub.set_value_no_signal(f)
		_sync_frame_label()
	frame_changed.emit(frame)


## Moves to the next ([param direction] 1) or previous (-1) join. Returns the frame.
func jump_join(direction: int) -> int:
	if timing.joins.is_empty():
		return frame
	var target: int = -1
	if direction > 0:
		for j in timing.joins:
			if j[&"frame"] > frame:
				target = j[&"frame"]
				break
		if target < 0:
			target = timing.joins[0][&"frame"]
	else:
		for i in range(timing.joins.size() - 1, -1, -1):
			if timing.joins[i][&"frame"] < frame:
				target = timing.joins[i][&"frame"]
				break
		if target < 0:
			target = timing.joins[timing.joins.size() - 1][&"frame"]
	set_frame(target)
	return target


func toggle_play() -> void:
	if _playing:
		stop()
	else:
		play()


func play() -> void:
	if timing.length <= 0:
		return
	_playing = true
	_clock.reset()
	_play_start = frame
	_play_button.icon = SFUiKit.icon(&"pause")
	set_process(true)


func stop() -> void:
	_playing = false
	set_process(false)
	if _play_button != null:
		_play_button.icon = SFUiKit.icon(&"play")


func is_playing() -> bool:
	return _playing


func _process(delta: float) -> void:
	if not _playing or timing.length <= 0:
		return
	_clock.advance_seconds(delta)
	var start_tick: int = SFClipTiming.frame_to_tick(_play_start, timing.rate)
	var end_tick: int = maxi(SFClipTiming.frame_to_tick(timing.length, timing.rate), 1)
	var tick: int = (start_tick + _clock.tick_index) % end_tick
	set_frame(floori(SFClipTiming.tick_to_frame(tick, timing.rate) + 1e-6))


func _sync_frame_label() -> void:
	var piece: Dictionary = timing.piece_at(frame)
	var where: String = ""
	if not piece.is_empty():
		var n: int = piece[&"step"] + 1
		if piece[&"kind"] == SFRecipeTiming.Piece.TRANSITION:
			where = "  into %s" % _step_letter(piece[&"step"])
		else:
			where = "  %s×%d" % [_step_letter(piece[&"step"]), piece[&"repeat"] + 1] if recipe.steps[n - 1].repeats > 1 else "  %s" % _step_letter(piece[&"step"])
	_frame_label.text = "%d / %d%s" % [frame, maxi(timing.length - 1, 0), where]


func _rebuild_joins() -> void:
	_clear(_joins_row)
	for j in timing.joins:
		var text: String = "%s → %s  @%d" % [_step_letter(j[&"from_step"]), _step_letter(j[&"to_step"]), j[&"frame"]]
		var tip: String = "Go to the join (%s)." % ("a cut" if j[&"length"] == 0 else "%d transition frames" % j[&"length"])
		var b: Button = SFUiKit.button(text, &"", tip, set_frame.bind(int(j[&"frame"])), &"SFChipButton")
		_joins_row.add_child(b)
	if timing.joins.is_empty():
		_joins_row.add_child(SFUiKit.label("Add a second clip to see a join.", &"SFDimLabel"))


func _step_letter(index: int) -> String:
	return char(65 + index) if index < 26 else str(index + 1)


# --- Step cards ----------------------------------------------------------------------------------

func _changed(rebuild_cards: bool = true) -> void:
	if is_node_ready():
		if rebuild_cards:
			_rebuild_steps()
		_sync_name()
	refresh()


func _sync_name() -> void:
	if _name_edit != null and _name_edit.text != String(recipe.id):
		_name_edit.text = String(recipe.id)


func _rebuild_steps() -> void:
	_clear(_steps_box)
	var clips: Array = clip_list.call()
	for i in recipe.steps.size():
		if i > 0:
			_steps_box.add_child(_join_row(i - 1))
		_steps_box.add_child(_step_card(i, clips))
	if recipe.steps.is_empty():
		var hint: Label = SFUiKit.label("Pick clip A with +, then clip B. A run ×3 then a walk shows how the run turns into the walk.", &"SFDimLabel")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_steps_box.add_child(hint)


func _step_card(index: int, clips: Array) -> Control:
	var step: SFRecipeStep = recipe.steps[index]
	var card := PanelContainer.new()
	card.name = "Step%d" % index
	card.theme_type_variation = &"SFWell"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", SFUiKit.px(6))
	card.add_child(row)
	row.add_child(SFUiKit.label(_step_letter(index), &"SFTitleLabel"))
	var list := OptionButton.new()
	list.name = "Clip"
	list.fit_to_longest_item = false
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.tooltip_text = "Clip of this step."
	var found: bool = false
	for c: Array in clips:
		list.add_item(c[1])
		list.set_item_metadata(list.item_count - 1, c[0])
		if c[0] == step.clip_path:
			list.select(list.item_count - 1)
			found = true
	if not found and not step.clip_path.is_empty():
		list.add_item(step.clip_path.get_file().get_basename() + " (not in the library)")
		list.set_item_metadata(list.item_count - 1, step.clip_path)
		list.select(list.item_count - 1)
	if list.item_count == 0:
		list.add_item("No clips in the library")
		list.disabled = true
	list.item_selected.connect(func(i: int) -> void: set_step_clip(index, list.get_item_metadata(i)))
	row.add_child(list)
	row.add_child(SFUiKit.label("×", &"SFDimLabel"))
	var repeats := SpinBox.new()
	repeats.name = "Repeats"
	repeats.min_value = 1
	repeats.max_value = MAX_REPEATS
	repeats.allow_greater = true
	repeats.value = step.repeats
	repeats.tooltip_text = "Times this clip plays in a row."
	repeats.value_changed.connect(func(v: float) -> void: set_repeats(index, int(v)))
	row.add_child(repeats)
	row.add_child(SFUiKit.icon_button(&"trash", "Remove this clip.", remove_step.bind(index)))
	SFUiKit.center_row(row)
	return card


## The transition between step [param index] and the next, drawn between their cards.
func _join_row(index: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "Join%d" % index
	row.add_theme_constant_override(&"separation", SFUiKit.px(6))
	var icon := TextureRect.new()
	icon.texture = SFIcons.get_icon(&"down", SFUiKit.style.text_dim, SFUiKit.px(SFUiKit.style.icon_size))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	row.add_child(SFUiKit.label("Transition", &"SFDimLabel"))
	var spin := SpinBox.new()
	spin.name = "Transition"
	spin.min_value = 0
	spin.max_value = MAX_TRANSITION
	spin.allow_greater = true
	spin.suffix = "fr"
	spin.value = recipe.steps[index].transition
	spin.tooltip_text = "Drawings blending the end of %s into the start of %s. 0 = a straight cut." % [_step_letter(index), _step_letter(index + 1)]
	spin.value_changed.connect(func(v: float) -> void: set_transition(index, int(v)))
	row.add_child(spin)
	row.add_child(SFUiKit.spacer())
	row.add_child(SFUiKit.button("Go", &"nk", "Go to this join on the preview.", func() -> void:
		for j in timing.joins:
			if j[&"from_step"] == index:
				set_frame(j[&"frame"]), &"SFChipButton"))
	SFUiKit.center_row(row)
	return row


static func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
