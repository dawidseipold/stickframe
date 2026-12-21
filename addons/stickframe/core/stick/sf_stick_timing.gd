@tool
class_name SFStickTiming
extends RefCounted
## How a stick clip plays (#228): the drawing shown at a frame or a game tick.
## A key shows its pose for its hold; after that, until the next key, the bones turn towards the
## next pose (eased in and out). A clip of keys that hold until the next one (the v44 import) never
## inbetweens, so it plays exactly like the prototype.

const TICKS_PER_SECOND: int = 60


## The pose at [param frame] (may be fractional for smooth previews). Null for a clip without keys.
static func pose_at(clip: SFStickClip, frame: float) -> SFStickPose:
	if clip == null or clip.keys.is_empty():
		return null
	var i: int = clip.key_before(floori(frame))
	if i < 0:
		return clip.keys[0].pose
	var key: SFStickKey = clip.keys[i]
	var held_until: int = key.frame + maxi(key.hold, 1)
	if frame < held_until or i == clip.keys.size() - 1:
		return key.pose
	var next: SFStickKey = clip.keys[i + 1]
	var span: float = float(next.frame - held_until) + 1.0
	if span <= 1.0:
		return key.pose
	# The first inbetween is already a step on the way; the next key's frame is the full step.
	var t: float = (floorf(frame) - float(held_until) + 1.0) / span
	return SFStickRig.blend(key.pose, next.pose, ease_in_out(clampf(t, 0.0, 1.0)))


## The drawing shown at game tick [param tick] (60 a second).
static func pose_at_tick(clip: SFStickClip, tick: int) -> SFStickPose:
	return pose_at(clip, floorf(tick * float(clip.rate) / TICKS_PER_SECOND))


static func length_ticks(clip: SFStickClip) -> int:
	return ceili(clip.get_length_frames() * float(TICKS_PER_SECOND) / clip.rate)


static func ease_in_out(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)
