@tool
class_name SFPhysicsLayer
extends SFVersionedResource
## The physics layer of a clip (#21, docs/PHYSICS.md §6): how much physics is put on top of the
## keys over time (the blend curve), how much each body part takes, and how heavy the lagging
## chains are. Keys stay the truth: with the blend at 0 % the clip shows them exactly.

## Body parts with their own weight.
const PART_SPINE: StringName = &"spine"
const PART_ARMS: StringName = &"arms"
const PART_PELVIS: StringName = &"pelvis"
const PARTS: Array[StringName] = [PART_SPINE, PART_ARMS, PART_PELVIS]

## Blend curve: points (frame, 0..1), sorted by frame. Linear between points, held before the first
## and after the last. Empty = 0 % everywhere.
@export var blend_points: PackedVector2Array = PackedVector2Array()
## Share of the physics each part takes (0..1), on top of the blend.
@export var weights: Dictionary[StringName, float] = {PART_SPINE: 1.0, PART_ARMS: 1.0, PART_PELVIS: 1.0}
## Lag chains: how fast each part follows the keys (Hz; lower = heavier, trails more) and how much
## it bounces when it stops (damping ratio; 1 = no overshoot, lower = settles with swings).
@export_range(0.3, 12.0, 0.1, "suffix:Hz") var spine_frequency: float = 2.5
@export_range(0.05, 1.5, 0.01) var spine_damping: float = 0.45
@export_range(0.3, 12.0, 0.1, "suffix:Hz") var arm_frequency: float = 3.0
@export_range(0.05, 1.5, 0.01) var arm_damping: float = 0.35
## The pelvis moves the centre of mass back over the feet; this is how fast it gets there.
@export_range(0.3, 12.0, 0.1, "suffix:Hz") var pelvis_frequency: float = 2.0
@export_range(0.05, 1.5, 0.01) var pelvis_damping: float = 0.9
## How far inside the edge of the feet the pelvis brings the centre of mass (m).
@export_range(0.0, 0.1, 0.001, "suffix:m") var balance_margin: float = 0.02
## Balance assist corrections (#20), one per frame at most. They have their own amount and are not
## scaled by the blend curve, so one correction doesn't switch the springs on for the whole clip.
@export var assists: Array[SFBalanceAssist] = []


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2: balance assists (#20). Older layers have none.
			return true
	return super(from)


## The blend at [param frame] (0..1).
func blend_at(frame: float) -> float:
	if blend_points.is_empty():
		return 0.0
	if frame <= blend_points[0].x:
		return clampf(blend_points[0].y, 0.0, 1.0)
	for i in range(1, blend_points.size()):
		var b: Vector2 = blend_points[i]
		if frame <= b.x:
			var a: Vector2 = blend_points[i - 1]
			return clampf(lerpf(a.y, b.y, (frame - a.x) / maxf(b.x - a.x, 1e-6)), 0.0, 1.0)
	return clampf(blend_points[blend_points.size() - 1].y, 0.0, 1.0)


## Sets the blend point on [param frame] (adds it, or moves an existing one).
func set_point(frame: int, value: float) -> void:
	var points: Array[Vector2] = []
	for p in blend_points:
		if roundi(p.x) != frame:
			points.append(p)
	points.append(Vector2(frame, clampf(value, 0.0, 1.0)))
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	blend_points = PackedVector2Array(points)
	emit_changed()


## Removes the blend point on [param frame]; returns whether there was one.
func remove_point(frame: int) -> bool:
	var kept := PackedVector2Array()
	for p in blend_points:
		if roundi(p.x) != frame:
			kept.append(p)
	var removed: bool = kept.size() != blend_points.size()
	blend_points = kept
	if removed:
		emit_changed()
	return removed


func has_point(frame: int) -> bool:
	for p in blend_points:
		if roundi(p.x) == frame:
			return true
	return false


## Anything to do: some blend above 0 %.
func is_active() -> bool:
	for p in blend_points:
		if p.y > 0.0:
			return true
	return false


## Anything to run: a blend above 0 % or a balance assist.
func has_work() -> bool:
	return is_active() or not assists.is_empty()


## The assist on [param frame], or null.
func assist_at(frame: int) -> SFBalanceAssist:
	for a in assists:
		if a != null and a.frame == frame:
			return a
	return null


## Puts [param assist] in, replacing one on the same frame.
func set_assist(assist: SFBalanceAssist) -> void:
	var old: SFBalanceAssist = assist_at(assist.frame)
	if old != null:
		assists.erase(old)
	assists.append(assist)
	emit_changed()


func weight_of(part: StringName) -> float:
	return clampf(float(weights.get(part, 1.0)), 0.0, 1.0)


## Sets how much physics [param part] takes and how its spring follows the keys.
func set_part(part: StringName, share: float, frequency: float, damping: float) -> void:
	weights[part] = clampf(share, 0.0, 1.0)
	match part:
		PART_SPINE:
			spine_frequency = frequency
			spine_damping = damping
		PART_ARMS:
			arm_frequency = frequency
			arm_damping = damping
		PART_PELVIS:
			pelvis_frequency = frequency
			pelvis_damping = damping
	emit_changed()
