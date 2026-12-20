extends "res://tests/sf_test_suite.gd"
## Walk or run between two keys (#105 part 3): gait by speed, footsteps that land on the goal feet,
## standing feet that never slide, warnings for too much and too little time, proposals that play
## in place of the inbetweens and can be kept as breakdowns.
## Run: godot --headless --path . --script res://tests/test_travel.gd

const FEET: Array[StringName] = [&"RightFoot", &"LeftFoot"]
## Largest drift of a standing foot's ball (metres); the hand-over from flat to the ball shows a
## millimetre or two of roll, like the cycles.
const MAX_SLIDE: float = 0.002

var character: SFCharacter
var model: Node3D
var rig: SFPoseRig
var stand: SFPose


func _initialize() -> void:
	character = load("res://addons/stickframe/core/model/presets/red.tres") as SFCharacter
	model = character.model.instantiate() as Node3D
	rig = SFPoseRig.for_model(model, character.body)
	stand = _standing_pose()
	_check_walk()
	_check_gaits()
	_check_slack()
	_check_playback()
	_check_refusals()
	_check_start_stop()
	_check_turns()
	_check_step_up()
	_check_jumps()
	model.free()
	await _check_workspace()
	finish()


## Red's base pose standing flat on the ground with both feet pinned.
func _standing_pose() -> SFPose:
	rig.apply(SFGaitGenerator.base_pose(character))
	rig.put_on_ground()
	for foot in FEET:
		rig.pin(foot)
	return rig.capture()


## Two keys: standing at x = 0 on frame 0 and at x = [param distance] on [param frames].
func _clip(distance: float, frames: int) -> SFAnimation:
	var anim := SFAnimation.new()
	anim.authoring_rate = 24
	anim.character = &"red"
	var a := SFKey.new()
	a.frame = 0
	a.pose = stand.duplicate(true) as SFPose
	var b := SFKey.new()
	b.frame = frames
	b.pose = stand.duplicate(true) as SFPose
	b.pose.root.origin.x += distance
	for foot in FEET:
		b.pose.pins[foot] = b.pose.pins[foot] + Vector3(distance, 0, 0)
	anim.add_key(a)
	anim.add_key(b)
	return anim


func _travel(anim: SFAnimation) -> SFTravel:
	var travel := SFTravel.new()
	travel.from_key = anim.keys[0].id
	anim.travels.append(travel)
	SFTravelSolver.solve(anim, travel, character, rig)
	return travel


func _check_walk() -> void:
	var anim: SFAnimation = _clip(2.0, 48)
	var travel: SFTravel = _travel(anim)
	expect(travel.proposed.size() == 47, "a drawing per frame between the keys (%d)" % travel.proposed.size())
	expect(travel.used_gait == &"walk", "2 m in 2 s is a walk (%s, %.2f m/s)" % [travel.used_gait, travel.speed])
	expect(travel.steps >= 3 and travel.steps <= 6, "a few steps for 2 m (%d)" % travel.steps)
	expect(travel.warnings.is_empty(), "no warnings for a plain walk (%s)" % ", ".join(travel.warnings))
	var r: Dictionary = _measure(anim, travel)
	expect(r[&"slide"] < MAX_SLIDE, "a standing foot never slides (%.2f mm)" % (r[&"slide"] * 1000.0))
	expect(r[&"reach"] < 1e-3, "every pinned foot is reached (%.2f mm off)" % (r[&"reach"] * 1000.0))
	expect(r[&"always_down"], "a walk always has a foot on the ground")
	expect(r[&"lifted"] > 0.02, "swinging feet leave the ground (%.0f mm)" % (r[&"lifted"] * 1000.0))
	var last: SFKey = travel.proposed[travel.proposed.size() - 1]
	var goal: SFKey = anim.keys[1]
	var off: float = 0.0
	for foot in FEET:
		off = maxf(off, last.pose.pins[foot].distance_to(goal.pose.pins[foot]))
	expect(off < 0.001, "the feet are on the goal's footprints before the goal key (%.2f mm)" % (off * 1000.0))
	var again := SFTravel.new()
	again.from_key = travel.from_key
	SFTravelSolver.solve(anim, again, character, rig)
	var same: bool = again.proposed.size() == travel.proposed.size()
	for i in mini(again.proposed.size(), travel.proposed.size()):
		same = same and var_to_str(again.proposed[i].pose) == var_to_str(travel.proposed[i].pose)
	expect(same, "solving again gives exactly the same drawings")


func _check_gaits() -> void:
	var run: SFTravel = _travel(_clip(4.0, 24))
	expect(run.used_gait == &"run", "4 m in 1 s is a run (%s, %.2f m/s)" % [run.used_gait, run.speed])
	var r: Dictionary = _measure(null, run)
	expect(not r[&"always_down"], "the run has airborne drawings")
	var cheat: SFTravel = _travel(_clip(9.0, 24))
	expect(_has(cheat, "anime cheat"), "9 m in 1 s warns about the anime cheat (%s)" % ", ".join(cheat.warnings))
	var forced: SFAnimation = _clip(4.0, 24)
	var walk := SFTravel.new()
	walk.from_key = forced.keys[0].id
	walk.gait = &"walk"
	SFTravelSolver.solve(forced, walk, character, rig)
	expect(walk.used_gait == &"walk" and _has(walk, "Too fast for a walk"), "a forced walk at run speed warns (%s)" % ", ".join(walk.warnings))


func _check_slack() -> void:
	var anim: SFAnimation = _clip(0.8, 96)
	var travel := SFTravel.new()
	travel.from_key = anim.keys[0].id
	travel.slack = SFTravel.Slack.WALK_THEN_STAND
	anim.travels.append(travel)
	SFTravelSolver.solve(anim, travel, character, rig)
	expect(_has(travel, "then stands"), "walk then stand says so (%s)" % ", ".join(travel.warnings))
	var tail: SFPose = travel.proposed[travel.proposed.size() - 1].pose
	expect(tail.root.origin.distance_to(anim.keys[1].pose.root.origin) < 0.002, "walk then stand: stands in the goal pose at the end")
	travel.slack = SFTravel.Slack.STAND_THEN_WALK
	SFTravelSolver.solve(anim, travel, character, rig)
	var head: SFPose = travel.proposed[0].pose
	expect(head.root.origin.distance_to(anim.keys[0].pose.root.origin) < 0.002, "stand then walk: stands in the start pose first")
	travel.slack = SFTravel.Slack.SLOWER
	SFTravelSolver.solve(anim, travel, character, rig)
	expect(travel.proposed[0].pose.root.origin.x > anim.keys[0].pose.root.origin.x, "slower walk: moves from the first drawing")


func _check_playback() -> void:
	var anim: SFAnimation = _clip(2.0, 48)
	var travel: SFTravel = _travel(anim)
	var p: SFPose = SFClipTiming.sample(anim, 20.0, false, rig.skeleton)
	expect(p.root.is_equal_approx(travel.proposed[19].pose.root), "the proposed drawing plays on its frame")
	var between: SFPose = SFClipTiming.sample(anim, 20.5, false, rig.skeleton)
	var mid: Vector3 = travel.proposed[19].pose.root.origin.lerp(travel.proposed[20].pose.root.origin, 0.5)
	var span: float = travel.proposed[19].pose.root.origin.distance_to(travel.proposed[20].pose.root.origin)
	expect(between.root.origin.distance_to(mid) < maxf(span * 0.25, 0.002), "between frames the path runs smoothly through both drawings")
	anim.keys[1].pose.pins[&"LeftFoot"] += Vector3(0.1, 0, 0)
	var stale: SFPose = SFClipTiming.sample(anim, 20.0, false, rig.skeleton)
	expect(not travel.is_current(anim.keys[0], anim.keys[1]) and not stale.root.is_equal_approx(travel.proposed[19].pose.root), "after the goal key changes the old proposals no longer play")
	anim.keys[1].pose.pins[&"LeftFoot"] -= Vector3(0.1, 0, 0)
	var kept: Array[SFKey] = SFTravelSolver.accepted_keys(travel)
	var unpinned: bool = true
	for i in kept.size():
		for foot in travel.swinging[i]:
			unpinned = unpinned and not kept[i].pose.pins.has(StringName(foot))
	expect(kept.size() == 47 and kept[0].kind == SFKey.Kind.BREAKDOWN and unpinned, "kept as breakdowns, swinging feet unpinned")
	var path := "user://travel_test.tres"
	ResourceSaver.save(anim, path)
	var loaded: SFAnimation = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as SFAnimation
	expect(loaded.travels.size() == 1 and loaded.travels[0].proposed.size() == 47 and loaded.travels[0].is_current(loaded.keys[0], loaded.keys[1]), "the travel saves and loads with the clip (format v9)")


func _check_refusals() -> void:
	var anim: SFAnimation = _clip(0.0, 24)
	var travel: SFTravel = _travel(anim)
	expect(travel.proposed.is_empty() and _has(travel, "feet stay"), "no walk when the feet stay where they are")
	var tight: SFAnimation = _clip(1.0, 1)
	var t2: SFTravel = _travel(tight)
	expect(t2.proposed.is_empty() and _has(t2, "at least one frame"), "needs frames between the keys")


## Key B of [param anim] turned by [param degrees] about the hips (feet and root with it).
func _turn_goal(anim: SFAnimation, degrees: float) -> void:
	var b: SFKey = anim.keys[1]
	rig.apply(b.pose)
	rig.rotate_figure(Vector3.UP, deg_to_rad(degrees))
	b.pose = rig.capture()


func _check_start_stop() -> void:
	var travel: SFTravel = _travel(_clip(3.0, 72))
	var lengths: Array[float] = []
	var plan: Dictionary = SFTravelSolver._plan_steps({&"RightFoot": stand.pins[&"RightFoot"], &"LeftFoot": stand.pins[&"LeftFoot"]},
		{&"RightFoot": stand.pins[&"RightFoot"] + Vector3(3, 0, 0), &"LeftFoot": stand.pins[&"LeftFoot"] + Vector3(3, 0, 0)},
		Vector3.ZERO, Vector3.RIGHT, 0.6)
	var steps: Array = plan[&"steps"]
	for s: Dictionary in steps:
		lengths.append((s[&"to"] as Vector3).x - (s[&"from"] as Vector3).x)
	expect(steps.size() >= 6 and lengths[0] < lengths[2] * 0.8, "the first step from standing is shorter (%s)" % str(lengths))
	expect(travel.proposed.size() == 71 and _measure(null, travel)[&"slide"] < MAX_SLIDE, "a longer walk still never slides")


func _check_turns() -> void:
	var anim: SFAnimation = _clip(1.5, 48)
	_turn_goal(anim, 90.0)
	var travel: SFTravel = _travel(anim)
	expect(not travel.proposed.is_empty() and not _has(travel, "Turns"), "walks and turns 90° on the way (%s)" % ", ".join(travel.warnings))
	_expect_goal(anim, travel, "turning walk")
	rig.apply(travel.proposed[travel.proposed.size() - 1].pose)
	var toes: Vector3 = rig.get_bone_transform(&"LeftToes").origin - rig.get_bone_transform(&"LeftFoot").origin
	rig.apply(anim.keys[1].pose)
	var goal_toes: Vector3 = rig.get_bone_transform(&"LeftToes").origin - rig.get_bone_transform(&"LeftFoot").origin
	expect(toes.normalized().dot(goal_toes.normalized()) > 0.99, "the feet point the goal's way at the end")
	var spot: SFAnimation = _clip(0.0, 36)
	_turn_goal(spot, 180.0)
	var back: SFTravel = _travel(spot)
	expect(not back.proposed.is_empty() and back.steps >= 4 and back.warnings.is_empty(), "turns round on the spot in steps (%d steps; %s)" % [back.steps, ", ".join(back.warnings)])
	_expect_goal(spot, back, "turn on the spot")
	expect(_measure(null, back)[&"slide"] < MAX_SLIDE * 3.0, "turning on the spot: standing feet stay put (%.1f mm)" % (_measure(null, back)[&"slide"] * 1000.0))


func _check_step_up() -> void:
	var anim: SFAnimation = _clip(1.2, 36)
	var b: SFKey = anim.keys[1]
	b.pose.root.origin.y += 0.2
	for foot in FEET:
		b.pose.pins[foot] += Vector3(0, 0.2, 0)
	var travel: SFTravel = _travel(anim)
	expect(not travel.proposed.is_empty() and travel.warnings.is_empty(), "steps up 20 cm (%s)" % ", ".join(travel.warnings))
	_expect_goal(anim, travel, "step up")
	# The heel of a standing foot may be up (rolling) or the toes (heel strike); the lower of heel
	# and ball sits on the floor or on the step.
	rig.apply(stand)
	var ankle0: float = rig.get_bone_transform(&"LeftFoot").origin.y
	var ball0: float = rig.get_bone_transform(&"LeftToes").origin.y
	var levels: Dictionary = {}
	for i in travel.proposed.size():
		rig.apply(travel.proposed[i].pose)
		for foot in FEET:
			if not travel.swinging[i].has(String(foot)):
				var low: float = minf(rig.get_bone_transform(foot).origin.y - ankle0, rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin.y - ball0)
				levels[snappedf(low, 0.01)] = true
	var ok: bool = true
	for y: float in levels:
		ok = ok and (absf(y) < 0.015 or absf(y - 0.2) < 0.015)
	expect(ok, "standing feet are on the floor or on the step, never in between (%s)" % str(levels.keys()))
	var high: SFAnimation = _clip(1.0, 36)
	high.keys[1].pose.root.origin.y += 1.0
	for foot in FEET:
		high.keys[1].pose.pins[foot] += Vector3(0, 1.0, 0)
	var limit: float = SFTravelSolver.step_limit(rig)
	expect(limit > 0.25 and limit < 0.55, "the highest step comes from the body (%.2f m for red)" % limit)
	var forced := SFTravel.new()
	forced.from_key = high.keys[0].id
	forced.gait = &"walk"
	SFTravelSolver.solve(high, forced, character, rig)
	expect(_has(forced, "more than a step"), "a walk forced up 1 m warns that it needs a jump")


## A clip whose goal is [param distance] ahead and [param rise] higher.
func _raised(distance: float, rise: float, frames: int) -> SFAnimation:
	var anim: SFAnimation = _clip(distance, frames)
	anim.keys[1].pose.root.origin.y += rise
	for foot in FEET:
		anim.keys[1].pose.pins[foot] += Vector3(0, rise, 0)
	return anim


func _hips(pose: SFPose) -> Vector3:
	rig.apply(pose)
	return rig.get_bone_transform(&"Hips").origin


func _check_jumps() -> void:
	var up: SFAnimation = _raised(0.6, 0.8, 30)
	var travel: SFTravel = _travel(up)
	expect(travel.used_gait == &"jump", "0.8 m up is a jump (%s)" % travel.used_gait)
	_expect_goal(up, travel, "jump up")
	var air: Array[int] = []
	for i in travel.proposed.size():
		if travel.proposed[i].airborne:
			air.append(i)
	expect(air.size() >= 5, "the jump has airborne drawings (%d)" % air.size())
	var top: float = -INF
	for i in air:
		top = maxf(top, _hips(travel.proposed[i].pose).y)
	expect(top > _hips(up.keys[1].pose).y + 0.1, "the arc's top is above the landing (%.2f m over)" % (top - _hips(up.keys[1].pose).y))
	# Ballistic: equal vertical acceleration on every airborne drawing in a row.
	var acc: Array[float] = []
	for j in range(1, air.size() - 1):
		if air[j - 1] == air[j] - 1 and air[j + 1] == air[j] + 1:
			var y0: float = _hips(travel.proposed[air[j - 1]].pose).y
			var y1: float = _hips(travel.proposed[air[j]].pose).y
			var y2: float = _hips(travel.proposed[air[j + 1]].pose).y
			acc.append(y2 - 2.0 * y1 + y0)
	var spread: float = 0.0
	for x in acc:
		spread = maxf(spread, absf(x - acc[0]))
	expect(acc.size() >= 3 and acc[0] < 0.0 and spread < 0.004, "in the air the hips fall with constant gravity (spread %.4f m/frame²)" % spread)
	var crouched: bool = false
	var h0: float = _hips(stand).y
	for i in air[0]:
		crouched = crouched or _hips(travel.proposed[i].pose).y < h0 - 0.1
	expect(crouched, "it crouches before take-off")
	var slow: SFAnimation = _raised(0.4, 0.8, 72)
	var wait: SFTravel = _travel(slow)
	expect(_hips(wait.proposed[3].pose).distance_to(_hips(stand)) < 0.01, "more time than a jump needs: stands first")
	var quick: SFTravel = _travel(_raised(0.4, 0.8, 12))
	expect(_has(quick, "anime cheat"), "too little time: the arc cheats and says so (%s)" % ", ".join(quick.warnings))
	var far: SFAnimation = _clip(3.5, 60)
	var long := SFTravel.new()
	long.from_key = far.keys[0].id
	long.gait = &"jump"
	far.travels.append(long)
	SFTravelSolver.solve(far, long, character, rig)
	var stepped: bool = false
	var flew: bool = false
	for i in long.proposed.size():
		stepped = stepped or (long.swinging[i].size() == 1 and not flew)
		flew = flew or long.proposed[i].airborne
	expect(long.used_gait == &"jump" and stepped and flew, "a far jump runs up first, then flies")
	_expect_goal(far, long, "jump after a run-up")
	var down: SFAnimation = _raised(0.8, -0.8, 30)
	var drop: SFTravel = _travel(down)
	expect(drop.used_gait == &"jump", "0.8 m down jumps too")
	_expect_goal(down, drop, "jump down")


func _expect_goal(anim: SFAnimation, travel: SFTravel, name: String) -> void:
	if travel.proposed.is_empty():
		expect(false, "%s: no drawings" % name)
		return
	var last: SFKey = travel.proposed[travel.proposed.size() - 1]
	var off: float = 0.0
	for foot in FEET:
		off = maxf(off, last.pose.pins[foot].distance_to(anim.keys[1].pose.pins[foot]))
	expect(off < 0.001, "%s: the feet end on the goal's footprints (%.2f mm)" % [name, off * 1000.0])


## The Key tab's card: fill the way between two keys, play it, keep it as breakdowns.
func _check_workspace() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 760))
	var ws := SFPoseWorkspace.new()
	root.add_child(ws)
	ws.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	for i in ws._character_list.item_count:
		if ws._character_list.get_item_text(i) == "Red":
			ws._character_list.select(i)
			ws._on_character_selected(i)
	await process_frame
	ws.new_clip()
	var r: SFPoseRig = ws.get_rig()
	ws.set_frame(0)
	r.apply(SFGaitGenerator.base_pose(ws._stickman.character))
	r.put_on_ground()
	for foot in FEET:
		r.pin(foot)
	var a_pose: SFPose = r.capture()
	ws.set_key()
	ws.set_frame(36)
	var b_pose: SFPose = a_pose.duplicate(true) as SFPose
	b_pose.root.origin.x += 1.5
	for foot in FEET:
		b_pose.pins[foot] += Vector3(1.5, 0, 0)
	r.apply(b_pose)
	ws.set_key()
	ws.set_frame(0)
	var card: SFTravelCard = ws.find_child("TravelCard", true, false) as SFTravelCard
	expect(card != null and not card.fill_button.disabled and card.keep_button.disabled, "the Key tab has the walk card, ready to fill")
	expect(ws.fill_travel(), "fill the way from the first key")
	var travel: SFTravel = ws._clip.travels[0] if not ws._clip.travels.is_empty() else null
	expect(travel != null and travel.proposed.size() == 35 and travel.used_gait == &"walk", "35 proposed drawings of a walk")
	expect(not card.keep_button.disabled and card._readout.text.begins_with("Walk"), "the card shows what it made: %s" % card._readout.text)
	ws._stepped_box.button_pressed = false
	ws.set_frame(18)
	var hips_x: float = r.get_bone_transform(&"Hips").origin.x
	expect(hips_x > 0.4 and hips_x < 1.3, "half-way the body is on its way (hips x %.2f)" % hips_x)
	ws.set_frame(0)
	ws.set_travel_gait(&"run")
	expect(ws._clip.travels[0].used_gait == &"run", "the gait switch solves again as a run")
	ws.set_travel_gait(&"")
	ws.analyse_motion()
	var found: Array[Dictionary] = ws.travel_problems()
	var worst_on: float = _worst_tip(found)
	ws._clip.travels[0].balance = false
	ws.fill_travel()
	ws.analyse_motion()
	var worst_off: float = _worst_tip(ws.travel_problems())
	expect(worst_on < worst_off, "the balance pass keeps the balance point nearer the feet (worst %.0f cm, %.0f cm without)" % [worst_on * 100.0, worst_off * 100.0])
	ws._clip.travels[0].balance = true
	ws.fill_travel()
	ws.analyse_motion()
	found = ws.travel_problems()
	var inside: bool = true
	for p in found:
		inside = inside and p[&"frame"] > 0 and p[&"frame"] < 36
	ws._sync_travel_card(ws._section_key())
	expect(inside and card.problems_button.visible == not found.is_empty(), "the card counts the forces check's problems on the way (%d)" % found.size())
	expect(ws.keep_travel() == 35 and ws._clip.keys.size() == 37 and ws._clip.travels.is_empty(), "kept as 35 breakdown keys")
	ws.queue_free()
	await process_frame


## Slide of standing feet, reach of pinned feet, whether a foot is always down and the highest lift.
## A standing foot touches with the ankle while flat (heel strike included) and with the ball while
## the heel is up, like [SFGaitMeasure]; slide = drift of that contact.
func _measure(_anim: SFAnimation, travel: SFTravel) -> Dictionary:
	var slide: float = 0.0
	var reach: float = 0.0
	var always_down: bool = true
	var lifted: float = 0.0
	rig.apply(stand)
	var ankle_y: Dictionary = {}
	var ball_y: Dictionary = {}
	for foot in FEET:
		ankle_y[foot] = rig.get_bone_transform(foot).origin.y
		ball_y[foot] = rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin.y
	var planted: Dictionary = {}
	for i in travel.proposed.size():
		var pose: SFPose = travel.proposed[i].pose
		rig.apply(pose)
		var up: PackedStringArray = travel.swinging[i]
		if up.size() == FEET.size():
			always_down = false
		for foot in FEET:
			var ankle: Vector3 = rig.get_bone_transform(foot).origin
			reach = maxf(reach, ankle.distance_to(pose.pins[foot]))
			lifted = maxf(lifted, ankle.y - ankle_y[foot])
			if up.has(String(foot)):
				planted.erase(foot)
				continue
			var ball: Vector3 = rig.get_bone_transform(StringName(String(foot).replace("Foot", "Toes"))).origin
			var kind: StringName = &"flat" if ankle.y - ankle_y[foot] <= 0.005 else &"ball"
			var contact: Vector3 = ankle if kind == &"flat" else ball
			if kind == &"ball" and ball.y - ball_y[foot] > 0.005:
				planted.erase(foot)
				continue
			if planted.has(foot) and planted[foot][0] == kind:
				var d: Vector3 = contact - planted[foot][1]
				slide = maxf(slide, Vector2(d.x, d.z).length())
			else:
				planted[foot] = [kind, contact]
	return {&"slide": slide, &"reach": reach, &"always_down": always_down, &"lifted": lifted}


func _has(travel: SFTravel, text: String) -> bool:
	for w in travel.warnings:
		if w.contains(text):
			return true
	return false


## Worst "Tips over" distance in metres among [param problems].
func _worst_tip(problems: Array[Dictionary]) -> float:
	var worst: float = 0.0
	for p in problems:
		var text: String = p[&"text"]
		if text.begins_with("Tips over"):
			worst = maxf(worst, text.get_slice("is ", 1).to_float() / 100.0)
	return worst
