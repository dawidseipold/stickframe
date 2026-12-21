@tool
class_name SFStickEffect
extends SFVersionedResource
## An effect placed on a stick clip (#228): what it is, when it starts, what it hangs from and how
## it is aimed. Added in the Simple workspace's Effects window; drawn on top of the figure.

## Effect kinds and their defaults: label, icon, length in frames (0 = as long as the clip runs),
## what it hangs from by default, description.
const KINDS: Dictionary = {
	&"weapon_trail": ["Weapon trail", &"sword", 0, 100, "Steel trail behind the moving weapon"],
	&"body_smear": ["Body smear", &"person", 0, 2, "Jagged smears of fast limbs"],
	&"sparks": ["Sparks", &"bolt", 20, 100, "Sparks from a blade hit or scrape"],
	&"lightning": ["Lightning", &"bolt", 30, 100, "Lightning strike"],
	&"explosion": ["Explosion", &"warn", 60, 100, "Fire explosion"],
	&"fire": ["Fire", &"warn", 60, 100, "Flames"],
	&"ice": ["Ice", &"pin", 60, 8, "Ice crystals from the ground"],
	&"water": ["Water", &"roll", 40, 100, "Water slash"],
	&"wind": ["Wind", &"loop", 40, 100, "Wind slash"],
}
## Anchor value for the weapon's tip (points 0-10 are SFStickRig points).
const WEAPON_TIP: int = 100

enum Aim { FOLLOW_MOTION, FIXED }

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


func get_current_version() -> int:
	return 1


static func make(effect_kind: StringName, at_frame: int) -> SFStickEffect:
	var e := SFStickEffect.new()
	e.kind = effect_kind
	e.frame = at_frame
	var info: Array = KINDS.get(effect_kind, ["", &"", 20, WEAPON_TIP, ""])
	e.length = info[2]
	e.anchor = info[3]
	return e


func label() -> String:
	return KINDS.get(kind, [String(kind)])[0]


## Whether it plays at [param at] of a clip [param clip_length] frames long.
func is_on(at: int, clip_length: int) -> bool:
	var end: int = frame + length if length > 0 else clip_length
	return at >= frame and at < end


func end_frame(clip_length: int) -> int:
	return frame + length if length > 0 else clip_length
