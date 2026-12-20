@tool
class_name SFUiKit
extends RefCounted
## The Stickframe UI kit (#6): builds the editor [Theme] from an [SFUiStyle] and makes the common
## controls (icon buttons, segmented switches, tiles, sections, menus) so every screen looks the
## same. Icons come from [SFIcons] in white and are tinted by the theme.
##
## Type variations: SFTopBar, SFPanel, SFWell, SFStatusBar (panels); SFToolButton, SFAccentButton,
## SFSegButton, SFTile, SFRowButton, SFChipButton, SFFoldHead (buttons); SFSegmented (segment background);
## SFSectionLabel, SFDimLabel, SFTitleLabel, SFBigLabel (labels); SFWarning (panel).

## The style every helper uses. Screens set it once ([method use]); tests can leave the default.
static var style: SFUiStyle = SFUiStyle.new()


static func use(new_style: SFUiStyle) -> void:
	style = new_style if new_style != null else SFUiStyle.new()


static func px(value: float) -> int:
	return style.px(value)


static func icon(name: StringName, size: int = -1) -> Texture2D:
	return SFIcons.get_icon(name, Color.WHITE, px(style.icon_size if size < 0 else size))


# --- Theme ----------------------------------------------------------------------------------------

static func box(colour: Color, radius: int = -1, padding: Vector2i = Vector2i(-1, -1), border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_corner_radius_all(px(style.corner_radius if radius < 0 else radius))
	var pad: Vector2i = style.button_padding if padding.x < 0 else padding
	s.content_margin_left = px(pad.x)
	s.content_margin_right = px(pad.x)
	s.content_margin_top = px(pad.y)
	s.content_margin_bottom = px(pad.y)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(maxi(px(1), 1))
	s.anti_aliasing = true
	return s


## A flat panel with [param padding] and a 1 px line on [param border_side] (or none: -1).
static func edge_panel(colour: Color, padding: int, border_side: int = -1) -> StyleBoxFlat:
	return _flat_panel(colour, padding, border_side)


static func _flat_panel(colour: Color, padding: int, border_side: int = -1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_content_margin_all(px(padding))
	if border_side >= 0:
		s.border_color = style.line
		match border_side:
			SIDE_LEFT: s.border_width_left = maxi(px(1), 1)
			SIDE_RIGHT: s.border_width_right = maxi(px(1), 1)
			SIDE_TOP: s.border_width_top = maxi(px(1), 1)
			SIDE_BOTTOM: s.border_width_bottom = maxi(px(1), 1)
	return s


static func _button_styles(theme: Theme, type: StringName, normal: Color, hover: Color, pressed: Color, padding: Vector2i = Vector2i(-1, -1)) -> void:
	theme.set_stylebox(&"normal", type, box(normal, -1, padding))
	theme.set_stylebox(&"hover", type, box(hover, -1, padding))
	theme.set_stylebox(&"pressed", type, box(pressed, -1, padding))
	theme.set_stylebox(&"hover_pressed", type, box(pressed.lightened(0.08), -1, padding))
	var disabled: StyleBoxFlat = box(normal, -1, padding)
	disabled.bg_color.a *= 0.5
	theme.set_stylebox(&"disabled", type, disabled)
	theme.set_stylebox(&"focus", type, box(Color(0, 0, 0, 0), -1, padding, Color(style.accent, 0.6)))
	theme.set_color(&"font_color", type, style.text)
	theme.set_color(&"font_hover_color", type, Color.WHITE)
	theme.set_color(&"font_pressed_color", type, Color.WHITE)
	theme.set_color(&"font_hover_pressed_color", type, Color.WHITE)
	theme.set_color(&"font_focus_color", type, style.text)
	theme.set_color(&"font_disabled_color", type, Color(style.text_dim, 0.6))
	theme.set_color(&"icon_normal_color", type, style.text)
	theme.set_color(&"icon_hover_color", type, Color.WHITE)
	theme.set_color(&"icon_pressed_color", type, Color.WHITE)
	theme.set_color(&"icon_hover_pressed_color", type, Color.WHITE)
	theme.set_color(&"icon_focus_color", type, style.text)
	theme.set_color(&"icon_disabled_color", type, Color(style.text_dim, 0.5))
	theme.set_constant(&"h_separation", type, px(style.gap * 0.75))


## The editor theme. Built from [member style]; call again after changing it.
static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = px(style.font_size)
	var gap: int = px(style.gap)
	for type: StringName in [&"HBoxContainer", &"VBoxContainer", &"HFlowContainer", &"VFlowContainer"]:
		t.set_constant(&"separation", type, gap)
	t.set_constant(&"h_separation", &"HFlowContainer", gap)
	t.set_constant(&"v_separation", &"HFlowContainer", gap)
	t.set_constant(&"h_separation", &"GridContainer", gap)
	t.set_constant(&"v_separation", &"GridContainer", gap)
	t.set_constant(&"separation", &"VSplitContainer", px(6))
	t.set_constant(&"separation", &"HSplitContainer", px(6))
	t.set_color(&"font_color", &"Label", style.text)

	# Panels.
	t.set_stylebox(&"panel", &"PanelContainer", _flat_panel(style.panel, 0))
	t.set_stylebox(&"panel", &"Panel", _flat_panel(style.panel, 0))
	t.set_type_variation(&"SFPanel", &"PanelContainer")
	t.set_stylebox(&"panel", &"SFPanel", _flat_panel(style.panel, style.panel_padding))
	t.set_type_variation(&"SFTopBar", &"PanelContainer")
	var top: StyleBoxFlat = _flat_panel(style.panel, 0, SIDE_BOTTOM)
	top.content_margin_left = px(12)
	top.content_margin_right = px(12)
	t.set_stylebox(&"panel", &"SFTopBar", top)
	t.set_type_variation(&"SFStatusBar", &"PanelContainer")
	var status: StyleBoxFlat = _flat_panel(style.well, 0)
	status.content_margin_left = px(14)
	status.content_margin_right = px(14)
	status.content_margin_top = px(4)
	status.content_margin_bottom = px(4)
	t.set_stylebox(&"panel", &"SFStatusBar", status)
	t.set_type_variation(&"SFWell", &"PanelContainer")
	t.set_stylebox(&"panel", &"SFWell", box(style.well, -1, Vector2i(10, 10)))
	t.set_type_variation(&"SFWarning", &"PanelContainer")
	t.set_stylebox(&"panel", &"SFWarning", box(style.warning_back, -1, Vector2i(10, 8)))
	t.set_type_variation(&"SFSegmented", &"PanelContainer")
	t.set_stylebox(&"panel", &"SFSegmented", box(style.well, px(style.corner_radius + 1), Vector2i(3, 3)))

	# Buttons.
	_button_styles(t, &"Button", style.button, style.button_hover, style.accent)
	t.set_type_variation(&"SFToolButton", &"Button")
	_button_styles(t, &"SFToolButton", Color(0, 0, 0, 0), style.button_hover, style.accent_soft, Vector2i(8, 8))
	t.set_type_variation(&"SFAccentButton", &"Button")
	_button_styles(t, &"SFAccentButton", style.accent, style.accent.lightened(0.1), style.accent.darkened(0.15))
	t.set_color(&"font_color", &"SFAccentButton", Color.WHITE)
	t.set_color(&"icon_normal_color", &"SFAccentButton", Color.WHITE)
	t.set_type_variation(&"SFSegButton", &"Button")
	_button_styles(t, &"SFSegButton", Color(0, 0, 0, 0), style.button_hover, style.accent, Vector2i(11, 6))
	t.set_color(&"font_color", &"SFSegButton", style.text_dim.lightened(0.25))
	t.set_type_variation(&"SFTile", &"Button")
	_button_styles(t, &"SFTile", style.button, style.button_hover, style.accent, Vector2i(4, 10))
	t.set_font_size(&"font_size", &"SFTile", px(style.small_font_size))
	t.set_type_variation(&"SFRowButton", &"Button")
	_button_styles(t, &"SFRowButton", Color(0, 0, 0, 0), style.button, style.selection, Vector2i(10, 8))
	# Title of a fold card (#196): looks like a section title, lights up on hover.
	t.set_type_variation(&"SFFoldHead", &"Button")
	_button_styles(t, &"SFFoldHead", Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Vector2i(0, 2))
	t.set_font_size(&"font_size", &"SFFoldHead", px(style.small_font_size))
	for colour: StringName in [&"font_color", &"font_focus_color", &"icon_normal_color", &"icon_focus_color"]:
		t.set_color(colour, &"SFFoldHead", style.text_dim)
	t.set_constant(&"h_separation", &"SFFoldHead", px(4))
	t.set_type_variation(&"SFChipButton", &"Button")
	_button_styles(t, &"SFChipButton", style.button, style.button_hover, style.accent, Vector2i(10, 6))
	t.set_font_size(&"font_size", &"SFChipButton", px(style.small_font_size))
	for type: StringName in [&"OptionButton", &"MenuButton"]:
		_button_styles(t, type, style.button, style.button_hover, style.button_hover)
	t.set_icon(&"arrow", &"OptionButton", SFIcons.get_icon(&"down", style.text_dim, px(14)))
	t.set_constant(&"arrow_margin", &"OptionButton", px(8))
	t.set_color(&"font_color", &"CheckBox", style.text)
	t.set_color(&"font_hover_color", &"CheckBox", Color.WHITE)
	t.set_color(&"font_pressed_color", &"CheckBox", style.text)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
		t.set_stylebox(state, &"CheckBox", box(Color(0, 0, 0, 0), -1, Vector2i(4, 4)))

	# Inputs.
	for type: StringName in [&"LineEdit", &"SpinBox"]:
		t.set_stylebox(&"normal", type, box(style.well, -1, Vector2i(10, 6), style.line))
		t.set_stylebox(&"focus", type, box(Color(0, 0, 0, 0), -1, Vector2i(10, 6), style.accent))
		t.set_stylebox(&"read_only", type, box(style.well, -1, Vector2i(10, 6)))
	t.set_color(&"font_color", &"LineEdit", style.text)
	t.set_color(&"font_placeholder_color", &"LineEdit", style.text_dim)
	t.set_stylebox(&"slider", &"HSlider", box(style.line, px(2), Vector2i(0, 2)))
	t.set_stylebox(&"grabber_area", &"HSlider", box(style.accent, px(2), Vector2i(0, 2)))
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", box(style.accent.lightened(0.1), px(2), Vector2i(0, 2)))

	# Popups and tooltips.
	var popup: StyleBoxFlat = box(style.panel_raised, px(style.corner_radius + 2), Vector2i(6, 6), style.line.lightened(0.15))
	popup.shadow_color = Color(0, 0, 0, 0.45)
	popup.shadow_size = px(10)
	t.set_stylebox(&"panel", &"PopupMenu", popup)
	t.set_stylebox(&"panel", &"PopupPanel", popup)
	t.set_stylebox(&"hover", &"PopupMenu", box(style.button_hover, -1, Vector2i(8, 6)))
	t.set_constant(&"v_separation", &"PopupMenu", px(10))
	t.set_constant(&"item_start_padding", &"PopupMenu", px(10))
	t.set_constant(&"item_end_padding", &"PopupMenu", px(14))
	t.set_color(&"font_color", &"PopupMenu", style.text)
	t.set_color(&"font_hover_color", &"PopupMenu", Color.WHITE)
	t.set_color(&"font_accelerator_color", &"PopupMenu", style.text_dim)
	t.set_stylebox(&"panel", &"TooltipPanel", box(style.well, -1, Vector2i(10, 7), style.line))
	t.set_color(&"font_color", &"TooltipLabel", style.text)

	# Labels.
	t.set_type_variation(&"SFSectionLabel", &"Label")
	t.set_color(&"font_color", &"SFSectionLabel", style.text_dim)
	t.set_font_size(&"font_size", &"SFSectionLabel", px(style.small_font_size))
	t.set_type_variation(&"SFDimLabel", &"Label")
	t.set_color(&"font_color", &"SFDimLabel", style.text_dim)
	t.set_font_size(&"font_size", &"SFDimLabel", px(style.small_font_size))
	t.set_type_variation(&"SFTitleLabel", &"Label")
	t.set_font_size(&"font_size", &"SFTitleLabel", px(style.title_font_size))
	t.set_type_variation(&"SFBigLabel", &"Label")
	t.set_font_size(&"font_size", &"SFBigLabel", px(style.big_font_size))
	t.set_stylebox(&"separator", &"VSeparator", box(style.line, 0, Vector2i(0, 0)))
	t.set_constant(&"separation", &"VSeparator", px(12))
	return t


# --- Controls -------------------------------------------------------------------------------------

## A square button with only an icon; the tooltip names it.
static func icon_button(icon_name: StringName, tooltip: String, callback: Callable = Callable(), toggle: bool = false) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"SFToolButton"
	b.icon = icon(icon_name)
	b.tooltip_text = tooltip
	b.toggle_mode = toggle
	b.focus_mode = Control.FOCUS_NONE
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(px(style.icon_button_size), px(style.icon_button_size))
	if callback.is_valid():
		if toggle:
			b.toggled.connect(func(_on: bool) -> void: callback.call())
		else:
			b.pressed.connect(callback)
	return b


## A button with an icon and a short label.
static func button(text: String, icon_name: StringName = &"", tooltip: String = "", callback: Callable = Callable(), variation: StringName = &"Button") -> Button:
	var b := Button.new()
	b.theme_type_variation = variation
	b.text = text
	if not icon_name.is_empty():
		b.icon = icon(icon_name)
	b.tooltip_text = tooltip
	b.focus_mode = Control.FOCUS_NONE
	if callback.is_valid():
		b.pressed.connect(callback)
	return b


## An icon over a small label, for grids of actions.
static func tile(text: String, icon_name: StringName, tooltip: String, callback: Callable = Callable()) -> Button:
	var b: Button = button(text, &"", tooltip, callback, &"SFTile")
	b.icon = icon(icon_name, style.tile_icon_size)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = px(64)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## A row of exclusive buttons on a dark strip. [param items]: [icon, text, tooltip] each (icon or
## text may be empty). Returns the strip; its buttons are [method segment_buttons].
static func segmented(items: Array, on_pick: Callable = Callable()) -> PanelContainer:
	var strip := PanelContainer.new()
	strip.theme_type_variation = &"SFSegmented"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", px(2))
	strip.add_child(row)
	var group := ButtonGroup.new()
	for i in items.size():
		var item: Array = items[i]
		var b: Button = button(item[1], item[0], item[2] if item.size() > 2 else "", Callable(), &"SFSegButton")
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if on_pick.is_valid():
			b.pressed.connect(on_pick.bind(i))
		row.add_child(b)
	return strip


## Marks segment [param index] as the chosen one, without signals.
static func select_segment(strip: Control, index: int) -> void:
	var buttons: Array[Button] = segment_buttons(strip)
	for i in buttons.size():
		buttons[i].set_pressed_no_signal(i == index)


static func segment_buttons(strip: Control) -> Array[Button]:
	var out: Array[Button] = []
	for c in strip.get_child(0).get_children():
		out.append(c as Button)
	return out


## A dropdown button that shows a menu.
static func menu_button(text: String, icon_name: StringName, tooltip: String) -> MenuButton:
	var b := MenuButton.new()
	b.flat = false
	b.text = text
	b.tooltip_text = tooltip
	if not icon_name.is_empty():
		b.icon = icon(icon_name)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func label(text: String, variation: StringName = &"Label") -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	return l


## A section: a small capital title with optional actions on the right, and a body under it.
## Returns the body.
static func section(parent: Control, title: String, actions: Array[Control] = []) -> VBoxContainer:
	var sec := VBoxContainer.new()
	sec.name = title.to_pascal_case() + "Section"
	sec.add_theme_constant_override(&"separation", px(10))
	parent.add_child(sec)
	var head := HBoxContainer.new()
	sec.add_child(head)
	var l: Label = label(title.to_upper(), &"SFSectionLabel")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	for a in actions:
		head.add_child(a)
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", px(style.gap))
	sec.add_child(body)
	return body


## Like [method section], but it folds ([SFFoldCard], #196): rarely used groups start folded.
## Returns the body; its parent is the card.
static func fold(parent: Control, title: String, open: bool = true, actions: Array[Control] = [], tooltip: String = "") -> VBoxContainer:
	var card := SFFoldCard.new(title, open, tooltip)
	parent.add_child(card)
	for a in actions:
		card.add_action(a)
	return card.body


## A labelled slider with its value on the right. Returns the slider.
static func slider_row(parent: Control, text: String, from: float, to: float, step: float, value: float, on_change: Callable, unit: String = "") -> HSlider:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var name_label: Label = label(text, &"SFDimLabel")
	name_label.custom_minimum_size.x = px(72)
	row.add_child(name_label)
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.value = value
	s.tooltip_text = text
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var value_label: Label = label("", &"SFDimLabel")
	value_label.custom_minimum_size.x = px(56)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	var show := func(v: float) -> void: value_label.text = "%.2f%s" % [v, unit]
	show.call(value)
	s.value_changed.connect(func(v: float) -> void:
		show.call(v)
		on_change.call(v))
	return s


## A vertical scroll area (#112). The scrollbar's width is always kept free, and the bar only shows
## when there is something to scroll, so the content never shifts sideways when it appears.
static func vscroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	return s


## Centres every child of a bar vertically instead of stretching it to the bar's height.
static func center_row(row: Container) -> void:
	for c in row.get_children():
		if c is Control:
			(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER


## A flexible gap in a row.
static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func separator() -> VSeparator:
	var s := VSeparator.new()
	s.custom_minimum_size.y = px(24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s


## A small round colour dot as a texture (character colours in lists and menus).
static func dot(colour: Color, size: int = 10) -> Texture2D:
	var n: int = maxi(px(size), 2)
	var image := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var c: float = (n - 1) * 0.5
	for y in n:
		for x in n:
			var d: float = Vector2(x - c, y - c).length()
			image.set_pixel(x, y, Color(colour, clampf(c + 0.5 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)
