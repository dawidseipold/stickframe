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
## Handles of the wall: its foot (moves it) and its top edge (raises or lowers it).
const WALL_BASE: int = 102
const WALL_TOP: int = 103
## Drag ids of effect markers: EFFECT_BASE + the effect's index (Dawid 2026-12-21: move a skill
## anywhere, e.g. up to a figure in the air).
const EFFECT_BASE: int = 1000
## Drag ids of effect aim handles (the arrow's tip): EFFECT_AIM_BASE + the effect's index.
const EFFECT_AIM_BASE: int = 2000
## Length of an effect's aim arrow on the stage at size 1, stick pixels.
const AIM_ARROW: float = 14.0
## A dragged hand or foot this close to the floor or the wall (stick pixels) sticks to it; dragged
## further away it comes off.
const SNAP_DISTANCE: float = 3.0
const PIN_COLOR: Color = Color(1.0, 0.62, 0.2)
const WALL_COLOR: Color = Color(0.62, 0.66, 0.78, 0.55)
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
## Onion skin: how see-through the nearest ghost is (farther ones fade more), how many ghosts
## before and after, and whether they are the neighbouring keys or drawings every [member onion_step]
## frames.
var onion_opacity: float = ONION_ALPHA
var onion_back: int = 1
var onion_forward: int = 1
var onion_keys: bool = true
var onion_step: int = 4
var show_handles: bool = true
## Parts behind the body in negative colours while animating (never in a bake or while playing).
var depth_hint: bool = true

var _pan: Vector2 = Vector2.ZERO
var _pinned_camera: Vector3 = Vector3.ZERO
var _view: SFStickView
var _canvas: Vector2i = Vector2i.ONE
## Simulated effects of the open clip (cheap explosion grid), and which refresh drew last.
var _particles := SFStickParticles.new()
var _serial: int = 0
var _origin: Vector2 = Vector2.ZERO
var _figure: ImageTexture
## [texture, alpha] per ghost.
var _onions: Array = []
var _drag: int = -1
## The handle grabbed last (the Stick button sticks or frees it when it is a hand or foot).
var last_handle: int = -1
## The next left click picks the start spot of the effect being edited.
var picking_spot: bool = false
var _drag_depth: float = 0.0
var _hover: int = -1
var _orbiting: bool = false
var _panning: bool = false
var _cube: SFStickViewAxes
## Where the pinned hands and feet were when the drag started.
var _pins_at_start: Dictionary = {}


func _ready() -> void:
	_particles.preview = true
	clip_contents = true
	# The editor's canvas filters textures smoothly by default, which blurs the art pixels: keep them sharp.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_CLICK
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(refresh)
	_cube = SFStickViewAxes.new()
	_cube.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_cube.position = Vector2(-SFStickViewAxes.SIZE_PX - 10.0, 10.0)
	add_child(_cube)
	_cube.picked.connect(func(y: float, p: float) -> void: set_view(y, p))
	_cube.turned.connect(func(dy: float, dp: float) -> void: set_view(wrapf(yaw + dy, -180.0, 180.0), pitch + dp))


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
		var hinted: bool = depth_hint and not workspace.playing
		# Effects are worked out on the real colours (smears read the body's colour); with depth
		# colours on, the hinted figure is laid over them, so effects show while paused too.
		var picture: Image = SFStickRaster.render(pose, workspace.clip.color, _canvas, _view)
		var hint: Image = SFStickRaster.render(pose, workspace.clip.color, _canvas, _view, true) if hinted else null
		_serial += 1
		SFStickFx.apply(picture, workspace.clip, workspace.frame, _view)
		if hint != null:
			picture.blend_rect(hint, Rect2i(Vector2i.ZERO, hint.get_size()), Vector2i.ZERO)
		_add_particles(picture, _serial, hint)
		_figure = ImageTexture.create_from_image(picture)
		if onion and not workspace.playing:
			for side: int in [-1, 1]:
				var count: int = onion_back if side < 0 else onion_forward
				for n in range(count, 0, -1):
					var ghost: SFStickPose = workspace.neighbour_key_pose(side, n) if onion_keys else workspace.pose_at_offset(side * n * onion_step)
					if ghost == null:
						continue
					var tint: Color = ONION_PREV if side < 0 else ONION_NEXT
					# Each ghost farther away is fainter.
					var alpha: float = onion_opacity * (1.0 - 0.6 * float(n - 1) / float(maxi(count, 1)))
					_onions.append([ImageTexture.create_from_image(SFStickRaster.render(ghost, tint, _canvas, _view)), alpha])
	queue_redraw()


## Draws the simulated effects (sparks, ice...) on [param picture]; lightning renders in its own
## viewport, so the figure shows at once and the effect joins it when ready (unless the frame moved on).
func _add_particles(picture: Image, serial: int, hint: Image = null) -> void:
	var tick: int = roundi(workspace.frame * float(SFStickTiming.TICKS_PER_SECOND) / workspace.clip.rate)
	await _particles.draw(picture, workspace.clip, tick, _view)
	if hint != null:
		picture.blend_rect(hint, Rect2i(Vector2i.ZERO, hint.get_size()), Vector2i.ZERO)
	if serial == _serial and _figure != null:
		_figure.update(picture)
		queue_redraw()


func _exit_tree() -> void:
	_particles.clear()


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
	var clip: SFStickClip = workspace.clip
	if clip.has_wall():
		var top_y: float = clip.wall_top if not is_nan(clip.wall_top) else -400.0
		draw_line(to_stage(Vector3(clip.wall_x, 0.0, 0.0)), to_stage(Vector3(clip.wall_x, top_y, 0.0)), WALL_COLOR, 3.0)
		if not is_nan(clip.wall_top):
			var edge: Vector2 = to_stage(Vector3(clip.wall_x, clip.wall_top, 0.0))
			draw_line(edge, edge + Vector2(signf(to_stage(Vector3(clip.wall_x + 10.0, 0, 0)).x - edge.x) * 30.0, 0.0), WALL_COLOR, 3.0)
	var rect := Rect2(_origin, Vector2(_canvas * zoom))
	for ghost: Array in _onions:
		draw_texture_rect(ghost[0], rect, false, Color(1, 1, 1, ghost[1]))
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
		if i < SFStickRig.COUNT and pose.pinned.has(i):
			draw_arc(at, r + 3.0, 0.0, TAU, 16, PIN_COLOR, 2.0)
		if i == WALL_BASE or i == WALL_TOP:
			draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), WALL_COLOR.lightened(0.4) if not hot else accent)
		elif i == SPINE:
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
		var name: String = handle_name(pose, _hover)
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
		var at3: Vector3 = effect_marker(clip, e, pose, workspace.frame)
		var at: Vector2 = to_stage(at3)
		var dir3: Vector3 = effect_direction(clip, e, workspace.frame)
		var tip: Vector2 = to_stage(at3 + dir3 * AIM_ARROW * e.size)
		var tint: Color = e.color if e.color.a > 0.0 else Color(1.0, 0.7, 0.25)
		var w: float = 3.0 if i == workspace.selected_effect_index else 2.0
		draw_arc(at, 10.0 + 4.0 * e.size, 0.0, TAU, 24, tint, w)
		draw_line(at, tip, tint, w)
		var side: Vector2 = (tip - at).normalized().orthogonal() * 5.0
		var back: Vector2 = tip - (tip - at).normalized() * 8.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), tint)
		if i == workspace.selected_effect_index:
			# The aim handle: drag the arrow's tip to aim it (in 3D when the view is turned).
			draw_circle(tip, 5.0, Color(1, 1, 1, 0.9))
			draw_arc(tip, 5.0, 0.0, TAU, 16, tint, 2.0)
		draw_string(get_theme_default_font(), at + Vector2(14, 18), e.label(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)


## Where effect [param e]'s marker sits (clip space): trails hang on the moving point; skills
## start where they were launched (or where they were moved to).
static func effect_marker(clip: SFStickClip, e: SFStickEffect, pose: SFStickPose, frame: int = -1) -> Vector3:
	if not e.moves.is_empty():
		return SFStickEffect.point_at(clip, e, frame if frame >= 0 else e.frame)
	var launched: bool = e.origin != SFStickEffect.Origin.DEFAULT or SFStickParticles.is_simulated(e.kind) or e.kind == &"fire_wave" or SFStickSkills.is_skill(e.kind)
	if not launched:
		return effect_anchor(pose, e.anchor)
	return SFStickEffect.start_point(clip, e, SFStickParticles.is_simulated(e.kind) and SFStickParticles.starts_on_ground(e) or SFStickSkills.is_skill(e.kind) and bool(SFStickSkills.params(e.kind).get(&"ground", false)))


## The picked effect's aim handle under [param pos] (stage pixels): its index, or -1.
func aim_handle_under(pos: Vector2) -> int:
	if workspace == null or workspace.selected_effect() == null:
		return -1
	var e: SFStickEffect = workspace.selected_effect()
	var pose: SFStickPose = workspace.shown_pose()
	if pose == null or not e.is_on(workspace.frame, workspace.clip.get_length_frames()):
		return -1
	var at3: Vector3 = effect_marker(workspace.clip, e, pose, workspace.frame)
	var tip: Vector2 = to_stage(at3 + effect_direction(workspace.clip, e, workspace.frame) * AIM_ARROW * e.size)
	return workspace.selected_effect_index if tip.distance_to(pos) <= 8.0 else -1


## The effect whose marker is under [param pos] (stage pixels), or -1.
func effect_under(pos: Vector2) -> int:
	if workspace == null or workspace.clip == null:
		return -1
	var pose: SFStickPose = workspace.shown_pose()
	if pose == null:
		return -1
	var best: int = -1
	var best_d: float = INF
	var length: int = workspace.clip.get_length_frames()
	for i in workspace.clip.effects.size():
		var e: SFStickEffect = workspace.clip.effects[i]
		if not e.is_on(workspace.frame, length):
			continue
		var d: float = to_stage(effect_marker(workspace.clip, e, pose, workspace.frame)).distance_to(pos)
		if d <= 10.0 + 4.0 * e.size + 4.0 and d < best_d:
			best_d = d
			best = i
	return best


## Where an effect hangs: a stick point or the weapon's tip.
static func effect_anchor(pose: SFStickPose, anchor: int) -> Vector3:
	return SFStickEffect.anchor_point(pose, anchor)


## Where an effect aims at [param at]: along its anchor's motion (from the drawing before to the one
## after) or at its fixed angle. Falls back to the weapon's direction when the anchor stands still.
static func effect_direction(clip: SFStickClip, e: SFStickEffect, at: int) -> Vector3:
	return SFStickEffect.direction(clip, e, at)


static func handle_name(pose: SFStickPose, id: int) -> String:
	match id:
		WEAPON_TIP:
			return "Weapon (turn)"
		SPINE:
			return "Back (bow the spine)"
		WALL_BASE:
			return "Wall (move)"
		WALL_TOP:
			return "Wall top edge"
	var name: String = SFStickRig.NAMES[id]
	if SFStickRig.ENDS.has(id):
		name += "  (stuck, P frees)" if pose.pinned.has(id) else "  (P sticks it)"
	return name


func _handle_ids(pose: SFStickPose) -> Array[int]:
	var ids: Array[int] = []
	if workspace != null and workspace.clip.has_wall():
		ids.append(WALL_BASE)
		if not is_nan(workspace.clip.wall_top):
			ids.append(WALL_TOP)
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
	if id == WALL_BASE:
		return Vector3(workspace.clip.wall_x, 0.0, 0.0)
	if id == WALL_TOP:
		return Vector3(workspace.clip.wall_x, workspace.clip.wall_top, 0.0)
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


## Canvas pixel under stage position [param pos] (inverse of [method to_stage]).
func from_stage(pos: Vector2) -> Vector2:
	return (pos - _origin) / zoom - Vector2(0.5, 0.5)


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
			if mb.pressed and picking_spot:
				picking_spot = false
				var pose: SFStickPose = workspace.shown_pose()
				var depth: float = _view.depth(pose.points[SFStickRig.HIPS]) if pose != null else 0.0
				workspace.set_effect_spot(_view.from_screen(from_stage(mb.position), depth))
				accept_event()
				return
			if mb.pressed:
				grab_focus()
				var id: int = _pick(mb.position)
				var aim_fx: int = aim_handle_under(mb.position)
				if aim_fx >= 0 and not workspace.playing:
					_drag = EFFECT_AIM_BASE + aim_fx
					_drag_depth = _view.depth(effect_marker(workspace.clip, workspace.clip.effects[aim_fx], workspace.shown_pose(), workspace.frame))
					edit_started.emit()
					accept_event()
					return
				# A skill's marker: drag it anywhere. Joints win, unless that effect is picked.
				var fx: int = effect_under(mb.position)
				if fx >= 0 and not workspace.playing and (id < 0 or fx == workspace.selected_effect_index):
					workspace.select_effect(fx)
					_drag = EFFECT_BASE + fx
					_drag_depth = _view.depth(effect_marker(workspace.clip, workspace.clip.effects[fx], workspace.shown_pose(), workspace.frame))
					edit_started.emit()
					accept_event()
					return
				if id >= 0 and not workspace.playing:
					_drag = id
					last_handle = id
					var pose: SFStickPose = workspace.shown_pose()
					_drag_depth = _view.depth(_handle_point(pose, id))
					edit_started.emit()
					_pins_at_start.clear()
					for i in pose.pinned:
						_pins_at_start[i] = pose.points[i]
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
	var screen: Vector2 = (pos - _origin) / zoom - Vector2(0.5, 0.5)
	var target: Vector3 = _view.from_screen(screen, _drag_depth)
	var clip: SFStickClip = workspace.clip
	if _drag >= EFFECT_AIM_BASE:
		var i: int = _drag - EFFECT_AIM_BASE
		var from: Vector3 = effect_marker(clip, clip.effects[i], workspace.shown_pose(), workspace.frame)
		var turned: bool = absf(yaw) > 1.0 or absf(pitch) > 1.0
		var d: Vector3 = target - from
		if not turned:
			# Seen from the side, keep the turn it has: only the side angle changes.
			var keep: float = deg_to_rad(SFStickEffect.aim_angles(effect_direction(clip, clip.effects[i], workspace.frame)).y)
			var flat: float = absf(d.x) if absf(cos(keep)) < 0.01 else d.x / cos(keep)
			d = Vector3(flat * cos(keep), d.y, flat * sin(keep))
		if d.length() > 0.5:
			workspace.aim_effect(i, d.normalized())
		return
	if _drag >= EFFECT_BASE:
		workspace.move_effect_to(_drag - EFFECT_BASE, target)
		return
	if _drag == WALL_BASE or _drag == WALL_TOP:
		if _drag == WALL_BASE:
			clip.wall_x = roundf(target.x)
		else:
			clip.wall_top = minf(roundf(target.y), -4.0)
		workspace.pose_changed()
		return
	var pose: SFStickPose = workspace.editable_pose()
	if pose == null:
		return
	drag_with_contacts(clip, pose, _drag, target, shift, _pins_at_start)
	workspace.pose_changed()


## Poses like [method apply_drag], then: a dragged hand or foot sticks to the floor or the wall when
## it comes within SNAP_DISTANCE (and comes off when dragged away), and every other stuck hand or
## foot reaches back to where it was stuck ([param pins]: point → place at the start of the drag).
static func drag_with_contacts(clip: SFStickClip, pose: SFStickPose, id: int, target: Vector3, shift: bool, pins: Dictionary) -> void:
	# The floor and the wall are solid: the body stops at them, hands and feet stay on their surface.
	var side: float = clip.wall_side(pose.points[SFStickRig.HIPS])
	if id == SFStickRig.HIPS:
		var hips: Vector3 = pose.points[SFStickRig.HIPS]
		target = hips + clip.limit_move(pose, target - hips, side, pose.pinned)
	elif SFStickRig.ENDS.has(id) and not (SFStickRig.grips(pose) and id == SFStickRig.off_hand(pose)):
		target = clip.keep_out(target, side)
	apply_drag(pose, id, target, shift)
	for i: int in pins:
		if i != id and pose.pinned.has(i):
			SFStickRig.reach(pose, i, pins[i])
	if not SFStickRig.ENDS.has(id):
		return
	var at: Vector3 = pose.points[id]
	var snapped: Vector3 = clip.snap_point(at, SNAP_DISTANCE)
	if snapped != at or _touching(clip, at):
		SFStickRig.reach(pose, id, snapped)
		if not pose.pinned.has(id):
			pose.pinned.append(id)
	elif pose.pinned.has(id):
		pose.pinned.remove_at(pose.pinned.find(id))


static func _touching(clip: SFStickClip, p: Vector3) -> bool:
	return clip.snap_point(p, SNAP_DISTANCE).distance_to(p) < 1e-4 and (absf(p.y) < 1e-4 or (clip.has_wall() and absf(p.x - clip.wall_x) < 1e-4))


## The Stick button: sticks the hand or foot grabbed last to the surface it is at (floor, wall,
## edge) or frees it; with no hand or foot grabbed, stands both feet on the floor and sticks them.
static func stick(clip: SFStickClip, pose: SFStickPose, handle: int) -> void:
	if SFStickRig.ENDS.has(handle):
		if pose.pinned.has(handle):
			pose.pinned.remove_at(pose.pinned.find(handle))
			return
		var at: Vector3 = clip.snap_point(pose.points[handle], SNAP_DISTANCE * 2.0)
		SFStickRig.reach(pose, handle, at)
		pose.pinned.append(handle)
		return
	for foot: int in [8, 10]:
		var p: Vector3 = pose.points[foot]
		SFStickRig.reach(pose, foot, Vector3(p.x, 0.0, p.z))
		if not pose.pinned.has(foot):
			pose.pinned.append(foot)


## Sticks the hovered hand or foot where it is (or frees it). True when something changed.
func toggle_pin_hovered() -> bool:
	if _hover < 0 or not SFStickRig.ENDS.has(_hover):
		return false
	workspace.push_undo()
	var pose: SFStickPose = workspace.editable_pose()
	if pose.pinned.has(_hover):
		pose.pinned.remove_at(pose.pinned.find(_hover))
	else:
		pose.pinned.append(_hover)
	workspace.pose_changed()
	return true


## Poses [param pose] by moving handle [param id] to clip point [param target] (also used by tests).
static func apply_drag(pose: SFStickPose, id: int, target: Vector3, shift: bool = false) -> void:
	if SFStickRig.grips(pose) and id == SFStickRig.off_hand(pose) and not shift:
		# Both hands on the weapon: the other hand swings it about the holding hand.
		SFStickRig.swing_by_off_hand(pose, target)
		return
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
	# The other hand stays on the weapon whatever moved (unless that hand itself was turned).
	if id != SFStickRig.off_hand(pose) and id != SFStickRig.LIMB_MIDDLE.get(SFStickRig.off_hand(pose), -2):
		SFStickRig.apply_grip(pose)


func _notification(what: int) -> void:
	# Take the keys when the mouse comes over, unless a text field is being typed in.
	if what == NOTIFICATION_MOUSE_ENTER and workspace != null and is_visible_in_tree():
		var focused: Control = get_viewport().gui_get_focus_owner()
		if not (focused is LineEdit or focused is TextEdit or focused is SpinBox):
			grab_focus()
