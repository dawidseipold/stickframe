class_name SFFrameData
extends RefCounted
## Frame data of a baked move from its `phase` events (docs/EVENTS.md §6, issue #30): which ticks
## are startup, active and recovery, and how many of each. The game owns the hits (#123); these
## counts are what the animation says, for the debug view and for filling MoveData (#31).
##
## A `phase` marker starts its phase at its tick and lasts until the next marker or the end of the
## move. Ticks before the first marker count as startup. A move without markers is all startup.
## Several active phases (a multi-hit move) are separate segments; the totals add them up.

const STARTUP: StringName = &"startup"
const ACTIVE: StringName = &"active"
const RECOVERY: StringName = &"recovery"

## Each: {phase: StringName, from: int, to: int} (to = first tick after the segment), in order.
var segments: Array[Dictionary] = []
## Ticks of one pass.
var length: int = 0
## Each: {from, to (inclusive), payload} of the `cancel_window` ranges.
var cancel_windows: Array[Dictionary] = []


## Reads [param anim]'s `phase` and `cancel_window` events.
static func from_animation(anim: SFGameAnimation) -> SFFrameData:
	var data := SFFrameData.new()
	if anim == null:
		return data
	data.length = anim.get_length_ticks()
	var marks: Array[Array] = []  # [tick, phase]
	for e in anim.events:
		if e.type == &"phase":
			var phase := StringName(String(e.payload.get(&"phase", "")))
			if phase in [STARTUP, ACTIVE, RECOVERY]:
				marks.append([clampi(e.tick, 0, data.length), phase])
		elif e.type == &"cancel_window":
			data.cancel_windows.append({&"from": e.tick, &"to": e.end_tick if e.end_tick >= 0 else e.tick, &"payload": e.payload})
	marks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cursor: int = 0
	var current: StringName = STARTUP
	for m in marks:
		data._add(current, cursor, m[0])
		cursor = m[0]
		current = m[1]
	data._add(current, cursor, data.length)
	return data


## Ticks spent in [param phase] (all its segments).
func get_total(phase: StringName) -> int:
	var total: int = 0
	for s in segments:
		if s[&"phase"] == phase:
			total += int(s[&"to"]) - int(s[&"from"])
	return total


## Whether the move has any `phase` markers at all.
func has_phases() -> bool:
	return segments.size() > 1 or (segments.size() == 1 and segments[0][&"phase"] != STARTUP)


## The phase at [param tick] of a pass ("" outside the move).
func get_phase_at(tick: int) -> StringName:
	for s in segments:
		if tick >= int(s[&"from"]) and tick < int(s[&"to"]):
			return s[&"phase"]
	return &""


## First active tick counted from the move's start (-1 without an active phase).
func get_first_active() -> int:
	for s in segments:
		if s[&"phase"] == ACTIVE:
			return s[&"from"]
	return -1


func _add(phase: StringName, from: int, to: int) -> void:
	if to <= from:
		return
	if not segments.is_empty() and segments[-1][&"phase"] == phase and segments[-1][&"to"] == from:
		segments[-1][&"to"] = to
		return
	segments.append({&"phase": phase, &"from": from, &"to": to})
