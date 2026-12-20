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
## The arm that holds a weapon: its forearm and hand carry the weapon's weight and swing (#53).
const PART_WEAPON: StringName = &"weapon"
const PARTS: Array[StringName] = [PART_SPINE, PART_ARMS, PART_PELVIS, PART_WEAPON]

## Blend curve: points (frame, 0..1), sorted by frame. Linear between points, held before the first
## and after the last. Empty = 0 % everywhere.
@export var blend_points: PackedVector2Array = PackedVector2Array()
## Share of the physics each part takes (0..1), on top of the blend.
@export var weights: Dictionary[StringName, float] = {PART_SPINE: 1.0, PART_ARMS: 1.0, PART_PELVIS: 1.0, PART_WEAPON: 1.0}
## Lag chains: how fast each part follows the keys (Hz; lower = heavier, trails more) and how much
## it bounces when it stops (damping ratio; 1 = no overshoot, lower = settles with swings).
@export_range(0.3, 12.0, 0.1, "suffix:Hz") var spine_frequency: float = 2.5
@export_range(0.05, 1.5, 0.01) var spine_damping: float = 0.45
@export_range(0.3, 12.0, 0.1, "suffix:Hz") var arm_frequency: float = 3.0
@export_range(0.05, 1.5, 0.01) var arm_damping: float = 0.35
## The pelvis moves the centre of mass back over the feet; this is how fast it gets there.
@export_range(0.3, 12.0, 0.1, "suffix:Hz") var pelvis_frequency: float = 2.0
@export_range(0.05, 1.5, 0.01) var pelvis_damping: float = 0.9
## Weapon momentum (#53, docs/PHYSICS.md §3): the forearm and hand of an arm that holds a weapon
## follow the keys through this spring instead of the arm's. [member weapon_frequency] is for a
## weapon with [member weapon_reference_inertia] about the wrist (kg·m², red's 5 kg slab sword);
## a heavier weapon follows slower (frequency × √(reference / inertia)), a light one up to the
## arm's frequency. The low damping lets the blade swing past the key and settle: each swing back
## about 66 % of the one before it at 0.13.
@export_range(0.3, 12.0, 0.1, "suffix:Hz") var weapon_frequency: float = 2.0
@export_range(0.05, 1.5, 0.01) var weapon_damping: float = 0.13
@export_range(0.05, 10.0, 0.01, "suffix:kg·m²") var weapon_reference_inertia: float = 1.2
## How much the weapon's swing pulls the trunk the other way (#53; 0 = not at all, 1 = its real
## reaction). The trunk takes it with [member trunk_inertia] (kg·m²) and its spine spring.
@export_range(0.0, 2.0, 0.05) var weapon_pull: float = 1.0
@export_range(0.5, 20.0, 0.1, "suffix:kg·m²") var trunk_inertia: float = 3.0
## The wrist's and elbow's strength limits how fast they can turn the weapon (and stop it), so a
## heavy blade runs on past the key instead of stopping dead.
@export var weapon_strength_limit: bool = true
## The floor stops the weapon (#53): a blade the follow-through would push into the ground stops on
## it and bounces back with this share of its speed. Off: it passes through. Keys that put it in the
## ground are left as they are.
@export var weapon_hits_floor: bool = true
@export_range(0.0, 1.0, 0.05) var blade_bounce: float = 0.3
## Frame ranges (start, end) where a joint may need more than its strength on purpose ("anime
## cheat", #53): motion analysis doesn't warn about strength there. Sorted, not overlapping;
## the end frame is included whole.
@export var strength_cheats: PackedVector2Array = PackedVector2Array()
## How far inside the edge of the feet the pelvis brings the centre of mass (m).
@export_range(0.0, 0.1, 0.001, "suffix:m") var balance_margin: float = 0.02
## Balance assist corrections (#20), one per frame at most. They have their own amount and are not
## scaled by the blend curve, so one correction doesn't switch the springs on for the whole clip.
@export var assists: Array[SFBalanceAssist] = []


func get_current_version() -> int:
	return 3


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2: balance assists (#20). Older layers have none.
			return true
		2:
			# v3: weapon spring, its pull on the trunk and strength cheats (#53). The weapon arm takes
			# the physics fully.
			weights[PART_WEAPON] = 1.0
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
		PART_WEAPON:
			weapon_frequency = frequency
			weapon_damping = damping
	emit_changed()


## The weapon spring's frequency for a weapon with [param inertia] about the wrist (kg·m²); never
## faster than the arm's own spring. 0 or less = the reference weapon.
func weapon_frequency_for(inertia: float) -> float:
	if inertia <= 0.0:
		return weapon_frequency
	return minf(weapon_frequency * sqrt(weapon_reference_inertia / inertia), maxf(arm_frequency, weapon_frequency))


## Whether [param frame] is inside a strength cheat range (its end frame counts whole, up to the
## next frame).
func is_cheat(frame: float) -> bool:
	for r in strength_cheats:
		if frame >= r.x and frame < r.y + 1.0:
			return true
	return false


## The cheat range that holds [param frame], as (start, end); (-1, -1) when none.
func cheat_at(frame: float) -> Vector2:
	for r in strength_cheats:
		if frame >= r.x and frame < r.y + 1.0:
			return r
	return Vector2(-1, -1)


## Allows going over strength from [param start] to [param end] (merges with ranges it touches).
func add_cheat(start: int, end: int) -> void:
	var a: float = float(mini(start, end))
	var b: float = float(maxi(start, end))
	var kept: Array[Vector2] = []
	for r in strength_cheats:
		if r.y < a - 1.0 or r.x > b + 1.0:
			kept.append(r)
		else:
			a = minf(a, r.x)
			b = maxf(b, r.y)
	kept.append(Vector2(a, b))
	kept.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	strength_cheats = PackedVector2Array(kept)
	emit_changed()


## Removes the cheat range that holds [param frame]; returns whether there was one.
func remove_cheat(frame: float) -> bool:
	var kept := PackedVector2Array()
	for r in strength_cheats:
		if not (frame >= r.x and frame < r.y + 1.0):
			kept.append(r)
	var removed: bool = kept.size() != strength_cheats.size()
	strength_cheats = kept
	if removed:
		emit_changed()
	return removed
