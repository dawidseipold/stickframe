@tool
class_name SFExplosionSettings
extends SFVersionedResource
## Controls of a simulated explosion (docs/FX.md §4, issue #34). The explosion is a real fluid
## simulation (Dawid 2026-12-20: "realistic fire, then bake it"): fuel and heat are pushed out from
## a source on the ground, the fuel burns and expands the air (the blast), hot gas rises and curls,
## burnt fuel leaves soot that rises slowly, drifts and thins out. The bake shades it into the flat
## colours of the pixel look. Lengths in metres, times in gameplay ticks (60/s); the same settings
## and seed always give the same explosion.

@export_group("Grid")
## Size of one simulation cell, metres (smaller = finer flames, slower).
@export_range(0.02, 0.5, 0.005, "suffix:m") var cell_size: float = 0.07
## Simulated area, metres wide and high (the source is at the bottom centre, on the ground).
@export var area: Vector2 = Vector2(10.0, 10.0)
## Pressure solver passes per tick (more = rounder blast, slower).
@export_range(4, 80) var pressure_passes: int = 24

@export_group("Source")
## Radius of the source, metres, and the ticks it pours fuel and heat (the violent growth).
@export_range(0.05, 3.0, 0.01, "suffix:m") var source_radius: float = 0.5
@export_range(1, 30) var burst_ticks: int = 6
## Fuel added per tick at the source (more fuel = bigger fireball).
@export_range(0.0, 5.0, 0.01) var fuel_rate: float = 1.2
## Speed of the gas thrown out of the source, metres per tick.
@export_range(0.0, 1.0, 0.005, "suffix:m/tick") var burst_speed: float = 0.17
## Unevenness of the source (pockets of fuel, so the blast is never round).
@export_range(0.0, 1.0, 0.01) var lumpiness: float = 0.6

@export_group("Burning")
## Fuel burnt per tick where it is hot enough, and the heat it gives.
@export_range(0.0, 1.0, 0.005) var burn_rate: float = 0.09
@export_range(0.0, 20.0, 0.05) var heat: float = 4.0
## How much burning fuel expands the gas (the blast pushing outward).
@export_range(0.0, 2.0, 0.01) var expansion: float = 0.5
## Soot left by burnt fuel (the smoke).
@export_range(0.0, 4.0, 0.01) var soot: float = 1.2

@export_group("Motion")
## Upward pull of hot gas, and the downward weight of soot.
@export_range(0.0, 0.05, 0.0005) var buoyancy: float = 0.0045
@export_range(0.0, 0.05, 0.0005) var soot_weight: float = 0.0008
## Keeps and sharpens curls (vorticity confinement): the rolling, licking motion of real fire.
@export_range(0.0, 2.0, 0.01) var curl: float = 0.3
## Random push per tick on the hot gas (seeded), so flames flicker.
@export_range(0.0, 0.05, 0.0005) var flicker: float = 0.006
## Steady wind on the smoke, metres per tick.
@export var wind: Vector2 = Vector2(0.0, 0.0)

@export_group("Cooling")
## Share of heat lost per tick, and of soot.
@export_range(0.0, 0.3, 0.001) var cooling: float = 0.045
@export_range(0.0, 0.3, 0.001) var soot_fade: float = 0.022
## Ticks after which nothing is left (the effect's length).
@export_range(10, 600) var length_ticks: int = 160

@export_group("Look")
## Heat at which each fire colour starts, low to high (same count as [member colours]).
@export var heat_stops: PackedFloat32Array = [0.35, 0.9, 1.7, 3.0]
## Fire colours from the cool edge to the white-hot core (red: fire, not magma).
@export var colours: PackedColorArray = [
	Color8(214, 52, 14), Color8(248, 120, 20), Color8(255, 200, 56), Color8(255, 246, 206),
]
## Smoke and its darker rim; soot density at which smoke shows and below which it is the rim.
@export var smoke_colour: Color = Color8(126, 82, 70)
@export var smoke_rim: Color = Color8(92, 58, 52)
@export_range(0.0, 4.0, 0.01) var smoke_threshold: float = 0.18
@export_range(0.0, 4.0, 0.01) var rim_threshold: float = 0.32
## The pixels change every this many ticks (2 = on twos, like hand-drawn effects).
@export_range(1, 6) var step_ticks: int = 2
## Seed of the explosion's randomness.
@export var rng_seed: int = 3


func get_current_version() -> int:
	return 1
