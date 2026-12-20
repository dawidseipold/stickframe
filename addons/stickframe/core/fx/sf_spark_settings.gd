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

@export_group("Burst")
## Number of sparks, and the ticks over which they leave.
@export_range(1, 2000) var count: int = 60
@export_range(1, 30) var burst_ticks: int = 3
## Main direction: degrees from straight up towards the front (90 = forward, mirrored with the
## character's facing), and the width of the spray around it (180 = every direction).
@export_range(-180.0, 180.0, 0.5, "suffix:°") var direction_degrees: float = 60.0
@export_range(0.0, 180.0, 0.5, "suffix:°") var cone_degrees: float = 70.0
## Launch speed, and how much slower the slowest sparks are (0 = all the same).
@export_range(0.0, 60.0, 0.1, "suffix:m/s") var speed: float = 7.0
@export_range(0.0, 1.0, 0.01) var speed_spread: float = 0.7

@export_group("Flight")
## Gravity on the sparks, m/s², and the share of speed lost per tick to the air.
@export_range(0.0, 40.0, 0.1, "suffix:m/s²") var gravity: float = 9.81
@export_range(0.0, 0.3, 0.001) var drag: float = 0.03
## Ticks a spark lives, and how much shorter the shortest lives are.
@export_range(2, 240) var life: int = 22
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
## Share of its life at which a spark takes each colour (same count as the colours).
@export var colour_stops: PackedFloat32Array = [0.0, 0.18, 0.45, 0.75]
## Length of the streak: how many ticks of travel it shows (motion blur in pixels).
@export_range(0.0, 6.0, 0.05) var streak_ticks: float = 1.5
## A flat flash at the point for the first ticks, and its radius in metres (0 = none).
@export_range(0, 10) var flash_ticks: int = 2
@export_range(0.0, 1.0, 0.005, "suffix:m") var flash_radius: float = 0.12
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
