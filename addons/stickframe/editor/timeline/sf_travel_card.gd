@tool
class_name SFTravelCard
extends PanelContainer
## Walk or run from the playhead's key to the next (#105 part 3) as one card: the gait (auto, walk,
## run), what the solver made (gait, speed, steps) and its warnings, what to do with extra time, the
## arms folded away, and the actions: fill the way (or fill again), keep the drawings as breakdowns,
## remove them.

signal fill_requested
signal keep_requested
signal remove_requested
signal gait_changed(gait: StringName)
signal slack_changed(slack: SFTravel.Slack)
signal arm_changed(left: bool, mode: SFTravel.Arm)
## The problems chip was pressed: go to the first problem on the way.
signal problems_requested

const GAITS: Array = [[&"", "Auto", "Walk or run by the speed the two keys ask for (the leg decides where a walk turns into a run)."],
	[&"walk", "Walk", "Always walk, even when it gets fast."],
	[&"run", "Run", "Always run."],
	[&"jump", "Jump", "Jump onto the next key's feet (a walk or run to the take-off first when it is far). Auto jumps when the goal is higher or lower than a step."]]
const SLACKS: Array = [[SFTravel.Slack.SLOWER, "Slower", "More time than a walk needs: walk slower so the whole time is used."],
	[SFTravel.Slack.WALK_THEN_STAND, "Walk, stand", "Walk at the usual speed, then stand in the goal pose."],
	[SFTravel.Slack.STAND_THEN_WALK, "Stand, walk", "Stand in the start pose, then walk at the usual speed."]]
const ARMS: Array = [[SFTravel.Arm.CHARACTER, "Character", "As the character's walk says (a hand holding something doesn't swing)."],
	[SFTravel.Arm.SWING, "Swing", "Swings against the leg on its side."],
	[SFTravel.Arm.HOLD, "Hold", "Keeps the keys' pose."]]

var fill_button: Button
var keep_button: Button
var remove_button: Button
var problems_button: Button
var _readout: Label
var _warnings: Label
var _gait_strip: PanelContainer
var _slack_row: HBoxContainer
var _slack_strip: PanelContainer
var _arms_fold: Button
var _arms: VBoxContainer
var _left_strip: PanelContainer
var _right_strip: PanelContainer


func _init() -> void:
	theme_type_variation = &"SFWell"


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(SFUiKit.label("Walk / run / jump to the next key", &"SFSectionLabel"))
	header.add_child(SFUiKit.spacer())
	_readout = SFUiKit.label("", &"SFDimLabel")
	header.add_child(_readout)
	SFUiKit.center_row(header)
	var gaits: Array = []
	for g: Array in GAITS:
		gaits.append([&"", g[1], g[2]])
	_gait_strip = SFUiKit.segmented(gaits, func(i: int) -> void: gait_changed.emit(GAITS[i][0]))
	box.add_child(_gait_strip)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	fill_button = SFUiKit.button("Fill the way", &"feet", "Walk or run from this key to the next: the steps land on the next key's feet. Proposed drawings play in place of the inbetweens; the keys stay as they are.", func() -> void: fill_requested.emit(), &"SFAccentButton")
	fill_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(fill_button)
	keep_button = SFUiKit.button("Keep", &"check", "Keep the proposed drawings as breakdown keys (then edit them like any key).", func() -> void: keep_requested.emit(), &"SFChipButton")
	actions.add_child(keep_button)
	remove_button = SFUiKit.icon_button(&"trash", "Remove the proposed drawings: back to the plain inbetweens.", func() -> void: remove_requested.emit())
	actions.add_child(remove_button)
	SFUiKit.center_row(actions)
	problems_button = SFUiKit.button("", &"warn", "Problems the forces check found on the way (balance, strength, slipping feet). Click: go to the first one.", func() -> void: problems_requested.emit(), &"SFChipButton")
	problems_button.visible = false
	problems_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(problems_button)
	_warnings = SFUiKit.label("", &"SFDimLabel")
	_warnings.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warnings.add_theme_color_override(&"font_color", Color(1.0, 0.8, 0.3))
	box.add_child(_warnings)
	_slack_row = HBoxContainer.new()
	box.add_child(_slack_row)
	_slack_row.add_child(SFUiKit.label("Extra time", &"SFDimLabel"))
	var slacks: Array = []
	for s: Array in SLACKS:
		slacks.append([&"", s[1], s[2]])
	_slack_strip = SFUiKit.segmented(slacks, func(i: int) -> void: slack_changed.emit(SLACKS[i][0]))
	_slack_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slack_row.add_child(_slack_strip)
	SFUiKit.center_row(_slack_row)
	_arms_fold = SFUiKit.button("Arms", &"fold", "Which arm swings on the way.", Callable(), &"SFRowButton")
	_arms_fold.toggle_mode = true
	_arms_fold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_arms_fold)
	_arms = VBoxContainer.new()
	_arms.visible = false
	box.add_child(_arms)
	_arms_fold.toggled.connect(func(on: bool) -> void: _arms.visible = on)
	_left_strip = _arm_row("Left", true)
	_right_strip = _arm_row("Right", false)


func _arm_row(text: String, left: bool) -> PanelContainer:
	var row := HBoxContainer.new()
	_arms.add_child(row)
	var name_label: Label = SFUiKit.label(text, &"SFDimLabel")
	name_label.custom_minimum_size.x = SFUiKit.px(44)
	row.add_child(name_label)
	var items: Array = []
	for a: Array in ARMS:
		items.append([&"", a[1], a[2]])
	var strip: PanelContainer = SFUiKit.segmented(items, func(i: int) -> void: arm_changed.emit(left, ARMS[i][0]))
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(strip)
	SFUiKit.center_row(row)
	return strip


## How many problems the forces check (#106) found between the two keys; 0 hides the chip.
func show_problems(count: int) -> void:
	problems_button.visible = count > 0
	problems_button.text = "%d problem%s on the way" % [count, "" if count == 1 else "s"]


## Shows the state for the playhead's key: [param can] = there is a next key to walk to,
## [param travel] = its travel (or null), [param current] = the travel still fits the keys.
func show_travel(can: bool, travel: SFTravel, current: bool) -> void:
	fill_button.disabled = not can
	fill_button.text = "Fill the way" if travel == null else ("Fill again" if current else "Keys changed: fill again")
	keep_button.disabled = travel == null or not current or travel.proposed.is_empty()
	remove_button.disabled = travel == null
	var gait: StringName = travel.gait if travel != null else &""
	for i in GAITS.size():
		if GAITS[i][0] == gait:
			SFUiKit.select_segment(_gait_strip, i)
	if travel == null:
		_readout.text = "" if can else "no next key"
		_warnings.text = ""
		_warnings.visible = false
		_slack_row.visible = false
		SFUiKit.select_segment(_left_strip, 0)
		SFUiKit.select_segment(_right_strip, 0)
		return
	if travel.proposed.is_empty():
		_readout.text = "nothing filled"
	elif travel.used_gait == &"jump":
		_readout.text = "Jump · %.1f m/s in the air" % travel.speed
	else:
		_readout.text = "%s · %.1f m/s · %d step%s" % [String(travel.used_gait).capitalize(), travel.speed, travel.steps, "" if travel.steps == 1 else "s"]
	_warnings.text = "\n".join(travel.warnings)
	_warnings.visible = not travel.warnings.is_empty()
	_slack_row.visible = travel.used_gait == &"walk"
	SFUiKit.select_segment(_slack_strip, int(travel.slack))
	SFUiKit.select_segment(_left_strip, int(travel.left_arm))
	SFUiKit.select_segment(_right_strip, int(travel.right_arm))
