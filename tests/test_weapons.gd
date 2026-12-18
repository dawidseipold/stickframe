extends "res://tests/sf_test_suite.gd"
## Weapon creator core (#10): mesh, mass properties, balance, mounting in the hands.


func _initialize() -> void:
	_test_box_mass()
	_test_overlap_and_density()
	_test_balance()
	_test_sweet_spot()
	_test_mesh()
	_test_mount()
	_test_dual_and_two_handed()
	_test_save_load()
	_test_round_and_paint()
	_test_swing()
	_test_grip_rules_and_hand_over()
	finish()


static func box(x0: float, x1: float, y0: float, y1: float, thickness: float, density_scale: float = 1.0) -> SFWeaponPart:
	var p := SFWeaponPart.new()
	p.outline = PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
	p.thickness = thickness
	p.density_scale = density_scale
	return p


func _test_box_mass() -> void:
	var w := SFWeapon.new()
	w.density = 1000.0
	w.parts = [box(0.0, 1.0, -0.05, 0.05, 0.02)]
	var r: Dictionary = SFWeaponBuilder.compute_mass(w)
	expect(is_equal_approx(r[&"mass"], 2.0), "box 1 x 0.1 x 0.02 m at 1000 kg/m3 weighs 2 kg (%.4f)" % r[&"mass"])
	expect((r[&"centre_of_mass"] as Vector3).is_equal_approx(Vector3(0.5, 0, 0)), "box centre of mass in its middle (%s)" % r[&"centre_of_mass"])
	var izz: float = (r[&"inertia"] as Basis).z.z
	var expected: float = 2.0 * (1.0 + 0.01) / 12.0
	expect(absf(izz - expected) < 1e-4, "box Izz = m(a²+b²)/12 (%.5f vs %.5f)" % [izz, expected])
	var ixx: float = (r[&"inertia"] as Basis).x.x
	expect(absf(ixx - 2.0 * (0.01 + 0.0004) / 12.0) < 1e-5, "box Ixx = m(b²+t²)/12 (%.6f)" % ixx)
	w.mass = 5.0
	r = SFWeaponBuilder.compute_mass(w)
	expect(is_equal_approx(r[&"mass"], 5.0), "a set total weight wins over density")
	# A triangle: centroid at a third.
	var t := SFWeaponPart.new()
	t.outline = PackedVector2Array([Vector2(0, 0), Vector2(0.9, 0), Vector2(0, 0.3)])
	t.thickness = 0.01
	w.parts = [t]
	r = SFWeaponBuilder.compute_mass(w)
	expect((r[&"centre_of_mass"] as Vector3).distance_to(Vector3(0.3, 0.1, 0)) < 1e-3, "triangle centroid at a third (%s)" % r[&"centre_of_mass"])


func _test_overlap_and_density() -> void:
	var w := SFWeapon.new()
	w.density = 1000.0
	# A thick guard over a thin blade: the overlap counts once, at the guard's thickness.
	w.parts = [box(0.0, 1.0, -0.05, 0.05, 0.01), box(0.0, 0.1, -0.1, 0.1, 0.04)]
	var r: Dictionary = SFWeaponBuilder.compute_mass(w)
	var expected: float = 1000.0 * (0.9 * 0.1 * 0.01 + 0.1 * 0.2 * 0.04)
	expect(absf(r[&"mass"] - expected) < 1e-3, "overlapping parts: the thickest counts (%.4f vs %.4f)" % [r[&"mass"], expected])
	# A light handle moves the centre of mass towards the heavy end.
	var even := SFWeapon.new()
	even.parts = [box(0.0, 0.5, -0.02, 0.02, 0.02), box(0.5, 1.0, -0.02, 0.02, 0.02)]
	var light := SFWeapon.new()
	light.parts = [box(0.0, 0.5, -0.02, 0.02, 0.02, 0.2), box(0.5, 1.0, -0.02, 0.02, 0.02)]
	var ce: float = (SFWeaponBuilder.compute_mass(even)[&"centre_of_mass"] as Vector3).x
	var cl: float = (SFWeaponBuilder.compute_mass(light)[&"centre_of_mass"] as Vector3).x
	expect(is_equal_approx(ce, 0.5) and cl > 0.6, "a lighter part shifts the balance away from it (%.3f -> %.3f)" % [ce, cl])


func _test_balance() -> void:
	var w := SFWeapon.new()
	w.mass = 3.0
	w.parts = [box(0.0, 1.0, -0.02, 0.02, 0.02)]
	w.balance_enabled = true
	w.balance_point = 0.65
	var r: Dictionary = SFWeaponBuilder.compute_mass(w)
	expect(absf((r[&"centre_of_mass"] as Vector3).x - 0.65) < 1e-3, "balance point moves the centre of mass (%.4f)" % (r[&"centre_of_mass"] as Vector3).x)
	expect(is_equal_approx(r[&"mass"], 3.0), "balance shift keeps the total weight")
	w.balance_point = 2.0
	r = SFWeaponBuilder.compute_mass(w)
	var x: float = (r[&"centre_of_mass"] as Vector3).x
	expect(x > 0.6 and x < 1.0, "an impossible balance point stops inside the weapon (%.3f)" % x)


func _test_sweet_spot() -> void:
	# Thin uniform rod held at one end: centre of percussion at 2/3 of its length.
	var w := SFWeapon.new()
	w.mass = 1.0
	w.parts = [box(0.0, 1.2, -0.005, 0.005, 0.01)]
	SFWeaponBuilder.bake(w)
	expect(absf(w.sweet_spot.x - 0.8) < 2e-3, "rod held at its end: sweet spot at 2/3 (%.4f)" % w.sweet_spot.x)
	expect(absf(SFWeaponBuilder.swing_inertia(w, Vector3.ZERO) - 1.0 * 1.44 / 3.0) < 2e-3, "rod swing inertia about the end = mL²/3")


func _test_mesh() -> void:
	var w := SFWeapon.new()
	var l := SFWeaponPart.new()
	# Concave L outline.
	l.outline = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.1), Vector2(0.1, 0.1), Vector2(0.1, 0.5), Vector2(0, 0.5)])
	l.thickness = 0.04
	w.parts = [l]
	var mesh: ArrayMesh = SFWeaponBuilder.build_mesh(w)
	expect(mesh.get_surface_count() == 1, "mesh has one surface")
	var aabb: AABB = mesh.get_aabb()
	expect(aabb.size.is_equal_approx(Vector3(1, 0.5, 0.04)), "mesh spans the outline and thickness (%s)" % aabb.size)
	# Closed and outward: the signed volume equals area × thickness.
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var vol: float = 0.0
	for i in range(0, v.size(), 3):
		vol += v[i].dot(v[i + 2].cross(v[i + 1])) / 6.0  # clockwise front faces
	expect(absf(vol - 0.14 * 0.04) < 1e-6, "mesh is closed with faces outwards (volume %.6f)" % vol)
	var bad := SFWeaponPart.new()
	bad.outline = PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1)])
	expect(not bad.is_valid(), "a crossing outline is reported invalid")
	w.parts = [bad]
	expect(SFWeaponBuilder.build_mesh(w).get_surface_count() == 0, "invalid parts are skipped")


func _sword() -> SFWeapon:
	var w := SFWeapon.new()
	w.id = &"test_sword"
	w.mass = 5.0
	w.parts = [box(-0.12, 0.15, -0.0225, 0.0225, 0.045), box(0.15, 1.0, -0.11, 0.11, 0.05)]
	w.grip_zone = Vector2(-0.08, 0.11)
	w.grip_b = Vector3(0.1, 0, 0)
	w.tip_points = PackedVector3Array([Vector3(1.0, 0, 0)])
	SFWeaponBuilder.bake(w)
	return w


func _test_mount() -> void:
	var red: SFCharacter = SFData.load_resource("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	var model: Node3D = red.model.instantiate()
	var sword: SFWeapon = _sword()
	var node: MeshInstance3D = SFWeaponMount.attach(model, &"RightHand", sword)
	expect(node != null, "weapon node created")
	expect(model.get_node_or_null(^"Skeleton/RightHand/Grip/Weapon") == node, "weapon sits at Skeleton/RightHand/Grip/Weapon (one only)")
	var grips: Dictionary = model.get_meta(&"grips")
	var axis: Vector3 = grips[&"RightHand"][&"axis"]
	var tip_local: Vector3 = SFWeaponMount.get_weapon_to_grip(model, &"RightHand", sword) * Vector3(1.0, 0, 0)
	expect(tip_local.normalized().is_equal_approx(axis), "the weapon's tip lies along the hand's handle axis")
	expect((grips[&"RightHand"][&"zone"] as Vector2).is_equal_approx(Vector2(-0.08, 0.11)), "grip zone relative to grip A")
	expect(is_equal_approx(model.get_meta(&"weapon_mass")[&"RightHand"], 5.0), "weapon mass in the body metadata")
	var com: Vector3 = model.get_meta(&"weapon_com")[&"RightHand"]
	expect(com.is_equal_approx(SFWeaponMount.get_weapon_to_grip(model, &"RightHand", sword) * sword.centre_of_mass), "weapon centre of mass in the grip frame")
	# Thickness faces the side camera (Z), so the drawn outline is what the game sees.
	var basis: Basis = SFWeaponMount.get_weapon_to_grip(model, &"RightHand", sword).basis
	expect(absf(basis.z.dot(Vector3.BACK)) > 0.95, "the drawing plane is the side-view plane")
	# The pose rigs read it.
	var rig := SFPoseRig.for_model(model, red.body)
	var grip_rig := SFGripRig.new(rig, model)
	expect(grip_rig.has_grip(&"RightHand"), "grip rig sees the mounted weapon")
	var before: Vector3 = grip_rig.get_zone_point(&"RightHand", 0.0)
	grip_rig.set_slide(&"RightHand", 0.1)
	expect(grip_rig.get_slide(&"RightHand") == 0.1, "the hand slides along the new zone")
	expect(grip_rig.get_zone_point(&"RightHand", 0.0).distance_to(before) > 0.09, "sliding moves the weapon")
	SFWeaponMount.detach(model, &"RightHand")
	expect(model.get_node_or_null(^"Skeleton/RightHand/Grip") == null and not (model.get_meta(&"grips") as Dictionary).has(&"RightHand"), "detach removes the weapon and its metadata")
	model.free()


func _test_dual_and_two_handed() -> void:
	var green: SFCharacter = (SFData.load_resource("res://addons/stickframe/core/model/presets/green.tres") as SFCharacter).duplicate()
	var claw := SFWeapon.new()
	claw.handling = SFWeapon.Handling.FIST_MOUNTED
	claw.mass = 0.5
	claw.parts = [box(-0.3, 0.3, 0.0, 0.15, 0.02)]
	SFWeaponBuilder.bake(claw)
	green.right_hand = claw
	green.left_hand = claw
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = green
	stickman.rebuild_now()
	var model: Node3D = stickman.get_model()
	expect(model.get_node_or_null(^"Skeleton/RightHand/Grip/Weapon") != null and model.get_node_or_null(^"Skeleton/LeftHand/Grip/Weapon") != null, "dual wield: one weapon in each hand")
	expect((model.get_meta(&"grips") as Dictionary).is_empty(), "fist-mounted weapons have no grip zone")
	var right: Transform3D = SFWeaponMount.get_weapon_to_grip(model, &"RightHand", claw)
	var tip: Array = model.get_meta(&"pose_tips")[&"RightHandTip"]
	expect(right.basis.x.normalized().is_equal_approx((tip[1] as Vector3).normalized()), "fist-mounted weapon runs along the forearm to the stump")

	var purple: SFCharacter = (SFData.load_resource("res://addons/stickframe/core/model/presets/purple.tres") as SFCharacter).duplicate()
	var hammer: SFWeapon = _sword()
	hammer.handling = SFWeapon.Handling.TWO_HANDED
	purple.right_hand = hammer
	purple.left_hand = claw
	stickman.character = purple
	stickman.rebuild_now()
	model = stickman.get_model()
	expect(model.get_node_or_null(^"Skeleton/LeftHand/Grip") == null, "a two-handed weapon keeps the other hand free for its second grip")
	expect(is_equal_approx(model.get_meta(&"grips")[&"RightHand"][&"support"], 0.1), "second hand's place from grip B")
	stickman.free()


func _test_save_load() -> void:
	var w: SFWeapon = _sword()
	var path: String = "user://test_weapon.tres"
	expect(SFData.save_resource(w, path) == OK, "weapon saves")
	var back: SFWeapon = SFData.load_resource(path) as SFWeapon
	expect(back != null and back.parts.size() == 2 and back.grip_zone == w.grip_zone, "weapon loads with its parts and points")
	expect(back != null and is_equal_approx(back.computed_mass, 5.0) and back.mesh != null, "derived values are stored")
	# Version 1 files keep their hand-set mass.
	var old := SFWeapon.new()
	old.format_version = 1
	old.mass = 6.5
	expect(old.upgrade() == OK and old.computed_mass == 6.5 and old.format_version == 2, "version 1 weapon upgrades")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_round_and_paint() -> void:
	# A round part: a cylinder of diameter 0.05 and length 1, steel.
	var w := SFWeapon.new()
	var rod: SFWeaponPart = box(0.0, 1.0, -0.025, 0.025, 0.01)
	rod.round = true
	w.parts = [rod]
	var r: Dictionary = SFWeaponBuilder.compute_mass(w)
	var expected: float = 7850.0 * PI * 0.025 * 0.025
	expect(absf(r[&"mass"] - expected) / expected < 0.01, "round part weighs like a cylinder (%.3f vs %.3f)" % [r[&"mass"], expected])
	var mesh: ArrayMesh = SFWeaponBuilder.build_mesh(w)
	var aabb: AABB = mesh.get_aabb()
	expect(absf(aabb.size.z - 0.05) < 0.002 and absf(aabb.size.y - 0.05) < 0.002, "round part is as thick as it is wide (%s)" % aabb.size)
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var vol: float = 0.0
	for i in range(0, v.size(), 3):
		vol += v[i].dot(v[i + 2].cross(v[i + 1])) / 6.0
	expect(vol > 0.0 and absf(vol - PI * 0.025 * 0.025) / (PI * 0.025 * 0.025) < 0.06, "round mesh is closed with faces outwards (%.6f)" % vol)
	# Paint: a heavier dab at the far end pulls the centre of mass towards it, the set weight stays.
	var p := SFWeapon.new()
	p.mass = 2.0
	p.parts = [box(0.0, 1.0, -0.02, 0.02, 0.02)]
	p.density_paint = PackedVector4Array([Vector4(0.9, 0.0, 0.1, 3.0)])
	r = SFWeaponBuilder.compute_mass(p)
	expect((r[&"centre_of_mass"] as Vector3).x > 0.55 and is_equal_approx(r[&"mass"], 2.0), "density paint moves the centre of mass (%.3f)" % (r[&"centre_of_mass"] as Vector3).x)
	p.density_paint = PackedVector4Array([Vector4(0.5, 0.0, 2.0, -5.0)])
	expect(SFWeaponBuilder.paint_factor(p, 0.5, 0.0) == 0.0, "paint never makes density negative")


func _test_swing() -> void:
	var tuning := SFPhysicsTuning.new()
	var swing := SFWeaponSwing.new(tuning)
	var light: SFWeapon = _sword()
	var heavy: SFWeapon = _sword()
	heavy.mass = 20.0
	SFWeaponBuilder.bake(heavy)
	var a: Dictionary = swing.arm(light, PI)
	var b: Dictionary = swing.arm(heavy, PI)
	expect(a[&"time"] > 0.0 and b[&"time"] > a[&"time"], "a heavier weapon swings slower (%.2f s vs %.2f s)" % [a[&"time"], b[&"time"]])
	var w: Dictionary = swing.wrist(light, PI / 2.0)
	expect(is_equal_approx(w[&"time"], 2.0 * sqrt(PI / 2.0 * SFWeaponBuilder.swing_inertia(light, light.grip_a) / tuning.get_strength(&"wrist"))), "wrist swing time = 2 sqrt(θI/τ)")
	expect(is_equal_approx(SFWeaponSwing.angle_at(0.5, 1.0, 2.0), 1.0) and is_equal_approx(SFWeaponSwing.angle_at(1.0, 1.0, 2.0), 2.0), "swing profile: half the arc at half time, all at the end")


func _test_grip_rules_and_hand_over() -> void:
	var red: SFCharacter = (SFData.load_resource("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter).duplicate()
	var sword: SFWeapon = _sword()
	sword.grip_limited = true
	sword.grip_reverse = false
	red.right_hand = sword
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = red
	stickman.rebuild_now()
	var model: Node3D = stickman.get_model()
	var rig := SFPoseRig.for_model(model, red.body)
	var grips := SFGripRig.new(rig, model)
	var plane: Vector3 = model.get_meta(&"grips")[&"RightHand"][&"plane"]
	grips.set_rotation(&"RightHand", Quaternion(plane, deg_to_rad(80.0)))
	expect(absf(grips.get_rotation(&"RightHand").get_angle() - deg_to_rad(20.0)) < 1e-3, "the wrist stops at the thumb-side limit (%.1f°)" % rad_to_deg(grips.get_rotation(&"RightHand").get_angle()))
	grips.set_rotation(&"RightHand", Quaternion(plane, deg_to_rad(-60.0)))
	expect(absf(grips.get_rotation(&"RightHand").get_angle() - deg_to_rad(35.0)) < 1e-3, "and at the little-finger limit")
	var axis: Vector3 = grips.get_handle_axis(&"RightHand")
	grips.set_rotation(&"RightHand", Quaternion(axis, 1.2))
	expect(absf(grips.get_rotation(&"RightHand").get_angle() - 1.2) < 1e-3, "rolls about the handle stay free")
	grips.set_rotation(&"RightHand", Quaternion(plane, PI))
	expect(grips.get_rotation(&"RightHand").get_angle() < deg_to_rad(36.0), "no reverse grip when the weapon forbids it")

	# Hand-over: the weapon stays where it is, the left hand takes it.
	grips.set_rotation(&"RightHand", Quaternion(plane, deg_to_rad(10.0)))
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.25, 0.05, 0.0), Vector3.BACK)
	# Bring the weapon in front of the chest, where the left hand reaches it.
	rig.drag_handle(&"RightLowerArm", Vector3(0, rig.get_handle_position(&"RightLowerArm").y, 0.05), Vector3.RIGHT)
	var before: Transform3D = grips.get_grip_transform(&"RightHand")
	var tip_before: Vector3 = grips.get_zone_point(&"RightHand", 0.5)
	expect(grips.can_hand_over(&"RightHand"), "the left hand is free to take it")
	var moved: float = grips.hand_over(&"RightHand")
	expect(grips.has_grip(&"LeftHand") and not grips.has_grip(&"RightHand"), "the left hand holds it now")
	expect(model.get_node_or_null(^"Skeleton/LeftHand/Grip/Weapon") != null, "its nodes moved to the left hand")
	var after: Transform3D = grips.get_grip_transform(&"LeftHand")
	expect(moved >= 0.0 and moved < 0.02, "the weapon did not jump (%.3f m)" % moved)
	expect(grips.get_zone_point(&"LeftHand", 0.5).distance_to(tip_before) < 0.03 and after.basis.x.normalized().dot(before.basis.x.normalized()) > 0.99, "its far point and turn stay")
	expect(rig.is_pinned(&"LeftHand"), "the receiving hand is pinned on it")
	var pose := SFPose.new()
	grips.capture_into(pose)
	expect(pose.weapon_hands.get(&"RightHand") == &"LeftHand", "the pose records the hand-over")
	grips.apply_from(SFPose.new())
	expect(grips.has_grip(&"RightHand"), "a pose without hand-over gives it back to its own hand")
	grips.apply_from(pose)
	expect(grips.has_grip(&"LeftHand"), "applying the pose hands it over again")
	stickman.free()
