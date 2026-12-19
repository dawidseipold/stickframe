@tool
class_name SFStepSettings
extends Resource
## Tunables of the automatic steps between keys ([SFFootStep], #102): how high and when a foot that
## changes place between two keys on the ground is lifted. A key can override them
## ([member SFKey.step_mode]).

## A foot that moves less than this along the ground (metres) between two keys shuffles instead of
## stepping: it stays down and glides, like a small weight shift.
@export_range(0.0, 0.5, 0.005, "suffix:m") var min_step: float = 0.08
## Share of the way between the keys where the foot leaves the ground and where it lands. Before
## and after, both feet are down (the weight moves over). Two feet that both change place step one
## after the other inside this window, the rear foot first.
@export_range(0.0, 1.0, 0.01) var lift_at: float = 0.1
@export_range(0.0, 1.0, 0.01) var land_at: float = 0.9
## Share of the foot's path where it is highest. Below 0.5 the foot rises quickly and comes down
## more slowly onto its spot, as in a real step.
@export_range(0.05, 0.95, 0.01) var peak_at: float = 0.4
## Height of the arc per metre of step at walking speed and at running speed (or faster). The
## speed is the step length over the time the foot is in the air; in between it blends.
@export_range(0.0, 2.0, 0.01) var walk_lift: float = 0.25
@export_range(0.0, 2.0, 0.01) var run_lift: float = 0.45
@export_range(0.1, 20.0, 0.1, "suffix:m/s") var walk_speed: float = 1.5
@export_range(0.1, 30.0, 0.1, "suffix:m/s") var run_speed: float = 5.0
## The automatic height stays between these (metres, how far the ankle rises above its straight
## path).
@export_range(0.0, 1.0, 0.005, "suffix:m") var min_height: float = 0.04
@export_range(0.0, 2.0, 0.005, "suffix:m") var max_height: float = 0.4
## How the foot moves along its path while in the air, unless that leg has its own inbetween mode
## on the key ([member SFKey.part_spacing]). Smooth: it leaves and lands softly.
@export var swing_spacing: StringName = SFEasing.SMOOTH
