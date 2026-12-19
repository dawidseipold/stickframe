@tool
class_name SFWeaponBuilder
extends RefCounted
## Turns a drawn [SFWeapon] into its mesh and mass properties (#10, docs/CHARACTER_MODEL.md
## "Weapon creator"). Runtime-safe: no editor code.
##
## Mass: every part is a slab of its outline, [member SFWeaponPart.thickness] thick, centred on
## the drawing plane. Where parts overlap the thickest one counts (the slabs are nested, so the
## solid there is as thick as the thickest part). The shape is cut into thin rows along X; inside a
## row every stretch is integrated exactly, so the result does not depend on a pixel grid.
## Balance: with [member SFWeapon.balance_enabled] the density grows linearly along X so the
## centre of mass lands on [member SFWeapon.balance_point] (as far as the density can stay
## positive), like a heavier head or a counterweight pommel.

## Height of one integration row, metres.
const ROW_HEIGHT: float = 0.002
## Lowest density factor the balance shift may leave at either end of the weapon.
const MIN_BALANCE_DENSITY: float = 0.05
## Round parts: slice spacing along X and segments around.
const LATHE_STEP: float = 0.02
const LATHE_SEGMENTS: int = 12


## Builds the mesh and writes the derived values into [param weapon].
static func bake(weapon: SFWeapon) -> void:
	weapon.mesh = build_mesh(weapon)
	var props: Dictionary = compute_mass(weapon)
	weapon.computed_mass = props[&"mass"]
	weapon.centre_of_mass = props[&"centre_of_mass"]
	weapon.inertia = props[&"inertia"]
	weapon.sweet_spot = props[&"sweet_spot"]


# --- Mesh -----------------------------------------------------------------------------------------

## The extruded parts as one surface. [param xform] moves it out of the weapon frame (e.g. into a
## hand's grip frame). Invalid outlines are skipped.
static func build_mesh(weapon: SFWeapon, xform: Transform3D = Transform3D.IDENTITY) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for part in weapon.parts:
		if part == null or not part.is_valid():
			continue
		if part.round:
			_lathe(part.outline, verts, normals)
		else:
			_extrude(part.outline, part.thickness, verts, normals)
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var basis: Basis = xform.basis
	var normal_basis: Basis = basis.inverse().transposed()
	for i in verts.size():
		verts[i] = xform * verts[i]
		normals[i] = (normal_basis * normals[i]).normalized()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = weapon.colour
	mesh.surface_set_material(0, mat)
	return mesh


static func _extrude(outline: PackedVector2Array, thickness: float, verts: PackedVector3Array, normals: PackedVector3Array) -> void:
	var h: float = thickness * 0.5
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for i in range(0, tris.size(), 3):
		var a: Vector2 = outline[tris[i]]
		var b: Vector2 = outline[tris[i + 1]]
		var c: Vector2 = outline[tris[i + 2]]
		_tri(Vector3(a.x, a.y, h), Vector3(b.x, b.y, h), Vector3(c.x, c.y, h), Vector3.BACK, verts, normals)
		_tri(Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(c.x, c.y, -h), Vector3.FORWARD, verts, normals)
	var ccw: bool = _signed_area(outline) > 0.0
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var d: Vector2 = b - a
		if d.is_zero_approx():
			continue
		# Outward normal of the edge: right of the direction for a counter-clockwise outline.
		var n2: Vector2 = Vector2(d.y, -d.x).normalized() if ccw else Vector2(-d.y, d.x).normalized()
		var n := Vector3(n2.x, n2.y, 0.0)
		var a0 := Vector3(a.x, a.y, -h)
		var a1 := Vector3(a.x, a.y, h)
		var b0 := Vector3(b.x, b.y, -h)
		var b1 := Vector3(b.x, b.y, h)
		_tri(a0, b0, b1, n, verts, normals)
		_tri(a0, b1, a1, n, verts, normals)


## Turns a round part: every slice along X is a circle as wide as the outline there.
static func _lathe(outline: PackedVector2Array, verts: PackedVector3Array, normals: PackedVector3Array) -> void:
	var lo: float = INF
	var hi: float = -INF
	var xs: Array[float] = []
	for p in outline:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
		xs.append(p.x)
	var n: int = maxi(2, ceili((hi - lo) / LATHE_STEP))
	for i in n + 1:
		xs.append(lo + (hi - lo) * i / n)
	xs.sort()
	var swapped: PackedVector2Array = _swap(outline)
	var rings: Array = []  # [x, centre y, radius]
	var eps: float = (hi - lo) * 1e-4
	for x in xs:
		var xi: float = clampf(x, lo + eps, hi - eps)
		if not rings.is_empty() and absf(xi - rings[-1][0]) < 1e-6:
			continue
		var col: PackedFloat64Array = _row_spans(swapped, xi)
		if col.size() < 2:
			continue
		rings.append([xi, (col[0] + col[1]) * 0.5, (col[1] - col[0]) * 0.5])
	if rings.size() < 2:
		return
	var seg: int = LATHE_SEGMENTS
	var ring_point := func(r: Array, k: int) -> Vector3:
		var a: float = TAU * k / seg
		return Vector3(r[0], r[1] + r[2] * cos(a), r[2] * sin(a))
	for i in rings.size() - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for k in seg:
			var a0: Vector3 = ring_point.call(r0, k)
			var a1: Vector3 = ring_point.call(r0, k + 1)
			var b0: Vector3 = ring_point.call(r1, k)
			var b1: Vector3 = ring_point.call(r1, k + 1)
			var ang: float = TAU * (k + 0.5) / seg
			var out := Vector3(0.0, cos(ang), sin(ang))
			_tri(a0, b0, b1, out, verts, normals)
			_tri(a0, b1, a1, out, verts, normals)
	for end in [0, rings.size() - 1]:
		var r: Array = rings[end]
		var c := Vector3(r[0], r[1], 0.0)
		var n_end: Vector3 = Vector3.LEFT if end == 0 else Vector3.RIGHT
		for k in seg:
			_tri(c, ring_point.call(r, k), ring_point.call(r, k + 1), n_end, verts, normals)


## Adds a triangle facing [param n] (Godot's front faces are clockwise seen from outside).
static func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, verts: PackedVector3Array, normals: PackedVector3Array) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
	verts.append_array(PackedVector3Array([a, b, c]))
	normals.append_array(PackedVector3Array([n, n, n]))


static func _signed_area(outline: PackedVector2Array) -> float:
	var area: float = 0.0
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		area += a.x * b.y - b.x * a.y
	return area * 0.5


# --- Stretch zones (#94) --------------------------------------------------------------------------

## A copy of [param weapon] with its stretch zones at [param lengths] (zone name → metres, kept in
## the zone's limits; zones not listed keep their drawn length), baked. Returns [param weapon] itself
## when nothing changes. Inside a zone the drawing is stretched along X; outside it, it moves with
## the zone's ends, away from grip A, so grip A (the hand) stays put. Tips, edges, the grip zone,
## grip B, the balance point and density paint move the same way. The material keeps its density,
## so a longer weapon is heavier; a set total weight ([member SFWeapon.mass]) grows with the mass the
## drawing would have.
static func stretched(weapon: SFWeapon, lengths: Dictionary) -> SFWeapon:
	if weapon == null or weapon.stretches.is_empty() or lengths.is_empty():
		return weapon
	var out: SFWeapon = _copy(weapon)
	var changed: bool = false
	for i in out.stretches.size():
		var zone: SFWeaponStretch = out.stretches[i]
		if zone == null or not lengths.has(zone.name) or zone.get_rest_length() < 1e-6:
			continue
		var length: float = zone.clamp_length(float(lengths[zone.name]))
		if absf(length - zone.get_rest_length()) < 1e-6:
			continue
		_stretch_zone(out, zone, length)
		changed = true
	if not changed:
		return weapon
	if weapon.mass > 0.0:
		var before: float = _material_mass(weapon)
		if before > 0.0:
			out.mass = weapon.mass * _material_mass(out) / before
	bake(out)
	return out


## Where X lands when [param zone] takes [param length] (pivot: grip A, or the zone end nearer it).
static func stretch_x(x: float, zone: SFWeaponStretch, length: float, grip_x: float) -> float:
	var a: float = minf(zone.from, zone.to)
	var b: float = maxf(zone.from, zone.to)
	var s: float = length / (b - a)
	var p: float = clampf(grip_x, a, b)
	if x < a:
		return x + (p + (a - p) * s - a)
	if x > b:
		return x + (p + (b - p) * s - b)
	return p + (x - p) * s


static func _stretch_zone(w: SFWeapon, zone: SFWeaponStretch, length: float) -> void:
	var g: float = w.grip_a.x
	var a: float = minf(zone.from, zone.to)
	var b: float = maxf(zone.from, zone.to)
	for part in w.parts:
		if part == null:
			continue
		var outline: PackedVector2Array = _split_at(_split_at(part.outline, a), b)
		for i in outline.size():
			outline[i].x = stretch_x(outline[i].x, zone, length, g)
		part.outline = outline
	w.grip_b.x = stretch_x(w.grip_b.x, zone, length, g)
	w.grip_zone = Vector2(stretch_x(w.grip_zone.x, zone, length, g), stretch_x(w.grip_zone.y, zone, length, g))
	var tips: PackedVector3Array = w.tip_points.duplicate()
	for i in tips.size():
		tips[i].x = stretch_x(tips[i].x, zone, length, g)
	w.tip_points = tips
	var edges: PackedVector3Array = w.edge_points.duplicate()
	for i in edges.size():
		edges[i].x = stretch_x(edges[i].x, zone, length, g)
	w.edge_points = edges
	w.balance_point = stretch_x(w.balance_point, zone, length, g)
	var paint: PackedVector4Array = w.density_paint.duplicate()
	for i in paint.size():
		paint[i].x = stretch_x(paint[i].x, zone, length, g)
	w.density_paint = paint
	# Every zone's ends (this one included) move too, so later zones stretch the new drawing.
	var ends: Array[Vector2] = []
	for z in w.stretches:
		ends.append(Vector2(stretch_x(z.from, zone, length, g), stretch_x(z.to, zone, length, g)) if z != null else Vector2.ZERO)
	for i in w.stretches.size():
		if w.stretches[i] != null:
			w.stretches[i].from = ends[i].x
			w.stretches[i].to = ends[i].y


## [param outline] with a corner added wherever an edge crosses X = [param x], so the stretch
## bends slanted edges at the zone's ends instead of skewing them.
static func _split_at(outline: PackedVector2Array, x: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in outline.size():
		var u: Vector2 = outline[i]
		var v: Vector2 = outline[(i + 1) % outline.size()]
		out.append(u)
		if (u.x - x) * (v.x - x) < 0.0:
			out.append(u.lerp(v, (x - u.x) / (v.x - u.x)))
	return out


## Deep copy: parts and zones are copied, so stretching never touches the drawn weapon.
static func _copy(weapon: SFWeapon) -> SFWeapon:
	var out: SFWeapon = weapon.duplicate() as SFWeapon
	var parts: Array[SFWeaponPart] = []
	for part in weapon.parts:
		parts.append(part.duplicate() as SFWeaponPart if part != null else null)
	out.parts = parts
	var zones: Array[SFWeaponStretch] = []
	for z in weapon.stretches:
		zones.append(z.duplicate() as SFWeaponStretch if z != null else null)
	out.stretches = zones
	return out


## Mass the drawing has from its material density (ignores a set total weight).
static func _material_mass(weapon: SFWeapon) -> float:
	var set_mass: float = weapon.mass
	weapon.mass = 0.0
	var m: float = compute_mass(weapon)[&"mass"]
	weapon.mass = set_mass
	return m


# --- Mass -----------------------------------------------------------------------------------------

## Mass properties of the drawn shape: {mass, volume, centre_of_mass, inertia (about the centre of
## mass), sweet_spot, balance_reached (the X the centre of mass reached)}.
static func compute_mass(weapon: SFWeapon, row_height: float = ROW_HEIGHT) -> Dictionary:
	var pieces: Array[PackedFloat64Array] = _pieces(weapon, row_height)
	var out: Dictionary = {
		&"mass": 0.0, &"volume": 0.0, &"centre_of_mass": Vector3.ZERO,
		&"inertia": Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), &"sweet_spot": Vector3.ZERO,
		&"balance_reached": 0.0,
	}
	if pieces.is_empty():
		return out
	# Unweighted moments first: volume-density (q) along each piece is constant.
	var m0: float = 0.0
	var mx: float = 0.0
	var mxx: float = 0.0
	var volume: float = 0.0
	var x_lo: float = INF
	var x_hi: float = -INF
	for p in pieces:
		var q: float = p[3] * p[4] * p[5]
		m0 += q * _int_pow(p[0], p[1], 0)
		mx += q * _int_pow(p[0], p[1], 1)
		mxx += q * _int_pow(p[0], p[1], 2)
		volume += p[3] * p[5] * (p[1] - p[0])
		x_lo = minf(x_lo, p[0])
		x_hi = maxf(x_hi, p[1])
	if m0 <= 0.0:
		return out
	var c0: float = mx / m0
	var variance: float = maxf(mxx / m0 - c0 * c0, 0.0)
	# Density factor w(x) = 1 + k (x - c0): moves the centre of mass to c0 + k variance and keeps the
	# total, since the extra term integrates to zero about c0.
	var k: float = 0.0
	if weapon.balance_enabled and variance > 0.0:
		k = (weapon.balance_point - c0) / variance
		var room: float = 1.0 - MIN_BALANCE_DENSITY
		if x_hi > c0:
			k = maxf(k, -room / (x_hi - c0))
		if c0 > x_lo:
			k = minf(k, room / (c0 - x_lo))
	var a: float = 1.0 - k * c0  # w(x) = a + k x
	var m: float = 0.0
	var sx: float = 0.0
	var sy: float = 0.0
	var sxx: float = 0.0
	var syy: float = 0.0
	var sxy: float = 0.0
	var szz: float = 0.0
	for p in pieces:
		var q: float = p[3] * p[4] * p[5]
		var y: float = p[2]
		var w0: float = a * _int_pow(p[0], p[1], 0) + k * _int_pow(p[0], p[1], 1)
		var w1: float = a * _int_pow(p[0], p[1], 1) + k * _int_pow(p[0], p[1], 2)
		var w2: float = a * _int_pow(p[0], p[1], 2) + k * _int_pow(p[0], p[1], 3)
		m += q * w0
		sx += q * w1
		sy += q * y * w0
		sxx += q * w2
		syy += q * (y * y + p[5] * p[5] / 12.0) * w0
		sxy += q * y * w1
		szz += q * p[3] * p[3] / 12.0 * w0
	var scale: float = weapon.density
	if weapon.mass > 0.0:
		scale = weapon.mass / m
	m *= scale
	var com := Vector3(sx * scale / m, sy * scale / m, 0.0)
	# Inertia about the origin, then moved to the centre of mass (parallel axes).
	var ixx: float = (syy + szz) * scale - m * com.y * com.y
	var iyy: float = (sxx + szz) * scale - m * com.x * com.x
	var izz: float = (sxx + syy) * scale - m * (com.x * com.x + com.y * com.y)
	var ixy: float = -sxy * scale + m * com.x * com.y
	out[&"mass"] = m
	out[&"volume"] = volume
	out[&"centre_of_mass"] = com
	out[&"inertia"] = Basis(Vector3(ixx, ixy, 0.0), Vector3(ixy, iyy, 0.0), Vector3(0.0, 0.0, izz))
	out[&"balance_reached"] = com.x
	out[&"sweet_spot"] = sweet_spot(weapon.grip_a, com, m, izz)
	return out


## Centre of percussion for a swing about [param pivot] in the drawing plane (axis Z): along the
## line from the pivot through the centre of mass, at I_pivot / (m r).
static func sweet_spot(pivot: Vector3, com: Vector3, mass: float, izz_com: float) -> Vector3:
	var d := Vector2(com.x - pivot.x, com.y - pivot.y)
	var r: float = d.length()
	if mass <= 0.0 or r < 1e-6:
		return Vector3.ZERO
	var dist: float = (izz_com + mass * r * r) / (mass * r)
	var p: Vector2 = Vector2(pivot.x, pivot.y) + d / r * dist
	return Vector3(p.x, p.y, 0.0)


## Moment of inertia about the Z axis through [param pivot] (kg·m²): how hard the weapon is to
## start and stop swinging from that hand.
static func swing_inertia(weapon: SFWeapon, pivot: Vector3) -> float:
	var d := Vector2(weapon.centre_of_mass.x - pivot.x, weapon.centre_of_mass.y - pivot.y)
	return weapon.inertia.z.z + weapon.computed_mass * d.length_squared()


static func _int_pow(x0: float, x1: float, n: int) -> float:
	return (pow(x1, n + 1) - pow(x0, n + 1)) / float(n + 1)


## The shape as pieces [x0, x1, y, thickness, density factor, row height]: in each row, stretches covered by the
## same thickest part.
static func _pieces(weapon: SFWeapon, row_height: float) -> Array[PackedFloat64Array]:
	var parts: Array[SFWeaponPart] = []
	var y_lo: float = INF
	var y_hi: float = -INF
	for part in weapon.parts:
		if part == null or not part.is_valid():
			continue
		parts.append(part)
		for p in part.outline:
			y_lo = minf(y_lo, p.y)
			y_hi = maxf(y_hi, p.y)
	var out: Array[PackedFloat64Array] = []
	if parts.is_empty():
		return out
	var detailed: bool = not weapon.density_paint.is_empty()
	for part in parts:
		detailed = detailed or part.round
	var rows: int = maxi(1, ceili((y_hi - y_lo) / row_height - 1e-3))
	var dy: float = (y_hi - y_lo) / rows
	for r in rows:
		var y: float = y_lo + (r + 0.5) * dy
		var spans: Array = []  # per part: PackedFloat64Array of x pairs
		var cuts: Array[float] = []
		for part in parts:
			var s: PackedFloat64Array = _row_spans(part.outline, y)
			spans.append(s)
			for x in s:
				cuts.append(x)
		if cuts.is_empty():
			continue
		cuts.sort()
		for i in cuts.size() - 1:
			var x0: float = cuts[i]
			var x1: float = cuts[i + 1]
			if x1 - x0 < 1e-9:
				continue
			# Round parts and density paint vary along the row: integrate them in short steps.
			var steps: int = maxi(1, ceili((x1 - x0) / row_height - 1e-3)) if detailed else 1
			var dx: float = (x1 - x0) / steps
			for k in steps:
				var a: float = x0 + k * dx
				var b: float = a + dx
				var xm: float = (a + b) * 0.5
				var best: SFWeaponPart = null
				var best_t: float = 0.0
				for j in parts.size():
					var sp: PackedFloat64Array = spans[j]
					for t in range(0, sp.size(), 2):
						if xm > sp[t] and xm < sp[t + 1]:
							var part: SFWeaponPart = parts[j]
							var th: float = local_thickness(part, xm, y)
							if best == null or th > best_t or (th == best_t and part.density_scale > best.density_scale):
								best = part
								best_t = th
							break
				if best == null or best_t <= 0.0:
					continue
				var density: float = best.density_scale * (paint_factor(weapon, xm, y) if detailed else 1.0)
				if density > 0.0:
					out.append(PackedFloat64Array([a, b, y, best_t, density, dy]))
	return out


## Thickness of [param part] at a point inside it: its slab thickness, or for a round part the
## chord of the circle whose diameter is the outline's width at that X.
static func local_thickness(part: SFWeaponPart, x: float, y: float) -> float:
	if not part.round:
		return part.thickness
	var col: PackedFloat64Array = _row_spans(_swap(part.outline), x)
	for t in range(0, col.size(), 2):
		if y >= col[t] and y <= col[t + 1]:
			var r: float = (col[t + 1] - col[t]) * 0.5
			var d: float = y - (col[t] + col[t + 1]) * 0.5
			return 2.0 * sqrt(maxf(r * r - d * d, 0.0))
	return 0.0


## Density multiplier of the paint at a point: 1 + the sum of the dabs (x, y, radius, strength)
## with a smooth falloff to their edge, never below 0.
static func paint_factor(weapon: SFWeapon, x: float, y: float) -> float:
	var f: float = 1.0
	for dab in weapon.density_paint:
		var d2: float = (Vector2(x, y) - Vector2(dab.x, dab.y)).length_squared() / maxf(dab.z * dab.z, 1e-12)
		if d2 < 1.0:
			f += dab.w * (1.0 - d2) * (1.0 - d2)
	return maxf(f, 0.0)


static func _swap(outline: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in outline:
		out.append(Vector2(p.y, p.x))
	return out


## Where the horizontal line at [param y] is inside the outline: sorted x pairs (even-odd rule).
static func _row_spans(outline: PackedVector2Array, y: float) -> PackedFloat64Array:
	var xs: Array[float] = []
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
			xs.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
	xs.sort()
	var out := PackedFloat64Array()
	for i in range(0, xs.size() - 1, 2):
		out.append(xs[i])
		out.append(xs[i + 1])
	return out
