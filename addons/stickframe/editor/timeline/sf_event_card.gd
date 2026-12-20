@tool
class_name SFEventCard
extends PanelContainer
## The selected event (#27) as one card: what it is (colour and type) and its lane, when it
## happens (start, end, whether it follows a key), its values (one field per parameter of the type,
## picked from lists where the type has choices) and, folded away, the rarely touched bone and
## persist settings. Visual first, numbers last (docs/EDITOR_UI.md).

## A value of the event changed (already written into it).
signal changed
signal remove_requested
## The event was moved to another lane.
signal lane_changed

## Enum params with this many choices or fewer show as a segmented strip, more as a list.
const SEGMENT_MAX: int = 3

var event: SFEvent
var animation: SFAnimation
var type: SFEventType
var _start_spin: SpinBox
var _end_spin: SpinBox
var _length_label: Label
var _follow: Button
var _follow_label: Label
var _lane_list: OptionButton
var _more: VBoxContainer


func _init(p_event: SFEvent = null, p_animation: SFAnimation = null, p_type: SFEventType = null) -> void:
	event = p_event
	animation = p_animation
	type = p_type
	theme_type_variation = &"SFWell"


func _ready() -> void:
	if event == null or animation == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(8))
	add_child(box)
	box.add_child(_build_header())
	box.add_child(_build_timing())
	var values: Control = _build_values()
	if values != null:
		box.add_child(values)
	box.add_child(_build_more())
	refresh()


func _colour() -> Color:
	return type.colour if type != null else Color(0.8, 0.55, 1.0)


func _build_header() -> Control:
	var head := HBoxContainer.new()
	var dot := TextureRect.new()
	dot.texture = SFUiKit.dot(_colour(), 12)
	dot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(dot)
	var title: Label = SFUiKit.label(String(event.type).replace("_", " ").capitalize(), &"SFTitleLabel")
	title.tooltip_text = "Event type %s%s" % [event.type, "" if type != null else " (unknown: kept and forwarded by name)"]
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(title)
	head.add_child(SFUiKit.spacer())
	_lane_list = OptionButton.new()
	_lane_list.focus_mode = Control.FOCUS_NONE
	_lane_list.tooltip_text = "Lane on the timeline this event sits on."
	_lane_list.fit_to_longest_item = false
	_lane_list.clip_text = true
	_lane_list.custom_minimum_size.x = SFUiKit.px(110)
	var own: SFEventTrack = SFEventEditing.lane_of(animation, event)
	for i in animation.event_lanes.size():
		var track: SFEventTrack = animation.event_lanes[i]
		_lane_list.add_item(String(track.name) if track != null and not String(track.name).is_empty() else "Events %d" % (i + 1), i)
		if track == own:
			_lane_list.select(i)
	_lane_list.item_selected.connect(func(i: int) -> void:
		if SFEventEditing.move_to_lane(animation, event, animation.event_lanes[i]):
			lane_changed.emit()
			changed.emit())
	head.add_child(_lane_list)
	head.add_child(SFUiKit.icon_button(&"trash", "Remove this event.", func() -> void: remove_requested.emit()))
	SFUiKit.center_row(head)
	return head


## When it happens: start (and end) frame, the length of a range, and the key it follows.
func _build_timing() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(4))
	var row := HBoxContainer.new()
	box.add_child(row)
	row.add_child(SFUiKit.label("From" if event.is_range() else "Frame", &"SFDimLabel"))
	_start_spin = _frame_spin("Frame the event happens on%s." % (" (first frame of the range)" if event.is_range() else ""))
	_start_spin.value_changed.connect(func(v: float) -> void:
		SFEventEditing.set_start(animation, event, int(v))
		refresh()
		changed.emit())
	row.add_child(_start_spin)
	if event.is_range():
		row.add_child(SFUiKit.label("to", &"SFDimLabel"))
		_end_spin = _frame_spin("Last frame of the range (inclusive).")
		_end_spin.value_changed.connect(func(v: float) -> void:
			SFEventEditing.set_end(animation, event, int(v))
			refresh()
			changed.emit())
		row.add_child(_end_spin)
		_length_label = SFUiKit.label("", &"SFDimLabel")
		row.add_child(_length_label)
	SFUiKit.center_row(row)
	var follow := HBoxContainer.new()
	box.add_child(follow)
	_follow = SFUiKit.button("Follows key", &"key", "On: the event moves with the nearest key when you retime keys. Off: it stays on its frame.", Callable(), &"SFChipButton")
	_follow.toggle_mode = true
	_follow.toggled.connect(func(on: bool) -> void:
		SFEventEditing.set_bound(animation, event, on)
		refresh()
		changed.emit())
	follow.add_child(_follow)
	_follow_label = SFUiKit.label("", &"SFDimLabel")
	_follow_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_follow_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	follow.add_child(_follow_label)
	SFUiKit.center_row(follow)
	return box


func _frame_spin(tip: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = 0
	spin.max_value = 100000
	spin.step = 1
	spin.rounded = true
	spin.tooltip_text = tip
	spin.custom_minimum_size.x = SFUiKit.px(64)
	return spin


## Shows where the event is now (after a drag on the timeline or a key move).
func refresh() -> void:
	if _start_spin == null:
		return
	var f0: int = SFEventEditing.anchor_frame(animation, event.start)
	_start_spin.set_value_no_signal(maxi(f0, 0))
	if _end_spin != null:
		var f1: int = SFEventEditing.anchor_frame(animation, event.end)
		_end_spin.set_value_no_signal(maxi(f1, 0))
		_length_label.text = "%d fr" % (maxi(f1 - f0, 0) + 1)
	var bound: bool = SFEventEditing.is_bound(event)
	_follow.set_pressed_no_signal(bound)
	var key_frame: int = SFEventEditing.bound_key_frame(animation, event)
	if f0 < 0:
		_follow_label.text = "Its key was deleted. Turn this off and on to bind it to the nearest key."
	elif bound:
		var offset: int = event.start.offset_ticks
		_follow_label.text = "key on frame %d%s" % [key_frame, "" if offset == 0 else " (%+d ticks)" % offset]
	else:
		_follow_label.text = "fixed on frame %d" % f0


## One field per parameter of the type. Null when the type has none.
func _build_values() -> Control:
	if type == null or type.params.is_empty():
		return null
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", SFUiKit.px(8))
	for param in type.params:
		var name_label: Label = SFUiKit.label(String(param.name).replace("_", " ").capitalize(), &"SFDimLabel")
		grid.add_child(name_label)
		var field: Control = _field(param)
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(field)
	return grid


func _value(param: SFEventParam) -> Variant:
	return event.payload.get(param.name, param.default_value)


func _set_value(param: SFEventParam, value: Variant) -> void:
	event.payload[param.name] = value
	changed.emit()


func _field(param: SFEventParam) -> Control:
	var value: Variant = _value(param)
	var tip: String = "%s (%s). A text value $name reads the variable name when the event fires." % [param.name, SFEventParam.ParamType.keys()[param.type].to_lower()]
	match param.type:
		SFEventParam.ParamType.ENUM:
			return _enum_field(param, String(value))
		SFEventParam.ParamType.BOOL:
			var check := CheckButton.new()
			check.focus_mode = Control.FOCUS_NONE
			check.set_pressed_no_signal(bool(value) if value is bool else false)
			check.tooltip_text = tip
			check.toggled.connect(func(on: bool) -> void: _set_value(param, on))
			return check
		SFEventParam.ParamType.INT, SFEventParam.ParamType.FLOAT:
			if value is String and String(value).begins_with(SFVariables.PREFIX):
				return _text_field(param, String(value), tip)
			var spin := SpinBox.new()
			spin.allow_greater = true
			spin.allow_lesser = true
			spin.min_value = -100000
			spin.max_value = 100000
			spin.step = 1 if param.type == SFEventParam.ParamType.INT else 0.01
			spin.set_value_no_signal(float(value) if value is int or value is float else 0.0)
			spin.tooltip_text = tip
			spin.value_changed.connect(func(v: float) -> void:
				_set_value(param, int(v) if param.type == SFEventParam.ParamType.INT else v))
			return spin
		SFEventParam.ParamType.VECTOR:
			var v: Vector2 = value if value is Vector2 else Vector2.ZERO
			var row := HBoxContainer.new()
			var spins: Array[SpinBox] = []
			for i in 2:
				var spin := SpinBox.new()
				spin.allow_greater = true
				spin.allow_lesser = true
				spin.min_value = -100000
				spin.max_value = 100000
				spin.step = 0.01
				spin.set_value_no_signal(v[i])
				spin.tooltip_text = "%s %s" % [param.name, "xy"[i]]
				spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				spins.append(spin)
				row.add_child(spin)
			for spin in spins:
				spin.value_changed.connect(func(_x: float) -> void: _set_value(param, Vector2(spins[0].value, spins[1].value)))
			return row
		SFEventParam.ParamType.RESOURCE:
			var path: String = (value as Resource).resource_path if value is Resource else ""
			var edit := LineEdit.new()
			edit.text = path
			edit.placeholder_text = "res://… (empty = none)"
			edit.tooltip_text = "Path of the %s resource. Enter to apply." % param.name
			edit.text_submitted.connect(func(t: String) -> void:
				if t.is_empty():
					_set_value(param, null)
				elif ResourceLoader.exists(t):
					_set_value(param, load(t))
				else:
					edit.text = path)
			return edit
	return _text_field(param, "" if value == null else String(value), tip)


func _text_field(param: SFEventParam, text: String, tip: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = text
	edit.tooltip_text = tip
	edit.text_changed.connect(func(t: String) -> void: _set_value(param, t))
	return edit


func _enum_field(param: SFEventParam, current: String) -> Control:
	var values: PackedStringArray = param.enum_values
	var index: int = maxi(values.find(current), 0)
	if values.size() <= SEGMENT_MAX:
		var items: Array = []
		for v in values:
			items.append([&"", v.replace("_", " "), "%s: %s" % [param.name, v]])
		var strip: PanelContainer = SFUiKit.segmented(items, func(i: int) -> void: _set_value(param, values[i]))
		SFUiKit.select_segment(strip, index)
		return strip
	var list := OptionButton.new()
	list.focus_mode = Control.FOCUS_NONE
	for v in values:
		list.add_item(v.replace("_", " "))
	list.select(index)
	list.tooltip_text = String(param.name)
	list.item_selected.connect(func(i: int) -> void: _set_value(param, values[i]))
	return list


## Bone the event follows and, for ranges, whether it stays open on a cancel. Folded away.
func _build_more() -> Control:
	var box := VBoxContainer.new()
	var fold: Button = SFUiKit.button("More", &"fold", "Bone it follows%s." % (", stays open when cancelled" if event.is_range() else ""), Callable(), &"SFRowButton")
	fold.toggle_mode = true
	fold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(fold)
	_more = VBoxContainer.new()
	_more.visible = false
	box.add_child(_more)
	fold.toggled.connect(func(on: bool) -> void: _more.visible = on)
	var bone_row := HBoxContainer.new()
	_more.add_child(bone_row)
	bone_row.add_child(SFUiKit.label("Bone", &"SFDimLabel"))
	var bone := LineEdit.new()
	bone.text = String(event.bone)
	bone.placeholder_text = "none (the fighter)"
	bone.tooltip_text = "Bone or item point the event follows, e.g. RightHand or item:right for the weapon tip."
	bone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bone.text_changed.connect(func(t: String) -> void:
		event.bone = StringName(t.strip_edges())
		changed.emit())
	bone_row.add_child(bone)
	if event.is_range():
		var persist: Button = SFUiKit.button("Stays open when cancelled", &"pin", "On: the range keeps running when the game cancels the move (docs/EVENTS.md §4).", Callable(), &"SFChipButton")
		persist.toggle_mode = true
		persist.set_pressed_no_signal(event.persist)
		persist.toggled.connect(func(on: bool) -> void:
			event.persist = on
			changed.emit())
		_more.add_child(persist)
	return box
