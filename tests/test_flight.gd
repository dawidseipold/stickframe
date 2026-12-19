extends "res://tests/sf_test_suite.gd"
## Flights (#89): in the air the body keeps its momentum. Ballistic arc from the take-off velocity
## (Momentum), arc aimed at the landing spot (Landing spot), smooth arc through the keys
## (Fit to keys, the default), moving the landing key to where the arc lands, key format v2, and Dawid's blue jump
## (tests/data/jump_blue_dawid.tres) in the pose workspace with the centre of mass flying.
## Run: godot --headless --path . --script res://tests/test_flight.gd

const EPS: float = 1e-3


func _initialize() -> void:
	_check_no_flight_is_linear()
	_check_momentum()
	_check_landing_fix()
	_check_landing_spot()
	_check_fit_keys()
	_check_key_v1_migrates()
	await _check_dawid_jump()
	finish()


func _pose(at: Vector3) -> SFPose:
	var p := SFPose.new()
	p.root = Transform3D(Basis.IDENTITY, at)
	p.pins[&"LeftFoot"] = at + Vector3(0, -1, 0)
	return p


## Ground at 0, take-off key at 4 (airborne), landing at 17, then a key on the ground at 20.
func _jump(mode: SFKey.FlightMode = SFKey.FlightMode.MOMENTUM) -> SFAnimation:
	var a := SFAnimation.new()
	a.authoring_rate = 24
	var spots: Array = [[0, Vector3.ZERO, false], [4, Vector3(1, 1, 0), true], [17, Vector3(16, 0, 0), false], [20, Vector3(16.5, 0, 0), false]]
	for s: Array in spots:
		var k := SFKey.new()
		k.frame = s[0]
		k.pose = _pose(s[1])
		k.airborne = s[2]
		k.flight_mode = mode
		a.add_key(k)
	return a


func _check_no_flight_is_linear() -> void:
	var a: SFAnimation = _jump()
	for k in a.keys:
		k.airborne = false
	var p: SFPose = SFClipTiming.sample(a, 10.5, false)
	var want: Vector3 = Vector3(1, 1, 0).lerp(Vector3(16, 0, 0), 6.5 / 13.0)
	expect(p.root.origin.distance_to(want) < EPS, "without airborne keys the root still moves in a straight line")
	expect(SFFlight.find_flights(a).is_empty(), "and there is no flight")


func _check_momentum() -> void:
	var a: SFAnimation = _jump()
	var flights: Array[Dictionary] = SFFlight.find_flights(a)
	expect(flights.size() == 1 and (flights[0][&"first"] as SFKey).frame == 4 and (flights[0][&"landing"] as SFKey).frame == 17, "one flight from frame 4 to the landing on 17")
	var g: float = SFFlight.default_gravity()
	expect(absf(g - 9.81 * 1.8) < EPS, "game gravity is 1.8 g (%.2f)" % g)
	var s: Dictionary = SFFlight.solve(a, flights[0])
	var v0 := Vector3(6, 6, 0)  # (1, 1) over 4 frames at 24/s
	expect((s[&"v0"] as Vector3).distance_to(v0) < EPS, "take-off velocity comes from the segment into the first air key (%s)" % s[&"v0"])
	var t_land: float = (6.0 + sqrt(36.0 + 2.0 * g)) / g
	expect(absf(float(s[&"duration"]) - t_land) < EPS, "it falls back to the landing height after %.3f s" % t_land)
	# Every inbetween is on the parabola: constant horizontal speed.
	for f in [5.0, 8.0, 12.5, 16.0]:
		var t: float = (f - 4.0) / 24.0
		var want: Vector3 = Vector3(1, 1, 0) + v0 * t + Vector3(0, -0.5 * g * t * t, 0)
		var p: SFPose = SFClipTiming.sample(a, f, false)
		expect(p.root.origin.distance_to(want) < EPS, "frame %.1f is on the ballistic arc" % f)
		expect(p.pins[&"LeftFoot"].distance_to(want + Vector3(0, -1, 0)) < EPS, "and its pin moves with the body")
	var x1: float = SFClipTiming.sample(a, 9.0, false).root.origin.x - SFClipTiming.sample(a, 8.0, false).root.origin.x
	var x2: float = SFClipTiming.sample(a, 16.0, false).root.origin.x - SFClipTiming.sample(a, 15.0, false).root.origin.x
	expect(absf(x1 - 0.25) < EPS and absf(x2 - 0.25) < EPS, "horizontal speed stays 6 m/s, no sudden slide to the key (%.3f, %.3f m/frame)" % [x1, x2])
	var stepped: SFPose = SFClipTiming.sample(a, 9.0, true)
	expect(stepped.root.origin.distance_to(SFClipTiming.sample(a, 9.0, false).root.origin) < EPS, "on 1s the stepped view shows the same arc")


func _check_landing_fix() -> void:
	var a: SFAnimation = _jump()
	var flight: Dictionary = SFFlight.find_flights(a)[0]
	var s: Dictionary = SFFlight.solve(a, flight)
	var fix: Dictionary = SFFlight.get_landing_fix(s, flight)
	var want_frame: int = roundi(4.0 + float(s[&"duration"]) * 24.0)
	expect(not fix.is_empty() and int(fix[&"frame"]) == want_frame, "the landing key is off: momentum lands on frame %d" % want_frame)
	var land_x: float = (s[&"land_point"] as Vector3).x
	expect(SFFlight.apply_landing_fix(a, flight, fix), "the landing key can be moved there")
	var landing: SFKey = flight[&"landing"]
	expect(landing.frame == want_frame and absf(landing.pose.root.origin.x - land_x) < EPS, "it sits on frame %d at x %.2f" % [want_frame, land_x])
	var after: SFKey = a.keys[a.keys.size() - 1]
	expect(after.frame == want_frame + 3 and absf(after.pose.root.origin.x - (land_x + 0.5)) < EPS, "the key after it moved with it (frame %d, x %.2f)" % [after.frame, after.pose.root.origin.x])
	var again: Dictionary = SFFlight.get_landing_fix(SFFlight.solve(a, SFFlight.find_flights(a)[0]), SFFlight.find_flights(a)[0])
	expect(again.is_empty(), "after the move the key matches the arc (%s)" % [again])
	# Landing earlier than keyed also works.
	var b: SFAnimation = _jump()
	b.keys[2].frame = 60
	b.keys[3].frame = 63
	var fb: Dictionary = SFFlight.find_flights(b)[0]
	var fixb: Dictionary = SFFlight.get_landing_fix(SFFlight.solve(b, fb), fb)
	expect(int(fixb[&"frames"]) < 0 and SFFlight.apply_landing_fix(b, fb, fixb) and b.keys[2].frame == want_frame, "a late landing key moves earlier")


func _check_landing_spot() -> void:
	var a: SFAnimation = _jump(SFKey.FlightMode.LANDING_SPOT)
	var flight: Dictionary = SFFlight.find_flights(a)[0]
	var s: Dictionary = SFFlight.solve(a, flight)
	expect(SFFlight.point_at(s, s[&"duration"]).distance_to(Vector3(16, 0, 0)) < EPS, "Landing spot: the arc ends on the key's spot")
	var v: Vector3 = s[&"v0"]
	expect(absf(atan2(v.y, v.x) - PI / 4.0) < EPS and float(s[&"speed_scale"]) > 1.0, "it keeps the take-off direction and pushes harder (x%.2f)" % s[&"speed_scale"])
	var fix: Dictionary = SFFlight.get_landing_fix(s, flight)
	expect(not fix.is_empty() and (fix[&"offset"] as Vector3).length() < EPS, "only the landing frame moves (to %d)" % fix.get(&"frame", -1))


func _check_fit_keys() -> void:
	var a: SFAnimation = _jump(SFKey.FlightMode.FIT_KEYS)
	var flight: Dictionary = SFFlight.find_flights(a)[0]
	var s: Dictionary = SFFlight.solve(a, flight)
	expect(SFFlight.get_landing_fix(s, flight).is_empty(), "Fit to keys keeps your landing key where and when it is")
	var near: SFPose = SFClipTiming.sample(a, 16.999, false)
	expect(near.root.origin.distance_to(Vector3(16, 0, 0)) < 0.01, "and arrives on it at its frame")
	var steps: PackedFloat32Array = []
	for f in range(5, 18):
		steps.append(SFClipTiming.sample(a, f, false).root.origin.x - SFClipTiming.sample(a, f - 1, false).root.origin.x)
	var even: bool = true
	for st in steps:
		even = even and absf(st - 15.0 / 13.0) < EPS
	expect(even, "the frames between spread evenly along the arc, the last one too (no teleport): %s" % [steps])
	var d: Vector3 = SFClipTiming.sample(a, 4.01, false).root.origin - Vector3(1, 1, 0)
	expect(absf(atan2(d.y, d.x) - PI / 4.0) < 0.01, "it leaves in the take-off direction (45°)")
	var ex: Dictionary = s[&"exaggeration"]
	expect(float(ex[&"gravity"]) > 1.0 and float(ex[&"side"]) < EPS, "the arc's gravity is cheated (%.1f×), no push in the air" % ex[&"gravity"])
	# Aimed below the landing: falls back to a constant-acceleration arc that still lands on the key.
	var c: SFAnimation = _jump(SFKey.FlightMode.FIT_KEYS)
	c.keys[0].pose.root.origin = Vector3(0, 2, 0)
	c.keys[2].pose.root.origin = Vector3(16, 3, 0)
	var nc: SFPose = SFClipTiming.sample(c, 16.999, false)
	expect(nc.root.origin.distance_to(Vector3(16, 3, 0)) < 0.01, "a take-off aimed downwards still lands on the key")
	# A landing above the arc's apex has no momentum solution: falls back to Fit to keys.
	var b: SFAnimation = _jump()
	b.keys[2].pose.root.origin.y = 50.0
	var sb: Dictionary = SFFlight.solve(b, SFFlight.find_flights(b)[0])
	expect(sb[&"fallback"] and sb[&"mode"] == SFKey.FlightMode.FIT_KEYS, "an unreachable momentum landing falls back to Fit to keys")


func _check_key_v1_migrates() -> void:
	var a: SFAnimation = SFData.load_resource("res://tests/data/jump_blue_dawid.tres") as SFAnimation
	expect(a != null and a.keys.size() == 5, "Dawid's clip loads")
	var all_v2: bool = true
	for k in a.keys:
		all_v2 = all_v2 and k.format_version == k.get_current_version() and not k.airborne
	expect(all_v2, "its v1 keys upgrade to the current version, on the ground until measured")


func _check_dawid_jump() -> void:
	var ws := SFPoseWorkspace.new()
	ws.size = Vector2(1280, 720)
	root.add_child(ws)
	await process_frame
	ws.set_character(load("res://addons/stickframe/core/model/presets/blue.tres") as SFCharacter)
	await process_frame
	var a: SFAnimation = SFData.load_resource("res://tests/data/jump_blue_dawid.tres") as SFAnimation
	ws.set_clip(a)
	var air: PackedInt32Array = []
	for k in a.keys:
		if k.airborne:
			air.append(k.frame)
	expect(air == PackedInt32Array([7]), "in Dawid's jump only the key on frame 7 is in the air (%s)" % [air])
	# Default: Fit to keys. Lands on Dawid's key on frame 17, evenly, no teleport.
	ws.set_frame(10)
	var fit: Dictionary = ws.get_flight_solution()
	expect(not fit.is_empty() and fit[&"mode"] == SFKey.FlightMode.FIT_KEYS, "frame 10 is in a Fit to keys flight by default")
	var fsteps: PackedFloat32Array = []
	for f in range(8, 18):
		var q0: Vector3 = SFClipTiming.sample(a, f - 1, false, null, ws._flight_point(), ws._gravity()).root.origin
		var q1: Vector3 = SFClipTiming.sample(a, f, false, null, ws._flight_point(), ws._gravity()).root.origin
		fsteps.append(q1.x - q0.x)
	var fspread: float = 0.0
	for st in fsteps:
		fspread = maxf(fspread, absf(st - fsteps[0]))
	print("     fit to keys: %.1f× gravity, %.1f× take-off speed, steps %s" % [fit[&"exaggeration"][&"gravity"], fit[&"speed_scale"], fsteps])
	expect(fspread < 0.08, "Fit to keys: even steps up to the landing key, the last one too (spread %.3f m)" % fspread)
	expect(ws.get_flight_solution().get(&"land_frame", 0.0) == 17.0, "and it lands on frame 17 where Dawid put it")
	ws.set_flight_mode(SFKey.FlightMode.MOMENTUM)
	ws.set_frame(10)
	var s: Dictionary = ws.get_flight_solution()
	expect(not s.is_empty() and s[&"mode"] == SFKey.FlightMode.MOMENTUM, "switched to Momentum")
	var v: Vector3 = s.get(&"v0", Vector3.ZERO)
	print("     take-off %.1f m/s (forward %.1f, up %.1f), lands on frame %.1f at %s (key: frame 17 at %s)" % [v.length(), v.x, v.y, s[&"land_frame"], s[&"land_point"], s[&"keyed_point"]])
	expect(v.x > 5.0 and v.y > 5.0, "he takes off forward and up")
	expect(float(s[&"land_frame"]) > 25.0, "momentum keeps him in the air far longer than the 10 keyed frames")
	# Before: the root jumped 1.38 m per frame after frame 7. Now the steps stay even.
	var steps: PackedFloat32Array = []
	for f in range(8, 17):
		var p0: Vector3 = SFClipTiming.sample(a, f - 1, false, null, ws._flight_point(), ws._gravity()).root.origin
		var p1: Vector3 = SFClipTiming.sample(a, f, false, null, ws._flight_point(), ws._gravity()).root.origin
		steps.append(absf(p1.x - p0.x))
	var spread: float = 0.0
	for st in steps:
		spread = maxf(spread, absf(st - steps[0]))
	expect(steps[0] < 0.6 and spread < 0.08, "the body moves evenly forward in the air (%.2f m/frame, spread %.3f)" % [steps[0], spread])
	expect(ws.move_landing_key(), "Move landing key works on Dawid's clip")
	var landing: SFKey = a.find_key(5)
	expect(absf(landing.frame - float(s[&"land_frame"])) <= 1.0, "the landing key is now on frame %d" % landing.frame)
	ws.set_frame(10)
	ws.set_flight_mode(SFKey.FlightMode.LANDING_SPOT)
	expect(ws.get_flight_solution()[&"mode"] == SFKey.FlightMode.LANDING_SPOT, "the mode can be switched per flight")
	ws.queue_free()
	await process_frame
