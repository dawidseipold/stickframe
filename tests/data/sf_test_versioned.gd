@tool
extends SFVersionedResource
## Test-only resource at format_version 3 with two migrations:
## 1 → 2 renames `speed` (m/s) to `velocity`; 2 → 3 turns `velocity` into cm/s.

const CM_PER_M: float = 100.0

@export var velocity: float = 0.0
@export var label: String = ""
@export var children: Array[SFVersionedResource] = []


func get_current_version() -> int:
	return 3


func _migrate_step(from: int) -> bool:
	match from:
		1:
			velocity = float(take_legacy(&"speed", 0.0))
			return true
		2:
			velocity *= CM_PER_M
			return true
	return super(from)
