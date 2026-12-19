@tool
class_name SFWeaponCanvas
extends Control
## The drawing board of the weapon creator (#10): the weapon as seen from the character's right
## side, X (towards the tip) to the right, Y up. Draw parts as outlines, place the grip zone,
## grips A and B, tips, edges and the balance point. Editor-only.
##
## Mouse: left = edit with the current tool, right = delete the point / tip / edge under the cursor,
## middle drag = pan, wheel = zoom at the cursor. Shape tool: drag a corner to move it, drag an edge
## to add a corner there, drag inside a part to move the whole part, Ctrl+click adds a corner at the
## end of the selected outline (a new part starts this way), click a part to select it.

enum Tool { SHAPE, GRIP_ZONE, GRIP_A, GRIP_B, TIP, EDGE, BALANCE, PAINT, STRETCH }
const TOOL_NAMES: PackedStringArray = ["Shape", "Grip zone", "Grip A", "Grip B", "Tip", "Edge", "Balance", "Density", "Stretch"]
const TOOL_HINTS: PackedStringArray = [
	"Drag corners or edges, drag inside to move the part, Ctrl+click adds a corner, right click deletes one.",
	"Drag along the handle to mark where a hand may hold it.",
	"Click where the leading hand holds it (fist centre; claws: the wrist).",
	"Click where the second hand holds it (on the handle line).",
	"Click to add a tip, drag to move it, right click to delete.",
	"Drag from one end of a cutting edge to the other; right click deletes.",
	"Drag where the centre of mass should be (density shifts along the weapon).",
	"Paint density: drag = heavier (Shift = lighter), right click removes dabs under the cursor.",
	"Drag along the weapon to mark a stretch that may change length (handle, blade); drag an end to resize, click to select, right click deletes.",
]

## About to change the weapon (the workspace takes an undo snapshot).
signal about_to_edit
## The weapon changed. [param shape] is true when the outline or a part changed (mass must be redone).
signal edited(shape: bool)
## The selected part changed.
signal part_selected(index: int)
## The selected stretch zone changed (#94).
signal stretch_selected(index: int)

var settings: SFWeaponCreatorSettings
var weapon: SFWeapon:
	set(value):
		weapon = value
		part_index = 0 if weapon != null and not weapon.parts.is_empty() else -1
		stretch_index = 0 if weapon != null and not weapon.stretches.is_empty() else -1
		queue_redraw()
var tool: Tool = Tool.SHAPE:
	set(value):
		tool = value
		queue_redraw()
var snap: bool = true:
	set(value):
		snap = value
		queue_redraw()
var part_index: int = -1:
	set(value):
		part_index = value
		part_selected.emit(value)
		queue_redraw()
## Selected stretch zone (#94), -1 = none.
var stretch_index: int = -1:
	set(value):
		stretch_index = value
		stretch_selected.emit(value)
		queue_redraw()
## Last mass properties (SFWeaponBuilder.compute_mass), drawn as markers.
## Density brush: radius (m) and strength per dab (+ heavier, − lighter).
var brush_radius: float = 0.05
var brush_strength: float = 0.5
var props: Dictionary = {}:
	set(value):
		props = value
		queue_redraw()

var _zoom: float = 400.0
## Screen position of the weapon frame's origin.
var _origin: Vector2 = Vector2(200, 200)
## Current drag: {kind, part, index, start (weapon), last (weapon)}.
var _drag: Dictionary = {}
var _panning: bool = false


func _init(p_settings: SFWeaponCreatorSettings = null) -> void:
	settings = p_settings if p_settings != null else SFWeaponCreatorSettings.new()
	_zoom = settings.default_zoom
	brush_radius = settings.brush_radius
	brush_strength = settings.brush_strength
	snap = settings.snap_enabled
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	mouse_filter = Control.MOUSE_FILTER_STOP


# --- View -----------------------------------------------------------------------------------------

func to_screen(p: Vector2) -> Vector2:
	return _origin + Vector2(p.x, -p.y) * _zoom


func to_weapon(s: Vector2) -> Vector2:
	var p: Vector2 = (s - _origin) / _zoom
	return Vector2(p.x, -p.y)


func get_zoom() -> float:
	return _zoom


## Frames the whole weapon in the canvas.
func fit() -> void:
	var r: Rect2 = _bounds()
	var avail: Vector2 = size * 0.8
	if r.size.x <= 0.0 or avail.x <= 0.0 or avail.y <= 0.0:
		_origin = size * 0.5
		queue_redraw()
		return
	_zoom = clampf(minf(avail.x / maxf(r.size.x, 0.01), avail.y / maxf(r.size.y, 0.01)), settings.min_zoom, settings.max_zoom)
	var centre: Vector2 = r.get_center()
	_origin = size * 0.5 - Vector2(centre.x, -centre.y) * _zoom
	queue_redraw()


func _bounds() -> Rect2:
	var r := Rect2()
	var first: bool = true
	if weapon == null:
		return r
	var pts := PackedVector2Array([Vector2(weapon.grip_a.x, weapon.grip_a.y)])
	for part in weapon.parts:
		pts.append_array(part.outline)
	for p in pts:
		if first:
			r = Rect2(p, Vector2.ZERO)
			first = false
		else:
			r = r.expand(p)
	return r


func snapped_point(p: Vector2) -> Vector2:
	return p.snapped(Vector2.ONE * settings.snap_size) if snap else p


# --- Input ----------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if weapon == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				_zoom_at(mb.position, 1.15 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = mb.pressed
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				grab_focus()
				_press(mb.position, mb.ctrl_pressed, mb.shift_pressed)
			else:
				_release()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_delete_at(mb.position)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _panning:
			_origin += mm.relative
			queue_redraw()
		elif not _drag.is_empty():
			_drag_to(mm.position)
		accept_event()


func _zoom_at(at: Vector2, factor: float) -> void:
	var before: Vector2 = to_weapon(at)
	_zoom = clampf(_zoom * factor, settings.min_zoom, settings.max_zoom)
	_origin += at - to_screen(before)
	queue_redraw()


func _press(at: Vector2, ctrl: bool, shift: bool = false) -> void:
	var p: Vector2 = snapped_point(to_weapon(at))
	match tool:
		Tool.SHAPE:
			_press_shape(at, p, ctrl)
		Tool.GRIP_ZONE:
			about_to_edit.emit()
			var zone: Vector2 = weapon.grip_zone
			if absf(to_screen(Vector2(zone.x, weapon.grip_a.y)).x - at.x) < settings.pick_radius:
				_drag = {&"kind": &"zone_lo"}
			elif absf(to_screen(Vector2(zone.y, weapon.grip_a.y)).x - at.x) < settings.pick_radius:
				_drag = {&"kind": &"zone_hi"}
			else:
				weapon.grip_zone = Vector2(p.x, p.x)
				_drag = {&"kind": &"zone_hi"}
			edited.emit(false)
		Tool.GRIP_A:
			about_to_edit.emit()
			_drag = {&"kind": &"grip_a"}
			_drag_to(at)
		Tool.GRIP_B:
			about_to_edit.emit()
			_drag = {&"kind": &"grip_b"}
			_drag_to(at)
		Tool.TIP:
			about_to_edit.emit()
			var i: int = _pick_point(weapon.tip_points, at)
			if i < 0:
				weapon.tip_points.append(Vector3(p.x, p.y, 0.0))
				i = weapon.tip_points.size() - 1
				edited.emit(false)
			_drag = {&"kind": &"tip", &"index": i}
		Tool.EDGE:
			about_to_edit.emit()
			var i: int = _pick_point(weapon.edge_points, at)
			if i < 0:
				weapon.edge_points.append(Vector3(p.x, p.y, 0.0))
				weapon.edge_points.append(Vector3(p.x, p.y, 0.0))
				i = weapon.edge_points.size() - 1
				edited.emit(false)
			_drag = {&"kind": &"edge", &"index": i}
		Tool.BALANCE:
			about_to_edit.emit()
			weapon.balance_enabled = true
			_drag = {&"kind": &"balance"}
			_drag_to(at)
		Tool.PAINT:
			about_to_edit.emit()
			_drag = {&"kind": &"paint", &"sign": -1.0 if shift else 1.0}
			_dab(to_weapon(at))
		Tool.STRETCH:
			_press_stretch(at, p)
	queue_redraw()


## Stretch tool: grab an end of a zone, select the zone under the cursor, or start a new one.
func _press_stretch(at: Vector2, p: Vector2) -> void:
	for i in weapon.stretches.size():
		var z: SFWeaponStretch = weapon.stretches[i]
		for end: StringName in [&"from", &"to"]:
			if absf(to_screen(Vector2(z.get(end), 0.0)).x - at.x) < settings.pick_radius:
				about_to_edit.emit()
				stretch_index = i
				_drag = {&"kind": &"stretch", &"index": i, &"end": end}
				return
	var inside: int = pick_stretch(at)
	if inside >= 0:
		stretch_index = inside
		return
	about_to_edit.emit()
	var zone := SFWeaponStretch.new()
	zone.name = _new_stretch_name()
	zone.from = p.x
	zone.to = p.x
	var zones: Array[SFWeaponStretch] = weapon.stretches.duplicate()
	zones.append(zone)
	weapon.stretches = zones
	stretch_index = zones.size() - 1
	_drag = {&"kind": &"stretch", &"index": stretch_index, &"end": &"to", &"new": true}
	edited.emit(false)


## Index of the stretch zone under [param at] (screen), or -1.
func pick_stretch(at: Vector2) -> int:
	var x: float = to_weapon(at).x
	for i in weapon.stretches.size():
		var z: SFWeaponStretch = weapon.stretches[i]
		if x >= minf(z.from, z.to) and x <= maxf(z.from, z.to):
			return i
	return -1


func _new_stretch_name() -> String:
	var n: int = weapon.stretches.size() + 1
	while weapon.get_stretch("Stretch %d" % n) != null:
		n += 1
	return "Stretch %d" % n


## Adds one dab of the density brush (dabs closer than a third of the radius are skipped).
func _dab(p: Vector2) -> void:
	var last: Variant = _drag.get(&"last_dab")
	if last != null and (last as Vector2).distance_to(p) < brush_radius / 3.0:
		return
	_drag[&"last_dab"] = p
	weapon.density_paint.append(Vector4(p.x, p.y, brush_radius, brush_strength * float(_drag.get(&"sign", 1.0))))
	edited.emit(true)


func _press_shape(at: Vector2, p: Vector2, ctrl: bool) -> void:
	# A corner of the selected part first, then any part's corner.
	var order: Array[int] = []
	if part_index >= 0 and part_index < weapon.parts.size():
		order.append(part_index)
	for i in weapon.parts.size():
		if i != part_index:
			order.append(i)
	for i in order:
		var v: int = _pick_vertex(weapon.parts[i].outline, at)
		if v >= 0:
			about_to_edit.emit()
			if part_index != i:
				part_index = i
			_drag = {&"kind": &"vertex", &"part": i, &"index": v}
			return
	var part: SFWeaponPart = _selected_part()
	if part != null and ctrl:
		about_to_edit.emit()
		var outline: PackedVector2Array = part.outline
		outline.append(p)
		part.outline = outline
		_drag = {&"kind": &"vertex", &"part": part_index, &"index": outline.size() - 1}
		edited.emit(true)
		return
	if part != null and part.outline.size() >= 2:
		var e: int = _pick_edge(part.outline, at)
		if e >= 0:
			about_to_edit.emit()
			var outline: PackedVector2Array = part.outline
			outline.insert(e + 1, p)
			part.outline = outline
			_drag = {&"kind": &"vertex", &"part": part_index, &"index": e + 1}
			edited.emit(true)
			return
	# Inside a part: select it and move it whole (topmost = last drawn first).
	var w: Vector2 = to_weapon(at)
	for i in range(weapon.parts.size() - 1, -1, -1):
		var outline: PackedVector2Array = weapon.parts[i].outline
		if outline.size() >= 3 and Geometry2D.is_point_in_polygon(w, outline):
			about_to_edit.emit()
			if part_index != i:
				part_index = i
			_drag = {&"kind": &"part", &"part": i, &"last": p}
			return
	if part != null and part.outline.is_empty():
		about_to_edit.emit()
		part.outline = PackedVector2Array([p])
		_drag = {&"kind": &"vertex", &"part": part_index, &"index": 0}
		edited.emit(true)


func _drag_to(at: Vector2) -> void:
	var p: Vector2 = snapped_point(to_weapon(at))
	var kind: StringName = _drag.get(&"kind", &"")
	match kind:
		&"vertex":
			var part: SFWeaponPart = weapon.parts[_drag[&"part"]]
			var outline: PackedVector2Array = part.outline
			outline[_drag[&"index"]] = p
			part.outline = outline
			edited.emit(true)
		&"part":
			var d: Vector2 = p - (_drag[&"last"] as Vector2)
			if not d.is_zero_approx():
				var part: SFWeaponPart = weapon.parts[_drag[&"part"]]
				var outline: PackedVector2Array = part.outline
				for i in outline.size():
					outline[i] += d
				part.outline = outline
				_drag[&"last"] = p
				edited.emit(true)
		&"zone_lo", &"zone_hi":
			var zone: Vector2 = weapon.grip_zone
			if kind == &"zone_lo":
				zone.x = p.x
			else:
				zone.y = p.x
			weapon.grip_zone = zone
			edited.emit(false)
		&"grip_a":
			weapon.grip_a = Vector3(p.x, p.y, 0.0)
			weapon.grip_b.y = p.y
			edited.emit(true)
		&"grip_b":
			weapon.grip_b = Vector3(p.x, weapon.grip_a.y, 0.0)
			edited.emit(false)
		&"tip":
			weapon.tip_points[_drag[&"index"]] = Vector3(p.x, p.y, 0.0)
			edited.emit(false)
		&"edge":
			weapon.edge_points[_drag[&"index"]] = Vector3(p.x, p.y, 0.0)
			edited.emit(false)
		&"balance":
			weapon.balance_point = p.x
			edited.emit(true)
		&"paint":
			_dab(to_weapon(at))
		&"stretch":
			weapon.stretches[_drag[&"index"]].set(_drag[&"end"], p.x)
			edited.emit(false)
	queue_redraw()


func _release() -> void:
	if _drag.get(&"kind", &"") == &"edge":
		# A click without a drag leaves a zero-length edge: drop it.
		var i: int = _drag[&"index"]
		var a: int = i - (i % 2)
		if weapon.edge_points[a].is_equal_approx(weapon.edge_points[a + 1]):
			weapon.edge_points.remove_at(a + 1)
			weapon.edge_points.remove_at(a)
			edited.emit(false)
	if _drag.get(&"kind", &"").begins_with("zone"):
		var zone: Vector2 = weapon.grip_zone
		if zone.x > zone.y:
			weapon.grip_zone = Vector2(zone.y, zone.x)
			edited.emit(false)
	if _drag.get(&"kind", &"") == &"stretch":
		_release_stretch(_drag[&"index"], _drag.get(&"new", false))
	_drag = {}
	queue_redraw()


## Keeps a zone's ends in order; a new zone starts with limits from half to twice its length, and a
## click without a drag drops it.
func _release_stretch(i: int, is_new: bool) -> void:
	var z: SFWeaponStretch = weapon.stretches[i]
	if z.from > z.to:
		var a: float = z.to
		z.to = z.from
		z.from = a
	var length: float = z.get_rest_length()
	if length < 1e-4:
		var zones: Array[SFWeaponStretch] = weapon.stretches.duplicate()
		zones.remove_at(i)
		weapon.stretches = zones
		stretch_index = mini(i, zones.size() - 1)
	elif is_new:
		z.min_length = snappedf(length * 0.5, 0.001)
		z.max_length = snappedf(length * 2.0, 0.001)
	edited.emit(false)


func _delete_at(at: Vector2) -> void:
	match tool:
		Tool.SHAPE:
			var part: SFWeaponPart = _selected_part()
			if part == null:
				return
			var v: int = _pick_vertex(part.outline, at)
			if v >= 0:
				about_to_edit.emit()
				var outline: PackedVector2Array = part.outline
				outline.remove_at(v)
				part.outline = outline
				edited.emit(true)
		Tool.TIP:
			var i: int = _pick_point(weapon.tip_points, at)
			if i >= 0:
				about_to_edit.emit()
				weapon.tip_points.remove_at(i)
				edited.emit(false)
		Tool.EDGE:
			for s in range(0, weapon.edge_points.size() - 1, 2):
				var a: Vector2 = to_screen(_v2(weapon.edge_points[s]))
				var b: Vector2 = to_screen(_v2(weapon.edge_points[s + 1]))
				if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < settings.pick_radius:
					about_to_edit.emit()
					weapon.edge_points.remove_at(s + 1)
					weapon.edge_points.remove_at(s)
					edited.emit(false)
					break
		Tool.BALANCE:
			about_to_edit.emit()
			weapon.balance_enabled = false
			edited.emit(true)
		Tool.STRETCH:
			var i: int = pick_stretch(at)
			if i >= 0:
				about_to_edit.emit()
				var zones: Array[SFWeaponStretch] = weapon.stretches.duplicate()
				zones.remove_at(i)
				weapon.stretches = zones
				stretch_index = mini(stretch_index, zones.size() - 1)
				edited.emit(false)
		Tool.PAINT:
			var w: Vector2 = to_weapon(at)
			var kept := PackedVector4Array()
			for dab in weapon.density_paint:
				if Vector2(dab.x, dab.y).distance_to(w) > dab.z:
					kept.append(dab)
			if kept.size() != weapon.density_paint.size():
				about_to_edit.emit()
				weapon.density_paint = kept
				edited.emit(true)
	queue_redraw()


func _selected_part() -> SFWeaponPart:
	return weapon.parts[part_index] if weapon != null and part_index >= 0 and part_index < weapon.parts.size() else null


func _pick_vertex(outline: PackedVector2Array, at: Vector2) -> int:
	var best: int = -1
	var best_d: float = settings.pick_radius
	for i in outline.size():
		var d: float = to_screen(outline[i]).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


func _pick_edge(outline: PackedVector2Array, at: Vector2) -> int:
	var best: int = -1
	var best_d: float = settings.pick_radius
	var n: int = outline.size()
	for i in n:
		var a: Vector2 = to_screen(outline[i])
		var b: Vector2 = to_screen(outline[(i + 1) % n])
		var d: float = Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


func _pick_point(points: PackedVector3Array, at: Vector2) -> int:
	var best: int = -1
	var best_d: float = settings.pick_radius
	for i in points.size():
		var d: float = to_screen(_v2(points[i])).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


static func _v2(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y)


# --- Drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), settings.background)
	_draw_grid()
	if weapon == null:
		return
	var font: Font = get_theme_default_font()
	_draw_stretches(font)
	for i in weapon.parts.size():
		_draw_part(weapon.parts[i], i == part_index)
	for dab in weapon.density_paint:
		var colour: Color = settings.paint_heavy if dab.w > 0.0 else settings.paint_light
		draw_circle(to_screen(Vector2(dab.x, dab.y)), dab.z * _zoom, Color(colour, clampf(absf(dab.w) * 0.12, 0.03, 0.25)))
	_draw_points(font)
	_draw_mass(font)
	draw_string(font, Vector2(8, 18), TOOL_HINTS[tool], HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, 12, Color(1, 1, 1, 0.6))
	var r: Rect2 = _bounds()
	draw_string(font, Vector2(8, size.y - 10), "Length %.2f m, width %.2f m, %s" % [r.size.x, r.size.y, "pixel snap %.1f cm" % (settings.snap_size * 100.0) if snap else "no snap"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6))


## Stretch zones (#94): a band across the drawing between the zone's ends, with its name and limits.
func _draw_stretches(font: Font) -> void:
	for i in weapon.stretches.size():
		var z: SFWeaponStretch = weapon.stretches[i]
		var a: float = to_screen(Vector2(minf(z.from, z.to), 0.0)).x
		var b: float = to_screen(Vector2(maxf(z.from, z.to), 0.0)).x
		var selected: bool = i == stretch_index
		draw_rect(Rect2(a, 0.0, b - a, size.y), Color(settings.stretch, 0.16 if selected else 0.08))
		var line := Color(settings.stretch, 0.9 if selected else 0.5)
		draw_dashed_line(Vector2(a, 0.0), Vector2(a, size.y), line, 2.0 if selected else 1.0, 6.0)
		draw_dashed_line(Vector2(b, 0.0), Vector2(b, size.y), line, 2.0 if selected else 1.0, 6.0)
		draw_string(font, Vector2(a + 4.0, 36.0), "%s %.0f cm (%.0f-%.0f)" % [z.name, z.get_rest_length() * 100.0, z.min_length * 100.0, z.max_length * 100.0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, line)


func _draw_grid() -> void:
	var lo: Vector2 = to_weapon(Vector2(0, size.y))
	var hi: Vector2 = to_weapon(Vector2(size.x, 0))
	for step_info: Array in [[settings.snap_size, settings.grid_minor], [settings.major_grid, settings.grid_major]]:
		var step: float = step_info[0]
		if step * _zoom < 6.0:
			continue
		var x: float = floorf(lo.x / step) * step
		while x <= hi.x:
			var sx: float = to_screen(Vector2(x, 0)).x
			draw_line(Vector2(sx, 0), Vector2(sx, size.y), step_info[1])
			x += step
		var y: float = floorf(lo.y / step) * step
		while y <= hi.y:
			var sy: float = to_screen(Vector2(0, y)).y
			draw_line(Vector2(0, sy), Vector2(size.x, sy), step_info[1])
			y += step
	var o: Vector2 = to_screen(Vector2.ZERO)
	draw_line(Vector2(0, o.y), Vector2(size.x, o.y), settings.axis)
	draw_line(Vector2(o.x, 0), Vector2(o.x, size.y), settings.axis)


func _draw_part(part: SFWeaponPart, selected: bool) -> void:
	var pts := PackedVector2Array()
	for p in part.outline:
		pts.append(to_screen(p))
	var valid: bool = part.is_valid()
	if valid:
		var tris: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
		var colour: Color = settings.part_selected if selected else settings.part_fill
		for i in range(0, tris.size(), 3):
			draw_colored_polygon(PackedVector2Array([pts[tris[i]], pts[tris[i + 1]], pts[tris[i + 2]]]), colour)
	if pts.size() >= 2:
		var loop: PackedVector2Array = pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, settings.vertex if valid else settings.part_invalid, 2.0 if selected else 1.0, true)
	if selected:
		for p in pts:
			draw_rect(Rect2(p - Vector2(3.5, 3.5), Vector2(7, 7)), settings.vertex)


func _draw_points(font: Font) -> void:
	var w: SFWeapon = weapon
	if not w.is_fist_mounted():
		var a: Vector2 = to_screen(Vector2(w.grip_zone.x, w.grip_a.y))
		var b: Vector2 = to_screen(Vector2(w.grip_zone.y, w.grip_a.y))
		draw_line(a, b, settings.grip_zone, 6.0)
		draw_line(a + Vector2(0, -8), a + Vector2(0, 8), settings.grip_zone, 2.0)
		draw_line(b + Vector2(0, -8), b + Vector2(0, 8), settings.grip_zone, 2.0)
	_marker(font, to_screen(_v2(w.grip_a)), "A", settings.grip_point)
	if w.allows_second_hand():
		_marker(font, to_screen(_v2(w.grip_b)), "B", settings.grip_point)
	for t in w.tip_points:
		var p: Vector2 = to_screen(_v2(t))
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(7, 0), p + Vector2(0, 7), p + Vector2(-7, 0)]), settings.tip)
	for s in range(0, w.edge_points.size() - 1, 2):
		var a: Vector2 = to_screen(_v2(w.edge_points[s]))
		var b: Vector2 = to_screen(_v2(w.edge_points[s + 1]))
		draw_line(a, b, settings.edge, 3.0)
		draw_circle(a, 3.0, settings.edge)
		draw_circle(b, 3.0, settings.edge)


func _draw_mass(font: Font) -> void:
	if props.is_empty() or float(props.get(&"mass", 0.0)) <= 0.0:
		return
	var c: Vector2 = to_screen(_v2(props[&"centre_of_mass"]))
	draw_circle(c, 8.0, Color(0, 0, 0, 0.75))
	draw_arc(c, 8.0, 0.0, TAU, 24, settings.centre_of_mass, 2.0, true)
	draw_line(c - Vector2(8, 0), c + Vector2(8, 0), settings.centre_of_mass, 1.5)
	draw_line(c - Vector2(0, 8), c + Vector2(0, 8), settings.centre_of_mass, 1.5)
	draw_string(font, c + Vector2(10, -10), "CoM", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, settings.centre_of_mass)
	var s3: Vector3 = props.get(&"sweet_spot", Vector3.ZERO)
	if not s3.is_zero_approx():
		var s: Vector2 = to_screen(_v2(s3))
		var star := PackedVector2Array()
		for i in 10:
			var r: float = 9.0 if i % 2 == 0 else 4.0
			star.append(s + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * r)
		draw_colored_polygon(star, settings.sweet_spot)
		draw_string(font, s + Vector2(10, -10), "sweet spot", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, settings.sweet_spot)
	if weapon.balance_enabled:
		var b: Vector2 = to_screen(Vector2(weapon.balance_point, 0.0))
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, 2), b + Vector2(-7, 14), b + Vector2(7, 14)]), settings.balance)


func _marker(font: Font, at: Vector2, text: String, colour: Color) -> void:
	draw_circle(at, 9.0, Color(0, 0, 0, 0.75))
	draw_arc(at, 9.0, 0.0, TAU, 24, colour, 2.0, true)
	draw_string(font, at + Vector2(-4, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, colour)
