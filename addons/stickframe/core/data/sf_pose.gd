@tool
class_name SFPose
extends SFVersionedResource
## One pose (docs/DATA_FORMATS.md §2). Stores rotations, not positions, so a pose survives a
## change of proportions. Bone names follow SkeletonProfileHumanoid (docs/CHARACTER_MODEL.md).

## Where an item is attached.
enum Attachment { HAND_A, HAND_B, DETACHED }

@export var root: Transform3D = Transform3D.IDENTITY
@export var bone_rotations: Dictionary[StringName, Quaternion] = {}
## Item id → where it is attached.
@export var item_attachments: Dictionary[StringName, Attachment] = {}
## Item id → transform while detached (world space of the set).
@export var detached_items: Dictionary[StringName, Transform3D] = {}
## Contact pins: marker name (e.g. &"LeftFoot") → world position kept fixed. Re-solved by IK.
@export var pins: Dictionary[StringName, Vector3] = {}


func get_current_version() -> int:
	return 1
