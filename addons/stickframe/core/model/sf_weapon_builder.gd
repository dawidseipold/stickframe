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
			var xm: float = (x0 + x1) * 0.5
			var best: SFWeaponPart = null
			for j in parts.size():
				var s: PackedFloat64Array = spans[j]
				for t in range(0, s.size(), 2):
					if xm > s[t] and xm < s[t + 1]:
						var part: SFWeaponPart = parts[j]
						if best == null or part.thickness > best.thickness or (part.thickness == best.thickness and part.density_scale > best.density_scale):
							best = part
						break
			if best != null and best.density_scale > 0.0:
				out.append(PackedFloat64Array([x0, x1, y, best.thickness, best.density_scale, dy]))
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
