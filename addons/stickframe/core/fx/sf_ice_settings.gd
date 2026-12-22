@tool
class_name SFIceSettings
extends SFVersionedResource
## Controls of an ice attack (docs/FX.md §4, issue #208, redone with Dawid 2026-12-20): real 3D
## crystals first (sharp faceted blades fanning out of clusters, or flying icicles), then shading
## in flat bands, then the bake. Crystals grow bigger than the character, irregular and leaning
## forward; when they break, a crack starts small at the bottom and suddenly spreads, the pieces
## (real 3D Voronoi cells) fall and a hard landing shatters them into tiny shards and powder. Cold
## mist, frost, drifting powder and glints make it feel cold; the ground clears soon after the
## break. Lengths in metres, times in gameplay ticks (60/s); the same settings and seed always give
## the same ice.

## The attacks (Dawid 2026-12-20: many kinds, as options).
enum Attack {
	WAVE,    ## Ever bigger clusters bursting out of the ground, heading forward and spreading sideways.
	CROWN,   ## Rings of huge blades around the caster, biggest nearest, leaning out.
	WALL,    ## One huge fan of blades bursting up in front, like a wall.
	RAIN,    ## A dense, fast rain of icicles falling ahead of the caster and sticking in.
	LANCE,   ## One big icicle charges high above the head, then shoots far and shatters on impact.
	BARRAGE, ## Many small icicles form around the caster and fire one after another at great speed.
	CLUSTER, ## A crystal hanging in the air at [member air_height], blades growing out of its centre every way.
	SPIKES,  ## A few great spikes shooting out of one root at the caster's feet, small ones round it.
}

## The rhythm of a wave, rain or barrage (Dawid: "tick tick tick" or "tick, pause, tick, pause").
enum Rhythm {
	CONTINUOUS, ## One step right after the other.
	STEPPED,    ## Steps in pairs or volleys with a pause between.
}

## How the ice ends.
enum Ending {
	SHATTER, ## Cracks from the bottom, breaks into real pieces that fall and shatter.
	MELT,    ## Sinks into the ground and shrinks.
}

## Where shattered pieces go.
enum Push {
	FALL, ## They come down where they are.
	SIDE, ## A shock front runs out from the caster and shoves them sideways (more hit feel).
}

## Ice colours, dark to light, then the glint (Dawid 2026-12-20: cyan by default).
enum Palette {
	CYAN,      ## Bright cyan ice.
	NATURAL,   ## Pale grey-teal, realistic.
	GLACIER,   ## Deep glacier blue.
	DARK_TEAL, ## Dark teal.
	FROST,     ## Grey-blue frost.
	CURSED,    ## Purple, cursed-looking ice.
	CUSTOM,    ## Your own [member colours].
}

const _PRESETS: Dictionary = {
	Palette.CYAN: [[10, 40, 70], [18, 82, 128], [30, 132, 180], [70, 184, 222], [140, 226, 246], [210, 248, 255], [255, 255, 255]],
	Palette.NATURAL: [[12, 26, 38], [24, 48, 64], [40, 76, 96], [66, 110, 132], [110, 156, 176], [170, 206, 220], [240, 250, 255]],
	Palette.GLACIER: [[8, 18, 48], [16, 40, 92], [30, 72, 140], [56, 112, 186], [104, 162, 222], [176, 214, 244], [245, 252, 255]],
	Palette.DARK_TEAL: [[6, 20, 24], [14, 40, 46], [26, 66, 74], [44, 98, 106], [80, 138, 146], [140, 186, 192], [230, 248, 250]],
	Palette.FROST: [[20, 38, 50], [38, 68, 84], [62, 102, 120], [100, 142, 158], [150, 186, 198], [206, 228, 236], [250, 253, 255]],
	Palette.CURSED: [[20, 10, 40], [44, 22, 84], [76, 44, 136], [112, 82, 186], [160, 132, 226], [214, 196, 250], [250, 245, 255]],
}

@export_group("Attack")
@export var attack: Attack = Attack.WAVE
## Rhythm of a wave, rain or barrage.
@export var rhythm: Rhythm = Rhythm.CONTINUOUS
## Size of the crystals and icicles (1 = as designed).
@export_range(0.1, 4.0, 0.01) var size: float = 1.0
## How far the attack reaches forward (1 = as designed, a wave about 13 m).
@export_range(0.1, 4.0, 0.01) var reach: float = 1.0
## How many clusters or icicles (1 = as designed).
@export_range(0.1, 4.0, 0.01) var density: float = 1.0
## Scale of the whole effect against the character: the attacks are designed round a 2.86 m
## figure; 0.6 fits the stickman (about 1.7 m), so the ice keeps the size Dawid approved (the biggest crystals two to three times the figure).
@export_range(0.1, 4.0, 0.01) var world_scale: float = 0.6
## How sharp the blades are: 1 = blocky blades, some broken off flat; more = thinner, tapering to a needle point.
@export_range(1.0, 4.0, 0.01) var sharpness: float = 1.0
## Steps of a wave.
@export_range(1, 20) var steps: int = 6
## Forward lean of the wave's clusters (outward for the crown) and of the spikes, degrees.
@export_range(0.0, 80.0, 0.5, "suffix:°") var lean_degrees: float = 38.0

## Height of a hanging cluster's centre above the ground.
@export_range(0.0, 40.0, 0.01, "suffix:m") var air_height: float = 4.0
## How long the pieces of a hanging cluster fly before they are gone; 0 = they fall to the ground
## and shatter there.
@export_range(0, 120, 1, "suffix:ticks") var air_fade_ticks: int = 0

@export_group("Timing")
## Ticks a cluster takes to burst out.
@export_range(1, 60) var grow_ticks: int = 7
## Ticks the full ice stands after the last cluster before it breaks.
@export_range(0, 600) var hold_ticks: int = 50
## Ticks from the first scratch to the pieces coming loose.
@export_range(2, 240) var crack_ticks: int = 45
## Ticks the lance charges before it fires.
@export_range(10, 900) var charge_ticks: int = 300

@export_group("Break")
@export var ending: Ending = Ending.SHATTER
@export var push: Push = Push.FALL
## Speed of the shock front with [constant Push.SIDE], m/s.
@export_range(1.0, 60.0, 0.1, "suffix:m/s") var front_speed: float = 14.0
## Ticks the frost and rubble take to clear after the break.
@export_range(1, 240) var clear_ticks: int = 30
## Ticks from the break until nothing is left of the ice; small, quick ice needs less.
@export_range(20, 300) var tail_ticks: int = 135

@export_group("Lance")
## Length of the lance, its height above the ground while charging, and where it hits.
@export_range(0.5, 10.0, 0.01, "suffix:m") var lance_length: float = 3.6
@export_range(0.5, 20.0, 0.01, "suffix:m") var lance_height: float = 5.6
@export_range(1.0, 40.0, 0.01, "suffix:m") var lance_distance: float = 11.8
## Strength of the impact: how hard the pieces are thrown and how much powder and mist it raises.
@export_range(0.0, 3.0, 0.01) var impact_strength: float = 1.0

@export_group("Surroundings")
## Frost patches on the ground under the ice.
@export var frost: bool = true
## Dark crack lines in the ground around the big clusters.
@export var ground_cracks: bool = true
## Rubble chunks round the roots and chips thrown up while it grows.
@export var rubble: bool = true
## Cold mist rolling along the ground (0 = none).
@export_range(0.0, 3.0, 0.01) var mist: float = 1.0
## Ice dust drifting in the cold air.
@export var powder: bool = true
## Twinkling glints on and around the ice.
@export var glints: bool = true

@export_group("Look")
@export var palette: Palette = Palette.CYAN:
	set(value):
		palette = value
		if value != Palette.CUSTOM:
			colours = preset_colours(value)
## Seven colours dark to light, the last is the glint (used as they are with [constant Palette.CUSTOM]).
@export var colours: PackedColorArray = [
	Color8(10, 40, 70), Color8(18, 82, 128), Color8(30, 132, 180), Color8(70, 184, 222),
	Color8(140, 226, 246), Color8(210, 248, 255), Color8(255, 255, 255),
]
## Direction towards the light in the camera's frame (x right, y up, z towards the viewer).
@export var light_direction: Vector3 = Vector3(-0.5, 0.7, 0.5)
## A one-pixel outline in the darkest colour around the big pieces of ice.
@export var outline: bool = true
## Drawn in front of the character or behind it (behind keeps the fighter readable).
@export var in_front: bool = false
## The pixels change every this many ticks.
@export_range(1, 6) var step_ticks: int = 2
@export var rng_seed: int = 11

## Ticks until the ice is gone (the effect's length in the bake).
var length_ticks: int:
	get:
		return int(SFIceSim.plan(self)[&"total"])


## The colours of a preset, dark to light then the glint (cyan for CUSTOM).
static func preset_colours(preset: Palette) -> PackedColorArray:
	var out := PackedColorArray()
	for c: Array in _PRESETS.get(preset, _PRESETS[Palette.CYAN]):
		out.append(Color8(c[0], c[1], c[2]))
	return out


## Colours in use: the preset's, or [member colours] for CUSTOM (padded to seven).
func get_colours() -> PackedColorArray:
	var out: PackedColorArray = colours.duplicate() if palette == Palette.CUSTOM else preset_colours(palette)
	if out.is_empty():
		out = preset_colours(Palette.CYAN)
	while out.size() < 7:
		out.append(out[out.size() - 1])
	return out


func get_current_version() -> int:
	return 2


## v1 (the first take, #182) to v2 (#208): the layouts become attacks, the old crystal controls go.
func _migrate_step(from: int) -> bool:
	if from == 1:
		var layout: int = int(take_legacy(&"layout", 0))
		attack = [Attack.WAVE, Attack.WALL, Attack.CROWN][clampi(layout, 0, 2)]
		var old_palette: int = int(take_legacy(&"colour", 0))
		palette = [Palette.CYAN, Palette.FROST, Palette.GLACIER, Palette.CURSED, Palette.CUSTOM][clampi(old_palette, 0, 4)]
		if colours.size() == 6:
			colours.append(Color.WHITE)
		light_direction = Vector3(-0.5, 0.7, 0.5)
		reach = 1.0  # was metres in v1, a multiplier now
		for gone: StringName in [&"count", &"start_distance", &"radius", &"cluster_height", &"depth_scatter",
				&"length_range", &"thickness", &"sides", &"tip", &"lean_spread", &"stagger_ticks", &"end_ticks",
				&"pieces", &"shatter_speed", &"shatter_gravity", &"glint"]:
			take_legacy(gone)
		return true
	return super._migrate_step(from)
