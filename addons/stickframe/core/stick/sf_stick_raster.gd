@tool
class_name SFStickRaster
extends RefCounted
## Draws the stick model the way the v44 prototype drew its characters (#228, "the old way of
## baking"): thick round-capped lines, a round head with the eyes cut out by gaze, the far limbs in a
## darker shade, flat colours, no anti-aliasing. A port of v44's `pixels()` body part (effects left
## out); on the side view it gives the same pixels as v44 for the same frame.
##
## Draw order follows v44: far leg, far arm, near leg, body, head, near arm, gripping hands. Which
## arm and leg is near comes from depth, so turning the view swaps them. The weapon sits at its
## [member SFStickPose.weapon_layer] in that order (mirrored when the view looks from the other side).

## Line radii of v44's default body form: limbs, torso, shoulder dot, pelvis dot, head.
const LIMB: float = 2.53
const TORSO: float = 3.6
const SHOULDER: float = 4.15
const PELVIS: float = 4.2
const HEAD_RADIUS: float = 6.1
const NECK: float = 1.88
## Far side shade (v44 `dark`).
const FAR_SHADE: float = 0.73
## Layer keys of the draw order (SFStickPose.weapon_layer uses the same scale).
const LAYER_FAR_LEG: float = 0.0
const LAYER_FAR_ARM: float = 1.0
const LAYER_NEAR_LEG: float = 2.0
const LAYER_BODY: float = 3.0
const LAYER_HEAD: float = 3.5
const LAYER_NEAR_ARM: float = 5.0
const LAYER_GRIPS: float = 6.0

## How far behind the body's plane (stick pixels) a part must be to count as behind.
const BEHIND_MARGIN: float = 0.5
## Depth hint colours: lower limbs, how much lighter the front is, how much darker the back.
const HINT_LOWER: Color = Color(0.24, 0.49, 1.0)
const HINT_LIGHTEN: float = 0.4
const HINT_DARKEN: float = 0.5
const HINT_WEAPON_FRONT: Color = Color(0.36, 0.36, 0.42)

var _buf: PackedByteArray
var _hint: bool = false
var _body_depth: float = 0.0
var _w: int = 0
var _h: int = 0


## Draws [param pose] in [param color] on a new transparent [param size] canvas, seen through
## [param view]. With [param depth_hint] (editor only, never in a bake) the figure is coloured to
## read in any view (Dawid 2026-12-21): forearms, shins and feet are blue, upper arms and thighs keep
## the body colour, and every part in front of the body's plane is light, behind it dark.
static func render(pose: SFStickPose, color: Color, size: Vector2i, view: SFStickView, depth_hint: bool = false) -> Image:
	var r := SFStickRaster.new()
	r._hint = depth_hint
	r._w = maxi(size.x, 1)
	r._h = maxi(size.y, 1)
	r._buf = PackedByteArray()
	r._buf.resize(r._w * r._h * 4)
	if pose != null and pose.points.size() == SFStickRig.COUNT:
		r._draw_pose(pose, color, view)
	return Image.create_from_data(r._w, r._h, false, Image.FORMAT_RGBA8, r._buf)


## v44 colour of a near part and of a far part.
static func shades(color: Color) -> Array[PackedByteArray]:
	var c := PackedByteArray([color.r8, color.g8, color.b8])
	var d := PackedByteArray([roundi(color.r8 * FAR_SHADE), roundi(color.g8 * FAR_SHADE), roundi(color.b8 * FAR_SHADE)])
	return [c, d]


func _dot(x: float, y: float, col: PackedByteArray) -> void:
	var xi: int = roundi(x)
	var yi: int = roundi(y)
	if xi < 0 or yi < 0 or xi >= _w or yi >= _h:
		return
	var z: int = 4 * (_w * yi + xi)
	_buf[z] = col[0]
	_buf[z + 1] = col[1]
	_buf[z + 2] = col[2]
	_buf[z + 3] = 255


## v44 `line`: every pixel centre within [param r] of the segment.
func _line(a: Vector2, b: Vector2, r: float, col: PackedByteArray) -> void:
	var dx: float = b.x - a.x
	var dy: float = b.y - a.y
	var l: float = dx * dx + dy * dy
	if l == 0.0:
		l = 1.0
	var j: float = floorf(a.y - r + minf(0.0, dy))
	var j_end: float = maxf(a.y, b.y) + r
	var i_start: float = floorf(a.x - r + minf(0.0, dx))
	var i_end: float = maxf(a.x, b.x) + r
	var rr: float = r * r
	while j <= j_end:
		var i: float = i_start
		while i <= i_end:
			var h: float = clampf(((i - a.x) * dx + (j - a.y) * dy) / l, 0.0, 1.0)
			var ex: float = i - a.x - dx * h
			var ey: float = j - a.y - dy * h
			if ex * ex + ey * ey <= rr:
				_dot(i, j, col)
			i += 1.0
		j += 1.0


func _path(pts: Array[Vector2], r: float, col: PackedByteArray) -> void:
	for i in range(1, pts.size()):
		_line(pts[i - 1], pts[i], r, col)


static func negative(col: PackedByteArray) -> PackedByteArray:
	return PackedByteArray([255 - col[0], 255 - col[1], 255 - col[2]])


var _hint_upper: Color
var _hint_lower: Color


## [param col], or with the depth hint the hint colour of an upper or [param lower] limb part, light
## in front of the body's plane, dark behind it.
func _hinted(col: PackedByteArray, depth: float, lower: bool = false) -> PackedByteArray:
	if not _hint:
		return col
	var base: Color = _hint_lower if lower else _hint_upper
	if depth > _body_depth + BEHIND_MARGIN:
		base = base.lerp(Color.WHITE, HINT_LIGHTEN)
	elif depth < _body_depth - BEHIND_MARGIN:
		base = base.darkened(HINT_DARKEN)
	return PackedByteArray([base.r8, base.g8, base.b8])


static func _polar(p: Vector2, r: float, angle: float) -> Vector2:
	return Vector2(p.x + r * cos(angle), p.y + r * sin(angle))


static func _angle_of(a: Vector2, b: Vector2) -> float:
	return atan2(b.y - a.y, b.x - a.x)


func _draw_pose(pose: SFStickPose, color: Color, view: SFStickView) -> void:
	var cols: Array[PackedByteArray] = shades(color)
	var c: PackedByteArray = cols[0]
	var d: PackedByteArray = cols[1]
	var black := PackedByteArray([0, 0, 0])
	_hint_upper = color
	_hint_lower = HINT_LOWER
	var k: float = view.side_factor()
	var flip: float = -1.0 if k < 0.0 else 1.0
	var p: Array[Vector2] = []
	var z: PackedFloat32Array = PackedFloat32Array()
	for q in pose.points:
		p.append(view.to_screen(q))
		z.append(view.depth(q))
	var ground_row: float = view.to_screen(Vector3.ZERO).y
	_body_depth = (z[1] + z[2]) * 0.5
	# Near / far arm and leg by depth; ties keep v44's default (right arm and leg B near).
	var front: int = 5
	var rear: int = 3
	if z[3] + z[4] > z[5] + z[6] + 1e-4:
		front = 3
		rear = 5
	var near_leg: int = 9
	var back_leg: int = 7
	if z[7] + z[8] > z[9] + z[10] + 1e-4:
		near_leg = 7
		back_leg = 9
	var depth_turn: float = pose.turn

	var limb := func(ids: Array, col: PackedByteArray) -> void:
		var pts: Array[Vector2] = [p[ids[0]], p[ids[1]], p[ids[2]]]
		var r: float = LIMB
		if depth_turn != 0.0:
			var side: float = 1.0 if ids[1] == 3 or ids[1] == 7 else -1.0
			pts[0] = Vector2(pts[0].x + side * depth_turn * (5.0 if ids[0] == 1 else 3.0) * k, pts[0].y)
			r *= 1.0 + depth_turn * (0.21 if col == c else -0.09)
		# Segment by segment (the same pixels as one path), so each bone can show its own depth.
		for s_i in 2:
			var seg_depth: float = (z[ids[s_i]] + z[ids[s_i + 1]]) * 0.5
			_line(pts[s_i], pts[s_i + 1], r, _hinted(col, seg_depth, s_i == 1))

	var foot := func(j: int, base_col: PackedByteArray, side: float) -> void:
		var at: Vector2 = p[j]
		var col: PackedByteArray = _hinted(base_col, z[j], true)
		if pose.toes.size() == 2:
			var angle: float = deg_to_rad(pose.toes[0 if j == 8 else 1])
			var along := Vector2(cos(angle) * k, sin(angle))
			var base := Vector2(at.x, at.y + 0.9)
			var toe: Vector2 = base + along * 4.4
			var heel: Vector2 = base - along * 1.7
			var adjust: float = maxf(0.0, maxf(toe.y, heel.y) - (ground_row + 4.0) + 2.2)
			toe.y -= adjust
			heel.y -= adjust
			_line(heel, toe, 1.42, col)
			_line(at, base, 1.5, col)
			return
		if pose.mirror_feet:
			side = -side
		side *= flip
		if pose.airborne:
			_line(at, _polar(at, 3.0, _angle_of(p[j - 1], at) - PI * 0.5 * flip), 1.6, col)
			return
		_line(Vector2(at.x - 2.0 + minf(side * 2.0, 0.0), at.y + 2.0), Vector2(at.x + 2.0 + maxf(side * 2.0, 0.0), at.y + 2.0), 1.0, col)
		_line(Vector2(at.x, at.y + 1.0), Vector2(at.x + side * 2.0, at.y + 1.0), 1.45, col)

	var draw_body := func() -> void:
		_line(p[0], p[1], NECK, c)
		var mid: Vector2 = (p[1] + p[2]) * 0.5
		var back: Vector2 = _polar(mid, pose.bend * k, _angle_of(p[2], p[1]) + PI * 0.5)
		var spine: Array[Vector2] = []
		for i in 7:
			var t: float = i / 6.0
			spine.append(p[1].lerp(p[2], t) + (back - mid) * (4.0 * t * (1.0 - t)))
		_path(spine, TORSO, c)
		if depth_turn != 0.0:
			_line(Vector2(p[1].x - depth_turn * 5.0, p[1].y), Vector2(p[1].x + depth_turn * 5.0, p[1].y), 4.6, c)
		_line(p[1], p[1], SHOULDER, c)
		_line(p[2], p[2], PELVIS, c)

	var draw_head := func() -> void:
		var head: Vector2 = p[0] + Vector2(0.5, 0.5)
		_line(head, head, HEAD_RADIUS, c)
		var gx: float = pose.gaze * 2.7 * k
		var gy: float = pose.look_y * 2.7
		if pose.gaze != 0.0 or pose.look_y != 0.0:
			var rr: float = HEAD_RADIUS * HEAD_RADIUS
			for x in range(-7, 8):
				for y in range(-7, 8):
					var u: float = roundf(head.x) + x
					var v: float = roundf(head.y) + y
					var hx: float = u - head.x
					var hy: float = v - head.y
					if hx * hx + hy * hy <= rr and (hx - gx) * (hx - gx) + (hy - gy) * (hy - gy) > rr:
						_dot(u, v, d)

	var prop := func(root: Vector2, root3: Vector3, dir3: Vector3, kind: int) -> void:
		var s: float = pose.weapon_size
		var on_screen: Vector2 = view.direction_on_screen(dir3)
		# The blade's width lies in the side view's plane, square to the weapon: seen edge-on
		# (from the front) it thins to a line, like the length shortens when it points at the viewer.
		var width3: Vector3 = -dir3.cross(Vector3(0.0, 0.0, 1.0))
		if width3.length_squared() < 1e-6:
			var a: float = deg_to_rad(pose.weapon_angle)
			width3 = Vector3(-sin(a), cos(a), 0.0)
		var u: Vector2 = on_screen * s
		var n: Vector2 = view.direction_on_screen(width3.normalized()) * s
		var q := func(m: float, nn: float) -> Vector2: return root + u * m + n * nn
		var behind: bool = _hint and view.depth(root3 + dir3 * 15.0 * s) < _body_depth - BEHIND_MARGIN
		var in_front: bool = _hint and view.depth(root3 + dir3 * 15.0 * s) > _body_depth + BEHIND_MARGIN
		var ink: PackedByteArray = black
		if in_front:
			ink = PackedByteArray([HINT_WEAPON_FRONT.r8, HINT_WEAPON_FRONT.g8, HINT_WEAPON_FRONT.b8])
		var _b: bool = behind
		var seg := func(m: float, nn: float, j: float, kk: float, r: float) -> void: _line(q.call(m, nn), q.call(j, kk), r, ink)
		match kind:
			SFStickPose.Weapon.SCYTHE:
				seg.call(-16, 0, 23, 0, 1.35)
				for i in 20:
					seg.call(20 - i * i * 0.035, 5 - i, 27 - i * i * 0.051, 5 - i, 1.0)
			SFStickPose.Weapon.CLEAVER:
				seg.call(-6, 0, 8, 0, 1.4)
				for j in range(-3, 4):
					seg.call(6, j, 34 - maxi(0, j), j, 0.85 + depth_turn * 0.75)
			SFStickPose.Weapon.SPEAR:
				seg.call(-19, 0, 51, 0, 1.15)
				for j in range(-3, 4):
					seg.call(40 + absi(j), j, 57 - absi(j) * 5, j, 0.85 + depth_turn * 0.75)
			SFStickPose.Weapon.HAMMER:
				seg.call(-6, 0, 9, 0, 1.65)
				for j in range(6, 13):
					seg.call(j, -9, j, 9, 1.0)
			SFStickPose.Weapon.HALF_MOONS:
				for j in range(-6, 7):
					seg.call(2 - j * j * 0.105, j, 5 - j * j * 0.18, j, 0.92)

	var weapon_layer: float = pose.weapon_layer
	if flip < 0.0:
		weapon_layer = LAYER_GRIPS - weapon_layer
	var weapon_drawn: bool = pose.weapon == SFStickPose.Weapon.NONE
	var draw_weapon := func() -> void:
		var root: Vector2 = view.to_screen(pose.weapon_root())
		prop.call(root, pose.weapon_root(), pose.weapon_direction(), pose.weapon)

	var stages: Array = [
		[LAYER_FAR_LEG, func() -> void:
			limb.call([2, back_leg, back_leg + 1], d)
			foot.call(back_leg + 1, d, 1.0 if back_leg == 7 else -1.0)],
		[LAYER_FAR_ARM, func() -> void: limb.call([1, rear, rear + 1], d)],
		[LAYER_NEAR_LEG, func() -> void:
			limb.call([2, near_leg, near_leg + 1], c)
			foot.call(near_leg + 1, c, 1.0 if near_leg == 7 else -1.0)],
		[LAYER_BODY, draw_body],
		[LAYER_HEAD, func() -> void:
			draw_head.call()
			if pose.weapon == SFStickPose.Weapon.HALF_MOONS:
				var other: int = 6 if pose.weapon_hand == 4 else 4
				var second: float = pose.weapon_second_angle if not is_nan(pose.weapon_second_angle) else pose.weapon_angle + 180.0
				var a: float = deg_to_rad(second)
				prop.call(p[other], pose.points[other], Vector3(cos(a), sin(a), 0.0), SFStickPose.Weapon.HALF_MOONS)],
		[LAYER_NEAR_ARM, func() -> void: limb.call([1, front, front + 1], c)],
		[LAYER_GRIPS, func() -> void:
			var moons: bool = pose.weapon == SFStickPose.Weapon.HALF_MOONS
			if pose.weapon_hand == front + 1 or pose.both_hands or moons:
				_line(p[front + 1], p[front + 1], LIMB, _hinted(c, z[front + 1], true))
			if pose.weapon_hand == rear + 1 or pose.both_hands or moons:
				_line(p[rear + 1], p[rear + 1], LIMB, _hinted(d, z[rear + 1], true))],
	]
	for stage: Array in stages:
		if not weapon_drawn and weapon_layer < stage[0]:
			draw_weapon.call()
			weapon_drawn = true
		(stage[1] as Callable).call()
	if not weapon_drawn:
		draw_weapon.call()
