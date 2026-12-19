@tool
class_name SFWeaponWorkspace
extends HBoxContainer
## The Weapon workspace (#10): the weapon creator. Draw the weapon (SFWeaponCanvas), set its
## handling, weight and balance, read its centre of mass, sweet spot and swing inertia, see it in a
## character's hand with the effort it costs to hold, and save it as an SFWeapon .tres.
## Editor-only (docs/CHARACTER_MODEL.md "Weapon creator").

## Ready-made weapons (the roster's), listed in the library.
const LIBRARY_DIR: String = "res://addons/stickframe/core/model/weapons"
const PRESET_DIR: String = "res://addons/stickframe/core/model/presets"
const HANDLING_NAMES: PackedStringArray = ["One-handed", "Two-handed", "Hand-and-a-half", "Fist-mounted"]
const HAND_NAMES: PackedStringArray = ["Right hand", "Left hand", "Both (dual wield)"]

@export var settings: SFWeaponCreatorSettings
@export var physics_tuning: SFPhysicsTuning
## Undo steps kept.
@export var undo_limit: int = 100
## Preview: how far the camera stands back from the character, in heights.
@export var preview_distance: float = 1.4
@export var preview_size: Vector2 = Vector2(300, 300)
## How long the test swing holds at the top before the arm drops back, seconds.
@export var swing_hold: float = 0.4

var _canvas: SFWeaponCanvas
var _weapon: SFWeapon
var _path: String = ""
var _undo: Array[SFWeapon] = []
var _redo: Array[SFWeapon] = []
var _props: Dictionary = {}

var _library: OptionButton
var _status: Label
var _id_edit: LineEdit
var _name_edit: LineEdit
var _handling: OptionButton
var _colour: ColorPickerButton
var _tool_buttons: Array[Button] = []
var _grip_limited: CheckBox
var _grip_min: SpinBox
var _grip_max: SpinBox
var _grip_reverse: CheckBox
var _snap_box: CheckBox
var _parts: ItemList
var _part_name: LineEdit
var _part_thickness: SpinBox
var _part_round: CheckBox
var _part_density: SpinBox
var _part_warning: Label
var _mass: SpinBox
var _density: SpinBox
var _balance: CheckBox
var _balance_slider: HSlider
var _readout: Label
var _stretch_list: ItemList
var _stretch_name: LineEdit
var _stretch_min: SpinBox
var _stretch_max: SpinBox
## Preview lengths of the stretch zones on the chosen character (#94): zone name → metres.
var _lengths: Dictionary[StringName, float] = {}
var _length_box: VBoxContainer
var _character: OptionButton
var _hand: OptionButton
var _turn: HSlider
var _preview_viewport: SubViewport
var _preview_camera: Camera3D
var _preview_stickman: SFStickman
var _effort: Label
var _swing_label: Label
## Test swing playing in the preview: {bone, time, t}.
var _swing_anim: Dictionary = {}
var _file_dialog: FileDialog
var _syncing: bool = false


func _ready() -> void:
	if settings == null:
		settings = SFWeaponCreatorSettings.new()
	if physics_tuning == null:
		physics_tuning = SFPhysicsTuning.new()
	_canvas = SFWeaponCanvas.new(settings)
	_canvas.name = "Canvas"
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.about_to_edit.connect(_push_undo)
	_canvas.edited.connect(_on_canvas_edited)
	_canvas.part_selected.connect(func(_i: int) -> void: _sync_part())
	_canvas.stretch_selected.connect(func(_i: int) -> void: _sync_stretch())
	add_child(_canvas)
	_build_panel()
	_load_library()
	_load_characters()
	new_weapon()


# --- Weapon ---------------------------------------------------------------------------------------

func get_weapon() -> SFWeapon:
	return _weapon


func get_drawing() -> SFWeaponCanvas:
	return _canvas


func get_props() -> Dictionary:
	return _props


## Starts an empty weapon with one part ready to draw.
func new_weapon() -> void:
	var w := SFWeapon.new()
	w.id = &"new_weapon"
	w.display_name = "New weapon"
	var part := SFWeaponPart.new()
	part.name = "Blade"
	part.thickness = settings.new_part_thickness
	w.parts = [part]
	_set_weapon(w, "")
	_status.text = "New weapon: Ctrl+click to draw the first outline."


## Opens a weapon file (upgraded to the current format).
func open_weapon(path: String) -> bool:
	var w: SFWeapon = SFData.load_resource(path) as SFWeapon
	if w == null:
		_status.text = "Could not open %s." % path
		return false
	# Edit a copy: the file only changes on Save.
	_set_weapon(w.duplicate(true) as SFWeapon, path)
	_status.text = "Opened %s." % path
	return true


## Bakes the mesh and mass and saves to [param path].
func save_weapon(path: String) -> Error:
	SFWeaponBuilder.bake(_weapon)
	var err: Error = SFData.save_resource(_weapon, path)
	if err == OK:
		_path = path
		_status.text = "Saved %s." % path
		_load_library()
	else:
		_status.text = "Could not save %s (%s)." % [path, error_string(err)]
	return err


func _set_weapon(w: SFWeapon, path: String) -> void:
	_weapon = w
	_path = path
	_undo.clear()
	_redo.clear()
	_canvas.weapon = w
	_recompute()
	_sync_all()
	_canvas.fit.call_deferred()
	_refresh_preview()


func _push_undo() -> void:
	_undo.append(_weapon.duplicate(true) as SFWeapon)
	if _undo.size() > undo_limit:
		_undo.pop_front()
	_redo.clear()


func undo() -> void:
	if _undo.is_empty():
		return
	_redo.append(_weapon.duplicate(true) as SFWeapon)
	_swap_to(_undo.pop_back())


func redo() -> void:
	if _redo.is_empty():
		return
	_undo.append(_weapon.duplicate(true) as SFWeapon)
	_swap_to(_redo.pop_back())


func _swap_to(w: SFWeapon) -> void:
	var part: int = _canvas.part_index
	_weapon = w
	_canvas.weapon = w
	_canvas.part_index = clampi(part, -1, w.parts.size() - 1)
	_recompute()
	_sync_all()
	_refresh_preview()


func _on_canvas_edited(shape: bool) -> void:
	if shape:
		_recompute()
	_sync_readout()
	_sync_part()
	if _canvas.tool == SFWeaponCanvas.Tool.STRETCH:
		_sync_stretch()
	_refresh_preview()


## Mass properties of the current drawing.
func _recompute() -> void:
	_props = SFWeaponBuilder.compute_mass(_weapon)
	_canvas.props = _props


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	var k: InputEventKey = event
	if k.ctrl_pressed and k.keycode == KEY_Z:
		redo() if k.shift_pressed else undo()
		accept_event()
	elif k.ctrl_pressed and k.keycode == KEY_Y:
		redo()
		accept_event()


# --- Panel ----------------------------------------------------------------------------------------

func _build_panel() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(250, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)

	_section(panel, "File")
	_library = OptionButton.new()
	_library.tooltip_text = "Open a weapon from the library (core/model/weapons)."
	_library.item_selected.connect(func(i: int) -> void:
		var path: String = _library.get_item_metadata(i)
		if not path.is_empty():
			open_weapon(path))
	panel.add_child(_library)
	var file_row := HBoxContainer.new()
	panel.add_child(file_row)
	_button(file_row, "New", "Start an empty weapon.", new_weapon)
	_button(file_row, "Open…", "Open an SFWeapon .tres.", _open_file_dialog.bind(false))
	_button(file_row, "Save", "Save (asks for a file the first time).", func() -> void:
		if _path.is_empty():
			_open_file_dialog(true)
		else:
			save_weapon(_path))
	_button(file_row, "Save as…", "Save to a new file.", _open_file_dialog.bind(true))
	var undo_row := HBoxContainer.new()
	panel.add_child(undo_row)
	_button(undo_row, "Undo", "Ctrl+Z", undo)
	_button(undo_row, "Redo", "Ctrl+Shift+Z", redo)
	_button(undo_row, "Fit view", "Frame the whole weapon.", func() -> void: _canvas.fit())
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_status)

	_section(panel, "Weapon")
	_id_edit = _line(panel, "Id", func(t: String) -> void: _weapon.id = StringName(t))
	_name_edit = _line(panel, "Name", func(t: String) -> void: _weapon.display_name = t)
	_handling = OptionButton.new()
	for n in HANDLING_NAMES:
		_handling.add_item(n)
	_handling.tooltip_text = "One-handed; two-handed (second hand at B); hand-and-a-half (B optional); fist-mounted (fixed to the forearm, no grip zone)."
	_handling.item_selected.connect(func(i: int) -> void:
		_push_undo()
		_weapon.handling = i as SFWeapon.Handling
		_canvas.queue_redraw()
		_sync_readout()
		_refresh_preview())
	panel.add_child(_handling)
	_colour = ColorPickerButton.new()
	_colour.text = "Colour"
	_colour.custom_minimum_size = Vector2(0, 24)
	_colour.color_changed.connect(func(c: Color) -> void:
		_weapon.colour = c
		_refresh_preview())
	panel.add_child(_colour)

	_section(panel, "Grip rules")
	_grip_limited = _check(panel, "Limit the wrist", "Stop the weapon's turn in the hand (in the drawing plane) at the range below. Off = free grip.", func(on: bool) -> void:
		_weapon.grip_limited = on
		_sync_grip_rules())
	_grip_min = _spin(panel, "Towards the little finger (°)", -180.0, 0.0, 0.5, func(v: float) -> void:
		_weapon.grip_turn_min = v
		_refresh_preview())
	_grip_max = _spin(panel, "Towards the thumb (°)", 0.0, 180.0, 0.5, func(v: float) -> void:
		_weapon.grip_turn_max = v
		_refresh_preview())
	_grip_reverse = _check(panel, "Reverse grip allowed", "The blade may also leave the little-finger side (ice-pick grip), with the same range.", func(on: bool) -> void:
		_weapon.grip_reverse = on
		_refresh_preview())

	_section(panel, "Tool")
	var tools := GridContainer.new()
	tools.columns = 3
	panel.add_child(tools)
	var group := ButtonGroup.new()
	for i in SFWeaponCanvas.TOOL_NAMES.size():
		var b := Button.new()
		b.text = SFWeaponCanvas.TOOL_NAMES[i]
		b.toggle_mode = true
		b.button_group = group
		b.tooltip_text = SFWeaponCanvas.TOOL_HINTS[i]
		b.pressed.connect(set_tool.bind(i))
		tools.add_child(b)
		_tool_buttons.append(b)
	_snap_box = CheckBox.new()
	_snap_box.text = "Pixel snap (%.1f cm)" % (settings.snap_size * 100.0)
	_snap_box.tooltip_text = "Points land on a grid. One game pixel is about %.1f cm." % (settings.game_pixel * 100.0)
	_snap_box.button_pressed = settings.snap_enabled
	_snap_box.toggled.connect(func(on: bool) -> void: _canvas.snap = on)
	panel.add_child(_snap_box)

	_section(panel, "Parts")
	_parts = ItemList.new()
	_parts.custom_minimum_size = Vector2(0, 90)
	_parts.item_selected.connect(func(i: int) -> void: _canvas.part_index = i)
	panel.add_child(_parts)
	var parts_row := HBoxContainer.new()
	panel.add_child(parts_row)
	_button(parts_row, "Add", "New empty part: Ctrl+click in the drawing to place its corners.", add_part.bind(false))
	_button(parts_row, "Add box", "New rectangle at the grip, to reshape.", add_part.bind(true))
	_button(parts_row, "Copy", "Duplicate the selected part.", duplicate_part)
	_button(parts_row, "Delete", "Delete the selected part.", delete_part)
	var parts_row2 := HBoxContainer.new()
	panel.add_child(parts_row2)
	_button(parts_row2, "Mirror", "Make the part symmetric about the handle line (keeps the half above it).", mirror_part)
	_button(parts_row2, "Up", "Draw later (on top).", move_part.bind(1))
	_button(parts_row2, "Down", "Draw earlier.", move_part.bind(-1))
	_part_name = _line(panel, "Part name", func(t: String) -> void:
		var p: SFWeaponPart = _part()
		if p != null:
			p.name = t
			_parts.set_item_text(_canvas.part_index, t))
	_part_round = CheckBox.new()
	_part_round.text = "Round (shaft, handle)"
	_part_round.tooltip_text = "Every slice is a circle as wide as the outline there; thickness is not used."
	_part_round.toggled.connect(func(on: bool) -> void:
		var p: SFWeaponPart = _part()
		if p != null and not _syncing:
			_push_undo()
			p.round = on
			_after_shape_change())
	panel.add_child(_part_round)
	_part_thickness = _spin(panel, "Thickness (cm)", 0.1, 50.0, 0.1, func(v: float) -> void:
		var p: SFWeaponPart = _part()
		if p != null:
			p.thickness = v / 100.0
			_after_shape_change())
	_part_density = _spin(panel, "Density ×", 0.0, 10.0, 0.05, func(v: float) -> void:
		var p: SFWeaponPart = _part()
		if p != null:
			p.density_scale = v
			_after_shape_change())
	_part_warning = Label.new()
	_part_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_part_warning.add_theme_color_override(&"font_color", settings.part_invalid)
	panel.add_child(_part_warning)

	_section(panel, "Stretch zones")
	_stretch_list = ItemList.new()
	_stretch_list.custom_minimum_size = Vector2(0, 60)
	_stretch_list.tooltip_text = "Stretches of the weapon whose length characters and keys may change (Stretch tool). Only the zone stretches; the rest moves with it, away from grip A."
	_stretch_list.item_selected.connect(func(i: int) -> void: _canvas.stretch_index = i)
	panel.add_child(_stretch_list)
	_stretch_name = _line(panel, "Zone name", func(t: String) -> void:
		var z: SFWeaponStretch = _stretch()
		if z != null:
			z.name = t
			_stretch_list.set_item_text(_canvas.stretch_index, t)
			_canvas.queue_redraw())
	_stretch_min = _spin(panel, "Shortest (cm)", 0.0, 1000.0, 0.5, func(v: float) -> void:
		var z: SFWeaponStretch = _stretch()
		if z != null:
			z.min_length = v / 100.0
			_after_stretch_change())
	_stretch_max = _spin(panel, "Longest (cm)", 0.0, 1000.0, 0.5, func(v: float) -> void:
		var z: SFWeaponStretch = _stretch()
		if z != null:
			z.max_length = v / 100.0
			_after_stretch_change())
	_button(panel, "Delete zone", "Remove the selected stretch zone (the drawing stays).", delete_stretch)

	_section(panel, "Weight")
	_mass = _spin(panel, "Total weight (kg, 0 = from density)", 0.0, 200.0, 0.1, func(v: float) -> void:
		_weapon.mass = v
		_after_shape_change())
	_density = _spin(panel, "Material density (kg/m³)", 1.0, 20000.0, 10.0, func(v: float) -> void:
		_weapon.density = v
		_after_shape_change())
	_balance = CheckBox.new()
	_balance.text = "Balance point"
	_balance.tooltip_text = "Shift the centre of mass along the weapon (heavier head or counterweight pommel). Drag it with the Balance tool."
	_balance.toggled.connect(func(on: bool) -> void:
		if _syncing:
			return
		_push_undo()
		_weapon.balance_enabled = on
		if on and is_zero_approx(_weapon.balance_point):
			_weapon.balance_point = (_props.get(&"centre_of_mass", Vector3.ZERO) as Vector3).x
		_after_shape_change())
	panel.add_child(_balance)
	_balance_slider = HSlider.new()
	_balance_slider.step = 0.005
	_balance_slider.value_changed.connect(func(v: float) -> void:
		if _syncing:
			return
		_weapon.balance_point = v
		_after_shape_change())
	panel.add_child(_balance_slider)
	var paint_row := HBoxContainer.new()
	panel.add_child(paint_row)
	var radius := SpinBox.new()
	radius.min_value = 0.5
	radius.max_value = 50.0
	radius.step = 0.5
	radius.value = settings.brush_radius * 100.0
	radius.suffix = "cm"
	radius.tooltip_text = "Density brush radius."
	radius.value_changed.connect(func(v: float) -> void: _canvas.brush_radius = v / 100.0)
	paint_row.add_child(radius)
	var strength := SpinBox.new()
	strength.min_value = 0.05
	strength.max_value = 5.0
	strength.step = 0.05
	strength.value = settings.brush_strength
	strength.tooltip_text = "Density brush strength per dab (Shift while painting = lighter)."
	strength.value_changed.connect(func(v: float) -> void: _canvas.brush_strength = v)
	paint_row.add_child(strength)
	_button(paint_row, "Clear paint", "Remove all density paint.", func() -> void:
		if _weapon.density_paint.is_empty():
			return
		_push_undo()
		_weapon.density_paint = PackedVector4Array()
		_after_shape_change())
	_readout = Label.new()
	_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_readout)

	# Preview column between the drawing and the panel.
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(preview_size.x, 0)
	add_child(column)
	move_child(column, scroll.get_index())
	panel = column
	_section(panel, "In the hand")
	_character = OptionButton.new()
	_character.tooltip_text = "Character to try the weapon on."
	_character.item_selected.connect(func(_i: int) -> void:
		_load_character_lengths()
		_refresh_preview())
	panel.add_child(_character)
	_hand = OptionButton.new()
	for n in HAND_NAMES:
		_hand.add_item(n)
	_hand.item_selected.connect(func(_i: int) -> void:
		_load_character_lengths()
		_refresh_preview())
	panel.add_child(_hand)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.custom_minimum_size = preview_size
	panel.add_child(container)
	_preview_viewport = SubViewport.new()
	_preview_viewport.own_world_3d = true
	_preview_viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(_preview_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = settings.background
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.45
	_preview_viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(35.0), 0.0)
	sun.light_energy = 0.9
	_preview_viewport.add_child(sun)
	_preview_camera = Camera3D.new()
	_preview_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_preview_viewport.add_child(_preview_camera)
	_preview_stickman = SFStickman.new()
	_preview_viewport.add_child(_preview_stickman)
	_turn = HSlider.new()
	_turn.min_value = -180.0
	_turn.max_value = 180.0
	_turn.step = 5.0
	_turn.tooltip_text = "Turn the character (0 = seen from the right side, like the drawing)."
	_turn.value_changed.connect(func(_v: float) -> void: _place_preview_camera())
	panel.add_child(_turn)
	_length_box = VBoxContainer.new()
	panel.add_child(_length_box)
	_effort = Label.new()
	_effort.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_effort)
	_swing_label = Label.new()
	_swing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_swing_label)
	_button(panel, "Test swing", "Swing the arm with the weapon from hanging down to straight up at full strength, in real time.", play_test_swing)
	_button(panel, "Give to this character", "Put the saved weapon in the chosen hand(s) of the character preset, with the lengths set above, and save the preset. The Pose workspace then poses with it.", give_to_character)


func _section(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override(&"font_color", Color(0.7, 0.8, 1.0))
	parent.add_child(l)


func _button(parent: Control, text: String, tooltip: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _line(parent: Control, text: String, on_change: Callable) -> LineEdit:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(80, 0)
	row.add_child(l)
	var e := LineEdit.new()
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_changed.connect(func(t: String) -> void:
		if not _syncing:
			on_change.call(t))
	row.add_child(e)
	return e


func _check(parent: Control, text: String, tooltip: String, on_change: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.tooltip_text = tooltip
	c.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			_push_undo()
			on_change.call(on)
			_refresh_preview())
	parent.add_child(c)
	return c


func _spin(parent: Control, text: String, from: float, to: float, step: float, on_change: Callable) -> SpinBox:
	var l := Label.new()
	l.text = text
	parent.add_child(l)
	var s := SpinBox.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			_push_undo()
			on_change.call(v))
	parent.add_child(s)
	return s


func set_tool(tool: SFWeaponCanvas.Tool) -> void:
	_canvas.tool = tool
	for i in _tool_buttons.size():
		_tool_buttons[i].set_pressed_no_signal(i == tool)


# --- Parts ----------------------------------------------------------------------------------------

func _part() -> SFWeaponPart:
	var i: int = _canvas.part_index
	return _weapon.parts[i] if i >= 0 and i < _weapon.parts.size() else null


## Adds a part (a box at grip A, or an empty one to draw) and selects it.
func add_part(as_box: bool) -> void:
	_push_undo()
	var p := SFWeaponPart.new()
	p.name = "Part %d" % (_weapon.parts.size() + 1)
	p.thickness = settings.new_part_thickness
	if as_box:
		var c := Vector2(_weapon.grip_a.x, _weapon.grip_a.y)
		var h: Vector2 = settings.new_rect_half_size
		p.outline = PackedVector2Array([c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + h, c + Vector2(-h.x, h.y)])
	_weapon.parts.append(p)
	_canvas.part_index = _weapon.parts.size() - 1
	set_tool(SFWeaponCanvas.Tool.SHAPE)
	_after_shape_change()


func duplicate_part() -> void:
	var p: SFWeaponPart = _part()
	if p == null:
		return
	_push_undo()
	var copy: SFWeaponPart = p.duplicate(true) as SFWeaponPart
	copy.name = p.name + " copy"
	_weapon.parts.insert(_canvas.part_index + 1, copy)
	_canvas.part_index += 1
	_after_shape_change()


func delete_part() -> void:
	if _part() == null:
		return
	_push_undo()
	_weapon.parts.remove_at(_canvas.part_index)
	_canvas.part_index = mini(_canvas.part_index, _weapon.parts.size() - 1)
	_after_shape_change()


func move_part(by: int) -> void:
	var i: int = _canvas.part_index
	var j: int = i + by
	if _part() == null or j < 0 or j >= _weapon.parts.size():
		return
	_push_undo()
	var p: SFWeaponPart = _weapon.parts[i]
	_weapon.parts[i] = _weapon.parts[j]
	_weapon.parts[j] = p
	_canvas.part_index = j
	_after_shape_change()


## Makes the selected part symmetric about the handle line (Y = grip A's Y): the corners on or above
## the line are kept, in order, and mirrored below it.
func mirror_part() -> void:
	var p: SFWeaponPart = _part()
	if p == null or p.outline.size() < 2:
		return
	var line: float = _weapon.grip_a.y
	var upper := PackedVector2Array()
	for v in p.outline:
		if v.y >= line - 1e-6:
			upper.append(v)
	if upper.size() < 2:
		return
	_push_undo()
	var out: PackedVector2Array = upper.duplicate()
	for i in range(upper.size() - 1, -1, -1):
		var v: Vector2 = upper[i]
		if absf(v.y - line) > 1e-6:
			out.append(Vector2(v.x, 2.0 * line - v.y))
	p.outline = out
	_after_shape_change()


func _after_shape_change() -> void:
	_recompute()
	_canvas.queue_redraw()
	_sync_all()
	_refresh_preview()


# --- Sync -----------------------------------------------------------------------------------------

func _sync_all() -> void:
	_syncing = true
	_id_edit.text = String(_weapon.id)
	_name_edit.text = _weapon.display_name
	_handling.select(_weapon.handling)
	_colour.color = _weapon.colour
	_mass.value = _weapon.mass
	_density.value = _weapon.density
	_balance.button_pressed = _weapon.balance_enabled
	_grip_limited.button_pressed = _weapon.grip_limited
	_grip_min.value = _weapon.grip_turn_min
	_grip_max.value = _weapon.grip_turn_max
	_grip_reverse.button_pressed = _weapon.grip_reverse
	_parts.clear()
	for p in _weapon.parts:
		_parts.add_item(p.name)
	_syncing = false
	set_tool(_canvas.tool)
	_sync_grip_rules()
	_sync_part()
	_sync_stretch()
	_sync_readout()


## The stretch zone list, the selected zone's fields and the length sliders of the preview.
func _sync_stretch() -> void:
	if _stretch_list == null or _weapon == null:
		return
	_syncing = true
	_stretch_list.clear()
	for z in _weapon.stretches:
		_stretch_list.add_item(z.name)
	var z: SFWeaponStretch = _stretch()
	if z != null:
		_stretch_list.select(_canvas.stretch_index)
	_stretch_name.text = z.name if z != null else ""
	_stretch_name.editable = z != null
	_stretch_min.value = z.min_length * 100.0 if z != null else 0.0
	_stretch_max.value = z.max_length * 100.0 if z != null else 0.0
	_stretch_min.editable = z != null
	_stretch_max.editable = z != null
	_syncing = false
	_build_length_sliders()


## One slider per zone in the preview column: its length on the chosen character.
func _build_length_sliders() -> void:
	for c in _length_box.get_children():
		_length_box.remove_child(c)
		c.queue_free()
	if _weapon.stretches.is_empty():
		return
	var title := Label.new()
	title.text = "Lengths on this character"
	_length_box.add_child(title)
	for z in _weapon.stretches:
		var zone_name := StringName(z.name)
		var label := Label.new()
		_length_box.add_child(label)
		var slider := HSlider.new()
		slider.min_value = minf(z.min_length, z.max_length)
		slider.max_value = maxf(maxf(z.min_length, z.max_length), slider.min_value + 0.001)
		slider.step = 0.005
		slider.value = get_length(zone_name)
		slider.tooltip_text = "Length of \"%s\" on this character (drawn: %.2f m). \"Give to this character\" saves it." % [z.name, z.get_rest_length()]
		var show := func(v: float) -> void: label.text = "%s: %.2f m" % [z.name, v]
		show.call(slider.value)
		slider.value_changed.connect(func(v: float) -> void:
			show.call(v)
			if not _syncing:
				set_length(zone_name, v))
		_length_box.add_child(slider)


## Length of zone [param zone_name] the preview gives the weapon (the drawn one unless changed).
func get_length(zone_name: StringName) -> float:
	var z: SFWeaponStretch = _weapon.get_stretch(zone_name)
	if z == null:
		return 0.0
	return z.clamp_length(_lengths.get(zone_name, z.get_rest_length()))


## Sets the preview length of zone [param zone_name] on the chosen character.
func set_length(zone_name: StringName, length: float) -> void:
	var z: SFWeaponStretch = _weapon.get_stretch(zone_name)
	if z == null:
		return
	_lengths[zone_name] = z.clamp_length(length)
	_refresh_preview()


## Starts the length sliders from the preset's lengths when it already holds this weapon.
func _load_character_lengths() -> void:
	_lengths.clear()
	var preset: SFCharacter = ResourceLoader.load(_preset_path()) as SFCharacter if not _preset_path().is_empty() else null
	if preset != null and _weapon != null:
		var held: SFWeapon = preset.left_hand if _hand.selected == 1 else preset.right_hand
		if held != null and held.id == _weapon.id:
			_lengths.assign(preset.left_hand_lengths if _hand.selected == 1 else preset.right_hand_lengths)
	if _length_box != null:
		_build_length_sliders()


func _stretch() -> SFWeaponStretch:
	var i: int = _canvas.stretch_index
	return _weapon.stretches[i] if i >= 0 and i < _weapon.stretches.size() else null


func delete_stretch() -> void:
	var i: int = _canvas.stretch_index
	if i < 0 or i >= _weapon.stretches.size():
		return
	_push_undo()
	var zones: Array[SFWeaponStretch] = _weapon.stretches.duplicate()
	zones.remove_at(i)
	_weapon.stretches = zones
	_canvas.stretch_index = mini(i, zones.size() - 1)
	_after_stretch_change()


func _after_stretch_change() -> void:
	_canvas.queue_redraw()
	_sync_stretch()
	_refresh_preview()


func _sync_grip_rules() -> void:
	var on: bool = _weapon.grip_limited and not _weapon.is_fist_mounted()
	_grip_min.editable = on
	_grip_max.editable = on
	_grip_reverse.disabled = not on


func _sync_part() -> void:
	_syncing = true
	var p: SFWeaponPart = _part()
	if p != null and _canvas.part_index < _parts.item_count:
		_parts.select(_canvas.part_index)
	_part_name.text = p.name if p != null else ""
	_part_thickness.value = p.thickness * 100.0 if p != null else 0.0
	_part_round.button_pressed = p.round if p != null else false
	_part_thickness.editable = p != null and not p.round
	_part_density.value = p.density_scale if p != null else 1.0
	var warnings: PackedStringArray = []
	for q in _weapon.parts:
		if q.outline.size() >= 3 and not q.is_valid():
			warnings.append("\"%s\": the outline crosses itself; it is left out until fixed." % q.name)
		elif q.outline.size() in [1, 2]:
			warnings.append("\"%s\": needs three corners or more." % q.name)
		elif q.is_valid() and not q.round and q.thickness < settings.game_pixel:
			warnings.append("\"%s\" is thinner than one game pixel (%.1f cm): fine from the side, but invisible edge-on." % [q.name, settings.game_pixel * 100.0])
	_part_warning.text = "\n".join(warnings)
	_syncing = false


func _sync_readout() -> void:
	_syncing = true
	var range_x: Vector2 = _weapon.get_length_range()
	_balance_slider.min_value = range_x.x
	_balance_slider.max_value = maxf(range_x.y, range_x.x + 0.01)
	_balance_slider.value = _weapon.balance_point
	_balance_slider.editable = _weapon.balance_enabled
	_syncing = false
	var lines: PackedStringArray = []
	var m: float = _props.get(&"mass", 0.0)
	if m <= 0.0:
		_readout.text = "Draw a part to see its weight."
		return
	var grip: Vector3 = _weapon.grip_a
	var com: Vector3 = _props[&"centre_of_mass"]
	var izz: float = (_props[&"inertia"] as Basis).z.z
	lines.append("Weight %.2f kg (%s), volume %.2f l" % [m, "set" if _weapon.mass > 0.0 else "from density", float(_props[&"volume"]) * 1000.0])
	lines.append("Length %.2f m" % (range_x.y - range_x.x))
	lines.append("Centre of mass %.1f cm from grip A" % (com.distance_to(grip) * 100.0))
	if _weapon.balance_enabled and absf(com.x - _weapon.balance_point) > 0.005:
		lines.append("Balance point out of reach: stopped at %.1f cm" % (com.x * 100.0))
	var s: Vector3 = _props[&"sweet_spot"]
	if not s.is_zero_approx():
		var inside: bool = s.x <= range_x.y + 1e-3 and s.x >= range_x.x - 1e-3
		lines.append("Sweet spot %.1f cm from grip A%s" % [s.distance_to(grip) * 100.0, "" if inside else " (past the end: no jolt-free spot)"])
	var swing: float = izz + m * Vector2(com.x - grip.x, com.y - grip.y).length_squared()
	lines.append("Swing inertia about grip A %.3f kg·m² (about its centre %.3f)" % [swing, izz])
	_readout.text = "\n".join(lines)


# --- Preview --------------------------------------------------------------------------------------

func _load_library() -> void:
	_library.clear()
	_library.add_item("Library…")
	_library.set_item_metadata(0, "")
	var dir := DirAccess.open(LIBRARY_DIR)
	if dir == null:
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for f in files:
		if f.ends_with(".tres"):
			_library.add_item(f.get_basename().capitalize())
			_library.set_item_metadata(_library.item_count - 1, LIBRARY_DIR.path_join(f))


func _load_characters() -> void:
	_character.clear()
	var dir := DirAccess.open(PRESET_DIR)
	if dir == null:
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for f in files:
		if f.ends_with(".tres"):
			_character.add_item(f.get_basename().capitalize())
			_character.set_item_metadata(_character.item_count - 1, PRESET_DIR.path_join(f))


## The preset the preview uses (loaded, not the copy shown).
func _preset_path() -> String:
	return _character.get_item_metadata(_character.selected) if _character.selected >= 0 else ""


## Shows the weapon in the chosen hand(s) of the chosen character.
func _refresh_preview() -> void:
	if _preview_stickman == null or _weapon == null:
		return
	var path: String = _preset_path()
	if path.is_empty():
		return
	var preset: SFCharacter = ResourceLoader.load(path) as SFCharacter
	if preset == null:
		return
	var character: SFCharacter = preset.duplicate() as SFCharacter
	var preview: SFWeapon = _weapon.duplicate(true) as SFWeapon
	preview.computed_mass = _props.get(&"mass", 0.0)
	preview.centre_of_mass = _props.get(&"centre_of_mass", Vector3.ZERO)
	var hand: int = _hand.selected
	character.right_hand = preview if hand != 1 else null
	character.left_hand = preview if hand != 0 else null
	character.right_hand_lengths = _lengths.duplicate()
	character.left_hand_lengths = _lengths.duplicate()
	if hand == 1:
		# Left hand only: the right hand keeps whatever the body holds.
		character.right_hand = null
	_preview_stickman.character = character
	_preview_stickman.rebuild_now()
	_place_preview_camera()
	_update_effort(character)


func _place_preview_camera() -> void:
	var model: Node3D = _preview_stickman.get_model()
	var h: float = model.get_meta(&"height", 1.8) if model != null else 1.8
	var turn: float = deg_to_rad(_turn.value)
	var dir := Vector3(sin(turn), 0.0, cos(turn))
	var centre := Vector3(0.0, h * 0.55, 0.0)
	_preview_camera.size = h * preview_distance
	_preview_camera.look_at_from_position(centre + dir * 4.0, centre, Vector3.UP)


## Joint efforts holding the weapon in the body's rest pose (arms down, weapon level).
func _update_effort(character: SFCharacter) -> void:
	var model: Node3D = _preview_stickman.get_model()
	if model == null:
		_effort.text = ""
		return
	var rig: SFPoseRig = SFPoseRig.for_model(model, character.body)
	if rig == null:
		_effort.text = ""
		return
	var grips := SFGripRig.new(rig, model)
	if _weapon.uses_second_hand() and grips.can_support(&"RightHand") and _hand.selected != 1:
		grips.set_support(&"RightHand", true)
	var statics := SFPoseStatics.new(rig, grips, model, character.body, physics_tuning)
	var loads: Dictionary = statics.get_joint_loads()
	var keys: Array = loads.keys()
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return loads[a][&"effort"] > loads[b][&"effort"])
	var lines: PackedStringArray = ["Held at rest, weapon level%s (gravity %.1f×):" % [", both hands" if grips.is_supported(&"RightHand") else "", physics_tuning.gravity_scale]]
	for i in mini(3, keys.size()):
		var j: StringName = keys[i]
		lines.append("%s: %.0f N·m, %d%% of strength" % [String(j).capitalize(), loads[j][&"torque"], roundi(loads[j][&"effort"] * 100.0)])
	_effort.text = "\n".join(lines)
	_update_swing(character)


## Swing times at full strength for the current weapon and character.
func _update_swing(character: SFCharacter) -> void:
	var w: SFWeapon = _preview_weapon()
	if w == null or w.computed_mass <= 0.0:
		_swing_label.text = ""
		return
	var swing := SFWeaponSwing.new(physics_tuning, character.body)
	var arm: Dictionary = swing.arm(w, PI)
	var wrist: Dictionary = swing.wrist(w, PI / 2.0)
	var size: Vector2 = w.get_length_range()
	var held: String = "On this character: %.2f kg, %.2f m long\n" % [w.computed_mass, size.y - size.x] if not _lengths.is_empty() else ""
	_swing_label.text = held + "Test swing, full strength:\nArm 180°: %.2f s, tip up to %.0f m/s\nWrist 90°: %.2f s, tip up to %.0f m/s" % [arm[&"time"], arm[&"peak_speed"], wrist[&"time"], wrist[&"peak_speed"]]


## The weapon as the preview holds it (with the current mass properties).
func _preview_weapon() -> SFWeapon:
	var c: SFCharacter = _preview_stickman.character if _preview_stickman != null else null
	if c == null:
		return null
	var w: SFWeapon = c.right_hand if c.right_hand != null else c.left_hand
	return SFWeaponBuilder.stretched(w, c.right_hand_lengths if c.right_hand != null else c.left_hand_lengths)


## Plays the arm swing in the preview: straight arm from hanging to overhead, forward.
func play_test_swing() -> void:
	var c: SFCharacter = _preview_stickman.character
	var w: SFWeapon = _preview_weapon()
	if c == null or w == null:
		return
	var time: float = SFWeaponSwing.new(physics_tuning, c.body).arm(w, PI)[&"time"]
	_swing_anim = {&"bone": &"LeftUpperArm" if c.right_hand == null else &"RightUpperArm", &"time": time, &"t": 0.0}


func _process(delta: float) -> void:
	if _swing_anim.is_empty():
		return
	var skeleton: Skeleton3D = _preview_stickman.get_skeleton()
	var idx: int = skeleton.find_bone(_swing_anim[&"bone"]) if skeleton != null else -1
	if idx < 0:
		_swing_anim = {}
		return
	_swing_anim[&"t"] += delta
	var t: float = _swing_anim[&"t"]
	var time: float = _swing_anim[&"time"]
	# Swing, hold the top for a moment, then back to rest.
	var angle: float = SFWeaponSwing.angle_at(t, time, PI)
	if t > time + swing_hold:
		skeleton.set_bone_pose_rotation(idx, Quaternion.IDENTITY)
		_swing_anim = {}
		return
	skeleton.set_bone_pose_rotation(idx, Quaternion(Vector3.BACK, angle))


## Puts the saved weapon in the chosen hand(s) of the chosen preset and saves the preset.
func give_to_character() -> Error:
	if _path.is_empty():
		_status.text = "Save the weapon first."
		return ERR_UNCONFIGURED
	var path: String = _preset_path()
	var preset: SFCharacter = ResourceLoader.load(path) as SFCharacter
	var saved: SFWeapon = ResourceLoader.load(_path, "", ResourceLoader.CACHE_MODE_REPLACE) as SFWeapon
	if preset == null or saved == null:
		_status.text = "Could not load the character or the weapon."
		return ERR_CANT_OPEN
	var hand: int = _hand.selected
	if hand != 1:
		preset.right_hand = saved
		preset.right_hand_lengths = _saved_lengths(saved)
	if hand != 0:
		preset.left_hand = saved
		preset.left_hand_lengths = _saved_lengths(saved)
	var err: Error = SFData.save_resource(preset, path)
	_status.text = ("%s now holds %s." % [preset.display_name, saved.display_name]) if err == OK else "Could not save %s (%s)." % [path, error_string(err)]
	return err


## The preview lengths that differ from the drawing, for zones [param weapon] has.
func _saved_lengths(weapon: SFWeapon) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for zone_name: StringName in _lengths:
		var z: SFWeaponStretch = weapon.get_stretch(zone_name)
		if z != null and not is_equal_approx(z.clamp_length(_lengths[zone_name]), z.get_rest_length()):
			out[zone_name] = z.clamp_length(_lengths[zone_name])
	return out


# --- Files ----------------------------------------------------------------------------------------

func _open_file_dialog(saving: bool) -> void:
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.access = FileDialog.ACCESS_RESOURCES
		_file_dialog.filters = PackedStringArray(["*.tres ; SFWeapon"])
		_file_dialog.file_selected.connect(func(path: String) -> void:
			if _file_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
				save_weapon(path)
			else:
				open_weapon(path))
		add_child(_file_dialog)
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.title = "Save weapon" if saving else "Open weapon"
	if saving:
		_file_dialog.current_dir = LIBRARY_DIR
		_file_dialog.current_file = String(_weapon.id) + ".tres"
	_file_dialog.popup_centered_ratio(0.6)
