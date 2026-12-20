extends "res://tests/sf_test_suite.gd"
## Timeline (#14) and forces over time (#14, #20): frames ↔ ticks, holds on 1s/2s/3s, inbetweens,
## moving keys with their events, inserting and removing frames, markers; load in g, ground force at
## takeoff and landing, weapon tip speed and hit force, joint effort in motion, tipping over.
## Run: godot --headless --path . --script res://tests/test_timeline.gd

const SIDE := Vector3(0, 0, 1)

var _model: Node3D
var _rig: SFPoseRig
var _grips: SFGripRig
var _st: SFPoseStatics


func _initialize() -> void:
	_check_timing()
	_check_holds()
	_check_blend()
	_check_move_key_moves_events()
	_check_shift_frames()
	_load("red")
	_check_blend_in_body()
	_check_still_clip()
	_check_jump()
	_check_fast_swing()
	_check_tipping()
	_model.free()
	finish()


func _load(id: String) -> void:
	if _model != null:
		_model.free()
	var c: SFCharacter = load("res://addons/stickframe/core/model/presets/%s.tres" % id) as SFCharacter
	_model = c.model.instantiate() as Node3D
	_rig = SFPoseRig.for_model(_model, c.body)
	_grips = SFGripRig.new(_rig, _model)
	_st = SFPoseStatics.new(_rig, _grips, _model, c.body)
	_rig.reset_all()
	_rig.put_on_ground()


func _pose(root_y: float = 0.0, arm_deg: float = 0.0) -> SFPose:
	var p := SFPose.new()
	p.root = Transform3D(Basis.IDENTITY, Vector3(0, root_y, 0))
	if arm_deg != 0.0:
		p.bone_rotations[&"RightUpperArm"] = Quaternion(Vector3(0, 0, 1), deg_to_rad(arm_deg))
	return p


func _clip(frames: Array, poses: Array, rate: int = 24) -> SFAnimation:
	var a := SFAnimation.new()
	a.authoring_rate = rate
	for i in frames.size():
		var k := SFKey.new()
		k.frame = frames[i]
		k.pose = poses[i]
		a.add_key(k)
	return a


func _check_timing() -> void:
	expect(SFClipTiming.frame_to_tick(12, 24) == 30 and SFClipTiming.frame_to_tick(1, 24) == 3 and SFClipTiming.frame_to_tick(10, 30) == 20, "frames turn into 60 Hz ticks")
	expect(is_equal_approx(SFClipTiming.tick_to_frame(30, 24), 12.0), "ticks turn back into frames")
	var a: SFAnimation = _clip([0, 12], [_pose(), _pose()])
	expect(SFClipTiming.get_length_frames(a) == 13 and SFClipTiming.get_length_ticks(a) == 33, "the clip ends after the last key's hold (13 frames, 33 ticks)")
	expect(SFClipTiming.get_length_frames(SFAnimation.new()) == 0, "an empty clip has no length")


func _check_holds() -> void:
	var a: SFAnimation = _clip([0, 12], [_pose(0.0), _pose(1.2)])
	expect(SFClipTiming.get_drawn_frame(a, 5) == 5, "on 1s every frame is a new drawing")
	a.keys[0].hold = 2
	expect(SFClipTiming.get_drawn_frame(a, 5) == 4 and SFClipTiming.get_drawn_frame(a, 6) == 6, "on 2s frame 5 shows the drawing of frame 4")
	a.keys[0].hold = 3
	expect(SFClipTiming.get_drawn_frame(a, 5) == 3 and SFClipTiming.get_drawn_frame(a, 12) == 12, "on 3s frame 5 shows frame 3; the next key always shows itself")
	var stepped: SFPose = SFClipTiming.sample(a, 5, true)
	var smooth: SFPose = SFClipTiming.sample(a, 5, false)
	expect(is_equal_approx(stepped.root.origin.y, 0.3) and is_equal_approx(smooth.root.origin.y, 0.5), "stepped playback holds the drawing, smooth sampling doesn't (%.2f vs %.2f)" % [stepped.root.origin.y, smooth.root.origin.y])


func _check_blend() -> void:
	var a := _pose(0.0, 0.0)
	var b := _pose(0.0, 120.0)
	a.pins[&"LeftFoot"] = Vector3(0.1, 0, 0.1)
	b.pins[&"LeftFoot"] = Vector3(0.1, 0, 0.1)
	a.pins[&"RightHand"] = Vector3(0.5, 1, 0)
	var mid: SFPose = SFPoseBlend.blend(a, b, 0.5)
	var angle: float = rad_to_deg(mid.bone_rotations[&"RightUpperArm"].get_angle())
	expect(absf(angle - 60.0) < 0.01, "rotations go along the arc: halfway between 0° and 120° is 60° (%.2f)" % angle)
	expect(mid.pins[&"LeftFoot"] == Vector3(0.1, 0, 0.1), "a foot pinned at the same spot in both keys stays planted")
	expect(mid.pins.has(&"RightHand") and not SFPoseBlend.blend(a, b, 1.0).pins.has(&"RightHand"), "a pin only one key has holds until the other key")


func _check_move_key_moves_events() -> void:
	var a: SFAnimation = _clip([0, 6, 12], [_pose(), _pose(), _pose()])
	var hit := SFEvent.new()
	hit.type = &"sound"
	hit.start = SFEventAnchor.on_key(a.keys[1].id, 2)
	var fixed := SFEvent.new()
	fixed.type = &"sound"
	fixed.start = SFEventAnchor.on_frame(6)
	var track := SFEventTrack.new()
	track.events = [hit, fixed]
	a.event_lanes = [track]
	var resolver := SFEventResolver.new()
	expect(resolver.anchor_tick(a, hit.start) == 17, "event bound to the key at frame 6, +2 ticks = tick 17")
	expect(a.move_key(a.keys[1].id, 8), "a key moves to a free frame")
	expect(resolver.anchor_tick(a, hit.start) == 22 and resolver.anchor_tick(a, fixed.start) == 15, "the bound event follows the key (tick 22); a frame-bound one stays (tick 15)")
	expect(not a.move_key(a.keys[1].id, 12), "a key can't land on another key")
	expect(a.get_bound_key_ids().has(a.keys[1].id), "the timeline knows which keys carry events")
	var id: int = a.keys[1].id
	a.remove_key(id)
	expect(resolver.anchor_tick(a, hit.start) == -1 and resolver.errors.size() == 1, "removing that key reports the orphaned event instead of dropping it")


func _check_shift_frames() -> void:
	var a: SFAnimation = _clip([0, 6, 12], [_pose(), _pose(), _pose()])
	var m := SFMarker.new()
	m.kind = &"apex"
	m.frame = 6
	a.markers = [m]
	expect(a.shift_frames(3, 2) and a.keys[1].frame == 8 and a.keys[2].frame == 14 and m.frame == 8, "inserting 2 frames at 3 moves later keys and markers")
	expect(a.keys[0].frame == 0, "earlier keys stay")
	expect(not a.shift_frames(8, -1), "removing the frame of a key is refused")
	expect(a.shift_frames(7, -1) and a.keys[1].frame == 7, "removing a frame before a key pulls it in")


func _check_blend_in_body() -> void:
	# The upper arm swings up 150° while the forearm turns only 60° the other way in the body (its
	# turn relative to the upper arm is 210°, past half a turn). Blended in the body the forearm
	# turns 30° at the halfway point; blended relative to its parent it would spin 150° the wrong way.
	var a := _pose()
	var b := _pose()
	var axis := Vector3(0, 0, 1)
	var skel: Skeleton3D = _rig.skeleton
	var upper: int = skel.find_bone("RightUpperArm")
	var fore: int = skel.find_bone("RightLowerArm")
	var rest_u: Quaternion = skel.get_bone_rest(upper).basis.get_rotation_quaternion()
	var rest_l: Quaternion = skel.get_bone_rest(fore).basis.get_rotation_quaternion()
	var parent_global: Quaternion = SFPoseBlend._globals(a, skel)[skel.get_bone_parent(upper)]
	var g_u: Quaternion = parent_global * rest_u
	var g_l: Quaternion = g_u * rest_l
	var new_g_u: Quaternion = Quaternion(axis, deg_to_rad(150.0)) * g_u
	var new_g_l: Quaternion = Quaternion(axis, deg_to_rad(-60.0)) * g_l
	b.bone_rotations[&"RightUpperArm"] = (rest_u.inverse() * parent_global.inverse() * new_g_u).normalized()
	b.bone_rotations[&"RightLowerArm"] = (rest_l.inverse() * new_g_u.inverse() * new_g_l).normalized()
	var before: Quaternion = SFPoseBlend._globals(a, skel)[fore]
	var mid_body: float = rad_to_deg(before.angle_to(SFPoseBlend._globals(SFPoseBlend.blend(a, b, 0.5, skel), skel)[fore]))
	var mid_local: float = rad_to_deg(before.angle_to(SFPoseBlend._globals(SFPoseBlend.blend(a, b, 0.5), skel)[fore]))
	expect(absf(mid_body - 30.0) < 0.5, "blended in the body, the forearm turns 30° halfway (%.1f°)" % mid_body)
	expect(absf(mid_local - 150.0) < 0.5, "blended per parent it would spin 150° (%.1f°)" % mid_local)


# --- Forces over time ----------------------------------------------------------------------------

func _check_still_clip() -> void:
	var stand: SFPose = _rig.capture()
	var a: SFAnimation = _clip([0, 12], [stand, stand.duplicate(true)])
	var r: Dictionary = SFMotionAnalysis.new(_st).analyse(a)
	expect(int(r[&"ticks"]) == 34, "one sample per tick (%d)" % r[&"ticks"])
	expect(absf(_max(r[&"g_load"]) - 1.0) < 0.01 and absf(_max(r[&"ground_bw"]) - 1.0) < 0.01, "standing still: 1 g, the ground carries one body weight")
	expect((r[&"warnings"] as Array).is_empty(), "standing still: no warnings (%s)" % [_texts(r)])
	expect(_rig.capture().root.is_equal_approx(stand.root), "the analysis puts the rig back")


func _check_jump() -> void:
	# Crouch → up in the air (0.5 m) → down again, 8 frames apart at 24/s.
	_rig.reset_all()
	_rig.put_on_ground()
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	_rig.move_figure(Vector3(0, -0.2, 0))
	var crouch: SFPose = _rig.capture()
	_rig.reset_all()
	_rig.put_on_ground()
	var air: SFPose = _rig.capture()
	air.root.origin.y += 0.5
	var a: SFAnimation = _clip([0, 6, 12, 18], [crouch, air, crouch.duplicate(true), crouch.duplicate(true)])
	var r: Dictionary = SFMotionAnalysis.new(_st).analyse(a)
	var takeoffs: Array = r[&"takeoffs"]
	var landings: Array = r[&"landings"]
	expect(takeoffs.size() == 1 and float(takeoffs[0][&"speed"]) > 1.0, "a takeoff is found with upward speed (%s)" % [takeoffs])
	expect(landings.size() == 1 and float(landings[0][&"peak_bw"]) > 1.5, "the landing presses more than the body weight (%s)" % [landings])
	expect(_max(r[&"g_load"]) > 1.5, "the jump has load peaks over 1 g (%.1f)" % _max(r[&"g_load"]))
	var air_tick: int = SFClipTiming.frame_to_tick(6, 24)
	expect(float((r[&"ground_force"] as PackedFloat32Array)[air_tick]) == 0.0, "no ground force while in the air")
	expect(_has(r, SFMotionAnalysis.KIND_AIR), "linear inbetweens in the air are not a falling arc: flagged")
	_rig.unpin(&"LeftFoot")
	_rig.unpin(&"RightFoot")


func _check_fast_swing() -> void:
	_rig.reset_all()
	_rig.put_on_ground()
	var down: SFPose = _rig.capture()
	var up: SFPose = down.duplicate(true)
	up.bone_rotations[&"RightUpperArm"] = Quaternion(Vector3(0, 0, 1), deg_to_rad(150.0))
	var slow: Dictionary = SFMotionAnalysis.new(_st).analyse(_clip([0, 48], [down, up], 24))
	var fast: Dictionary = SFMotionAnalysis.new(_st).analyse(_clip([0, 2], [down, up.duplicate(true)], 24))
	var slow_tip: float = _max(slow[&"tip_speed"][&"RightHand"])
	var fast_tip: float = _max(fast[&"tip_speed"][&"RightHand"])
	expect(fast_tip > slow_tip * 10.0 and fast_tip > 10.0, "a 2-frame swing moves the sword tip far faster (%.1f vs %.1f m/s)" % [fast_tip, slow_tip])
	expect(_max(fast[&"impact"][&"RightHand"]) > 2000.0, "and would hit with kilonewtons (%.0f N)" % _max(fast[&"impact"][&"RightHand"]))
	expect(_max(fast[&"max_effort"]) > _max(slow[&"max_effort"]) * 1.5, "the fast swing needs more effort (%.2f vs %.2f)" % [_max(fast[&"max_effort"]), _max(slow[&"max_effort"])])
	expect(_has(fast, SFMotionAnalysis.KIND_EFFORT) and not _has(slow, SFMotionAnalysis.KIND_EFFORT), "only the fast swing is flagged as over a joint's strength (%s)" % [_texts(fast)])
	# #53: an "anime cheat" range allows it on purpose; the effort chart still shows it.
	var cheat: SFAnimation = _clip([0, 2], [down, up.duplicate(true)], 24)
	cheat.physics = SFPhysicsLayer.new()
	cheat.physics.add_cheat(0, 2)
	var allowed: Dictionary = SFMotionAnalysis.new(_st).analyse(cheat)
	expect(not _has(allowed, SFMotionAnalysis.KIND_EFFORT) and is_equal_approx(_max(allowed[&"max_effort"]), _max(fast[&"max_effort"])), "inside an anime cheat range the strength warning is gone, the effort stays measured (%s, %.2f vs %.2f)" % [_texts(allowed), _max(allowed[&"max_effort"]), _max(fast[&"max_effort"])])


func _check_tipping() -> void:
	_rig.reset_all()
	_rig.put_on_ground()
	_rig.pin(&"LeftFoot")
	_rig.pin(&"RightFoot")
	_rig.move_figure(Vector3(0.0, -0.15, 0))
	_rig.move_figure(Vector3(0.3, 0, 0))
	var lean: SFPose = _rig.capture()
	var clip: SFAnimation = _clip([0, 6], [lean, lean.duplicate(true)])
	var r: Dictionary = SFMotionAnalysis.new(_st).analyse(clip)
	expect(_has(r, SFMotionAnalysis.KIND_TIP), "a held pose with the centre of mass past the toes tips over (#20)")
	var w: Dictionary = (r[&"warnings"] as Array)[0]
	expect(int(w[&"tick"]) == 0 and int(w[&"end_tick"]) == SFClipTiming.get_length_ticks(clip), "one warning over the whole held pose (ticks %d-%d)" % [w[&"tick"], w[&"end_tick"]])
	_rig.unpin(&"LeftFoot")
	_rig.unpin(&"RightFoot")


func _max(values: PackedFloat32Array) -> float:
	var m: float = -INF
	for v in values:
		m = maxf(m, v)
	return m


func _has(r: Dictionary, kind: StringName) -> bool:
	for w: Dictionary in r[&"warnings"]:
		if w[&"kind"] == kind:
			return true
	return false


func _texts(r: Dictionary) -> String:
	var out: PackedStringArray = []
	for w: Dictionary in r[&"warnings"]:
		out.append("%d-%d %s" % [w[&"tick"], w[&"end_tick"], w[&"text"]])
	return "; ".join(out)
