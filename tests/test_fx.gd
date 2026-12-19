extends "res://tests/sf_test_suite.gd"
## Motion smears (#32): motion history and weapon trail ribbons. Headless, no rendering.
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
	_check_blade_copies()
	_check_styles()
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
	s.trail_life = 30
	h.record_transforms(0, _bones(0), _sword(0))
	h.record_transforms(2, _bones(0), _sword(90))
	var mesh: ArrayMesh = SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02)
	expect(mesh != null, "two drawings make a ribbon")
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var round_arc := true
	for i in verts.size():
		var r: float = verts[i].length()
		var want: float = EDGE_B.length() if uvs[i].y > 0.5 else EDGE_A.length()
		if absf(r - want) > 0.02:
			round_arc = false
	expect(round_arc, "a swing about the hand leaves a round arc, not a straight chord")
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
		var cols: PackedColorArray = SFWeaponTrail.build(h, &"RightHand", EDGE_A, EDGE_B, s, 0.02).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		strengths.append(cols[cols.size() - 1].r)
	expect(strengths[0] == 0.0 and strengths[1] > 0.9, "slow edges leave no strength, fast ones full strength")


func _check_blade_copies() -> void:
	var h := SFMotionHistory.new()
	var s := SFSmearSettings.new()
	s.trail_life = 30
	s.trail_threshold = 0.0
	# One triangle covering the blade from its base to its tip.
	var shape := PackedVector3Array([EDGE_A, EDGE_B, EDGE_A + Vector3(0, 0.05, 0)])
	h.record_transforms(0, _bones(0), _sword(0))
	h.record_transforms(2, _bones(0), _sword(90))
	var mesh: ArrayMesh = SFWeaponTrail.build_copies(h, &"RightHand", shape, EDGE_A, EDGE_B, s, 0.02)
	expect(mesh != null, "a swing makes blade copies")
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	expect(verts.size() % 3 == 0 and verts.size() >= 3 * s.trail_substeps, "one copy of the blade per in-between")
	var whole := true
	for i in verts.size():
		var r: float = verts[i].length()
		if i % 3 == 1 and absf(r - EDGE_B.length()) > 0.02:
			whole = false
		if i % 3 == 0 and absf(r - EDGE_A.length()) > 0.02:
			whole = false
	expect(whole, "each copy is the whole blade, base to tip, turned about the hand")
	expect(is_equal_approx(uvs[1].y, 1.0) and is_equal_approx(uvs[0].y, 0.0), "UV.y runs along the blade")
	expect(SFWeaponTrail.build_copies(h, &"RightHand", PackedVector3Array(), EDGE_A, EDGE_B, s, 0.02) == null, "no shape, no copies")


func _check_styles() -> void:
	for style: SFTrailStyle in [SFTrailStyle.make_wind(), SFTrailStyle.make_fire()]:
		var m: ShaderMaterial = style.make_material()
		expect(m.shader == style.shader and int(m.get_shader_parameter(&"colour_count")) == style.colours.size(), "%s style makes its material" % style.id)
