@tool
class_name SFStickEffectsPanel
extends PanelContainer
## The Simple workspace's Effects window (#228): a panel docked right of the stage. Click an
## effect to put it on the playhead's frame; the effects of the clip are listed below; the picked
## one shows a small card: when it starts and how long it lasts, what it hangs from, how it aims,
## its colour, size and seed.

var workspace: SFSimpleWorkspace

var _list: ItemList
var _tabs: PanelContainer
var _tiles: VBoxContainer
var _tab: int = 0
var _card: VBoxContainer
var _start: SpinBox
var _length: SpinBox
var _anchor: OptionButton
var _origin: OptionButton
var _pick_spot: Button
var _aim: PanelContainer
var _angle: HSlider
var _turn: HSlider
var _reach: HSlider
var _amount: HSlider
## Typed place: X (forward), Y (up, shown positive), Z (to the viewer), clip pixels.
var _place: Array[SpinBox] = []
var _path_label: Label
var _own_color: CheckBox
var _color: ColorPickerButton
var _size: HSlider
var _seed: SpinBox
var _all_settings: Button
var _filling: bool = false


func _ready() -> void:
	theme_type_variation = &"SFPanel"
	custom_minimum_size.x = SFUiKit.px(SFUiKit.style.inspector_width)
	var scroll: ScrollContainer = SFUiKit.vscroll()
	add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", SFUiKit.px(8))
	scroll.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(SFUiKit.label("Effects", &"SFSectionLabel"))
	head.add_child(SFUiKit.spacer())
	head.add_child(SFUiKit.icon_button(&"fold", "Close the Effects window (E)", func() -> void: workspace.show_effects(false)))
	col.add_child(head)
	# Trails, smears, sparks and skills each have their own tab (Dawid 2026-12-21).
	var tabs: Array = []
	for t: Array in SFStickEffect.TABS:
		tabs.append([&"", t[0], "Effects: " + t[0]])
	_tabs = SFUiKit.segmented(tabs, func(i: int) -> void: _show_tab(i))
	col.add_child(_tabs)
	col.add_child(SFUiKit.label("Click one to add it on this frame.", &"SFDimLabel"))
	_tiles = VBoxContainer.new()
	_tiles.add_theme_constant_override(&"separation", SFUiKit.px(6))
	col.add_child(_tiles)
	_show_tab(0)

	col.add_child(SFUiKit.label("On this clip", &"SFSectionLabel"))
	_list = ItemList.new()
	_list.custom_minimum_size.y = SFUiKit.px(110)
	_list.item_selected.connect(func(i: int) -> void: workspace.select_effect(i))
	col.add_child(_list)

	_card = VBoxContainer.new()
	_card.add_theme_constant_override(&"separation", SFUiKit.px(6))
	col.add_child(_card)
	_start = _spin(_card, "Starts on frame", 0, 100000, func(v: float) -> void: _edit(func(e: SFStickEffect) -> void: e.frame = int(v)))
	_length = _spin(_card, "Lasts (frames, 0 = to the end)", 0, 100000, func(v: float) -> void: _edit(func(e: SFStickEffect) -> void: e.length = int(v)))
	var anchor_row := HBoxContainer.new()
	anchor_row.add_child(SFUiKit.label("Hangs from"))
	_anchor = OptionButton.new()
	_anchor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anchor.add_item("Weapon tip", SFStickEffect.WEAPON_TIP)
	for i in SFStickRig.COUNT:
		_anchor.add_item(SFStickRig.NAMES[i], i)
	_anchor.item_selected.connect(func(i: int) -> void: _edit(func(e: SFStickEffect) -> void: e.anchor = _anchor.get_item_id(i)))
	anchor_row.add_child(_anchor)
	_card.add_child(anchor_row)
	var origin_row := HBoxContainer.new()
	origin_row.add_child(SFUiKit.label("Starts"))
	_origin = OptionButton.new()
	_origin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_origin.add_item("As the effect does", SFStickEffect.Origin.DEFAULT)
	_origin.add_item("At the point", SFStickEffect.Origin.POINT)
	_origin.add_item("On the ground below it", SFStickEffect.Origin.GROUND)
	_origin.add_item("At a spot on the stage", SFStickEffect.Origin.SPOT)
	_origin.tooltip_text = "Where it starts: at the point it hangs from (in the air too), on the ground below it, or at a spot you click on the stage"
	_origin.item_selected.connect(func(i: int) -> void:
		var o: int = _origin.get_item_id(i)
		_edit(func(e: SFStickEffect) -> void:
			if o == SFStickEffect.Origin.SPOT and e.origin != SFStickEffect.Origin.SPOT:
				e.spot = SFStickEffect.start_point(workspace.clip, e)
			e.origin = o as SFStickEffect.Origin)
		if o == SFStickEffect.Origin.SPOT:
			workspace.pick_effect_spot())
	origin_row.add_child(_origin)
	_pick_spot = SFUiKit.icon_button(&"pin", "Click on the stage to put the start there", func() -> void: workspace.pick_effect_spot())
	origin_row.add_child(_pick_spot)
	_card.add_child(origin_row)
	_aim = SFUiKit.segmented([
		[&"", "Follows motion", "Aims where the point it hangs from moves"],
		[&"", "Fixed angle", "Aims at the angle below"],
	], func(i: int) -> void: _edit(func(e: SFStickEffect) -> void: e.aim = i as SFStickEffect.Aim))
	_card.add_child(_aim)
	_angle = _number_row("Angle", -180.0, 180.0, 0.1, 0.0, func(v: float) -> void: _type_place(), "°")
	_angle.tooltip_text = "Side view: 0 forward, -90 up, +90 down. Or drag the arrow's white tip on the stage."
	_turn = _number_row("Turn (3D)", -180.0, 180.0, 0.1, 0.0, func(v: float) -> void: _type_place(), "°")
	_turn.tooltip_text = "Round the vertical: 0 in the side view, +90 towards you. Turn the view and drag the arrow's tip to aim in 3D."
	var place_row := HBoxContainer.new()
	place_row.add_child(SFUiKit.label("Place", &"SFDimLabel"))
	for axis in ["X", "Y", "Z"]:
		var box := SpinBox.new()
		box.min_value = -100000
		box.max_value = 100000
		box.step = 1
		box.prefix = axis
		box.select_all_on_focus = true
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.tooltip_text = {"X": "Forward (pixels from the clip's start)", "Y": "Height above the floor (pixels)", "Z": "Towards the side view's viewer (pixels)"}[axis]
		box.value_changed.connect(func(_v: float) -> void: _type_place())
		place_row.add_child(box)
		_place.append(box)
	_card.add_child(place_row)
	var path_row := HBoxContainer.new()
	path_row.add_child(SFUiKit.button("Key place", &"plus", "Key where the effect is and how it aims on this frame. With keys it moves along a path: go to another frame and drag it on the stage.", func() -> void: workspace.key_effect_here()))
	path_row.add_child(SFUiKit.button("Clear path", &"trash", "Remove the path; it stays where its first key was", func() -> void: workspace.clear_effect_keys()))
	_path_label = SFUiKit.label("", &"SFDimLabel")
	path_row.add_child(_path_label)
	_card.add_child(path_row)
	var color_row := HBoxContainer.new()
	_own_color = CheckBox.new()
	_own_color.text = "Own colour"
	_own_color.tooltip_text = "Off: the effect's default colour"
	_own_color.toggled.connect(func(on: bool) -> void: _edit(func(e: SFStickEffect) -> void: e.color = (_color.color if on else Color(0, 0, 0, 0))))
	color_row.add_child(_own_color)
	_color = ColorPickerButton.new()
	_color.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_color.color = Color("#a070ff")
	_color.color_changed.connect(func(c: Color) -> void:
		if _own_color.button_pressed:
			_edit(func(e: SFStickEffect) -> void: e.color = c))
	color_row.add_child(_color)
	_card.add_child(color_row)
	_size = _number_row("Scale", 0.1, 4.0, 0.01, 1.0, func(v: float) -> void: _edit(func(e: SFStickEffect) -> void: e.size = v), "×")
	_size.tooltip_text = "How big it is (the whole effect, 1 = as designed)"
	_reach = _number_row("Reach", 0.1, 4.0, 0.01, 1.0, func(v: float) -> void: _edit(func(e: SFStickEffect) -> void: e.reach = v), "×")
	_reach.tooltip_text = "How far it flies, spreads or strikes away (1 = as designed)"
	_amount = _number_row("Amount", 0.1, 4.0, 0.01, 1.0, func(v: float) -> void: _edit(func(e: SFStickEffect) -> void: e.amount = v), "×")
	_amount.tooltip_text = "How much of it: particles, bolts, crystals (1 = as designed)"
	_seed = _spin(_card, "Seed", 0, 99999, func(v: float) -> void: _edit(func(e: SFStickEffect) -> void: e.rng_seed = int(v)))
	_all_settings = SFUiKit.button("All settings…", &"gear", "Every control of this effect, in Godot's Inspector", func() -> void:
		var e: SFStickEffect = workspace.selected_effect()
		if e != null and e.get_settings() != null and Engine.is_editor_hint():
			EditorInterface.inspect_object(e.get_settings(), "", true))
	_card.add_child(_all_settings)
	if Engine.is_editor_hint():
		EditorInterface.get_inspector().property_edited.connect(_on_inspector_edited)
	var actions := HBoxContainer.new()
	actions.add_child(SFUiKit.button("Go to start", &"first", "Move the playhead to where it starts", func() -> void:
		var e: SFStickEffect = workspace.selected_effect()
		if e != null:
			workspace.set_frame(e.frame)))
	actions.add_child(SFUiKit.spacer())
	actions.add_child(SFUiKit.button("Delete", &"trash", "Remove this effect", func() -> void: workspace.remove_effect()))
	_card.add_child(actions)


## A control of the picked effect's settings changed in the Inspector: draw it again.
func _on_inspector_edited(_property: String) -> void:
	var e: SFStickEffect = workspace.selected_effect() if workspace != null else null
	if e != null and e.settings != null and EditorInterface.get_inspector().get_edited_object() == e.settings:
		workspace.effect_changed()


## Shows the tiles of tab [param i] (SFStickEffect.TABS), grouped by category.
func _show_tab(i: int) -> void:
	_tab = i
	for c in _tiles.get_children():
		c.queue_free()
	var cats: Array = SFStickEffect.TABS[i][1]
	for cat: StringName in cats:
		if cats.size() > 1:
			for pair: Array in SFStickEffect.CATEGORIES:
				if pair[0] == cat:
					_tiles.add_child(SFUiKit.label(pair[1], &"SFDimLabel"))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override(&"h_separation", SFUiKit.px(6))
		grid.add_theme_constant_override(&"v_separation", SFUiKit.px(6))
		_tiles.add_child(grid)
		for kind: StringName in SFStickEffect.KINDS:
			var info: Array = SFStickEffect.KINDS[kind]
			if info[5] == cat:
				grid.add_child(SFUiKit.tile(info[0], info[1], info[4], func() -> void: workspace.add_effect(kind)))
	if _tabs != null:
		SFUiKit.select_segment(_tabs, i)


func _spin(parent: Control, text: String, lo: float, hi: float, on_change: Callable) -> SpinBox:
	var row := HBoxContainer.new()
	var l: Label = SFUiKit.label(text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 1
	s.value_changed.connect(on_change)
	row.add_child(s)
	parent.add_child(row)
	return s


func _edit(change: Callable) -> void:
	if _filling or workspace == null:
		return
	var e: SFStickEffect = workspace.selected_effect()
	if e == null:
		return
	workspace.push_undo()
	e = workspace.selected_effect()
	change.call(e)
	workspace.effect_changed()


## Shows the clip's effects and the picked one's settings.
func refresh() -> void:
	if workspace == null or _list == null:
		return
	_filling = true
	_list.clear()
	var clip: SFStickClip = workspace.clip
	var length: int = clip.get_length_frames()
	for i in clip.effects.size():
		var e: SFStickEffect = clip.effects[i]
		_list.add_item("%s  ·  %d-%d" % [e.label(), e.frame, e.end_frame(length) - 1], SFUiKit.icon(SFStickEffect.KINDS.get(e.kind, ["", &"bolt"])[1]))
	var e: SFStickEffect = workspace.selected_effect()
	_card.visible = e != null
	if e != null:
		_list.select(workspace.selected_effect_index)
		_start.value = e.frame
		_length.value = e.length
		_anchor.select(_anchor.get_item_index(e.anchor))
		_origin.select(_origin.get_item_index(int(e.origin)))
		_pick_spot.visible = e.origin == SFStickEffect.Origin.SPOT
		SFUiKit.select_segment(_aim, int(e.aim))
		var at: int = workspace.frame
		var dir: Vector2 = SFStickEffect.aim_angles(SFStickEffect.direction(workspace.clip, e, at))
		_angle.value = dir.x
		_turn.value = dir.y
		var fixed: bool = e.aim == SFStickEffect.Aim.FIXED or not e.moves.is_empty()
		_angle.get_parent().visible = fixed
		_turn.get_parent().visible = fixed
		var here: Vector3 = SFStickStage.effect_marker(workspace.clip, e, workspace.shown_pose(), at) if workspace.shown_pose() != null else e.spot
		_place[0].value = here.x
		_place[1].value = -here.y
		_place[2].value = here.z
		_path_label.text = ("%d keys" % e.moves.size()) if not e.moves.is_empty() else ""
		_own_color.button_pressed = e.color.a > 0.0
		if e.color.a > 0.0:
			_color.color = e.color
		_size.value = e.size
		_seed.value = e.rng_seed
		# Simulated effects keep their colour and size in their own settings (All settings…).
		var simulated: bool = SFStickParticles.is_simulated(e.kind)
		_own_color.get_parent().visible = not simulated
		_reach.value = e.reach
		_amount.value = e.amount
		# Skills (simulated or drawn) can reach further or be fuller; trails and smears can't.
		var skill: bool = simulated or SFStickSkills.is_skill(e.kind)
		_reach.get_parent().visible = skill
		_amount.get_parent().visible = skill
		_all_settings.visible = simulated
	_filling = false


## Typed place or aim: the effect goes there (on this frame's key when it has a path).
func _type_place() -> void:
	if _filling or workspace == null or workspace.selected_effect() == null:
		return
	workspace.set_effect_place(Vector3(_place[0].value, -_place[1].value, _place[2].value), _angle.value, _turn.value)


## A slider with a number box beside it, so an exact value can be typed (Dawid 2026-12-21: the
## slider alone isn't precise enough). Both stay in step; Enter or leaving the box applies it.
func _number_row(text: String, from: float, to: float, step: float, value: float, on_change: Callable, unit: String = "") -> HSlider:
	var s: HSlider = SFUiKit.slider_row(_card, text, from, to, step, value, on_change, unit)
	var row: Control = s.get_parent()
	# The kit's value label stays (its slider still writes to it) but the number box shows instead.
	(row.get_child(row.get_child_count() - 1) as Control).visible = false
	var box := SpinBox.new()
	box.min_value = from
	box.max_value = to
	box.step = step
	box.value = value
	box.suffix = unit
	box.select_all_on_focus = true
	box.update_on_text_changed = false
	box.custom_minimum_size.x = SFUiKit.px(84)
	box.tooltip_text = "Type an exact %s." % text.to_lower()
	box.share(s)
	row.add_child(box)
	return s
