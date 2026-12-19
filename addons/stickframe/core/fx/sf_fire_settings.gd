@tool
class_name SFFireSettings
extends SFVersionedResource
## A fire power held in a weapon (docs/FX.md §3, issues #32 and #34): real fire simulated on the
## blade, turned into pixel fire only at the end (Dawid 2026-12-19). Generic: any character's
## weapon can carry it. Lengths in metres, times in ticks (60/s), speeds in art px per tick.

@export var enabled: bool = true

@export_group("Emission")
## Flames per tick from a blade at rest (small licks rising off it).
@export_range(0.0, 40.0, 0.1) var idle_rate: float = 6.0
## Flames per art pixel the tip travels in a swing (the swing leaves a thick burning band).
@export_range(0.0, 20.0, 0.05) var swing_density: float = 2.4
## Below this tip speed (relative to the hips) a swing adds no extra flames.
@export_range(0.0, 40.0, 0.1, "suffix:px/tick") var swing_threshold: float = 3.0
## Tip speed at which the swing band is at its widest.
@export_range(0.1, 80.0, 0.1, "suffix:px/tick") var swing_full_speed: float = 12.0
## Share of the blade, from the tip, that feeds the swing band (the tip carries the mass).
@export_range(0.05, 1.0, 0.01) var swing_reach: float = 1.0
## How strongly flames come from the tip rather than the middle (1 = even, more = tip).
@export_range(1.0, 6.0, 0.1) var tip_bias: float = 1.6
## Share of the blade's own speed a new flame keeps (low = the band stays where it was swept).
@export_range(0.0, 1.0, 0.01) var inherit: float = 0.12
## Random kick of a new flame (m/tick).
@export_range(0.0, 0.05, 0.0005) var spread: float = 0.004

@export_group("Motion")
## Upward pull of a hot flame (m/tick²); colder flames rise less.
@export_range(0.0, 0.01, 0.0001) var buoyancy: float = 0.0016
## Share of its speed a flame loses each tick.
@export_range(0.0, 0.5, 0.005) var drag: float = 0.07
## Strength of the swirling field (m/tick²).
@export_range(0.0, 0.01, 0.0001) var turbulence: float = 0.0012
## Size of the swirls (1/m: more = smaller swirls).
@export_range(0.5, 30.0, 0.1) var swirl_scale: float = 7.0

@export_group("Heat")
## Heat a flame loses per tick (lives about 1 / cooling ticks).
@export_range(0.005, 0.3, 0.001) var cooling: float = 0.04
## How much faster flames born at the blade base cool than those at the tip.
@export_range(1.0, 8.0, 0.1) var hilt_cooling: float = 3.5
## Random spread of the cooling (embers that last, tongues that die fast).
@export_range(0.0, 1.0, 0.01) var cooling_jitter: float = 0.6
## Radius of one flame (m).
@export_range(0.005, 0.3, 0.001, "suffix:m") var flame_size: float = 0.06
## How far a flame is drawn stretched behind itself, per tick of its own motion.
@export_range(0.0, 8.0, 0.05) var stretch: float = 3.0
## A swing-born flame is drawn smeared along the swing by this many ticks of the blade's speed.
@export_range(0.0, 4.0, 0.05) var streak_ticks: float = 0.9
## How much of that smear a flame keeps each tick.
@export_range(0.0, 1.0, 0.01) var streak_decay: float = 0.88
## Softening passes over the heat (melts flames into tongues and bands).
@export_range(0, 4) var soften_passes: int = 1
## Most flames alive at once.
@export_range(16, 8000) var max_flames: int = 4000
## The blade's own glow, 0-1: the dark core with a red-orange rim of a heated blade. Also the value
## the game reads as the weapon's heat.
@export_range(0.0, 1.0, 0.01) var heat: float = 0.9

@export_group("Look")
## Heat at which each colour starts, low to high (same count as [member colours]).
@export var heat_stops: PackedFloat32Array = [0.12, 0.32, 0.65, 1.2, 2.1]
## Pixel colours from the coolest edge to the white-hot core.
@export var colours: PackedColorArray = [
	Color8(110, 16, 12), Color8(196, 38, 14), Color8(246, 108, 18), Color8(255, 190, 48), Color8(255, 244, 196),
]
## The heated blade's rim colours: outer rim, inner rim.
@export var rim_colours: PackedColorArray = [Color8(236, 84, 20), Color8(140, 22, 12)]
## The fire's pixels change every this many ticks (2 = on twos, like hand-drawn fire).
@export_range(1, 6) var step_ticks: int = 2
## Seed of the flames' randomness.
@export var rng_seed: int = 7


func get_current_version() -> int:
	return 1
