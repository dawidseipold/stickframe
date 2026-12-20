@tool
class_name SFPhysicsTuning
extends SFVersionedResource
## Tunables of the authoring physics (docs/PHYSICS.md §1-3). Units: m, kg, N, N·m, s, degrees.
## Defaults come from the MuJoCo prototype (tools/physics_proto/tuning.json, PR #60); names match it.
## Shared by the editor (MuJoCo) and the runtime (Jolt), so both use the same masses and strengths.

## Muscle groups. Every humanoid joint belongs to one (docs/PHYSICS.md §2).
const GROUPS: Array[StringName] = [&"neck", &"trunk", &"shoulder", &"elbow", &"wrist", &"hip", &"knee", &"ankle"]
## Body segments with a share of the body mass (docs/PHYSICS.md §1).
const SEGMENTS: Array[StringName] = [&"head", &"trunk", &"upper_arm", &"forearm_hand", &"thigh", &"shin_foot"]

@export_group("World")
## Game gravity relative to Earth's 9.81 m/s² (Dawid 2026-12-15: 1.8, snappier jumps and falls).
@export_range(0.1, 5.0, 0.01) var gravity_scale: float = 1.8
## Scale muscle strength and stiffness with gravity, so a pose that holds on Earth still holds.
@export var scale_strength_with_gravity: bool = true
@export_range(1, 50) var substeps: int = 10
@export_range(1, 240) var ticks_per_second: int = 60
## Extra solver passes that stop planted feet from creeping on the floor (MuJoCo's soft contacts
## let them slide ~1 cm in 2 s without it; with 3 it is ~1 mm). Not in the prototype.
@export_range(0, 20) var noslip_iterations: int = 3

@export_group("Character")
## Per-character strength factor over a real human (Dawid 2026-12-15: 3.3, so red's 5 kg sword
## feels like 1.5 kg to us). Scales every torque limit, not the stiffness.
@export_range(0.1, 10.0, 0.01) var strength_multiplier: float = 3.3

@export_group("Body")
## Used when the character's SFBodyParams.mass is 0.
@export_range(1.0, 500.0, 0.1, "suffix:kg") var default_mass: float = 80.0
## Standard share of the body mass per segment, per side for limbs. Overridden per character by
## SFBodyParams.mass_distribution.
@export var mass_fraction: Dictionary[StringName, float] = {
	&"head": 0.08, &"trunk": 0.5, &"upper_arm": 0.03, &"forearm_hand": 0.02, &"thigh": 0.1, &"shin_foot": 0.06,
}
## Segment lengths used when SFBodyParams leaves them at 0.
@export var default_length: Dictionary[StringName, float] = {
	&"thigh": 0.44, &"shin": 0.43, &"ankle_height": 0.07, &"upper_arm": 0.3, &"forearm": 0.26,
	&"abdomen": 0.2, &"chest": 0.24, &"neck": 0.26, &"shoulder_width": 0.38, &"hip_width": 0.18,
}
## Contact shapes match the drawn stickman (big round head, thick limbs). They carry no mass.
@export var collision: Dictionary[StringName, float] = {
	&"head_radius": 0.2, &"head_center": 0.42, &"trunk_radius": 0.15, &"upper_arm_radius": 0.07,
	&"forearm_radius": 0.06, &"hand_radius": 0.06, &"thigh_radius": 0.09, &"shin_radius": 0.07,
}

@export_group("Muscles")
## Maximum torque of a real adult man per joint group, N·m (docs/PHYSICS.md §2).
@export var strength: Dictionary[StringName, float] = {
	&"neck": 30.0, &"trunk": 200.0, &"shoulder": 70.0, &"elbow": 60.0,
	&"wrist": 15.0, &"hip": 200.0, &"knee": 220.0, &"ankle": 130.0,
}
## The wrist is asymmetric: [member strength] "wrist" is the radial side (tips the blade up, toward
## the thumb), this is the ulnar side (tips it down, toward the little finger), N·m. Peleg 2025,
## docs/PHYSICS_REFERENCES.md §5 (Dawid 2026-12-18). Sideways (wr_z) uses "wrist".
@export var wrist_ulnar_strength: float = 27.0
## How tightly each group follows its key, N·m per radian. Neck 120 (#75: the neck holds the head
## 24/7, strong and stiff; 60 let the head wobble after every push).
@export var stiffness: Dictionary[StringName, float] = {
	&"neck": 120.0, &"trunk": 900.0, &"shoulder": 300.0, &"elbow": 150.0,
	&"wrist": 120.0, &"hip": 1200.0, &"knee": 1200.0, &"ankle": 1500.0,
}
## Motor damping as a fraction of stiffness (kv = damping_ratio_kv × kp).
@export_range(0.0, 1.0, 0.001) var damping_ratio_kv: float = 0.06
## Effort above this counts as "not possible for this body" (docs/PHYSICS.md §3).
@export_range(0.1, 2.0, 0.01) var effort_limit: float = 1.0

@export_group("Rest and endurance")
## Muscle tone at rest per group (docs/PHYSICS.md §4.1, #75): multiplies stiffness and damping, not
## strength. Below 1 = loose (arms swing and settle), 1 = holds firmly (neck, trunk, legs).
@export var rest_tone: Dictionary[StringName, float] = {
	&"neck": 1.0, &"trunk": 1.0, &"shoulder": 0.5, &"elbow": 0.5,
	&"wrist": 0.6, &"hip": 1.0, &"knee": 1.0, &"ankle": 1.0,
}
## Fatigue rate F per second of the three-compartment model (Frey-Law, Looft & Heitsman 2012,
## Table 1; wrist = hand/grip, neck and hip = their "general" values).
@export var fatigue_rate: Dictionary[StringName, float] = {
	&"neck": 0.0097, &"trunk": 0.00755, &"shoulder": 0.0182, &"elbow": 0.00912,
	&"wrist": 0.0098, &"hip": 0.0097, &"knee": 0.015, &"ankle": 0.00589,
}
## Recovery rate R per second, same source.
@export var recovery_rate: Dictionary[StringName, float] = {
	&"neck": 0.00091, &"trunk": 0.00075, &"shoulder": 0.00168, &"elbow": 0.00094,
	&"wrist": 0.00064, &"hip": 0.00091, &"knee": 0.00149, &"ankle": 0.00058,
}
## Rest pose rules (degrees): knee bend range, elbows never locked, wrists and neck near neutral.
@export_range(0.0, 90.0, 0.1) var rest_knee_min: float = 8.0
@export_range(0.0, 90.0, 0.1) var rest_knee_max: float = 25.0
@export_range(0.0, 90.0, 0.1) var rest_elbow_min: float = 8.0
@export_range(0.0, 90.0, 0.1) var rest_wrist_max: float = 25.0
@export_range(0.0, 90.0, 0.1) var rest_neck_max: float = 15.0
## Seconds to blend from the current pose into the rest pose (handover after a get-up).
@export_range(0.0, 5.0, 0.01, "suffix:s") var rest_settle_time: float = 0.6

@export_group("Default weapon")
## Used when the character's SFWeapon has no mass. Red's slab sword: 5 kg, tip-heavy.
@export_range(0.0, 50.0, 0.01, "suffix:kg") var sword_mass: float = 5.0
@export_range(0.0, 1.0, 0.01, "suffix:m") var sword_grip_length: float = 0.2
@export_range(0.0, 3.0, 0.01, "suffix:m") var sword_blade_length: float = 1.0
## Share of the blade mass in its outer half.
@export_range(0.0, 1.0, 0.01) var sword_tip_heavy_share: float = 0.65
## Share of the weapon mass in the grip.
@export_range(0.0, 1.0, 0.01) var sword_grip_mass_share: float = 0.08
## Hammer grip: degrees between the forearm and the blade at a neutral wrist.
@export_range(0.0, 180.0, 0.1) var grip_neutral_angle: float = 100.0
## How far the wrist tips the blade down (little finger) / up (thumb) / sideways.
@export_range(0.0, 90.0, 0.1) var grip_ulnar_limit: float = 35.0
@export_range(0.0, 90.0, 0.1) var grip_radial_limit: float = 20.0
@export_range(0.0, 90.0, 0.1) var grip_side_limit: float = 40.0

@export_group("Wobble")
## The wrist's damping is set from the weapon's inertia so it swings with this damping ratio
## (0.13 = each swing ~66 % of the previous one).
@export_range(0.0, 1.0, 0.01) var wobble_damping_ratio: float = 0.13
## When the blade lags its key, the elbow turns to carry it back (degrees per degree, capped).
@export_range(0.0, 2.0, 0.01) var arm_assist: float = 0.6
@export_range(0.0, 180.0, 0.1) var arm_assist_max: float = 70.0

@export_group("Balance")
## Human reaction delay before the balance response starts, s.
@export_range(0.0, 1.0, 0.01, "suffix:s") var reaction_delay: float = 0.12
## Ankle strategy: degrees per metre of capture-point error, forward and sideways.
@export var ankle_gain: float = 45.0
@export var ankle_gain_lat: float = -45.0
## Hip strategy through the spine, degrees per metre (0 = off).
@export var trunk_gain: float = 0.0
## Step when the capture point is closer than this to the edge of the support (m; 0 = at the edge).
@export var comfort_margin: float = 0.0
## How far ahead the capture point looks (1 = classic capture point).
@export_range(0.0, 3.0, 0.01) var capture_lookahead: float = 1.0
## How far the stance legs may push the pelvis towards the support centre, m.
@export_range(0.0, 0.5, 0.01, "suffix:m") var pelvis_reach: float = 0.1
## Virtual force through the stance legs that pushes the centre of mass back.
@export_range(0.0, 5.0, 0.01) var force_gain: float = 1.0
## Stance hips keep the pelvis upright: stiffness and damping.
@export var posture_kp: float = 200.0
@export var posture_kd: float = 350.0
## The stance legs aim the pelvis back at the heading it started with (#54). Off = keep whatever
## heading it drifted to, as the prototype did: a staggered stance or a weapon held in front then
## slowly turns the character on the spot (on the real body 45° in 2.6 s).
@export var heading_hold: bool = true
## Physics substeps between two runs of the controller.
@export_range(1, 50) var control_every: int = 5

@export_group("Step")
@export_range(0.05, 1.0, 0.01, "suffix:s") var step_duration: float = 0.18
@export_range(0.0, 0.5, 0.01, "suffix:m") var step_lift: float = 0.1
## The foot lands this far beyond the predicted capture point.
@export_range(0.0, 0.5, 0.01, "suffix:m") var step_overshoot: float = 0.06
@export_range(0.0, 1.0, 0.01, "suffix:m") var step_min_width: float = 0.16
## Largest sideways distance between the feet after a step (9 = no limit).
@export_range(0.0, 9.0, 0.01, "suffix:m") var step_max_width: float = 9.0
@export_range(0.0, 2.0, 0.01, "suffix:m") var step_max_length: float = 0.55
## Minimum time between a touchdown and the next step.
@export_range(0.0, 1.0, 0.01, "suffix:s") var step_cooldown: float = 0.08
## Share of the swing during which the landing spot is still re-aimed.
@export_range(0.0, 1.0, 0.01) var step_retarget_until: float = 0.6
## How much the stance leg keeps fighting the fall during a step (0 = not at all).
@export_range(0.0, 1.0, 0.01) var step_stance_feedback: float = 0.0

@export_group("Anticipation")
## People set their feet before they lift a load in front, they don't wait to lose balance (Dawid
## 2026-12-18): when the keys move the centre of mass forward so far that the ankles would need
## more than [member anticipation_effort] of their strength, the stabiliser starts from a stance
## with the foot opposite the loaded arm forward and proposes that step to the animator; the loaded
## shoulder turns back and the free arm moves back as a counterweight while the load comes.
@export var anticipation_enabled: bool = true
## Extra ankle effort (share of both ankles' strength) from which the stance is changed.
@export_range(0.0, 1.0, 0.01) var anticipation_effort: float = 0.1
## How far the opposite foot leads the other one in that stance, m (red's guard: 0.24).
@export_range(0.0, 1.0, 0.01, "suffix:m") var anticipation_stagger: float = 0.24
## How far the loaded shoulder turns back (spine twist), degrees, reached when the load arrives.
@export_range(0.0, 45.0, 0.1) var anticipation_twist: float = 15.0
## The free arm as a counterweight (Dawid 2026-12-18): degrees added to its keys per joint (without
## the side suffix): sh_y < 0 swings it back, sh_x > 0 out to the side, el bends the elbow.
@export var anticipation_free_arm: Dictionary[String, float] = {"sh_y": -35.0, "sh_x": 20.0, "el": 15.0}


func get_current_version() -> int:
	return 1


## Gravity in m/s² (positive number).
func get_gravity() -> float:
	return 9.81 * gravity_scale


## Torque limit of a joint group for this character, N·m.
func get_strength(group: StringName) -> float:
	var value: float = strength.get(group, 0.0) * strength_multiplier
	if scale_strength_with_gravity:
		value *= gravity_scale
	return value


## Ulnar wrist torque limit (tips the blade down) for this character, N·m.
func get_wrist_ulnar_strength() -> float:
	var value: float = wrist_ulnar_strength * strength_multiplier
	if scale_strength_with_gravity:
		value *= gravity_scale
	return value


## Torque limits of one joint as (negative side, positive side), both positive numbers, N·m.
## Only the wrist's wr_y differs: its negative side is ulnar.
func get_joint_strength_range(joint: String, group: StringName) -> Vector2:
	var f := get_strength(group)
	return Vector2(get_wrist_ulnar_strength() if joint.begins_with("wr_y") else f, f)


## Stiffness of a joint group, N·m/rad.
func get_stiffness(group: StringName) -> float:
	var value: float = stiffness.get(group, 0.0)
	if scale_strength_with_gravity:
		value *= gravity_scale
	return value


## Highest effort (share of strength) a group can hold forever: R / (F + R), about 9 % for every
## group. A rest pose must keep each group under it.
func get_sustainable_effort(group: StringName) -> float:
	var f: float = fatigue_rate.get(group, 0.0)
	var r: float = recovery_rate.get(group, 0.0)
	return 1.0 if f + r <= 0.0 else r / (f + r)


## Seconds until [param group] fails holding a constant [param effort] (INF under the sustainable
## level): the fatigued share F·f/R·(1 - e^(-R·t)) reaches the 1 - f still needed.
func get_endurance_time(group: StringName, effort: float) -> float:
	var f: float = fatigue_rate.get(group, 0.0)
	var r: float = recovery_rate.get(group, 0.0)
	if effort <= 0.0 or f <= 0.0:
		return INF
	var x := 1.0 - (1.0 - effort) * r / (f * effort)
	if x <= 0.0:
		return INF
	return -log(x) / r if r > 0.0 else (1.0 - effort) / (f * effort)


## Flat dictionary for SFMujocoBalance.setup().
func to_balance_params() -> Dictionary:
	return {
		"reaction_delay": reaction_delay, "ankle_gain": ankle_gain, "ankle_gain_lat": ankle_gain_lat,
		"trunk_gain": trunk_gain, "comfort_margin": comfort_margin, "capture_lookahead": capture_lookahead,
		"pelvis_reach": pelvis_reach, "force_gain": force_gain, "posture_kp": posture_kp, "posture_kd": posture_kd, "heading_hold": 1.0 if heading_hold else 0.0,
		"control_every": control_every, "step_duration": step_duration, "step_lift": step_lift,
		"step_overshoot": step_overshoot, "step_min_width": step_min_width, "step_max_width": step_max_width,
		"step_max_length": step_max_length, "step_cooldown": step_cooldown, "step_retarget_until": step_retarget_until,
		"step_stance_feedback": step_stance_feedback, "wobble_damping_ratio": wobble_damping_ratio,
		"arm_assist": arm_assist, "arm_assist_max": arm_assist_max,
		"thigh": default_length[&"thigh"], "shin": default_length[&"shin"], "hip_width": default_length[&"hip_width"],
	}
