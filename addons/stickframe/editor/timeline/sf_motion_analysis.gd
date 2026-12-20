@tool
class_name SFMotionAnalysis
extends RefCounted
## Forces over the time of a clip (#14, #20): plays the smooth motion between the keys tick by tick
## on the pose rig and measures what a body would feel doing it.
##
## Per game tick:
## - load in g (the acceleration the body feels, 1 g = standing still; game gravity, 1.8 × real),
## - ground force (newtons and body weights) while a foot is down: takeoff and landing peaks,
## - weapon tip speed and the force of a hit at that moment (weapon mass × speed / hit time),
## - the effort of every joint including the force that accelerates each body part (d'Alembert on
##   top of [method SFPoseStatics.get_joint_loads]); the highest one is charted,
## - balance in motion: the zero-moment point (where the ground force must act) against the support
##   area; while held still that is the centre of mass over the feet.
##
## Problems come back as warnings over tick ranges: tipping over, a joint over its strength, feet
## that would slip or pull the floor, moving in the air without support. Accelerations come from
## positions [member SFPosingSettings.accel_window_ticks] apart: even spacing turns at a key in one
## tick, which would read as an infinite force. The clip is treated as held still before its first
## and after its last tick.

const KIND_TIP: StringName = &"tip"
const KIND_EFFORT: StringName = &"effort"
const KIND_SLIP: StringName = &"slip"
const KIND_PULL: StringName = &"pull"
const KIND_AIR: StringName = &"air"

var statics: SFPoseStatics
var rig: SFPoseRig
var grips: SFGripRig
var settings: SFPosingSettings
var tuning: SFPhysicsTuning
## Steps between keys on the ground (#102); null = defaults.
var step_settings: SFStepSettings


func _init(p_statics: SFPoseStatics) -> void:
	statics = p_statics
	rig = statics.rig
	grips = statics.grips
	settings = statics.settings
	tuning = statics.tuning


## Measures [param anim] and puts the rig back the way it was. See the class description for what
## comes back: {ticks, com, grounded, g_load, ground_force, ground_bw, tip_speed {hand: values},
## impact {hand: values}, max_effort, effort_joint, warnings, takeoffs, landings, charts}.
func analyse(anim: SFAnimation) -> Dictionary:
	var out: Dictionary = {&"ticks": 0, &"warnings": [] as Array[Dictionary], &"charts": [] as Array[Dictionary], &"takeoffs": [], &"landings": []}
	var length: int = SFClipTiming.get_length_ticks(anim)
	if length <= 0:
		return out
	var kept: SFPose = _capture()
	var n: int = length + 1
	var dt: float = SFClock.FIXED_STEP
	var g: float = tuning.get_gravity()
	var gravity := Vector3(0, -g, 0)

	# Flights (#89): the centre of mass flies; report where each one really lands.
	var com_of: Callable = func(pose: SFPose) -> Vector3:
		_apply(pose)
		return statics.get_com()
	# Steps (#102): which feet of each key are on the ground, measured once per key pose.
	var ground_cache: Dictionary = {}
	var feet_of: Callable = func(pose: SFPose) -> Dictionary:
		var id: int = pose.get_instance_id()
		if not ground_cache.has(id):
			_apply(pose)
			ground_cache[id] = statics.get_grounded_ankles()
		return ground_cache[id]
	var flights: Array[Dictionary] = []
	for flight in SFFlight.find_flights(anim):
		var solution: Dictionary = SFFlight.solve(anim, flight, com_of, g)
		flights.append({&"first_frame": (flight[&"first"] as SFKey).frame, &"solution": solution,
			&"fix": SFFlight.get_landing_fix(solution, flight)})
	out[&"flights"] = flights

	# Pass 1: positions.
	var poses: Array[SFPose] = []
	var com := PackedVector3Array()
	var grounded := PackedByteArray()
	var supports: Array[PackedVector2Array] = []
	var mass_pos: Dictionary = {}
	var masses: Dictionary = {}
	var hands: Array[StringName] = []
	for hand: StringName in statics.weapon_mass:
		hands.append(hand)
	var tips: Dictionary = {}
	for hand in hands:
		tips[hand] = PackedVector3Array()
	for t in n:
		var pose: SFPose = SFClipTiming.sample(anim, SFClipTiming.tick_to_frame(t, anim.authoring_rate), false, rig.skeleton, com_of, g, feet_of, step_settings)
		poses.append(pose)
		_apply(pose)
		com.append(statics.get_com())
		grounded.append(1 if not statics.get_grounded_feet().is_empty() else 0)
		supports.append(statics.get_support_polygon())
		for e in statics.get_masses():
			var name: StringName = e[&"name"]
			if not mass_pos.has(name):
				mass_pos[name] = PackedVector3Array()
				masses[name] = float(e[&"mass"])
			var track: PackedVector3Array = mass_pos[name]
			track.append(e[&"pos"])
			mass_pos[name] = track  # packed arrays are copied on read
		for hand in hands:
			var tip: PackedVector3Array = tips[hand]
			tip.append(grips.get_handle_point(hand, 0.0) if grips != null and grips.has_grip(hand) else statics.get_weapon_com(hand))
			tips[hand] = tip
	var m: float = statics.get_total_mass()

	# Pass 2: accelerations, forces, efforts.
	var g_load := PackedFloat32Array()
	var ground_force := PackedFloat32Array()
	var ground_bw := PackedFloat32Array()
	var max_effort := PackedFloat32Array()
	var effort_joint: Array[StringName] = []
	var raw: Array[Dictionary] = []
	var k: int = maxi(settings.accel_window_ticks, 1)
	for t in n:
		var a_com: Vector3 = _accel(com, t, k, dt)
		var felt: Vector3 = a_com - gravity
		g_load.append(felt.length() / g)
		var accelerations: Dictionary = {}
		for name: StringName in mass_pos:
			accelerations[name] = _accel(mass_pos[name], t, k, dt)
		if grounded[t] == 1:
			var force: Vector3 = felt * m
			ground_force.append(force.y)
			ground_bw.append(force.y / (m * g))
			if force.y < 0.0:
				raw.append({&"tick": t, &"kind": KIND_PULL, &"key": KIND_PULL, &"value": -force.y / (m * g),
					&"text": "Moves down faster than falling while a foot is on the ground: the feet would have to pull the floor."})
			elif Vector2(force.x, force.z).length() > force.y * settings.floor_friction:
				raw.append({&"tick": t, &"kind": KIND_SLIP, &"key": KIND_SLIP, &"value": Vector2(force.x, force.z).length() / maxf(force.y, 1e-6),
					&"text": "Feet slip: the sideways push is more than the floor's grip (%.1f)." % settings.floor_friction})
			var zmp: Vector2 = _zmp(mass_pos, masses, accelerations, t, g)
			if supports[t].size() >= 3 and zmp.is_finite():
				var margin: float = _margin(supports[t], zmp)
				if margin < -settings.tip_tolerance:
					raw.append({&"tick": t, &"kind": KIND_TIP, &"key": KIND_TIP, &"value": -margin,
						&"text": "Tips over: the balance point is %.0f cm outside the feet." % (-margin * 100.0)})
		else:
			ground_force.append(0.0)
			ground_bw.append(0.0)
			if felt.length() > settings.air_tolerance * g:
				raw.append({&"tick": t, &"kind": KIND_AIR, &"key": KIND_AIR, &"value": felt.length() / g,
					&"text": "Moves in the air without support (not on a falling arc)."})
		_apply(poses[t])
		var loads: Dictionary = statics.get_joint_loads(accelerations)
		# "Anime cheat" (#53): the animator allows going over strength here on purpose.
		var cheat: bool = anim.physics != null and anim.physics.is_cheat(SFClipTiming.tick_to_frame(t, anim.authoring_rate))
		var best: float = 0.0
		var best_joint: StringName = &""
		for joint: StringName in loads:
			var effort: float = loads[joint][&"effort"]
			if effort > best:
				best = effort
				best_joint = joint
			if effort > 1.0 and not cheat:
				raw.append({&"tick": t, &"kind": KIND_EFFORT, &"key": StringName("effort:" + String(joint)), &"value": effort, &"joint": joint,
					&"text": "%s needs %d%% of its strength (too fast or too heavy)." % [_nice(joint), roundi(effort * 100.0)]})
		max_effort.append(best)
		effort_joint.append(best_joint)

	# Weapon tip speed and hit force.
	var tip_speed: Dictionary = {}
	var impact: Dictionary = {}
	for hand in hands:
		var speeds := PackedFloat32Array()
		var forces := PackedFloat32Array()
		var mass: float = float(statics.weapon_mass[hand]) * settings.impact_mass_share
		for t in n:
			var v: float = _velocity(tips[hand], t, dt).length()
			speeds.append(v)
			forces.append(mass * v / settings.impact_time)
		tip_speed[hand] = speeds
		impact[hand] = forces

	# Takeoffs and landings.
	var takeoffs: Array[Dictionary] = []
	var landings: Array[Dictionary] = []
	for t in range(1, n):
		if grounded[t - 1] == 1 and grounded[t] == 0:
			var vy: float = _velocity(com, t, dt).y
			takeoffs.append({&"tick": t, &"speed": vy, &"height": vy * vy / (2.0 * g) if vy > 0.0 else 0.0})
		elif grounded[t - 1] == 0 and grounded[t] == 1:
			var peak: float = 0.0
			for i in range(t, mini(t + settings.landing_window_ticks + 1, n)):
				peak = maxf(peak, ground_bw[i])
			landings.append({&"tick": t, &"speed": -_velocity(com, t - 1, dt).y, &"peak_bw": peak})

	_apply(kept)
	out[&"ticks"] = n
	out[&"com"] = com
	out[&"grounded"] = grounded
	out[&"g_load"] = g_load
	out[&"ground_force"] = ground_force
	out[&"ground_bw"] = ground_bw
	out[&"tip_speed"] = tip_speed
	out[&"impact"] = impact
	out[&"max_effort"] = max_effort
	out[&"effort_joint"] = effort_joint
	out[&"takeoffs"] = takeoffs
	out[&"landings"] = landings
	out[&"warnings"] = _merge(raw)
	out[&"charts"] = _charts(out, hands)
	return out


## Short lines for the side panel: peaks, takeoffs, landings, warning count.
static func summary(result: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	if int(result.get(&"ticks", 0)) == 0:
		return lines
	lines.append("Peak load %.1f g, ground %.1f× body weight" % [_peak(result[&"g_load"]), _peak(result[&"ground_bw"])])
	for hand: StringName in result[&"tip_speed"]:
		lines.append("%s weapon: tip up to %.1f m/s, hit ~%.1f kN" % [String(hand).trim_suffix("Hand"), _peak(result[&"tip_speed"][hand]), _peak(result[&"impact"][hand]) / 1000.0])
	for e: Dictionary in result[&"takeoffs"]:
		lines.append("Takeoff at tick %d: %.1f m/s up, ~%.2f m high" % [e[&"tick"], e[&"speed"], e[&"height"]])
	for e: Dictionary in result[&"landings"]:
		lines.append("Landing at tick %d: %.1f m/s down, peak %.1f× body weight" % [e[&"tick"], e[&"speed"], e[&"peak_bw"]])
	for e: Dictionary in result.get(&"flights", []):
		lines.append(flight_line(e))
	var warnings: Array = result[&"warnings"]
	lines.append("No problems" if warnings.is_empty() else "%d problem%s on the timeline" % [warnings.size(), "" if warnings.size() == 1 else "s"])
	return lines


## One line about a flight from [member analyse]'s "flights": mode and where it lands.
static func flight_line(e: Dictionary) -> String:
	var sol: Dictionary = e[&"solution"]
	var head: String = "Flight from frame %d" % e[&"first_frame"]
	if not is_finite(float(sol[&"keyed_frame"])):
		return head + ": no landing key (clip ends in the air)"
	var fix: Dictionary = e[&"fix"]
	match int(sol[&"mode"]):
		SFKey.FlightMode.FIT_KEYS:
			var ex: Dictionary = sol[&"exaggeration"]
			var push: String = ", %.0f m/s² push in the air" % ex[&"side"] if float(ex[&"side"]) > 0.5 else ""
			return head + "%s: fits your keys, %.1f× gravity, %.1f× take-off speed%s" % [
				" (momentum can't land there)" if sol[&"fallback"] else "", ex[&"gravity"], sol[&"speed_scale"], push]
		SFKey.FlightMode.LANDING_SPOT:
			var where: String = "lands on your spot on frame %d" % fix[&"frame"] if not fix.is_empty() else "lands on your key"
			return head + ": take-off %.0f%% of keyed speed, %s" % [float(sol[&"speed_scale"]) * 100.0, where]
	if fix.is_empty():
		return head + ": momentum lands on your key"
	var off: Vector3 = fix[&"offset"]
	return head + ": momentum lands on frame %d (key on %d), %.1f m %s" % [fix[&"frame"], int(sol[&"keyed_frame"]),
		off.length(), "short of it" if off.dot(Vector3(sol[&"keyed_point"] - sol[&"p0"])) < 0.0 else "past it"]


# --- Internals ------------------------------------------------------------------------------------

func _capture() -> SFPose:
	var pose: SFPose = rig.capture()
	if grips != null:
		grips.capture_into(pose)
	return pose


func _apply(pose: SFPose) -> void:
	rig.apply(pose)
	if grips != null:
		grips.apply_from(pose)
		statics.reload_weapons()


## Second difference over [param k] ticks; outside the clip the pose is held.
static func _accel(p: PackedVector3Array, t: int, k: int, dt: float) -> Vector3:
	var last: int = p.size() - 1
	var a: Vector3 = p[maxi(t - k, 0)]
	var b: Vector3 = p[mini(t + k, last)]
	return (a - 2.0 * p[t] + b) / ((k * dt) * (k * dt))


static func _velocity(p: PackedVector3Array, t: int, dt: float) -> Vector3:
	var last: int = p.size() - 1
	var i0: int = maxi(t - 1, 0)
	var i1: int = mini(t + 1, last)
	return (p[i1] - p[i0]) / (maxf(i1 - i0, 1) * dt) if i1 > i0 else Vector3.ZERO


## Zero-moment point on the ground (x, z): where the ground force has to act so the body doesn't
## turn over. NAN when the body is falling freely (nothing presses on the ground).
static func _zmp(mass_pos: Dictionary, masses: Dictionary, accelerations: Dictionary, t: int, g: float) -> Vector2:
	var num := Vector2.ZERO
	var den: float = 0.0
	for name: StringName in mass_pos:
		var p: Vector3 = (mass_pos[name] as PackedVector3Array)[t]
		var a: Vector3 = accelerations[name]
		var mi: float = masses[name]
		var up: float = a.y + g
		num += mi * Vector2(up * p.x - a.x * p.y, up * p.z - a.z * p.y)
		den += mi * up
	return num / den if den > 1e-6 else Vector2(NAN, NAN)


static func _margin(poly: PackedVector2Array, c: Vector2) -> float:
	var d: float = INF
	for i in poly.size() - 1:
		d = minf(d, Geometry2D.get_closest_point_to_segment(c, poly[i], poly[i + 1]).distance_to(c))
	return d if Geometry2D.is_point_in_polygon(c, poly) else -d


## Joins ticks with the same problem that follow each other into one warning (worst value kept).
static func _merge(raw: Array[Dictionary]) -> Array[Dictionary]:
	var open: Dictionary = {}
	var out: Array[Dictionary] = []
	for w in raw:
		var key: StringName = w[&"key"]
		var cur: Dictionary = open.get(key, {})
		if not cur.is_empty() and int(cur[&"end_tick"]) == int(w[&"tick"]) - 1:
			cur[&"end_tick"] = w[&"tick"]
			if float(w[&"value"]) > float(cur[&"value"]):
				cur[&"value"] = w[&"value"]
				cur[&"text"] = w[&"text"]
			continue
		var fresh: Dictionary = {&"tick": w[&"tick"], &"end_tick": w[&"tick"], &"kind": w[&"kind"], &"value": w[&"value"], &"text": w[&"text"],
			&"level": "caution" if w[&"kind"] == KIND_AIR or w[&"kind"] == KIND_SLIP else "warning", &"joint": w.get(&"joint", &"")}
		open[key] = fresh
		out.append(fresh)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a[&"tick"]) < int(b[&"tick"]))
	return out


func _charts(result: Dictionary, hands: Array[StringName]) -> Array[Dictionary]:
	var charts: Array[Dictionary] = []
	charts.append({&"name": "Load (g)", &"values": result[&"g_load"], &"colour": Color(0.5, 0.8, 1.0), &"format": "%.1f g"})
	charts.append({&"name": "Ground (× weight)", &"values": result[&"ground_bw"], &"colour": Color(0.55, 0.9, 0.55), &"format": "%.1f×"})
	if not hands.is_empty():
		var speed := PackedFloat32Array()
		var hit := PackedFloat32Array()
		speed.resize(int(result[&"ticks"]))
		hit.resize(int(result[&"ticks"]))
		for hand in hands:
			var s: PackedFloat32Array = result[&"tip_speed"][hand]
			var f: PackedFloat32Array = result[&"impact"][hand]
			for t in s.size():
				speed[t] = maxf(speed[t], s[t])
				hit[t] = maxf(hit[t], f[t] / 1000.0)
		charts.append({&"name": "Weapon tip (m/s)", &"values": speed, &"colour": Color(0.95, 0.6, 1.0), &"format": "%.1f m/s"})
		charts.append({&"name": "Hit force (kN)", &"values": hit, &"colour": Color(1.0, 0.7, 0.4), &"format": "%.1f kN"})
	var effort := PackedFloat32Array()
	for e in result[&"max_effort"]:
		effort.append(e * 100.0)
	charts.append({&"name": "Effort (%)", &"values": effort, &"colour": Color(1.0, 0.85, 0.3), &"limit": 100.0, &"format": "%.0f%%"})
	return charts


static func _peak(values: PackedFloat32Array) -> float:
	var p: float = 0.0
	for v in values:
		p = maxf(p, v)
	return p


static func _nice(joint: StringName) -> String:
	return SFPoseWorkspace.JOINT_NAMES.get(joint, String(joint).capitalize())
