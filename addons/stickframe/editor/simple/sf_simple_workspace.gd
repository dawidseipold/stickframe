@tool
class_name SFSimpleWorkspace
extends HBoxContainer
## The Simple workspace (#228, docs/EDITOR_UI.md "Simple"): the easy way to animate. The original
## v44 stick figure, a list of clips, a stage where joints are dragged, one row of keys, play and a
## camera that follows the figure. Everything else (physics, contacts, inbetween modes, cameras...)
## stays in the other workspaces.
##
## Editing a frame that has no key makes one there (auto key), so posing never needs a key button
## first. Undo / redo keep whole copies of the clip.

## Folders searched for stick clips, besides the library folder.
const CLIP_FOLDERS: PackedStringArray = ["res://animations"]
## Where an edited clip is saved when it has no file yet or comes from an import folder.
const SAVE_FOLDER: String = "res://animations/ready"
const IMPORT_FOLDER_MARK: String = "/legacy_2d/"
const MAX_UNDO: int = 200

var clip: SFStickClip
var frame: int = 0
var playing: bool = false
var dirty: bool = false

var _clip_path: String = ""
var _play_time: float = 0.0
var _undo: Array[SFStickClip] = []
var _redo: Array[SFStickClip] = []
var _paths: PackedStringArray = []

var _search: LineEdit
var _character_filter: OptionButton
## Clips grouped by character, then by kind of move ([SFStickClipGroups]).
var _list: Tree
## Groups the user folded, by "character/group", kept across refills.
var _folded: Dictionary[String, bool] = {}
## path → character, read once per rescan.
var _characters: Dictionary[String, String] = {}
var _name: LineEdit
var _status: Label
var _stage: SFStickStage
var _strip: SFStickKeyStrip
var _play_button: Button
var _loop_button: Button
var _follow_button: Button
var _onion_button: Button
var _depth_button: Button
## Height of the bar and timeline pane: at least, and when the workspace opens.
const TIMELINE_MIN_HEIGHT: int = 110
const TIMELINE_SHARE: float = 0.26
var _split: VSplitContainer
var _strip_scroll: ScrollContainer
## Keys picked on the timeline (indices, ascending).
var selected_keys: PackedInt32Array = PackedInt32Array()
var _effects: SFStickEffectsPanel
## Index of the picked effect in the clip's effects, or -1.
var selected_effect_index: int = -1
var _frame_label: Label


func _ready() -> void:
	if SFUiKit.style == null:
		SFUiKit.use(SFUiStyle.new())
	add_theme_constant_override(&"separation", 0)
	_build_library()
	_build_main()
	open_clip(SFStickClip.make_new(), "")
	rescan()


# --- Layout ---------------------------------------------------------------------------------------

func _build_library() -> void:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"SFPanel"
	panel.custom_minimum_size.x = SFUiKit.px(SFUiKit.style.library_width)
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", SFUiKit.px(8))
	panel.add_child(col)
	col.add_child(SFUiKit.label("Clips", &"SFSectionLabel"))
	_search = LineEdit.new()
	_search.placeholder_text = "Search clips"
	_search.right_icon = SFUiKit.icon(&"search")
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _fill_list())
	col.add_child(_search)
	_character_filter = OptionButton.new()
	_character_filter.tooltip_text = "Show only one character's clips."
	_character_filter.item_selected.connect(func(_i: int) -> void: _fill_list())
	col.add_child(_character_filter)
	_list = Tree.new()
	_list.hide_root = true
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_list_selected)
	_list.item_collapsed.connect(_on_group_folded)
	col.add_child(_list)
	_name = LineEdit.new()
	_name.placeholder_text = "Clip name"
	_name.tooltip_text = "Name of the clip; Save uses it for the file name."
	_name.text_submitted.connect(func(_t: String) -> void: save_clip())
	col.add_child(_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", SFUiKit.px(6))
	col.add_child(row)
	var new_b: Button = SFUiKit.button("New", &"plus", "Start a new clip from the standing pose", func() -> void: new_clip())
	new_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(new_b)
	var save_b: Button = SFUiKit.button("Save", &"save", "Save the clip (Ctrl+S). Imported clips are saved as your own copy in %s." % SAVE_FOLDER, func() -> void: save_clip(), &"SFAccentButton")
	save_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(save_b)
	var bake_b: Button = SFUiKit.button("Bake", &"bake", "Bake this clip into a sprite sheet and a game animation, drawn the old v44 way", func() -> void: bake_clip())
	col.add_child(bake_b)
	_status = SFUiKit.label("", &"SFDimLabel")
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status)


func _build_main() -> void:
	# Stage on top, the bar and the timeline below; drag the split to make the timeline taller.
	_split = VSplitContainer.new()
	_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_split)
	var stage_row := HBoxContainer.new()
	stage_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_row.add_theme_constant_override(&"separation", 0)
	_split.add_child(stage_row)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 0)
	col.custom_minimum_size.y = SFUiKit.px(TIMELINE_MIN_HEIGHT)
	_split.add_child(col)
	# Start with about a quarter of the height for the timeline; drag the split for more or less.
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = TIMELINE_SHARE
	stage_row.size_flags_stretch_ratio = 1.0 - TIMELINE_SHARE
	_stage = SFStickStage.new()
	_stage.workspace = self
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.edit_started.connect(push_undo)
	_stage.edit_finished.connect(_refresh_all)
	stage_row.add_child(_stage)
	_effects = SFStickEffectsPanel.new()
	_effects.workspace = self
	stage_row.add_child(_effects)

	var bar_panel := PanelContainer.new()
	bar_panel.theme_type_variation = &"SFStatusBar"
	col.add_child(bar_panel)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", SFUiKit.px(4))
	bar_panel.add_child(bar)
	bar.add_child(SFUiKit.icon_button(&"first", "First frame (Home)", func() -> void: set_frame(0)))
	bar.add_child(SFUiKit.icon_button(&"pk", "Previous key (Shift+Left)", func() -> void: jump_key(-1)))
	bar.add_child(SFUiKit.icon_button(&"prev", "Previous frame (Left)", func() -> void: step(-1)))
	_play_button = SFUiKit.icon_button(&"play", "Play / pause (Space)", func() -> void: toggle_play())
	bar.add_child(_play_button)
	bar.add_child(SFUiKit.icon_button(&"next", "Next frame (Right)", func() -> void: step(1)))
	bar.add_child(SFUiKit.icon_button(&"nk", "Next key (Shift+Right)", func() -> void: jump_key(1)))
	_loop_button = SFUiKit.icon_button(&"loop", "Loop", func() -> void: _set_loop(_loop_button.button_pressed), true)
	bar.add_child(_loop_button)
	_frame_label = SFUiKit.label("0 / 0")
	_frame_label.custom_minimum_size.x = SFUiKit.px(84)
	_frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_frame_label)
	bar.add_child(SFUiKit.separator())
	bar.add_child(SFUiKit.button("Key", &"key", "Put a key on this frame (K)", func() -> void: add_key()))
	bar.add_child(SFUiKit.icon_button(&"trash", "Delete the key under the playhead (Delete)", func() -> void: delete_key()))
	bar.add_child(SFUiKit.icon_button(&"copy", "Copy this frame's pose (Ctrl+C)", func() -> void: copy_pose()))
	bar.add_child(SFUiKit.icon_button(&"paste", "Paste the pose on this frame (Ctrl+V)", func() -> void: paste_pose()))
	bar.add_child(SFUiKit.icon_button(&"contact_plane", "Add or remove a wall (W). Hands and feet stick to the floor, the wall and its top edge when dragged close; P over a hand or foot sticks or frees it.", func() -> void: toggle_wall()))
	bar.add_child(SFUiKit.button("Stick", &"pin", "Stick the hand or foot you grabbed last to the floor, the wall or its edge, or free it (P over a hand or foot does the same). With none grabbed: both feet onto the floor.", func() -> void: stick()))
	bar.add_child(SFUiKit.icon_button(&"hands", "Two hands on the weapon (G): the other hand holds it too and follows it; drag that hand to swing the weapon about the holding hand", func() -> void: toggle_two_hands()))
	bar.add_child(SFUiKit.label("Hold", &"SFDimLabel"))
	bar.add_child(SFUiKit.button("−", &"", "Shorter hold for this key (-)", func() -> void: change_hold(-1)))
	bar.add_child(SFUiKit.button("+", &"", "Longer hold for this key (+)", func() -> void: change_hold(1)))
	bar.add_child(SFUiKit.spacer())
	_follow_button = SFUiKit.icon_button(&"camera", "Camera follows the figure (F)", func() -> void: set_follow(_follow_button.button_pressed), true)
	bar.add_child(_follow_button)
	_onion_button = SFUiKit.icon_button(&"layers", "Onion skin: the keys before and after (O)", func() -> void: set_onion(_onion_button.button_pressed), true)
	bar.add_child(_onion_button)
	bar.add_child(_make_onion_settings())
	_depth_button = SFUiKit.icon_button(&"eye", "Depth colours: bones behind the body in negative colours, only while animating (N)", func() -> void: set_depth_hint(_depth_button.button_pressed), true)
	bar.add_child(_depth_button)
	bar.add_child(SFUiKit.separator())
	bar.add_child(SFUiKit.icon_button(&"undo", "Undo (Ctrl+Z)", func() -> void: undo()))
	bar.add_child(SFUiKit.icon_button(&"redo", "Redo (Ctrl+Shift+Z)", func() -> void: redo()))

	_strip_scroll = ScrollContainer.new()
	_strip_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_strip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_strip_scroll)
	_strip = SFStickKeyStrip.new()
	_strip.workspace = self
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_strip.edit_started.connect(push_undo)
	_strip.edit_finished.connect(_refresh_all)
	_strip_scroll.add_child(_strip)
	_follow_button.set_pressed_no_signal(true)
	_onion_button.set_pressed_no_signal(true)
	_depth_button.set_pressed_no_signal(true)


# --- Clip, frame and playback ---------------------------------------------------------------------

func shown_pose() -> SFStickPose:
	return SFStickTiming.pose_at(clip, frame)


## The pose of the key before the one on screen (side -1) or after the playhead (side 1), or null.
## The pose of the [param n]-th key before ([param side] -1) or after (+1) the drawing on screen.
func neighbour_key_pose(side: int, n: int = 1) -> SFStickPose:
	if clip == null:
		return null
	var here: int = clip.key_before(frame)
	if side < 0:
		return clip.keys[here - n].pose if here - n >= 0 else null
	var after: int = 0
	for key in clip.keys:
		if key.frame > frame:
			after += 1
			if after == n:
				return key.pose
	return null


## The drawing [param offset] frames from the playhead (null outside the clip).
func pose_at_offset(offset: int) -> SFStickPose:
	var at: int = frame + offset
	if clip == null or at < 0 or at >= clip.get_length_frames():
		return null
	return SFStickTiming.pose_at(clip, at)


func open_clip(new_clip: SFStickClip, path: String) -> void:
	stop()
	clip = new_clip
	_clip_path = path
	frame = 0
	dirty = false
	_undo.clear()
	_redo.clear()
	selected_effect_index = -1
	selected_keys = PackedInt32Array()
	if _name != null:
		_name.text = String(clip.id)
	if _loop_button != null:
		_loop_button.set_pressed_no_signal(clip.loop)
	_set_status(clip.notes.get_slice("\n", 0) if not clip.notes.is_empty() else "")
	_refresh_all()


func open_path(path: String) -> void:
	if path == _clip_path:
		return
	var loaded := SFData.load_resource(path) as SFStickClip
	if loaded == null:
		_set_status("Not a stick clip: %s" % path)
		return
	open_clip(loaded, path)


func new_clip() -> void:
	open_clip(SFStickClip.make_new(clip.character if clip != null else &"stick", clip.color if clip != null else Color("#ff394b")), "")


func set_frame(f: int) -> void:
	var length: int = clip.get_length_frames() if clip != null else 1
	frame = clampi(f, 0, maxi(length - 1, 0))
	_refresh_view()


func step(by: int) -> void:
	stop()
	var length: int = maxi(clip.get_length_frames(), 1)
	set_frame(posmod(frame + by, length) if clip.loop else frame + by)


func jump_key(side: int) -> void:
	stop()
	if side < 0:
		for i in range(clip.keys.size() - 1, -1, -1):
			if clip.keys[i].frame < frame:
				set_frame(clip.keys[i].frame)
				return
	else:
		for key in clip.keys:
			if key.frame > frame:
				set_frame(key.frame)
				return


func toggle_play() -> void:
	if playing:
		stop()
	else:
		if not clip.loop and frame >= clip.get_length_frames() - 1:
			frame = 0
		playing = true
		_play_time = frame / float(clip.rate)
		_play_button.icon = SFUiKit.icon(&"pause")
		_refresh_view()


func stop() -> void:
	if not playing:
		return
	playing = false
	if _play_button != null:
		_play_button.icon = SFUiKit.icon(&"play")
	_refresh_view()


func _process(delta: float) -> void:
	if not playing or clip == null or not is_visible_in_tree():
		return
	_play_time += delta
	var length: int = maxi(clip.get_length_frames(), 1)
	# Stepped like the game: whole ticks, then the frame shown on that tick.
	var tick: int = floori(_play_time * SFStickTiming.TICKS_PER_SECOND)
	var f: int = floori(tick * float(clip.rate) / SFStickTiming.TICKS_PER_SECOND)
	if f >= length:
		if clip.loop:
			_play_time = fmod(_play_time, length / float(clip.rate))
			f = posmod(f, length)
		else:
			f = length - 1
			frame = f
			stop()
			return
	if f != frame:
		frame = f
		_refresh_view()


## Looks from [param yaw_degrees] (0 side, 90 front, 180 other side, -90 back) and
## [param pitch_degrees] (90 from the top).
func set_view(yaw_degrees: float, pitch_degrees: float = 0.0) -> void:
	_stage.set_view(yaw_degrees, pitch_degrees)


func set_follow(on: bool) -> void:
	if not on:
		_stage.pin_camera()
	_stage.follow = on
	_follow_button.set_pressed_no_signal(on)
	_stage.reset_view()


## The small button next to Onion: a popup with its opacity, ghosts before and after, keys or frames.
func _make_onion_settings() -> Button:
	var popup := PopupPanel.new()
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = SFUiKit.px(240)
	popup.add_child(box)
	box.add_child(SFUiKit.label("Onion skin", &"SFSectionLabel"))
	SFUiKit.slider_row(box, "Opacity", 0.05, 1.0, 0.05, _stage.onion_opacity, func(v: float) -> void: set_onion_settings({&"opacity": v}), "")
	SFUiKit.slider_row(box, "Before", 0, 6, 1, _stage.onion_back, func(v: float) -> void: set_onion_settings({&"back": int(v)}), "")
	SFUiKit.slider_row(box, "After", 0, 6, 1, _stage.onion_forward, func(v: float) -> void: set_onion_settings({&"forward": int(v)}), "")
	box.add_child(SFUiKit.segmented([
		[&"", "Keys", "Ghosts of the neighbouring keys"],
		[&"", "Frames", "Ghosts every few frames (the inbetweens too)"],
	], func(i: int) -> void: set_onion_settings({&"keys": i == 0})))
	SFUiKit.slider_row(box, "Every", 1, 12, 1, _stage.onion_step, func(v: float) -> void: set_onion_settings({&"step": int(v)}), " fr")
	add_child(popup)
	var b: Button = SFUiKit.icon_button(&"gear", "Onion skin settings: opacity, how many before and after, keys or frames", func() -> void: pass)
	b.pressed.connect(func() -> void:
		popup.popup(Rect2i(Vector2i(b.get_screen_position() + Vector2(0, -SFUiKit.px(200))), Vector2i(SFUiKit.px(240), 0))))
	return b


## Changes the onion skin: keys opacity (0-1), back / forward (ghosts), keys (bool), step (frames).
func set_onion_settings(change: Dictionary) -> void:
	_stage.onion_opacity = float(change.get(&"opacity", _stage.onion_opacity))
	_stage.onion_back = int(change.get(&"back", _stage.onion_back))
	_stage.onion_forward = int(change.get(&"forward", _stage.onion_forward))
	_stage.onion_keys = bool(change.get(&"keys", _stage.onion_keys))
	_stage.onion_step = maxi(int(change.get(&"step", _stage.onion_step)), 1)
	set_onion(true)


func set_onion(on: bool) -> void:
	_stage.onion = on
	_onion_button.set_pressed_no_signal(on)
	_stage.refresh()


# --- Effects --------------------------------------------------------------------------------------

## Shows or hides the effects panel on the right (it is shown by default; E).
func show_effects(on: bool) -> void:
	_effects.visible = on
	_effects.refresh()


func selected_effect() -> SFStickEffect:
	if clip == null or selected_effect_index < 0 or selected_effect_index >= clip.effects.size():
		return null
	return clip.effects[selected_effect_index]


## Puts a new effect of [param kind] on the playhead's frame and picks it.
func add_effect(kind: StringName) -> SFStickEffect:
	stop()
	push_undo()
	var e := SFStickEffect.make(kind, frame)
	e.rng_seed = clip.effects.size() + 1
	clip.effects.append(e)
	selected_effect_index = clip.effects.size() - 1
	selected_keys = PackedInt32Array()
	dirty = true
	_refresh_all()
	return e


func select_effect(i: int) -> void:
	selected_effect_index = i
	if i >= 0:
		selected_keys = PackedInt32Array()
	if not _effects.visible:
		show_effects(true)
	_refresh_all()


func remove_effect() -> void:
	if selected_effect() == null:
		return
	push_undo()
	clip.effects.remove_at(selected_effect_index)
	selected_effect_index = -1
	dirty = true
	_refresh_all()


## The next click on the stage puts the picked effect's start there.
func pick_effect_spot() -> void:
	if selected_effect() == null:
		return
	_stage.picking_spot = true
	_set_status("Click on the stage where the effect should start.")


## Puts the picked effect's start at clip point [param at] (from the stage).
func set_effect_spot(at: Vector3) -> void:
	var e: SFStickEffect = selected_effect()
	if e == null:
		return
	push_undo()
	e = selected_effect()
	e.origin = SFStickEffect.Origin.SPOT
	e.spot = at
	_set_status("The effect starts at the spot you clicked.")
	effect_changed()


## Moves effect [param i] to clip point [param at] while its marker is dragged on the stage (the
## drag pushed one undo step when it began). Below the floor it stays on the floor.
func move_effect_to(i: int, at: Vector3) -> void:
	if i < 0 or i >= clip.effects.size():
		return
	var e: SFStickEffect = clip.effects[i]
	var spot := Vector3(roundf(at.x), minf(roundf(at.y), 0.0), roundf(at.z))
	if not e.moves.is_empty():
		# On a path: moving it keys the path on this frame (like posing keys the figure).
		_effect_key_here(e).spot = spot
	else:
		e.origin = SFStickEffect.Origin.SPOT
		e.spot = spot
	effect_changed()


## Aims effect [param i] along clip-space [param dir] (from the stage's aim handle): its fixed
## angle and turn, or the path's key on this frame.
func aim_effect(i: int, dir: Vector3) -> void:
	if i < 0 or i >= clip.effects.size():
		return
	var e: SFStickEffect = clip.effects[i]
	var a: Vector2 = SFStickEffect.aim_angles(dir)
	if not e.moves.is_empty():
		var k: SFStickEffectKey = _effect_key_here(e)
		k.angle = snappedf(a.x, 0.1)
		k.turn = snappedf(a.y, 0.1)
	else:
		e.aim = SFStickEffect.Aim.FIXED
		e.angle = snappedf(a.x, 0.1)
		e.turn = snappedf(a.y, 0.1)
	effect_changed()


## The picked effect's path key on the playhead's frame, made from where it is now if missing.
func _effect_key_here(e: SFStickEffect) -> SFStickEffectKey:
	var at: int = frame - e.frame
	var k: SFStickEffectKey = e.move_key(at)
	if k != null:
		return k
	k = SFStickEffectKey.new()
	k.frame = at
	if e.moves.is_empty():
		k.spot = SFStickEffect.start_point(clip, e, SFStickParticles.is_simulated(e.kind) and SFStickParticles.starts_on_ground(e))
		var a: Vector2 = SFStickEffect.aim_angles(SFStickEffect.direction(clip, e, frame))
		k.angle = a.x
		k.turn = a.y
	else:
		var m: Array = e.move_at(at)
		k.spot = m[0]
		k.angle = m[1]
		k.turn = m[2]
	e.moves.append(k)
	return k


## Keys the picked effect's place and aim on the playhead's frame (starts a path), or updates it.
func key_effect_here() -> void:
	var e: SFStickEffect = selected_effect()
	if e == null:
		return
	push_undo()
	e = selected_effect()
	if e.moves.is_empty():
		# The first key keeps where it starts now; the next is where the playhead is.
		_effect_key_here_at(e, 0)
	_effect_key_here(e)
	_set_status("Effect keyed on frame %d: drag it on the stage to move it there." % frame)
	effect_changed()


func _effect_key_here_at(e: SFStickEffect, at: int) -> SFStickEffectKey:
	var keep: int = frame
	frame = e.frame + at
	var k: SFStickEffectKey = _effect_key_here(e)
	frame = keep
	return k


## Removes the picked effect's path; it stays where its first key was.
func clear_effect_keys() -> void:
	var e: SFStickEffect = selected_effect()
	if e == null or e.moves.is_empty():
		return
	push_undo()
	e = selected_effect()
	var m: Array = e.move_at(0.0)
	e.origin = SFStickEffect.Origin.SPOT
	e.spot = m[0]
	e.aim = SFStickEffect.Aim.FIXED
	e.angle = m[1]
	e.turn = m[2]
	e.moves.clear()
	effect_changed()


## Types the picked effect's place (clip pixels) and aim.
func set_effect_place(spot: Vector3, angle: float, turn: float) -> void:
	var e: SFStickEffect = selected_effect()
	if e == null:
		return
	push_undo()
	e = selected_effect()
	if not e.moves.is_empty():
		var k: SFStickEffectKey = _effect_key_here(e)
		k.spot = spot
		k.angle = angle
		k.turn = turn
	else:
		e.origin = SFStickEffect.Origin.SPOT
		e.spot = spot
		e.aim = SFStickEffect.Aim.FIXED
		e.angle = angle
		e.turn = turn
	effect_changed()


## Sets effect [param i]'s start and length in frames (at least one frame).
func set_effect_span(i: int, start: int, length: int) -> void:
	var e: SFStickEffect = clip.effects[i]
	e.frame = maxi(start, 0)
	e.length = maxi(length, 1)
	dirty = true
	_refresh_view()


## Moves marker [param i] to [param to].
func move_marker(i: int, to: int) -> void:
	clip.markers[i].frame = maxi(to, 0)
	dirty = true
	_refresh_view()


## Moves effect [param i] to start on [param to].
func move_effect(i: int, to: int) -> void:
	clip.effects[i].frame = maxi(to, 0)
	dirty = true
	_refresh_view()


func effect_changed() -> void:
	dirty = true
	_refresh_view()


## Puts a wall in front of the figure (with a top edge), or takes it away.
func toggle_wall() -> void:
	push_undo()
	if clip.has_wall():
		clip.wall_x = NAN
		clip.wall_top = NAN
	else:
		var pose: SFStickPose = shown_pose()
		var hips: float = pose.points[SFStickRig.HIPS].x if pose != null else 0.0
		clip.wall_x = roundf(hips + 24.0)
		clip.wall_top = -60.0
	dirty = true
	_refresh_view()


## The Stick button (see [method SFStickStage.stick]).
func stick() -> void:
	stop()
	push_undo()
	var pose: SFStickPose = editable_pose()
	SFStickStage.stick(clip, pose, _stage.last_handle)
	_set_status("Stuck: %s." % ", ".join(Array(pose.pinned).map(func(i: int) -> String: return SFStickRig.NAMES[i])) if not pose.pinned.is_empty() else "Nothing is stuck.")
	dirty = true
	_refresh_view()


## Puts the other hand on the weapon on this frame's key (auto key), or lets go of it.
func toggle_two_hands() -> void:
	var shown: SFStickPose = shown_pose()
	if shown == null or SFStickRig.off_hand(shown) < 0 or shown.weapon == SFStickPose.Weapon.NONE:
		_set_status("Two hands needs a weapon held in one hand.")
		return
	push_undo()
	var pose: SFStickPose = editable_pose()
	pose.both_hands = not pose.both_hands
	SFStickRig.apply_grip(pose)
	_set_status("Both hands on the weapon." if pose.both_hands else "The other hand let go of the weapon.")
	dirty = true
	_refresh_view()


func set_depth_hint(on: bool) -> void:
	_stage.depth_hint = on
	_depth_button.set_pressed_no_signal(on)
	_stage.refresh()


func _set_loop(on: bool) -> void:
	clip.loop = on
	dirty = true


# --- Editing --------------------------------------------------------------------------------------

func push_undo() -> void:
	_undo.append(clip.duplicate(true) as SFStickClip)
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	_redo.clear()


func undo() -> void:
	if _undo.is_empty():
		return
	stop()
	_redo.append(clip)
	clip = _undo.pop_back()
	selected_effect_index = mini(selected_effect_index, clip.effects.size() - 1)
	selected_keys = PackedInt32Array()
	dirty = true
	_refresh_all()


func redo() -> void:
	if _redo.is_empty():
		return
	stop()
	_undo.append(clip)
	clip = _redo.pop_back()
	selected_effect_index = mini(selected_effect_index, clip.effects.size() - 1)
	selected_keys = PackedInt32Array()
	dirty = true
	_refresh_all()


## The pose of the key on the playhead; makes that key first when there is none (auto key).
func editable_pose() -> SFStickPose:
	var i: int = clip.key_at(frame)
	if i >= 0:
		return clip.keys[i].pose
	return _insert_key(shown_pose().duplicate(true) as SFStickPose).pose


func _insert_key(pose: SFStickPose) -> SFStickKey:
	selected_keys = PackedInt32Array()
	var key := SFStickKey.new()
	key.frame = frame
	key.pose = pose
	key.hold = 1
	var prev_i: int = clip.key_before(frame)
	if prev_i >= 0:
		var prev: SFStickKey = clip.keys[prev_i]
		var end: int = prev.frame + prev.hold
		if frame < end:
			key.hold = end - frame
			prev.hold = frame - prev.frame
	elif not clip.keys.is_empty():
		key.hold = maxi(clip.keys[0].frame - frame, 1)
	clip.add_key(key)
	dirty = true
	return key


func pose_changed() -> void:
	dirty = true
	_stage.refresh()


func add_key() -> void:
	stop()
	if clip.key_at(frame) >= 0:
		_set_status("There is already a key on frame %d." % frame)
		return
	push_undo()
	_insert_key(shown_pose().duplicate(true) as SFStickPose)
	_refresh_all()


## Delete: removes what is picked: the picked effect, else the picked keys, else the key under the
## playhead (Dawid 2026-12-21: never a frame when an effect is picked).
func delete_picked() -> void:
	if selected_effect() != null and selected_keys.is_empty():
		remove_effect()
		return
	delete_key()


func delete_key() -> void:
	stop()
	if selected_keys.size() > 1:
		_delete_picked_keys()
		return
	var i: int = clip.key_before(frame)
	if i < 0 or clip.keys.size() < 2:
		_set_status("A clip needs at least one key.")
		return
	push_undo()
	var gone: SFStickKey = clip.keys[i]
	# The drawing before takes over the frames of the deleted one, so the timing stays.
	if i > 0:
		var prev: SFStickKey = clip.keys[i - 1]
		if prev.frame + prev.hold == gone.frame:
			prev.hold += gone.hold
	clip.keys.remove_at(i)
	dirty = true
	_refresh_all()


func change_hold(by: int) -> void:
	var i: int = clip.key_before(frame)
	if i < 0:
		return
	push_undo()
	set_key_hold(i, clip.keys[i].hold + by)
	_refresh_all()


func select_keys(indices: PackedInt32Array) -> void:
	var sorted: Array = Array(indices)
	sorted.sort()
	selected_keys = PackedInt32Array(sorted)
	# One thing is picked at a time, so Delete removes what is highlighted.
	if not selected_keys.is_empty() and selected_effect_index >= 0:
		selected_effect_index = -1
		_refresh_all()
	_strip.queue_redraw()


func toggle_key_selected(i: int) -> void:
	var picked: PackedInt32Array = selected_keys.duplicate()
	if picked.has(i):
		picked.remove_at(picked.find(i))
	else:
		picked.append(i)
	select_keys(picked)


## Retimes keys from [param base] ([[frame, hold], ...] of every key, as before the edit): the
## keys in [param picked] move by [param delta] frames, or are scaled by [param factor] about frame
## [param pivot] (their holds too). The others stay. An edit that would put a key on or past a
## neighbour, or before frame 0, is not applied, so a dragged key stops at its neighbours.
func retime_keys(base: Array, picked: PackedInt32Array, delta: int, pivot: int = 0, factor: float = 1.0) -> bool:
	if base.size() != clip.keys.size() or picked.is_empty():
		return false
	var frames := PackedInt32Array()
	var holds := PackedInt32Array()
	for i in base.size():
		var f: int = int(base[i][0])
		var h: int = int(base[i][1])
		if picked.has(i):
			if factor != 1.0:
				f = pivot + roundi((f - pivot) * factor)
				h = maxi(roundi(h * factor), 1)
			else:
				f += delta
		frames.append(f)
		holds.append(h)
	for i in frames.size():
		if frames[i] < 0 or (i > 0 and frames[i] <= frames[i - 1]):
			return false
	for i in frames.size():
		var key: SFStickKey = clip.keys[i]
		key.frame = frames[i]
		key.hold = clampi(holds[i], 1, frames[i + 1] - frames[i] if i + 1 < frames.size() else 100000)
	if picked.size() == 1:
		frame = clip.keys[picked[0]].frame
	dirty = true
	_refresh_view()
	return true


## Sets key [param i]'s hold (at least 1, never into the next key).
func set_key_hold(i: int, hold: int) -> void:
	var key: SFStickKey = clip.keys[i]
	var most: int = clip.keys[i + 1].frame - key.frame if i + 1 < clip.keys.size() else 100000
	key.hold = clampi(hold, 1, most)
	dirty = true
	_refresh_view()


## Moves key [param i] to [param to], between its neighbours; its hold shrinks to fit.
func move_key(i: int, to: int) -> void:
	var lo: int = clip.keys[i - 1].frame + 1 if i > 0 else 0
	var hi: int = clip.keys[i + 1].frame - 1 if i + 1 < clip.keys.size() else 100000
	var key: SFStickKey = clip.keys[i]
	key.frame = clampi(to, lo, hi)
	if i + 1 < clip.keys.size():
		key.hold = clampi(key.hold, 1, clip.keys[i + 1].frame - key.frame)
	if i > 0:
		var prev: SFStickKey = clip.keys[i - 1]
		prev.hold = mini(prev.hold, key.frame - prev.frame)
	dirty = true
	frame = key.frame
	_refresh_view()


var _clipboard: SFStickPose


func copy_pose() -> void:
	_clipboard = shown_pose().duplicate(true) as SFStickPose
	_set_status("Pose of frame %d copied." % frame)


func paste_pose() -> void:
	if _clipboard == null:
		return
	stop()
	push_undo()
	var i: int = clip.key_at(frame)
	if i >= 0:
		clip.keys[i].pose = _clipboard.duplicate(true) as SFStickPose
	else:
		_insert_key(_clipboard.duplicate(true) as SFStickPose)
	dirty = true
	_refresh_all()


# --- Files ----------------------------------------------------------------------------------------

func save_clip() -> Error:
	var id: String = _name.text.strip_edges().to_snake_case().validate_filename() if _name != null else String(clip.id)
	if id.is_empty():
		id = String(clip.id) if not String(clip.id).is_empty() else "new_clip"
	clip.id = StringName(id)
	var path: String = _clip_path
	if path.is_empty() or path.contains(IMPORT_FOLDER_MARK) or path.get_file().get_basename() != id:
		path = SAVE_FOLDER.path_join(id + ".tres")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err: Error = ResourceSaver.save(clip, path)
	if err != OK:
		_set_status("Could not save %s (error %d)." % [path, err])
		return err
	_clip_path = path
	dirty = false
	_set_status("Saved %s." % path)
	_rescan_editor()
	rescan()
	return OK


func bake_clip() -> Error:
	stop()
	var result: SFSpriteBaker.Result = await SFStickBaker.new().bake(clip)
	if result.animation == null:
		_set_status("Bake failed: %s" % "; ".join(result.warnings))
		return FAILED
	var profile := SFBakeProfile.new()
	var png: String = profile.get_output_path(clip.character, clip.id, "png")
	var tres: String = profile.get_output_path(clip.character, clip.id, "tres")
	var err: Error = SFSpriteBaker.save(result, png, tres)
	_set_status(("Baked %d frames into %s." % [result.animation.get_frame_count(), png]) if err == OK else "Could not write the bake (error %d)." % err)
	_rescan_editor()
	return err


func _rescan_editor() -> void:
	if Engine.is_editor_hint() and ClassDB.class_exists(&"EditorInterface"):
		EditorInterface.get_resource_filesystem().scan()


## Finds every stick clip under the clip folders and the library folder.
func rescan() -> void:
	_paths = PackedStringArray()
	var roots: PackedStringArray = CLIP_FOLDERS.duplicate()
	var library: String = SFPosingSettings.new().library_root
	if not roots.has(library):
		roots.append(library)
	for root in roots:
		_scan(root, _paths)
	_paths.sort()
	_characters.clear()
	for path in _paths:
		_characters[path] = SFStickClipGroups.character_of(path)
	_fill_list()


static func _scan(dir_path: String, out: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			_scan(dir_path.path_join(sub), out)
	for file in dir.get_files():
		if file.ends_with(".tres") and is_stick_clip_file(dir_path.path_join(file)):
			out.append(dir_path.path_join(file))


## Whether a .tres file holds a stick clip (reads only its header line).
static func is_stick_clip_file(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	return f.get_line().contains("script_class=\"SFStickClip\"")


func _fill_list() -> void:
	if _list == null:
		return
	_fill_character_filter()
	_list.clear()
	var root: TreeItem = _list.create_item()
	var filter: String = _search.text.strip_edges().to_lower() if _search != null else ""
	var only: String = _character_filter.get_item_text(_character_filter.selected) if _character_filter.selected > 0 else ""
	# character → group → [paths]
	var tree: Dictionary = {}
	for path in _paths:
		var name: String = path.get_file().get_basename()
		if not filter.is_empty() and not name.to_lower().contains(filter):
			continue
		var who: String = _characters.get(path, "No character")
		if not only.is_empty() and who != only:
			continue
		var group: String = SFStickClipGroups.group_of(name)
		if not tree.has(who):
			tree[who] = {}
		if not tree[who].has(group):
			tree[who][group] = []
		tree[who][group].append(path)
	var people: Array = tree.keys()
	people.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for who: String in people:
		var person: TreeItem = _list.create_item(root)
		person.set_text(0, who.capitalize())
		person.set_selectable(0, false)
		person.collapsed = _folded.get(who, false)
		for group in SFStickClipGroups.order():
			if not tree[who].has(group):
				continue
			var paths: Array = tree[who][group]
			var g: TreeItem = _list.create_item(person)
			g.set_text(0, "%s  (%d)" % [group, paths.size()])
			g.set_selectable(0, false)
			g.set_metadata(0, "%s/%s" % [who, group])
			# Groups start folded, except the open clip's; searching opens every group so matches show.
			var key: String = "%s/%s" % [who, group]
			g.collapsed = filter.is_empty() and _folded.get(key, not paths.has(_clip_path))
			paths.sort_custom(func(a: String, b: String) -> bool: return a.get_file().naturalnocasecmp_to(b.get_file()) < 0)
			for path: String in paths:
				var it: TreeItem = _list.create_item(g)
				var source: String = SFStickClipGroups.source_of(path)
				it.set_text(0, path.get_file().get_basename() + ("  ·  " + source if not source.is_empty() else ""))
				it.set_metadata(0, path)
				it.set_tooltip_text(0, path)
				if path == _clip_path:
					it.select(0)
		person.set_metadata(0, who)


func _fill_character_filter() -> void:
	var keep: String = _character_filter.get_item_text(_character_filter.selected) if _character_filter.selected > 0 else ""
	var names: PackedStringArray = []
	for path in _paths:
		var who: String = _characters.get(path, "No character")
		if not names.has(who):
			names.append(who)
	names.sort()
	_character_filter.clear()
	_character_filter.add_item("All characters")
	for who in names:
		_character_filter.add_item(who)
		if who == keep:
			_character_filter.select(_character_filter.item_count - 1)
	if _character_filter.selected < 0:
		_character_filter.select(0)


func _on_list_selected() -> void:
	var it: TreeItem = _list.get_selected()
	if it != null and it.get_metadata(0) is String and String(it.get_metadata(0)).ends_with(".tres"):
		var path: String = it.get_metadata(0)
		if path != _clip_path:
			open_path(path)


func _on_group_folded(item: TreeItem) -> void:
	var key: Variant = item.get_metadata(0)
	if key is String and not String(key).ends_with(".tres") and _search.text.strip_edges().is_empty():
		_folded[key] = item.collapsed


## Paths shown in the library right now, after search and filter, in display order.
func listed_clips() -> PackedStringArray:
	var out := PackedStringArray()
	if _list == null or _list.get_root() == null:
		return out
	var stack: Array[TreeItem] = [_list.get_root()]
	while not stack.is_empty():
		var it: TreeItem = stack.pop_back()
		var kids: Array[TreeItem] = it.get_children()
		kids.reverse()
		stack.append_array(kids)
		var meta: Variant = it.get_metadata(0)
		if meta is String and String(meta).ends_with(".tres"):
			out.append(meta)
	return out


## The library's group headings in display order ("Red › Attacks (4)").
func listed_groups() -> PackedStringArray:
	var out := PackedStringArray()
	if _list == null or _list.get_root() == null:
		return out
	for person in _list.get_root().get_children():
		for g in person.get_children():
			out.append("%s › %s" % [person.get_text(0), g.get_text(0)])
	return out


## Library search, as typed (tests and keyboard use).
func set_library_search(text: String) -> void:
	_search.text = text
	_fill_list()


func clip_paths() -> PackedStringArray:
	return _paths


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = text


func _delete_picked_keys() -> void:
	if selected_keys.size() >= clip.keys.size():
		_set_status("A clip needs at least one key.")
		return
	push_undo()
	for n in range(selected_keys.size() - 1, -1, -1):
		var i: int = selected_keys[n]
		var gone: SFStickKey = clip.keys[i]
		if i > 0:
			var prev: SFStickKey = clip.keys[i - 1]
			if prev.frame + prev.hold == gone.frame:
				prev.hold += gone.hold
		clip.keys.remove_at(i)
	selected_keys = PackedInt32Array()
	dirty = true
	_refresh_all()

# --- Refresh and keys -----------------------------------------------------------------------------

func _refresh_view() -> void:
	if _stage == null:
		return
	_stage.refresh()
	_strip.update_size()
	if _effects != null and _effects.visible:
		_effects.refresh()
	var key: int = clip.key_at(frame)
	_frame_label.text = "%d / %d%s" % [frame, maxi(clip.get_length_frames() - 1, 0), "  ◆" if key >= 0 else ""]


func _refresh_all() -> void:
	if clip != null:
		frame = clampi(frame, 0, maxi(clip.get_length_frames() - 1, 0))
	_refresh_view()


func _typing() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	return focused is LineEdit or focused is TextEdit


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not _typing() and handle_key(event):
		get_viewport().set_input_as_handled()


## The workspace's shortcuts. The stage and the keys row call it from their own input while they
## have focus, so Godot's editor never sees the arrows (focus moves) or Space. True when used.
func handle_key(event: InputEvent) -> bool:
	var k := event as InputEventKey
	if k == null or not k.pressed or _typing():
		return false
	var handled: bool = true
	var ctrl: bool = k.ctrl_pressed or k.meta_pressed
	match k.keycode:
		KEY_SPACE:
			toggle_play()
		KEY_LEFT, KEY_RIGHT:
			var side: int = -1 if k.keycode == KEY_LEFT else 1
			if k.shift_pressed:
				jump_key(side)
			else:
				step(side)
		KEY_HOME:
			set_frame(0)
		KEY_K:
			add_key()
		KEY_DELETE, KEY_BACKSPACE:
			delete_picked()
		KEY_F:
			set_follow(not _stage.follow)
		KEY_O:
			set_onion(not _stage.onion)
		KEY_N:
			set_depth_hint(not _stage.depth_hint)
		KEY_E:
			show_effects(not _effects.visible)
		KEY_P:
			handled = _stage.toggle_pin_hovered()
		KEY_W:
			toggle_wall()
		KEY_G:
			toggle_two_hands()
		KEY_1:
			set_view(0.0)
		KEY_2:
			set_view(90.0)
		KEY_3:
			set_view(180.0)
		KEY_4:
			set_view(-90.0)
		KEY_5:
			set_view(0.0, 90.0)
		KEY_MINUS:
			change_hold(-1)
		KEY_EQUAL, KEY_PLUS:
			change_hold(1)
		KEY_Z:
			if ctrl and k.shift_pressed:
				redo()
			elif ctrl:
				undo()
			else:
				handled = false
		KEY_Y:
			if ctrl:
				redo()
			else:
				handled = false
		KEY_S:
			if ctrl:
				save_clip()
			else:
				handled = false
		KEY_C:
			if ctrl:
				copy_pose()
			else:
				handled = false
		KEY_V:
			if ctrl:
				paste_pose()
			else:
				handled = false
		_:
			handled = false
	return handled
