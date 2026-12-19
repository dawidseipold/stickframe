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
@export var body_enabled: bool = true
## Below this speed a body part leaves no smear (art px per tick).
@export_range(0.0, 20.0, 0.05, "suffix:px/tick") var body_threshold: float = 1.0
## Speed above the threshold at which the smear reaches its full length.
@export_range(0.1, 40.0, 0.05, "suffix:px/tick") var body_full_speed: float = 3.0
## Longest streak behind a trailing edge.
@export_range(0, 48) var body_max_length: int = 16
## How many pixels the smear may cut into the silhouette at the trailing edge.
@export_range(0, 12) var body_max_cut: int = 3
## Width of one streak across the motion (px). Streaks of different lengths, with gaps, make the
## broken "wind" edge; 1 gives hair-thin lines (rejected look when they are all equal).
@export_range(1, 6) var body_streak_width: int = 2
## Share of streaks left out (gaps).
@export_range(0.0, 0.9, 0.01) var body_gaps: float = 0.3
## The streak pattern changes every this many ticks (2 = on twos, like hand-drawn smears).
@export_range(1, 12) var body_step_ticks: int = 2
## A smear stays at most this long on a held drawing (ticks), then the drawing shows clean.
@export_range(1, 30) var body_max_hold: int = 6
## The last part of a streak (share of its length) takes the dark ramp colour.
@export_range(0.0, 1.0, 0.01) var body_dark_tail: float = 0.25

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
