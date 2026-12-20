@tool
class_name SFLibrary
extends VBoxContainer
## The library on the left of the Pose workspace (#6): Clips and Poses as flat lists. Each item
## shows the character it is assigned to (a coloured tag); characters are not folders, they are a
## field of the clip or pose ([member SFAnimation.character], [member SFPose.character]).
## Finds every SFAnimation / SFPose under [member root] (any folder depth).

signal clip_chosen(path: String)
signal pose_chosen(path: String)
## "+" was pressed on [param tab] ([enum Tab]).
signal new_pressed(tab: int)

enum Tab { CLIPS, POSES }

## Folder searched for clips and poses.
var root: String = "res://stickframe"
## Characters for tags and the filter: [{id, name, colour}].
var characters: Array[Dictionary] = []:
	set(v):
		characters = v
		_fill_filter()
		_rebuild_rows()

var _tab: Tab = Tab.CLIPS
var _tabs: PanelContainer
var _search: LineEdit
var _filter: OptionButton
var _rows: VBoxContainer
var _empty: Label
var _wide: bool = false
var _selected: String = ""
## path → {kind: Tab, name, character, length, loop}
var _items: Dictionary[String, Dictionary] = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_empty) and _empty.get_parent() == null:
		_empty.free()


func _init() -> void:
	name = "Library"
	add_theme_constant_override(&"separation", SFUiKit.px(12))
	_tabs = SFUiKit.segmented([[&"film", "Clips", "Clips: animations"], [&"person", "Poses", "Poses: single poses to reuse"]], func(i: int) -> void: set_tab(i))
	add_child(_tabs)
	SFUiKit.select_segment(_tabs, 0)
	var row := HBoxContainer.new()
	add_child(row)
	_search = LineEdit.new()
	_search.placeholder_text = "Search"
	_search.right_icon = SFIcons.get_icon(&"search", SFUiKit.style.text_dim, SFUiKit.px(16))
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_t: String) -> void: _rebuild_rows())
	row.add_child(_search)
	_filter = OptionButton.new()
	_filter.tooltip_text = "Show only one character's clips and poses."
	_filter.fit_to_longest_item = false
	_filter.item_selected.connect(func(_i: int) -> void: _rebuild_rows())
	row.add_child(_filter)
	var add: Button = SFUiKit.icon_button(&"plus", "New clip with the current character (on Poses: save the current pose).", func() -> void: new_pressed.emit(_tab))
	add.theme_type_variation = &"SFAccentButton"
	row.add_child(add)
	var scroll: ScrollContainer = SFUiKit.vscroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override(&"separation", SFUiKit.px(3))
	scroll.add_child(_rows)
	_empty = SFUiKit.label("", &"SFDimLabel")
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fill_filter()


func get_tab() -> Tab:
	return _tab


func set_tab(tab: int) -> void:
	_tab = tab as Tab
	SFUiKit.select_segment(_tabs, tab)
	_rebuild_rows()


## Wide screens show the clip length too.
func set_wide(on: bool) -> void:
	if _wide != on:
		_wide = on
		_rebuild_rows()


func set_selected(path: String) -> void:
	_selected = path
	for c in _rows.get_children():
		if c is Button:
			(c as Button).set_pressed_no_signal(c.get_meta(&"path", "") == path)


## Paths listed on [param tab], after search and filter.
func get_listed(tab: int = -1) -> PackedStringArray:
	var out := PackedStringArray()
	for path in _sorted_paths():
		if _passes(path, _tab if tab < 0 else tab):
			out.append(path)
	return out


## Every path on [param tab] ([enum Tab]), ignoring search and filter, sorted by name.
func get_all(tab: int) -> PackedStringArray:
	var out := PackedStringArray()
	for path in _sorted_paths():
		if _items[path][&"kind"] == tab:
			out.append(path)
	return out


## Looks for clips and poses again.
func refresh() -> void:
	_items.clear()
	_scan(root)
	_rebuild_rows()


func _scan(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			_scan(dir_path.path_join(sub))
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var path: String = dir_path.path_join(file)
		var res: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
		if res is SFAnimation:
			var clip := res as SFAnimation
			var loops: bool = false
			for m in clip.markers:
				if m != null and m.kind == &"loop":
					loops = true
			_items[path] = {&"kind": Tab.CLIPS, &"name": file.get_basename(), &"character": clip.character, &"length": SFClipTiming.get_length_frames(clip), &"loop": loops}
		elif res is SFPose:
			_items[path] = {&"kind": Tab.POSES, &"name": file.get_basename(), &"character": (res as SFPose).character, &"length": 0, &"loop": false}


func _sorted_paths() -> Array[String]:
	var paths: Array[String] = _items.keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return String(_items[a][&"name"]).naturalnocasecmp_to(_items[b][&"name"]) < 0)
	return paths


func _passes(path: String, tab: int) -> bool:
	var item: Dictionary = _items[path]
	if item[&"kind"] != tab:
		return false
	var query: String = _search.text.strip_edges()
	if not query.is_empty() and not String(item[&"name"]).containsn(query):
		return false
	if _filter.selected > 0:
		var id: StringName = _filter.get_item_metadata(_filter.selected)
		if item[&"character"] != id:
			return false
	return true


func _character(id: StringName) -> Dictionary:
	for c in characters:
		if c[&"id"] == id:
			return c
	return {}


func _fill_filter() -> void:
	if _filter == null:
		return
	var keep: Variant = _filter.get_item_metadata(_filter.selected) if _filter.selected > 0 else null
	_filter.clear()
	_filter.add_item("All")
	_filter.set_item_metadata(0, &"")
	for c in characters:
		_filter.add_icon_item(SFUiKit.dot(c[&"colour"]), c[&"name"])
		_filter.set_item_metadata(_filter.item_count - 1, c[&"id"])
		if keep != null and c[&"id"] == keep:
			_filter.select(_filter.item_count - 1)
	if _filter.selected < 0:
		_filter.select(0)


func _rebuild_rows() -> void:
	if _rows == null:
		return
	for c in _rows.get_children():
		_rows.remove_child(c)
		if c != _empty:
			c.queue_free()
	var listed: PackedStringArray = get_listed()
	if listed.is_empty():
		_empty.text = ("No clips yet. Press + to start one." if _tab == Tab.CLIPS else "No poses yet. Press + to save the current pose.") if _search.text.is_empty() and _filter.selected <= 0 else "Nothing matches."
		_rows.add_child(_empty)
		return
	for path in listed:
		_rows.add_child(_row(path))


func _row(path: String) -> Button:
	var item: Dictionary = _items[path]
	var st: SFUiStyle = SFUiKit.style
	var b := Button.new()
	b.theme_type_variation = &"SFRowButton"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = item[&"name"]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = path
	b.custom_minimum_size.y = SFUiKit.px(38)
	b.set_meta(&"path", path)
	b.button_pressed = path == _selected
	b.pressed.connect(func() -> void:
		set_selected(path)
		if item[&"kind"] == Tab.CLIPS:
			clip_chosen.emit(path)
		else:
			pose_chosen.emit(path))
	var tags := HBoxContainer.new()
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tags.offset_right = -SFUiKit.px(8)
	tags.alignment = BoxContainer.ALIGNMENT_END
	tags.add_theme_constant_override(&"separation", SFUiKit.px(10))
	b.add_child(tags)
	if item[&"loop"]:
		var loop := TextureRect.new()
		loop.texture = SFIcons.get_icon(&"loop", st.text_dim, SFUiKit.px(14))
		loop.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		loop.tooltip_text = "Loops"
		tags.add_child(loop)
	if _wide and item[&"kind"] == Tab.CLIPS:
		var length: Label = SFUiKit.label("%d f" % item[&"length"], &"SFDimLabel")
		length.custom_minimum_size.x = SFUiKit.px(48)
		length.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tags.add_child(length)
	var character: Dictionary = _character(item[&"character"])
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override(&"panel", SFUiKit.box(st.well, SFUiKit.px(10), Vector2i(7, 2)))
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override(&"separation", SFUiKit.px(5))
	chip.add_child(chip_row)
	var dot := TextureRect.new()
	dot.texture = SFUiKit.dot(character.get(&"colour", st.text_dim), 8)
	dot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	chip_row.add_child(dot)
	chip_row.add_child(SFUiKit.label(character.get(&"name", "No character") if not character.is_empty() else ("No character" if item[&"character"] == &"" else String(item[&"character"])), &"SFDimLabel"))
	tags.add_child(chip)
	return b
