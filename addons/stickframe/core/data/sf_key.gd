@tool
class_name SFKey
extends SFVersionedResource
## A key on an animation's timeline (docs/ANIMATION_SYSTEM.md "Keys").

enum Kind { KEY, BREAKDOWN, INBETWEEN_OVERRIDE }

## Identity inside its animation, given by [method SFAnimation.add_key]. Events bind to it, so
## they follow the key when it moves or keys are inserted before it. 0 = not assigned yet.
@export var id: int = 0
## Frame on the animation's authoring grid.
@export var frame: int = 0
@export var kind: Kind = Kind.KEY
@export var pose: SFPose
## Drawings this key is held for (1s / 2s / 3s).
@export_range(1, 12) var hold: int = 1
## Spacing preset to the next key (even, slow-in/out, favour A/B, snap...). Presets and custom
## curves are defined by the spacing charts (#15). The inbetween modes of [SFEasing] (even, smooth,
## ease_in, ease_out) are the first presets (#96); empty = even.
@export var spacing: StringName = &""
## Inbetween mode per body part to the next key, overriding [member spacing] for that part
## (#96): part name of [constant SFEasing.PARTS] → mode. Missing parts use [member spacing].
@export var part_spacing: Dictionary[StringName, StringName] = {}
## When this key holds the weapon with both hands and the next one doesn't: the share of the way
## to the next key where the second hand lets go (it then moves to its pose in the next key).
@export_range(0.0, 1.0, 0.01) var release_at: float = 0.3
## When the next key has the second hand on the weapon and this one doesn't: the share of the way
## where the hand reaches the weapon and holds on.
@export_range(0.0, 1.0, 0.01) var catch_at: float = 0.7
## Custom spacing curve to the next key when [member spacing] is custom (#15).
@export var spacing_curve: Curve


func get_current_version() -> int:
	return 1
