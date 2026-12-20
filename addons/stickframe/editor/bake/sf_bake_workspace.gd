@tool
class_name SFBakeWorkspace
extends Control
## The Bake workspace (#196, docs/EDITOR_UI.md "Modes"): pick a character and its clips, set the
## character's bake profile ([SFBakeProfile], kept on [member SFCharacter.bake]) in fold cards,
## bake the picked clips one after another with [SFSpriteBaker] and look at the result: the game
## animation playing as the game shows it ([SFSpritePlayer], 60 ticks a second, either facing) or
## the whole sheet.
##
## Layout: clips | preview | profile, and a bar under them with the Bake button, progress and one
## row per baked clip.

signal baked(clip_id: StringName, tres_path: String)

const PRESET_DIR: String = "res://addons/stickframe/core/model/presets"
const TICK: float = 1.0 / 60.0
## Largest whole-number zoom of the preview.
const MAX_ZOOM: int = 8
## Height of the preview's ground line, 0 top .. 1 bottom.
const GROUND_AT: float = 0.85

@export var settings: SFPosingSettings

var _character_list: OptionButton
var _characters: Array[SFCharacter] = []
var _clip_box: VBoxContainer
var _clip_checks: Dictionary[String, CheckBox] = {}
var _all_toggle: CheckBox
var _profile_box: VBoxContainer
var _cards: Dictionary[StringName, SFFoldCard] = {}
var _bake_button: Button
var _progress: ProgressBar
var _status: Label
var _results: VBoxContainer
var _preview: Control
var _sprite: Sprite2D
var _sheet_rect: TextureRect
var _player: SFSpritePlayer
var _view_strip: PanelContainer
var _facing_strip: PanelContainer
var _play_button: Button
var _frame_label: Label
var _shown: SFGameAnimation
var _show_sheet: bool = false
var _playing: bool = true
var _clock: float = 0.0
var _busy: bool = false


func _ready() -> void:
	if settings == null:
		settings = SFPosingSettings.new()
	var st: SFUiStyle = SFUiKit.style
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 0)
	column.add_child(row)
	row.add_child(_build_clips(st))
	row.add_child(_build_preview())
	row.add_child(_build_profile(st))
	column.add_child(_build_bar())
	_load_characters()


# --- Building ------------------------------------------------------------------------------------

func _side_panel(width: float, border_side: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(SFUiKit.style.panel, 0, border_side))
	panel.custom_minimum_size.x = SFUiKit.px(width)
	var scroll: ScrollContainer = SFUiKit.vscroll()
	panel.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SFUiKit.px(SFUiKit.style.panel_padding))
	scroll.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))
	margin.add_child(box)
	return box


func _build_clips(st: SFUiStyle) -> Control:
	var box: VBoxContainer = _side_panel(st.library_width, SIDE_RIGHT)
	_character_list = OptionButton.new()
	_character_list.tooltip_text = "Character whose clips and bake profile are shown."
	_character_list.focus_mode = Control.FOCUS_NONE
	_character_list.item_selected.connect(func(_i: int) -> void: _on_character())
	box.add_child(_character_list)
	_all_toggle = CheckBox.new()
	_all_toggle.text = "All clips"
	_all_toggle.tooltip_text = "Pick or drop every clip of this character."
	_all_toggle.toggled.connect(func(on: bool) -> void:
		for c: CheckBox in _clip_checks.values():
			c.set_pressed_no_signal(on)
		_sync_bake_button())
	var refresh: Button = SFUiKit.icon_button(&"reset", "Look for clips in the library again.", refresh_clips)
	_clip_box = SFUiKit.section(box, "Clips", [refresh])
	_clip_box.add_child(_all_toggle)
	return _clip_box.get_parent().get_parent().get_parent().get_parent().get_parent()


func _build_preview() -> Control:
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.add_theme_constant_override(&"separation", 0)
	var tools := PanelContainer.new()
	tools.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(SFUiKit.style.panel, SFUiKit.px(6), SIDE_BOTTOM))
	centre.add_child(tools)
	var bar := HBoxContainer.new()
	tools.add_child(bar)
	_view_strip = SFUiKit.segmented([
		[&"play", "Animation", "The baked animation as the game plays it (60 ticks a second)."],
		[&"img", "Sheet", "The whole sprite sheet."],
	], func(i: int) -> void: set_show_sheet(i == 1))
	SFUiKit.select_segment(_view_strip, 0)
	bar.add_child(_view_strip)
	_facing_strip = SFUiKit.segmented([
		[&"", "Right", "Frames of the fighter facing right."],
		[&"", "Left", "Frames of the fighter facing left (baked when the profile has both facings)."],
	], func(i: int) -> void: _set_facing(i))
	SFUiKit.select_segment(_facing_strip, 0)
	bar.add_child(_facing_strip)
	_play_button = SFUiKit.icon_button(&"pause", "Play or pause the preview.", func() -> void: set_playing(not _playing))
	bar.add_child(_play_button)
	_frame_label = SFUiKit.label("", &"SFDimLabel")
	_frame_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_frame_label)
	SFUiKit.center_row(bar)
	_preview = Control.new()
	_preview.name = "Preview"
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.clip_contents = true
	_preview.resized.connect(_layout_preview)
	centre.add_child(_preview)
	var back := ColorRect.new()
	back.color = SFUiKit.style.well
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.add_child(back)
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.add_child(_sprite)
	_sheet_rect = TextureRect.new()
	_sheet_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sheet_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet_rect.visible = false
	_preview.add_child(_sheet_rect)
	var empty: Label = SFUiKit.label("Bake a clip to see it here.", &"SFDimLabel")
	empty.name = "Empty"
	empty.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	empty.grow_horizontal = Control.GROW_DIRECTION_BOTH
	empty.grow_vertical = Control.GROW_DIRECTION_BOTH
	_preview.add_child(empty)
	_player = SFSpritePlayer.new()
	_player.sprite = _sprite
	_player.fighter = self
	_player.frame_changed.connect(func(_f: int) -> void: _update_frame_label())
	add_child(_player)
	return centre


func _build_profile(st: SFUiStyle) -> Control:
	var box: VBoxContainer = _side_panel(st.inspector_width, SIDE_LEFT)
	var head := HBoxContainer.new()
	box.add_child(head)
	head.add_child(SFUiKit.label("Bake profile", &"SFTitleLabel"))
	head.add_child(SFUiKit.spacer())
	head.add_child(SFUiKit.button("Save", &"save", "Save the profile into the character's file, so every bake of this character uses it.", save_profile, &"SFChipButton"))
	SFUiKit.center_row(head)
	_profile_box = VBoxContainer.new()
	_profile_box.add_theme_constant_override(&"separation", SFUiKit.px(st.section_gap))
	box.add_child(_profile_box)
	return box.get_parent().get_parent().get_parent()


func _build_bar() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", SFUiKit.edge_panel(SFUiKit.style.panel, SFUiKit.px(10), SIDE_TOP))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	_bake_button = SFUiKit.button("Bake", &"bake", "Bake the picked clips into sprite sheets and game animations (into the profile's output folder).", func() -> void: bake_picked(), &"SFAccentButton")
	row.add_child(_bake_button)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size.x = SFUiKit.px(200)
	_progress.show_percentage = false
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_progress)
	_status = SFUiKit.label("", &"SFDimLabel")
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_status)
	SFUiKit.center_row(row)
	_results = VBoxContainer.new()
	_results.name = "Results"
	box.add_child(_results)
	return panel


# --- Characters and clips -------------------------------------------------------------------------

func _load_characters() -> void:
	_character_list.clear()
	_characters.clear()
	var dir := DirAccess.open(PRESET_DIR)
	if dir == null:
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file in files:
		if not file.ends_with(".tres"):
			continue
		var character := ResourceLoader.load(PRESET_DIR.path_join(file)) as SFCharacter
		if character == null:
			continue
		_characters.append(character)
		var shown: String = character.display_name if not character.display_name.is_empty() else file.get_basename().capitalize()
		_character_list.add_icon_item(SFUiKit.dot(character.colour, 12), shown)
	if not _characters.is_empty():
		_character_list.select(0)
		_on_character()


func get_character() -> SFCharacter:
	var i: int = _character_list.selected
	return _characters[i] if i >= 0 and i < _characters.size() else null


## Shows [param id]'s clips and profile. False when there is no such character.
func select_character(id: StringName) -> bool:
	for i in _characters.size():
		if _characters[i].id == id:
			_character_list.select(i)
			_on_character()
			return true
	return false


func _on_character() -> void:
	var character: SFCharacter = get_character()
	if character != null and character.bake == null:
		character.bake = SFBakeProfile.new()
	_build_profile_cards()
	refresh_clips()


## Clip files of the shown character under the library folder ([member SFPosingSettings.library_root]).
func refresh_clips() -> void:
	var picked: PackedStringArray = get_picked()
	for c: CheckBox in _clip_checks.values():
		c.queue_free()
	_clip_checks.clear()
	var character: SFCharacter = get_character()
	var paths: PackedStringArray = []
	_scan(settings.library_root, paths)
	paths.sort()
	for path in paths:
		var anim := ResourceLoader.load(path) as SFAnimation
		if anim == null or character == null or (anim.character != character.id and not anim.character.is_empty()):
			continue
		var check := CheckBox.new()
		check.text = String(anim.id) if not anim.id.is_empty() else path.get_file().get_basename()
		check.tooltip_text = "%s · %d keys" % [path, anim.keys.size()]
		check.button_pressed = picked.has(path)
		check.toggled.connect(func(_on: bool) -> void: _sync_bake_button())
		_clip_box.add_child(check)
		_clip_checks[path] = check
	_all_toggle.visible = not _clip_checks.is_empty()
	if _clip_checks.is_empty():
		_status.text = "No clips of this character under %s." % settings.library_root
	_sync_bake_button()


func _scan(dir_path: String, out: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			_scan(dir_path.path_join(sub), out)
	for file in dir.get_files():
		if file.ends_with(".tres") or file.ends_with(".res"):
			var path: String = dir_path.path_join(file)
			# Only clip files: a cheap look at the type before loading.
			if ResourceLoader.exists(path, "SFAnimation") or ResourceLoader.load(path) is SFAnimation:
				out.append(path)


func get_clip_paths() -> PackedStringArray:
	return PackedStringArray(_clip_checks.keys())


func get_picked() -> PackedStringArray:
	var out: PackedStringArray = []
	for path: String in _clip_checks:
		if _clip_checks[path].button_pressed:
			out.append(path)
	return out


func set_picked(path: String, on: bool) -> void:
	if _clip_checks.has(path):
		_clip_checks[path].button_pressed = on


func _sync_bake_button() -> void:
	var n: int = get_picked().size()
	_bake_button.disabled = _busy or n == 0
	_bake_button.text = "Bake" if n <= 1 else "Bake %d clips" % n
	_all_toggle.set_pressed_no_signal(n > 0 and n == _clip_checks.size())


# --- Profile --------------------------------------------------------------------------------------

func get_profile() -> SFBakeProfile:
	var character: SFCharacter = get_character()
	return character.bake if character != null else null


func get_card(id: StringName) -> SFFoldCard:
	return _cards.get(id)


func _card(id: StringName, title: String, open: bool, tooltip: String) -> VBoxContainer:
	var card := SFFoldCard.new(title, open, tooltip)
	_profile_box.add_child(card)
	_cards[id] = card
	return card.body


func _build_profile_cards() -> void:
	for c in _profile_box.get_children():
		c.queue_free()
	_cards.clear()
	var p: SFBakeProfile = get_profile()
	if p == null:
		return
	var camera: VBoxContainer = _card(&"camera", "Camera", true, "Where the bake camera looks from.")
	_number(camera, "Turn", -89.0, 89.0, 1.0, p, &"yaw_degrees", "%d°", "Turn around the character: 0 = straight from the side.")
	_number(camera, "Tilt", -89.0, 89.0, 1.0, p, &"pitch_degrees", "%d°", "Look down (+) or up (-) at the character: 0 = horizon level.")
	_number(camera, "Distance", 1.0, 100.0, 0.5, p, &"distance", "%.1f m", "Camera distance (only the perspective look changes with it).")
	var look: VBoxContainer = _card(&"look", "Look", false, "Pixel look, density and palette.")
	_number(look, "Pixels / m", 0.0, 400.0, 0.5, p, &"pixels_per_metre", "%.1f", "Pixel density (0 = the look's own, the game's 39.1).")
	_check(look, "Mirror-match negative", p, &"negative", "Negative colours for the second fighter of a mirror match.")
	look.add_child(SFUiKit.label("Look: %s · palette: %s" % [_name_of(p.look, "approved"), _name_of(p.palette, "none")], &"SFDimLabel"))
	var canvas: VBoxContainer = _card(&"canvas", "Canvas", true, "The area rendered around the character, in pixels.")
	_number(canvas, "Width", 32.0, 1024.0, 8.0, p, &"canvas", "%d px", "Width of the rendered area.", 0)
	_number(canvas, "Height", 32.0, 1024.0, 8.0, p, &"canvas", "%d px", "Height of the rendered area.", 1)
	_number(canvas, "Ground X", 0.0, 1.0, 0.01, p, &"ground_at", "%.2f", "Where the feet stand across the canvas (0 left, 1 right).", 0)
	_number(canvas, "Ground Y", 0.0, 1.0, 0.01, p, &"ground_at", "%.2f", "Where the ground is down the canvas (0 top, 1 bottom).", 1)
	var drawing: VBoxContainer = _card(&"drawing", "Effects", false, "Smears, trails, fire and the other effects in the frames.")
	_check(drawing, "Draw effects", p, &"effects_on", "Smears, fire and event effects are drawn into the frames.")
	_check(drawing, "Draft effects (fast)", p, &"draft_effects", "Cheaper effect simulation for quick test bakes.")
	var smooth: VBoxContainer = _card(&"smooth", "Smooth frames", false, "Extra frames without held drawings, for players who pick smooth motion (#138).")
	_number(smooth, "Per tick", 0.0, 4.0, 1.0, p, &"smooth_steps_per_tick", "%d", "0 = off, 2 = 120 frames a second.")
	var sheet: VBoxContainer = _card(&"sheet", "Sheet", false, "How the frames are packed.")
	_number(sheet, "Margin", 0.0, 8.0, 1.0, p, &"margin", "%d px", "Empty pixels around each frame.")
	_number(sheet, "Max width", 64.0, 8192.0, 64.0, p, &"max_sheet_width", "%d px", "Widest sheet; more frames go to a new row.")
	_check(sheet, "Both facings", p, &"both_facings", "Bake the left-facing frames too (needed for the game).")
	var output: VBoxContainer = _card(&"output", "Output", false, "Where the files go. {character} and {clip} are replaced.")
	_text(output, "Folder", p, &"output_dir", "Output folder; {character} is replaced.")
	_text(output, "File", p, &"file_name", "File name without extension; {clip} and {character} are replaced.")
	_check(output, "Also JSON", p, &"write_json", "Write a plain JSON copy next to the game animation.")
	_sync_summaries()


static func _name_of(res: Resource, fallback: String) -> String:
	if res == null:
		return fallback
	return res.resource_path.get_file().get_basename() if not res.resource_path.is_empty() else fallback


## A slider row bound to [param field] of [param p] (a Vector2/Vector2i field when [param axis] >= 0).
func _number(parent: Control, text: String, from: float, to: float, step: float, p: SFBakeProfile, field: StringName, fmt: String, tip: String, axis: int = -1) -> HSlider:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var name_label: Label = SFUiKit.label(text, &"SFDimLabel")
	name_label.custom_minimum_size.x = SFUiKit.px(84)
	row.add_child(name_label)
	var s := HSlider.new()
	s.name = String(field) + ("" if axis < 0 else str(axis))
	s.min_value = from
	s.max_value = to
	s.step = step
	s.tooltip_text = tip
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value: Variant = p.get(field)
	s.value = float(value[axis]) if axis >= 0 else float(value)
	row.add_child(s)
	var value_label: Label = SFUiKit.label("", &"SFDimLabel")
	value_label.custom_minimum_size.x = SFUiKit.px(64)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	var show := func(v: float) -> void:
		value_label.text = fmt % (roundi(v) if fmt.contains("%d") else v)
	show.call(s.value)
	s.value_changed.connect(func(v: float) -> void:
		show.call(v)
		if axis >= 0:
			var vec: Variant = p.get(field)
			vec[axis] = roundi(v) if vec is Vector2i else v
			p.set(field, vec)
		else:
			var old: Variant = p.get(field)
			p.set(field, roundi(v) if old is int else v)
		_sync_summaries())
	SFUiKit.center_row(row)
	return s


func _check(parent: Control, text: String, p: SFBakeProfile, field: StringName, tip: String) -> CheckBox:
	var c := CheckBox.new()
	c.name = String(field)
	c.text = text
	c.tooltip_text = tip
	c.button_pressed = p.get(field)
	c.toggled.connect(func(on: bool) -> void:
		p.set(field, on)
		_sync_summaries())
	parent.add_child(c)
	return c


func _text(parent: Control, text: String, p: SFBakeProfile, field: StringName, tip: String) -> LineEdit:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var name_label: Label = SFUiKit.label(text, &"SFDimLabel")
	name_label.custom_minimum_size.x = SFUiKit.px(84)
	row.add_child(name_label)
	var e := LineEdit.new()
	e.name = String(field)
	e.text = p.get(field)
	e.tooltip_text = tip
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_changed.connect(func(t: String) -> void:
		p.set(field, t)
		_sync_summaries())
	row.add_child(e)
	return e


func _sync_summaries() -> void:
	var p: SFBakeProfile = get_profile()
	if p == null or _cards.is_empty():
		return
	_cards[&"camera"].set_summary("%d° · %d°" % [roundi(p.yaw_degrees), roundi(p.pitch_degrees)])
	_cards[&"look"].set_summary(("%.1f px/m" % p.pixels_per_metre if p.pixels_per_metre > 0.0 else "game density") + (" · negative" if p.negative else ""))
	_cards[&"canvas"].set_summary("%d × %d" % [p.canvas.x, p.canvas.y])
	_cards[&"drawing"].set_summary(("draft" if p.draft_effects else "on") if p.effects_on else "off")
	_cards[&"smooth"].set_summary("off" if p.smooth_steps_per_tick == 0 else "%d per tick" % p.smooth_steps_per_tick)
	_cards[&"sheet"].set_summary("both facings" if p.both_facings else "right only")
	var character: SFCharacter = get_character()
	_cards[&"output"].set_summary(p.get_output_path(character.id if character != null else &"", &"{clip}", "png") if character != null else "")


## Writes the character (with its profile) back to its file. Returns the error.
func save_profile() -> Error:
	var character: SFCharacter = get_character()
	if character == null or character.resource_path.is_empty():
		_status.text = "This character has no file to save into."
		return ERR_FILE_NOT_FOUND
	var err: Error = ResourceSaver.save(character, character.resource_path)
	_status.text = "Saved the bake profile into %s." % character.resource_path if err == OK else "Could not save %s (%s)." % [character.resource_path, error_string(err)]
	return err


# --- Baking ---------------------------------------------------------------------------------------

## Bakes every picked clip, one after another. Returns the written game animations' paths.
func bake_picked() -> PackedStringArray:
	var written: PackedStringArray = []
	var character: SFCharacter = get_character()
	var picked: PackedStringArray = get_picked()
	if _busy or character == null or picked.is_empty():
		return written
	_busy = true
	_sync_bake_button()
	for c in _results.get_children():
		c.queue_free()
	var profile: SFBakeProfile = get_profile()
	var baker := SFSpriteBaker.new()
	add_child(baker)
	for i in picked.size():
		var clip := ResourceLoader.load(picked[i], "", ResourceLoader.CACHE_MODE_REPLACE) as SFAnimation
		if clip == null:
			_add_result(picked[i].get_file(), "could not be loaded", true)
			continue
		var on_progress: Callable = _on_progress.bind(clip.id, i, picked.size())
		baker.progress.connect(on_progress)
		var result: SFSpriteBaker.Result = await baker.bake(character, clip, profile)
		baker.progress.disconnect(on_progress)
		if result.animation == null:
			_add_result(String(clip.id), "failed: " + "; ".join(result.warnings), true)
			continue
		var png: String = profile.get_output_path(character.id, clip.id, "png")
		var tres: String = profile.get_output_path(character.id, clip.id, "tres")
		var err: Error = SFSpriteBaker.save(result, png, tres, profile.get_output_path(character.id, clip.id, "json") if profile.write_json else "")
		if err != OK:
			_add_result(String(clip.id), "could not write %s (%s)" % [tres, error_string(err)], true)
			continue
		written.append(tres)
		var anim: SFGameAnimation = result.animation
		_add_result(String(clip.id), "%d frames, %d ticks → %s%s" % [anim.get_frame_count(), anim.get_length_ticks(), tres,
			"" if result.warnings.is_empty() else " · " + "; ".join(result.warnings)], not result.warnings.is_empty(), anim)
		show_animation(anim)
		baked.emit(clip.id, tres)
	remove_child(baker)
	baker.queue_free()
	if Engine.is_editor_hint() and not written.is_empty():
		EditorInterface.get_resource_filesystem().scan()
	_busy = false
	_progress.value = _progress.max_value
	_status.text = "Baked %d of %d clips." % [written.size(), picked.size()]
	_sync_bake_button()
	return written


func is_baking() -> bool:
	return _busy


func _on_progress(done: int, total: int, clip_id: StringName, index: int, count: int) -> void:
	_progress.max_value = maxi(total, 1) * count
	_progress.value = index * maxi(total, 1) + done
	_status.text = "Baking %s (%d of %d): %d / %d ticks..." % [clip_id, index + 1, count, done, total]


## One row per baked clip: its name, what came out, a button to show it.
func _add_result(clip: String, text: String, warn: bool, anim: SFGameAnimation = null) -> void:
	var row := HBoxContainer.new()
	_results.add_child(row)
	row.add_child(SFUiKit.label(clip, &"Label"))
	var info: Label = SFUiKit.label(text, &"SFDimLabel")
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.tooltip_text = text
	info.mouse_filter = Control.MOUSE_FILTER_STOP
	if warn:
		info.add_theme_color_override(&"font_color", SFUiKit.style.caution)
	row.add_child(info)
	if anim != null:
		row.add_child(SFUiKit.button("Show", &"eye", "Show this clip in the preview.", show_animation.bind(anim), &"SFChipButton"))
	SFUiKit.center_row(row)


# --- Preview --------------------------------------------------------------------------------------

## Plays [param anim] in the preview (or shows its sheet).
func show_animation(anim: SFGameAnimation) -> void:
	_shown = anim
	_preview.get_node(^"Empty").visible = anim == null
	if anim == null:
		_sprite.texture = null
		_sheet_rect.texture = null
		return
	_player.play(anim)
	_sheet_rect.texture = anim.sheet
	_clock = 0.0
	_layout_preview()
	_update_frame_label()


func get_shown() -> SFGameAnimation:
	return _shown


func set_show_sheet(on: bool) -> void:
	_show_sheet = on
	SFUiKit.select_segment(_view_strip, 1 if on else 0)
	_sheet_rect.visible = on
	_sprite.visible = not on
	_layout_preview()


func set_playing(on: bool) -> void:
	_playing = on
	_play_button.icon = SFUiKit.icon(&"pause" if on else &"play")


func _set_facing(i: int) -> void:
	_player.facing = SFGameAnimation.Facing.LEFT if i == 1 else SFGameAnimation.Facing.RIGHT
	SFUiKit.select_segment(_facing_strip, i)


func _process(delta: float) -> void:
	if _shown == null or not _playing or _show_sheet or not is_visible_in_tree():
		return
	_clock += delta
	var ticks: int = floori(_clock / TICK)
	if ticks <= 0:
		return
	_clock -= ticks * TICK
	if not _shown.is_looping() and _player.local_tick + ticks >= _shown.get_length_ticks():
		_player.seek(0)  # Plays again from the start, so a one-shot keeps showing.
	else:
		_player.advance(ticks)


## The sprite stands on the preview's ground line, at the largest whole zoom that fits (pixels stay square).
func _layout_preview() -> void:
	if _shown == null or _preview == null:
		return
	var rect: Rect2i = _shown.get_frame_rect(maxi(_player.current_frame, 0))
	var fit: Vector2 = _preview.size * Vector2(1.0, GROUND_AT) / Vector2(maxi(rect.size.x, 1), maxi(rect.size.y, 1))
	var zoom: int = clampi(floori(minf(fit.x, fit.y)), 1, MAX_ZOOM)
	_sprite.scale = Vector2(zoom, zoom)
	# The sprite's pivot (the feet) stands on a ground line low in the preview.
	_sprite.position = (_preview.size * Vector2(0.5, GROUND_AT)).round()


func _update_frame_label() -> void:
	if _shown == null:
		_frame_label.text = ""
		return
	_frame_label.text = "%s · frame %d / %d · tick %d / %d%s" % [_shown.id, _player.current_frame + 1, _shown.get_frame_count(),
		_player.local_tick, _shown.get_length_ticks(), " · loops" if _shown.is_looping() else ""]
