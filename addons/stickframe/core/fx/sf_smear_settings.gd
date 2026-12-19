@tool
class_name SFSmearSettings
extends SFVersionedResource
## Controls of the motion smears (docs/FX.md §2, issue #32), per character or per animation.
## Body smears and weapon trails work differently: a body smear stretches the trailing edges of
## the moving body parts into broken wind streaks and cuts into the silhouette; a weapon trail is a
## ribbon swept by the item's edge, drawn in its own style (wind, fire...).
##
## Speeds are in art pixels per tick (the game camera's pixels), so a smear reads the same at any
## camera distance; lengths are in art pixels or ticks.

@export_group("Body smear")
## Elongated in-between (docs/FX.md §2): every fast part of the body and of the held item is
## stretched back along its own path towards where it was on the previous drawing, so the smear
## sits where the motion is (the sword tip and the hand), never on a foot that barely moved.
@export var body_enabled: bool = true
## Below this speed a point of the body leaves no smear (art px per tick, measured per vertex).
@export_range(0.0, 40.0, 0.05, "suffix:px/tick") var body_threshold: float = 2.5
## Speed above the threshold at which the stretch reaches its full length.
@export_range(0.1, 80.0, 0.05, "suffix:px/tick") var body_full_speed: float = 6.0
## How far back a fully stretched point reaches: share of the way to the previous drawing.
@export_range(0.0, 1.5, 0.01) var body_length: float = 0.85
## Longest pull back of any point (art px), so the part keeps a readable shape (Japanese smears are
## subdued, docs/animation/RESOURCES.md).
@export_range(1, 64) var body_max_pull: int = 12
## How much each part may smear, by bone name (missing = [member body_default_weight]); held items
## by their hand's name with the prefix "item:". Head and torso low, hands and feet high.
@export var body_weights: Dictionary[StringName, float] = {
	&"Hips": 0.25, &"Spine": 0.25, &"Chest": 0.3, &"UpperChest": 0.3, &"Neck": 0.25, &"Head": 0.2,
	&"LeftShoulder": 0.4, &"RightShoulder": 0.4, &"LeftUpperArm": 0.7, &"RightUpperArm": 0.7,
	&"LeftUpperLeg": 0.6, &"RightUpperLeg": 0.6,
	&"item:LeftHand": 0.0, &"item:RightHand": 0.0,
}
@export_range(0.0, 1.0, 0.01) var body_default_weight: float = 1.0
## Width of one jagged tooth across the motion (art px). Each tooth gets its own length.
@export_range(1.0, 8.0, 0.1, "suffix:px") var body_tooth_width: float = 2.0
## How uneven the teeth are (0 = one smooth stretch, 1 = from almost nothing to full length).
@export_range(0.0, 1.0, 0.01) var body_jag: float = 0.8
## Only the side facing away from the motion stretches; this sharpens that split.
@export_range(0.5, 4.0, 0.05) var body_trailing_bias: float = 1.6
## The tooth pattern changes every this many ticks (2 = on twos, like hand-drawn smears).
@export_range(1, 12) var body_step_ticks: int = 2
## A smear stays at most this long on a held drawing (ticks), then the drawing shows clean
## (Japanese smears sit on drawings held 1-2 frames, docs/animation/RESOURCES.md).
@export_range(1, 30) var body_max_hold: int = 5

@export_group("Blade smear")
## The blade's own smear: the area it swept since the previous drawing, filled with its colour.
@export var blade_enabled: bool = true
## How long a piece of the blade smear lives (ticks). Short: it belongs to the fast drawing only.
@export_range(1, 30) var blade_life: int = 2
## Below this tip speed the blade leaves no smear (art px per tick).
@export_range(0.0, 60.0, 0.1, "suffix:px/tick") var blade_threshold: float = 5.0

@export_group("Weapon trail")
@export var trail_enabled: bool = true
## Below this edge speed (tip, art px per tick) the item leaves no trail.
@export_range(0.0, 60.0, 0.1, "suffix:px/tick") var trail_threshold: float = 4.0
## Edge speed above the threshold at which the trail is at full strength.
@export_range(0.1, 120.0, 0.1, "suffix:px/tick") var trail_full_speed: float = 12.0
## How long a piece of trail lives (ticks).
@export_range(1, 60) var trail_life: int = 9
## Arc pieces between two drawings (more = rounder arcs on fast swings).
@export_range(1, 32) var trail_substeps: int = 10
## Where the ribbon starts along the edge (0 = edge start, 1 = tip); 0.3 leaves the part near the
## hand clean.
@export_range(0.0, 1.0, 0.01) var trail_inner: float = 0.15
## The ribbon reaches this far past the tip (share of the edge length).
@export_range(0.0, 1.0, 0.01) var trail_outer: float = 0.05
## Look of the trail.
@export var trail_style: SFTrailStyle
@export_group("")

## Random seed of the streak patterns.
@export var rng_seed: int = 1


func get_current_version() -> int:
	return 1
