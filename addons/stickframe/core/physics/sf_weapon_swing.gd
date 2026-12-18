class_name SFWeaponSwing
extends RefCounted
## Test swing of a weapon (#10): how fast a character can swing it at full strength, so a weight
## and balance can be judged before animating. Runtime-safe.
##
## Two swings in the drawing plane, each started and stopped at full strength (accelerate half the
## arc, brake the other half): the wrist turning the weapon about grip A, and the straight arm
## turning about the shoulder with the weapon in the fist. Strength and gravity come from
## [SFPhysicsTuning] (superhuman multiplier included); gravity is left out (a sideways swing).

var tuning: SFPhysicsTuning
var mass_model: SFMassModel


func _init(p_tuning: SFPhysicsTuning, body: SFBodyParams = null) -> void:
	tuning = p_tuning
	mass_model = SFMassModel.new(tuning, body)


## Wrist turn of [param angle] radians: {time (s), inertia (kg·m²), torque (N·m), peak_speed of the
## weapon's tip end (m/s)}.
func wrist(weapon: SFWeapon, angle: float) -> Dictionary:
	var inertia: float = SFWeaponBuilder.swing_inertia(weapon, weapon.grip_a)
	return _swing(inertia, tuning.get_strength(&"wrist"), angle, _tip_reach(weapon))


## Straight-arm swing about the shoulder of [param angle] radians, weapon pointing along the arm.
func arm(weapon: SFWeapon, angle: float) -> Dictionary:
	var lu: float = mass_model.get_length(&"upper_arm")
	var lf: float = mass_model.get_length(&"forearm")
	var mu: float = mass_model.get_segment_mass(&"upper_arm")
	var mf: float = mass_model.get_segment_mass(&"forearm_hand")
	var reach: float = lu + lf
	# Weapon's centre of mass along the arm, beyond the fist.
	var com: float = weapon.centre_of_mass.x - weapon.grip_a.x
	var inertia: float = mu * lu * lu / 3.0 + mf * (lf * lf / 12.0 + pow(lu + lf * 0.5, 2.0))
	inertia += weapon.inertia.z.z + weapon.computed_mass * pow(reach + com, 2.0)
	return _swing(inertia, tuning.get_strength(&"shoulder"), angle, reach + _tip_reach(weapon))


## How far the tip end of the weapon is from grip A along X.
static func _tip_reach(weapon: SFWeapon) -> float:
	return maxf(weapon.get_length_range().y - weapon.grip_a.x, 0.0)


## Bang-bang move over [param angle]: full torque for half the arc, full brake for the rest.
static func _swing(inertia: float, torque: float, angle: float, radius: float) -> Dictionary:
	if inertia <= 0.0 or torque <= 0.0:
		return {&"time": 0.0, &"inertia": inertia, &"torque": torque, &"peak_speed": 0.0}
	var time: float = 2.0 * sqrt(angle * inertia / torque)
	var peak_omega: float = sqrt(angle * torque / inertia)
	return {&"time": time, &"inertia": inertia, &"torque": torque, &"peak_speed": peak_omega * radius}


## Angle reached at [param t] seconds into a bang-bang swing of [param angle] lasting [param time].
static func angle_at(t: float, time: float, angle: float) -> float:
	if time <= 0.0:
		return angle
	var u: float = clampf(t / time, 0.0, 1.0)
	return angle * (2.0 * u * u if u < 0.5 else 1.0 - 2.0 * (1.0 - u) * (1.0 - u))
