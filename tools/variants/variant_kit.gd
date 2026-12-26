extends RefCounted
## Builds stick clips from short key lists (#231, blue's animation set). A clip is a list of key
## poses in body terms (hips, lean, feet, hands along the spear); the kit solves the limbs, spaces
## the drawings between the keys (strikes on ones, the rest on twos, holds on fours) and writes one
## held key per drawing, like the v44 imports, so every drawing can be edited by hand afterwards.
##
## Lengths are stick pixels. Heights are above the ground (positive up), angles are degrees with
## positive up. A key is [frame, {params}] or [frame, {params}, ease]; params not named keep their value.
##   x, h        hips: forward, height          lean, bow, head   torso lean (forward +), back bow, neck
##   f, b        front / back foot [x, height] on the ground; fa, ba = relative to the hips [x, down]
##   r           right hand from the chest [forward, up]; R = [from the hips, height above ground]
##   a, aim      spear angle; aim = point it at [from the hips, height above ground]
##   l           free left hand from the chest [forward, up]; L = [from the hips, height]; grip = back on the shaft
##   g           where the left hand holds the shaft (pixels from the right hand)
##   yaw, flip   body turned about the vertical / rolled head over heels (degrees, may pass 360)
##   roll        the body turned about its own spear, like a drill (degrees, may pass 360; feet in the air)
##   wide        feet apart sideways, each this far out (pixels; shows when the body is turned to the viewer)
##   rz, lz      hand moved sideways, towards his right + (arms folded, hands on the knees)
##   tilt        spear towards the viewer       wl   weapon layer (NAN = automatic)
##   gaze        1 he looks where his body faces, -1 over his shoulder
##   ring        the spear shakes out by this many degrees from this key on
##   W           the spear let go: its holding point at [x, height] in the clip; hold = true takes it back
##   stuck       with W: the angle at which the spear stays on the stage however the body turns (stuck in a wall)
## "trail": false on a clip leaves the weapon trail out (a run in place, where it would hang on the spot).
## An effect with "ride": true stays on the point of the spear (a hanging crystal).
## Eases: io, in, out, lin, snap (strike), up (rise of a jump), down (fall).

const COLOR := Color("#46caff")
const SPEAR_SIZE: float = 0.9
const SPEAR_TIP: float = 57.0
const SPEAR_BUTT: float = -19.0
## Blue's bones: red's v44 proportions made taller and thinner (the tallest of the roster).
const TORSO: float = 17.0
const NECK: float = 9.5
const UPPER_ARM: float = 11.5
const FOREARM: float = 11.5
const THIGH: float = 16.5
const SHIN: float = 16.5
const DEPTH: float = 3.0
## Feet this far out turn the knees out halfway to the side.
const WIDE_KNEES: float = 8.0
const LEG_REACH: float = THIGH + SHIN - 0.4
const ARM_REACH: float = UPPER_ARM + FOREARM - 0.4
## The guard every ground move starts from and returns to.
const GUARD: Dictionary = {"x": 0.0, "h": 30.0, "lean": 6.0, "bow": -1.0, "head": 0.0, "f": [9, 0], "b": [-9, 0],
	"r": [-5, -11], "a": 10.0, "grip": true, "g": 14.0, "yaw": 0.0, "flip": 0.0, "roll": 0.0, "tilt": 0.0, "wide": 0.0, "rz": 0.0, "lz": 0.0, "wl": NAN}
## In the air: long, tucked a little, the spear ready. The clip stays at one height; the game moves him.
const AIR: Dictionary = {"x": 0.0, "h": 84.0, "lean": 8.0, "bow": -1.0, "head": 0.0, "fa": [10, 23], "ba": [-7, 28],
	"r": [-3, -8], "a": 10.0, "grip": true, "g": 14.0}
const NUMBERS: PackedStringArray = ["x", "h", "lean", "bow", "head", "a", "g", "yaw", "flip", "roll", "tilt", "wide", "rz", "lz"]
const RING_DECAY: float = 9.0
const RING_SPEED: float = 0.55
const BREATH_DEGREES: float = 1.1
const BREATH_SPEED: float = 0.075
## Last ticks of an ice effect, when only dust is left.
const ICE_FADE: int = 35
## Ice in a fast fight: it stands briefly and breaks quickly.
const ICE_PACE: Dictionary = {"hold_ticks": 8, "crack_ticks": 16, "clear_ticks": 14}
## Where a lance starts, metres ahead of its source (as in SFIceSim).
const LANCE_AHEAD: float = 1.4
## The giant strike lands with the blow instead of a second after it.
const STRIKE_PACE: Dictionary = {"leader_ticks": 4, "strike_ticks": 44, "fade_ticks": 18}
## The spear in the far hand (facing left): over the far leg and arm, under the near leg and the body.
const LEFT_WEAPON_LAYER: float = 1.5
const STEP_LIFT: float = 0.22
const STEP_LIFT_MAX: float = 6.0

## Who the clips are for: blue's numbers unless use() names another figure.
## Red (#43): v44's proportions, the slab sword with its short handle.
const BLUE: Dictionary = {"character": &"blue", "color": COLOR, "torso": TORSO, "neck_length": NECK, "upper_arm": UPPER_ARM,
	"forearm": FOREARM, "thigh": THIGH, "shin": SHIN, "weapon": SFStickPose.Weapon.SPEAR, "weapon_size": SPEAR_SIZE, "weapon_tip": SPEAR_TIP, "weapon_butt": SPEAR_BUTT}
const RED: Dictionary = {"character": &"red", "color": Color("#ff394b"), "torso": 15.0, "neck_length": 10.0, "upper_arm": 10.0,
	"forearm": 10.0, "thigh": 14.4, "shin": 14.4, "weapon": SFStickPose.Weapon.CLEAVER, "weapon_size": 0.94, "weapon_tip": 34.0, "weapon_butt": -6.0}
static var character: StringName = &"blue"
static var color: Color = COLOR
static var torso: float = TORSO
static var neck_length: float = NECK
static var upper_arm: float = UPPER_ARM
static var forearm: float = FOREARM
static var thigh: float = THIGH
static var shin: float = SHIN
static var leg_reach: float = LEG_REACH
static var arm_reach: float = ARM_REACH
static var weapon: SFStickPose.Weapon = SFStickPose.Weapon.SPEAR
static var weapon_size: float = SPEAR_SIZE
static var weapon_tip: float = SPEAR_TIP
static var weapon_butt: float = SPEAR_BUTT

## What looked wrong while building (tip under the ground, hand off the shaft...), per clip.
var warnings: PackedStringArray = PackedStringArray()
## The figure holds nothing (an opponent).
var _bare: bool = false


## Builds for [param figure] (BLUE or RED) from now on.
static func use(figure: Dictionary) -> void:
	character = figure["character"]
	color = figure["color"]
	torso = figure["torso"]
	neck_length = figure["neck_length"]
	upper_arm = figure["upper_arm"]
	forearm = figure["forearm"]
	thigh = figure["thigh"]
	shin = figure["shin"]
	leg_reach = thigh + shin - 0.4
	arm_reach = upper_arm + forearm - 0.4
	weapon = figure["weapon"]
	weapon_size = figure["weapon_size"]
	weapon_tip = figure["weapon_tip"]
	weapon_butt = figure["weapon_butt"]


## [param a] with [param b]'s params on top.
static func mix(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate(true)
	out.merge(b, true)
	for pair: Array in [["fa", "f"], ["ba", "b"], ["R", "r"], ["L", "l"]]:
		for i in 2:
			if b.has(pair[i]) and not b.has(pair[1 - i]):
				out.erase(pair[1 - i])
	# The free hand is either on the shaft or somewhere else.
	if (b.has("l") or b.has("L")) and not b.has("grip"):
		out.erase("grip")
	elif b.get("grip", false):
		out.erase("l")
		out.erase("L")
	return out


## The guard, standing at [param x].
static func guard(x: float = 0.0, more: Dictionary = {}) -> Dictionary:
	return mix(mix(GUARD, {"x": x, "f": [x + 9, 0], "b": [x - 9, 0]}), more)


## Loaded for a thrust at [param x]: weight on the back leg, the spear drawn back along its line.
static func load_up(x: float, a: float = 2.0, more: Dictionary = {}) -> Dictionary:
	return mix({"x": x, "h": 25.0, "lean": -6.0, "bow": 1.0, "head": 0.0, "f": [x + 13, 0], "b": [x - 12, 0], "r": [-14, -8], "a": a, "g": 14.0}, more)


## A clip from phases that follow each other: [ticks, {params}, ease, marker]. The ease "hit" is a
## strike (snap) that also sets an impact marker. Unless [param more] says "back": false the clip
## closes with "back" ticks (12) to the pose it began with ("home" names another), the spear
## passing over the top.
static func seq(id: String, notes: String, phases: Array, more: Dictionary = {}) -> Dictionary:
	var first: Dictionary = mix(GUARD, more.get("start", {}))
	var keys: Array = [[0, {}]]
	var marks: Dictionary = more.get("markers", {}).duplicate(true)
	var hits: Array = []
	var at: int = 0
	var angles: Dictionary = {"a": first["a"], "yaw": first["yaw"], "flip": first["flip"], "roll": first["roll"]}
	for phase: Array in phases:
		at += int(phase[0])
		var ease_name: String = phase[2] if phase.size() > 2 else "io"
		if ease_name == "hit":
			hits.append(at)
			ease_name = "snap"
		if phase.size() > 3:
			marks[phase[3]] = at
		for name: String in angles:
			angles[name] = phase[1].get(name, angles[name])
		keys.append([at, phase[1], ease_name])
	if not hits.is_empty():
		marks["impact"] = hits
	var back: Variant = more.get("back", 12)
	if back is int:
		marks["out"] = at
		marks["return"] = at
		var rest: Dictionary = mix(GUARD, more["home"]) if more.has("home") else first
		var home: Dictionary = rest.duplicate(true)
		if home.get("grip", false):
			home["grip"] = true
		var x: float = more.get("end_x", 0.0)
		home["x"] = float(home["x"]) + x
		for foot: String in ["f", "b"]:
			if home.has(foot):
				home[foot] = [home[foot][0] + x, home[foot][1]]
		if home.has("fa"):
			home.erase("f")
			home.erase("b")
		home["a"] = _over_the_top(angles["a"], rest["a"])
		home["yaw"] = rest["yaw"] + 360.0 * roundf((float(angles["yaw"]) - rest["yaw"]) / 360.0)
		home["flip"] = rest["flip"] + 360.0 * roundf((float(angles["flip"]) - rest["flip"]) / 360.0)
		home["roll"] = rest["roll"] + 360.0 * roundf((float(angles["roll"]) - rest["roll"]) / 360.0)
		if phases.any(func(ph: Array) -> bool: return ph[1].has("W")):
			home["hold"] = true
		keys.append([at + int(back), home])
	var out: Dictionary = {"id": id, "notes": notes, "keys": keys, "markers": marks}
	for name: String in more:
		if name not in ["back", "end_x", "home", "markers"]:
			out[name] = more[name]
	return out


## [param to] as the turn from [param from] that never points the spear at the ground on its way.
static func _over_the_top(from: float, to: float) -> float:
	var near: float = from + wrapf(to - from, -180.0, 180.0)
	var low: float = 270.0 + 360.0 * roundf(((from + near) * 0.5 - 270.0) / 360.0)
	if low > minf(from, near) + 1.0 and low < maxf(from, near) - 1.0:
		near += 360.0 if near < from else -360.0
	return near


## Running steps as keys: [param steps] steps of [param stride] pixels from the hips at [param x], one
## every [param ticks], from frame [param at]. The ground may climb [param rise] pixels per step.
static func run(at: int, x: float, steps: int, stride: float, ticks: int, more: Dictionary = {}, rise: float = 0.0, front_first: bool = true) -> Array:
	var keys: Array = []
	for i in steps:
		var on: String = "f" if (i % 2 == 0) == front_first else "b"
		var off: String = "b" if on == "f" else "f"
		var spot: float = x + stride * (i + 0.55)
		var up: float = rise * (i + 1)
		var low := {"x": spot - stride * 0.3, "h": 26.0 + up, "lean": 22.0, "bow": -2.0}
		low[on] = [spot, up]
		low[off] = [spot - stride * 0.3 - 17.0, up + 13.0]
		var high := {"x": spot + stride * 0.35, "h": 30.0 + up, "lean": 20.0}
		high[on] = [spot, up + 1.0]
		high[off] = [spot + stride * 0.35 + 14.0, up + 11.0]
		keys.append([at + ticks * i + ticks / 2, mix(low, more)])
		keys.append([at + ticks * (i + 1), mix(high, more)])
	return keys


## The same move facing left ("<id>_lewo"): the body turned round, not mirrored, so the spear stays
## in his right hand. Effects are moved to the other side; build() turns the figure.
static func to_left(spec: Dictionary) -> Dictionary:
	var out: Dictionary = spec.duplicate(true)
	out["id"] = "%s_lewo" % spec["id"]
	out["left"] = true
	for e: Dictionary in out.get("effects", []):
		for place: String in ["spot", "to", "air", "from"]:
			if e.has(place):
				e[place][0] = -float(e[place][0])
		if e.has("to") or e.has("from"):
			e["turn"] = 180.0 - float(e.get("turn", 0.0))
		if e.has("angle"):
			e["angle"] = 180.0 - float(e["angle"])
		for m: Array in e.get("moves", []):
			m[1] = -float(m[1])
			if m.size() > 3:
				m[3] = 180.0 - float(m[3])
	return out


## A full thrust with the hips at [param x]: front leg bent under him, back leg long.
static func stab(x: float, a: float = 0.0, more: Dictionary = {}) -> Dictionary:
	return mix({"x": x, "h": 23.0, "lean": 25.0, "bow": -3.0, "f": [x + 16, 0], "b": [x - 23, 0], "r": [14, -4 + wrapf(a, -180.0, 180.0) * 0.2], "a": a, "g": 13.0}, more)


## Builds a clip from [param spec]: {id, notes, keys, effects, markers, loop, start}.
func build(spec: Dictionary) -> SFStickClip:
	var clip := SFStickClip.new()
	clip.id = StringName(spec["id"])
	clip.character = spec.get("character", character)
	clip.color = spec.get("color", color)
	_bare = spec.get("bare", false)
	clip.loop = spec.get("loop", false)
	clip.notes = spec.get("notes", "")
	clip.wall_x = spec.get("wall_x", NAN)
	clip.wall_top = -float(spec["wall_top"]) if spec.has("wall_top") else NAN
	spec = _paced(spec)
	for e: Dictionary in spec.get("effects", []):
		clip.effects.append(_effect(e))
	var states: Array = _states(spec)
	var last: int = states[-1]["t"]
	# The figure keeps breathing in its last pose until the effects are over, so a bake never cuts them.
	var over: int = 0
	for e in clip.effects:
		if e.length > 0:
			over = maxi(over, e.frame + e.length - (int(spec.get("ice_fade", ICE_FADE)) if SFStickEffect.simulation_of(e.kind) == &"ice" else 0))
	if over > last and spec.get("tail", true):
		var rest: Dictionary = states[-1].duplicate(true)
		rest["t"] = over
		states.append(rest)
	var frames: PackedInt32Array = _drawing_frames(states)
	for i in frames.size():
		var t: int = frames[i]
		var key := SFStickKey.new()
		key.frame = t
		key.hold = (frames[i + 1] - t) if i + 1 < frames.size() else int(spec.get("end_hold", 4))
		key.pose = _pose_at(states, t, clip.id, spec.get("dig", false))
		if spec.get("left", false):
			_turn_round(key.pose)
		clip.keys.append(key)
	for i in spec.get("effects", []).size():
		if spec["effects"][i].get("ride", false):
			_ride_the_point(clip, clip.effects[i], spec["effects"][i]["air"][1])
	for name: StringName in ([&"body_smear"] if _bare or not spec.get("trail", true) else [&"weapon_trail", &"body_smear"]):
		var e := SFStickEffect.make(name, 0)
		e.length = 0
		clip.effects.append(e)
	var marks: Dictionary = spec.get("markers", {})
	for kind: String in marks:
		for at: int in (marks[kind] if marks[kind] is Array else [marks[kind]]):
			var m := SFMarker.new()
			m.kind = StringName(kind)
			m.frame = mini(at, last)
			clip.markers.append(m)
	return clip


## Keeps [param e], a crystal hanging [param height] over its own place, on the point of the spear as long as it lasts.
static func _ride_the_point(clip: SFStickClip, e: SFStickEffect, height: float) -> void:
	for i in mini(e.length, clip.keys[-1].frame - e.frame) + 1:
		var pose: SFStickPose = SFStickTiming.pose_at(clip, e.frame + i)
		var key := SFStickEffectKey.new()
		key.frame = i
		key.spot = pose.weapon_root() + pose.weapon_direction() * weapon_tip * weapon_size + Vector3(0.0, height, 0.0)
		e.moves.append(key)


## The spec at its "tempo": wind-ups, holds and recoveries take that share of their written time,
## strikes keep theirs (Dawid 2026-12-22: "it's a fast game"). Effects and markers move along.
static func _paced(spec: Dictionary) -> Dictionary:
	var tempo: float = spec.get("tempo", 1.0)
	if is_equal_approx(tempo, 1.0):
		return spec
	var out: Dictionary = spec.duplicate(true)
	var from: Array[int] = []
	var to: Array[int] = []
	for key: Array in out["keys"]:
		var t: int = key[0]
		var span: int = t - (from[-1] if not from.is_empty() else 0)
		var strike: bool = span <= 4 or (key.size() > 2 and key[2] == "snap")
		var now: int = (to[-1] if not to.is_empty() else 0) + (span if strike else maxi(2, roundi(span * tempo)))
		from.append(t)
		to.append(now)
		key[0] = now
	var moved := func(t: int) -> int:
		for i in from.size() - 1:
			if t <= from[i + 1]:
				return roundi(remap(t, from[i], from[i + 1], to[i], to[i + 1]))
		return to[-1] + t - from[-1]
	for e: Dictionary in out.get("effects", []):
		if e.has("len"):
			e["len"] = maxi(2, moved.call(e["f"] + e["len"]) - moved.call(e["f"]))
		e["f"] = moved.call(e["f"])
	var marks: Dictionary = out.get("markers", {})
	for kind: String in marks:
		marks[kind] = (marks[kind] as Array).map(moved) if marks[kind] is Array else moved.call(marks[kind])
	return out


## Every key as a full state (params carried over from the key before).
func _states(spec: Dictionary) -> Array:
	var out: Array = []
	var now: Dictionary = GUARD.duplicate(true)
	var start: Dictionary = spec.get("start", {})
	now.merge(start, true)
	for pair: Array in [["fa", "f"], ["ba", "b"], ["R", "r"]]:
		if start.has(pair[0]):
			now.erase(pair[1])
	if start.has("l") or start.has("L") or start.get("grip", true) == false:
		now["grip"] = false
	for key: Array in spec["keys"]:
		var p: Dictionary = key[1]
		for name: String in p:
			now[name] = p[name]
			match name:
				"f": now.erase("fa")
				"fa": now.erase("f")
				"b": now.erase("ba")
				"ba": now.erase("b")
				"r": now.erase("R")
				"R": now.erase("r")
				"l":
					now.erase("L")
					now["grip"] = false
				"L":
					now.erase("l")
					now["grip"] = false
				"hold":
					now.erase("W")
					now.erase("stuck")
		if p.get("grip", false):
			now.erase("l")
			now.erase("L")
		now["h"] = _held_height(now)
		var chest: Vector2 = _chest(now)
		var hips := Vector2(now["x"], now["h"])
		if now.has("R"):
			now["r"] = [hips.x + now["R"][0] - chest.x, now["R"][1] - chest.y]
			now.erase("R")
		if now.has("L"):
			now["l"] = [hips.x + now["L"][0] - chest.x, now["L"][1] - chest.y]
			now.erase("L")
		if p.has("aim"):
			var hand: Vector2 = chest + _limit(Vector2(now["r"][0], now["r"][1]), arm_reach)
			var to: Vector2 = Vector2(hips.x + p["aim"][0], p["aim"][1]) - hand
			var before: float = out[-1]["a"] if not out.is_empty() else 0.0
			now["a"] = before + wrapf(rad_to_deg(to.angle()) - before, -180.0, 180.0)
			now.erase("aim")
		var state: Dictionary = now.duplicate(true)
		state["t"] = int(key[0])
		state["ease"] = key[2] if key.size() > 2 else "io"
		state["ring"] = p.get("ring", 0.0)
		out.append(state)
	return out


static func _limit(v: Vector2, most: float) -> Vector2:
	return v.limit_length(most)


static func _chest(s: Dictionary) -> Vector2:
	var lean: float = deg_to_rad(s["lean"])
	return Vector2(s["x"], s["h"]) + Vector2(sin(lean), cos(lean)) * torso


## Hips low enough for both planted feet to stay where they are.
static func _held_height(s: Dictionary) -> float:
	var h: float = s["h"]
	for name: String in ["f", "b"]:
		if s.has(name):
			var dx: float = absf(float(s[name][0]) - float(s["x"]))
			h = minf(h, float(s[name][1]) + sqrt(maxf(leg_reach * leg_reach - dx * dx, 16.0)))
	return h


static func _eased(u: float, ease: String) -> float:
	match ease:
		"in", "down": return u * u
		"out", "up": return 1.0 - (1.0 - u) * (1.0 - u)
		"lin": return u
		"snap": return u * u * u * 0.4 + u * 0.6
	return u * u * (3.0 - 2.0 * u)


## The frames that get a drawing: ones in strikes, twos in movement, fours in holds.
static func _drawing_frames(states: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in states.size() - 1:
		var a: Dictionary = states[i]
		var b: Dictionary = states[i + 1]
		var span: int = b["t"] - a["t"]
		var moves: float = Vector2(b["x"] - a["x"], b["h"] - a["h"]).length() + absf(b["a"] - a["a"]) * 0.4 \
			+ Vector2(b["r"][0] - a["r"][0], b["r"][1] - a["r"][1]).length() + absf(b["yaw"] - a["yaw"]) * 0.2 + absf(b["flip"] - a["flip"]) * 0.2
		var step: int = 2
		if span <= 5 or b["ease"] == "snap" or moves / maxf(span, 1.0) > 4.0:
			step = 1
		elif moves < 4.0 and a["ring"] == 0.0:
			step = 4
		var t: int = a["t"]
		while t < b["t"]:
			out.append(t)
			t += step
	out.append(states[-1]["t"])
	return out


func _pose_at(states: Array, t: int, id: StringName, dig: bool) -> SFStickPose:
	var i: int = 0
	while i < states.size() - 2 and states[i + 1]["t"] <= t:
		i += 1
	var a: Dictionary = states[i]
	var b: Dictionary = states[mini(i + 1, states.size() - 1)]
	var u: float = clampf(float(t - a["t"]) / maxf(1.0, b["t"] - a["t"]), 0.0, 1.0)
	var ease: String = b["ease"]
	var w: float = _eased(u, ease)
	var s: Dictionary = {}
	for name in NUMBERS:
		s[name] = lerpf(a[name], b[name], w)
	if ease == "up" or ease == "down":
		s["x"] = lerpf(a["x"], b["x"], u)
	s["lean"] += BREATH_DEGREES * sin(t * BREATH_SPEED)
	for k in i + 1:
		var since: float = t - states[k]["t"]
		if states[k]["ring"] != 0.0 and (k == i or states[k + 1]["ring"] == 0.0):
			s["a"] += states[k]["ring"] * exp(-since / RING_DECAY) * sin(since * RING_SPEED)

	# Feet first: the hips never pull a planted foot off its place.
	var planted: Array[bool] = [false, false]
	var feet: Array[Vector2] = []
	for side in 2:
		var world: String = "fb"[side]
		var body: String = world + "a"
		var hips := Vector2(s["x"], s["h"])
		var from: Vector2 = Vector2(a[world][0], a[world][1]) if a.has(world) else hips + Vector2(a[body][0], -a[body][1])
		var to: Vector2 = Vector2(b[world][0], b[world][1]) if b.has(world) else hips + Vector2(b[body][0], -b[body][1])
		var at: Vector2 = from.lerp(to, w)
		if a.has(world) and b.has(world):
			if absf(to.x - from.x) > 2.0 and from.y < 0.5 and to.y < 0.5:
				at.y += minf(absf(to.x - from.x) * STEP_LIFT, STEP_LIFT_MAX) * sin(PI * w)
			var dx: float = absf(at.x - s["x"])
			s["h"] = minf(s["h"], at.y + sqrt(maxf(leg_reach * leg_reach - dx * dx, 16.0)))
		planted[side] = a.has(world) and b.has(world) and at.y < 0.05
		feet.append(at)

	var hips := Vector2(s["x"], s["h"])
	var chest: Vector2 = _chest(s)
	var neck: float = deg_to_rad(s["lean"] * 0.45 + 12.0 + s["head"])
	var head: Vector2 = chest + Vector2(sin(neck), cos(neck)) * neck_length
	var ra := Vector2(a["r"][0], a["r"][1])
	var rb := Vector2(b["r"][0], b["r"][1])
	var hand_r: Vector2 = chest + _limit(ra.lerp(rb, w), arm_reach)
	var dir := Vector2.from_angle(deg_to_rad(s["a"]))
	var on_shaft: Vector2 = _shaft_grip(chest, hand_r, dir, s["g"])
	var la: Vector2 = on_shaft if a["grip"] else chest + _limit(Vector2(a["l"][0], a["l"][1]), arm_reach)
	var lb: Vector2 = on_shaft if b["grip"] else chest + _limit(Vector2(b["l"][0], b["l"][1]), arm_reach)
	var hand_l: Vector2 = la.lerp(lb, w)

	var pose := SFStickPose.new()
	var pts := PackedVector3Array()
	pts.resize(SFStickRig.COUNT)
	pts[0] = _p(head, 0.0)
	pts[1] = _p(chest, 0.0)
	pts[2] = _p(hips, 0.0)
	var arm_l: Array[Vector2] = _limb(chest, hand_l, upper_arm, forearm, -1.0)
	var arm_r: Array[Vector2] = _limb(chest, hand_r, upper_arm, forearm, -1.0)
	var leg_f: Array[Vector2] = _limb(hips, feet[0], thigh, shin, 1.0)
	var leg_b: Array[Vector2] = _limb(hips, feet[1], thigh, shin, 1.0)
	pts[3] = _p(arm_l[0], -DEPTH)
	pts[4] = _p(arm_l[1], -DEPTH)
	pts[5] = _p(arm_r[0], DEPTH)
	pts[6] = _p(arm_r[1], DEPTH)
	pts[7] = _p(leg_f[0], -DEPTH)
	pts[8] = _p(leg_f[1], -DEPTH)
	pts[9] = _p(leg_b[0], DEPTH)
	pts[10] = _p(leg_b[1], DEPTH)

	# Limbs out of the plane: the knees go out over the feet, the elbows out and down.
	if s["wide"] > 0.01:
		_limb_out(pts, 2, 7, _p(feet[0], -DEPTH - s["wide"]), thigh, shin, Vector3(1.0, 0.0, -s["wide"] / WIDE_KNEES))
		_limb_out(pts, 2, 9, _p(feet[1], DEPTH + s["wide"]), thigh, shin, Vector3(1.0, 0.0, s["wide"] / WIDE_KNEES))
	if absf(s["lz"]) > 0.01:
		_limb_out(pts, 1, 3, _p(hand_l, -DEPTH + s["lz"]), upper_arm, forearm, Vector3(-0.2, 0.6, -1.0))
	if absf(s["rz"]) > 0.01:
		_limb_out(pts, 1, 5, _p(hand_r, DEPTH + s["rz"]), upper_arm, forearm, Vector3(-0.2, 0.6, 1.0))

	pose.weapon = weapon
	pose.weapon_size = weapon_size
	pose.weapon_hand = 6
	var tilt: float = deg_to_rad(s["tilt"])
	var dir3 := Vector3(dir.x * cos(tilt), -dir.y * cos(tilt), sin(tilt))
	var turn_all := Basis(Vector3.UP, deg_to_rad(-s["yaw"])) * Basis(Vector3.BACK, deg_to_rad(s["flip"]))
	if absf(s["yaw"]) > 0.01 or absf(s["flip"]) > 0.01:
		for k in pts.size():
			pts[k] = pts[2] + turn_all * (pts[k] - pts[2])
		dir3 = turn_all * dir3
		# Planted feet stay on the ground while the body turns over them.
		for k in [8, 10]:
			if planted[0 if k == 8 else 1] and absf(s["flip"]) < 0.01:
				pts[k].y = minf(pts[k].y, 0.0)
	if a.has("stuck") or b.has("stuck"):
		dir3 = _on_stage(a).slerp(_on_stage(b), w)
	var roll: float = deg_to_rad(s["roll"])
	var rolled: bool = absf(sin(roll)) > 0.01 or cos(roll) < 0.0
	if rolled:
		var about := Basis(dir3.normalized(), roll)
		for k in pts.size():
			pts[k] = pts[6] + about * (pts[k] - pts[6])
	pose.points = pts
	pose.set_weapon_direction(dir3)
	pose.weapon_free = pts[6]
	if a.has("W") or b.has("W"):
		var hand := Vector2(pts[6].x, -pts[6].y)
		var wa: Vector2 = Vector2(a["W"][0], a["W"][1]) if a.has("W") else hand
		var wb: Vector2 = Vector2(b["W"][0], b["W"][1]) if b.has("W") else hand
		pose.weapon_hand = -1
		pose.weapon_free = _p(wa.lerp(wb, w), DEPTH)
	pose.both_hands = false
	var facing: float = cos(deg_to_rad(s["yaw"]))
	pose.turn = absf(sin(deg_to_rad(s["yaw"]))) * 0.9
	pose.gaze = facing * lerpf(a.get("gaze", 1.0), b.get("gaze", 1.0), w)
	pose.mirror_feet = facing < 0.0
	# The drawing bows to one side of the screen: turned round, the same back bows to the other.
	pose.bend = s["bow"] * facing
	pose.weapon_layer = (5.5 if facing >= -0.05 else -1.0) if is_nan(b["wl"]) else b["wl"]
	if rolled:
		pose.bend = s["bow"] * facing * cos(roll)
		if is_nan(b["wl"]) and pts[1].z > pts[6].z:
			pose.weapon_layer = -1.0
	pose.airborne = a.has("fa") and b.has("fa") or (feet[0].y > 3.0 and feet[1].y > 3.0)
	var pins := PackedInt32Array()
	if planted[0] and absf(s["yaw"]) < 0.01:
		pins.append(8)
	if planted[1] and absf(s["yaw"]) < 0.01:
		pins.append(10)
	pose.pinned = pins
	if _bare:
		pose.weapon = SFStickPose.Weapon.NONE
		pose.weapon_hand = -1
	if a["grip"] and b["grip"] and pose.weapon_hand == 6:
		pose.both_hands = true
		pose.grip_socket = (pts[4] - pts[6]).dot(dir3) / weapon_size
		var off: float = hand_l.distance_to(arm_l[1])
		if off > 1.5:
			warnings.append("%s @%d: left hand %.1f px off the shaft" % [id, t, off])
	_check(pose, pts, dir3, id, t, dig)
	return pose


## Sets the two points from [param first] on of a limb from point [param root] of [param pts] to [param to], its joint
## bent towards [param side].
static func _limb_out(pts: PackedVector3Array, root: int, first: int, to: Vector3, upper: float, lower: float, side: Vector3) -> void:
	var from: Vector3 = pts[root]
	var line: Vector3 = (to - from).limit_length(upper + lower - 0.4)
	var far: float = maxf(line.length(), 0.1)
	var along: Vector3 = line / far
	var part: float = (upper * upper - lower * lower + far * far) / (2.0 * far)
	var out: Vector3 = (side - along * side.dot(along)).normalized()
	pts[first] = from + along * part + out * sqrt(maxf(upper * upper - part * part, 0.0))
	pts[first + 1] = from + line


## Which way the spear of state [param s] points on the stage.
static func _on_stage(s: Dictionary) -> Vector3:
	if s.has("stuck"):
		var angle: float = deg_to_rad(s["stuck"])
		var tilt: float = deg_to_rad(s.get("tilt", 0.0))
		return Vector3(cos(angle) * cos(tilt), -sin(angle) * cos(tilt), sin(tilt))
	var a: float = deg_to_rad(s["a"])
	return Basis(Vector3.UP, deg_to_rad(-s["yaw"])) * Basis(Vector3.BACK, deg_to_rad(s["flip"])) * Vector3(cos(a), -sin(a), 0.0)


## Turns a finished pose half round the vertical axis: it faces left, the right hand is the far one.
static func _turn_round(pose: SFStickPose) -> void:
	var dir: Vector3 = pose.weapon_direction()
	var pts: PackedVector3Array = pose.points
	for i in pts.size():
		pts[i] = Vector3(-pts[i].x, pts[i].y, -pts[i].z)
	pose.points = pts
	pose.set_weapon_direction(Vector3(-dir.x, dir.y, -dir.z))
	pose.weapon_free = Vector3(-pose.weapon_free.x, pose.weapon_free.y, -pose.weapon_free.z)
	pose.gaze = -pose.gaze
	pose.bend = -pose.bend
	pose.mirror_feet = not pose.mirror_feet
	# On the far side now: behind the body and the near arm, in front of the far leg and arm.
	pose.weapon_layer = LEFT_WEAPON_LAYER if pose.weapon_layer > 3.0 else 5.5


func _check(pose: SFStickPose, pts: PackedVector3Array, dir3: Vector3, id: StringName, t: int, dig: bool) -> void:
	for end: float in ([] if _bare else [weapon_tip, weapon_butt]):
		var y: float = (pose.weapon_root() + dir3 * end * weapon_size).y
		if y > (14.0 if dig else 3.5):
			warnings.append("%s @%d: spear %s %.0f px under the ground" % [id, t, "tip" if end > 0.0 else "butt", y])
	for k in [0, 2, 4, 6, 7, 9]:
		if pts[k].y > 1.5:
			warnings.append("%s @%d: %s %.0f px under the ground" % [id, t, SFStickRig.NAMES[k], pts[k].y])


## Where the left hand holds the shaft: as near [param socket] as its arm reaches (it slides).
static func _shaft_grip(chest: Vector2, root: Vector2, dir: Vector2, socket: float) -> Vector2:
	var want: float = socket * weapon_size
	var best: Vector2 = root + dir * want
	if best.distance_to(chest) <= arm_reach:
		return best
	var along: float = (chest - root).dot(dir)
	var off: float = (chest - root - dir * along).length()
	if off >= arm_reach:
		return root + dir * along
	var half: float = sqrt(arm_reach * arm_reach - off * off)
	return root + dir * clampf(want, along - half, along + half)


## [middle joint, end] of a two-bone limb; [param side] 1 bends like a knee, -1 like an elbow.
static func _limb(root: Vector2, end: Vector2, a: float, b: float, side: float) -> Array[Vector2]:
	var to: Vector2 = end - root
	var d: float = clampf(to.length(), absf(a - b) + 0.5, a + b - 0.05)
	var dir: Vector2 = to.normalized() if to.length() > 1e-4 else Vector2.DOWN
	var x: float = (a * a - b * b + d * d) / (2.0 * d)
	var h: float = sqrt(maxf(a * a - x * x, 0.0))
	return [root + dir * x + Vector2(-dir.y, dir.x) * h * side, root + dir * d]


## Body space (y up) to clip space (y down).
static func _p(v: Vector2, z: float) -> Vector3:
	return Vector3(v.x, -v.y, z)


## An effect from {k: kind, f: frame, ...}: at (anchor point) or spot [x, height], len, size, reach,
## amount, angle (fixed, degrees up), seed, color, s: {settings of the simulation}.
static func _effect(d: Dictionary) -> SFStickEffect:
	var e := SFStickEffect.make(StringName(d["k"]), int(d["f"]))
	e.anchor = d.get("at", e.anchor)
	e.length = d.get("len", e.length)
	e.size = d.get("size", 1.0)
	e.reach = d.get("reach", 1.0)
	e.amount = d.get("amount", 1.0)
	e.rng_seed = d.get("seed", 1)
	if d.has("spot"):
		e.origin = SFStickEffect.Origin.SPOT
		e.spot = Vector3(d["spot"][0], -float(d["spot"][1]), 0.0)
	var settings: Resource = e.get_settings()
	if settings is SFIceSettings:
		for name: String in ICE_PACE:
			settings.set(name, ICE_PACE[name])
		e.length = SFStickParticles.length_ticks(e)
	elif settings is SFLightningSettings:
		for name: String in STRIKE_PACE:
			settings.set(name, STRIKE_PACE[name])
		e.length = SFStickParticles.length_ticks(e)
	if d.has("s"):
		for name: String in d["s"]:
			settings.set(name, d["s"][name])
		# Changed timings change how long the simulation runs.
		e.length = SFStickParticles.length_ticks(e)
	if d.has("to"):
		# Where it should come up: ice and strikes start some way ahead of their own source.
		e.origin = SFStickEffect.Origin.SPOT
		e.spot = Vector3(float(d["to"][0]) - _ahead(e) * cos(deg_to_rad(d.get("turn", 0.0))), -float(d["to"][1]), 0.0)
	if d.has("turn"):
		e.aim = SFStickEffect.Aim.FIXED
		e.turn = d["turn"]
	if d.has("from"):
		# A lance grows where the spear points instead of high over the head.
		var ppm: float = SFStickParticles.pixels_per_metre(e)
		e.origin = SFStickEffect.Origin.SPOT
		e.spot = Vector3(float(d["from"][0]) - LANCE_AHEAD * ppm, 0.0, 0.0)
		settings.set("lance_height", maxf(0.6, float(d["from"][1]) / ppm))
	if d.has("air"):
		# A hanging crystal round [x, height]; its pieces fall to the stage.
		e.origin = SFStickEffect.Origin.SPOT
		e.spot = Vector3(float(d["air"][0]), 0.0, 0.0)
		settings.set("air_height", float(d["air"][1]) / (SFStickParticles.pixels_per_metre(e) * (settings as SFIceSettings).world_scale))
	if d.has("angle"):
		e.aim = SFStickEffect.Aim.FIXED
		e.angle = -float(d["angle"])
	if d.has("color"):
		e.color = Color(d["color"])
	for m: Array in d.get("moves", []):
		var key := SFStickEffectKey.new()
		key.frame = m[0]
		key.spot = Vector3(m[1], -float(m[2]), 0.0)
		key.angle = -float(m[3]) if m.size() > 3 else 0.0
		e.moves.append(key)
	return e


## How far ahead of its source (stick pixels) effect [param e] first comes up.
static func _ahead(e: SFStickEffect) -> float:
	var ice := e.settings as SFIceSettings
	if ice != null:
		var metres: Dictionary = {SFIceSettings.Attack.WAVE: 1.0, SFIceSettings.Attack.WALL: 4.6, SFIceSettings.Attack.RAIN: 2.0}
		return float(metres.get(ice.attack, 0.0)) * ice.reach * e.reach * SFStickParticles.pixels_per_metre(e)
	return float((SFStickEffect.KINDS[e.kind][7] as Dictionary).get(&"ahead", 0.0)) * e.size * e.reach
