@tool
class_name SFSmearSettings
extends SFVersionedResource
## Controls of the motion smears (docs/FX.md §2, issue #32), per character or per animation.
## Body smears and weapon smears work differently: a body smear draws wind streaks behind the
## trailing edge of the silhouette; a weapon smear is copies of the blade itself along its swing
## (filled with the item's colour), with the power's trail (wind, fire...) swept by its edge.
##
## Speeds are in art pixels per tick (the game camera's pixels), so a smear reads the same at any
## camera distance; lengths are in art pixels or ticks.

@export_group("Body smear")
## Wind streaks behind the silhouette, the way the v44 prototype drew them (Dawid 2026-12-19: that
## one worked, the light-pass stretch looked like lava). Every pixel on the edge of the body that
## faces away from the motion leaves a short streak of its own colour, ending in the dark shade;
## streaks come in wavy bands across the motion. Each pixel moves with the nearest joint, so the
## smear sits where the motion is (hand, sword arm) and a foot that barely moved stays clean.
@export var body_enabled: bool = true
## Below this joint speed the body leaves no streak (art px per tick).
@export_range(0.0, 40.0, 0.05, "suffix:px/tick") var body_threshold: float = 2.0
## Speed above the threshold at which the streaks reach full length.
@export_range(0.1, 80.0, 0.05, "suffix:px/tick") var body_full_speed: float = 6.3
## Longest streak behind the silhouette (art px).
@export_range(0, 32) var body_tail: int = 7
## Dark cuts into the trailing edge of the body (art px; 0 = none).
@export_range(0, 8) var body_cut: int = 2
## How much the bands wander across the motion (v44 "pulse").
@export_range(0.0, 2.0, 0.01) var body_wave: float = 0.6
## Share of a streak's end drawn in the dark shade.
@export_range(0.0, 1.0, 0.01) var body_dark_end: float = 0.19
## How much each part may smear, by bone name (missing = [member body_default_weight]); scales the
## streaks of the pixels nearest that joint. A `smear` event's parts list overrides it.
@export var body_weights: Dictionary[StringName, float] = {
	&"Hips": 0.6, &"Spine": 0.6, &"Chest": 0.7, &"UpperChest": 0.7, &"Neck": 0.7, &"Head": 0.8,
}
@export_range(0.0, 1.0, 0.01) var body_default_weight: float = 1.0
## A smear stays at most this long on a held drawing (ticks), then the drawing shows clean
## (Japanese smears sit on drawings held 1-2 frames, docs/animation/RESOURCES.md).
@export_range(1, 30) var body_max_hold: int = 5

@export_group("Weapon trail")
@export var trail_enabled: bool = true
## Below this edge speed (tip, art px per tick) the item leaves no trail.
@export_range(0.0, 60.0, 0.1, "suffix:px/tick") var trail_threshold: float = 4.0
## Edge speed above the threshold at which the trail is at full strength.
@export_range(0.1, 120.0, 0.1, "suffix:px/tick") var trail_full_speed: float = 12.0
## How far back the smear reaches, in drawings: 1 = from the previous drawing to this one. A smear
## exists only on the drawings of a fast move and never outlives them (no drifting, no fade).
@export_range(0.1, 4.0, 0.05) var trail_span: float = 1.0
## Ticks the smear stays on a held drawing; after that the drawing shows clean.
@export_range(1, 30) var trail_hold: int = 4
## Arc pieces between two drawings (more = rounder arcs on fast swings).
@export_range(1, 32) var trail_substeps: int = 10
## Where the smear starts along the edge at the blade (0 = blade base, 1 = tip). Dawid
## 2026-12-19: the smear covers the whole blade; each point's trail is longer the nearer it is to
## the tip, so the hilt's trail is short and the tip's the longest.
@export_range(0.0, 1.0, 0.01) var trail_inner: float = 0.0
## How a point's trail length grows towards the tip: below 1 the hilt side ends soon after the
## blade and the tip side runs on (Dawid's drawing, 2026-12-19); 1 = in proportion.
@export_range(0.1, 4.0, 0.05) var trail_taper: float = 0.45
## The ribbon reaches this far past the tip (share of the edge length).
@export_range(0.0, 1.0, 0.01) var trail_outer: float = 0.0
## Look of the trail.
@export var trail_style: SFTrailStyle
@export_group("")

## Random seed of the streak patterns.
@export var rng_seed: int = 1


func get_current_version() -> int:
	return 1
