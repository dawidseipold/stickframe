@tool
class_name SFTimingPane
extends SFInspectorPane
## Timing tab (#96, #15): how the pose moves from the key at or before the playhead to the next
## key: the spacing chart and the inbetween mode for the whole pose; per body part folded away.

var inbetween_label: Label
## Spacing chart of the transition from the playhead's key (#15).
var spacing_card: SFSpacingCard
## Inbetween mode of the whole pose (#96).
var ease_whole: OptionButton
var parts_card: SFFoldCard
var part_figure: SFPartFigure
var part_strip: PanelContainer
var part_label: Label


func _init(workspace: SFPoseWorkspace) -> void:
	super(workspace, "TimingPane")
	inbetween_label = SFUiKit.label("", &"SFDimLabel")
	inbetween_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var panel: VBoxContainer = SFUiKit.section(self, "Inbetweens: this key to the next", [])
	panel.add_child(inbetween_label)
	spacing_card = SFSpacingCard.new()
	spacing_card.name = "SpacingCard"
	spacing_card.chart_changed.connect(ws.set_spacing_chart)
	panel.add_child(spacing_card)
	var whole_row := HBoxContainer.new()
	panel.add_child(whole_row)
	whole_row.add_child(SFUiKit.label("Whole pose", &"SFDimLabel"))
	ease_whole = OptionButton.new()
	ease_whole.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ease_whole.focus_mode = Control.FOCUS_NONE
	for mode: StringName in SFEasing.MODES:
		ease_whole.add_item(SFEasing.MODE_NAMES[mode])
	ease_whole.add_item("Spacing chart (above)")
	ease_whole.tooltip_text = "How the inbetweens move to the next key: even steps, slow at both keys, starting slow, ending slow, or the spacing chart above."
	ease_whole.item_selected.connect(func(i: int) -> void:
		if i >= SFEasing.MODES.size():
			ws.set_spacing_chart(spacing_card.chart_line.chart)
		else:
			ws.set_spacing(&"", SFEasing.MODES[i]))
	whole_row.add_child(ease_whole)
	SFUiKit.center_row(whole_row)
	var parts: VBoxContainer = SFUiKit.fold(self, "Per body part", false, [], "Own inbetween mode for a body part, e.g. one arm smooth while a leg eases in.")
	parts_card = parts.get_parent() as SFFoldCard
	# Pick a part on the figure, then its mode (#196): parts with their own mode are blue.
	var well := PanelContainer.new()
	well.theme_type_variation = &"SFWell"
	parts.add_child(well)
	part_figure = SFPartFigure.new()
	part_figure.name = "PartFigure"
	part_figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	part_figure.part_picked.connect(func(_part: StringName) -> void: ws._sync_inbetween_panel())
	well.add_child(part_figure)
	part_label = SFUiKit.label("", &"SFDimLabel")
	part_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parts.add_child(part_label)
	var items: Array = [[&"", "Like pose", "Like the whole pose: no own mode."]]
	for mode: StringName in SFEasing.MODES:
		items.append([&"", SFEasing.MODE_NAMES[mode].get_slice(" (", 0), SFEasing.MODE_NAMES[mode]])
	part_strip = SFUiKit.segmented(items, func(i: int) -> void:
		if not part_figure.picked.is_empty():
			ws.set_spacing(part_figure.picked, &"" if i == 0 else SFEasing.MODES[i - 1]))
	parts.add_child(part_strip)
	part_figure.picked = &"right_arm"


## Shows the inbetween settings of [param key] (the key whose section the playhead is in; null =
## none, the controls are off).
func sync(key: SFKey) -> void:
	var controls: Array[Control] = [ease_whole]
	controls.append_array(SFUiKit.segment_buttons(part_strip))
	for c in controls:
		(c as BaseButton).disabled = key == null
	inbetween_label.text = "Frames %d → next key." % key.frame if key != null else "Put a key first."
	if key == null:
		sync_spacing(null)
		return
	var whole: StringName = SFEasing.mode_of(key, &"")
	ease_whole.select(SFEasing.MODES.size() if whole == SFEasing.CHART else maxi(SFEasing.MODES.find(whole), 0))
	sync_spacing(key)
	var owned: Array = SFEasing.PARTS.keys().filter(func(part: StringName) -> bool: return SFEasing.MODES.has(key.part_spacing.get(part, &"")))
	part_figure.set_marked(owned)
	parts_card.set_summary("all like the whole pose" if owned.is_empty() else "%d with their own" % owned.size())
	var picked: StringName = part_figure.picked
	var own: StringName = key.part_spacing.get(picked, &"")
	SFUiKit.select_segment(part_strip, SFEasing.MODES.find(own) + 1 if SFEasing.MODES.has(own) else 0)
	part_label.text = "%s: %s" % [SFEasing.PART_NAMES[picked], SFEasing.MODE_NAMES[own].to_lower() if SFEasing.MODES.has(own) else "like the whole pose"]


func sync_spacing(key: SFKey) -> void:
	if spacing_card == null or not spacing_card.is_node_ready():
		return
	var span: int = ws._span_after(key) if key != null else 0
	spacing_card.set_chart(SFSpacing.chart_of(key, span) if span > 0 else PackedFloat32Array(), span > 0)
