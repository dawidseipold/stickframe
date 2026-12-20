@tool
class_name SFGameAnimation
extends SFVersionedResource
## A baked move the game plays (docs/DATA_FORMATS.md §3). Written by the sprite bake (#25).
##
## One authored animation serves both facings: facing left is the same 3D motion with the
## character turned 180° and seen from the other side (Dawid, 2026-12-15). The bake renders it
## twice, so each facing has its own frames (draw order of the sword through the head and limbs
## differs, it is not a flipped sprite) while ticks and events are shared. Pixel values are in
## sheet pixels; positions in events and root motion are in facing space (+X = forward).

enum Facing { RIGHT, LEFT }

@export var id: StringName
@export var sheet: Texture2D
## Region of each facing-right frame in [member sheet].
@export var frame_rects: Array[Rect2i] = []
## Region of each facing-left frame (same frame count). Empty falls back to the right frames.
@export var frame_rects_left: Array[Rect2i] = []
## Ticks each frame stays on screen (stepped playback).
@export var frame_ticks: PackedInt32Array = PackedInt32Array()
## Pixel in each facing-right frame that sits on the fighter's origin (between the feet).
@export var pivots: PackedVector2Array = PackedVector2Array()
@export var pivots_left: PackedVector2Array = PackedVector2Array()
## Per facing-right frame: item point name → pixel of the frame, "<Hand>/tip", "<Hand>/grip",
## "<Hand>/grip_2", "<Hand>/sweet_spot" (filled by the bake, #25).
@export var item_points: Array[Dictionary] = []
@export var item_points_left: Array[Dictionary] = []
@export var events: Array[SFGameEvent] = []
## Character and animation variables read by "$name" payload values (docs/EVENTS.md §3).
## The game can override them per fighter ([member SFSpritePlayer.variable_overrides]).
@export var variables: Dictionary[StringName, Variant] = {}
## First frame of the loop, or -1 when the animation plays once and holds its last frame.
@export var loop_from_frame: int = -1
## Root motion per tick, metres, in facing space (+X = forward): how far the point between the feet
## moves on that tick (Y stays 0, up and down are in the drawing). On a loop, the loop's first tick
## carries the wrap. Empty when the clip stays in place. The integration (#31) may still change it.
@export var root_motion: PackedVector2Array = PackedVector2Array()
## Optional smooth inbetween frames in their own sheet (#138); null when the bake made none.
@export var smooth: SFSmoothFrames


var _warned_missing_left: bool = false


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	if from == 1:
		# v2 (#123): hitboxes and hurtboxes stay in the game; the unused `boxes` field is gone.
		take_legacy(&"boxes")
		return true
	return super(from)


func get_frame_count() -> int:
	return frame_ticks.size()


## Length of one pass in ticks.
func get_length_ticks() -> int:
	var total: int = 0
	for t in frame_ticks:
		total += t
	return total


## First tick of [param frame].
func get_frame_start_tick(frame: int) -> int:
	var total: int = 0
	for i in mini(frame, frame_ticks.size()):
		total += frame_ticks[i]
	return total


## The frame shown at [param tick] of one pass (clamped to the last frame).
func get_frame_at_tick(tick: int) -> int:
	var total: int = 0
	for i in frame_ticks.size():
		total += frame_ticks[i]
		if tick < total:
			return i
	return maxi(frame_ticks.size() - 1, 0)


func is_looping() -> bool:
	return loop_from_frame >= 0 and loop_from_frame < frame_ticks.size()


## Region of [param frame] for [param facing]. Falls back to the right frames when the left
## ones are missing, with a warning (missing bake data must not crash the game).
func get_frame_rect(frame: int, facing: Facing = Facing.RIGHT) -> Rect2i:
	var rects: Array[Rect2i] = _side(frame_rects, frame_rects_left, facing)
	return rects[frame] if frame >= 0 and frame < rects.size() else Rect2i()


## Pivot of [param frame] for [param facing]; the frame centre when none was baked.
func get_pivot(frame: int, facing: Facing = Facing.RIGHT) -> Vector2:
	var points: PackedVector2Array = pivots_left if facing == Facing.LEFT and not pivots_left.is_empty() else pivots
	if frame >= 0 and frame < points.size():
		return points[frame]
	return Vector2(get_frame_rect(frame, facing).size) / 2.0


func has_left_frames() -> bool:
	return not frame_rects_left.is_empty()


func has_smooth_frames() -> bool:
	return smooth != null and smooth.get_frame_count() > 0


func _side(right: Array[Rect2i], left: Array[Rect2i], facing: Facing) -> Array[Rect2i]:
	if facing == Facing.RIGHT:
		return right
	if left.is_empty():
		if not _warned_missing_left:
			_warned_missing_left = true
			push_warning("SFGameAnimation %s has no facing-left frames; showing the right ones." % id)
		return right
	return left
