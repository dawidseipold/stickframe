@tool
class_name SFWaterSettings
extends SFVersionedResource
## Controls of a water effect (docs/FX.md §4, issue #184): seeded 3D water particles with gravity,
## drag and a splash on the ground, emitted as a stream, a geyser, a breaking wave, a splash or an
## orb, and drawn as one smooth body of water (a metaball surface) in flat colours with foam where
## it is fast. Lengths in metres, speeds in metres per second, times in gameplay ticks (60/s). The
## same settings and seed always give the same water.

## How the water is thrown.
enum Shape {
	STREAM, ## A jet from the anchor point along the direction (a water whip, a hose).
	GEYSER, ## A column bursting up out of the ground.
	WAVE,   ## A breaking wave rolling forward along the ground.
	SPLASH, ## A burst in every direction from the anchor point.
	ORB,    ## A ball of water that swirls at the point, then bursts.
}

## Water colours: outline, shade, body, light, highlight, foam.
enum Colour {
	WATER,  ## Fresh blue water.
	SEA,    ## Deep sea green-blue.
	CLEAR,  ## Clear, pale cyan.
	POISON, ## Toxic green.
	CUSTOM, ## Your own [member colours].
}

const _PRESETS: Dictionary = {
	Colour.WATER: [[16, 40, 110], [30, 86, 186], [52, 134, 230], [110, 190, 250], [200, 236, 255], [250, 254, 255]],
	Colour.SEA: [[8, 40, 60], [16, 84, 110], [28, 128, 150], [70, 178, 186], [168, 230, 226], [244, 255, 252]],
	Colour.CLEAR: [[40, 90, 140], [90, 160, 210], [140, 206, 240], [190, 236, 252], [230, 250, 255], [255, 255, 255]],
	Colour.POISON: [[20, 54, 16], [40, 110, 28], [80, 170, 40], [140, 220, 70], [210, 250, 150], [246, 255, 230]],
}

@export_group("Shape")
@export var shape: Shape = Shape.STREAM
## Particles in all, and the ticks over which they leave.
@export_range(1, 6000) var count: int = 700
@export_range(1, 240) var emit_ticks: int = 18
## Where the water leaves: forward of the anchor, metres (geyser and wave measure along the ground).
@export_range(-5.0, 10.0, 0.01, "suffix:m") var start_distance: float = 0.3
## Main direction: degrees from straight up towards the front (90 = forward), and its spread.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var direction_degrees: float = 75.0
@export_range(0.0, 180.0, 0.5, "suffix:°") var spread_degrees: float = 6.0
## Launch speed, and how much slower the slowest drops are.
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var speed: float = 9.0
@export_range(0.0, 1.0, 0.01) var speed_spread: float = 0.25

@export_group("Wave")
## How fast the wave rolls forward, how high it rises, and how deep across it is.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var wave_speed: float = 5.0
@export_range(0.1, 5.0, 0.01, "suffix:m") var wave_height: float = 1.3
@export_range(0.1, 5.0, 0.01, "suffix:m") var wave_depth: float = 1.2

@export_group("Orb")
## Radius of the orb, ticks it holds before bursting, and the burst speed.
@export_range(0.05, 3.0, 0.01, "suffix:m") var orb_radius: float = 0.45
@export_range(0, 240) var orb_hold_ticks: int = 30
@export_range(0.0, 30.0, 0.1, "suffix:m/s") var burst_speed: float = 5.0

@export_group("Flight")
## Gravity on the water, m/s², and the share of speed lost per tick to the air.
@export_range(0.0, 40.0, 0.1, "suffix:m/s²") var gravity: float = 9.81
@export_range(0.0, 0.3, 0.001) var drag: float = 0.01
## Share of vertical speed kept when water hits the ground (the splash), and of speed along it.
@export_range(0.0, 1.0, 0.01) var bounce: float = 0.25
@export_range(0.0, 1.0, 0.01) var ground_slide: float = 0.6
## Ticks a drop lives, and how much shorter the shortest lives are.
@export_range(2, 400) var life: int = 50
@export_range(0.0, 1.0, 0.01) var life_spread: float = 0.4

@export_group("Look")
@export var colour: Colour = Colour.WATER:
	set(value):
		colour = value
		if value != Colour.CUSTOM:
			colours = preset_colours(value)
## Outline, shade, body, light, highlight, foam (used as they are with [constant Colour.CUSTOM]).
@export var colours: PackedColorArray = [
	Color8(16, 40, 110), Color8(30, 86, 186), Color8(52, 134, 230), Color8(110, 190, 250),
	Color8(200, 236, 255), Color8(250, 254, 255),
]
## Size of one drop where it joins the others, metres, and how thick the joined water must be to show.
@export_range(0.01, 0.5, 0.005, "suffix:m") var drop_radius: float = 0.1
@export_range(0.05, 0.95, 0.01) var surface: float = 0.45
## Speed above which water turns to white foam, m/s (0 = no foam).
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var foam_speed: float = 8.0
## Direction towards the light (fixed to the character), and how close to its mirror a surface must
## face to show the highlight (0 = never).
@export var light_direction: Vector3 = Vector3(-0.45, 0.8, 0.4)
@export_range(0.0, 1.0, 0.01) var highlight: float = 0.82
## A one-pixel outline in the darkest colour around the water.
@export var outline: bool = true
## Drawn in front of the character or behind it.
@export var in_front: bool = false
## The pixels change every this many ticks.
@export_range(1, 6) var step_ticks: int = 2
@export var rng_seed: int = 11

## Ticks until the last drop is gone (the effect's length in the bake).
var length_ticks: int:
	get:
		return emit_ticks + (orb_hold_ticks if shape == Shape.ORB else 0) + life + 1


## The colours of a preset: outline, shade, body, light, highlight, foam (WATER for CUSTOM).
static func preset_colours(preset: Colour) -> PackedColorArray:
	var out := PackedColorArray()
	for c: Array in _PRESETS.get(preset, _PRESETS[Colour.WATER]):
		out.append(Color8(c[0], c[1], c[2]))
	return out


## Colours in use: the preset's, or [member colours] for CUSTOM.
func get_colours() -> PackedColorArray:
	return colours if colour == Colour.CUSTOM else preset_colours(colour)


## Whether the water starts on the ground under the anchor (geyser, wave) rather than at a point.
func starts_on_ground() -> bool:
	return shape == Shape.GEYSER or shape == Shape.WAVE


func get_current_version() -> int:
	return 1
