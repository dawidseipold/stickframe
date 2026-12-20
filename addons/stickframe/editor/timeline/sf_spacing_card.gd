@tool
class_name SFSpacingCard
extends PanelContainer
## The spacing chart of one transition (#15), drawn the classic way: a line from this key to the
## next with a tick per drawn inbetween (close ticks = slow, far apart = fast). Drag a tick to
## move that drawing; the preset strip fills the chart with halves towards a key (1/2, 1/4, 1/8,
## 1/16), at both keys, even or a snap.

## The user changed the chart (preset or drag): the new positions, 0..1 in order.
signal chart_changed(chart: PackedFloat32Array)

const DEPTHS: Array = [[1, "½", "Halves: the drawings next to the key sit at 1/2 of the way."],
	[2, "¼", "Down to 1/4: two halvings next to the key."],
	[3, "⅛", "Down to 1/8: three halvings next to the key."],
	[4, "¹⁄₁₆", "Down to 1/16: four halvings next to the key (heavy)."]]
const FAVOURS: Array = [[SFSpacing.FAVOUR_START, "This key", "The drawings crowd towards this key: it leaves slowly."],
	[SFSpacing.FAVOUR_BOTH, "Both", "Slow out of this key and slow into the next."],
	[SFSpacing.FAVOUR_END, "Next key", "The drawings crowd towards the next key: it slows into it."]]

var chart_line: SFSpacingChart
var _favour_strip: PanelContainer
var _depth_strip: PanelContainer
var _count_label: Label
var _favour: StringName = SFSpacing.FAVOUR_END
var _depth: int = 3
var _count: int = 0


func _init() -> void:
	theme_type_variation = &"SFWell"


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", SFUiKit.px(6))
	add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(SFUiKit.label("Spacing chart", &"SFSectionLabel"))
	header.add_child(SFUiKit.spacer())
	_count_label = SFUiKit.label("", &"SFDimLabel")
	header.add_child(_count_label)
	chart_line = SFSpacingChart.new()
	chart_line.custom_minimum_size = Vector2(0, SFUiKit.px(54))
	chart_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_line.edited.connect(func(c: PackedFloat32Array) -> void: chart_changed.emit(c))
	box.add_child(chart_line)
	var favour_items: Array = []
	for f: Array in FAVOURS:
		favour_items.append([&"", f[1], f[2]])
	_favour_strip = SFUiKit.segmented(favour_items, func(i: int) -> void:
		_favour = FAVOURS[i][0]
		_emit_preset())
	box.add_child(_favour_strip)
	var row := HBoxContainer.new()
	box.add_child(row)
	var depth_items: Array = []
	for d: Array in DEPTHS:
		depth_items.append([&"", d[1], d[2]])
	_depth_strip = SFUiKit.segmented(depth_items, func(i: int) -> void:
		_depth = DEPTHS[i][0]
		_emit_preset())
	_depth_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_depth_strip)
	row.add_child(SFUiKit.button("Even", &"", "The same distance every drawing (mechanical: rarely right for a body).", func() -> void: chart_changed.emit(SFSpacing.of_mode(SFEasing.EVEN, _count, _count + 1, 1)), &"SFChipButton"))
	row.add_child(SFUiKit.button("Snap", &"", "Almost all the motion in the last drawing.", func() -> void: chart_changed.emit(SFSpacing.snap(_count)), &"SFChipButton"))
	SFUiKit.center_row(row)
	SFUiKit.select_segment(_favour_strip, 2)
	SFUiKit.select_segment(_depth_strip, 2)


## Shows [param chart] ([param editable] = there is a transition to edit).
func set_chart(chart: PackedFloat32Array, editable: bool) -> void:
	_count = chart.size()
	_count_label.text = "no inbetweens" if _count == 0 else "%d inbetween%s" % [_count, "" if _count == 1 else "s"]
	chart_line.chart = chart
	chart_line.editable = editable
	for b: Button in SFUiKit.segment_buttons(_favour_strip) + SFUiKit.segment_buttons(_depth_strip):
		b.disabled = not editable or _count == 0


## The chart of the preset now picked in the strips.
func preset_chart() -> PackedFloat32Array:
	return SFSpacing.halves(_favour, _depth, _count)


## Picks a preset as if clicked: [param favour] and [param depth] (1..4).
func pick_preset(favour: StringName, depth: int) -> void:
	_favour = favour
	_depth = clampi(depth, 1, SFSpacing.MAX_DEPTH)
	SFUiKit.select_segment(_favour_strip, FAVOURS.map(func(f: Array) -> StringName: return f[0]).find(favour))
	SFUiKit.select_segment(_depth_strip, _depth - 1)
	_emit_preset()


func _emit_preset() -> void:
	if _count > 0:
		chart_changed.emit(preset_chart())
