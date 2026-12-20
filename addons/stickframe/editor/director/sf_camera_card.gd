@tool
class_name SFCameraCard
extends VBoxContainer
## The selected camera in the Direct inspector (#35), as groups (docs/EDITOR_UI.md): Lens (projection
## icons, field of view or size, fisheye, letterbox), Follow and Look at ([SFTargetCard]), Rail,
## Shake, Film (filters, #37) and, folded away, Pixels. Lens values are keyed: changing one writes it into the key on the
## playhead (made from what the camera shows there when there is none).

## A camera-wide value changed (projection, targets, rail, shakes, pixels).
signal changed
## A keyed lens value changed: [param field] is fov, size, fisheye, letterbox or rail_t.
signal key_value_changed(field: StringName, value: float)
## Rail buttons: add the shown position as a rail point, or clear the rail.
signal rail_point_requested
signal rail_cleared
## Add a shake on the playhead.
signal shake_requested
signal remove_requested
## Key [param filter]'s strength [param value] on the playhead.
signal filter_key_requested(filter: SFFilter, value: float)

const PROJECTIONS: Array = [
	[&"persp", "Perspective", "Perspective: a real lens with a field of view."],
	[&"ortho", "Flat", "Orthographic: no perspective, like the game's side view."],
]

var camera: SFCameraData
var actors: Array[Dictionary] = []
var _projection: PanelContainer
var _fov: HSlider
var _size: HSlider
var _fisheye: HSlider
var _letterbox: HSlider
var _rail_t: HSlider
var _rail_info: Label
var _shakes_box: VBoxContainer
var _keyed: Label
var _filters_box: VBoxContainer
var _filter_rows: Array[SFFilterRow] = []
var _tick: int = 0
var _syncing: bool = false


func _init(p_camera: SFCameraData = null, p_actors: Array[Dictionary] = []) -> void:
	camera = p_camera
	actors = p_actors
	name = "CameraCard"
	add_theme_constant_override(&"separation", SFUiKit.px(14))


func _ready() -> void:
	if camera == null:
		return
	_build_header()
	_build_lens()
	_add_target(camera.follow, "Follow", &"follow", true)
	_add_target(camera.look_at, "Look at", &"look", false)
	_build_rail()
	_build_shakes()
	_build_film()
	_build_pixels()


func _well() -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"SFWell"
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	panel.add_child(box)
	return box


func _group_head(box: Control, icon_name: StringName, title: String) -> HBoxContainer:
	var head := HBoxContainer.new()
	box.add_child(head)
	var icon := TextureRect.new()
	icon.texture = SFUiKit.icon(icon_name)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)
	var l: Label = SFUiKit.label(title, &"SFTitleLabel")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	return head


func _build_header() -> void:
	var head := HBoxContainer.new()
	add_child(head)
	var icon := TextureRect.new()
	icon.texture = SFUiKit.icon(&"camera")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(icon)
	var name_edit := LineEdit.new()
	name_edit.name = "CameraName"
	name_edit.text = camera.label
	name_edit.placeholder_text = String(camera.id)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(t: String) -> void:
		camera.label = t
		changed.emit())
	head.add_child(name_edit)
	head.add_child(SFUiKit.icon_button(&"trash", "Remove this camera.", func() -> void: remove_requested.emit()))


func _build_lens() -> void:
	var box: VBoxContainer = _well()
	var head: HBoxContainer = _group_head(box, &"camera", "Lens")
	_keyed = SFUiKit.label("", &"SFDimLabel")
	_keyed.tooltip_text = "Lens values are keyed on the playhead."
	head.add_child(_keyed)
	_projection = SFUiKit.segmented(PROJECTIONS, func(i: int) -> void:
		camera.projection = i as SFCameraData.ProjectionKind
		_show_projection()
		changed.emit())
	SFUiKit.select_segment(_projection, camera.projection)
	box.add_child(_projection)
	_fov = SFUiKit.slider_row(box, "Field", 5.0, 150.0, 0.5, 40.0, _keyed_value.bind(&"fov"), "°")
	_fov.tooltip_text = "Field of view (vertical). Small = long lens, flat; big = wide, strong perspective. Wheel while piloting."
	_size = SFUiKit.slider_row(box, "Size", 0.5, 40.0, 0.05, 3.0, _keyed_value.bind(&"size"), " m")
	_size.tooltip_text = "Height of the flat view in metres. Wheel while piloting."
	_fisheye = SFUiKit.slider_row(box, "Fisheye", 0.0, 1.0, 0.01, 0.0, _keyed_value.bind(&"fisheye"))
	_fisheye.tooltip_text = "Barrel distortion (a post pass, shown when you look through the camera)."
	_letterbox = SFUiKit.slider_row(box, "Bars", 0.0, 1.0, 0.01, 0.0, _keyed_value.bind(&"letterbox"))
	_letterbox.tooltip_text = "Letterbox bars, top and bottom."
	_show_projection()


func _show_projection() -> void:
	var ortho: bool = camera.projection == SFCameraData.ProjectionKind.ORTHOGRAPHIC
	_fov.get_parent().visible = not ortho
	_size.get_parent().visible = ortho


func _keyed_value(value: float, field: StringName) -> void:
	if not _syncing:
		key_value_changed.emit(field, value)


func _add_target(target: SFCameraTarget, title: String, icon_name: StringName, is_follow: bool) -> void:
	var box: VBoxContainer = _well()
	var card := SFTargetCard.new(target, title, icon_name, is_follow, actors)
	card.name = title.to_pascal_case() + "Card"
	card.changed.connect(func() -> void: changed.emit())
	box.add_child(card)


func _build_rail() -> void:
	var box: VBoxContainer = _well()
	var head: HBoxContainer = _group_head(box, &"rail", "Rail")
	head.add_child(SFUiKit.icon_button(&"plus", "Add the camera's position as the next rail point.", func() -> void: rail_point_requested.emit()))
	head.add_child(SFUiKit.icon_button(&"trash", "Remove the rail.", func() -> void: rail_cleared.emit()))
	_rail_info = SFUiKit.label("", &"SFDimLabel")
	_rail_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_rail_info)
	_rail_t = SFUiKit.slider_row(box, "Place", 0.0, 1.0, 0.001, 0.0, _keyed_value.bind(&"rail_t"))
	_rail_t.tooltip_text = "Where the camera is on its rail (keyed)."
	_sync_rail()


func _sync_rail() -> void:
	var points: int = camera.rail.point_count if camera.rail != null else 0
	_rail_info.text = ("No rail: the keys place the camera. + adds the camera's position as a rail point." if points == 0
		else "%d point(s): add one more to ride it." % points if points < 2
		else "Rides a %.1f m rail; Place is keyed." % camera.rail.get_baked_length())
	_rail_t.get_parent().visible = camera.uses_rail()


func _build_shakes() -> void:
	var box: VBoxContainer = _well()
	var head: HBoxContainer = _group_head(box, &"shake", "Shake")
	head.add_child(SFUiKit.icon_button(&"plus", "Shake the camera from the playhead.", func() -> void: shake_requested.emit()))
	_shakes_box = VBoxContainer.new()
	_shakes_box.add_theme_constant_override(&"separation", SFUiKit.px(8))
	box.add_child(_shakes_box)
	_sync_shakes()


func _sync_shakes() -> void:
	for c in _shakes_box.get_children():
		_drop(c)
	if camera.shakes.is_empty():
		_shakes_box.add_child(SFUiKit.label("No shakes. + shakes from the playhead.", &"SFDimLabel"))
		return
	for shake in camera.shakes:
		var row := VBoxContainer.new()
		_shakes_box.add_child(row)
		var top := HBoxContainer.new()
		row.add_child(top)
		var at: Label = SFUiKit.label("From tick %d (%.2f s)" % [shake.tick, shake.tick / float(SFClock.TICKS_PER_SECOND)], &"SFDimLabel")
		at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(at)
		top.add_child(SFUiKit.icon_button(&"trash", "Remove this shake.", func() -> void:
			camera.shakes.erase(shake)
			_sync_shakes()
			changed.emit()))
		var edit := func(field: StringName) -> Callable:
			return func(v: float) -> void:
				shake.set(field, v)
				changed.emit()
		SFUiKit.slider_row(row, "Move", 0.0, 0.5, 0.005, shake.amplitude, edit.call(&"amplitude"), " m").tooltip_text = "How far it moves at the start."
		SFUiKit.slider_row(row, "Turn", 0.0, 10.0, 0.1, shake.turn, edit.call(&"turn"), "°").tooltip_text = "How far it turns at the start."
		SFUiKit.slider_row(row, "Speed", 1.0, 40.0, 0.5, shake.frequency, edit.call(&"frequency"), " Hz").tooltip_text = "Shakes per second."
		SFUiKit.slider_row(row, "Fade", 0.5, 20.0, 0.1, shake.decay, edit.call(&"decay"), "/s").tooltip_text = "How fast it dies away (halves this many times a second)."


func _build_film() -> void:
	var box: VBoxContainer = _well()
	var head: HBoxContainer = _group_head(box, &"filter", "Film")
	var add := SFUiKit.menu_button("", &"plus", "Add a film filter. ⚠ = breaks the house style (preview only).")
	add.name = "AddFilter"
	var popup: PopupMenu = add.get_popup()
	for k in SFFilter.NAMES.size():
		popup.add_item(("⚠ " if SFFilter.kind_breaks_style(k) else "") + SFFilter.NAMES[k], k)
		if SFFilter.kind_breaks_style(k):
			popup.set_item_tooltip(popup.item_count - 1, SFFilter.style_reason(k))
	popup.id_pressed.connect(func(id: int) -> void: add_filter(id as SFFilter.Kind))
	head.add_child(add)
	_filters_box = VBoxContainer.new()
	_filters_box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	box.add_child(_filters_box)
	_sync_filters()


## Adds a filter of [param kind] (the + menu).
func add_filter(kind: SFFilter.Kind) -> SFFilter:
	var f := SFFilter.new()
	f.kind = kind
	f.strength = 1.0 if kind in [SFFilter.Kind.NEGATIVE, SFFilter.Kind.THRESHOLD, SFFilter.Kind.SPEED_LINES] else 0.5
	camera.filters.append(f)
	_sync_filters()
	changed.emit()
	return f


func _sync_filters() -> void:
	for c in _filters_box.get_children():
		_drop(c)
	_filter_rows.clear()
	if camera.filters.is_empty():
		_filters_box.add_child(SFUiKit.label("No filters. + adds one.", &"SFDimLabel"))
		return
	for f in camera.filters:
		var row := SFFilterRow.new(f)
		row.changed.connect(func() -> void: changed.emit())
		row.key_requested.connect(func() -> void: filter_key_requested.emit(f, row.get_strength_slider().value))
		row.remove_requested.connect(func() -> void:
			camera.filters.erase(f)
			_sync_filters()
			changed.emit())
		_filters_box.add_child(row)
		_filter_rows.append(row)
		row.sync.call_deferred(_tick)


func get_filter_rows() -> Array[SFFilterRow]:
	return _filter_rows


func _build_pixels() -> void:
	var fold := SFUiKit.button("Pixels", &"fold", "This camera's own pixel scale: a close-up gets finer pixels than a wide shot.", Callable(), &"SFRowButton")
	fold.toggle_mode = true
	fold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(fold)
	var box := VBoxContainer.new()
	box.name = "PixelsBox"
	box.visible = false
	add_child(box)
	fold.toggled.connect(func(on: bool) -> void: box.visible = on)
	SFUiKit.slider_row(box, "Scale", 0.0, 400.0, 0.5, camera.pixels_per_metre, func(v: float) -> void:
		camera.pixels_per_metre = v
		changed.emit(), " px/m").tooltip_text = "Art pixels per metre at the focus distance; 0 = the game's scale."
	SFUiKit.slider_row(box, "Focus", 0.2, 60.0, 0.1, camera.focus_distance, func(v: float) -> void:
		camera.focus_distance = v
		changed.emit(), " m").tooltip_text = "Distance where the pixel scale is measured (usually the fighters)."


## Shows the lens values of [param state] (what the camera shows on the playhead); [param keyed] =
## there is a key on the playhead.
func sync(state: SFCameraState, keyed: bool, rail_t: float = 0.0, tick: int = 0) -> void:
	_tick = tick
	if camera == null or _fov == null:
		return
	_syncing = true
	_fov.value = state.fov
	_size.value = state.size
	_fisheye.value = state.fisheye
	_letterbox.value = state.letterbox
	_rail_t.value = rail_t
	_keyed.text = "◆ key" if keyed else "◇ between keys"
	_syncing = false
	for row in _filter_rows:
		row.sync(_tick)
	_sync_rail()


## Rebuilds the shake rows (after one was added).
func refresh_shakes() -> void:
	_sync_shakes()


## Takes [param node] out of the tree now and frees it later, so a rebuilt node can reuse its name.
static func _drop(node: Node) -> void:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.queue_free()
