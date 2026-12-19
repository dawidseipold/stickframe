@tool
class_name SFWeaponTrail
extends RefCounted
## Builds a weapon trail ribbon from an [SFMotionHistory] (docs/FX.md §2, issue #32).
##
## The ribbon is the surface the item's edge swept: between two drawings the item's place follows
## a Catmull-Rom curve and its turn a slerp, so a fast swing drawn on twos still leaves a round arc
## (the way v44 interpolated in grip space). Pieces older than the trail's life are cut off; the
## ribbon thins out from its newest to its oldest end only in the style shader, never by blending.
## Vertex data the styles read: UV = (age 0-1, across 0-1), COLOR.r = strength from the edge
## speed, COLOR.g = sample tick / 1000. World space: show it with an identity transform.


## The ribbon for item [param item] with edge points [param edge_a] → [param edge_b] (item frame,
## metres). [param pixel_size] = metres per art pixel, to measure speeds in px per tick. Returns
## null when there is nothing to draw.
static func build(history: SFMotionHistory, item: StringName, edge_a: Vector3, edge_b: Vector3, settings: SFSmearSettings, pixel_size: float) -> ArrayMesh:
	var frames: Array[Dictionary] = []
	for s: Dictionary in history.get_samples():
		var items: Dictionary = s[&"items"]
		if items.has(item):
			frames.append({&"tick": float(int(s[&"tick"])), &"xform": items[item]})
	if frames.size() < 2:
		return null
	var now: float = float(history.get_now())
	var life: float = float(maxi(settings.trail_life, 1))
	var inner: Vector3 = edge_a.lerp(edge_b, settings.trail_inner)
	var outer: Vector3 = edge_a.lerp(edge_b, 1.0 + settings.trail_outer)
	var tip: Vector3 = edge_b

	var path: Array = _path(frames, settings)

	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var span: float = maxf(settings.trail_full_speed - settings.trail_threshold, 0.001)
	var prev_tip := Vector3.ZERO
	var prev_tick: float = 0.0
	var prev: Array = []
	for i in path.size():
		var tick: float = path[i][0]
		var x: Transform3D = path[i][1]
		var tip_now: Vector3 = x * tip
		var speed: float = 0.0
		if i > 0:
			speed = tip_now.distance_to(prev_tip) / maxf(tick - prev_tick, 0.001) / maxf(pixel_size, 1e-6)
		elif path.size() > 1:
			var x1: Transform3D = path[1][1]
			speed = (x1 * tip).distance_to(tip_now) / maxf(float(path[1][0]) - tick, 0.001) / maxf(pixel_size, 1e-6)
		var strength: float = clampf((speed - settings.trail_threshold) / span, 0.0, 1.0)
		var age: float = (now - tick) / life
		var row: Array = [x * inner, x * outer, age, strength, tick]
		if i > 0 and age < 1.0:
			var r0: Array = prev
			if float(r0[2]) > 1.0:
				# Cut the piece at the end of the trail's life.
				var cut: float = (1.0 - age) / maxf(float(r0[2]) - age, 1e-6)
				r0 = [(row[0] as Vector3).lerp(r0[0], cut), (row[1] as Vector3).lerp(r0[1], cut), 1.0, lerpf(strength, r0[3], cut), lerpf(tick, r0[4], cut)]
			_quad(verts, uvs, cols, r0, row)
		prev = row
		prev_tip = tip_now
		prev_tick = tick
	if verts.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Copies of the item's own shape [param shape] (triangles in the item frame) at the in-between
## places since the older drawings (Lez's smear rig: the blade copied along its swing with growing
## influence), so the smear is the blade's whole silhouette swept, hilt to tip. UV = (age, along
## the blade 0-1 from [param edge_a] to [param edge_b]), COLOR.r = strength. Null when nothing.
static func build_copies(history: SFMotionHistory, item: StringName, shape: PackedVector3Array, edge_a: Vector3, edge_b: Vector3, settings: SFSmearSettings, pixel_size: float) -> ArrayMesh:
	if shape.is_empty():
		return null
	var frames: Array[Dictionary] = []
	for s: Dictionary in history.get_samples():
		var items: Dictionary = s[&"items"]
		if items.has(item):
			frames.append({&"tick": float(int(s[&"tick"])), &"xform": items[item]})
	if frames.size() < 2:
		return null
	var now: float = float(history.get_now())
	var life: float = float(maxi(settings.trail_life, 1))
	var span: float = maxf(settings.trail_full_speed - settings.trail_threshold, 0.001)
	var path: Array = _path(frames, settings)
	var axis: Vector3 = edge_b - edge_a
	var length2: float = maxf(axis.length_squared(), 1e-6)
	var along := PackedFloat32Array()
	along.resize(shape.size())
	for v in shape.size():
		along[v] = clampf((shape[v] - edge_a).dot(axis) / length2, 0.0, 1.0)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	# Oldest copy first, so newer copies (drawn later) sit on top in the same layer.
	for i in path.size() - 1:
		var tick: float = path[i][0]
		var age: float = (now - tick) / life
		if age >= 1.0:
			continue
		var x: Transform3D = path[i][1]
		var x1: Transform3D = path[i + 1][1]
		var dt: float = maxf(float(path[i + 1][0]) - tick, 0.001)
		var speed: float = (x1 * edge_b).distance_to(x * edge_b) / dt / maxf(pixel_size, 1e-6)
		var strength: float = clampf((speed - settings.trail_threshold) / span, 0.0, 1.0)
		if strength <= 0.0:
			continue
		var col := Color(strength, fmod(tick, 1000.0) / 1000.0, 0.0, 1.0)
		for v in shape.size():
			verts.append(x * shape[v])
			uvs.append(Vector2(age, along[v]))
			cols.append(col)
	if verts.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The triangles of [param mesh] (every surface, unindexed) moved by [param xform].
static func mesh_triangles(mesh: Mesh, xform: Transform3D = Transform3D.IDENTITY) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh == null:
		return out
	for surface in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if index.is_empty():
			for p in points:
				out.append(xform * p)
		else:
			for k in index:
				out.append(xform * points[k])
	return out


## Dense places along the motion, oldest first: [tick, transform]. Between two drawings the place
## follows a Catmull-Rom curve and the turn a slerp.
static func _path(frames: Array[Dictionary], settings: SFSmearSettings) -> Array:
	var path: Array = []
	for k in range(1, frames.size()):
		var a: Dictionary = frames[k - 1]
		var b: Dictionary = frames[k]
		var p0: Vector3 = (frames[k - 2][&"xform"] as Transform3D).origin if k >= 2 else (a[&"xform"] as Transform3D).origin
		var p3: Vector3 = (frames[k + 1][&"xform"] as Transform3D).origin if k + 1 < frames.size() else (b[&"xform"] as Transform3D).origin
		var ta: Transform3D = a[&"xform"]
		var tb: Transform3D = b[&"xform"]
		var qa: Quaternion = ta.basis.get_rotation_quaternion()
		var qb: Quaternion = tb.basis.get_rotation_quaternion()
		var sa: Vector3 = ta.basis.get_scale()
		var steps: int = maxi(settings.trail_substeps, 1)
		for s in range(0 if k == 1 else 1, steps + 1):
			var u: float = float(s) / float(steps)
			var origin: Vector3 = ta.origin.cubic_interpolate(tb.origin, p0, p3, u)
			var basis := Basis(qa.slerp(qb, u)).scaled(sa)
			path.append([lerpf(float(a[&"tick"]), float(b[&"tick"]), u), Transform3D(basis, origin)])
	return path



static func _quad(verts: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray, a: Array, b: Array) -> void:
	var corners: Array = [[a, 0], [b, 0], [b, 1], [a, 0], [b, 1], [a, 1]]
	for c: Array in corners:
		var r: Array = c[0]
		var side: int = c[1]
		verts.append(r[side])
		uvs.append(Vector2(clampf(float(r[2]), 0.0, 1.0), float(side)))
		cols.append(Color(float(r[3]), fmod(float(r[4]), 1000.0) / 1000.0, 0.0, 1.0))
