@tool
class_name SFWeaponTrail
extends RefCounted
## Builds a weapon trail ribbon from an [SFMotionHistory] (docs/FX.md §2, issue #32).
##
## The ribbon is the surface the item's edge swept: between two drawings the item's place follows
## a Catmull-Rom curve and its turn a slerp, so a fast swing drawn on twos still leaves a round arc
## (the way v44 interpolated in grip space). Pieces older than the trail's life are cut off; the
## ribbon thins out from its newest to its oldest end only in the style shader, never by blending.
## The ribbon covers the whole blade at the blade; the nearer a point is to the tip, the longer its
## trail, so the old end narrows to the tip's path ([member SFSmearSettings.trail_taper]).
## Vertex data the styles read: UV = (age 0-1, across 0-1), COLOR.r = strength from the edge
## speed, COLOR.g = sample tick / 1000. World space: show it with an identity transform.


## The ribbon for item [param item] with edge points [param edge_a] → [param edge_b] (item frame,
## metres). [param pixel_size] = metres per art pixel, to measure speeds in px per tick. Returns
## null when there is nothing to draw.
static func build(history: SFMotionHistory, item: StringName, edge_a: Vector3, edge_b: Vector3, settings: SFSmearSettings, pixel_size: float) -> ArrayMesh:
	var frames: Array[Dictionary] = relative_frames(history, item)
	if frames.size() < 2:
		return null
	var now: float = float(history.get_now())
	var latest: float = float(frames[-1][&"tick"])
	if now - latest >= float(settings.trail_hold):
		return null
	# The smear spans the last in-between (or more drawings with trail_span), measured from the
	# drawing on screen: it belongs to that drawing and goes with it.
	var gap: float = maxf(latest - float(frames[-2][&"tick"]), 1.0)
	var life: float = gap * settings.trail_span
	var outer: Vector3 = edge_a.lerp(edge_b, 1.0 + settings.trail_outer)
	var tip: Vector3 = edge_b
	var anchor: Vector3 = anchor_of(history.get_samples()[-1])

	var path: Array = _path(frames, settings)

	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var span: float = maxf(settings.trail_full_speed - settings.trail_threshold, 0.001)
	var prev_tip := Vector3.ZERO
	var prev_tick: float = 0.0
	var prev: Array = []
	var strongest: float = 0.0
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
		var age: float = (latest - tick) / life
		if age < 1.0:
			strongest = maxf(strongest, strength)
		# Point f of the blade (0 base, 1 tip) trails for f^(1/taper) of the life, so at this age
		# the band runs from f = age^taper to the tip: whole blade at the blade, tip only at the end.
		var from: float = lerpf(settings.trail_inner, 1.0, pow(clampf(age, 0.0, 1.0), settings.trail_taper))
		var inner: Vector3 = edge_a.lerp(edge_b, from)
		var row: Array = [x * inner + anchor, x * outer + anchor, age, strength, tick]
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
	if verts.is_empty() or strongest <= 0.0:
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The item's places at each drawing, relative to the character's anchor (its hips) at that
## drawing: a weapon trail shows the swing, not the character's travel (Dawid 2026-12-19: a dash
## with a still sword leaves body streaks on the sword, never a weapon smear).
static func relative_frames(history: SFMotionHistory, item: StringName) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for s: Dictionary in history.get_samples():
		var items: Dictionary = s[&"items"]
		if items.has(item):
			var x: Transform3D = items[item]
			x.origin -= anchor_of(s)
			frames.append({&"tick": float(int(s[&"tick"])), &"xform": x})
	return frames


## The character's anchor in a history sample: the root bone's place (zero without bones).
static func anchor_of(sample: Dictionary) -> Vector3:
	var bones: Array = sample.get(&"bones", [])
	return (bones[0] as Transform3D).origin if not bones.is_empty() else Vector3.ZERO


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
