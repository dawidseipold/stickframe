@tool
class_name SFBodyParams
extends SFVersionedResource
## Parameters of the parametric stickman (docs/CHARACTER_MODEL.md). Lengths in metres, mass in kg.
## Values per character come from presets in the generator (#9); zero means "not set yet".

enum Hand { LEFT, RIGHT }

## Total standing height. A normal stickman is about 1.8 m in the game.
@export_range(0.0, 4.0, 0.01, "suffix:m") var height: float = 1.8
@export_range(0.0, 1.0, 0.001, "suffix:m") var head_radius: float = 0.0
@export_range(0.0, 1.0, 0.001, "suffix:m") var neck_length: float = 0.0
@export_range(0.0, 1.0, 0.001, "suffix:m") var neck_thickness: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var torso_length: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var torso_width: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var torso_depth: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var shoulder_width: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var hip_width: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var upper_arm: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var forearm: float = 0.0
@export_range(0.0, 1.0, 0.001, "suffix:m") var hand: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var thigh: float = 0.0
@export_range(0.0, 2.0, 0.001, "suffix:m") var shin: float = 0.0
@export_range(0.0, 1.0, 0.001, "suffix:m") var foot: float = 0.0
## Thickness per segment, keyed by segment name (e.g. &"upper_arm"). Segment names are fixed by
## the generator (#9).
@export var limb_thickness: Dictionary[StringName, float] = {}
## Extra torso volume, 0-1 (purple).
@export_range(0.0, 1.0, 0.01) var belly: float = 0.0
@export_range(0.0, 500.0, 0.1, "suffix:kg") var mass: float = 0.0
## Share of [member mass] per segment; empty uses the generator's standard table.
@export var mass_distribution: Dictionary[StringName, float] = {}
@export var dominant_hand: Hand = Hand.RIGHT


func get_current_version() -> int:
	return 1
