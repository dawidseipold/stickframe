@tool
class_name SFExplosionSettings
extends Resource
## Controls of a simulated explosion (docs/FX.md §4, issue #34): a source on the ground, a violent
## growth, readable masses of fire with tongues, a ground wave, then the fire breaks into forms and
## slower smoke takes over and thins out. Lengths in metres, times in gameplay ticks (60/s); the
## same settings and seed always give the same explosion. A character's effect family is a set of
## these (red: fire and explosions).

@export_group("Burst")
## Fire masses thrown out by the blast.
@export_range(4, 400) var puffs: int = 70
## Ticks over which the masses are thrown (the violent growth).
@export_range(1, 20) var burst_ticks: int = 5
## Starting speed of a mass, metres per tick (± [member speed_jitter]).
@export_range(0.0, 1.0, 0.005) var speed: float = 0.26
@export_range(0.0, 1.0, 0.01) var speed_jitter: float = 0.6
## How much the blast leans up (0 = all round, 1 = straight up). It starts on the ground, so
## nothing goes below it.
@export_range(0.0, 1.0, 0.01) var up_bias: float = 0.35
## Starting radius of a mass and how fast it swells, metres and metres per tick.
@export_range(0.02, 2.0, 0.01) var radius: float = 0.3
@export_range(0.0, 0.1, 0.001) var swell: float = 0.02
@export_range(0.05, 4.0, 0.01) var max_radius: float = 0.8

@export_group("Tongues")
## Thin fast jets of fire shooting up early (the spikes around the peak).
@export_range(0, 24) var tongues: int = 8
@export_range(0.0, 1.0, 0.005) var tongue_speed: float = 0.32
@export_range(0.02, 1.0, 0.01) var tongue_radius: float = 0.16

@export_group("Motion")
## Speed kept per tick (air drag).
@export_range(0.0, 0.5, 0.005) var drag: float = 0.085
## Upward pull of hot fire, metres per tick² at full heat.
@export_range(0.0, 0.02, 0.0002) var buoyancy: float = 0.0035
## Swirl of the masses, metres per tick², and the size of the swirls, metres.
@export_range(0.0, 0.02, 0.0002) var turbulence: float = 0.004
@export_range(0.1, 10.0, 0.05) var swirl_scale: float = 1.4

@export_group("Heat and smoke")
## Heat lost per tick (± [member cooling_jitter]); fire turns to smoke at [member smoke_at].
@export_range(0.001, 0.2, 0.001) var cooling: float = 0.02
@export_range(0.0, 1.0, 0.01) var cooling_jitter: float = 0.5
@export_range(0.0, 1.0, 0.01) var smoke_at: float = 0.22
## Ticks smoke lives after the fire is gone; it rises slowly, drifts and thins out.
@export_range(1, 400) var smoke_life: int = 70
@export_range(0.0, 0.02, 0.0002) var smoke_rise: float = 0.0008
@export var smoke_drift: Vector2 = Vector2(0.0015, 0.0)
## Ticks after which nothing is left (the effect's length).
@export_range(10, 600) var length_ticks: int = 150

@export_group("Ground wave")
## The flat wave running along the ground from the source.
@export var wave_enabled: bool = true
@export_range(0.0, 1.0, 0.005) var wave_speed: float = 0.22
@export_range(1, 60) var wave_ticks: int = 10

@export_group("Look")
## Heat at which each fire colour starts, low to high (same count as [member colours]).
@export var heat_stops: PackedFloat32Array = [0.25, 0.5, 0.8, 1.1]
## Fire colours from the cool edge to the white-hot core (red: fire, not magma).
@export var colours: PackedColorArray = [
	Color8(222, 60, 16), Color8(250, 128, 20), Color8(255, 206, 60), Color8(255, 246, 206),
]
## Smoke and its darker rim.
@export var smoke_colour: Color = Color8(126, 82, 70)
@export var smoke_rim: Color = Color8(92, 58, 52)
## Density at which smoke shows, and below which its edge is the rim.
@export_range(0.0, 2.0, 0.01) var smoke_threshold: float = 0.3
@export_range(0.0, 2.0, 0.01) var rim_threshold: float = 0.5
## The pixels change every this many ticks (2 = on twos, like hand-drawn effects).
@export_range(1, 6) var step_ticks: int = 2
## Seed of the explosion's randomness.
@export var rng_seed: int = 3
