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
## curves are defined by the spacing charts (#15).
@export var spacing: StringName = &""
## Custom spacing curve to the next key when [member spacing] is custom (#15).
@export var spacing_curve: Curve


func get_current_version() -> int:
	return 1
