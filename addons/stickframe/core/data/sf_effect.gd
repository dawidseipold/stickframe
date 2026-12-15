@tool
class_name SFEffect
extends SFVersionedResource
## A simulated effect preset (docs/FX.md). Deterministic: same seed and parameters, same result.

## Simulation kind, e.g. &"fire", &"explosion", &"debris". Fixed by the FX issues (#32-#34).
@export var simulation_type: StringName
## Random seed of the simulation.
@export var rng_seed: int = 0
@export var parameters: Dictionary[StringName, Variant] = {}
@export var palette_ramp: Gradient


func get_current_version() -> int:
	return 1
