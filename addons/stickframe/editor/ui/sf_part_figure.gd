@tool
class_name SFPartFigure
extends Control
## A small figure, seen from the front, whose body parts can be picked (#196): torso, head, arms,
## legs, the weapon in the right hand and the figure's place (the ground line under it). Parts named
## in [method set_marked] are drawn in the accent colour (e.g. they have their own inbetween mode);
## the picked one is drawn thicker and white. Parts follow [constant SFEasing.PARTS].

signal part_picked(part: StringName)

## Segments of each part in a 160 × 170 box (character's right on the viewer's left).
const SEGMENTS: Dictionary[StringName, Array] = {
	&"torso": [[Vector2(80, 44), Vector2(80, 96)]],
	&"head": [[Vector2(80, 36), Vector2(80, 40)]],
	&"right_arm": [[Vector2(80, 50), Vector2(58, 72)], [Vector2(58, 72), Vector2(48, 96)]],
	&"left_arm": [[Vector2(80, 50), Vector2(102, 72)], [Vector2(102, 72), Vector2(112, 96)]],
	&"right_leg": [[Vector2(80, 96), Vector2(68, 126)], [Vector2(68, 126), Vector2(64, 152)]],
	&"left_leg": [[Vector2(80, 96), Vector2(92, 126)], [Vector2(92, 126), Vector2(96, 152)]],
	SFEasing.WEAPON: [[Vector2(48, 96), Vector2(22, 40)]],
	SFEasing.FIGURE: [[Vector2(30, 162), Vector2(130, 162)]],
}
const HEAD_CENTRE: Vector2 = Vector2(80, 24)
const HEAD_RADIUS: float = 12.0
const BOX: Vector2 = Vector2(160, 170)

@export var line_width: float = 3.0
## How close (in box units) a click must be to a part.
@export var pick_reach: float = 9.0

var picked: StringName = &""
var _marked: Dictionary[StringName, bool] = {}
var _hover: StringName = &""


func _init() -> void:
	custom_minimum_size = Vector2(SFUiKit.px(160), SFUiKit.px(170))
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = " "


## Parts drawn in the accent colour.
func set_marked(parts: Array) -> void:
	_marked.clear()
	for p: StringName in parts:
		_marked[p] = true
	queue_redraw()


func is_marked(part: StringName) -> bool:
	return _marked.get(part, false)


## Picks [param part] as a click would (emits [signal part_picked]).
func pick(part: StringName) -> void:
	picked = part
	queue_redraw()
	part_picked.emit(part)


func _scale() -> float:
	return minf(size.x / BOX.x, size.y / BOX.y)


func _to_local(p: Vector2) -> Vector2:
	return size * 0.5 + (p - BOX * 0.5) * _scale()


## The part under [param local] (&"" = none).
func part_at(local: Vector2) -> StringName:
	var s: float = _scale()
	if s <= 0.0:
		return &""
	var p: Vector2 = (local - size * 0.5) / s + BOX * 0.5
	if p.distance_to(HEAD_CENTRE) <= HEAD_RADIUS + pick_reach * 0.5:
		return &"head"
	var best: StringName = &""
	var best_d: float = pick_reach
	for part: StringName in SEGMENTS:
		for seg: Array in SEGMENTS[part]:
			var d: float = Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1]).distance_to(p)
			if d < best_d:
				best_d = d
				best = part
	return best


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm != null:
		var h: StringName = part_at(mm.position)
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not h.is_empty() else Control.CURSOR_ARROW
			queue_redraw()
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var part: StringName = part_at(mb.position)
		if not part.is_empty():
			pick(part)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and not _hover.is_empty():
		_hover = &""
		queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	var part: StringName = part_at(at)
	if part.is_empty():
		return "Click a body part to give it its own inbetween mode. Blue parts have their own."
	return "%s: %s" % [SFEasing.PART_NAMES[part], "own mode" if is_marked(part) else "like the whole pose"]


func _colour(part: StringName) -> Color:
	var st: SFUiStyle = SFUiKit.style
	if part == picked:
		return Color.WHITE
	if is_marked(part):
		return st.accent
	return st.text if part == _hover else st.text_dim


func _draw() -> void:
	var s: float = _scale()
	for part: StringName in SEGMENTS:
		var w: float = line_width * s * (1.8 if part == picked else 1.0)
		for seg: Array in SEGMENTS[part]:
			draw_line(_to_local(seg[0]), _to_local(seg[1]), _colour(part), w, true)
	var hw: float = line_width * s * (1.8 if picked == &"head" else 1.0)
	draw_circle(_to_local(HEAD_CENTRE), HEAD_RADIUS * s, _colour(&"head"), false, hw, true)
