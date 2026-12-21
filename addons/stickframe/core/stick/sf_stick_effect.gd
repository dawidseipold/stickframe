@tool
class_name SFStickEffect
extends SFVersionedResource
## An effect placed on a stick clip (#228): what it is, when it starts, what it hangs from and how
## it is aimed. Added in the Simple workspace's Effects window; drawn on top of the figure.

## Effect kinds: label, icon, length in frames (0 = as long as the clip runs), what it hangs from by
## default, description, category (CATEGORIES), the simulation it runs (SFStickParticles, or "" for
## the v44 drawings in SFStickFx) and settings it starts with. Water and wind are hidden for now
## (Dawid 2026-12-21: not finished).
const KINDS: Dictionary = {
	&"weapon_trail": ["Steel trail", &"sword", 0, 100, "v44's steel trail behind the moving weapon", &"trails", &"", {}],
	&"fire_trail": ["Fire trail", &"warn", 0, 100, "v44's flames on the weapon, streaming off it when it swings", &"trails", &"", {}],
	&"body_smear": ["Body smear", &"person", 0, 2, "v44's jagged smears of fast limbs", &"smears", &"", {}],
	&"sparks": ["Clash sparks", &"bolt", 20, 100, "Sparks where two blades hit", &"sparks", &"sparks", {}],
	&"sparks_scrape": ["Scrape sparks", &"bolt", 30, 100, "Sparks of a blade scraping along", &"sparks", &"sparks", {&"mode": 1}],
	&"fire_wave": ["Fire wave", &"warn", 24, 100, "A straight wave of v44 fire flying off along the strike", &"fire", &"", {}],
	&"explosion": ["Explosion", &"warn", 60, 100, "Fire explosion", &"fire", &"explosion", {}],
	&"ice_wave": ["Ice wave", &"pin", 60, 8, "Ever bigger ice clusters bursting out of the ground, heading forward", &"ice", &"ice", {&"attack": 0}],
	&"ice_crown": ["Ice crown", &"pin", 60, 2, "Rings of huge ice blades around the caster", &"ice", &"ice", {&"attack": 1}],
	&"ice_wall": ["Ice wall", &"pin", 60, 100, "One huge fan of ice blades bursting up in front", &"ice", &"ice", {&"attack": 2}],
	&"ice_rain": ["Ice rain", &"pin", 60, 100, "A dense, fast rain of icicles ahead", &"ice", &"ice", {&"attack": 3}],
	&"ice_lance": ["Ice lance", &"pin", 60, 0, "One big icicle charged over the head, shot far", &"ice", &"ice", {&"attack": 4}],
	&"ice_barrage": ["Ice barrage", &"pin", 60, 2, "Many small icicles fired one after another", &"ice", &"ice", {&"attack": 5}],
	&"lightning": ["Lightning strike", &"bolt", 30, 100, "Lightning striking down", &"lightning", &"lightning", {}],
	&"water": ["Water", &"roll", 40, 100, "Water slash", &"hidden", &"water", {}],
	&"wind": ["Wind", &"loop", 40, 100, "Wind slash", &"hidden", &"wind", {}],
}
## Categories of the effects panel, in order: id, label. Skills are split by element.
const CATEGORIES: Array = [
	[&"trails", "Trails"],
	[&"smears", "Smears"],
	[&"sparks", "Sparks"],
	[&"fire", "Fire skills"],
	[&"ice", "Ice skills"],
	[&"lightning", "Lightning skills"],
]
## Tabs of the effects panel: label, categories.
const TABS: Array = [
	["Trails", [&"trails"]],
	["Smears", [&"smears"]],
	["Sparks", [&"sparks"]],
	["Skills", [&"fire", &"ice", &"lightning"]],
]

## Anchor value for the weapon's tip (points 0-10 are SFStickRig points).
const WEAPON_TIP: int = 100

enum Aim { FOLLOW_MOTION, FIXED }
## Where the effect starts: the effect's own habit (ice and explosions from the ground, the rest at
## the point), at the point it hangs from, on the ground below that point, or at a spot picked on
## the stage ([member spot]).
enum Origin { DEFAULT, POINT, GROUND, SPOT }
## How far ahead (frames) an effect that follows motion looks for its anchor's next move.
const DIRECTION_LOOK_FRAMES: int = 40

@export var kind: StringName = &"sparks"
@export var frame: int = 0
## Frames it lasts; 0 = until the clip ends.
@export var length: int = 20
## The point it hangs from: an SFStickRig point or [constant WEAPON_TIP].
@export var anchor: int = WEAPON_TIP
@export var aim: Aim = Aim.FOLLOW_MOTION
## Direction on the side view when [member aim] is FIXED, degrees (0 forward, +90 down).
@export var angle: float = 0.0
## Colour; transparent = the effect's own default colour.
@export var color: Color = Color(0, 0, 0, 0)
@export_range(0.1, 4.0) var size: float = 1.0
@export var rng_seed: int = 1
@export var origin: Origin = Origin.DEFAULT
## Clip-space point an effect starts at when [member origin] is SPOT.
@export var spot: Vector3 = Vector3.ZERO
## The plugin's own settings of a simulated effect (SFSparkSettings, SFIceSettings...; see
## SFStickParticles): every control of the effect. Null for the v44 trail and smear.
@export var settings: Resource
## Trails: how long the trail lives (ms) and how fast the weapon must move to leave one (screen
## pixels per second); 0 = v44's defaults (125 ms, the weapon's own speed).
@export var life_ms: float = 0.0
@export var threshold: float = 0.0
## Strength over time: (frames after [member frame], [member size] from there on). Empty = size
## all along. Imported clips carry v44's fire strength this way.
@export var size_track: PackedVector2Array = PackedVector2Array()


func get_current_version() -> int:
	return 3


func _migrate_step(from: int) -> bool:
	# 1 -> 2: settings added; 2 -> 3: life_ms, threshold, size_track, origin, spot (defaults keep
	# the look).
	return from == 1 or from == 2


## [member size] at clip frame [param at] ([member size_track] when there is one).
func size_at(at: int) -> float:
	var out: float = size
	for p in size_track:
		if at - frame >= int(p.x):
			out = p.y
	return out


## [member settings], made with the plugin's defaults the first time a simulated effect needs them.
func get_settings() -> Resource:
	if settings == null and SFStickParticles.is_simulated(kind):
		settings = SFStickParticles.make_settings(kind)
	return settings


## Where effect [param e] starts, clip space: its anchor on its first frame, on the ground below
## it, or its picked spot ([member origin]). [param ground_default] is the DEFAULT habit.
static func start_point(clip: SFStickClip, e: SFStickEffect, ground_default: bool = false) -> Vector3:
	if e.origin == Origin.SPOT:
		return e.spot
	var p: Vector3 = anchor_point(SFStickTiming.pose_at(clip, e.frame), e.anchor)
	if e.origin == Origin.GROUND or (e.origin == Origin.DEFAULT and ground_default):
		p.y = 0.0
	return p


## Where effect [param e] aims at clip frame [param at]: along its anchor's motion (from the drawing
## before to the one after) or at its fixed angle. Falls back to the weapon's direction when the
## anchor stands still.
static func direction(clip: SFStickClip, e: SFStickEffect, at: int) -> Vector3:
	if e.aim == Aim.FIXED:
		var a: float = deg_to_rad(e.angle)
		return Vector3(cos(a), sin(a), 0.0)
	# Where the anchor goes next: to the next drawing that moves it (a strike's swing), else where
	# it came from.
	var now: Vector3 = anchor_point(SFStickTiming.pose_at(clip, at), e.anchor)
	var length: int = clip.get_length_frames()
	for f in range(at + 1, mini(at + DIRECTION_LOOK_FRAMES, length)):
		var move: Vector3 = anchor_point(SFStickTiming.pose_at(clip, f), e.anchor) - now
		if move.length_squared() > 0.25:
			return move.normalized()
	var back: Vector3 = now - anchor_point(SFStickTiming.pose_at(clip, maxi(at - 2, 0)), e.anchor)
	if back.length_squared() > 0.25:
		return back.normalized()
	return SFStickTiming.pose_at(clip, at).weapon_direction()


## Where an effect hangs from on [param pose]: an SFStickRig point or the weapon's tip.
static func anchor_point(pose: SFStickPose, at: int) -> Vector3:
	if at == WEAPON_TIP:
		return pose.weapon_root() + pose.weapon_direction() * 30.0 * pose.weapon_size
	return pose.points[clampi(at, 0, SFStickRig.COUNT - 1)]


static func make(effect_kind: StringName, at_frame: int) -> SFStickEffect:
	var e := SFStickEffect.new()
	e.kind = effect_kind
	e.frame = at_frame
	var info: Array = KINDS.get(effect_kind, ["", &"", 20, WEAPON_TIP, "", &"", &"", {}])
	e.length = info[2]
	e.anchor = info[3]
	if SFStickParticles.is_simulated(effect_kind):
		# A simulated effect runs as long as its settings say (clips draw 60 frames a second).
		e.get_settings()
		e.length = maxi(SFStickParticles.length_ticks(e), 1)
	return e


## The simulation [param effect_kind] runs (&"sparks", &"ice"...; &"" for v44 drawings).
static func simulation_of(effect_kind: StringName) -> StringName:
	return KINDS.get(effect_kind, ["", &"", 0, 0, "", &"", &"", {}])[6]


static func category_of(effect_kind: StringName) -> StringName:
	return KINDS.get(effect_kind, ["", &"", 0, 0, "", &"hidden", &"", {}])[5]


func label() -> String:
	return KINDS.get(kind, [String(kind)])[0]


## Whether it plays at [param at] of a clip [param clip_length] frames long.
func is_on(at: int, clip_length: int) -> bool:
	var end: int = frame + length if length > 0 else clip_length
	return at >= frame and at < end


func end_frame(clip_length: int) -> int:
	return frame + length if length > 0 else clip_length
