@tool
class_name SFClipTiming
extends RefCounted
## Where a clip is at a given frame (docs/ANIMATION_SYSTEM.md "Time model", docs/DATA_FORMATS.md §4).
##
## Keys sit on frames of the clip's authoring rate. A key's [member SFKey.hold] says how often a new
## drawing comes from that key to the next one: on 1s every frame, on 2s every second frame, on 3s
## every third. The last key stays on screen for its hold, which ends the clip. Game time is ticks
## at 60/s; milliseconds are only shown, never typed.
##
## Spacing between keys follows each key's inbetween modes ([SFEasing], #96); the spacing charts
## (#15) will add custom curves.
## In the air the body keeps its momentum: see [SFFlight]. On the ground a foot that changes place
## between two keys lifts and steps: see [SFFootStep].


## Game tick of authoring [param frame] at [param rate] drawings per second. Rounds the position,
## not each duration, so rounding errors never add up over a clip.
static func frame_to_tick(frame: float, rate: int) -> int:
	return roundi(frame * SFClock.TICKS_PER_SECOND / maxf(rate, 1))


## Authoring frame (with a fraction) at game [param tick].
static func tick_to_frame(tick: float, rate: int) -> float:
	return tick * maxf(rate, 1) / SFClock.TICKS_PER_SECOND


## Frames from the start to the end of the last key's hold (0 without keys).
static func get_length_frames(anim: SFAnimation) -> int:
	var last: SFKey = _last_key(anim)
	return last.frame + maxi(last.hold, 1) if last != null else 0


static func get_length_ticks(anim: SFAnimation) -> int:
	return frame_to_tick(get_length_frames(anim), anim.authoring_rate)


## The key at or before [param frame] ("a"), the next one ("b", null after the last key) and how far
## between them [param frame] is ("t", 0..1). "a" is null before the first key.
static func get_segment(anim: SFAnimation, frame: float) -> Dictionary:
	var a: SFKey = null
	var b: SFKey = null
	for key in anim.keys:
		if key == null or key.pose == null:
			continue
		if key.frame <= frame:
			a = key
		else:
			b = key
			break
	var t: float = 0.0
	if a != null and b != null:
		t = (frame - a.frame) / float(maxi(b.frame - a.frame, 1))
	return {&"a": a, &"b": b, &"t": t}


## The frame whose drawing is on screen at [param frame]: on 2s the odd frames show the drawing of
## the even one before them. Keys always show themselves.
static func get_drawn_frame(anim: SFAnimation, frame: int) -> int:
	var seg: Dictionary = get_segment(anim, frame)
	var a: SFKey = seg[&"a"]
	if a == null:
		return frame
	var hold: int = maxi(a.hold, 1)
	return a.frame + ((frame - a.frame) / hold) * hold


## The pose at [param frame]. [param stepped] = what the viewer sees (held drawings);
## false = the smooth motion between keys (used for physics readouts, where steps would be
## infinite accelerations). [param skeleton] (optional) blends orientations in the body, see
## [SFPoseBlend]. Null when the clip has no keys.
## In a flight ([SFFlight]) the body follows the arc of its mode; [param point_of] is the point
## that flies ((SFPose) -> Vector3, the centre of mass in the editor; the root without it) and
## [param gravity] the game gravity in m/s² (default: [method SFFlight.default_gravity]).
## Steps between keys on the ground ([SFFootStep]): [param feet_of] says which feet of a key are on
## the ground ((SFPose) -> Dictionary, foot → ankle position; without it, pinned feet) and
## [param steps] tunes the arcs (default: [method SFFootStep.default_settings]).
static func sample(anim: SFAnimation, frame: float, stepped: bool = true, skeleton: Skeleton3D = null,
		point_of: Callable = Callable(), gravity: float = -1.0, feet_of: Callable = Callable(),
		steps: SFStepSettings = null) -> SFPose:
	var pose: SFPose = _sample_keys(anim, frame, stepped, skeleton, feet_of, steps)
	if pose == null:
		return null
	var at: float = float(get_drawn_frame(anim, floori(frame))) if stepped else frame
	var flight: Dictionary = SFFlight.flight_at(anim, at)
	if flight.is_empty():
		return pose
	var solution: Dictionary = SFFlight.solve(anim, flight, point_of, gravity)
	return SFFlight.place(pose, anim, at, solution, point_of)


static func _sample_keys(anim: SFAnimation, frame: float, stepped: bool, skeleton: Skeleton3D,
		feet_of: Callable = Callable(), steps: SFStepSettings = null) -> SFPose:
	var at: float = float(get_drawn_frame(anim, floori(frame))) if stepped else frame
	var seg: Dictionary = get_segment(anim, at)
	var a: SFKey = seg[&"a"]
	var b: SFKey = seg[&"b"]
	if a == null:
		var first: SFKey = _first_key(anim)
		return first.pose.duplicate(true) as SFPose if first != null else null
	if b == null:
		return a.pose.duplicate(true) as SFPose
	# A walk or run fills the way (#105): its proposed drawings play instead of the inbetweens.
	var travel: SFTravel = anim.find_travel(a.id)
	if travel != null and travel.is_current(a, b):
		return _sample_travel(travel, a, b, at, skeleton)
	# Inbetween modes per body part (#96). TODO(#15): custom spacing curves bend t here too.
	var t: float = seg[&"t"]
	var pose: SFPose = SFPoseBlend.blend(a.pose, b.pose, t, skeleton, SFEasing.part_times(a, t, b.frame - a.frame), a.release_at, a.catch_at)
	if t > 0.0 and t < 1.0:
		SFFootStep.apply(pose, SFFootStep.plan(a, b, anim.authoring_rate, feet_of, steps), t, a, steps)
	return pose


## The pose at [param at] inside a travel: its drawing on whole frames, a blend of the two drawings
## around it between frames.
static func _sample_travel(travel: SFTravel, a: SFKey, b: SFKey, at: float, skeleton: Skeleton3D) -> SFPose:
	var local: float = clampf(at - a.frame, 0.0, float(b.frame - a.frame))
	var i: int = mini(floori(local), b.frame - a.frame - 1)
	var f: float = local - i
	var from: SFPose = a.pose if i == 0 else travel.proposed[i - 1].pose
	if f < 1e-4:
		return from.duplicate(true) as SFPose
	var to: SFPose = b.pose if i + 1 >= b.frame - a.frame else travel.proposed[i].pose
	return SFPoseBlend.blend(from, to, f, skeleton)


static func _first_key(anim: SFAnimation) -> SFKey:
	for key in anim.keys:
		if key != null and key.pose != null:
			return key
	return null


static func _last_key(anim: SFAnimation) -> SFKey:
	for i in range(anim.keys.size() - 1, -1, -1):
		var key: SFKey = anim.keys[i]
		if key != null and key.pose != null:
			return key
	return null
