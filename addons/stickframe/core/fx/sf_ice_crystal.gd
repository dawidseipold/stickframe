@tool
class_name SFIceCrystal
extends RefCounted
## Ice geometry for [SFIceSim] (docs/FX.md §4, issue #208): a crystal is a convex set of planes
## (a sharp faceted blade, like anime ice), turned into triangles for the rasteriser, and split
## into real 3D Voronoi pieces when it cracks (each piece = the crystal's planes + bisector planes).
## Pure geometry: every random choice comes from the generator passed in.


## The planes (outward normals, local space, axis +y from the root) of one tapered faceted blade
## [param length] long and [param radius] thick. [param back_tip] > 0 gives a second, shorter point
## at the back (a free-flying icicle, pointed at both ends), as a share of the length. [param sharpness]
## above 1 starts the point lower down and never breaks it off.
static func blade(rng: RandomNumberGenerator, length: float, radius: float, back_tip: float = 0.0, sharpness: float = 1.0) -> Array[Plane]:
	var planes: Array[Plane] = []
	var sides: int = rng.randi_range(4, 6)
	var y0: float = -0.15 * length
	var body: float = length * rng.randf_range(0.35, 0.6) / sharpness
	var top_r: float = radius * rng.randf_range(0.45, 0.7)
	var t: float = atan((radius - top_r) / (body - y0))
	var twist: float = rng.randf() * TAU
	var angles: PackedFloat32Array = []
	for i in sides:
		angles.append(twist + (float(i) + rng.randf_range(-0.25, 0.25)) / sides * TAU)
	for a in angles:
		var r: float = radius * rng.randf_range(0.8, 1.15)
		var n := Vector3(cos(a) * cos(t), sin(t), sin(a) * cos(t))
		planes.append(Plane(n, n.dot(Vector3(cos(a) * r, y0, sin(a) * r))))
	# Tip facets converge on a slightly offset point.
	var tip := Vector3(rng.randf_range(-0.15, 0.15) * radius, length, rng.randf_range(-0.15, 0.15) * radius)
	var h: float = length - body
	for i in sides:
		var b: float = angles[i] + PI / sides + rng.randf_range(-0.2, 0.2)
		var phi: float = atan(top_r * rng.randf_range(0.9, 1.4) / h)
		var n := Vector3(cos(b) * cos(phi), sin(phi), sin(b) * cos(phi))
		planes.append(Plane(n, n.dot(tip)))
	# Sometimes a chisel cut across the tip, like broken anime ice.
	if rng.randf() < 0.35 and sharpness <= 1.0:
		var c: float = rng.randf() * TAU
		var e: float = deg_to_rad(rng.randf_range(35.0, 60.0))
		var n := Vector3(cos(c) * sin(e), cos(e), sin(c) * sin(e))
		planes.append(Plane(n, n.dot(Vector3(0, length * rng.randf_range(0.8, 0.92), 0))))
	if back_tip > 0.0:
		var bt := Vector3(0, y0 - back_tip * length, 0)
		for i in sides:
			var b: float = angles[i] + PI / sides
			var phi: float = atan(radius / (back_tip * length))
			var n := Vector3(cos(b) * cos(phi), -sin(phi), sin(b) * cos(phi))
			planes.append(Plane(n, n.dot(bt)))
		return planes
	planes.append(Plane(Vector3.DOWN, -y0))
	return planes


## [param planes] moved by [param xf].
static func transform_planes(planes: Array[Plane], xf: Transform3D) -> Array[Plane]:
	var out: Array[Plane] = []
	for p in planes:
		out.append(xf * p)
	return out


static func inside(planes: Array[Plane], p: Vector3) -> bool:
	for pl in planes:
		if pl.distance_to(p) > 0.0:
			return false
	return true


## The corners of the convex body, without duplicates (fewer than 4 = degenerate).
static func corners(planes: Array[Plane]) -> PackedVector3Array:
	var raw: PackedVector3Array = Geometry3D.compute_convex_mesh_points(planes)
	var pts := PackedVector3Array()
	for p in raw:
		var dup := false
		for q in pts:
			if q.distance_squared_to(p) < 1e-8:
				dup = true
				break
		if not dup:
			pts.append(p)
	return pts


## The body as triangles relative to [param offset]: {tris: PackedVector3Array (3 corners each),
## normals: PackedVector3Array (one per triangle), inner: PackedByteArray (1 = a fresh fracture face,
## drawn frosty white), corners: PackedVector3Array, radius: float}. Faces on planes flagged in
## [param inner] are fracture faces. Empty tris when the body is degenerate.
static func body(planes: Array[Plane], inner: PackedByteArray = PackedByteArray(), offset: Vector3 = Vector3.ZERO) -> Dictionary:
	if SFFast.is_available() and inner.is_empty() and offset == Vector3.ZERO:
		return _read_bodies(SFFast.kernels().call(&"crystal_body", planes))[0]
	var tris := PackedVector3Array()
	var normals := PackedVector3Array()
	var flags := PackedByteArray()
	var pts: PackedVector3Array = corners(planes)
	var local := PackedVector3Array()
	var radius: float = 0.0
	if pts.size() >= 4:
		for p in pts:
			local.append(p - offset)
			radius = maxf(radius, (p - offset).length())
		for i in planes.size():
			var pl: Plane = planes[i]
			var face: Array[Vector3] = []
			for p in pts:
				if absf(pl.distance_to(p)) < 1e-4:
					face.append(p)
			if face.size() < 3:
				continue
			var c := Vector3.ZERO
			for p in face:
				c += p
			c /= face.size()
			var u: Vector3 = (face[0] - c).normalized()
			var v: Vector3 = pl.normal.cross(u)
			face.sort_custom(func(a: Vector3, b: Vector3) -> bool:
				return atan2((a - c).dot(v), (a - c).dot(u)) < atan2((b - c).dot(v), (b - c).dot(u)))
			var flag: int = 1 if i < inner.size() and inner[i] != 0 else 0
			for k in range(1, face.size() - 1):
				tris.append(face[0] - offset)
				tris.append(face[k] - offset)
				tris.append(face[k + 1] - offset)
				normals.append(pl.normal)
				flags.append(flag)
	return {&"tris": tris, &"normals": normals, &"inner": flags, &"corners": local, &"radius": radius}


## A rubble chunk around [param at]: a jittered octahedron, as a body.
static func rock(rng: RandomNumberGenerator, at: Vector3, r: float) -> Dictionary:
	var v: Array[Vector3] = []
	for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		v.append(at + (d * rng.randf_range(0.6, 1.3) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))) * r + Vector3(0, r * 0.4, 0))
	var tris := PackedVector3Array()
	var normals := PackedVector3Array()
	var flags := PackedByteArray()
	for f: Array in [[0, 4, 3], [0, 3, 5], [0, 5, 2], [0, 2, 4], [1, 3, 4], [1, 5, 3], [1, 2, 5], [1, 4, 2]]:
		var a: Vector3 = v[f[0]]
		var b: Vector3 = v[f[1]]
		var c: Vector3 = v[f[2]]
		var n: Vector3 = (b - a).cross(c - a).normalized()
		if n.dot((a + b + c) / 3.0 - at) < 0.0:
			n = -n
		tris.append_array([a, b, c])
		normals.append(n)
		flags.append(0)
	return {&"tris": tris, &"normals": normals, &"inner": flags, &"corners": PackedVector3Array(v), &"radius": r * 1.5}


## Joins bodies into one (same space).
static func merge(bodies: Array[Dictionary]) -> Dictionary:
	var tris := PackedVector3Array()
	var normals := PackedVector3Array()
	var flags := PackedByteArray()
	var pts := PackedVector3Array()
	var radius: float = 0.0
	for b in bodies:
		tris.append_array(b[&"tris"])
		normals.append_array(b[&"normals"])
		flags.append_array(b[&"inner"])
		pts.append_array(b[&"corners"])
		radius = maxf(radius, float(b[&"radius"]))
	return {&"tris": tris, &"normals": normals, &"inner": flags, &"corners": pts, &"radius": radius}


## Voronoi cells of the body: each is {planes, inner (PackedByteArray), seed}. [param count] seeds
## are spread inside the body.
static func fracture(rng: RandomNumberGenerator, planes: Array[Plane], count: int) -> Array[Dictionary]:
	var cells: Array[Dictionary] = []
	var pts: PackedVector3Array = Geometry3D.compute_convex_mesh_points(planes)
	if pts.is_empty():
		return cells
	var lo: Vector3 = pts[0]
	var hi: Vector3 = pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var seeds: Array[Vector3] = []
	var tries: int = 0
	while seeds.size() < count and tries < count * 60:
		tries += 1
		var s := Vector3(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y), rng.randf_range(lo.z, hi.z))
		if inside(planes, s):
			seeds.append(s)
	for i in seeds.size():
		var cp: Array[Plane] = planes.duplicate()
		var inner := PackedByteArray()
		inner.resize(planes.size())
		for j in seeds.size():
			if i == j:
				continue
			var n: Vector3 = (seeds[j] - seeds[i]).normalized()
			cp.append(Plane(n, n.dot((seeds[i] + seeds[j]) * 0.5)))
			inner.append(1)
		cells.append({&"planes": cp, &"inner": inner, &"seed": seeds[i]})
	return cells


## The bodies of the Voronoi cells of the body, each round its own centre: [{body, centre}].
## [param count] 1 = the body whole, as one piece.
static func pieces(rng: RandomNumberGenerator, planes: Array[Plane], count: int) -> Array[Dictionary]:
	if SFFast.is_available():
		return _read_bodies(SFFast.kernels().call(&"crystal_fracture", planes, count, rng))
	var out: Array[Dictionary] = []
	var cells: Array[Dictionary] = [{&"planes": planes, &"inner": PackedByteArray()}]
	if count > 1:
		cells = fracture(rng, planes, count)
	for cell in cells:
		var pts: PackedVector3Array = corners(cell[&"planes"])
		if pts.size() < 4:
			continue
		var centre := Vector3.ZERO
		for p in pts:
			centre += p
		centre /= float(pts.size())
		var b: Dictionary = body(cell[&"planes"], cell[&"inner"], centre)
		if not (b[&"tris"] as PackedVector3Array).is_empty():
			b[&"centre"] = centre
			out.append(b)
	return out


## Bodies as the C++ side packs them (native/stickframe_fast/src/crystal.cpp).
static func _read_bodies(data: PackedByteArray) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: int = 0
	while at < data.size():
		var points: int = data.decode_s32(at) * 12
		var faces: int = data.decode_s32(at + 4)
		var b: Dictionary = {&"radius": data.decode_float(at + 8),
			&"centre": Vector3(data.decode_float(at + 12), data.decode_float(at + 16), data.decode_float(at + 20))}
		at += 24
		b[&"corners"] = data.slice(at, at + points).to_vector3_array()
		at += points
		b[&"tris"] = data.slice(at, at + faces * 36).to_vector3_array()
		at += faces * 36
		b[&"normals"] = data.slice(at, at + faces * 12).to_vector3_array()
		at += faces * 12
		b[&"inner"] = data.slice(at, at + faces)
		at += faces
		out.append(b)
	return out


## Basis whose y axis is [param axis], turned [param twist] radians around it.
static func basis_from(axis: Vector3, twist: float) -> Basis:
	var y: Vector3 = axis.normalized()
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z: Vector3 = x.cross(y)
	return Basis(x, y, z) * Basis(Vector3.UP, twist)
