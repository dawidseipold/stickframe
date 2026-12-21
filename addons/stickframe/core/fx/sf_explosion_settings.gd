@tool
class_name SFExplosionSettings
extends SFVersionedResource
## Controls of a simulated explosion (docs/FX.md §4, issues #34 and #174). The explosion is a real
## 3D fluid simulation run on the GPU (Dawid 2026-12-20: "realistic fire, then bake it"): two bursts
## of fast particles thrown out of an emitter carry velocity, heat and fuel into the air; the fuel
## burns, hot gas rises and rolls into a mushroom, burnt fuel leaves soot that wraps the fire and
## stays as smoke. A character in the way pushes the gas. The bake ray-marches the volume and
## shades it into the flat colour bands of the pixel look.
##
## Lengths in metres, speeds in metres per second, times in gameplay ticks (60/s). The same
## settings and seed always give the same explosion. Defaults are the look Dawid picked (round R4).

## Emitter shapes.
enum Shape {
	DISC,   ## A flat cylinder: particles leave its top (and a share its side) along the normal.
	SPHERE, ## A ball: particles leave in every direction (a blast all around).
}

## Natural flame colours (Dawid 2026-12-20: "all the natural fire colours, free choice").
enum Flame {
	RED_ORANGE, ## Ordinary fire: dark red edge, orange body, yellow-white core.
	YELLOW,     ## Sodium-like yellow flame.
	WHITE,      ## White-hot (magnesium-like).
	BLUE,       ## Hot blue flame (gas, copper chloride); glows brighter.
	GREEN,      ## Green flame (copper, boron).
	VIOLET,     ## Violet flame (potassium).
	CUSTOM,     ## Your own colours: [member fire_colours] as you set them.
}

const _FLAMES: Dictionary = {
	Flame.RED_ORANGE: [[92, 14, 6], [150, 26, 8], [196, 46, 10], [228, 82, 14], [246, 124, 26], [252, 168, 48], [255, 210, 104], [255, 240, 196]],
	Flame.YELLOW: [[110, 40, 6], [170, 70, 10], [214, 110, 16], [240, 150, 24], [252, 190, 40], [255, 220, 80], [255, 240, 140], [255, 252, 214]],
	Flame.WHITE: [[90, 70, 60], [140, 120, 104], [186, 168, 150], [214, 200, 186], [232, 224, 214], [244, 240, 234], [250, 248, 246], [255, 255, 255]],
	Flame.BLUE: [[10, 16, 70], [18, 36, 130], [26, 66, 186], [40, 104, 226], [72, 148, 250], [120, 190, 255], [180, 224, 255], [236, 248, 255]],
	Flame.GREEN: [[10, 50, 14], [18, 92, 22], [30, 140, 34], [56, 186, 48], [96, 222, 70], [150, 244, 110], [204, 252, 170], [242, 255, 228]],
	Flame.VIOLET: [[44, 8, 64], [76, 14, 112], [112, 26, 160], [148, 46, 204], [182, 82, 236], [212, 128, 250], [236, 182, 255], [252, 234, 255]],
}
## Glow multiplier of each preset (hotter flames read brighter).
const _FLAME_GLOW: Dictionary = {Flame.RED_ORANGE: 1.0, Flame.YELLOW: 1.1, Flame.WHITE: 1.5, Flame.BLUE: 1.3, Flame.GREEN: 1.1, Flame.VIOLET: 1.1}

@export_group("Grid")
## Size of one simulation cell in the bake, metres (smaller = finer billows, much slower).
@export_range(0.02, 0.5, 0.005, "suffix:m") var cell_size: float = 0.05
## Size of one cell in the cheap editor preview, metres.
@export_range(0.05, 0.5, 0.005, "suffix:m") var preview_cell_size: float = 0.15
## Simulated space: width, height, depth in metres. The emitter sits on the ground in the middle.
@export var area: Vector3 = Vector3(9.6, 22.4, 9.6)
## How far forward of the emitter's ground point the simulated space is centred, metres (skills
## that blast forward or burst ahead need their space in front, not half of it behind).
@export_range(-20.0, 20.0, 0.05, "suffix:m") var area_shift: float = 0.0
## Pressure solver passes per tick (more = rounder, more incompressible billows, slower).
@export_range(4, 120) var pressure_passes: int = 60
## Ticks after which the effect ends (its length in the bake).
@export_range(10, 1200) var length_ticks: int = 480

@export_group("Emitter")
@export var shape: Shape = Shape.DISC
## Radius of the emitter and the height of the disc, metres.
@export_range(0.05, 5.0, 0.01, "suffix:m") var emitter_radius: float = 1.0
@export_range(0.0, 2.0, 0.01, "suffix:m") var emitter_height: float = 0.04
## How much the disc's side emits compared with its top, per square metre (outward spread at the
## ground; 0 = only upward).
@export_range(0.0, 1.0, 0.01) var side_emission: float = 0.3
## Direction of the blast: degrees from straight up towards the front (90 = sideways forward,
## mirrored with the character's facing).
@export_range(-180.0, 180.0, 0.5, "suffix:°") var tilt_degrees: float = 0.0
## Turns the blast round the vertical, degrees (0 = in the side view's plane, +90 = straight at
## its viewer): aims it in 3D.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var turn_degrees: float = 0.0
## Where the emitter is relative to the anchor: forward and up, metres.
@export var offset: Vector2 = Vector2.ZERO
## Radius of each particle where it pushes the gas, metres.
@export_range(0.02, 1.0, 0.01, "suffix:m") var particle_radius: float = 0.16
## Gravity on the particles, m/s² (they slow down and fall while the gas keeps rising).
@export_range(0.0, 30.0, 0.01, "suffix:m/s²") var particle_gravity: float = 9.81
## Particles that hit the ground stop (no burning line along the floor).
@export var stop_on_ground: bool = true

@export_group("Burst A (jet)")
@export_range(0, 20000) var a_count: int = 3000
## First and last tick the burst emits, and how long one particle lives (ticks).
@export_range(0, 240) var a_start: int = 6
@export_range(0, 240) var a_end: int = 21
@export_range(1, 240) var a_life: int = 24
## Speed along the emitter normal and a random spread, m/s.
@export_range(0.0, 100.0, 0.1, "suffix:m/s") var a_speed: float = 12.0
@export_range(0.0, 50.0, 0.1, "suffix:m/s") var a_spread: float = 0.0

@export_group("Burst B (spray)")
@export_range(0, 20000) var b_count: int = 1500
@export_range(0, 240) var b_start: int = 11
@export_range(0, 240) var b_end: int = 46
@export_range(1, 240) var b_life: int = 36
@export_range(0.0, 100.0, 0.1, "suffix:m/s") var b_speed: float = 8.5
@export_range(0.0, 50.0, 0.1, "suffix:m/s") var b_spread: float = 1.5

@export_group("Burning")
## Fuel each particle leaves in the gas (more = longer fire).
@export_range(0.0, 10.0, 0.01) var fuel: float = 3.0
## Heat above which fuel burns, fuel burnt per tick, and the heat one unit of fuel gives.
@export_range(0.0, 2.0, 0.01) var ignite_heat: float = 0.2
@export_range(0.0, 0.1, 0.0001) var burn_rate: float = 0.0025
@export_range(0.0, 20.0, 0.05) var burn_heat: float = 3.0
## Share of heat lost per tick (lower = the fire glows longer).
@export_range(0.0, 0.1, 0.0005) var cooling: float = 0.004

@export_group("Motion")
## Upward pull of hot gas per unit of heat, m/s².
@export_range(0.0, 10.0, 0.01, "suffix:m/s²") var buoyancy: float = 0.63
## Keeps and sharpens curls (vorticity confinement): the rolling of the billows.
@export_range(0.0, 1.0, 0.005) var curl: float = 0.18
## Random swirl on the hot gas (seeded) and the size of its swirls, metres.
@export_range(0.0, 0.5, 0.005) var turbulence: float = 0.05
@export_range(0.05, 3.0, 0.01, "suffix:m") var turbulence_size: float = 0.3
## Steady wind on the smoke, m/s (positive = forward).
@export_range(-20.0, 20.0, 0.1, "suffix:m/s") var wind: float = 0.0
## Share of sideways speed kept at the ground each tick.
@export_range(0.0, 1.0, 0.01) var ground_grip: float = 0.9

@export_group("Smoke")
## Soot made by burning fuel (the dark smoke wrapping the fire).
@export_range(0.0, 20.0, 0.05) var soot_from_fire: float = 4.0
## Soot thrown out with the particles themselves.
@export_range(0.0, 5.0, 0.01) var soot_at_source: float = 0.3
## Share of soot lost per tick (lower = the smoke hangs longer).
@export_range(0.0, 0.05, 0.0001) var smoke_fade: float = 0.0005
## Downward weight of cold soot, m/s² (0 = smoke keeps rising with the gas).
@export_range(0.0, 5.0, 0.01, "suffix:m/s²") var smoke_weight: float = 0.0
## How thick the smoke looks (light absorbed per unit of soot per metre).
@export_range(0.1, 40.0, 0.1) var smoke_density: float = 4.0

@export_group("Character")
## The character's side silhouette pushes the gas with its own speed (over the whole depth).
@export var pushed_by_character: bool = true
## How strongly: 1 = the gas inside the silhouette takes the body's speed at once.
@export_range(0.0, 1.0, 0.01) var push_strength: float = 0.8

@export_group("Look")
## Flame colour: a natural preset, or CUSTOM for your own [member fire_colours]. Picking a preset
## fills [member fire_colours] with it.
@export var flame: Flame = Flame.RED_ORANGE:
	set(value):
		flame = value
		if value != Flame.CUSTOM:
			fire_colours = flame_colours(value)
## Brightness of the glow and its curve (higher power = hotter core stands out).
@export_range(0.0, 100.0, 0.1) var glow: float = 16.0
@export_range(0.5, 5.0, 0.05) var glow_power: float = 2.5
## Heat at which gas starts and is fully glowing; the core multiplier (whiter core above 1).
@export_range(0.0, 2.0, 0.005) var glow_start: float = 0.114
@export_range(0.0, 4.0, 0.005) var glow_full: float = 1.0
@export_range(0.5, 3.0, 0.01) var core: float = 1.25
## Light on the smoke: direction (towards the light), strength, and ambient.
@export var light_direction: Vector3 = Vector3(-0.5, 0.8, 0.35)
@export_range(0.0, 4.0, 0.01) var light: float = 0.5
@export_range(0.0, 2.0, 0.01) var ambient: float = 0.1
## Fire brightness (0..1, after tone mapping) at which each fire colour starts, dim to bright.
@export var fire_stops: PackedFloat32Array = [0.06, 0.13, 0.22, 0.33, 0.46, 0.6, 0.75, 0.9]
## Fire colours from the dim edge to the hottest core (used as they are with [constant Flame.CUSTOM]).
@export var fire_colours: PackedColorArray = [
	Color8(92, 14, 6), Color8(150, 26, 8), Color8(196, 46, 10), Color8(228, 82, 14),
	Color8(246, 124, 26), Color8(252, 168, 48), Color8(255, 210, 104), Color8(255, 240, 196),
]
## Smoke brightness (light it gets, 0..1) at which each smoke colour starts, dark to light.
@export var smoke_stops: PackedFloat32Array = [0.0, 0.25, 0.45]
@export var smoke_colours: PackedColorArray = [Color8(18, 16, 18), Color8(30, 27, 28), Color8(46, 40, 40)]
## Opacity below which smoke is not drawn (its thin edge).
@export_range(0.0, 1.0, 0.01) var smoke_threshold: float = 0.35
## The pixels change every this many ticks (2 = on twos, like hand-drawn effects).
@export_range(1, 6) var step_ticks: int = 2
## Seed of the explosion's randomness.
@export var rng_seed: int = 3


## The 8 colours of a flame preset, dim to hot (RED_ORANGE for CUSTOM).
static func flame_colours(preset: Flame) -> PackedColorArray:
	var out := PackedColorArray()
	for c: Array in _FLAMES.get(preset, _FLAMES[Flame.RED_ORANGE]):
		out.append(Color8(c[0], c[1], c[2]))
	return out


## Fire colours in use: the preset's, or [member fire_colours] for CUSTOM.
func get_fire_colours() -> PackedColorArray:
	return fire_colours if flame == Flame.CUSTOM else flame_colours(flame)


## Glow brightness in use ([member glow] times the preset's multiplier).
func get_glow() -> float:
	return glow * float(_FLAME_GLOW.get(flame, 1.0))


func get_current_version() -> int:
	return 2


## Version 1 was the 2D grid explosion (#34): its controls have no 3D meaning, so the new defaults
## are used; only the length, the drawing step and the seed carry over.
func _migrate_step(from: int) -> bool:
	if from == 1:
		var fresh := SFExplosionSettings.new()
		for same: StringName in [&"cell_size", &"area", &"pressure_passes", &"buoyancy", &"curl", &"wind", &"cooling", &"smoke_threshold"]:
			set(same, fresh.get(same))
		for old: StringName in [&"burst_ticks", &"fuel_rate", &"burst_speed", &"lumpiness", &"heat",
				&"expansion", &"soot", &"soot_weight", &"flicker", &"soot_fade", &"heat_stops",
				&"colours", &"smoke_colour", &"smoke_rim", &"rim_threshold", &"source_radius"]:
			take_legacy(old)
		return true
	return super._migrate_step(from)
