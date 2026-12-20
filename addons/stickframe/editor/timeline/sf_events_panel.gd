@tool
class_name SFEventsPanel
extends VBoxContainer
## The Events tab of the Pose workspace (#27, docs/EVENTS.md): add an event of any type at the
## playhead (built-in and custom types, each with its colour), the clip's lanes (rename, mute,
## remove) and the selected event as an [SFEventCard]. Problems the bake would report (an event
## whose key is gone, a range that ends before it starts) are listed at the bottom.

## Something in the clip's events changed (already written into the clip).
signal changed
## The selected event changed here (a new event, a removed one). Null = none.
signal event_selected(event: SFEvent)

## Frames a new range covers.
@export var new_range_frames: int = 4

var animation: SFAnimation
var types: SFEventTypes = SFEventTypes.new()
## Returns the playhead's frame; new events go there.
var playhead: Callable = func() -> int: return 0
var selected: SFEvent

var _add_grid: GridContainer
var _lanes_box: VBoxContainer
var _event_box: VBoxContainer
var _problems: Label
var _card: SFEventCard


func _ready() -> void:
	add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.section_gap))
	var hint: Label = SFUiKit.label("at the playhead", &"SFDimLabel")
	_add_grid = GridContainer.new()
	_add_grid.columns = 2
	SFUiKit.section(self, "Add event", [hint]).add_child(_add_grid)
	var lane_button: Button = SFUiKit.icon_button(&"plus", "Add an empty lane.", add_lane)
	_lanes_box = SFUiKit.section(self, "Lanes", [lane_button])
	_event_box = SFUiKit.section(self, "Event")
	_problems = SFUiKit.label("", &"SFDimLabel")
	_problems.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problems.add_theme_color_override(&"font_color", Color(1.0, 0.6, 0.45))
	add_child(_problems)
	_build_add_buttons()
	rebuild()


## Loads the custom types of [param dir] next to the built-in ones.
func load_types(dir: String = SFEventTypes.DEFAULT_DIR) -> void:
	types = SFEventTypes.new()
	types.load_dir(dir)
	if is_node_ready():
		_build_add_buttons()


func set_animation(anim: SFAnimation) -> void:
	animation = anim
	selected = null
	if is_node_ready():
		rebuild()


func _type_of(event: SFEvent) -> SFEventType:
	return types.get_type(event.type) if event != null else null


func _build_add_buttons() -> void:
	_clear(_add_grid)
	var all: Dictionary = types.as_dictionary()
	for name: StringName in all:
		var t: SFEventType = all[name]
		var b: Button = SFUiKit.button(String(name).replace("_", " ").capitalize(), &"", _add_tip(t), add_event.bind(name), &"SFChipButton")
		b.icon = SFUiKit.dot(t.colour, 10)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "Add_" + String(name)
		_add_grid.add_child(b)


func _add_tip(t: SFEventType) -> String:
	var what: String = "a range of %d frames" % new_range_frames if t.is_range else "a marker"
	return "Add %s %s at the playhead, on the %s lane. It follows the nearest key." % [t.name, what, SFEventEditing.default_lane_name(t.name)]


## Adds an event of [param type_name] at the playhead and selects it. Null without a clip.
func add_event(type_name: StringName) -> SFEvent:
	var t: SFEventType = types.get_type(type_name)
	if animation == null or t == null:
		return null
	var event: SFEvent = SFEventEditing.add_event(animation, t, int(playhead.call()), "", new_range_frames)
	changed.emit()
	select(event)
	event_selected.emit(event)
	return event


func add_lane() -> SFEventTrack:
	if animation == null:
		return null
	var n: int = animation.event_lanes.size() + 1
	var lane_name: String = "Lane %d" % n
	while _has_lane(lane_name):
		n += 1
		lane_name = "Lane %d" % n
	var lane: SFEventTrack = SFEventEditing.ensure_lane(animation, lane_name)
	changed.emit()
	rebuild()
	return lane


func _has_lane(lane_name: String) -> bool:
	for track in animation.event_lanes:
		if track != null and String(track.name) == lane_name:
			return true
	return false


func remove_lane(lane: SFEventTrack) -> void:
	if animation == null:
		return
	if selected != null and lane.events.has(selected):
		selected = null
		event_selected.emit(null)
	animation.event_lanes.erase(lane)
	changed.emit()
	rebuild()


func remove_selected() -> void:
	if animation == null or selected == null:
		return
	SFEventEditing.remove_event(animation, selected)
	selected = null
	changed.emit()
	event_selected.emit(null)
	rebuild()


## Shows [param event] in the card (null: none). Doesn't emit [signal event_selected].
func select(event: SFEvent) -> void:
	selected = event
	if is_node_ready():
		rebuild()


## Shows the selected event's frames again after it moved on the timeline.
func refresh() -> void:
	if _card != null and is_instance_valid(_card):
		_card.refresh()
	_show_problems()


func rebuild() -> void:
	_build_lanes()
	_build_card()
	_show_problems()


func _build_lanes() -> void:
	_clear(_lanes_box)
	if animation == null or animation.event_lanes.is_empty():
		var empty: Label = SFUiKit.label("No lanes yet. Adding an event makes its lane.", &"SFDimLabel")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lanes_box.add_child(empty)
		return
	for i in animation.event_lanes.size():
		var track: SFEventTrack = animation.event_lanes[i]
		if track != null:
			_lanes_box.add_child(_lane_row(track))


func _lane_row(track: SFEventTrack) -> Control:
	var row := HBoxContainer.new()
	var name_edit := LineEdit.new()
	name_edit.text = String(track.name)
	name_edit.flat = true
	name_edit.placeholder_text = "Lane"
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.tooltip_text = "Lane name (shown on the timeline)."
	name_edit.text_changed.connect(func(t: String) -> void:
		track.name = StringName(t)
		changed.emit())
	row.add_child(name_edit)
	var count: Label = SFUiKit.label(str(track.events.size()), &"SFDimLabel")
	count.tooltip_text = "Events on this lane."
	row.add_child(count)
	var mute: Button = SFUiKit.icon_button(&"eye", "Muted lanes are kept but not baked and not sent to the game.", Callable(), true)
	mute.set_pressed_no_signal(not track.muted)
	mute.toggled.connect(func(on: bool) -> void:
		track.muted = not on
		changed.emit())
	row.add_child(mute)
	row.add_child(SFUiKit.icon_button(&"trash", "Remove this lane and its %d events." % track.events.size(), remove_lane.bind(track)))
	SFUiKit.center_row(row)
	return row


func _build_card() -> void:
	_clear(_event_box)
	_card = null
	if animation == null or selected == null or SFEventEditing.lane_of(animation, selected) == null:
		selected = null
		var hint: Label = SFUiKit.label("Click an event on the timeline, or add one above.", &"SFDimLabel")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_event_box.add_child(hint)
		return
	_card = SFEventCard.new(selected, animation, _type_of(selected))
	_card.name = "EventCard"
	_card.changed.connect(func() -> void:
		changed.emit()
		_show_problems())
	_card.lane_changed.connect(_build_lanes)
	_card.remove_requested.connect(remove_selected)
	_event_box.add_child(_card)


## Takes the children out at once (so new ones keep their names) and frees them.
static func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _show_problems() -> void:
	if _problems == null:
		return
	if animation == null:
		_problems.text = ""
		return
	var resolver := SFEventResolver.new()
	resolver.resolve(animation, types.as_dictionary())
	_problems.text = "" if resolver.errors.is_empty() else "⚠ " + "\n⚠ ".join(resolver.errors)
