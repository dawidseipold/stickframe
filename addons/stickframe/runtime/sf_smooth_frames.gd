@tool
class_name SFSmoothFrames
extends Resource
## Optional smooth inbetween frames of a baked move (issue #138): the same motion without the held
## drawings, rendered [member steps_per_tick] times per gameplay tick (2 = 120 frames a second), in
## their own sheet so a game that doesn't use them never loads it.
##
## The stepped frames of [SFGameAnimation] stay the default and keep the anime timing; a game may
## show these instead when the player picks smooth motion at a high frame rate (Dawid 2026-12-20).
## Ticks, events and root motion are the animation's: frame i is shown from tick
## i / [member steps_per_tick] for 1 / [member steps_per_tick] of a tick. Smears are drawn as in the
## stepped frames, measured by the same speeds.

## Frames per gameplay tick (1 = 60/s, 2 = 120/s).
@export var steps_per_tick: int = 2
@export var sheet: Texture2D
## Region of each facing-right frame in [member sheet]; frame count = length in ticks ×
## [member steps_per_tick].
@export var frame_rects: Array[Rect2i] = []
## Facing-left frames (same count). Empty falls back to the right frames.
@export var frame_rects_left: Array[Rect2i] = []
## Pixel of each frame on the fighter's origin (the stepped origin of that tick, so root motion is
## shared with the stepped frames).
@export var pivots: PackedVector2Array = PackedVector2Array()
@export var pivots_left: PackedVector2Array = PackedVector2Array()
## Item points per frame, as [member SFGameAnimation.item_points].
@export var item_points: Array[Dictionary] = []
@export var item_points_left: Array[Dictionary] = []


func get_frame_count() -> int:
	return frame_rects.size()


## Frames per second at the game's 60 ticks.
func get_rate() -> int:
	return steps_per_tick * SFClock.TICKS_PER_SECOND


## The frame shown at [param tick] of one pass plus [param fraction] (0-1) of the way to the next
## tick (the render's physics interpolation fraction). Clamped to the frames there are.
func get_frame_at(tick: int, fraction: float = 0.0) -> int:
	var steps: int = maxi(steps_per_tick, 1)
	var sub: int = clampi(floori(clampf(fraction, 0.0, 1.0) * steps), 0, steps - 1)
	return clampi(tick * steps + sub, 0, maxi(get_frame_count() - 1, 0))


func get_frame_rect(frame: int, facing: SFGameAnimation.Facing = SFGameAnimation.Facing.RIGHT) -> Rect2i:
	var rects: Array[Rect2i] = frame_rects_left if facing == SFGameAnimation.Facing.LEFT and not frame_rects_left.is_empty() else frame_rects
	return rects[frame] if frame >= 0 and frame < rects.size() else Rect2i()


func get_pivot(frame: int, facing: SFGameAnimation.Facing = SFGameAnimation.Facing.RIGHT) -> Vector2:
	var points: PackedVector2Array = pivots_left if facing == SFGameAnimation.Facing.LEFT and not pivots_left.is_empty() else pivots
	if frame >= 0 and frame < points.size():
		return points[frame]
	return Vector2(get_frame_rect(frame, facing).size) / 2.0


func has_left_frames() -> bool:
	return not frame_rects_left.is_empty()
