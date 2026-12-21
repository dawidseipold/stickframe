@tool
class_name SFLightningSettings
extends SFVersionedResource
## Controls of a lightning strike (docs/fx/lightning.md, issue #213): a port of ChatGPT's
## `Fulgur_Soft` Blender scene (Dawid 2026-12-21: "I want to choose the direction etc. in
## Stickframe"). Real 3D branching channels drawn as glowing tubes and rendered with HDR glow, then
## turned into flat colour bands at bake. Phases: a thin leader channel, the strike (a thick
## white-hot return stroke with a fan of branching bolts that re-strike on every flip), crawling
## ground arcs, floating ion sparks, thrown debris, then the fade. Lengths in metres, times in
## gameplay ticks (60/s). The same settings and seed always give the same lightning.

## Colour presets: the main glow colour; the other layers keep Fulgur's offsets to it.
enum Colour {
	VIOLET, ## Fulgur's own blue-violet.
	PURPLE,
	BLUE,
	WHITE,  ## White-blue, the default look of real lightning.
	CYAN,
	YELLOW,
	RED,
	GREEN,
	CUSTOM, ## Your own [member glow_colour].
}

const _PRESETS: Dictionary = {
	Colour.VIOLET: Color(0.33, 0.25, 1.0),
	Colour.PURPLE: Color(0.55, 0.25, 1.0),
	Colour.BLUE: Color(0.2, 0.42, 1.0),
	Colour.WHITE: Color(0.62, 0.72, 1.0),
	Colour.CYAN: Color(0.2, 0.9, 1.0),
	Colour.YELLOW: Color(1.0, 0.82, 0.2),
	Colour.RED: Color(1.0, 0.22, 0.16),
	Colour.GREEN: Color(0.3, 1.0, 0.36),
}

@export_group("Shape")
## Where the strike comes from: degrees from straight above towards the back (positive leans the
## channel so it comes down from behind the impact and hits forward; mirrored with the facing), and
## how far it turns towards or away from the camera.
@export_range(-80.0, 80.0, 0.5, "suffix:°") var direction_degrees: float = 0.0
@export_range(-80.0, 80.0, 0.5, "suffix:°") var depth_degrees: float = 0.0
## Length of the channel from the cloud to the impact.
@export_range(1.0, 60.0, 0.1, "suffix:m") var height: float = 12.0
## How jagged the channels are (0 = straight).
@export_range(0.0, 2.0, 0.01) var roughness: float = 1.0
## The fan of bolts round the main channel: how many, and how far their tops spread from it.
@export_range(0, 24) var fan_bolts: int = 7
@export_range(0.0, 20.0, 0.1, "suffix:m") var fan_spread: float = 2.6
## How far from the impact the fan bolts land (the crater ring).
@export_range(0.0, 10.0, 0.05, "suffix:m") var land_radius: float = 1.8
## Side branches per fan bolt, and their length.
@export_range(0, 12) var branches: int = 3
@export_range(0.1, 10.0, 0.05, "suffix:m") var branch_length: float = 1.3
## Thickness of the main channel during the strike (min, max per flip) and of the leader.
@export_range(0.005, 1.0, 0.005, "suffix:m") var core_radius_min: float = 0.06
@export_range(0.005, 1.0, 0.005, "suffix:m") var core_radius_max: float = 0.16
@export_range(0.002, 0.5, 0.001, "suffix:m") var leader_radius: float = 0.026
## Overall size (1 = Fulgur's scale, a 12 m channel and arcs about 4 m across).
@export_range(0.1, 5.0, 0.01) var scale: float = 1.0

@export_group("Timing")
## The thin leader channel before the strike, the strike with its re-strikes, and the fade (ground
## arcs and ions dying out). Fulgur: about 1 s, 3 s and 1 s.
@export_range(0, 600) var leader_ticks: int = 56
@export_range(1, 1200) var strike_ticks: int = 184
@export_range(0, 600) var fade_ticks: int = 60
## Ticks between new channel shapes (Fulgur re-strikes every second drawing at 30 fps = 4 ticks).
@export_range(1, 30) var flip_ticks: int = 4
## Drawings: one every this many ticks.
@export_range(1, 12) var step_ticks: int = 2

@export_group("Extras")
## Arcs crawling over the ground round the impact (most during the strike), and how far they reach.
@export var ground_arcs: bool = true
@export_range(0, 200) var ground_arc_count: int = 50
@export_range(0.1, 20.0, 0.05, "suffix:m") var ground_arc_reach: float = 3.0
## Small floating ion sparks near the ground after the strike.
@export var ions: bool = true
@export_range(0, 200) var ion_count: int = 30
## Dark rock chunks thrown up by the strike.
@export var debris: bool = true
@export_range(0, 500) var debris_count: int = 160
@export_range(0.0, 30.0, 0.1, "suffix:m/s") var debris_speed: float = 4.5

@export_group("Look")
@export var colour: Colour = Colour.VIOLET:
	set(value):
		colour = value
		if value != Colour.CUSTOM:
			glow_colour = preset_colour(value)
## The main glow colour (the branches); the core turns white-hot, outer layers go deeper.
@export var glow_colour: Color = Color(0.33, 0.25, 1.0)
## Brightness of the white-hot core and of the coloured layers (Fulgur's emission strengths).
@export_range(0.0, 100.0, 0.1) var core_strength: float = 37.0
@export_range(0.0, 50.0, 0.1) var glow_strength: float = 9.0
## The glow round everything bright (HDR bloom): strength and how wide it spreads.
@export_range(0.0, 8.0, 0.01) var bloom: float = 1.0
@export_range(0.0, 1.0, 0.01) var bloom_size: float = 0.7
## The bloom at bake relative to [member bloom] (art pixels need less glow to read).
@export_range(0.0, 2.0, 0.01) var bake_bloom: float = 0.45
## Flat colour bands at bake (no dithering, docs/STYLE.md), and the faintest glow kept.
@export_range(2, 12) var bands: int = 6
@export_range(0.0, 1.0, 0.01) var alpha_cut: float = 0.3
## Render this many times finer than the art pixels before averaging down.
@export_range(1, 4) var supersample: int = 2
## Drawn in front of the character (else behind).
@export var in_front: bool = false

@export_group("Seed")
@export var rng_seed: int = 7


static func preset_colour(c: Colour) -> Color:
	return _PRESETS.get(c, _PRESETS[Colour.VIOLET])


## Total length of the effect in ticks.
var length_ticks: int:
	get:
		return leader_ticks + strike_ticks + fade_ticks


## The layer colours derived from [member glow_colour] with Fulgur's hue and saturation offsets:
## core (pearl), glow (iris), mid (indigo), deep (cobalt), corona (ground arcs), ion.
func layer_colours() -> Dictionary:
	var base: Color = glow_colour
	var ref := Color(0.33, 0.25, 1.0)
	var out: Dictionary = {}
	var fulgur: Dictionary = {
		&"core": Color(0.32, 0.33, 1.0), &"glow": Color(0.33, 0.25, 1.0), &"mid": Color(0.12, 0.12, 1.0),
		&"deep": Color(0.065, 0.19, 1.0), &"corona": Color(0.39, 0.46, 1.0), &"ion": Color(0.73, 0.79, 1.0),
	}
	for key: StringName in fulgur:
		var c: Color = fulgur[key]
		var h: float = fposmod(c.h - ref.h + base.h, 1.0)
		var s: float = clampf(c.s * base.s / maxf(ref.s, 0.001), 0.0, 1.0)
		out[key] = Color.from_hsv(h, s, c.v * base.v / maxf(ref.v, 0.001))
	return out
