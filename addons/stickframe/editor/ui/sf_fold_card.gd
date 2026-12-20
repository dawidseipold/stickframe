@tool
class_name SFFoldCard
extends VBoxContainer
## A section that folds (#196, docs/EDITOR_UI.md): the same small capital title as
## [method SFUiKit.section], with a chevron, a short summary that stays readable while it is folded,
## and optional actions on the right. Click the title to open or fold it. Put the content into
## [member body].

signal toggled(open: bool)

var body: VBoxContainer
var _head_button: Button
var _summary: Label
var _actions: HBoxContainer
var _open: bool = true


## [param title] shows in capitals; [param open] is the starting state.
func _init(title: String = "", open: bool = true, tooltip: String = "") -> void:
	name = title.to_pascal_case() + "Card"
	add_theme_constant_override(&"separation", SFUiKit.px(10))
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(head)
	_head_button = Button.new()
	_head_button.name = "Head"
	_head_button.flat = true
	_head_button.text = title.to_upper()
	_head_button.theme_type_variation = &"SFFoldHead"
	_head_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_head_button.focus_mode = Control.FOCUS_NONE
	_head_button.tooltip_text = tooltip if tooltip != "" else ("Fold or open " + title.to_lower())
	_head_button.pressed.connect(func() -> void: set_open(not _open))
	head.add_child(_head_button)
	_summary = SFUiKit.label("", &"SFDimLabel")
	_summary.name = "Summary"
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_summary.mouse_filter = Control.MOUSE_FILTER_STOP
	_summary.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			set_open(not _open))
	head.add_child(_summary)
	_actions = HBoxContainer.new()
	head.add_child(_actions)
	SFUiKit.center_row(head)
	body = VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override(&"separation", SFUiKit.px(SFUiKit.style.gap))
	add_child(body)
	set_open(open)


func is_open() -> bool:
	return _open


func set_open(open: bool) -> void:
	var changed: bool = open != _open
	_open = open
	body.visible = open
	_head_button.icon = SFUiKit.icon(&"down" if open else &"fold", SFUiKit.px(SFUiKit.style.small_font_size + 2))
	if changed:
		toggled.emit(open)


## Text on the right of the title, e.g. "off" or "3 parts own". Shown open or folded.
func set_summary(text: String) -> void:
	_summary.text = text


func get_summary() -> String:
	return _summary.text


## Adds a control (an icon button, a switch) to the right end of the title row.
func add_action(control: Control) -> void:
	_actions.add_child(control)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
