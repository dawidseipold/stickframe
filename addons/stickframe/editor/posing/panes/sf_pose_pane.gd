@tool
class_name SFPosePane
extends SFInspectorPane
## Pose tab: pins, contacts, pose tools, joints and hips, weapon grip, exaggeration (2D), the
## reference photo and (narrow layout only) the feet balance bar.

var pin_figure: SFPinFigure
var contacts_box: VBoxContainer
var limits_view_button: Button
var hips_strip: PanelContainer
var weapon_box: VBoxContainer
## Hand → [held-at slider, second hand button, second hand slider].
var weapon_sliders: Dictionary = {}
## [hand, zone name] → [length slider, its label].
var stretch_sliders: Dictionary = {}
## Exaggeration layer for the selected joint on this frame (#17).
var exaggeration_card: SFExaggerationCard
var reference_controls: Array[Control] = []
## The Balance section (hidden on ultrawide, where Forces has a column of its own).
var balance_section: Control
var feet_bar: SFBar


func _init(workspace: SFPoseWorkspace) -> void:
	super(workspace, "PosePane")
	var hint: Label = SFUiKit.label("click a hand or foot", &"SFDimLabel")
	var pins: VBoxContainer = SFUiKit.section(self, "Pins", [hint])
	var well := PanelContainer.new()
	well.theme_type_variation = &"SFWell"
	pins.add_child(well)
	pin_figure = SFPinFigure.new()
	pin_figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pin_figure.pin_toggled.connect(func(end: StringName, on: bool) -> void: ws._on_pin_toggled(on, end))
	well.add_child(pin_figure)

	var add_contact: MenuButton = SFUiKit.menu_button("Add", &"plus", "Add something hands and feet attach to by themselves (#118).")
	for i in SFPoseWorkspace.CONTACT_PRESETS.size():
		add_contact.get_popup().add_icon_item(SFUiKit.icon(SFPoseWorkspace.CONTACT_PRESET_ICONS[i]), SFPoseWorkspace.CONTACT_PRESETS[i], i)
	add_contact.get_popup().id_pressed.connect(func(id: int) -> void: ws.add_contact_preset(id))
	contacts_box = SFUiKit.fold(self, "Contacts", false, [add_contact], "Walls, bars and points hands and feet attach to (#118).")

	var save: Button = SFUiKit.icon_button(&"save", "Save the pose to the library (.tres).", ws._open_file_dialog.bind(true))
	var load: Button = SFUiKit.icon_button(&"open", "Load a pose file.", ws._open_file_dialog.bind(false))
	save.custom_minimum_size = Vector2(SFUiKit.px(28), SFUiKit.px(28))
	load.custom_minimum_size = save.custom_minimum_size
	var tools: VBoxContainer = SFUiKit.fold(self, "Pose", true, [save, load])
	var grid := GridContainer.new()
	grid.columns = 4
	tools.add_child(grid)
	grid.add_child(SFUiKit.tile("Copy", &"copy", "Copy this pose (Ctrl+C).", ws.copy_pose))
	grid.add_child(SFUiKit.tile("Paste", &"paste", "Paste the copied pose here (Ctrl+V). On a key it updates the key.", ws.paste_pose))
	grid.add_child(SFUiKit.tile("Mirror", &"mirror", "Swap left and right. Weapons stay in the hand that holds them (red's sword stays in the right hand).", ws.mirror_pose))
	grid.add_child(SFUiKit.tile("Reset joint", &"joint", "Put the selected joint's bone back to its rest rotation.", ws._reset_selected))
	grid.add_child(SFUiKit.tile("Reset pose", &"reset", "Back to the rest pose, no pins.", ws._edit.bind(func() -> void: ws._rig.reset_all())))
	grid.add_child(SFUiKit.tile("To ground", &"ground", "Move the figure so the lowest sole touches the ground.", ws._edit.bind(func() -> void: ws._rig.put_on_ground())))
	grid.add_child(SFUiKit.tile("Feet flat", &"feet", "Put every foot near the ground flat on it and pin it there.", ws._edit.bind(func() -> void: ws._rig.put_feet_flat(ws.settings.contact_tolerance * 3.0))))
	grid.add_child(SFUiKit.tile("Balance", &"balance", "Move the hips so the centre of mass is over the middle of the feet. Feet stay where they are.", ws._edit.bind(func() -> void: ws._statics.balance())))

	var joints: VBoxContainer = SFUiKit.fold(self, "Joints and hips", true)
	var joint_row := HBoxContainer.new()
	joints.add_child(joint_row)
	var limits: Button = SFUiKit.button("Joint limits", &"joint", "Joints only turn as far as a body can: no knee bending forward or sideways, no foot or knee twisted round. Pinned arms and legs bend at the elbow or knee.", Callable(), &"SFChipButton")
	limits.toggle_mode = true
	limits.button_pressed = ws._use_limits
	limits.toggled.connect(ws.set_use_limits)
	joint_row.add_child(limits)
	limits_view_button = SFUiKit.button("Show limits", &"eye", "Show how far the selected joint can turn: its bend (green) and side (blue) range as fans on the figure and a gauge of bend, side and twist with the current angle. Joints outside their limits get a red ring.", Callable(), &"SFChipButton")
	limits_view_button.toggle_mode = true
	limits_view_button.toggled.connect(ws.set_show_limits)
	joint_row.add_child(limits_view_button)
	joint_row.add_child(SFUiKit.button("Fix joints", &"reset", "Bring every joint of this pose inside its limits (for poses made before the limits or with them off).", ws._edit.bind(func() -> void: ws._rig.limit_pose()), &"SFChipButton"))
	hips_strip = SFUiKit.segmented([
		[&"person", "Whole figure", "The hips handle moves the whole figure (Shift: only the hips)."],
		[&"hips", "Only hips", "Only the hips: the pelvis and legs move, the chest and head stay (the back bends), pinned hands and feet stay. In 3D the hips' rings then tilt the pelvis without turning the chest. Shift: the whole figure."],
	], func(i: int) -> void: ws.set_hips_mode(i as SFPoseWorkspace.HipsMode))
	SFUiKit.select_segment(hips_strip, ws._hips_mode)
	joints.add_child(hips_strip)

	weapon_box = SFUiKit.fold(self, "Weapon grip", false, [], "How the weapon is held: grip point, roll, reverse, hand over, second hand, blade length.")
	exaggeration_card = SFExaggerationCard.new()
	exaggeration_card.name = "ExaggerationCard"
	exaggeration_card.layer_toggled.connect(ws.set_exaggeration_layer)
	exaggeration_card.stretch_changed.connect(func(v: float) -> void: ws.set_exaggeration(ws._exaggeration_bone(), v))
	exaggeration_card.settle_changed.connect(ws.set_exaggeration_settle)
	exaggeration_card.clear_requested.connect(ws.remove_exaggeration_mark)
	add_child(exaggeration_card)
	_build_photo_section()

	var balance: VBoxContainer = SFUiKit.section(self, "Balance")
	balance_section = balance.get_parent()
	feet_bar = SFBar.new()
	balance.add_child(feet_bar)


func _build_photo_section() -> void:
	var reference: SFPoseReference = ws._reference
	var photo: VBoxContainer = SFUiKit.fold(self, "Reference photo", false, [], "A photo under the character in the 2D views, to match joints.")
	var row := HBoxContainer.new()
	photo.add_child(row)
	var load: Button = SFUiKit.button("Load photo…", &"img", "Show a photo under the character in the 2D views, to match joints and pin them.", ws._open_reference_dialog)
	load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(load)
	var remove: Button = SFUiKit.icon_button(&"trash", "Take the reference photo away.", func() -> void:
		reference.clear()
		ws._sync_reference())
	row.add_child(remove)
	var toggles := HBoxContainer.new()
	photo.add_child(toggles)
	var front: Button = SFUiKit.button("In front", &"layers", "Draw the photo over the character instead of behind it.", Callable(), &"SFChipButton")
	front.toggle_mode = true
	front.toggled.connect(func(on: bool) -> void: reference.in_front = on)
	toggles.add_child(front)
	var flip: Button = SFUiKit.button("Flip", &"mirror", "Mirror the photo left to right.", Callable(), &"SFChipButton")
	flip.toggle_mode = true
	flip.toggled.connect(func(on: bool) -> void: reference.mirrored = on)
	toggles.add_child(flip)
	reference_controls.append_array([remove, front, flip])
	reference_controls.append(SFUiKit.slider_row(photo, "Opacity", 0.0, 1.0, 0.01, reference.opacity, func(v: float) -> void: reference.opacity = v))
	reference_controls.append(SFUiKit.slider_row(photo, "Height", 0.2, 6.0, 0.01, reference.picture_height, func(v: float) -> void: reference.picture_height = v, " m"))
	reference_controls.append(SFUiKit.slider_row(photo, "Offset X", -3.0, 3.0, 0.01, 0.0, func(v: float) -> void: reference.offset_m = Vector2(v, reference.offset_m.y), " m"))
	reference_controls.append(SFUiKit.slider_row(photo, "Offset Y", -3.0, 3.0, 0.01, 0.0, func(v: float) -> void: reference.offset_m = Vector2(reference.offset_m.x, v), " m"))


## The photo's controls work only while there is a photo.
func sync_reference(has_picture: bool) -> void:
	for c in reference_controls:
		if c is BaseButton:
			(c as BaseButton).disabled = not has_picture
		elif c is Range:
			(c as Range).editable = has_picture


func sync_pins(rig: SFPoseRig) -> void:
	for end: StringName in SFPoseRig.LIMBS:
		pin_figure.set_pinned(end, rig != null and rig.is_pinned(end))


func sync_hips_mode(mode: SFPoseWorkspace.HipsMode) -> void:
	SFUiKit.select_segment(hips_strip, mode)


func sync_show_limits(on: bool) -> void:
	limits_view_button.set_pressed_no_signal(on)


func sync_exaggeration() -> void:
	var clip: SFAnimation = ws._clip
	if exaggeration_card == null or not exaggeration_card.is_node_ready() or clip == null:
		return
	var frame: int = ws._timeline.frame
	var bone: StringName = ws._exaggeration_bone()
	var mark: SFExaggeration = SFDeform.mark_at(clip, frame)
	var now: Dictionary = SFDeform.stretch_at(clip, frame)
	exaggeration_card.show_state(clip.use_exaggeration, "" if bone.is_empty() else ws._ring_target_name(),
			float(now.get(bone, 1.0)), mark.settle if mark != null else 3, mark != null)
	ws._timeline.queue_redraw()


# --- Contacts (#118) -------------------------------------------------------------------------------

## One card per contact of the clip.
func build_contacts() -> void:
	if contacts_box == null:
		return
	for child in contacts_box.get_children():
		if child is SFContactCard:
			child.queue_free()
	var clip: SFAnimation = ws._clip
	if clip == null:
		return
	for c in clip.contacts:
		if c == null:
			continue
		var card := SFContactCard.new(c)
		card.changed.connect(ws._contacts_changed_soft)
		card.remove_requested.connect(ws.remove_contact.bind(c))
		contacts_box.add_child(card)


# --- Weapon grip ----------------------------------------------------------------------------------

## Builds the grip controls for the character on the stage (after the model was rebuilt).
func build_weapon() -> void:
	for c in weapon_box.get_children():
		weapon_box.remove_child(c)
		c.queue_free()
	weapon_sliders.clear()
	stretch_sliders.clear()
	var grips: SFGripRig = ws._grips
	if grips == null:
		return
	_build_stretch()
	if grips.get_hands().is_empty():
		var none: Label = SFUiKit.label("No weapon grip on this character (fixed to the arm).", &"SFDimLabel")
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		weapon_box.add_child(none)
		return
	for hand: StringName in grips.get_hands():
		var zone: Vector2 = grips.get_zone(hand)
		var hint: Label = SFUiKit.label("drag the diamond to turn it", &"SFDimLabel")
		var body: VBoxContainer = SFUiKit.section(weapon_box, SFPoseWorkspace._nice(hand), [hint])
		var slide: HSlider = SFUiKit.slider_row(body, "Held at", zone.x, zone.y, 0.005, grips.get_slide(hand), func(v: float) -> void:
			ws._grips.set_slide(hand, v)
			ws._redraw(), " m")
		slide.tooltip_text = "Point of the grip zone held in the fist (metres along the handle)."
		slide.drag_started.connect(ws._push_undo)
		slide.drag_ended.connect(func(_c: bool) -> void: ws._pose_edited())
		var grid := GridContainer.new()
		grid.columns = 4
		body.add_child(grid)
		grid.add_child(SFUiKit.tile("Roll 90°", &"roll", "Turn the weapon a quarter about its handle.", func() -> void:
			ws._edit(func() -> void: ws._grips.rotate(hand, ws._grips.get_handle_axis(hand), PI / 2.0))))
		grid.add_child(SFUiKit.tile("Reverse", &"swap", "Reverse grip: the weapon leaves the other side of the fist.", func() -> void:
			ws._edit(func() -> void: ws._grips.rotate(hand, _reverse_axis(hand), PI))))
		grid.add_child(SFUiKit.tile("Reset", &"reset", "Back to the weapon's rest grip.", func() -> void:
			ws._edit(func() -> void:
				ws._grips.set_rotation(hand, Quaternion.IDENTITY)
				ws._grips.set_slide(hand, 0.0))))
		var over: Button = SFUiKit.tile("Hand over", &"hands", "Pass the weapon to the other hand without moving it: that hand goes to the weapon and is pinned there.", ws._hand_over.bind(hand))
		over.disabled = not grips.can_hand_over(hand)
		grid.add_child(over)
		var two: Button = SFUiKit.button("Second hand on it", &"hands", "The other hand holds the same grip zone and follows the weapon. Drag that hand to slide it along the handle.", Callable(), &"SFChipButton")
		two.toggle_mode = true
		two.disabled = not grips.can_support(hand)
		two.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		two.toggled.connect(func(on: bool) -> void:
			ws._push_undo()
			ws._grips.set_support(hand, on)
			ws._sync_pins()
			sync_weapon()
			ws._pose_edited()
			ws._redraw())
		body.add_child(two)
		var support: HSlider = SFUiKit.slider_row(body, "2nd hand", zone.x, zone.y, 0.005, grips.get_support(hand), func(v: float) -> void:
			if ws._grips.is_supported(hand):
				ws._grips.set_support(hand, true, v)
				ws._redraw(), " m")
		support.tooltip_text = "Point of the grip zone the second hand holds."
		support.drag_started.connect(ws._push_undo)
		support.drag_ended.connect(func(_c: bool) -> void: ws._pose_edited())
		weapon_sliders[hand] = [slide, two, support]
	sync_weapon()


## Length sliders for the weapons' stretch zones (#94): the change is kept in the pose, so a key can
## grow a blade for a special attack; between keys it blends.
func _build_stretch() -> void:
	var grips: SFGripRig = ws._grips
	var body: VBoxContainer = null
	for hand: StringName in grips.get_stretch_hands():
		for zone in grips.get_stretch_zones(hand):
			if body == null:
				body = SFUiKit.section(weapon_box, "Weapon length")
			var zone_name: String = zone.name
			var title: String = "%s %s" % ["R" if String(hand).begins_with("Right") else "L", zone_name]
			var slider: HSlider = SFUiKit.slider_row(body, title, minf(zone.min_length, zone.max_length), maxf(zone.min_length, zone.max_length), 0.005, grips.get_length(hand, zone_name), func(v: float) -> void:
				ws._grips.set_length(hand, zone_name, v)
				ws._statics.reload_weapons()
				ws._redraw(), " m")
			slider.tooltip_text = "Length of the weapon's \"%s\" stretch zone in this pose (the character's own: %.2f m). Keys blend it." % [zone_name, grips.get_base_length(hand, zone_name)]
			slider.drag_started.connect(ws._push_undo)
			slider.drag_ended.connect(func(_c: bool) -> void:
				sync_weapon()
				ws._pose_edited())
			stretch_sliders[[hand, zone_name]] = [slider, slider.get_parent().get_child(slider.get_index() + 1)]


## Shows the grip of the pose on the stage.
func sync_weapon() -> void:
	var grips: SFGripRig = ws._grips
	if grips == null:
		return
	for k: Array in stretch_sliders:
		var length: float = grips.get_length(k[0], k[1])
		(stretch_sliders[k][0] as HSlider).set_value_no_signal(length)
		(stretch_sliders[k][1] as Label).text = "%.2f m" % length
	for hand: StringName in weapon_sliders:
		var controls: Array = weapon_sliders[hand]
		# A stretched handle has a longer grip zone (#94).
		var zone: Vector2 = grips.get_zone(hand)
		for slider: HSlider in [controls[0], controls[2]]:
			slider.min_value = zone.x
			slider.max_value = zone.y
		(controls[0] as HSlider).set_value_no_signal(grips.get_slide(hand))
		(controls[1] as BaseButton).set_pressed_no_signal(grips.is_supported(hand))
		(controls[2] as HSlider).set_value_no_signal(grips.get_support(hand))
		(controls[2] as HSlider).editable = grips.is_supported(hand)


## Axis for a reverse grip, in the grip frame: across the handle and the forearm.
func _reverse_axis(hand: StringName) -> Vector3:
	var skeleton: Skeleton3D = ws._rig.skeleton
	var forearm: Vector3 = skeleton.get_bone_rest(skeleton.find_bone(hand)).origin.normalized()
	var axis: Vector3 = ws._grips.get_handle_axis(hand).cross(forearm)
	return axis.normalized() if axis.length() > 1e-4 else Vector3.RIGHT
