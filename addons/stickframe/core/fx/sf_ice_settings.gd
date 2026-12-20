@tool
class_name SFIceSettings
extends SFVersionedResource
## Controls of an ice effect (docs/FX.md §4, issue #182): real 3D crystals first, then shading,
## then the bake (Dawid 2026-12-20). Pointed prisms of random length, thickness and lean are laid
## out as a spike wave along the ground, a cluster or a ring around the anchor; they grow one after
## another, hold, then shatter into falling shards or melt away. Each facet is one flat colour from
## the fixed light. Lengths in metres, times in gameplay ticks (60/s); the same settings and seed
## always give the same ice.

## Layouts of the crystals.
enum Layout {
	SPIKES,  ## A wave of spikes bursting out of the ground forward, one after another.
	CLUSTER, ## A bunch of crystals bursting out of one point.
	RING,    ## A ring of crystals around the anchor, leaning in (an ice prison).
}

## How the ice ends.
enum Ending {
	SHATTER, ## The crystals break into shards that fly and fall.
	MELT,    ## The crystals shrink and sink.
}

## Ice colours, dark to light, then the glint.
enum Colour {
	ICE,      ## Cyan-blue ice.
	FROST,    ## White frost with pale blue shade.
	DEEP,     ## Deep blue glacier ice.
	DARK_ICE, ## Purple, cursed-looking ice.
	CUSTOM,   ## Your own [member colours].
}

const _PRESETS: Dictionary = {
	Colour.ICE: [[18, 44, 92], [34, 92, 160], [64, 150, 214], [120, 206, 240], [190, 240, 252], [255, 255, 255]],
	Colour.FROST: [[70, 96, 130], [120, 150, 186], [170, 200, 226], [210, 232, 246], [236, 248, 255], [255, 255, 255]],
	Colour.DEEP: [[8, 20, 64], [16, 46, 120], [28, 86, 176], [58, 132, 222], [130, 190, 246], [236, 250, 255]],
	Colour.DARK_ICE: [[28, 12, 54], [58, 26, 104], [96, 52, 160], [140, 100, 210], [200, 170, 246], [250, 240, 255]],
}

@export_group("Layout")
@export var layout: Layout = Layout.SPIKES
## Number of crystals.
@export_range(1, 200) var count: int = 9
## Where the ice starts, forward of the anchor (metres), and how far the spike wave reaches.
@export_range(-5.0, 10.0, 0.01, "suffix:m") var start_distance: float = 0.6
@export_range(0.1, 20.0, 0.01, "suffix:m") var reach: float = 3.0
## Radius of a cluster or a ring, metres; height of a cluster's point above the ground.
@export_range(0.0, 5.0, 0.01, "suffix:m") var radius: float = 0.9
@export_range(0.0, 5.0, 0.01, "suffix:m") var cluster_height: float = 0.0
## Sideways scatter of the spike wave across the depth, metres.
@export_range(0.0, 3.0, 0.01, "suffix:m") var depth_scatter: float = 0.4

@export_group("Crystals")
## Length of the shortest and the longest crystal, metres (the wave grows towards its end).
@export var length_range: Vector2 = Vector2(0.5, 1.6)
## Thickness: radius as a share of length.
@export_range(0.02, 0.5, 0.005) var thickness: float = 0.13
## Faces around a crystal.
@export_range(3, 10) var sides: int = 6
## Share of the length that is the pointed tip.
@export_range(0.05, 0.9, 0.01) var tip: float = 0.3
## Lean forward (spikes), outward (cluster) or inward (ring), degrees, and its random spread.
@export_range(-80.0, 80.0, 0.5, "suffix:°") var lean_degrees: float = 25.0
@export_range(0.0, 60.0, 0.5, "suffix:°") var lean_spread: float = 18.0

@export_group("Timing")
## Ticks one crystal takes to grow, and the delay between one crystal and the next.
@export_range(1, 60) var grow_ticks: int = 5
@export_range(0, 20) var stagger_ticks: int = 2
## Ticks the full ice stays before it ends.
@export_range(0, 600) var hold_ticks: int = 40
@export var ending: Ending = Ending.SHATTER
## Ticks the ending takes.
@export_range(1, 240) var end_ticks: int = 36

@export_group("Shatter")
## Pieces per crystal, their launch speed (m/s) and gravity (m/s²).
@export_range(1, 8) var pieces: int = 3
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var shatter_speed: float = 3.0
@export_range(0.0, 40.0, 0.1, "suffix:m/s²") var shatter_gravity: float = 14.0

@export_group("Look")
@export var colour: Colour = Colour.ICE:
	set(value):
		colour = value
		if value != Colour.CUSTOM:
			colours = preset_colours(value)
## Facet colours dark to light, then the glint (used as they are with [constant Colour.CUSTOM]).
@export var colours: PackedColorArray = [
	Color8(18, 44, 92), Color8(34, 92, 160), Color8(64, 150, 214), Color8(120, 206, 240),
	Color8(190, 240, 252), Color8(255, 255, 255),
]
## Direction towards the light (fixed to the character, docs/STYLE.md).
@export var light_direction: Vector3 = Vector3(-0.45, 0.8, 0.4)
## How close to the light's mirror direction a facet must be to show the glint (0 = never).
@export_range(0.0, 1.0, 0.01) var glint: float = 0.9
## A one-pixel outline in the darkest colour around the ice.
@export var outline: bool = true
## Drawn in front of the character or behind it (behind keeps the fighter readable).
@export var in_front: bool = false
## The pixels change every this many ticks.
@export_range(1, 6) var step_ticks: int = 2
@export var rng_seed: int = 7

## Ticks until the ice is gone (the effect's length in the bake).
var length_ticks: int:
	get:
		return (count - 1) * stagger_ticks + grow_ticks + hold_ticks + end_ticks + 1


## The colours of a preset, dark to light then the glint (ICE for CUSTOM).
static func preset_colours(preset: Colour) -> PackedColorArray:
	var out := PackedColorArray()
	for c: Array in _PRESETS.get(preset, _PRESETS[Colour.ICE]):
		out.append(Color8(c[0], c[1], c[2]))
	return out


## Colours in use: the preset's, or [member colours] for CUSTOM.
func get_colours() -> PackedColorArray:
	return colours if colour == Colour.CUSTOM else preset_colours(colour)


func get_current_version() -> int:
	return 1
