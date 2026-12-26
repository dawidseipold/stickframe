extends "res://tests/sf_test_suite.gd"
## Stick model and Simple workspace (#228): v44's drawing pixel for pixel, the 1:1 import, posing
## keeps bone lengths, timing (holds and inbetweens), views with depth, the bake, and the workspace's
## keys, undo and saving.
## Run: godot --headless --path . --script res://tests/test_stick.gd

const DATA: String = "res://tools/legacy_import/v44_red.json"
const REFS: String = "res://tests/data/stick_v44"
const FX_REFS: String = "res://tests/data/stick_v44_fx"
const SAVE_DIR: String = "user://test_stick"

## The compilers may round a sine differently in the last place: a stray pixel is fine.
const FAST_MAX_OFF: int = 4

var _data: Dictionary


func _initialize() -> void:
	_data = SFLegacyImporter.read_file(DATA)
	_check_pixels_match_v44()
	_check_import()
	_check_posing()
	_check_contacts()
	_check_grip()
	_check_timing()
	_check_views()
	_check_effects()
	await _check_particles()
	_check_skills()
	await _check_fast()
	await _check_bake()
	await _check_workspace()
	finish()


func _clip(source: String) -> Dictionary:
	for c: Dictionary in _data["clips"]:
		if c["source"] == source:
			return c
	return {}


## The C++ loops (SFFast) draw the same pixels as the GDScript ones.
func _check_fast() -> void:
	if SFFast.kernels() == null:
		print("skip the C++ loops: no library for this platform")
		return
	for at: Array in [["blue/attack_side_light_05_mlynek", 14], ["blue/attack_side_heavy_08_z_gory", 24], ["blue/skill2_08_wegorz", 60],
			["red/attack_over_heavy_06_wielkie_kolo", 16], ["red/attack_side_heavy_07_szarza", 30]]:
		var clip: SFStickClip = load("res://animations/variants/%s.tres" % at[0])
		var pictures: Array[Image] = []
		for fast: bool in [false, true]:
			SFFast.enabled = fast
			var view := SFStickView.new(0.0, Vector3.ZERO, Vector2(250, 250))
			var frame: int = floori(at[1] * clip.rate / 60.0)
			var image: Image = SFStickRaster.render(SFStickTiming.pose_at_tick(clip, at[1]), clip.color, Vector2i(560, 330), view)
			SFStickFx.apply(image, clip, frame, view)
			await SFStickParticles.new().draw(image, clip, at[1], view)
			pictures.append(image)
		SFFast.enabled = true
		var off: int = _differing_pixels(pictures[0], pictures[1])
		expect(off >= 0 and off <= FAST_MAX_OFF, "C++ draws %s like GDScript (%d pixels off)" % [at[0], off])


## Renders a v44 frame of an imported clip where v44 drew it (frame pixels).
func _render_v44_frame(imp: SFStickImporter, c: Dictionary, j: int, size: Vector2i) -> Image:
	var clip: SFStickClip = imp.import_clip(c)
	var frames: Array = c["frames"]
	var origin_x: float = floorf(float(frames[0]["p"][2][0]) + float(frames[0].get("worldX", 0.0)))
	var step_x: float = 0.0
	for k in j:
		step_x += float(frames[k].get("step", 0.0))
	var f: Dictionary = frames[j]
	var view := SFStickView.new()
	view.snap = false
	view.anchor = Vector2(origin_x - float(f.get("worldX", 0.0)) - step_x, imp.ground_of(f))
	view.update()
	return SFStickRaster.render(clip.keys[j].pose, clip.color, size, view)


static func _differing_pixels(a: Image, b: Image) -> int:
	var x: PackedByteArray = a.get_data()
	var y: PackedByteArray = b.get_data()
	if x.size() != y.size():
		return -1
	var n: int = 0
	for z in range(0, x.size(), 4):
		var xo: bool = x[z + 3] > 0
		var yo: bool = y[z + 3] > 0
		if xo != yo or (xo and (x[z] != y[z] or x[z + 1] != y[z + 1] or x[z + 2] != y[z + 2])):
			n += 1
	return n


func _check_pixels_match_v44() -> void:
	var imp := SFStickImporter.new()
	var dir := DirAccess.open(REFS)
	expect(dir != null, "reference frames from v44's own drawing code exist")
	if dir == null:
		return
	var checked: int = 0
	var worst: int = 0
	var worst_name: String = ""
	for file in dir.get_files():
		if not file.ends_with(".png"):
			continue
		var stem: String = file.get_basename()
		var cut: int = stem.rfind("_")
		var source: String = stem.substr(0, cut)
		var j: int = int(stem.substr(cut + 1))
		var ref := Image.load_from_file(REFS.path_join(file))
		ref.convert(Image.FORMAT_RGBA8)
		var mine: Image = _render_v44_frame(imp, _clip(source), j, ref.get_size())
		var diff: int = _differing_pixels(mine, ref)
		if diff != 0 and (diff > worst or diff < 0):
			worst = diff
			worst_name = stem
		checked += 1
	expect(checked >= 10, "%d v44 reference frames checked" % checked)
	expect(worst == 0, "every reference frame draws exactly like v44 (worst: %s, %d pixels)" % [worst_name, worst])


func _check_import() -> void:
	var imp := SFStickImporter.new()
	var c: Dictionary = _clip("run")
	var clip: SFStickClip = imp.import_clip(c)
	var ms: float = 0.0
	for f: Dictionary in c["frames"]:
		ms += float(f["ms"])
	expect(clip.keys.size() == 16 and clip.rate == 60, "run: one key per v44 frame at 60 drawings/s (%d keys)" % clip.keys.size())
	var length_ms: float = clip.get_length_frames() * 1000.0 / clip.rate
	expect(absf(length_ms - ms) <= 1000.0 / clip.rate, "run lasts as in v44 (%.0f vs %.0f ms)" % [length_ms, ms])
	var held: bool = true
	for k in clip.keys.size() - 1:
		held = held and clip.keys[k].frame + clip.keys[k].hold == clip.keys[k + 1].frame
	expect(held, "every key holds until the next one, so nothing is inbetweened")
	var f0: Dictionary = c["frames"][0]
	var p: SFStickPose = clip.keys[0].pose
	var hips_v44 := Vector2(float(f0["p"][2][0]), float(f0["p"][2][1]))
	var hand_v44 := Vector2(float(f0["p"][6][0]), float(f0["p"][6][1]))
	var hips := Vector2(p.points[2].x, p.points[2].y)
	var hand := Vector2(p.points[6].x, p.points[6].y)
	expect((hand - hips).is_equal_approx(hand_v44 - hips_v44), "points keep v44's positions on the side view")
	expect(p.points[2].y < 0.0 and is_equal_approx(p.points[2].y, hips_v44.y - imp.ground_of(f0)), "the ground is y 0")
	expect(p.points[5].z > 0.0 and p.points[3].z < 0.0, "the sword arm v44 draws in front is nearer the viewer")
	expect(is_equal_approx(p.weapon_angle, float(f0["a"])) and p.weapon_hand == 6, "the sword keeps v44's angle and hand")
	var markers: Array = clip.markers.map(func(m: SFMarker) -> StringName: return m.kind)
	expect(markers.has(&"in") and markers.has(&"out"), "v44's cut markers come along (%s)" % str(markers))
	var files: PackedStringArray = DirAccess.get_files_at("res://animations/legacy_2d/red")
	expect(Array(files).filter(func(n: String) -> bool: return n.ends_with(".tres")).size() == 98, "all 98 of red's clips are imported into animations/legacy_2d/red")


func _check_posing() -> void:
	var pose := SFStickPose.make_default()
	var upper: float = pose.points[5].distance_to(pose.points[1])
	var lower: float = pose.points[6].distance_to(pose.points[5])
	var target: Vector3 = pose.points[6] + Vector3(6, -8, 4)
	SFStickRig.reach(pose, 6, target)
	expect(pose.points[6].distance_to(target) < 0.01, "a dragged hand reaches the target")
	expect(absf(pose.points[5].distance_to(pose.points[1]) - upper) < 0.01 and absf(pose.points[6].distance_to(pose.points[5]) - lower) < 0.01, "both arm bones keep their length")
	SFStickRig.reach(pose, 6, pose.points[1] + Vector3(200, 0, 0))
	expect(absf(pose.points[6].distance_to(pose.points[1]) - (upper + lower)) < 0.01, "out of reach the arm stretches towards the target")
	var before_angle: float = pose.weapon_angle
	var knee: float = pose.points[7].distance_to(pose.points[2])
	var foot: float = pose.points[8].distance_to(pose.points[7])
	SFStickRig.rotate_to(pose, 7, pose.points[2] + Vector3(5, 5, 0))
	expect(absf(pose.points[7].distance_to(pose.points[2]) - knee) < 0.01 and absf(pose.points[8].distance_to(pose.points[7]) - foot) < 0.01, "turning a knee keeps the leg's lengths and takes the foot along")
	var hips: Vector3 = pose.points[2]
	SFStickRig.move_all(pose, Vector3(10, -3, 0))
	expect(pose.points[2].is_equal_approx(hips + Vector3(10, -3, 0)), "the hips move the whole figure")
	pose.set_weapon_direction(Vector3(0, -1, 0))
	expect(absf(pose.weapon_angle + 90.0) < 0.01 and absf(pose.weapon_pitch) < 0.01, "the weapon's direction gives its angle")
	pose.set_weapon_direction(Vector3(1, 0, 1))
	expect(absf(pose.weapon_pitch - 45.0) < 0.01, "tilting it towards the viewer gives pitch (foreshortening)")
	var _unused: float = before_angle
	SFStickStage.apply_drag(pose, SFStickStage.WEAPON_TIP, pose.weapon_root() + Vector3(0, 10, 0))
	expect(absf(pose.weapon_angle - 90.0) < 0.01, "dragging the weapon tip turns the weapon")
	pose.bend = 0.0
	SFStickStage.apply_drag(pose, SFStickStage.SPINE, SFStickStage.spine_point(pose) + SFStickStage.spine_side(pose) * 3.0)
	expect(absf(pose.bend - 3.0) < 0.01 and SFStickStage.spine_point(pose).distance_to((pose.points[1] + pose.points[2]) * 0.5) > 2.9, "the back handle bows the spine")


func _check_contacts() -> void:
	var clip := SFStickClip.make_new()
	var pose: SFStickPose = clip.keys[0].pose
	pose.pinned = PackedInt32Array()
	# A foot dragged near the floor sticks to it.
	SFStickStage.drag_with_contacts(clip, pose, 8, pose.points[8] + Vector3(-2, -2, 0), false, {})
	expect(is_zero_approx(pose.points[8].y) and pose.pinned.has(8), "a foot dragged close to the floor sticks to it")
	SFStickStage.drag_with_contacts(clip, pose, 10, pose.points[10] + Vector3(0, -1, 0), false, {})
	var pins: Dictionary = {8: pose.points[8], 10: pose.points[10]}
	SFStickStage.drag_with_contacts(clip, pose, SFStickRig.HIPS, pose.points[2] + Vector3(3, 4, 0), false, pins)
	expect(pose.points[8].distance_to(pins[8]) < 0.01 and pose.points[10].distance_to(pins[10]) < 0.01, "moving the hips keeps stuck feet where they are")
	SFStickStage.drag_with_contacts(clip, pose, 8, pose.points[8] + Vector3(0, -12, 0), false, {})
	expect(not pose.pinned.has(8), "a foot dragged away comes off the floor")
	clip.wall_x = pose.points[2].x + 20.0
	clip.wall_top = -50.0
	SFStickStage.drag_with_contacts(clip, pose, 6, Vector3(clip.wall_x - 2.0, -40.0, pose.points[6].z), false, {})
	expect(absf(pose.points[6].x - clip.wall_x) < 0.01 and pose.pinned.has(6), "a hand dragged close to the wall sticks to it (%.2f)" % pose.points[6].x)
	var corner: Vector3 = clip.snap_point(Vector3(clip.wall_x - 1.0, -51.0, 0.0), 3.0)
	expect(corner.is_equal_approx(Vector3(clip.wall_x, -50.0, 0.0)), "near the wall's top edge a hand grabs the edge")
	# The wall and floor are solid.
	pose = SFStickPose.make_default()
	var hips_before: Vector3 = pose.points[2]
	pose.pinned = PackedInt32Array()
	SFStickStage.drag_with_contacts(clip, pose, SFStickRig.HIPS, hips_before + Vector3(60, 0, 0), false, {})
	var past: bool = false
	for p: Vector3 in pose.points:
		past = past or p.x > clip.wall_x + 0.01
	expect(not past and pose.points[2].x > hips_before.x, "dragging the body into the wall stops it at the wall")
	SFStickStage.drag_with_contacts(clip, pose, SFStickRig.HIPS, pose.points[2] + Vector3(0, 80, 0), false, {})
	var under: bool = false
	for p: Vector3 in pose.points:
		under = under or p.y > 0.01
	expect(not under, "dragging the body down stops it on the floor")
	SFStickStage.drag_with_contacts(clip, pose, 6, Vector3(clip.wall_x + 15.0, -30.0, pose.points[6].z), false, {})
	expect(pose.points[6].x <= clip.wall_x + 0.01, "a hand can't be pushed through the wall")
	var stuck := SFStickPose.make_default()
	SFStickRig.reach(stuck, 8, stuck.points[8] + Vector3(-2, -4, 0))
	SFStickRig.reach(stuck, 10, stuck.points[10] + Vector3(2, -3, 0))
	stuck.pinned = PackedInt32Array()
	SFStickStage.stick(clip, stuck, -1)
	expect(is_zero_approx(stuck.points[8].y) and is_zero_approx(stuck.points[10].y) and stuck.pinned.has(8) and stuck.pinned.has(10), "Stick with nothing grabbed stands both feet on the floor")
	SFStickStage.stick(clip, stuck, 8)
	expect(not stuck.pinned.has(8), "Stick on a stuck foot frees it")
	# Two keys that pin a foot at the same spot keep it there in between.
	var a := SFStickPose.make_default()
	a.pinned = PackedInt32Array([8])
	var b: SFStickPose = a.duplicate(true)
	SFStickRig.move_all(b, Vector3(6, 0, 0))
	SFStickRig.reach(b, 8, a.points[8])
	var mid: SFStickPose = SFStickRig.blend(a, b, 0.5)
	expect(mid.points[8].distance_to(a.points[8]) < 0.01, "a foot stuck in both keys does not slide in between")
	var walled: SFStickClip = load("res://animations/legacy_2d/red/wallClimb.tres") if ResourceLoader.exists("res://animations/legacy_2d/red/wallClimb.tres") else null
	if walled != null:
		expect(walled.has_wall(), "v44's wall comes along with the import")
	var run: SFStickClip = load("res://animations/legacy_2d/red/idle.tres")
	expect(run.keys[0].pose.pinned.has(8) and run.keys[0].pose.pinned.has(10), "imported feet on the floor are stuck to it")


## The grip module on the stick model: with both hands on, the other hand sits on the weapon's
## grip, follows it when the weapon or the holding arm moves, swings the weapon when dragged, and
## stays on it between two two-handed keys.
func _check_grip() -> void:
	var pose: SFStickPose = SFStickPose.make_default()
	expect(not SFStickRig.grips(pose), "one hand by default")
	# The sword hand in front of the chest, so the grip is within the other arm's reach.
	SFStickRig.reach(pose, 6, pose.points[SFStickRig.TORSO] + Vector3(9, 7, 3))
	pose.both_hands = true
	SFStickRig.apply_grip(pose)
	var off: int = SFStickRig.off_hand(pose)
	expect(off == 4, "the left hand is the other hand of a right-handed weapon")
	expect(pose.points[off].distance_to(SFStickRig.grip_point(pose)) < 0.05, "the other hand goes to the grip")
	var lengths: Array = [pose.points[3].distance_to(pose.points[1]), pose.points[4].distance_to(pose.points[3])]
	SFStickStage.apply_drag(pose, SFStickStage.WEAPON_TIP, pose.weapon_root() + Vector3(10, -20, 0))
	expect(pose.points[off].distance_to(SFStickRig.grip_point(pose)) < 0.05, "it follows the weapon")
	expect(absf(pose.points[3].distance_to(pose.points[1]) - lengths[0]) < 0.01 and absf(pose.points[4].distance_to(pose.points[3]) - lengths[1]) < 0.01, "the arm keeps its bone lengths")
	SFStickStage.apply_drag(pose, 6, pose.points[6] + Vector3(2, -2, 0))
	expect(pose.points[off].distance_to(SFStickRig.grip_point(pose)) < 0.05, "it follows the holding hand")
	var angle_before: float = pose.weapon_angle
	var root: Vector3 = pose.weapon_root()
	SFStickStage.apply_drag(pose, off, root + Vector3(-3, 3, 0))
	expect(absf(wrapf(pose.weapon_angle - angle_before, -180.0, 180.0)) > 5.0, "dragging the other hand swings the weapon")
	expect(pose.weapon_root().distance_to(root) < 0.01, "about the holding hand")
	var a: SFStickPose = pose.duplicate(true)
	var b: SFStickPose = pose.duplicate(true)
	SFStickStage.apply_drag(b, SFStickStage.WEAPON_TIP, b.weapon_root() + Vector3(20, 10, 0))
	var mid: SFStickPose = SFStickRig.blend(a, b, 0.5)
	expect(mid.points[off].distance_to(SFStickRig.grip_point(mid)) < 0.05, "it stays on the weapon between keys")
	var at_key: SFStickPose = SFStickRig.blend(a, b, 0.0)
	var moved: float = 0.0
	for i in SFStickRig.COUNT:
		moved = maxf(moved, at_key.points[i].distance_to(a.points[i]))
	expect(moved < 0.01, "a key is never changed by the grip")


func _check_timing() -> void:
	var clip := SFStickClip.make_new()
	var a: SFStickKey = clip.keys[0]
	a.hold = 4
	var b := SFStickKey.new()
	b.frame = 10
	b.hold = 2
	b.pose = a.pose.duplicate(true)
	SFStickRig.move_all(b.pose, Vector3(30, 0, 0))
	clip.add_key(b)
	expect(clip.get_length_frames() == 12, "length = last key + its hold")
	expect(SFStickTiming.pose_at(clip, 3) == a.pose, "a key shows during its hold")
	var mid: SFStickPose = SFStickTiming.pose_at(clip, 7)
	var hx: float = mid.points[2].x - a.pose.points[2].x
	expect(hx > 0.0 and hx < 30.0, "after the hold the drawing inbetweens towards the next key (%.1f)" % hx)
	expect(SFStickTiming.pose_at(clip, 10) == b.pose, "the next key shows on its frame")
	var arm: float = mid.points[6].distance_to(mid.points[5])
	expect(absf(arm - a.pose.points[6].distance_to(a.pose.points[5])) < 0.01, "inbetweens turn bones, lengths stay")
	expect(SFStickTiming.length_ticks(clip) == 12, "at 60 drawings/s one frame is one tick")


func _check_views() -> void:
	var view := SFStickView.new(30.0, Vector3(2, -10, 1), Vector2(50, 60))
	var p := Vector3(5, -20, 7)
	var back: Vector3 = view.from_screen(view.to_screen(p), view.depth(p))
	expect(back.is_equal_approx(p), "a point goes to the screen and back")
	var tilt_view := SFStickView.new(-40.0, Vector3(2, -10, 1), Vector2(50, 60), 55.0)
	expect(tilt_view.from_screen(tilt_view.to_screen(p), tilt_view.depth(p)).is_equal_approx(p), "also with the view tilted over the figure")
	var top := SFStickView.new(0.0, Vector3.ZERO, Vector2.ZERO, 90.0)
	expect(top.depth(Vector3(0, -50, 0)) > top.depth(Vector3.ZERO), "from the top, higher points are nearer")
	var pose: SFStickPose = SFStickImporter.new().import_clip(_clip("idle")).keys[0].pose
	var size := Vector2i(140, 120)
	var right: Image = SFStickRaster.render(pose, Color("#ff394b"), size, SFStickView.new(0.0, Vector3.ZERO, Vector2(70, 110)))
	var left: Image = SFStickRaster.render(pose, Color("#ff394b"), size, SFStickView.new(180.0, Vector3.ZERO, Vector2(70, 110)))
	var mirrored: Image = right.duplicate()
	mirrored.flip_x()
	expect(_differing_pixels(left, mirrored) > 0, "the other side is not a mirrored sprite: near and far limbs swap")
	var front: Image = SFStickRaster.render(pose, Color("#ff394b"), size, SFStickView.new(90.0, Vector3.ZERO, Vector2(70, 110)))
	expect(front.get_used_rect().size.x < right.get_used_rect().size.x + 30 and front.get_used_rect().size.x > 0, "the front view draws the figure")
	var plain_img: Image = SFStickRaster.render(pose, Color("#ff394b"), size, SFStickView.new(90.0, Vector3.ZERO, Vector2(70, 110)))
	var hinted: Image = SFStickRaster.render(pose, Color("#ff394b"), size, SFStickView.new(90.0, Vector3.ZERO, Vector2(70, 110)), true)
	# Red's figure has no blue: blue only comes from the hinted forearms, shins and feet.
	var blues: Array[Color] = []
	for y in size.y:
		for x in size.x:
			var px: Color = hinted.get_pixel(x, y)
			if px.a > 0.0 and px.b > px.r + 0.2 and not blues.has(px):
				blues.append(px)
	expect(blues.size() >= 2 and _differing_pixels(plain_img, hinted) > 0, "with the depth hint forearms and shins are blue, light in front and dark behind (%d blues)" % blues.size())
	expect(hinted.get_used_rect() == plain_img.get_used_rect(), "the depth hint only changes colours, not the drawing")
	var flat: SFStickPose = pose.duplicate(true)
	flat.weapon_pitch = 0.0
	var tilted: SFStickPose = pose.duplicate(true)
	tilted.weapon_pitch = 60.0
	var v := SFStickView.new(0.0, Vector3.ZERO, Vector2(70, 110))
	var flat_len: float = v.direction_on_screen(flat.weapon_direction()).length()
	var tilt_len: float = v.direction_on_screen(tilted.weapon_direction()).length()
	expect(absf(tilt_len - 0.5 * flat_len) < 0.01, "a weapon tilted 60° towards the viewer looks half as long")


## The weapon trail and body smears are v44's own (fieldInput, cpuFlow, filter18, edge17): the
## trail of red's lunge matches v44's full render closely, and nothing is added without an effect.
func _check_effects() -> void:
	var imp := SFStickImporter.new()
	var c: Dictionary = _clip("attack1")
	var clip: SFStickClip = imp.import_clip(c)
	var kinds: Array = clip.effects.map(func(e: SFStickEffect) -> StringName: return e.kind)
	expect(kinds.has(&"weapon_trail") and kinds.has(&"body_smear") and kinds.has(&"fire_trail"), "the import brings v44's trail, smears and cleaver fire as effects (%s)" % [kinds])
	var bare: Image = _render_v44_frame(imp, c, 5, Vector2i(224, 128))
	var plain: Image = bare.duplicate()
	var no_fx: SFStickClip = clip.duplicate(true)
	no_fx.effects.clear()
	SFStickFx.apply(plain, no_fx, clip.keys[5].frame, _v44_view(imp, c, 5))
	expect(plain.get_data() == bare.get_data(), "no effect, no trail")
	for j: int in [5, 7]:
		var img: Image = _render_v44_frame(imp, c, j, Vector2i(224, 128))
		var before: int = _opaque(img)
		SFStickFx.apply(img, clip, clip.keys[j].frame, _v44_view(imp, c, j))
		var ref: Image = Image.load_from_file(ProjectSettings.globalize_path(FX_REFS.path_join("fx_attack1_%d.png" % j)))
		ref.convert(Image.FORMAT_RGBA8)
		var added: int = _opaque(img) - before
		var off: int = _differing_pixels(img, ref)
		expect(added > 300, "frame %d of the lunge gets a trail (%d px)" % [j, added])
		expect(off >= 0 and off < 1500, "frame %d trail and fire are close to v44's (%d px differ)" % [j, off])
	var a: Image = _render_v44_frame(imp, c, 5, Vector2i(224, 128))
	var b: Image = a.duplicate()
	SFStickFx.apply(a, clip, clip.keys[5].frame, _v44_view(imp, c, 5))
	SFStickFx.apply(b, clip, clip.keys[5].frame, _v44_view(imp, c, 5))
	expect(a.get_data() == b.get_data(), "effects are deterministic")


func _v44_view(imp: SFStickImporter, c: Dictionary, j: int) -> SFStickView:
	var frames: Array = c["frames"]
	var origin_x: float = floorf(float(frames[0]["p"][2][0]) + float(frames[0].get("worldX", 0.0)))
	var step_x: float = 0.0
	for k in j:
		step_x += float(frames[k].get("step", 0.0))
	var view := SFStickView.new()
	view.snap = false
	view.anchor = Vector2(origin_x - float(frames[j].get("worldX", 0.0)) - step_x, imp.ground_of(frames[j]))
	view.update()
	return view


static func _opaque(img: Image) -> int:
	var n: int = 0
	var d: PackedByteArray = img.get_data()
	for i in range(3, d.size(), 4):
		if d[i] > 0:
			n += 1
	return n


## The plugin's simulated effects on the stick model: each kind has the plugin's settings, sparks
## and ice draw where they start, ice behind the figure and sparks in front, the same every time,
## and a moved anchor or changed setting runs the simulation again.
func _check_particles() -> void:
	var clip: SFStickClip = load("res://animations/legacy_2d/red/attack1.tres").duplicate(true)
	clip.effects.clear()
	for kind: StringName in SFStickEffect.KINDS:
		if not SFStickParticles.is_simulated(kind):
			continue
		var e := SFStickEffect.make(kind, 0)
		expect(e.get_settings() != null and e.length == SFStickParticles.length_ticks(e), "%s gets the plugin's settings and their length" % kind)
	expect(SFStickEffect.make(&"weapon_trail", 0).get_settings() == null, "the v44 trail has no simulation")
	var size := Vector2i(260, 150)
	var view := SFStickView.new(0.0, Vector3.ZERO, Vector2(110, 130))
	var bare: Image = SFStickRaster.render(SFStickTiming.pose_at(clip, 30), clip.color, size, view)
	var sparks := SFStickEffect.make(&"sparks", 26)
	clip.effects.append(sparks)
	var parts := SFStickParticles.new()
	var a: Image = bare.duplicate()
	await parts.draw(a, clip, 30, view)
	expect(_opaque(a) > _opaque(bare) + 20, "sparks fly from the blade (%d px)" % (_opaque(a) - _opaque(bare)))
	var tip: Vector2 = view.to_screen(SFStickParticles.source_of(clip, sparks))
	var near: int = 0
	var d: PackedByteArray = a.get_data()
	var b0: PackedByteArray = bare.get_data()
	for y in size.y:
		for x in size.x:
			var z: int = 4 * (y * size.x + x)
			if d[z + 3] > 0 and b0[z + 3] == 0 and Vector2(x, y).distance_to(tip) < 40.0:
				near += 1
	expect(near > 20, "the sparks are around the weapon's tip")
	var again: Image = bare.duplicate()
	await SFStickParticles.new().draw(again, clip, 30, view)
	expect(again.get_data() == a.get_data(), "the same clip draws the same sparks")
	var before: Image = bare.duplicate()
	await parts.draw(before, clip, 25, view)
	expect(before.get_data() == bare.get_data(), "nothing before the effect starts")
	sparks.rng_seed = 77
	var reseeded: Image = bare.duplicate()
	await parts.draw(reseeded, clip, 30, view)
	expect(reseeded.get_data() != a.get_data(), "a new seed runs the sparks again")
	clip.effects.clear()
	var ice := SFStickEffect.make(&"ice_wave", 20)
	clip.effects.append(ice)
	var iced: Image = bare.duplicate()
	await SFStickParticles.new().draw(iced, clip, 40, view)
	expect(_opaque(iced) > _opaque(bare) + 200, "ice grows from the ground")
	var figure_kept: bool = true
	var di: PackedByteArray = iced.get_data()
	for z in range(0, b0.size(), 4):
		if b0[z + 3] > 0 and (di[z] != b0[z] or di[z + 1] != b0[z + 1] or di[z + 2] != b0[z + 2]):
			figure_kept = false
			break
	expect(figure_kept, "ice stays behind the figure")
	var turned := SFStickView.new(70.0, Vector3.ZERO, Vector2(130, 130))
	var side_on: Image = SFStickRaster.render(SFStickTiming.pose_at(clip, 40), clip.color, size, turned)
	var plain_turned: int = _opaque(side_on)
	await SFStickParticles.new().draw(side_on, clip, 40, turned)
	expect(_opaque(side_on) > plain_turned + 100, "a turned view sees the ice too")
	var plain_clip: SFStickClip = load("res://animations/legacy_2d/red/attack1.tres")
	var plain_bake: SFSpriteBaker.Result = await SFStickBaker.new().bake(plain_clip)
	clip.effects.clear()
	clip.effects.append(SFStickEffect.make(&"sparks", 26))
	var fx_bake: SFSpriteBaker.Result = await SFStickBaker.new().bake(clip)
	expect(fx_bake.animation != null and fx_bake.sheet.get_data() != plain_bake.sheet.get_data(), "the bake draws the sparks")


## Every fire and lightning skill draws something while it runs, the same way every time.
func _check_skills() -> void:
	var base: SFStickClip = load("res://animations/legacy_2d/red/skill1.tres")
	var start: int = base.keys[11].frame
	var silent: PackedStringArray = []
	var count: int = 0
	for kind: StringName in SFStickEffect.KINDS:
		if not SFStickSkills.is_skill(kind):
			continue
		count += 1
		var clip: SFStickClip = base.duplicate(true)
		clip.effects.clear()
		clip.effects.append(SFStickEffect.make(kind, start))
		var drew: bool = false
		for d: int in [3, 8, 14, 22]:
			var f: int = start + d
			var pose: SFStickPose = SFStickTiming.pose_at(clip, f)
			var view := SFStickView.new(0.0, Vector3(pose.points[2].x + 60.0, 0, 0), Vector2(150, 170), 0.0)
			var plain: Image = SFStickRaster.render(pose, clip.color, Vector2i(300, 200), view)
			var img: Image = plain.duplicate()
			SFStickFx.apply(img, clip, f, view)
			if _differing_pixels(img, plain) > 10:
				drew = true
				break
		if not drew:
			silent.append(String(kind))
	expect(count >= 19, "there are about 20 lightning skills (%d)" % count)
	var blasts: int = 0
	for kind: StringName in SFStickEffect.KINDS:
		if SFStickEffect.category_of(kind) == &"fire" and SFStickEffect.simulation_of(kind) == &"explosion":
			blasts += 1
			var s: SFExplosionSettings = SFStickParticles.make_settings(kind)
			expect(s.length_ticks > 0 and s.area.x > 0.0, "%s has explosion settings" % kind)
	var lifted := SFStickParticles.make_settings(&"fire_inferno") as SFExplosionSettings
	var tall: float = lifted.area.y
	var floor_source: Vector3 = SFStickParticles.lift_into_air(lifted, Vector3(10, -78.2, 0))
	expect(floor_source.y == 0.0 and is_equal_approx(lifted.offset.y, 2.0) and is_equal_approx(lifted.area.y, tall + 2.0), "a fire skill placed in the air starts there over the real floor")
	var geyser := SFStickEffect.make(&"fire_geyser_jet", 0)
	geyser.aim = SFStickEffect.Aim.FIXED
	geyser.angle = 55.0
	geyser.turn = 20.0
	var aimed_blast := SFStickParticles._effective_settings(geyser, Vector2.ZERO) as SFExplosionSettings
	expect(is_equal_approx(aimed_blast.tilt_degrees, 145.0) and is_equal_approx(aimed_blast.turn_degrees, 20.0), "a fixed angle aims a fire skill (tilt %.0f, turn %.0f)" % [aimed_blast.tilt_degrees, aimed_blast.turn_degrees])
	var up: Vector3 = SFStickParticles.blast_basis(-90.0, 0.0) * Vector3.UP
	var ahead: Vector3 = SFStickParticles.blast_basis(0.0, 0.0) * Vector3.UP
	var toward: Vector3 = SFStickParticles.blast_basis(0.0, 90.0) * Vector3.UP
	expect(up.distance_to(Vector3.UP) < 0.01 and ahead.distance_to(Vector3.RIGHT) < 0.01 and toward.distance_to(Vector3.BACK) < 0.01, "angle -90 blasts up, 0 forward, turn 90 towards the viewer")
	var follow := SFStickEffect.make(&"fire_geyser_jet", 0)
	expect(SFStickEffect.direction(base, follow, 0).distance_to(Vector3(0, -1, 0)) < 0.01, "a fire skill's arrow shows its own blast direction (the geyser up)")
	var far := SFStickEffect.make(&"fire_jet", 0)
	far.reach = 0.5
	far.amount = 2.0
	var tuned := SFStickParticles._effective_settings(far, Vector2.ZERO) as SFExplosionSettings
	var plain := SFStickParticles.make_settings(&"fire_jet") as SFExplosionSettings
	expect(is_equal_approx(tuned.a_speed, plain.a_speed * 0.5) and tuned.a_count == plain.a_count * 2, "reach and amount tune a fire skill (speed %.1f, count %d)" % [tuned.a_speed, tuned.a_count])
	far.size = 2.0
	expect(is_equal_approx(SFStickParticles.bounds_of(far).size.x, SFStickParticles.bounds_of_settings(SFStickParticles._effective_settings(far, Vector2.ZERO)).size.x * 2.0), "a fire skill's scale draws it bigger")
	var bolt := SFStickEffect.make(&"bolt_beam", 0)
	bolt.reach = 0.5
	expect(is_equal_approx(float(SFStickSkills.tuned(bolt)[&"length"]), 60.0), "reach shortens a lightning beam")
	var in_air: Array = SFStickSkills._strike_spots({&"o": Vector3(20.0, -80.0, 0.0), &"h": Vector3.RIGHT, &"size": 1.0, &"seed": 1}, SFStickSkills.params(&"bolt_point"))
	expect((in_air[0][0] as Vector3).is_equal_approx(Vector3(20.0, -80.0, 0.0)), "a bolt onto a point ends in the air")
	var sky: Array[Vector3] = SFStickSkills._sky_path(Vector3.ZERO, Vector3(10.0, -150.0, 0.0), 3)
	expect(absf(sky[0].y) >= SFStickSkills.SKY_HEIGHT and absf(sky[-1].y) < 1.0, "a strike comes from the sky down to its spot (%.0f px)" % absf(sky[0].y))
	expect(blasts >= 19, "about 20 fire skills built on the explosion (%d)" % blasts)
	expect(silent.is_empty(), "every skill draws while it runs (silent: %s)" % ", ".join(silent))


func _check_bake() -> void:
	var loaded: SFStickClip = load("res://animations/legacy_2d/red/run.tres")
	expect(loaded != null, "the imported run loads")
	if loaded == null:
		return
	# Effects redraw every tick; without them each drawing is one frame.
	var clip: SFStickClip = loaded.duplicate(true)
	clip.effects.clear()
	var result: SFSpriteBaker.Result = await SFStickBaker.new().bake(clip)
	var anim: SFGameAnimation = result.animation
	expect(anim != null and result.sheet != null, "the stick bake makes a sheet and a game animation")
	if anim == null:
		return
	expect(anim.get_length_ticks() == SFStickTiming.length_ticks(clip), "the animation lasts as long as the clip (%d ticks)" % anim.get_length_ticks())
	expect(anim.get_frame_count() == clip.keys.size(), "one frame per drawing (%d)" % anim.get_frame_count())
	expect(anim.frame_rects_left.size() == anim.frame_rects.size(), "both facings are baked")
	expect(anim.loop_from_frame == 0, "a looping clip loops from its first frame")
	expect(anim.item_points[0].has(&"RightHand/tip"), "the sword's tip is an item point")
	var again: SFSpriteBaker.Result = await SFStickBaker.new().bake(clip)
	expect(again.sheet.get_data() == result.sheet.get_data(), "the same clip bakes to the same pixels")
	var path: String = SAVE_DIR.path_join("run.png")
	expect(SFSpriteBaker.save(result, path, SAVE_DIR.path_join("run.tres")) == OK, "the bake saves like the 3D bake")


func _check_workspace() -> void:
	var ws := SFSimpleWorkspace.new()
	root.add_child(ws)
	ws.size = Vector2(1400, 800)
	await process_frame
	expect(ws.clip != null and ws.clip.keys.size() == 1, "the workspace opens with a new clip")
	expect(Array(ws.clip_paths()).any(func(p: String) -> bool: return p.ends_with("legacy_2d/red/run.tres")), "the clip list finds the imported clips")
	ws.open_path("res://animations/legacy_2d/red/run.tres")
	expect(ws.clip.keys.size() == 16, "a clip opens from the list")
	expect(SFStickClipGroups.group_of("attack1") == "Attacks" and SFStickClipGroups.group_of("skill3v2") == "Skills" and SFStickClipGroups.group_of("airBlockU1") == "Defence" and SFStickClipGroups.group_of("runJump") == "Jumps" and SFStickClipGroups.group_of("wallRun") == "Walls and ledges" and SFStickClipGroups.group_of("walk") == "Movement" and SFStickClipGroups.group_of("misc402") == "Other", "clips are grouped by the kind of move")
	var groups: PackedStringArray = ws.listed_groups()
	expect(Array(groups).any(func(g: String) -> bool: return g.begins_with("Red › Attacks")), "the library groups red's clips by character, then kind (%s)" % ", ".join(groups.slice(0, 3)))
	ws.set_library_search("skill1")
	var found: PackedStringArray = ws.listed_clips()
	expect(found.size() >= 1 and Array(found).all(func(p: String) -> bool: return p.get_file().containsn("skill1")), "searching narrows the library (%d)" % found.size())
	ws.set_library_search("")
	expect(ws.listed_clips().size() == ws.clip_paths().size(), "an empty search lists every clip")
	# Auto key: posing a frame without a key makes one and splits the hold.
	var clip: SFStickClip = SFStickClip.make_new()
	clip.keys[0].hold = 20
	ws.open_clip(clip, "")
	ws.set_frame(8)
	ws.push_undo()
	var pose: SFStickPose = ws.editable_pose()
	SFStickStage.apply_drag(pose, 6, pose.points[6] + Vector3(4, -6, 0))
	ws.pose_changed()
	expect(ws.clip.keys.size() == 2 and ws.clip.keys[1].frame == 8, "posing a frame without a key makes one there")
	expect(ws.clip.keys[0].hold == 8 and ws.clip.keys[1].hold == 12, "the hold is split, so the timing stays (%d, %d)" % [ws.clip.keys[0].hold, ws.clip.keys[1].hold])
	ws.undo()
	expect(ws.clip.keys.size() == 1 and ws.clip.keys[0].hold == 20, "undo takes the edit back")
	ws.redo()
	expect(ws.clip.keys.size() == 2, "redo puts it back")
	var keys_before: int = ws.clip.keys.size()
	ws.toggle_two_hands()
	expect(ws.clip.keys[ws.clip.key_at(ws.frame)].pose.both_hands, "G puts both hands on the weapon")
	ws.undo()
	expect(ws.clip.keys.size() == keys_before and not ws.clip.keys[ws.clip.key_at(ws.frame)].pose.both_hands, "undo lets go again")
	# Timeline: picked keys move together, stop at their neighbours and stretch.
	var tl := SFStickClip.make_new()
	tl.keys[0].hold = 4
	for f: int in [4, 8, 12, 16]:
		var k := SFStickKey.new()
		k.frame = f
		k.hold = 4
		k.pose = tl.keys[0].pose.duplicate(true)
		tl.keys.append(k)
	ws.open_clip(tl, "")
	var base: Array = []
	for k: SFStickKey in ws.clip.keys:
		base.append([k.frame, k.hold])
	ws.select_keys(PackedInt32Array([1, 2]))
	expect(ws.retime_keys(base, ws.selected_keys, 1) and ws.clip.keys[1].frame == 5 and ws.clip.keys[2].frame == 9, "picked keys move together")
	expect(not ws.retime_keys(base, ws.selected_keys, 6) and ws.clip.keys[1].frame == 5, "they stop before the next key")
	ws.retime_keys(base, PackedInt32Array([1, 2, 3, 4]), 0, 4, 2.0)
	expect(ws.clip.keys[2].frame == 12 and ws.clip.keys[4].frame == 28 and ws.clip.keys[4].hold == 8, "stretching doubles the picked keys' timing")
	ws.select_keys(PackedInt32Array([3, 4]))
	ws.delete_key()
	expect(ws.clip.keys.size() == 3, "Delete removes all picked keys")
	ws.add_effect(&"weapon_trail")
	ws.set_effect_span(0, 3, 7)
	expect(ws.clip.effects[0].frame == 3 and ws.clip.effects[0].length == 7, "an effect's start and length are set from the timeline")
	expect(ws.neighbour_key_pose(1, 2) == ws.clip.keys[2].pose and ws.neighbour_key_pose(-1, 1) == null, "onion finds the second key ahead")
	ws.set_onion_settings({&"opacity": 0.5, &"back": 2, &"forward": 3})
	expect(ws._stage.onion_back == 2 and ws._stage.onion_forward == 3 and is_equal_approx(ws._stage.onion_opacity, 0.5), "onion settings apply")
	var axes := SFStickViewAxes.new()
	axes.set_view(0.0, 0.0)
	expect(axes.view_for(2) == Vector2(90, 0) and axes.view_for(0) == Vector2(180, 0), "the axis cross picks Front, and clicking the side faced turns round")
	axes.free()
	ws.open_clip(clip, "")
	ws.move_key(1, 15)
	expect(ws.clip.keys[1].frame == 15 and ws.clip.keys[0].hold <= 15, "a key moves along the timeline")
	ws.set_key_hold(0, 99)
	expect(ws.clip.keys[0].hold == 15, "a hold never runs into the next key")
	ws.set_frame(15)
	ws.delete_key()
	expect(ws.clip.keys.size() == 1, "the key under the playhead can be deleted")
	ws.set_frame(5)
	ws.copy_pose()
	ws.set_frame(10)
	ws.paste_pose()
	expect(ws.clip.key_at(10) >= 0, "a pasted pose makes a key")
	ws._name.text = "test stick clip"
	var old_folder: String = SFSimpleWorkspace.SAVE_FOLDER
	expect(old_folder == "res://animations/ready", "edited clips are saved into animations/ready")
	# Don't litter the repo: save through the same code into user://.
	ws._clip_path = SAVE_DIR.path_join("test_stick_clip.tres")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	expect(ws.save_clip() == OK and FileAccess.file_exists(SAVE_DIR.path_join("test_stick_clip.tres")), "Save writes the clip")
	expect(SFSimpleWorkspace.is_stick_clip_file(SAVE_DIR.path_join("test_stick_clip.tres")), "a saved clip is recognised as a stick clip")
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_RIGHT
	arrow.pressed = true
	var before: int = ws.frame
	ws._stage.grab_focus()
	ws._stage._gui_input(arrow)
	expect(ws.frame == before + 1, "an arrow on the focused stage steps a frame instead of moving the editor's focus")
	expect(ws._stage.has_focus(), "the stage keeps the focus")
	ws.show_effects(true)
	var fx: SFStickEffect = ws.add_effect(&"sparks")
	expect(ws.clip.effects.size() == 1 and fx.frame == ws.frame and fx.anchor == SFStickEffect.WEAPON_TIP, "an effect from the Effects window lands on the playhead, on the weapon tip")
	expect(ws.selected_effect() == fx, "the new effect is picked")
	ws.move_effect(0, 3)
	expect(ws.clip.effects[0].frame == 3 and ws.clip.effects[0].is_on(5, ws.clip.get_length_frames()), "an effect moves on the timeline")
	var dir: Vector3 = SFStickStage.effect_direction(ws.clip, fx, 5)
	expect(is_equal_approx(dir.length(), 1.0), "an effect has a direction to aim")
	var keys_now: int = ws.clip.keys.size()
	ws.delete_picked()
	expect(ws.clip.effects.is_empty() and ws.clip.keys.size() == keys_now, "Delete with an effect picked removes the effect, not a key")
	ws.add_effect(&"weapon_trail")
	ws.select_keys(PackedInt32Array([0]))
	expect(ws.selected_effect() == null, "picking a key unpicks the effect, so Delete never removes both")
	ws.select_effect(0)
	expect(ws.selected_keys.is_empty(), "picking an effect unpicks the keys")
	ws.select_effect(0)
	ws.aim_effect(0, SFStickEffect.aim_vector(-55.0, 30.0))
	var aimed: SFStickEffect = ws.clip.effects[0]
	expect(aimed.aim == SFStickEffect.Aim.FIXED and absf(aimed.angle + 55.0) < 0.2 and absf(aimed.turn - 30.0) < 0.2, "dragging the aim handle aims the effect in 3D (%.1f, %.1f)" % [aimed.angle, aimed.turn])
	expect(SFStickEffect.direction(ws.clip, aimed, ws.frame).distance_to(SFStickEffect.aim_vector(-55.0, 30.0)) < 0.01, "the effect aims where it was turned")
	# A path: key here, move on, drag it there.
	ws.set_frame(aimed.frame)
	ws.key_effect_here()
	ws.set_frame(aimed.frame + 6)
	ws.move_effect_to(0, Vector3(50, -30, 10))
	var pathed: SFStickEffect = ws.clip.effects[0]
	expect(pathed.moves.size() == 2, "keying and dragging on another frame makes a path (%d keys)" % pathed.moves.size())
	var mid: Vector3 = SFStickEffect.point_at(ws.clip, pathed, pathed.frame + 3)
	var first: Vector3 = pathed.move_at(0.0)[0]
	expect(mid.distance_to(first.lerp(Vector3(50, -30, 10), 0.5)) < 0.01, "between keys the effect moves in a straight line")
	ws.clear_effect_keys()
	expect(ws.clip.effects[0].moves.is_empty(), "the path can be cleared")
	ws.move_effect_to(0, Vector3(30, -40, 0))
	expect(ws.clip.effects[0].origin == SFStickEffect.Origin.SPOT and ws.clip.effects[0].spot == Vector3(30, -40, 0), "a skill dragged on the stage starts where it was dropped, also in the air")
	ws.move_effect_to(0, Vector3(30, 12, 0))
	expect(ws.clip.effects[0].spot.y == 0.0, "a skill dragged below the floor stays on it")
	ws.remove_effect()
	expect(ws.clip.effects.is_empty(), "an effect can be deleted")
	ws.set_follow(true)
	ws.set_frame(0)
	ws._stage.refresh()
	expect(ws._stage._figure != null, "the stage draws the figure")
	expect(ws._stage.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "the stage shows sharp pixels, never filtered (the editor filters smoothly by default)")
	ws.queue_free()
	await process_frame
