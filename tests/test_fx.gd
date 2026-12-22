extends "res://tests/sf_test_suite.gd"
## Motion smears (#32): motion history and weapon trail ribbons; simulated explosion (#34, #174).
## Headless, no rendering; the explosion simulation needs a GPU (xvfb + --rendering-driver vulkan).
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
	_check_explosion_settings()
	_check_explosion()
	_check_sparks()
	_check_spark_direction()
	_check_ice()
	_check_water()
	_check_wind()
	_check_lightning()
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


## Explosion settings (#174): flame presets, migration from the 2D explosion (no GPU needed).
func _check_explosion_settings() -> void:
	var s := SFExplosionSettings.new()
	expect(s.get_fire_colours() == SFExplosionSettings.flame_colours(SFExplosionSettings.Flame.RED_ORANGE), "explosion: red-orange flame by default")
	s.flame = SFExplosionSettings.Flame.BLUE
	expect(s.fire_colours == SFExplosionSettings.flame_colours(SFExplosionSettings.Flame.BLUE) and s.get_glow() > s.glow, "explosion: a blue flame preset fills the colours and glows brighter")
	s.flame = SFExplosionSettings.Flame.CUSTOM
	s.fire_colours[0] = Color.MAGENTA
	expect(s.get_fire_colours()[0] == Color.MAGENTA, "explosion: custom flame colours are used as set")
	var old := SFExplosionSettings.new()
	old.format_version = 1
	old.cell_size = 0.07
	old.set(&"burst_ticks", 6)
	old.set(&"heat_stops", PackedFloat32Array([0.35]))
	expect(old.upgrade() == OK and old.format_version == 2 and is_equal_approx(old.cell_size, SFExplosionSettings.new().cell_size) and old.legacy_properties.is_empty(), "explosion: a 2D explosion (version 1) upgrades to the 3D defaults")


## Simulated explosion (#174): a seeded 3D fluid on the GPU that evolves every drawing, rises,
## turns to smoke, shades into flat colours and is pushed by the character. Needs a GPU.
func _check_explosion() -> void:
	if DisplayServer.get_name() == "headless" or not SFExplosionSim.is_supported():
		print("skip explosion simulation checks: no GPU (run under xvfb with --rendering-driver vulkan)")
		return
	var s := SFExplosionSettings.new()
	s.cell_size = 0.2  # coarse and small: a quick test
	s.area = Vector3(4.8, 8.0, 4.8)
	s.pressure_passes = 12
	s.a_count = 600
	s.b_count = 300
	s.particle_radius = 0.3
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFExplosionSim.get_bounds(s, pixel)
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin := -bounds.position
	var a := SFExplosionSim.new(s)
	var b := SFExplosionSim.new(s)
	a.run_to(30)
	b.run_to(30)
	var a30: PackedByteArray = a.render(size, pixel, origin).get_data()
	expect(a30 == b.render(size, pixel, origin).get_data(), "explosion: same seed, same pixels")
	b.free_gpu()
	var other := s.duplicate() as SFExplosionSettings
	other.rng_seed = s.rng_seed + 1
	var c := SFExplosionSim.new(other)
	c.run_to(30)
	expect(c.render(size, pixel, origin).get_data() != a30, "explosion: another seed, another explosion")
	c.free_gpu()
	var held := SFExplosionSim.new(s)
	held.run_to(SFExplosionSim.shown_tick(31, s))
	expect(held.render(size, pixel, origin).get_data() == a30, "explosion: drawn on twos (tick 31 shows tick 30)")
	held.free_gpu()
	a.free_gpu()
	var sim := SFExplosionSim.new(s)
	var last := PackedByteArray()
	var evolves := true
	var colours: Dictionary = {}
	var smoke_seen := false
	var top_early: float = 0.0
	var top_late: float = 0.0
	var allowed: Dictionary = {}
	for col in s.get_fire_colours():
		allowed[col.to_html()] = true
	var smoke: Dictionary = {}
	for col in s.smoke_colours:
		allowed[col.to_html()] = true
		smoke[col.to_html()] = true
	var t: int = 10
	while t <= 120:
		sim.run_to(t)
		var image: Image = sim.render(size, pixel, origin)
		var data: PackedByteArray = image.get_data()
		evolves = evolves and data != last
		last = data
		var used: Rect2i = image.get_used_rect()
		if t == 20:
			top_early = used.position.y
		if t == 80:
			top_late = used.position.y
		for y in range(0, size.y, 2):
			for x in range(0, size.x, 2):
				var px: Color = image.get_pixel(x, y)
				if px.a > 0.0:
					colours[px.to_html()] = true
					smoke_seen = smoke_seen or smoke.has(px.to_html())
		t += s.step_ticks * 5
	expect(evolves, "explosion: the picture changes on every drawing (no static preset)")
	expect(top_late < top_early - 20, "explosion: the hot gas rises (top %d -> %d px)" % [top_early, top_late])
	var flat := true
	for k in colours:
		flat = flat and allowed.has(k)
	expect(flat and colours.size() >= 4, "explosion: only the flat fire and smoke colours (%d used)" % colours.size())
	expect(smoke_seen, "explosion: burnt fuel leaves smoke")
	sim.free_gpu()
	# A body sweeping through the cloud pushes the gas: the picture differs from one without it.
	var still := SFExplosionSim.new(s)
	var pushed := SFExplosionSim.new(s)
	pushed.set_body([[Vector2(-0.4, 0.2), Vector2(-0.4, 1.6), 0.3, Vector2(8.0, 0.0)]])
	still.run_to(40)
	pushed.run_to(40)
	expect(still.render(size, pixel, origin).get_data() != pushed.render(size, pixel, origin).get_data(), "explosion: a character moving through pushes the gas")
	s.pushed_by_character = false
	var off := SFExplosionSim.new(s)
	off.set_body([[Vector2(-0.4, 0.2), Vector2(-0.4, 1.6), 0.3, Vector2(8.0, 0.0)]])
	off.run_to(40)
	expect(off.render(size, pixel, origin).get_data() == still.render(size, pixel, origin).get_data(), "explosion: no push when switched off")
	for x in [still, pushed, off]:
		(x as SFExplosionSim).free_gpu()


## Sparks (#180): seeded, fly and fall, bounce on the ground, cool through flat colours, flash,
## end; colour presets. CPU only.
func _check_sparks() -> void:
	var s := SFSparkSettings.new()
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFSparkSim.get_bounds(s, pixel)
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin := -bounds.position
	var a := SFSparkSim.new(s, 1.0)
	var b := SFSparkSim.new(s, 1.0)
	a.run_to(8)
	b.run_to(8)
	var a8: PackedByteArray = a.render(size, pixel, origin).get_data()
	expect(a8 == b.render(size, pixel, origin).get_data(), "sparks: same seed, same pixels")
	var other := s.duplicate() as SFSparkSettings
	other.rng_seed += 1
	var c := SFSparkSim.new(other, 1.0)
	c.run_to(8)
	expect(c.render(size, pixel, origin).get_data() != a8, "sparks: another seed, other sparks")
	var sim := SFSparkSim.new(s, 1.0)
	sim.run_to(0)
	var first: Image = sim.render(size, pixel, origin)
	var hot: Color = s.get_colours()[0]
	expect(first.get_pixelv(Vector2i(origin)).is_equal_approx(hot), "sparks: a white-hot flash at the point on the first tick")
	var allowed: Dictionary = {}
	for col in s.get_colours():
		allowed[col.to_html()] = true
	var flat := true
	var cooled := false
	var bottom_early: int = 0
	var bottom_late: int = 0
	var ground_px: int = int(origin.y + 1.0 / pixel) + 1
	var below_ground := false
	for t in range(1, s.length_ticks):
		sim.run_to(t)
		var image: Image = sim.render(size, pixel, origin)
		var used: Rect2i = image.get_used_rect()
		if t == 4:
			bottom_early = used.end.y
		if t == 16:
			bottom_late = used.end.y
		below_ground = below_ground or used.end.y > ground_px + 1
		for y in range(used.position.y, used.end.y):
			for x in range(used.position.x, used.end.x):
				var px: Color = image.get_pixel(x, y)
				if px.a > 0.0:
					flat = flat and allowed.has(px.to_html())
					cooled = cooled or px.is_equal_approx(s.get_colours()[3])
	expect(flat, "sparks: only the flat spark colours")
	expect(cooled, "sparks: they cool to the last colour")
	expect(bottom_late > bottom_early, "sparks: gravity pulls them down (bottom %d -> %d px)" % [bottom_early, bottom_late])
	expect(not below_ground, "sparks: they bounce on the ground, never below it")
	sim.run_to(s.length_ticks)
	expect(not sim.is_alive() and sim.render(size, pixel, origin).get_used_rect().size == Vector2i.ZERO, "sparks: gone at the end of the effect")
	s.colour = SFSparkSettings.Colour.BLUE
	expect(s.get_colours() == SFSparkSettings.preset_colours(SFSparkSettings.Colour.BLUE) and s.colours == s.get_colours(), "sparks: a colour preset fills the colours")


## #200: sparks fly along the striking edge's motion (all on one side), a scrape bunches them,
## streaks start as a dot at the point, and the glow replaces the star.
func _check_spark_direction() -> void:
	var s := SFSparkSettings.new()
	s.gravity = 0.0
	s.bounce = 0.0
	s.second_spray = 0.0
	var right := SFSparkSim.new(s, 100.0, Vector2(1.0, 0.0))
	right.run_to(s.burst_ticks + 4)
	var ahead := true
	for k in right._pos.size():
		if right.tick > right._born[k]:
			ahead = ahead and right._pos[k].x > 0.0
	expect(ahead, "sparks: an impact to the front throws every spark forward")
	var down := SFSparkSim.new(s, 100.0, Vector2(0.0, -1.0))
	down.run_to(s.burst_ticks + 4)
	var below := true
	for k in down._pos.size():
		if down.tick > down._born[k]:
			below = below and down._pos[k].y < 0.0
	expect(below, "sparks: they follow the aim, also downwards")
	var spread := func(sim: SFSparkSim) -> float:
		var sum: float = 0.0
		for v in sim._vel:
			sum += absf(Vector2(v.x, v.y).angle_to(Vector2(1.0, 0.0)))
		return sum / sim._vel.size()
	var scrape_s := s.duplicate() as SFSparkSettings
	scrape_s.mode = SFSparkSettings.Mode.SCRAPE
	var scrape := SFSparkSim.new(scrape_s, 100.0, Vector2(1.0, 0.0))
	expect(float(spread.call(scrape)) < float(spread.call(right)) * 0.7, "sparks: a scrape is a narrower spray than an impact")
	var off := s.duplicate() as SFSparkSettings
	off.follow_motion = false
	off.direction_degrees = -90.0
	var fixed := SFSparkSim.new(off, 100.0, Vector2(1.0, 0.0))
	expect(fixed._vel[0].x < 0.0 or absf(fixed._vel[0].x) < absf(fixed._vel[0].y), "sparks: follow_motion off uses the set angle")
	var two_s := s.duplicate() as SFSparkSettings
	two_s.second_spray = 0.4
	var two := SFSparkSim.new(two_s, 100.0, Vector2(1.0, 0.0))
	var back: int = 0
	for v in two._vel:
		back += 1 if v.x < 0.0 else 0
	var share: float = float(back) / two._vel.size()
	expect(share > 0.25 and share < 0.55, "sparks: a clash throws a second spray the other way (%.2f of them)" % share)
	var wall_s := s.duplicate() as SFSparkSettings
	wall_s.reflect = true
	wall_s.surface_degrees = -90.0  # a wall in front, facing back
	var wall := SFSparkSim.new(wall_s, 100.0, Vector2(1.0, -0.3))
	var bounced := true
	for v in wall._vel:
		bounced = bounced and v.x <= 0.0001
	expect(bounced, "sparks: hitting a wall bounces every spark back off it")
	var cool_s := s.duplicate() as SFSparkSettings
	cool_s.cool_distance = 0.3
	cool_s.life = 200
	cool_s.drag = 0.0
	var cool := SFSparkSim.new(cool_s, 100.0, Vector2(1.0, 0.0))
	cool.run_to(20)
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFSparkSim.get_bounds(s, pixel)
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin := -bounds.position
	var far_img: Image = cool.render(size, pixel, origin)
	var hot_left := false
	for y in far_img.get_height():
		for x in far_img.get_width():
			hot_left = hot_left or far_img.get_pixel(x, y).is_equal_approx(cool_s.get_colours()[0])
	expect(not hot_left, "sparks: far from the point they have cooled, though young")
	var grow_s := s.duplicate() as SFSparkSettings
	grow_s.flash_radius = 0.0
	grow_s.burst_ticks = 1
	var grow := SFSparkSim.new(grow_s, 100.0, Vector2(1.0, 0.0))
	grow.run_to(1)
	var first: Rect2i = grow.render(size, pixel, origin).get_used_rect()
	expect(first.position.x >= int(origin.x) - 1, "sparks: streaks never reach back past the point (start %d, point %d)" % [first.position.x, int(origin.x)])
	var star_s := s.duplicate() as SFSparkSettings
	star_s.flash_radius = 0.12
	var glow := SFSparkSim.new(star_s, 100.0, Vector2(1.0, 0.0))
	glow.run_to(0)
	var glow_rect: Rect2i = glow.render(size, pixel, origin).get_used_rect()
	star_s.flash_star = true
	var star := SFSparkSim.new(star_s, 100.0, Vector2(1.0, 0.0))
	star.run_to(0)
	var star_rect: Rect2i = star.render(size, pixel, origin).get_used_rect()
	expect(glow_rect.size.x < star_rect.size.x, "sparks: the glow is smaller than the old star (%d < %d px)" % [glow_rect.size.x, star_rect.size.x])


## Ice (#208): faceted crystal blades that grow, crack from the bottom, break into real pieces and
## fall, with mist, frost and powder, shaded in flat bands; seven attacks.
func _check_ice() -> void:
	var s := SFIceSettings.new()
	s.steps = 3
	s.density = 0.5
	s.hold_ticks = 20
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFIceSim.get_bounds(s, pixel)
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin := -bounds.position
	var p: Dictionary = SFIceSim.plan(s)
	expect(s.length_ticks == int(p[&"total"]) and s.length_ticks > int(p[&"hold_end"]), "ice: the length comes from the plan (%d ticks)" % s.length_ticks)
	var a := SFIceSim.new(s)
	var b := SFIceSim.new(s)
	a.run_to(16)
	b.run_to(16)
	var a16: PackedByteArray = a.render(size, pixel, origin).get_data()
	expect(a16 == b.render(size, pixel, origin).get_data(), "ice: same seed, same pixels")
	var other := s.duplicate() as SFIceSettings
	other.rng_seed += 1
	var c := SFIceSim.new(other)
	c.run_to(16)
	expect(c.render(size, pixel, origin).get_data() != a16, "ice: another seed, other crystals")
	var clear := s.duplicate() as SFIceSettings
	clear.mist = 0.0
	var flat_sim := SFIceSim.new(clear)
	var sim := SFIceSim.new(s)
	sim.run_to(2)
	var early: Rect2i = _opaque_rect(sim.render(size, pixel, origin))
	var grown: int = int(p[&"last"]) + s.grow_ticks
	sim.run_to(grown)
	var full_image: Image = sim.render(size, pixel, origin)
	var full: Rect2i = _opaque_rect(full_image)
	expect(full.size.x > early.size.x and full.size.y > early.size.y, "ice: the wave grows (%s -> %s)" % [early.size, full.size])
	expect(full.end.x > int(origin.x + 6.0 * s.world_scale / pixel), "ice: the wave reaches far forward (%d px)" % (full.end.x - int(origin.x)))
	expect(full.size.y > int(2.0 * 1.7 / pixel), "ice: the biggest crystals are about twice the stickman (%d px)" % full.size.y)
	flat_sim.run_to(grown)
	var flat_image: Image = flat_sim.render(size, pixel, origin)
	var allowed: Dictionary = {}
	for col in s.get_colours():
		allowed[col.to_html()] = true
	var flat := true
	var shades: Dictionary = {}
	for y in range(full.position.y, full.end.y):
		for x in range(full.position.x, full.end.x):
			var px: Color = flat_image.get_pixel(x, y)
			if px.a > 0.0:
				flat = flat and allowed.has(px.to_html())
				shades[px.to_html()] = true
	expect(flat and shades.size() >= 5, "ice: without mist only the seven ice colours, in several bands (%d)" % shades.size())
	expect(s.get_colours().size() == 7, "ice: seven colours, the last the glint")
	# Cracking: the crystals split into real pieces with white fracture faces.
	var first_break: int = 1 << 30
	for d: Dictionary in p[&"clusters"]:
		first_break = mini(first_break, int(d[&"brk"]))
	sim.run_to(first_break - 1)  # the crack runs before the break
	expect(not sim._pieces.is_empty(), "ice: cracking splits the crystals into pieces (%d)" % sim._pieces.size())
	var cracked: Image = sim.render(size, pixel, origin)
	expect(_count_colour(cracked, s.get_colours()[5]) > 0, "ice: the cracks show white fracture faces")
	var top_before: int = _opaque_rect(cracked).position.y
	sim.run_to(first_break + 50)
	var falling: Rect2i = _opaque_rect(sim.render(size, pixel, origin))
	expect(falling.size == Vector2i.ZERO or falling.position.y > top_before, "ice: the pieces come down (top %d -> %d)" % [top_before, falling.position.y])
	sim.run_to(s.length_ticks)
	expect(sim.render(size, pixel, origin).get_used_rect().size == Vector2i.ZERO and not sim.is_alive(), "ice: gone at the end of the effect")
	# Melting sinks the ice instead of breaking it.
	var m := clear.duplicate() as SFIceSettings
	m.ending = SFIceSettings.Ending.MELT
	var melt := SFIceSim.new(m)
	var last_break: int = 0
	for d: Dictionary in p[&"clusters"]:
		last_break = maxi(last_break, int(d[&"brk"]))
	melt.run_to(last_break + 30)
	expect(melt._pieces.is_empty(), "ice: melting ice does not break")
	var solid_full: int = _count_opaque(flat_image)
	var solid_melt: int = _count_opaque(melt.render(size, pixel, origin))
	expect(solid_melt < solid_full / 3, "ice: melting sinks it (%d < %d px)" % [solid_melt, solid_full])
	# The side push shoves the pieces forward.
	var side := s.duplicate() as SFIceSettings
	side.push = SFIceSettings.Push.SIDE
	var pushed := SFIceSim.new(side)
	var plan_side: Dictionary = SFIceSim.plan(side)
	var side_break: int = 0
	for d: Dictionary in plan_side[&"clusters"]:
		side_break = maxi(side_break, int(d[&"brk"]))
	pushed.run_to(side_break + 3)
	var vx: float = 0.0
	var moving: int = 0
	for piece: Dictionary in pushed._pieces:
		if int(piece[&"state"]) == 1:
			vx += (piece[&"vel"] as Vector3).x
			moving += 1
	expect(moving > 0 and vx / moving > 0.5, "ice: the side push throws the pieces forward (%.2f m/s)" % (vx / maxf(moving, 1)))
	# Every attack draws something and is deterministic.
	for attack in SFIceSettings.Attack.values():
		var t := SFIceSettings.new()
		t.attack = attack
		t.density = 0.4
		t.charge_ticks = 40
		var tp: Dictionary = SFIceSim.plan(t)
		var at: int = int(tp[&"last"])
		var tb: Rect2 = SFIceSim.get_bounds(t, pixel)
		var ts := Vector2i(ceili(tb.size.x), ceili(tb.size.y))
		var one := SFIceSim.new(t)
		one.run_to(at)
		var img: Image = one.render(ts, pixel, -tb.position)
		var two := SFIceSim.new(t)
		two.run_to(at)
		var name: String = SFIceSettings.Attack.keys()[attack]
		expect(img.get_used_rect().size != Vector2i.ZERO, "ice: %s draws ice" % name)
		expect(img.get_data() == two.render(ts, pixel, -tb.position).get_data(), "ice: %s is deterministic" % name)
	# The lance charges high above the head, then flies far and shatters on impact.
	var lance := SFIceSettings.new()
	lance.attack = SFIceSettings.Attack.LANCE
	lance.charge_ticks = 60
	var lb: Rect2 = SFIceSim.get_bounds(lance, pixel)
	var ls := Vector2i(ceili(lb.size.x), ceili(lb.size.y))
	var lsim := SFIceSim.new(lance)
	lsim.run_to(50)
	var lance_at: Vector3 = (lsim._clusters[0][&"charge_xf"] as Transform3D).origin
	expect(lance_at.y > 4.0 and lsim.render(ls, pixel, -lb.position).get_used_rect().size != Vector2i.ZERO, "ice: the lance charges high above the head (%.1f m)" % lance_at.y)
	lsim.run_to(lance.charge_ticks + 5 + 6)
	var after: Rect2i = lsim.render(ls, pixel, -lb.position).get_used_rect()
	expect(after.end.x > int(-lb.position.x + (lance.lance_distance - 1.5) * lance.world_scale / pixel), "ice: the lance hits far away")
	expect(not lsim._pieces.is_empty(), "ice: the lance shatters on impact")
	# A hanging crystal is as deep as it is wide, bursts every way, and can be gone in the air.
	var ball := SFIceSettings.new()
	ball.attack = SFIceSettings.Attack.CLUSTER
	ball.air_height = 9.0
	ball.hold_ticks = 10
	ball.air_fade_ticks = 20
	var bsim := SFIceSim.new(ball)
	var breaks: int = int(bsim._clusters[0][&"brk"])
	bsim.run_to(breaks + 6)
	var box := AABB(bsim._pieces[0][&"pos"], Vector3.ZERO)
	var rising: int = 0
	for piece: Dictionary in bsim._pieces:
		box = box.expand(piece[&"pos"])
		rising += 1 if (piece[&"vel"] as Vector3).y > 0.0 else 0
	expect(box.position.y > 4.0, "ice: the crystal hangs in the air (lowest piece %.1f m)" % box.position.y)
	expect(box.size.z > box.size.x * 0.7 and box.size.y > box.size.x * 0.7, "ice: the crystal isn't flat (%s)" % box.size)
	expect(rising > 0, "ice: the crystal bursts upwards too")
	bsim.run_to(breaks + 40)
	expect(bsim._pieces.all(func(piece: Dictionary) -> bool: return int(piece[&"state"]) == 2), "ice: its pieces are gone after air_fade_ticks")
	var long_ticks: int = ball.length_ticks
	ball.tail_ticks = 30
	expect(ball.length_ticks < long_ticks, "ice: tail_ticks makes quick ice end sooner")
	ball.push = SFIceSettings.Push.SIDE
	var swept := SFIceSim.new(ball)
	expect(swept._parts.all(func(part: Dictionary) -> bool: return (part[&"p"] as Vector3).y > 0.1), "ice: hanging ice raises no sweep along the ground")
	# Colours and the old format.
	s.palette = SFIceSettings.Palette.CURSED
	expect(s.get_colours() == SFIceSettings.preset_colours(SFIceSettings.Palette.CURSED) and s.colours == s.get_colours(), "ice: a palette preset fills the colours")
	expect(SFIceSettings.new().get_colours() == SFIceSettings.preset_colours(SFIceSettings.Palette.CYAN), "ice: cyan by default")
	var old := SFIceSettings.new()
	old.format_version = 1
	old.set(&"layout", 2)
	old.set(&"count", 12)
	old.set(&"end_ticks", 30)
	old.reach = 3.0
	expect(old.upgrade() == OK and old.attack == SFIceSettings.Attack.CROWN and old.reach == 1.0 and old.legacy_properties.is_empty(), "ice: a v1 ring becomes the crown, old controls dropped")


static func _opaque_rect(img: Image) -> Rect2i:
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := Vector2i(-1, -1)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a >= 1.0:
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x, y))
	return Rect2i() if hi.x < 0 else Rect2i(lo, hi - lo + Vector2i.ONE)


static func _count_opaque(img: Image) -> int:
	var n: int = 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a >= 1.0:
				n += 1
	return n


static func _count_colour(img: Image, col: Color) -> int:
	var n: int = 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).is_equal_approx(col):
				n += 1
	return n


## Water (#184): seeded drops joined into one smooth body in flat colours, splashing on the ground.
func _check_water() -> void:
	var s := SFWaterSettings.new()
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFWaterSim.get_bounds(s, pixel)
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin := -bounds.position
	var a := SFWaterSim.new(s, 1.2)
	var b := SFWaterSim.new(s, 1.2)
	a.run_to(16)
	b.run_to(16)
	var a16: PackedByteArray = a.render(size, pixel, origin).get_data()
	expect(a16 == b.render(size, pixel, origin).get_data(), "water: same seed, same pixels")
	var other := s.duplicate() as SFWaterSettings
	other.rng_seed += 1
	var c := SFWaterSim.new(other, 1.2)
	c.run_to(16)
	expect(c.render(size, pixel, origin).get_data() != a16, "water: another seed, other drops")
	var sim := SFWaterSim.new(s, 1.2)
	sim.run_to(3)
	var early: Rect2i = sim.render(size, pixel, origin).get_used_rect()
	sim.run_to(16)
	var image: Image = sim.render(size, pixel, origin)
	var used: Rect2i = image.get_used_rect()
	expect(used.size.x > early.size.x, "water: the stream reaches further (%s -> %s)" % [early.size, used.size])
	expect(used.get_center().x > origin.x, "water: the stream goes forward")
	var allowed: Dictionary = {}
	for col in s.get_colours():
		allowed[col.to_html()] = true
	var flat := true
	var shades: Dictionary = {}
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var px: Color = image.get_pixel(x, y)
			if px.a > 0.0:
				flat = flat and allowed.has(px.to_html())
				shades[px.to_html()] = true
	expect(flat and shades.size() >= 3, "water: only the flat water colours, in several shades (%d)" % shades.size())
	var below := false
	var g := SFWaterSettings.new()
	g.shape = SFWaterSettings.Shape.GEYSER
	g.direction_degrees = 0.0
	var gb: Rect2 = SFWaterSim.get_bounds(g, pixel)
	var gsize := Vector2i(ceili(gb.size.x), ceili(gb.size.y))
	var geyser := SFWaterSim.new(g, 0.0)
	for t in g.length_ticks:
		geyser.run_to(t)
		for k in geyser._pos.size():
			below = below or geyser._pos[k].y < geyser.ground - 0.0001
	expect(not below, "water: drops splash on the ground, never below it")
	geyser.run_to(20)
	var up: Rect2i = geyser.render(gsize, pixel, -gb.position).get_used_rect()
	expect(up.size.y > up.size.x, "water: the geyser is a column (%s)" % up.size)
	sim.run_to(s.length_ticks)
	expect(not sim.is_alive() and sim.render(size, pixel, origin).get_used_rect().size == Vector2i.ZERO, "water: gone at the end of the effect")
	var o := SFWaterSettings.new()
	o.shape = SFWaterSettings.Shape.ORB
	var ob: Rect2 = SFWaterSim.get_bounds(o, pixel)
	var osize := Vector2i(ceili(ob.size.x), ceili(ob.size.y))
	var orb := SFWaterSim.new(o, 1.2)
	orb.run_to(o.emit_ticks + o.orb_hold_ticks)
	var held: Rect2i = orb.render(osize, pixel, -ob.position).get_used_rect()
	orb.run_to(o.emit_ticks + o.orb_hold_ticks + 12)
	var burst: Rect2i = orb.render(osize, pixel, -ob.position).get_used_rect()
	expect(held.size.x <= ceili(o.orb_radius * 2.0 / pixel) + 12 and burst.size.x > held.size.x, "water: the orb holds its size, then bursts (%s -> %s)" % [held.size, burst.size])
	s.colour = SFWaterSettings.Colour.POISON
	expect(s.get_colours() == SFWaterSettings.preset_colours(SFWaterSettings.Colour.POISON) and s.colours == s.get_colours(), "water: a colour preset fills the colours")


## Wind (#186): seeded streaks as a gust, a tornado or a ring, with dust from the ground.
func _check_wind() -> void:
	var s := SFWindSettings.new()
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFWindSim.get_bounds(s, pixel)
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin := -bounds.position
	var a := SFWindSim.new(s, 1.2)
	var b := SFWindSim.new(s, 1.2)
	a.run_to(12)
	b.run_to(12)
	var a12: PackedByteArray = a.render(size, pixel, origin).get_data()
	expect(a12 == b.render(size, pixel, origin).get_data(), "wind: same seed, same pixels")
	var other := s.duplicate() as SFWindSettings
	other.rng_seed += 1
	var c := SFWindSim.new(other, 1.2)
	c.run_to(12)
	expect(c.render(size, pixel, origin).get_data() != a12, "wind: another seed, other streaks")
	var sim := SFWindSim.new(s, 1.2)
	sim.run_to(4)
	var early: Rect2i = sim.render(size, pixel, origin).get_used_rect()
	sim.run_to(20)
	var late: Rect2i = sim.render(size, pixel, origin).get_used_rect()
	expect(early.size != Vector2i.ZERO and late.get_center().x > early.get_center().x, "wind: the gust flies forward (%s -> %s)" % [early, late])
	var image: Image = sim.render(size, pixel, origin)
	var allowed: Dictionary = {}
	for col in s.get_colours():
		allowed[col.to_html()] = true
	var flat := true
	for y in range(late.position.y, late.end.y):
		for x in range(late.position.x, late.end.x):
			var px: Color = image.get_pixel(x, y)
			if px.a > 0.0:
				flat = flat and allowed.has(px.to_html())
	expect(flat, "wind: only the flat wind colours")
	sim.run_to(s.length_ticks)
	expect(not sim.is_alive() and sim.render(size, pixel, origin).get_used_rect().size == Vector2i.ZERO, "wind: gone at the end of the effect")
	var t := SFWindSettings.new()
	t.shape = SFWindSettings.Shape.TORNADO
	t.count = 120
	var tb: Rect2 = SFWindSim.get_bounds(t, pixel)
	var tsize := Vector2i(ceili(tb.size.x), ceili(tb.size.y))
	var tornado := SFWindSim.new(t, 0.0)
	tornado.run_to(30)
	var timg: Image = tornado.render(tsize, pixel, -tb.position)
	var funnel: Rect2i = timg.get_used_rect()
	expect(funnel.size.y > funnel.size.x and funnel.end.y >= int(-tb.position.y) - 2, "wind: the tornado is a tall funnel on the ground (%s)" % funnel)
	var top_w: int = _row_width(timg, funnel.position.y + 4)
	var low_w: int = _row_width(timg, funnel.end.y - 8)
	expect(top_w > low_w, "wind: the funnel is wider at the top (%d > %d)" % [top_w, low_w])
	var near: int = 0
	var far: int = 0
	var cols: PackedColorArray = t.get_colours()
	for y in timg.get_height():
		for x in timg.get_width():
			var px: Color = timg.get_pixel(x, y)
			near += 1 if px.is_equal_approx(cols[0]) else 0
			far += 1 if px.is_equal_approx(cols[2]) else 0
	expect(near > 0 and far > 0, "wind: near and far sides of the funnel in different colours")
	var dusty := false
	for k in tornado._dust_born.size():
		dusty = dusty or tornado._dust_from[k].y == tornado.ground
	expect(dusty, "wind: dust starts on the ground")
	t.colour = SFWindSettings.Colour.DARK
	expect(t.get_colours() == SFWindSettings.preset_colours(SFWindSettings.Colour.DARK) and t.colours == t.get_colours(), "wind: a colour preset fills the colours")


func _row_width(image: Image, y: int) -> int:
	var lo: int = -1
	var hi: int = -1
	for x in image.get_width():
		if image.get_pixel(x, y).a > 0.0:
			lo = x if lo < 0 else lo
			hi = x
	return hi - lo if lo >= 0 else 0


## Lightning (#213, port of ChatGPT's Fulgur_Soft): phases, seeded channels, direction, colours,
## bounds and the flat-band pass. Rendering needs a renderer, so only the CPU parts run here.
func _check_lightning() -> void:
	var s := SFLightningSettings.new()
	expect(s.length_ticks == s.leader_ticks + s.strike_ticks + s.fade_ticks, "lightning length is leader + strike + fade")
	var sim := SFLightningSim.new(s)
	expect(sim.phase(0) == 0 and sim.phase(s.leader_ticks) == 1 and sim.phase(s.leader_ticks + s.strike_ticks) == 2 and sim.phase(s.length_ticks) == 3, "lightning phases follow the timing")
	var leader: Array = sim.channels(4)
	var strike: Array = sim.channels(s.leader_ticks + 8)
	expect(leader.size() >= 1 and strike.size() > s.fan_bolts * (1 + s.branches), "the strike has a core, the fan and its branches")
	expect(sim.channels(s.length_ticks).is_empty(), "nothing is left after the fade")
	var again: Array = SFLightningSim.new(s).channels(s.leader_ticks + 8)
	expect((again[0][0] as PackedVector3Array) == (strike[0][0] as PackedVector3Array), "same settings and seed give the same channels")
	var same_flip: Array = sim.channels(s.leader_ticks + 9)
	expect((same_flip[0][0] as PackedVector3Array) == (strike[0][0] as PackedVector3Array), "the core keeps its shape within a flip")
	var next_flip: Array = sim.channels(s.leader_ticks + 8 + s.flip_ticks)
	expect((next_flip[0][0] as PackedVector3Array) != (strike[0][0] as PackedVector3Array), "the core re-strikes with a new shape every flip")
	var core: PackedVector3Array = strike[0][0]
	expect(core[-1].length() < 0.1 and absf(core[0].y - s.height) < 0.5, "the core runs from the cloud to the impact")
	var leaning := SFLightningSettings.new()
	leaning.direction_degrees = 40.0
	var lean_core: PackedVector3Array = SFLightningSim.new(leaning).channels(leaning.leader_ticks + 8)[0][0]
	expect(lean_core[0].x < -leaning.height * 0.5, "a positive direction brings the strike from behind")
	var red := SFLightningSettings.new()
	red.colour = SFLightningSettings.Colour.RED
	expect((red.layer_colours()[&"glow"] as Color).r > (s.layer_colours()[&"glow"] as Color).r, "a colour preset recolours the layers")
	var pixel: float = 1.0 / 39.1
	var bounds: Rect2 = SFLightningSim.get_bounds(s, pixel)
	expect(bounds.position.y < -s.height / pixel * 0.9 and bounds.end.y > 0.0 and bounds.position.x < 0.0, "bounds hold the whole channel above the impact")
	var ramp: PackedColorArray = sim.band_colours()
	expect(ramp.size() == s.bands and ramp[-1] == Color.WHITE, "bands run up to a white-hot core")
	var shot := Image.create_empty(4, 1, false, Image.FORMAT_RGBA8)
	shot.set_pixel(0, 0, Color(0.05, 0.05, 0.05))
	shot.set_pixel(1, 0, Color(0.5, 0.4, 1.0))
	shot.set_pixel(2, 0, Color(1, 1, 1))
	var flat: Image = sim.quantise(shot)
	expect(flat.get_pixel(0, 0).a == 0.0 and flat.get_pixel(1, 0).a == 1.0, "faint glow is cut, bright glow becomes an opaque band")
	expect(flat.get_pixel(2, 0).is_equal_approx(Color.WHITE), "the brightest pixels take the white-hot band")
	expect(ramp.has(flat.get_pixel(1, 0)), "every opaque pixel is one of the flat bands")
	var rocks: Array = sim.debris(s.leader_ticks + 30)
	expect(rocks.size() > 0 and SFLightningSim.new(s).debris(s.leader_ticks + 30).size() == rocks.size(), "debris is thrown at the strike, deterministically")
	var plain := SFLightningSettings.new()
	plain.debris = false
	plain.ground_arcs = false
	plain.ions = false
	expect(SFLightningSim.new(plain).debris(plain.leader_ticks + 30).is_empty() and SFLightningSim.new(plain).channels(plain.leader_ticks + 8).size() < strike.size(), "extras can be turned off")
