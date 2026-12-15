class_name SFClock
extends RefCounted
## Deterministic tick clock shared by the editor preview, the bake and the runtime.
##
## Gameplay time is counted in ticks at [constant TICKS_PER_SECOND]. The clock is advanced in
## fixed frames: one frame is one [constant FIXED_STEP] of real time and normally advances one
## tick. Hitstop and pause hold frames without a tick. The clock never reads the system time, so
## the same calls always give the same ticks.
##
## In the game, call [method advance_frame] once per physics frame (or let the game's own clock
## decide and skip it). In the editor, feed render delta to [method advance_seconds].

const TICKS_PER_SECOND: int = 60
const FIXED_STEP: float = 1.0 / TICKS_PER_SECOND

## Ticks advanced since creation or [method reset].
var tick_index: int:
	get:
		return _tick_index
## Fixed frames processed since creation or [method reset], ticking or not.
var frame_index: int:
	get:
		return _frame_index
var is_paused: bool:
	get:
		return _paused
## Frames still frozen by hitstop.
var hitstop_remaining: int:
	get:
		return _hitstop_remaining

var _tick_index: int = 0
var _frame_index: int = 0
var _paused: bool = false
var _hitstop_remaining: int = 0
## Real time waiting to become whole frames in [method advance_seconds].
var _accumulator: float = 0.0


## Processes one fixed frame. Returns true when it advanced a tick, false when paused or in
## hitstop. Hitstop frames are only used up while not paused.
func advance_frame() -> bool:
	_frame_index += 1
	if _paused:
		return false
	if _hitstop_remaining > 0:
		_hitstop_remaining -= 1
		return false
	_tick_index += 1
	return true


## Turns real time into fixed frames (leftover time waits for the next call). Returns the ticks
## advanced. [param max_frames] caps the frames per call so a long editor stall can't freeze it.
func advance_seconds(delta: float, max_frames: int = TICKS_PER_SECOND) -> int:
	_accumulator += maxf(delta, 0.0)
	var frames: int = mini(floori(_accumulator / FIXED_STEP + 1e-9), max_frames)
	_accumulator = maxf(_accumulator - frames * FIXED_STEP, 0.0)
	if frames == max_frames:
		_accumulator = 0.0
	var ticks: int = 0
	for i in frames:
		if advance_frame():
			ticks += 1
	return ticks


## Freezes the next [param ticks] frames. Overlapping calls keep the longer remaining hitstop.
func hitstop(ticks: int) -> void:
	_hitstop_remaining = maxi(_hitstop_remaining, ticks)


func pause() -> void:
	_paused = true


func resume() -> void:
	_paused = false


## Clears ticks, frames, hitstop, pause and leftover time.
func reset() -> void:
	_tick_index = 0
	_frame_index = 0
	_paused = false
	_hitstop_remaining = 0
	_accumulator = 0.0


## Seconds of gameplay time for a tick count (display only; ticks are the unit).
static func ticks_to_seconds(ticks: int) -> float:
	return float(ticks) / TICKS_PER_SECOND


## Nearest whole tick count for a duration in seconds.
static func seconds_to_ticks(seconds: float) -> int:
	return roundi(seconds * TICKS_PER_SECOND)
