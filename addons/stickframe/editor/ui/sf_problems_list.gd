@tool
class_name SFProblemsList
extends VBoxContainer
## Every problem of the clip in one place (#106, #113), grouped by what it is about (balance and
## ground, strength, joint limits, keys...). Each row says what is wrong and where (a frame chip);
## clicking it emits [signal problem_picked] so the workspace jumps there.
##
## A problem: {level ("warning" or "caution"), group (title), text, frame, end_frame, joint
## (StringName, may be empty)}.

signal problem_picked(problem: Dictionary)

var _problems: Array[Dictionary] = []
var _rows: Array[Button] = []
var _count_label: Label
var _list: VBoxContainer


func _ready() -> void:
	add_theme_constant_override(&"separation", SFUiKit.px(6))
	var header := HBoxContainer.new()
	add_child(header)
	header.add_child(_warn_icon(SFUiKit.style.caution))
	header.add_child(SFUiKit.label("Problems", &"SFTitleLabel"))
	header.add_child(SFUiKit.spacer())
	_count_label = SFUiKit.label("", &"SFDimLabel")
	header.add_child(_count_label)
	SFUiKit.center_row(header)
	var hint: Label = SFUiKit.label("Click a problem to go to its frame.", &"SFDimLabel")
	add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(SFUiKit.px(380), SFUiKit.px(320))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", SFUiKit.px(8))
	scroll.add_child(_list)
	_rebuild()


## Shows [param problems] (grouped in the order their groups first appear).
func set_problems(problems: Array[Dictionary]) -> void:
	_problems = problems
	if is_node_ready():
		_rebuild()


func get_problems() -> Array[Dictionary]:
	return _problems


## The row buttons, in list order (for tests).
func get_rows() -> Array[Button]:
	return _rows


static func frames_text(problem: Dictionary) -> String:
	var a: int = problem.get(&"frame", 0)
	var b: int = problem.get(&"end_frame", a)
	return "frame %d" % a if b <= a else "frames %d–%d" % [a, b]


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	_count_label.text = "%d" % _problems.size() if not _problems.is_empty() else "none"
	if _problems.is_empty():
		_list.add_child(SFUiKit.label("No problems in this clip.", &"SFDimLabel"))
		return
	var groups: Dictionary = {}
	var order: Array[String] = []
	for p: Dictionary in _problems:
		var g: String = p.get(&"group", "Other")
		if not groups.has(g):
			groups[g] = [] as Array[Dictionary]
			order.append(g)
		(groups[g] as Array[Dictionary]).append(p)
	for g: String in order:
		var card := PanelContainer.new()
		card.theme_type_variation = &"SFWell"
		_list.add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override(&"separation", SFUiKit.px(2))
		card.add_child(box)
		var title := HBoxContainer.new()
		box.add_child(title)
		title.add_child(SFUiKit.label(g, &"SFSectionLabel"))
		title.add_child(SFUiKit.spacer())
		title.add_child(SFUiKit.label(str((groups[g] as Array).size()), &"SFDimLabel"))
		for p: Dictionary in groups[g]:
			box.add_child(_row(p))


func _row(problem: Dictionary) -> Button:
	var st: SFUiStyle = SFUiKit.style
	var colour: Color = st.caution if String(problem.get(&"level", "warning")) == "caution" else st.bad
	var b := Button.new()
	b.theme_type_variation = &"SFRowButton"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "%s\nClick to go there." % problem.get(&"text", "")
	b.custom_minimum_size.y = SFUiKit.px(30)
	b.pressed.connect(func() -> void: problem_picked.emit(problem))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", SFUiKit.px(6))
	b.add_child(row)
	var icon: TextureRect = _warn_icon(colour)
	row.add_child(icon)
	var text: Label = SFUiKit.label(problem.get(&"text", ""))
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.clip_text = true
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var chip := PanelContainer.new()
	chip.theme_type_variation = &"SFWarning"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var where: Label = SFUiKit.label(frames_text(problem), &"SFDimLabel")
	where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(where)
	row.add_child(chip)
	SFUiKit.center_row(row)
	_rows.append(b)
	return b


func _warn_icon(colour: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = SFIcons.get_icon(&"warn", colour, SFUiKit.px(16))
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
