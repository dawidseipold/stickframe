class_name SFBodyStabiliseTool
extends RefCounted
## The MuJoCo stabiliser on the real body (#54, docs/PHYSICS.md §4) in the Pose workspace: runs
## the clip through [SFBodyStabiliser] (the keyed upper body with the physics layer on top, one
## pose per 60 Hz tick), shows the balanced poses instead of the keys while it is on, marks the
## steps it takes on the timeline (step_left / step_right, landing spot = the marker's position, so
## "Key the step" works on them) and bakes the result into keys. Kept out of the workspace so the
## workspace only forwards to it. On per clip for the session; baking makes it permanent.

## The workspace (SFPoseWorkspace) it works for.
var ws: Object
var enabled: bool = false
var note: String = ""
var frames: Array[SFPose] = []
var _dirty: bool = true
var _clip: SFAnimation


func _init(p_ws: Object) -> void:
	ws = p_ws


static func is_available() -> bool:
	return ClassDB.class_exists(&"SFMujocoBalance")


## Ticks per second of the simulation.
func _rate() -> int:
	var statics: SFPoseStatics = ws._statics
	return statics.tuning.ticks_per_second if statics != null else 60


## The clip changed: simulate again the next time a frame is shown.
func mark_dirty() -> void:
	_dirty = true


func is_on() -> bool:
	return enabled and _clip != null and _clip == ws._clip


## Switches it on (simulates the clip now) or off.
func set_enabled(on: bool) -> void:
	enabled = on
	_clip = ws._clip if on else null
	_dirty = true
	frames = []
	note = ""
	if on:
		run()


## The balanced pose for clip frame [param at] while on, else null.
func pose_at(at: float) -> SFPose:
	if not is_on():
		return null
	if _dirty:
		run()
	if frames.is_empty():
		return null
	var clip: SFAnimation = ws._clip
	var t: int = clampi(roundi(at * _rate() / float(clip.authoring_rate)), 0, frames.size() - 1)
	return frames[t]


## Simulates the whole clip on the body again and writes its steps as markers.
func run() -> void:
	_dirty = false
	frames = []
	var clip: SFAnimation = ws._clip
	var rig: SFPoseRig = ws._rig
	var statics: SFPoseStatics = ws._statics
	if clip == null or rig == null or statics == null or clip.keys.is_empty():
		note = "Nothing to balance: the clip has no keys."
		return
	if not is_available():
		note = "MuJoCo is not available."
		return
	var snap: Array = rig._snapshot()
	var length: int = SFClipTiming.get_length_frames(clip)
	var rate: int = _rate()
	var ticks: int = maxi(ceili(length * rate / float(clip.authoring_rate)), 1) + 1
	var keyed: Array[SFPose] = []
	for t in ticks:
		keyed.append(ws._keyed_with_physics(minf(t * float(clip.authoring_rate) / rate, float(length))))
	var body := SFBodyStabiliser.new(rig, statics)
	if not body.is_ready():
		note = body.get_last_error()
		rig._restore(snap)
		return
	var out: Dictionary = body.stabilise(keyed, rig)
	rig._restore(snap)
	frames.assign(out[&"poses"])
	var run_result: SFStabiliser.Run = out[&"run"]
	var steps: Array = out[&"steps"]
	_mark_steps(steps, clip, rate, statics.tuning.step_duration)
	note = _text(run_result, steps, clip, rate, bool(out[&"fell"]))


## The steps as step markers (replacing earlier ones): on the frame the foot lifts, ending when it
## lands, with the landing spot. The anticipation step (planned) sits on frame 0: key it before the
## move.
func _mark_steps(steps: Array, clip: SFAnimation, rate: int, duration: float) -> void:
	var kept: Array[SFMarker] = []
	for m in clip.markers:
		if m != null and not ws.STEP_MARKERS.has(m.kind):
			kept.append(m)
	clip.markers = kept
	for s: Dictionary in steps:
		if not s.has("to"):
			continue
		var marker := SFMarker.new()
		marker.kind = ws.STEP_MARKERS[0] if s.side == "l" else ws.STEP_MARKERS[1]
		var start: float = float(s.tick) * clip.authoring_rate / float(rate)
		marker.frame = floori(start)
		marker.end_frame = maxi(ceili(start + duration * clip.authoring_rate), marker.frame + 1)
		var to: Vector3 = s.to
		marker.position = Vector3(to.x, 0.0, to.z)
		clip.markers.append(marker)


func _text(r: SFStabiliser.Run, steps: Array, clip: SFAnimation, rate: int, fell: bool) -> String:
	if r == null:
		return "The body did not run."
	var parts: PackedStringArray = []
	for s: Dictionary in steps:
		var f: int = floori(float(s.tick) * clip.authoring_rate / float(rate))
		var foot: String = "left" if s.side == "l" else "right"
		parts.append(("%s foot forward before the move" % foot) if bool(s.get("planned", false)) else ("%s foot on frame %d" % [foot, f]))
	var text: String = "Balanced without a step." if parts.is_empty() else "Steps: %s (marked on the timeline)." % ", ".join(parts)
	if fell:
		text += " The body falls: the keys load it more than its legs can catch."
	var peak: float = 0.0
	var peak_group: StringName = &""
	for e: Dictionary in r.efforts:
		for g: StringName in e:
			if float(e[g]) > peak:
				peak = float(e[g])
				peak_group = g
	if peak_group != &"":
		text += " Highest effort: %s %d %%." % [String(peak_group), roundi(peak * 100.0)]
	return text


## Writes the balanced poses into keys: every frame of the clip ([param all], which also switches
## the stabiliser off), or the playhead's frame only. Returns how many keys were written.
func bake(all: bool) -> int:
	if not is_on():
		return 0
	if _dirty:
		run()
	if frames.is_empty():
		return 0
	var clip: SFAnimation = ws._clip
	var list: Array[int] = []
	if all:
		for f in SFClipTiming.get_length_frames(clip) + 1:
			list.append(f)
	else:
		list.append(ws._timeline.frame)
	var count: int = 0
	for f in list:
		var pose: SFPose = pose_at(float(f))
		if pose == null:
			continue
		var key: SFKey = clip.key_at(f)
		if key == null:
			key = SFKey.new()
			key.frame = f
			clip.add_key(key)
		key.pose = pose.duplicate(true) as SFPose
		key.hold = 1
		key.pose_lost = false
		count += 1
	if all:
		set_enabled(false)
	return count
