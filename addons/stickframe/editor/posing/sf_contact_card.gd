@tool
class_name SFContactCard
extends PanelContainer
## One contact (#118, #124) in the Pose workspace, as one card: what it is (kind icon and name),
## how a hand holds it (an icon switch), which hands and feet it catches (the clickable figure) and,
## folded away, where it is (place, turn, size). Visual first, numbers last (docs/EDITOR_UI.md).

## A value of the contact changed (the workspace re-attaches hands and feet).
signal changed
signal remove_requested

const HOLDS: Array = [
	[&"hold_auto", "Auto", "Auto: a flat hand on planes, a grip on bars and points."],
	[&"hold_flat", "Flat", "Flat hand: the palm lies on it (a wall, a table)."],
	[&"hold_grip", "Grip", "Grip: the fist closes around it (a bar, a pipe, a handle)."],
]
const KIND_ICONS: Array[StringName] = [&"contact_point", &"contact_line", &"contact_plane"]
const KIND_NAMES: Array[String] = ["Point", "Line", "Plane"]

var contact: SFContact
var _hold_strip: PanelContainer
var _figure: SFPinFigure
var _placement: GridContainer
var _fold: Button


func _init(p_contact: SFContact = null) -> void:
	contact = p_contact
	theme_type_variation = &"SFWell"


func _ready() -> void:
	if contact == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	box.add_child(_build_header())
	box.add_child(SFUiKit.label("Hand hold", &"SFDimLabel"))
	box.add_child(_build_hold())
	box.add_child(SFUiKit.label("Catches", &"SFDimLabel"))
	box.add_child(_build_catches())
	box.add_child(_build_placement())


func _build_header() -> HBoxContainer:
	var head := HBoxContainer.new()
	var kind := TextureRect.new()
	kind.texture = SFUiKit.icon(KIND_ICONS[contact.kind])
	kind.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	kind.tooltip_text = KIND_NAMES[contact.kind]
	head.add_child(kind)
	var name_edit := LineEdit.new()
	name_edit.text = contact.label
	name_edit.flat = true
	name_edit.placeholder_text = KIND_NAMES[contact.kind]
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(t: String) -> void: contact.label = t)
	head.add_child(name_edit)
	head.add_child(SFUiKit.icon_button(&"trash", "Remove this contact.", func() -> void: remove_requested.emit()))
	return head


## How a hand holds it: three icon segments.
func _build_hold() -> Control:
	_hold_strip = SFUiKit.segmented(HOLDS, func(i: int) -> void:
		contact.hold = i as SFContact.Hold
		changed.emit())
	SFUiKit.select_segment(_hold_strip, contact.hold)
	_hold_strip.tooltip_text = "How a hand holds it. Feet always stand on it."
	return _hold_strip


## Which hands and feet it catches: the pin figure, a filled end catches.
func _build_catches() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_figure = SFPinFigure.new()
	_figure.tooltip_text = "Click a hand or foot: filled ones attach to this contact by themselves."
	for end: StringName in SFPinFigure.LAYOUT:
		_figure.set_pinned(end, contact.catches_end(end))
	_figure.pin_toggled.connect(func(end: StringName, on: bool) -> void:
		set_catches(contact, end, on)
		changed.emit())
	row.add_child(_figure)
	return row


## Where it is, folded away: Place and Turn (x y z) and its size.
func _build_placement() -> Control:
	var box := VBoxContainer.new()
	_fold = SFUiKit.button("Placement", &"fold", "Show where it is: place, turn and size.", Callable(), &"SFRowButton")
	_fold.toggle_mode = true
	_fold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_fold)
	_placement = GridContainer.new()
	_placement.columns = 4
	_placement.visible = false
	box.add_child(_placement)
	_fold.toggled.connect(func(on: bool) -> void: _placement.visible = on)
	var euler: Vector3 = contact.transform.basis.get_euler() * (180.0 / PI)
	_vector_row("Place", contact.transform.origin, 0.01, func(v: Vector3) -> void:
		contact.transform.origin = v
		changed.emit())
	_vector_row("Turn", euler, 1.0, func(v: Vector3) -> void:
		contact.transform.basis = Basis.from_euler(v * (PI / 180.0))
		changed.emit())
	if contact.kind != SFContact.Kind.POINT:
		_placement.add_child(SFUiKit.label("Size", &"SFDimLabel"))
		var axes: int = 1 if contact.kind == SFContact.Kind.LINE else 2
		for i in axes:
			var spin: SpinBox = _spin(0.05, contact.size[i], "Length (0 = endless)" if axes == 1 else ["Width", "Depth"][i] + " (0 = endless)")
			spin.min_value = 0.0
			spin.value_changed.connect(func(v: float) -> void:
				contact.size[i] = v
				changed.emit())
			_placement.add_child(spin)
		for _i in 3 - axes:
			_placement.add_child(Control.new())
	return box


func _vector_row(text: String, value: Vector3, step: float, on_change: Callable) -> void:
	_placement.add_child(SFUiKit.label(text, &"SFDimLabel"))
	var spins: Array[SpinBox] = []
	for i in 3:
		var spin: SpinBox = _spin(step, value[i], "XYZ"[i])
		spins.append(spin)
		_placement.add_child(spin)
	for spin in spins:
		spin.value_changed.connect(func(_v: float) -> void:
			on_change.call(Vector3(spins[0].value, spins[1].value, spins[2].value)))


func _spin(step: float, value: float, tip: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.step = step
	spin.allow_greater = true
	spin.allow_lesser = true
	spin.min_value = -1000.0
	spin.max_value = 1000.0
	spin.set_value_no_signal(value)
	spin.tooltip_text = tip
	spin.custom_minimum_size.x = SFUiKit.px(58)
	return spin


## Turns [param end] on or off in [param c]'s catch list (an empty list means all four).
static func set_catches(c: SFContact, end: StringName, on: bool) -> void:
	if c.catches.is_empty():
		for e: StringName in SFPinFigure.LAYOUT:
			c.catches.append(e)
	if on and not c.catches.has(end):
		c.catches.append(end)
	elif not on:
		c.catches.erase(end)
	if c.catches.size() == SFPinFigure.LAYOUT.size():
		c.catches.clear()
