@tool
class_name SFGameAnimation
extends SFVersionedResource
## A baked move the game plays (docs/DATA_FORMATS.md §3). Written by the sprite bake (#25).
## Pixel values are in sheet pixels; the facing is part of the animation (left and right are
## separate animations, docs/RENDERING.md), so nothing is mirrored at runtime.

@export var id: StringName
@export var sheet: Texture2D
## Region of each frame in [member sheet].
@export var frame_rects: Array[Rect2i] = []
## Ticks each frame stays on screen (stepped playback).
@export var frame_ticks: PackedInt32Array = PackedInt32Array()
## Pixel in each frame that sits on the fighter's origin (between the feet on the ground).
@export var pivots: PackedVector2Array = PackedVector2Array()
## Per frame: item point name → pixel (weapon tip, grips). Filled by the bake (#25).
@export var item_points: Array[Dictionary] = []
## Per tick hitbox/hurtbox shapes. Format fixed by the bake and event tracks (#25, #27).
@export var boxes: Array[Dictionary] = []
@export var events: Array[SFGameEvent] = []
## First frame of the loop, or -1 when the animation plays once and holds its last frame.
@export var loop_from_frame: int = -1
## Root motion per tick, metres, in the animation's own facing. Empty when the controller moves
## the fighter. Exact axes are fixed by the integration (#31).
@export var root_motion: PackedVector2Array = PackedVector2Array()


func get_current_version() -> int:
	return 1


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
