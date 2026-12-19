@tool
class_name SFGaitParams
extends SFVersionedResource
## How a generated walk or run cycle moves (#105, docs/ANIMATION_SYSTEM.md "Locomotion").
##
## Lengths are shares of the character's leg (hip joint to ankle), so one preset fits a tall and a
## short character; the speed comes from the leg too (Froude number, see [member froude]). The
## generator ([SFGaitGenerator]) turns these into one cycle of keys; the solver (#105 part 3)
## picks and blends cycles by speed.

## Arm behaviour in the cycle: SWING moves opposite to the leg on its side; HOLD keeps the arm of
## the base pose (a hand holding something doesn't swing, Dawid 2026-12-19).
enum Arm { SWING, HOLD }

## Name of the gait (walk, run...). The library looks cycles up by it.
@export var gait: StringName = &"walk"
## Speed as a Froude number v² / (g · leg). Humans walk comfortably around 0.25 and switch to a run
## near 0.5; runs sit around 1-3. Same Froude = the same-looking gait on any leg length.
@export_range(0.01, 10.0, 0.01) var froude: float = 0.25
## Gravity used for the speed and the cadence (m/s²). Real gravity (Dawid 2026-12-19: red's v44
## walk, about 0.53 s a step, matches it); the game's 1.8 g only acts in flights (#89).
@export_range(1.0, 40.0, 0.01, "suffix:m/s²") var cadence_gravity: float = 9.81
## Distance from one foot's contact to the other's, in leg lengths.
@export_range(0.1, 3.0, 0.01) var step_length: float = 0.75
## Share of the cycle each foot is on the ground. Over 0.5 = a walk (both feet down for a moment);
## under 0.5 = a run with an airborne moment; 0.5 = a run without one.
@export_range(0.2, 0.9, 0.01) var duty: float = 0.6
## Share of a standing foot's travel under the body that lies ahead of the hips: the foot lands
## this far in front and leaves the rest behind (the heel lifts to reach that far back).
@export_range(0.2, 0.8, 0.01) var front_share: float = 0.38
## Heel lift at toe-off, degrees: the foot rolls over the ball late in the stance. The heel also
## lifts by itself whenever the leg could not reach the ground otherwise.
@export_range(0.0, 80.0, 0.5) var heel_off: float = 20.0
## Toes up when the heel lands, degrees.
@export_range(0.0, 40.0, 0.5) var toe_up: float = 8.0
## Highest lift of the swinging foot above the ground, in leg lengths.
@export_range(0.0, 1.0, 0.005) var foot_lift: float = 0.06
## Share of the swing where the foot is highest.
@export_range(0.1, 0.9, 0.01) var lift_peak_at: float = 0.4
## Up-and-down of the hips over a step, in leg lengths (lowest at [member low_at]).
@export_range(0.0, 0.3, 0.001) var hip_bob: float = 0.03
## Share of a step (from a contact) where the hips are lowest: the down pose.
@export_range(0.0, 1.0, 0.01) var low_at: float = 0.15
## How much lower the hips ride than standing, in leg lengths (knees never locked).
@export_range(0.0, 0.5, 0.005) var crouch: float = 0.02
## Forward lean of the torso, degrees.
@export_range(-30.0, 60.0, 0.5) var lean: float = 3.0
## Pelvis turn about the up axis at the widest step, degrees; the chest turns the other way.
@export_range(0.0, 30.0, 0.5) var twist: float = 4.0
## Distance between the feet sideways, as a share of the base pose's stance.
@export_range(0.0, 2.0, 0.01) var width: float = 0.8
## Swing of a swinging arm forward and back from the base pose, degrees.
@export_range(0.0, 90.0, 0.5) var arm_swing: float = 18.0
## Extra elbow bend of a swinging arm, degrees.
@export_range(0.0, 120.0, 0.5) var elbow_bend: float = 10.0
@export var left_arm: Arm = Arm.SWING
@export var right_arm: Arm = Arm.SWING
## Drawings per second of the generated clip; every drawing is a key.
@export_range(1, 60) var rate: int = 24


## Speed in m/s for a leg of [param leg] metres.
func get_speed(leg: float) -> float:
	return sqrt(froude * cadence_gravity * leg)


## Seconds of one cycle (two steps) for a leg of [param leg] metres.
func get_cycle_time(leg: float) -> float:
	return 2.0 * step_length * leg / maxf(get_speed(leg), 1e-6)


## The comfortable walk most characters start from.
static func make_walk() -> SFGaitParams:
	return SFGaitParams.new()


## A run with a short airborne moment, arms bent and pumping.
static func make_run() -> SFGaitParams:
	var p := SFGaitParams.new()
	p.gait = &"run"
	p.froude = 1.4
	p.step_length = 1.35
	p.duty = 0.38
	p.foot_lift = 0.3
	p.lift_peak_at = 0.45
	p.hip_bob = 0.04
	p.low_at = 0.38
	p.crouch = 0.06
	p.lean = 12.0
	p.twist = 6.0
	p.width = 0.5
	p.arm_swing = 35.0
	p.elbow_bend = 75.0
	p.front_share = 0.3
	p.heel_off = 35.0
	p.toe_up = 0.0
	return p
