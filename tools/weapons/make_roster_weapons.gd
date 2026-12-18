extends SceneTree
## Writes the four roster weapons (#10, docs/CHARACTER_MODEL.md) as weapon-creator files, so they
## can be opened, tuned and saved in the Weapon workspace like any other weapon. The outlines are the
## ones Dawid chose on 2026-12-18 (Python previews in the project files,
## stickframe-preview/weapons/tools/weapons2.py and export_editor3.py), redrawn as parts:
## red's slab sword, blue's leaf spear, purple's blacksmith hammer, green's claw (A: one fin,
## B: fins on both sides). Shafts, handles and collars are round parts.
##
## Weapon frame: X along the handle towards the tip (claws: along the forearm to the stump, 0 at
## the wrist), Y across it as seen from the character's right side, grip A at the origin.
##
## Run: godot --headless --path . --script res://tools/weapons/make_roster_weapons.gd

const OUT_DIR: String = "res://addons/stickframe/core/model/weapons"
const BODY_DIR: String = "res://addons/stickframe/core/model/bodies"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var failed: bool = false
	for w: SFWeapon in [red_sword(), blue_spear(), purple_hammer(), green_claw(false), green_claw(true)]:
		SFWeaponBuilder.bake(w)
		var path: String = OUT_DIR.path_join(String(w.id) + ".tres")
		var err: Error = SFData.save_resource(w, path)
		print("%s: %.2f kg, centre of mass %.3f m from grip A, sweet spot %.3f m -> %s (%s)" % [
			w.id, w.computed_mass, w.centre_of_mass.length(), w.sweet_spot.length(), path, error_string(err)])
		failed = failed or err != OK
	quit(1 if failed else 0)


static func part(name: String, outline: Array, thickness: float) -> SFWeaponPart:
	var p := SFWeaponPart.new()
	p.name = name
	var pts := PackedVector2Array()
	for v: Vector2 in outline:
		pts.append(v)
	p.outline = pts
	p.thickness = thickness
	return p


static func rect(name: String, x0: float, x1: float, half_width: float, thickness: float) -> SFWeaponPart:
	return part(name, [Vector2(x0, -half_width), Vector2(x1, -half_width), Vector2(x1, half_width), Vector2(x0, half_width)], thickness)


## A round bar (shaft, handle, collar) of radius [param r].
static func round_rect(name: String, x0: float, x1: float, r: float) -> SFWeaponPart:
	var p: SFWeaponPart = rect(name, x0, x1, r, 2.0 * r)
	p.round = true
	return p


## Outline given as (across, along) from a base point at [param x0] (the Python previews' order).
static func across_along(points: Array, x0: float) -> Array:
	var out: Array = []
	for p: Vector2 in points:
		out.append(Vector2(x0 + p.y, p.x))
	return out


static func edges(segments: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s: Array in segments:
		out.append(Vector3(s[0].x, s[0].y, 0))
		out.append(Vector3(s[1].x, s[1].y, 0))
	return out


## Red: 5 kg slab sword (v44), grip on a square handle, wide guard, straight slab blade.
static func red_sword() -> SFWeapon:
	var w := SFWeapon.new()
	w.id = &"red_slab_sword"
	w.display_name = "Red's slab sword"
	w.handling = SFWeapon.Handling.HAND_AND_A_HALF
	w.mass = 5.0
	w.parts = [
		round_rect("Handle", -0.12, 0.15, 0.0225),
		rect("Guard", 0.15, 0.19, 0.1375, 0.08),
		rect("Blade", 0.19, 1.07, 0.11, 0.05),
	]
	w.grip_zone = Vector2(-0.08, 0.11)
	w.grip_b = Vector3(0.1, 0, 0)
	w.tip_points = PackedVector3Array([Vector3(1.07, 0, 0)])
	w.edge_points = edges([[Vector2(0.19, 0.11), Vector2(1.07, 0.11)], [Vector2(0.19, -0.11), Vector2(1.07, -0.11)]])
	return w


## Blue: all-metal spear a bit longer than he is tall, big leaf blade, collar, spiked butt.
static func blue_spear() -> SFWeapon:
	var body: Node = (load(BODY_DIR.path_join("blue.scn")) as PackedScene).instantiate()
	var h: float = body.get_meta(&"height", 1.9)
	body.free()
	var length: float = 1.1 * h
	var butt: float = -0.6 * h  # grip A is 0.6 of his height up the shaft from the butt
	var blade_len: float = 0.48
	var blade_base: float = butt + length - blade_len
	var w := SFWeapon.new()
	w.id = &"blue_leaf_spear"
	w.display_name = "Blue's leaf spear"
	w.handling = SFWeapon.Handling.TWO_HANDED
	w.mass = 7.0
	w.parts = [
		round_rect("Shaft", butt, blade_base, 0.028),
		part("Blade", across_along([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.075, 0.12), Vector2(0.07, 0.26), Vector2(0, blade_len),
			Vector2(-0.07, 0.26), Vector2(-0.075, 0.12), Vector2(-0.035, 0)], blade_base), 0.03),
		round_rect("Collar", blade_base - 0.06, blade_base + 0.01, 0.042),
		part("Butt spike", across_along([Vector2(0, -0.10), Vector2(0.035, 0), Vector2(0, 0.02), Vector2(-0.035, 0)], butt), 0.03),
	]
	w.grip_zone = Vector2(butt + 0.05, blade_base - 0.1)
	w.grip_b = Vector3(0.5, 0, 0)
	w.tip_points = PackedVector3Array([Vector3(butt + length, 0, 0), Vector3(butt - 0.10, 0, 0)])
	w.edge_points = edges([[Vector2(blade_base + 0.12, 0.075), Vector2(butt + length, 0)], [Vector2(blade_base + 0.12, -0.075), Vector2(butt + length, 0)]])
	return w


## Purple: 50 kg blacksmith sledge, flared striking faces, pinched middle, always two hands.
static func purple_hammer() -> SFWeapon:
	var head: float = 0.83  # head centre along the handle from grip A
	var w := SFWeapon.new()
	w.id = &"purple_blacksmith_hammer"
	w.display_name = "Purple's blacksmith hammer"
	w.handling = SFWeapon.Handling.TWO_HANDED
	w.mass = 50.0
	# Head outlines from the preview: (along the striking direction, along the handle up).
	var flip := func(points: Array) -> Array:
		var out: Array = []
		for p: Vector2 in points:
			out.append(Vector2(head - p.y, p.x))
		return out
	w.parts = [
		round_rect("Handle", -0.07, head, 0.03),
		round_rect("Cap", -0.13, -0.07, 0.045),
		part("Head", flip.call([Vector2(-0.26, -0.15), Vector2(-0.20, -0.17), Vector2(0.20, -0.17), Vector2(0.26, -0.15),
			Vector2(0.26, 0.15), Vector2(0.20, 0.17), Vector2(-0.20, 0.17), Vector2(-0.26, 0.15)]), 0.26),
		part("Core", flip.call([Vector2(-0.19, -0.11), Vector2(0.19, -0.11), Vector2(0.19, 0.11), Vector2(-0.19, 0.11)]), 0.30),
		part("Back face", flip.call([Vector2(-0.26, -0.15), Vector2(-0.30, -0.10), Vector2(-0.30, 0.10), Vector2(-0.26, 0.15)]), 0.30),
		part("Front face", flip.call([Vector2(0.26, -0.15), Vector2(0.30, -0.10), Vector2(0.30, 0.10), Vector2(0.26, 0.15)]), 0.30),
	]
	w.grip_zone = Vector2(-0.06, head - 0.22)
	w.grip_b = Vector3(0.12, 0, 0)
	w.tip_points = PackedVector3Array([Vector3(head, 0.30, 0), Vector3(head, -0.30, 0)])
	w.edge_points = edges([[Vector2(head - 0.10, 0.30), Vector2(head + 0.10, 0.30)], [Vector2(head - 0.10, -0.30), Vector2(head + 0.10, -0.30)]])
	return w


## Green: claw on the forearm (0.5 kg). The forearm goes into a sleeve; the fin stands off the
## little-finger side, back tip behind the elbow, front tip past the stump. [param both_sides] = B.
static func green_claw(both_sides: bool) -> SFWeapon:
	var r: float = 0.045  # green's forearm radius
	var sleeve: float = r + 0.012
	# (along the arm, out to the little-finger side); out is -Y seen from the right side.
	var fin: Array = [Vector2(0.15, 0.0), Vector2(-0.27, 0.0), Vector2(-0.30, r * 0.6), Vector2(-0.45, 0.21), Vector2(-0.31, 0.185),
		Vector2(-0.12, 0.165), Vector2(0.06, 0.145), Vector2(0.19, 0.115), Vector2(0.31, 0.07), Vector2(0.22, 0.03)]
	var out_fin: Array = []
	var in_fin: Array = []
	for p: Vector2 in fin:
		out_fin.append(Vector2(p.x, -p.y))
		in_fin.append(p)
	var w := SFWeapon.new()
	w.id = &"green_claw_b" if both_sides else &"green_claw_a"
	w.display_name = "Green's claw (%s)" % ("B, both sides" if both_sides else "A, one fin")
	w.handling = SFWeapon.Handling.FIST_MOUNTED
	w.mass = 0.5
	w.parts = [part("Fin", out_fin, 0.02)]
	if both_sides:
		w.parts.append(part("Inner fin", in_fin, 0.02))
	w.parts.append(part("Sleeve", [Vector2(-0.13, -sleeve), Vector2(0.15, -sleeve), Vector2(0.17, 0), Vector2(0.15, sleeve), Vector2(-0.13, sleeve), Vector2(-0.15, 0)], 2.0 * sleeve))
	w.tip_points = PackedVector3Array([Vector3(0.31, -0.07, 0), Vector3(-0.45, -0.21, 0)])
	var segs: Array = [[Vector2(-0.45, -0.21), Vector2(-0.12, -0.165)], [Vector2(-0.12, -0.165), Vector2(0.19, -0.115)], [Vector2(0.19, -0.115), Vector2(0.31, -0.07)]]
	if both_sides:
		for s: Array in segs.duplicate():
			segs.append([Vector2(s[0].x, -s[0].y), Vector2(s[1].x, -s[1].y)])
		w.tip_points.append_array(PackedVector3Array([Vector3(0.31, 0.07, 0), Vector3(-0.45, 0.21, 0)]))
	w.edge_points = edges(segs)
	return w
