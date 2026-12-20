@tool
class_name SFWindSettings
extends SFVersionedResource
## Controls of an air / wind effect (docs/FX.md §4, issue #186): seeded wind streaks (speed lines)
## flying as a gust, spinning in a tornado funnel or spreading as a shockwave ring, with optional
## dust kicked up from the ground. Drawn as one-pixel streaks in flat colours, brighter on the near
## side. Lengths in metres, speeds in metres per second, times in gameplay ticks (60/s). The same
## settings and seed always give the same wind.

## How the air moves.
enum Shape {
	GUST,    ## A wind blade of speed lines flying forward from the anchor point.
	TORNADO, ## A whirlwind funnel on the ground under the anchor, drifting forward.
	RING,    ## A shockwave of air spreading round the anchor point.
}

## Wind colours: near, middle, far streaks, then dark and light dust.
enum Colour {
	WIND,   ## Pale white-cyan air.
	STORM,  ## Grey storm air.
	NATURE, ## Green nature magic.
	DARK,   ## Dark violet magic.
	CUSTOM, ## Your own [member colours].
}

const _PRESETS: Dictionary = {
	Colour.WIND: [[250, 254, 255], [190, 226, 240], [120, 170, 196], [120, 96, 70], [176, 150, 112]],
	Colour.STORM: [[230, 232, 236], [160, 166, 178], [96, 102, 116], [90, 84, 78], [140, 132, 120]],
	Colour.NATURE: [[236, 255, 214], [150, 226, 120], [70, 150, 80], [96, 84, 50], [150, 136, 84]],
	Colour.DARK: [[236, 200, 255], [160, 100, 220], [80, 40, 130], [50, 36, 60], [96, 76, 110]],
}

@export_group("Shape")
@export var shape: Shape = Shape.GUST
## Streaks in all.
@export_range(1, 2000) var count: int = 40
## Ticks the wind blows, how long it takes to build up, and how long it takes to die away.
@export_range(1, 600) var active_ticks: int = 40
@export_range(0, 120) var grow_ticks: int = 6
@export_range(0, 120) var fade_ticks: int = 10
## Where the wind starts: forward of the anchor, metres.
@export_range(-5.0, 10.0, 0.01, "suffix:m") var start_distance: float = 0.4
## How long each streak is, as the ticks of motion it trails behind.
@export_range(1, 30) var trail_ticks: int = 5
## Streak width, pixels.
@export_range(1, 4) var width: int = 1

@export_group("Gust")
## Speed of the gust forward, how tall its blade is, and how much its middle leads (the crescent).
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var speed: float = 9.0
@export_range(0.05, 4.0, 0.01, "suffix:m") var gust_height: float = 0.8
@export_range(0.0, 2.0, 0.01, "suffix:m") var crescent: float = 0.35
## Up-and-down wobble of the streaks, metres.
@export_range(0.0, 1.0, 0.01, "suffix:m") var wobble: float = 0.05

@export_group("Tornado")
## Height of the funnel, its radius at the ground and at the top, how fast it spins (radians per
## tick), how fast the air rises, and how fast the funnel drifts forward.
@export_range(0.2, 8.0, 0.01, "suffix:m") var tornado_height: float = 2.4
@export_range(0.0, 2.0, 0.01, "suffix:m") var base_radius: float = 0.12
@export_range(0.05, 4.0, 0.01, "suffix:m") var top_radius: float = 0.85
@export_range(0.0, 1.5, 0.01) var spin: float = 0.3
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var rise: float = 1.6
@export_range(-10.0, 10.0, 0.1, "suffix:m/s") var drift: float = 0.6

@export_group("Ring")
## How far the shockwave spreads, and how long each arc is (degrees).
@export_range(0.1, 10.0, 0.01, "suffix:m") var ring_radius: float = 2.0
@export_range(1.0, 120.0, 0.5, "suffix:°") var arc_degrees: float = 22.0

@export_group("Dust")
## Dust puffs kicked up from the ground (0 = none), their size, how fast they rise, and their life.
@export_range(0, 400) var dust_count: int = 24
@export_range(0.01, 0.5, 0.005, "suffix:m") var dust_size: float = 0.08
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var dust_rise: float = 0.8
@export_range(2, 240) var dust_life: int = 28

@export_group("Look")
@export var colour: Colour = Colour.WIND:
	set(value):
		colour = value
		if value != Colour.CUSTOM:
			colours = preset_colours(value)
## Near, middle and far streaks, then dark and light dust (used as they are with CUSTOM).
@export var colours: PackedColorArray = [
	Color8(250, 254, 255), Color8(190, 226, 240), Color8(120, 170, 196), Color8(120, 96, 70), Color8(176, 150, 112),
]
## Drawn in front of the character or behind it.
@export var in_front: bool = false
## The pixels change every this many ticks.
@export_range(1, 6) var step_ticks: int = 2
@export var rng_seed: int = 5

## Ticks until the wind and its dust are gone (the effect's length in the bake).
var length_ticks: int:
	get:
		return active_ticks + fade_ticks + (dust_life if dust_count > 0 else 0) + 1


## The colours of a preset: near, middle, far, dark dust, light dust (WIND for CUSTOM).
static func preset_colours(preset: Colour) -> PackedColorArray:
	var out := PackedColorArray()
	for c: Array in _PRESETS.get(preset, _PRESETS[Colour.WIND]):
		out.append(Color8(c[0], c[1], c[2]))
	return out


## Colours in use: the preset's, or [member colours] for CUSTOM.
func get_colours() -> PackedColorArray:
	return colours if colour == Colour.CUSTOM else preset_colours(colour)


## Whether the wind starts on the ground under the anchor (tornado) rather than at a point.
func starts_on_ground() -> bool:
	return shape == Shape.TORNADO


func get_current_version() -> int:
	return 1
