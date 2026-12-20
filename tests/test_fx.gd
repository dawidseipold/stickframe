extends "res://tests/sf_test_suite.gd"
## Motion smears (#32): motion history and weapon trail ribbons; simulated explosion (#34).
## Headless, no rendering.
## Run: godot --headless --path . --script res://tests/test_fx.gd

const EDGE_A := Vector3(0.2, 0, 0)
const EDGE_B := Vector3(1.0, 0, 0)


func _initialize() -> void:
	_check_holds_add_no_samples()
	_check_jumps_reset()
	_check_old_samples_dropped()
	_check_bone_velocity()
	_check_trail_needs_motion()
	_check_trail_arc_and_ages()
	_check_trail_is_deterministic()
	_check_trail_strength_from_speed()
	_check_travel_alone_leaves_no_trail()
	_check_fire_sim()
	_check_styles()
	_check_explosion()
	finish()


func _bones(x: float) -> Array[Transform3D]:
	return [Transform3D(Basis.IDENTITY, Vector3(x, 1, 0)), Transform3D(Basis.IDENTITY, Vector3(x, 2, 0))]


## Sword swung about the hand at the origin: angle in degrees, in the XY plane.
func _sword(angle: float) -> Dictionary[StringName, Transform3D]:
	return {&"RightHand": Transform3D(Basis(Vector3.BACK, deg_to_rad(angle)), Vector3.ZERO)}


func _check_holds_add_no_samples() -> void:
	var h := SFMotionHistory.new()
	h.record_transforms(0, _bones(0))
	h.record_transforms(1, _bones(0))
	h.record_transforms(2, _bones(0))
	expect(h.get_sample_count() == 1 and h.get_hold_age() == 2, "a held drawing is one sample; the hold age counts on")
	h.record_transforms(3, _bones(0.1))
	expect(h.get_sample_count() == 2 and h.get_hold_age() == 0, "a new drawing adds a sample")


func _check_jumps_reset() -> void:
	var h := SFMotionHistory.new()
	h.record_transforms(0, _bones(0))
	h.record_transforms(2, _bones(0.1))
	h.record_transforms(1, _bones(0.2))
	expect(h.get_sample_count() == 1, "going back in time resets the history (scrub)")
	h.record_transforms(2, _bones(0.3))
	h.record_transforms(3, _bones(0.4), {}, false)
	expect(h.get_sample_count() == 1, "a cut (continuous = false) resets the history")
	h.record_transforms(4, _bones(9.0))
	expect(h.get_sample_count() == 1, "a teleport resets the history")


func _check_old_samples_dropped() -> void:
	var h := SFMotionHistory.new()
	h.max_age = 10
	for t in 30:
		h.record_transforms(t, _bones(t * 0.01))
	var samples: Array[Dictionary] = h.get_samples()
	expect(29 - int(samples[1][&"tick"]) <= 10, "samples older than max_age are dropped (one kept to cut the oldest arc)")


func _check_bone_velocity() -> void:
	var h := SFMotionHistory.new()
	h.record_transforms(0, _bones(0))
	h.record_transforms(4, _bones(0.4))
	expect(h.get_bone_velocity(0).is_equal_approx(Vector3(0.1, 0, 0)), "bone velocity is per tick between the last two drawings")


func _check_trail_needs_motion() -> void:
	var h := SFMotionHistory.new()
	var s := SFSmearSettings.new()
	h.record_transforms(0, _bones(0), _sword(0))
	expect(SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02) == null, "no trail from a single drawing")
	h.record_transforms(2, _bones(0), _sword(90))
	expect(SFWeaponTrail.build(h, &"LeftHand", EDGE_A, EDGE_B, s, 0.02) == null, "no trail for an item that isn't held")


func _check_trail_arc_and_ages() -> void:
	var h := SFMotionHistory.new()
	var s := SFSmearSettings.new()
	s.trail_inner = 0.0
	s.trail_outer = 0.0
	s.trail_span = 1.0
	h.record_transforms(0, _bones(0), _sword(0))
	h.record_transforms(2, _bones(0), _sword(90))
	var mesh: ArrayMesh = SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02)
	expect(mesh != null, "two drawings make a ribbon")
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var round_arc := true
	var inner_ok := true
	for i in verts.size():
		var r: float = verts[i].length()
		if uvs[i].y > 0.5:
			if absf(r - EDGE_B.length()) > 0.02:
				round_arc = false
		else:
			if r < EDGE_A.length() - 0.02 or r > EDGE_B.length() + 0.02:
				inner_ok = false
	expect(round_arc, "the tip side of a swing about the hand is a round arc, not a straight chord")
	expect(inner_ok, "the inner edge stays on the blade")
	var newest_inner := INF
	var oldest_inner := -INF
	for i in verts.size():
		if uvs[i].y < 0.5:
			if is_zero_approx(uvs[i].x):
				newest_inner = verts[i].length()
			oldest_inner = maxf(oldest_inner, verts[i].length()) if uvs[i].x >= 0.06 else oldest_inner
	expect(newest_inner < oldest_inner, "the crescent is wide at the blade and narrows towards its old end")
	var ages_ok := true
	for uv in uvs:
		if uv.x < 0.0 or uv.x > 1.0:
			ages_ok = false
	expect(ages_ok, "ages run from 0 to 1")
	h.record_transforms(40, _bones(0), _sword(90))
	expect(SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02) == null, "the trail dies after its life")


func _check_trail_is_deterministic() -> void:
	var meshes: Array[PackedVector3Array] = []
	for run in 2:
		var h := SFMotionHistory.new()
		var s := SFSmearSettings.new()
		for t in 6:
			h.record_transforms(t * 2, _bones(0), _sword(t * 25.0))
		meshes.append(SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	expect(meshes[0] == meshes[1], "the same records build the same ribbon")


func _check_trail_strength_from_speed() -> void:
	var strengths: Array[float] = []
	for angle: float in [5.0, 120.0]:
		var h := SFMotionHistory.new()
		var s := SFSmearSettings.new()
		h.record_transforms(0, _bones(0), _sword(0))
		h.record_transforms(2, _bones(0), _sword(angle))
		var mesh: ArrayMesh = SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02)
		if mesh == null:
			strengths.append(0.0)
			continue
		var cols: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		strengths.append(cols[cols.size() - 1].r)
	expect(strengths[0] == 0.0 and strengths[1] > 0.9, "slow edges leave no trail, fast ones full strength")


func _check_travel_alone_leaves_no_trail() -> void:
	var h := SFMotionHistory.new()
	var s := SFSmearSettings.new()
	s.trail_threshold = 0.5
	# The whole character (root bone and sword) slides one metre per drawing, sword still in hand.
	for k in 4:
		var x: float = float(k)
		h.record_transforms(k * 2, _bones(x), {&"RightHand": Transform3D(Basis.IDENTITY, Vector3(x, 0, 0))})
	expect(SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02) == null, "travel with a still weapon leaves no weapon smear")


func _check_fire_sim() -> void:
	var blade := PackedVector3Array([EDGE_A, EDGE_B, EDGE_A, EDGE_B])
	var counts: Array[int] = []
	var places: Array[PackedVector3Array] = []
	for swing: bool in [false, true, true]:
		var h := SFMotionHistory.new()
		var sim := SFFireSim.new()
		var s := SFFireSettings.new()
		for t in 8:
			h.record_transforms(t, _bones(0), _sword(float(t / 2) * 40.0 if swing else 0.0))
			sim.step(t, h, &"RightHand", blade, s, 0.02)
		counts.append(sim.get_flame_count())
		places.append(sim.positions.duplicate())
	expect(counts[0] > 0, "a blade at rest still licks")
	expect(counts[1] > counts[0] * 2, "a swing lays a band of flames")
	expect(places[1] == places[2], "the same records give the same fire")


func _check_styles() -> void:
	for style: SFTrailStyle in [SFTrailStyle.make_wind(), SFTrailStyle.make_fire()]:
		var m: ShaderMaterial = style.make_material()
		expect(m.shader == style.shader and int(m.get_shader_parameter(&"colour_count")) == style.colours.size(), "%s style makes its material" % style.id)


## Simulated explosion (#34): a fluid that is seeded, evolves every drawing, rises, turns to smoke.
func _check_explosion() -> void:
	var s := SFExplosionSettings.new()
	s.cell_size = 0.14  # coarse: a quick test
	s.area = Vector2(7, 7)
	s.pressure_passes = 12
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFExplosionSim.get_bounds(s, pixel)
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin := -bounds.position
	var a := SFExplosionSim.new(s)
	var b := SFExplosionSim.new(s)
	a.run_to(20)
	b.run_to(20)
	expect(a.render(size, pixel, origin).get_data() == b.render(size, pixel, origin).get_data(), "explosion: same seed, same pixels")
	var other := s.duplicate() as SFExplosionSettings
	other.rng_seed = s.rng_seed + 1
	var c := SFExplosionSim.new(other)
	c.run_to(20)
	expect(c.render(size, pixel, origin).get_data() != a.render(size, pixel, origin).get_data(), "explosion: another seed, another explosion")
	var sim := SFExplosionSim.new(s)
	var last := PackedByteArray()
	var evolves := true
	var colours: Dictionary = {}
	var smoke_seen := false
	var top_early: float = 0.0
	var top_late: float = 0.0
	var t: int = 0
	while t < 70:
		sim.run_to(t)
		var image: Image = sim.render(size, pixel, origin)
		var data: PackedByteArray = image.get_data()
		evolves = evolves and data != last
		last = data
		var used: Rect2i = image.get_used_rect()
		if t == 4:
			top_early = used.position.y
		if t == 40:
			top_late = used.position.y
		for y in range(0, size.y, 3):
			for x in range(0, size.x, 3):
				var px: Color = image.get_pixel(x, y)
				if px.a > 0.0:
					colours[px.to_html()] = true
					smoke_seen = smoke_seen or px.is_equal_approx(s.smoke_colour) or px.is_equal_approx(s.smoke_rim)
		t += s.step_ticks
	expect(evolves, "explosion: the picture changes on every drawing (no static preset)")
	expect(top_late < top_early - 20, "explosion: the hot gas rises (top %d -> %d px)" % [top_early, top_late])
	var allowed: Dictionary = {s.smoke_colour.to_html(): true, s.smoke_rim.to_html(): true}
	for col in s.colours:
		allowed[col.to_html()] = true
	var flat := true
	for k in colours:
		flat = flat and allowed.has(k)
	expect(flat and colours.size() >= 4, "explosion: only the flat fire and smoke colours (%d used)" % colours.size())
	expect(smoke_seen, "explosion: burnt fuel leaves smoke")
	var held := SFExplosionSim.new(s)
	held.run_to(SFExplosionSim.shown_tick(21, s))
	expect(held.render(size, pixel, origin).get_data() == a.render(size, pixel, origin).get_data(), "explosion: drawn on twos (tick 21 shows tick 20)")
	var gone := SFExplosionSim.new(s)
	gone.run_to(400)
	expect(not gone.is_alive(), "explosion: it clears in the end")
