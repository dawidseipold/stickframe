@tool
class_name SFStickStage
extends Control
## The Simple workspace's stage (#228): the stick figure drawn the old v44 way, big pixels, with a
## handle on every joint and on the weapon's tip. Left-drag a handle to pose (hands and feet reach
## with the limb, other joints turn about their parent, the hips move everything, Shift turns the
## end segment only); right-drag turns the view round the figure; wheel zooms; middle-drag pans.
## With Follow on, the camera keeps the hips in the middle while playing and scrubbing.

signal edit_started
signal edit_finished
signal view_changed

## Index used for the weapon's tip handle.
const WEAPON_TIP: int = 100
## Index used for the middle-of-the-back handle: dragging it bows the spine (v44 `bend`).
const SPINE: int = 101
const MAX_BEND: float = 14.0
const HANDLE_PICK_PX: float = 12.0
const ORBIT_DEGREES_PER_PX: float = 0.6
const MIN_ZOOM: int = 1
const MAX_ZOOM: int = 12
const ONION_PREV: Color = Color(0.35, 0.55, 1.0)
const ONION_NEXT: Color = Color(0.35, 0.9, 0.5)
const ONION_ALPHA: float = 0.35
## Where the ground sits on the stage, as a share of its height from the top.
const GROUND_AT: float = 0.78

var workspace: SFSimpleWorkspace
var zoom: int = 5
var yaw: float = 0.0
## Tilt over the figure: 0 level, 90 from the top.
var pitch: float = 0.0
var follow: bool = true
var onion: bool = true
var show_handles: bool = true
## Parts behind the body in negative colours while animating (never in a bake or while playing).
var depth_hint: bool = true

var _pan: Vector2 = Vector2.ZERO
var _pinned_camera: Vector3 = Vector3.ZERO
var _view: SFStickView
var _canvas: Vector2i = Vector2i.ONE
var _origin: Vector2 = Vector2.ZERO
var _figure: ImageTexture
var _onions: Array[ImageTexture] = []
var _drag: int = -1
var _drag_depth: float = 0.0
var _hover: int = -1
var _orbiting: bool = false
var _panning: bool = false
var _cube: SFStickViewCube


func _ready() -> void:
	clip_contents = true
	# The editor's canvas filters textures smoothly by default, which blurs the art pixels: keep them sharp.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_CLICK
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(refresh)
	_cube = SFStickViewCube.new()
	_cube.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_cube.position = Vector2(-SFStickViewCube.SIZE_PX - 10.0, 10.0)
	add_child(_cube)
	_cube.picked.connect(func(y: float, p: float) -> void: set_view(y, p))


## Looks from [param new_yaw] / [param new_pitch] (the cube and the views of the workspace).
func set_view(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, -90.0, 90.0)
	view_changed.emit()
	refresh()


## Re-renders the figure at the workspace's current frame.
func refresh() -> void:
	if workspace == null or size.x < 2 or size.y < 2:
		queue_redraw()
		return
	_canvas = Vector2i(maxi(ceili(size.x / zoom), 1), maxi(ceili(size.y / zoom), 1))
	_origin = ((size - Vector2(_canvas * zoom)) * 0.5).floor()
	var pose: SFStickPose = workspace.shown_pose()
	# Level views stand the figure on the ground low on the stage; from above it sits in the middle.
	var ground_at: float = lerpf(GROUND_AT, 0.5, clampf(absf(pitch) / 90.0, 0.0, 1.0))
	_view = SFStickView.new(yaw, _camera_for(pose), Vector2(_canvas.x * 0.5, _canvas.y * ground_at) + _pan / zoom, pitch)
	if _cube != null:
		_cube.set_view(yaw, pitch)
	_figure = null
	_onions.clear()
	if pose != null:
		_figure = ImageTexture.create_from_image(SFStickRaster.render(pose, workspace.clip.color, _canvas, _view, depth_hint and not workspace.playing))
		if onion and not workspace.playing:
			for side: int in [-1, 1]:
				var ghost: SFStickPose = workspace.neighbour_key_pose(side)
				if ghost != null:
					var tint: Color = ONION_PREV if side < 0 else ONION_NEXT
					_onions.append(ImageTexture.create_from_image(SFStickRaster.render(ghost, tint, _canvas, _view)))
	queue_redraw()


## Pins the camera where it is now (used when Follow is switched off).
func pin_camera() -> void:
	if _view != null:
		_pinned_camera = _view.camera


func reset_view() -> void:
	_pan = Vector2.ZERO
	refresh()


func _camera_for(pose: SFStickPose) -> Vector3:
	if pose == null:
		return Vector3.ZERO
	# While a handle is dragged the camera stays put, so moving the hips shows them moving.
	if _drag >= 0 and _view != null:
		return _view.camera
	if follow:
		var hips: Vector3 = pose.points[SFStickRig.HIPS]
		return Vector3(hips.x, 0.0, hips.z)
	return _pinned_camera


func _draw() -> void:
	var style: SFUiStyle = SFUiKit.style
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.231, 0.239, 0.290))
	if workspace == null or _view == null:
		return
	if absf(pitch) < 1.0:
		var ground_y: float = _origin.y + (_view.to_screen(Vector3.ZERO).y + 0.5) * zoom
		draw_line(Vector2(0, ground_y), Vector2(size.x, ground_y), Color(1, 1, 1, 0.12), 1.0)
	var rect := Rect2(_origin, Vector2(_canvas * zoom))
	for ghost in _onions:
		draw_texture_rect(ghost, rect, false, Color(1, 1, 1, ONION_ALPHA))
	if _figure != null:
		draw_texture_rect(_figure, rect, false)
	_draw_effects()
	if not show_handles or workspace.playing:
		return
	var pose: SFStickPose = workspace.shown_pose()
	if pose == null:
		return
	var accent: Color = style.accent if style != null else Color(0.29, 0.52, 0.97)
	for i in _handle_ids(pose):
		var at: Vector2 = _handle_screen(pose, i)
		var hot: bool = i == _hover or i == _drag
		var r: float = 6.0 if hot else 4.0
		var fill: Color = accent if hot else Color(1, 1, 1, 0.85)
		if i == SPINE:
			draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), fill)
			draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), Color(0, 0, 0, 0.8), false, 1.0)
		elif i == WEAPON_TIP:
			var pts := PackedVector2Array([at + Vector2(0, -r - 1), at + Vector2(r + 1, 0), at + Vector2(0, r + 1), at + Vector2(-r - 1, 0)])
			draw_colored_polygon(pts, fill)
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.8), 1.0)
		else:
			draw_circle(at, r, fill)
			draw_arc(at, r, 0.0, TAU, 16, Color(0, 0, 0, 0.8), 1.0)
	if _hover >= 0 and _drag < 0:
		var name: String = "Weapon (turn)" if _hover == WEAPON_TIP else ("Back (bow the spine)" if _hover == SPINE else SFStickRig.NAMES[_hover])
		var font: Font = get_theme_default_font()
		draw_string(font, _handle_screen(pose, _hover) + Vector2(10, -10), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.9))


## Effects playing on this frame: a ring on what each hangs from and an arrow where it aims.
## (The effects themselves are drawn by the preview and the bake.)
func _draw_effects() -> void:
	var clip: SFStickClip = workspace.clip
	var pose: SFStickPose = workspace.shown_pose()
	if pose == null:
		return
	var length: int = clip.get_length_frames()
	for i in clip.effects.size():
		var e: SFStickEffect = clip.effects[i]
		if not e.is_on(workspace.frame, length):
			continue
		var at3: Vector3 = effect_anchor(pose, e.anchor)
		var at: Vector2 = to_stage(at3)
		var dir3: Vector3 = effect_direction(clip, e, workspace.frame)
		var tip: Vector2 = to_stage(at3 + dir3 * 14.0 * e.size)
		var tint: Color = e.color if e.color.a > 0.0 else Color(1.0, 0.7, 0.25)
		var w: float = 3.0 if i == workspace.selected_effect_index else 2.0
		draw_arc(at, 10.0 + 4.0 * e.size, 0.0, TAU, 24, tint, w)
		draw_line(at, tip, tint, w)
		var side: Vector2 = (tip - at).normalized().orthogonal() * 5.0
		var back: Vector2 = tip - (tip - at).normalized() * 8.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), tint)
		draw_string(get_theme_default_font(), at + Vector2(14, 18), e.label(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)


## Where an effect hangs: a stick point or the weapon's tip.
static func effect_anchor(pose: SFStickPose, anchor: int) -> Vector3:
	if anchor == SFStickEffect.WEAPON_TIP:
		return pose.weapon_root() + pose.weapon_direction() * 30.0 * pose.weapon_size
	return pose.points[clampi(anchor, 0, SFStickRig.COUNT - 1)]


## Where an effect aims at [param at]: along its anchor's motion (from the drawing before to the one
## after) or at its fixed angle. Falls back to the weapon's direction when the anchor stands still.
static func effect_direction(clip: SFStickClip, e: SFStickEffect, at: int) -> Vector3:
	if e.aim == SFStickEffect.Aim.FIXED:
		var a: float = deg_to_rad(e.angle)
		return Vector3(cos(a), sin(a), 0.0)
	var before: SFStickPose = SFStickTiming.pose_at(clip, maxi(at - 2, 0))
	var after: SFStickPose = SFStickTiming.pose_at(clip, at + 1)
	var move: Vector3 = effect_anchor(after, e.anchor) - effect_anchor(before, e.anchor)
	if move.length_squared() > 0.25:
		return move.normalized()
	var now: SFStickPose = SFStickTiming.pose_at(clip, at)
	return now.weapon_direction()


func _handle_ids(pose: SFStickPose) -> Array[int]:
	var ids: Array[int] = []
	for i in SFStickRig.COUNT:
		ids.append(i)
	ids.append(SPINE)
	if pose.weapon != SFStickPose.Weapon.NONE:
		ids.append(WEAPON_TIP)
	return ids


func _weapon_tip(pose: SFStickPose) -> Vector3:
	var length: float = 30.0 * pose.weapon_size
	return pose.weapon_root() + pose.weapon_direction() * length


func _handle_point(pose: SFStickPose, id: int) -> Vector3:
	if id == SPINE:
		return spine_point(pose)
	return _weapon_tip(pose) if id == WEAPON_TIP else pose.points[id]


## Sideways direction of the back on the side view (v44 bows the spine along it by `bend`).
static func spine_side(pose: SFStickPose) -> Vector3:
	var up: Vector3 = pose.points[SFStickRig.TORSO] - pose.points[SFStickRig.HIPS]
	var a: float = atan2(up.y, up.x) + PI * 0.5
	return Vector3(cos(a), sin(a), 0.0)


## The middle of the bowed back.
static func spine_point(pose: SFStickPose) -> Vector3:
	var mid: Vector3 = (pose.points[SFStickRig.TORSO] + pose.points[SFStickRig.HIPS]) * 0.5
	return mid + spine_side(pose) * pose.bend


## Stage position of a clip point (centre of its art pixel).
func to_stage(p: Vector3) -> Vector2:
	return _origin + (_view.to_screen(p) + Vector2(0.5, 0.5)) * zoom


func _handle_screen(pose: SFStickPose, id: int) -> Vector2:
	return to_stage(_handle_point(pose, id))


func _pick(pos: Vector2) -> int:
	var pose: SFStickPose = workspace.shown_pose() if workspace != null else null
	if pose == null or _view == null:
		return -1
	var best: int = -1
	var best_d: float = HANDLE_PICK_PX
	# Nearer handles win ties, so the near hand is picked over the far one.
	var ids: Array[int] = _handle_ids(pose)
	ids.sort_custom(func(a: int, b: int) -> bool: return _view.depth(_handle_point(pose, a)) > _view.depth(_handle_point(pose, b)))
	for i in ids:
		var d: float = _handle_screen(pose, i).distance_to(pos)
		if d < best_d - 0.5:
			best_d = d
			best = i
	return best


func _gui_input(event: InputEvent) -> void:
	if workspace != null and event is InputEventKey:
		# Shortcuts first, so arrows don't move the editor's focus and Space doesn't press buttons.
		if workspace.handle_key(event):
			accept_event()
		return
	if workspace == null:
		return
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom = mini(zoom + 1, MAX_ZOOM)
			refresh()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom = maxi(zoom - 1, MIN_ZOOM)
			refresh()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = mb.pressed
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				grab_focus()
				var id: int = _pick(mb.position)
				if id >= 0 and not workspace.playing:
					_drag = id
					var pose: SFStickPose = workspace.shown_pose()
					_drag_depth = _view.depth(_handle_point(pose, id))
					edit_started.emit()
			elif _drag >= 0:
				_drag = -1
				edit_finished.emit()
				refresh()
			accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm == null:
		return
	if _orbiting:
		set_view(wrapf(yaw + mm.relative.x * ORBIT_DEGREES_PER_PX, -180.0, 180.0), pitch - mm.relative.y * ORBIT_DEGREES_PER_PX)
		return
	if _panning:
		_pan += mm.relative
		refresh()
		return
	if _drag >= 0:
		_drag_to(mm.position, mm.shift_pressed)
		return
	var h: int = _pick(mm.position)
	if h != _hover:
		_hover = h
		queue_redraw()


func _drag_to(pos: Vector2, shift: bool) -> void:
	var pose: SFStickPose = workspace.editable_pose()
	if pose == null:
		return
	var screen: Vector2 = (pos - _origin) / zoom - Vector2(0.5, 0.5)
	var target: Vector3 = _view.from_screen(screen, _drag_depth)
	apply_drag(pose, _drag, target, shift)
	workspace.pose_changed()


## Poses [param pose] by moving handle [param id] to clip point [param target] (also used by tests).
static func apply_drag(pose: SFStickPose, id: int, target: Vector3, shift: bool = false) -> void:
	if id == SPINE:
		var mid: Vector3 = (pose.points[SFStickRig.TORSO] + pose.points[SFStickRig.HIPS]) * 0.5
		pose.bend = clampf((target - mid).dot(spine_side(pose)), -MAX_BEND, MAX_BEND)
	elif id == WEAPON_TIP:
		pose.set_weapon_direction(target - pose.weapon_root())
	elif id == SFStickRig.HIPS:
		SFStickRig.move_all(pose, target - pose.points[id])
	elif SFStickRig.LIMB_MIDDLE.has(id) and not shift:
		SFStickRig.reach(pose, id, target)
	else:
		SFStickRig.rotate_to(pose, id, target)


func _notification(what: int) -> void:
	# Take the keys when the mouse comes over, unless a text field is being typed in.
	if what == NOTIFICATION_MOUSE_ENTER and workspace != null and is_visible_in_tree():
		var focused: Control = get_viewport().gui_get_focus_owner()
		if not (focused is LineEdit or focused is TextEdit or focused is SpinBox):
			grab_focus()
