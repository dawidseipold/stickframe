@tool
class_name SFWeapon
extends SFVersionedResource
## An item a character holds (docs/CHARACTER_MODEL.md, docs/PHYSICS.md). Points are in the
## weapon's local space, metres.

@export var id: StringName
@export var mesh: Mesh
@export_range(0.0, 200.0, 0.01, "suffix:kg") var mass: float = 0.0
@export var centre_of_mass: Vector3 = Vector3.ZERO
## Where hand A (leading) and hand B (second hand) hold it.
@export var grip_a: Vector3 = Vector3.ZERO
@export var grip_b: Vector3 = Vector3.ZERO
## Tip markers (FX, hitboxes, trajectory display). Usually one; more for multi-point blades.
@export var tip_points: PackedVector3Array = PackedVector3Array()


func get_current_version() -> int:
	return 1
