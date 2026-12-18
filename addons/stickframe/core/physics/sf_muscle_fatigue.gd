class_name SFMuscleFatigue
extends RefCounted
## Muscle endurance per group (docs/PHYSICS.md §3.1, issue #75): the three-compartment fatigue model
## (Xia & Frey-Law 2008) with joint-specific fatigue and recovery rates (Frey-Law, Looft & Heitsman
## 2012). Each group's motor units are active, resting or fatigued; holding an effort moves active
## units into fatigue, rest brings them back. The group's available strength is its strength times
## [method get_capacity]. Holding under [method SFPhysicsTuning.get_sustainable_effort] never tires.

var tuning: SFPhysicsTuning
## Fatigued share per group (0 = fresh, 1 = nothing left).
var fatigued: Dictionary[StringName, float] = {}


func _init(p_tuning: SFPhysicsTuning) -> void:
	tuning = p_tuning
	reset()


func reset() -> void:
	for g in SFPhysicsTuning.GROUPS:
		fatigued[g] = 0.0


## Advances [param dt] seconds with [param efforts] (group → share of strength in use, 0..1).
func update(efforts: Dictionary, dt: float) -> void:
	for g in SFPhysicsTuning.GROUPS:
		var f: float = tuning.fatigue_rate.get(g, 0.0)
		var r: float = tuning.recovery_rate.get(g, 0.0)
		var active: float = minf(efforts.get(g, 0.0), 1.0 - fatigued[g])
		fatigued[g] = clampf(fatigued[g] + (f * active - r * fatigued[g]) * dt, 0.0, 1.0)


## Share of the group's strength still available (1 = fresh).
func get_capacity(group: StringName) -> float:
	return 1.0 - fatigued.get(group, 0.0)
