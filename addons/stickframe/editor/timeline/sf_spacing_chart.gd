@tool
class_name SFSpacingChart
extends Control
## A spacing chart line (#15): this key on the left, the next key on the right, one tick per drawn
## inbetween at its share of the way. Ticks can be dragged (they never pass their neighbours).

## A tick was dragged: the whole chart after the drag.
signal edited(chart: PackedFloat32Array)

var chart := PackedFloat32Array():
	set(value):
		chart = value
		queue_redraw()
var editable: bool = true
## Tick being dragged, or -1.
var _drag: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Spacing chart: this key (left) to the next (right). Close ticks = slow, far apart = fast. Drag a tick to move that drawing."


func _margin() -> float:
	return SFUiKit.px(14)


## Screen x of share [param p] of the way.
func x_of(p: float) -> float:
	return lerpf(_margin(), size.x - _margin(), clampf(p, 0.0, 1.0))


func _share_at(x: float) -> float:
	return clampf(inverse_lerp(_margin(), size.x - _margin(), x), 0.0, 1.0)


func _draw() -> void:
	var st: SFUiStyle = SFUiKit.style
	var mid: float = size.y * 0.5
	draw_line(Vector2(x_of(0.0), mid), Vector2(x_of(1.0), mid), Color(st.text_dim, 0.7), 2.0)
	for p: float in [0.0, 1.0]:
		var c := Vector2(x_of(p), mid)
		var r: float = SFUiKit.px(6)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), st.caution)
	var font: Font = get_theme_default_font()
	var fs: int = SFUiKit.px(11)
	draw_string(font, Vector2(x_of(0.0) - SFUiKit.px(4), size.y - 2), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, st.text_dim)
	draw_string(font, Vector2(x_of(1.0) - SFUiKit.px(4), size.y - 2), "B", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, st.text_dim)
	for i in chart.size():
		var x: float = x_of(chart[i])
		var colour: Color = st.accent if i == _drag else st.text
		draw_line(Vector2(x, mid - SFUiKit.px(10)), Vector2(x, mid + SFUiKit.px(10)), colour, 2.0)
		draw_string(font, Vector2(x - SFUiKit.px(3), mid - SFUiKit.px(12)), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, SFUiKit.px(9), Color(st.text_dim, 0.8))


func _gui_input(event: InputEvent) -> void:
	if not editable:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_drag = tick_at(mb.position.x)
		else:
			_drag = -1
		queue_redraw()
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _drag >= 0:
		drag_tick(_drag, _share_at(mm.position.x))
		accept_event()


## The tick nearest [param x] (within a few pixels), or -1.
func tick_at(x: float) -> int:
	var best: int = -1
	var best_d: float = SFUiKit.px(10)
	for i in chart.size():
		var d: float = absf(x_of(chart[i]) - x)
		if d < best_d:
			best_d = d
			best = i
	return best


## Moves tick [param i] to share [param p], kept between its neighbours, and reports the chart.
func drag_tick(i: int, p: float) -> void:
	if i < 0 or i >= chart.size():
		return
	var lo: float = chart[i - 1] if i > 0 else 0.0
	var hi: float = chart[i + 1] if i + 1 < chart.size() else 1.0
	var c: PackedFloat32Array = chart.duplicate()
	c[i] = clampf(p, lo, hi)
	chart = c
	edited.emit(c)
