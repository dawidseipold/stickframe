class_name SFMassModel
extends RefCounted
## Segment masses and lengths of a character (docs/PHYSICS.md §1, issue #19): the character's
## SFBodyParams where set, the SFPhysicsTuning standard table otherwise. Runtime-safe.

var tuning: SFPhysicsTuning
var body: SFBodyParams


func _init(p_tuning: SFPhysicsTuning, p_body: SFBodyParams = null) -> void:
	tuning = p_tuning
	body = p_body


func get_total_mass() -> float:
	if body != null and body.mass > 0.0:
		return body.mass
	return tuning.default_mass


## Mass share of a segment (per side for limbs).
func get_fraction(segment: StringName) -> float:
	if body != null and body.mass_distribution.has(segment):
		return body.mass_distribution[segment]
	return tuning.mass_fraction.get(segment, 0.0)


func get_segment_mass(segment: StringName) -> float:
	return get_total_mass() * get_fraction(segment)


## Sum of all segment shares, both sides counted (1.0 for a complete table).
func get_fraction_sum() -> float:
	var total := 0.0
	for segment in SFPhysicsTuning.SEGMENTS:
		var sides := 1.0 if segment == &"head" or segment == &"trunk" else 2.0
		total += get_fraction(segment) * sides
	return total


## Segment length: the body parameter when it is set, else the tuning default.
func get_length(key: StringName) -> float:
	if body != null:
		var from_body := _body_length(key)
		if from_body > 0.0:
			return from_body
	return tuning.default_length.get(key, 0.0)


func _body_length(key: StringName) -> float:
	match key:
		&"thigh": return body.thigh
		&"shin": return body.shin
		&"upper_arm": return body.upper_arm
		&"forearm": return body.forearm
		&"neck": return body.neck_length
		&"shoulder_width": return body.shoulder_width
		&"hip_width": return body.hip_width
	return 0.0
