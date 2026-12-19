@tool
class_name SFMotionHistory
extends RefCounted
## What the body and its items did up to now (docs/FX.md §2): one sample per drawing, so smears
## follow the drawn motion and not the ticks of a hold. Runtime-safe and deterministic: only the
## samples you record count, never the wall clock.
##
## A sample holds every bone's global transform (model space, then world through the model's
## transform) and each held item's world transform. Recording a pose equal to the last one only
## moves the clock on (a hold). The history resets itself when time jumps (scrubbing, a cut) or the
## body teleports, so a smear never bridges a jump; a loop is fed as continuous ticks.

## Samples older than this are dropped (ticks).
var max_age: int = 60
## Moving more than this between two samples (metres) is a teleport: the history restarts.
var teleport_distance: float = 3.0

## Each: { tick: int, bones: Array[Transform3D] (world), items: Dictionary[StringName, Transform3D] }.
var _samples: Array[Dictionary] = []
var _now: int = 0


## Forgets everything (camera cut, teleport, new clip).
func reset() -> void:
	_samples.clear()


## The tick of the latest record.
func get_now() -> int:
	return _now


## Samples, oldest first.
func get_samples() -> Array[Dictionary]:
	return _samples


func get_sample_count() -> int:
	return _samples.size()


## Records [param skeleton]'s pose and [param items] (name → world transform) at [param tick].
## [param continuous] false = this tick doesn't follow the last one (a scrub or a cut).
func record(tick: int, skeleton: Skeleton3D, items: Dictionary[StringName, Transform3D] = {}, continuous: bool = true) -> void:
	var bones: Array[Transform3D] = []
	var to_world: Transform3D = skeleton.global_transform if skeleton.is_inside_tree() else skeleton.transform
	for i in skeleton.get_bone_count():
		bones.append(to_world * skeleton.get_bone_global_pose(i))
	record_transforms(tick, bones, items, continuous)


## Same as [method record] with bone transforms already in world space.
func record_transforms(tick: int, bones: Array[Transform3D], items: Dictionary[StringName, Transform3D] = {}, continuous: bool = true) -> void:
	if not _samples.is_empty():
		var last: Dictionary = _samples[-1]
		if not continuous or tick < _now:
			reset()
		elif _teleported(last[&"bones"], bones):
			reset()
	_now = tick
	if not _samples.is_empty() and _same_pose(_samples[-1], bones, items):
		_drop_old()
		return
	_samples.append({&"tick": tick, &"bones": bones, &"items": items.duplicate()})
	_drop_old()


## Velocity of bone [param bone]'s origin between the last two drawings, metres per tick (world).
func get_bone_velocity(bone: int) -> Vector3:
	if _samples.size() < 2:
		return Vector3.ZERO
	var a: Dictionary = _samples[-2]
	var b: Dictionary = _samples[-1]
	var dt: float = maxf(1.0, float(int(b[&"tick"]) - int(a[&"tick"])))
	return ((b[&"bones"][bone] as Transform3D).origin - (a[&"bones"][bone] as Transform3D).origin) / dt


## Ticks since the current drawing appeared (0 = drawn this tick).
func get_hold_age() -> int:
	return 0 if _samples.is_empty() else _now - int(_samples[-1][&"tick"])


func _drop_old() -> void:
	# Keep one sample older than max_age so the oldest arc can still be cut at the limit.
	while _samples.size() > 2 and _now - int(_samples[1][&"tick"]) > max_age:
		_samples.pop_front()


func _teleported(a: Array, b: Array[Transform3D]) -> bool:
	if a.is_empty() or b.is_empty() or a.size() != b.size():
		return not a.is_empty() and a.size() != b.size()
	return (a[0] as Transform3D).origin.distance_to(b[0].origin) > teleport_distance


static func _same_pose(sample: Dictionary, bones: Array[Transform3D], items: Dictionary[StringName, Transform3D]) -> bool:
	var old: Array = sample[&"bones"]
	if old.size() != bones.size():
		return false
	for i in bones.size():
		if not (old[i] as Transform3D).is_equal_approx(bones[i]):
			return false
	var old_items: Dictionary = sample[&"items"]
	if old_items.size() != items.size():
		return false
	for key: StringName in items:
		if not old_items.has(key) or not (old_items[key] as Transform3D).is_equal_approx(items[key]):
			return false
	return true
