@tool
class_name SFSparkSettings
extends SFVersionedResource
## Controls of a spark burst (docs/FX.md §4, issue #180): hot fragments thrown out of a point, e.g.
## where two swords clash, flying, falling and cooling from white-hot to dark red, drawn as pixel
## streaks in flat colours. Its own module, off unless an `fx` event asks for it (Dawid
## 2026-12-20: great for a sword clash, too much for an explosion). Lengths in metres, speeds in
## metres per second, times in gameplay ticks (60/s). The same settings and seed always give the
## same sparks.

## Spark colours, hot to cool.
enum Colour {
	HOT,    ## White-hot, yellow, orange, dark red: steel sparks.
	BLUE,   ## White, cyan, blue, deep blue.
	GREEN,  ## White, pale green, green, dark green.
	VIOLET, ## White, pink-violet, violet, deep purple.
	CUSTOM, ## Your own [member colours].
}

const _PRESETS: Dictionary = {
	Colour.HOT: [[255, 250, 228], [255, 214, 92], [246, 128, 28], [150, 34, 10]],
	Colour.BLUE: [[240, 252, 255], [140, 220, 255], [48, 130, 240], [20, 40, 140]],
	Colour.GREEN: [[244, 255, 236], [170, 250, 130], [60, 190, 50], [18, 90, 24]],
	Colour.VIOLET: [[252, 240, 255], [236, 160, 255], [160, 60, 220], [70, 16, 120]],
}

## How the blades meet (Dawid 2026-12-20: sparks fly where the striking edge moves, not at random).
enum Mode {
	IMPACT, ## A hit: a wide fan out of the contact point, all on one side.
	SCRAPE, ## Edges sliding: a narrow spray along the slide, thick in the middle.
}

@export_group("Burst")
@export var mode: Mode = Mode.IMPACT
## Number of sparks, and the ticks over which they leave.
@export_range(1, 2000) var count: int = 90
@export_range(1, 30) var burst_ticks: int = 3
## In a bake, aim the sparks along the motion of the event's anchor point (the striking weapon) at
## that tick; [member direction_degrees] is used when it barely moves or this is off.
@export var follow_motion: bool = true
## Main direction: degrees from straight up towards the front (90 = forward, mirrored with the
## character's facing), the width of the fan around it in the side view (180 = every direction),
## and how far sparks leave that plane, towards or away from the camera.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var direction_degrees: float = 60.0
@export_range(0.0, 180.0, 0.5, "suffix:°") var cone_degrees: float = 100.0
@export_range(0.0, 90.0, 0.5, "suffix:°") var depth_degrees: float = 20.0
## Share of the sparks thrown the opposite way (the other blade's spray when two blades clash;
## 0 = one spray), and their speed relative to the main spray.
@export_range(0.0, 1.0, 0.01) var second_spray: float = 0.4
@export_range(0.0, 2.0, 0.01) var second_speed: float = 0.8
## Bounce the spray off a struck surface (a wall, the ground): the motion is mirrored on the
## surface and no spark flies into it. The surface's normal: degrees from straight up towards the
## front (0 = the ground, -90 = a wall in front).
@export var reflect: bool = false
@export_range(-180.0, 180.0, 0.5, "suffix:°") var surface_degrees: float = 0.0
## Launch speed, and how much slower the slowest sparks are (0 = all the same).
@export_range(0.0, 60.0, 0.1, "suffix:m/s") var speed: float = 11.0
@export_range(0.0, 1.0, 0.01) var speed_spread: float = 0.6

@export_group("Flight")
## Gravity on the sparks, m/s², and the share of speed lost per tick to the air.
@export_range(0.0, 40.0, 0.1, "suffix:m/s²") var gravity: float = 9.81
@export_range(0.0, 0.3, 0.001) var drag: float = 0.015
## Ticks a spark lives, and how much shorter the shortest lives are.
@export_range(2, 240) var life: int = 18
@export_range(0.0, 1.0, 0.01) var life_spread: float = 0.6
## Share of vertical speed kept when a spark hits the ground (0 = it dies there).
@export_range(0.0, 1.0, 0.01) var bounce: float = 0.3

@export_group("Look")
@export var colour: Colour = Colour.HOT:
	set(value):
		colour = value
		if value != Colour.CUSTOM:
			colours = preset_colours(value)
## Colours from hot to cool (used as they are with [constant Colour.CUSTOM]).
@export var colours: PackedColorArray = [
	Color8(255, 250, 228), Color8(255, 214, 92), Color8(246, 128, 28), Color8(150, 34, 10),
]
## Distance at which a spark has cooled fully, metres: it takes its colour by age or by distance,
## whichever is cooler (0 = by age only).
@export_range(0.0, 10.0, 0.01, "suffix:m") var cool_distance: float = 2.4
## Share of its life at which a spark takes each colour (same count as the colours).
@export var colour_stops: PackedFloat32Array = [0.0, 0.3, 0.6, 0.85]
## Length of the streak: how many ticks of travel it shows (motion blur in pixels), and how much
## shorter the shortest are (a mix of long streaks and short dots). A streak starts as a dot at the
## point and stretches as it flies.
@export_range(0.0, 6.0, 0.05) var streak_ticks: float = 3.0
@export_range(0.0, 1.0, 0.01) var streak_spread: float = 0.7
## A small, ragged glow at the point for the first ticks, and its radius in metres (0 = none).
@export_range(0, 10) var flash_ticks: int = 2
@export_range(0.0, 1.0, 0.005, "suffix:m") var flash_radius: float = 0.05
## The old four-pointed star instead of the glow.
@export var flash_star: bool = false
## Drawn in front of the character (a clash) or behind it.
@export var in_front: bool = true
## The pixels change every this many ticks (sparks are fast: on ones by default).
@export_range(1, 6) var step_ticks: int = 1
## Seed of the sparks' randomness.
@export var rng_seed: int = 5

## Ticks until the last spark is gone (the effect's length in the bake).
var length_ticks: int:
	get:
		return burst_ticks + life + 1


## The 4 colours of a preset, hot to cool (HOT for CUSTOM).
static func preset_colours(preset: Colour) -> PackedColorArray:
	var out := PackedColorArray()
	for c: Array in _PRESETS.get(preset, _PRESETS[Colour.HOT]):
		out.append(Color8(c[0], c[1], c[2]))
	return out


## Colours in use: the preset's, or [member colours] for CUSTOM.
func get_colours() -> PackedColorArray:
	return colours if colour == Colour.CUSTOM else preset_colours(colour)


func get_current_version() -> int:
	return 1
