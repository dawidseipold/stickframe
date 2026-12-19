@tool
class_name SFPose
extends SFVersionedResource
## One pose (docs/DATA_FORMATS.md §2). Stores rotations, not positions, so a pose survives a
## change of proportions. Bone names follow SkeletonProfileHumanoid (docs/CHARACTER_MODEL.md).

## Where an item is attached.
enum Attachment { HAND_A, HAND_B, DETACHED }

## Id of the character this pose was made for ([member SFCharacter.id]); shown in the editor's
## library. A pose stores rotations, so it still applies to other characters. Empty = not assigned.
@export var character: StringName
@export var root: Transform3D = Transform3D.IDENTITY
@export var bone_rotations: Dictionary[StringName, Quaternion] = {}
## Item id → where it is attached.
@export var item_attachments: Dictionary[StringName, Attachment] = {}
## Item id → transform while detached (world space of the set).
@export var detached_items: Dictionary[StringName, Transform3D] = {}
## Weapon turn in the hand (#10): hand bone name → rotation of the grip frame.
@export var grip_rotations: Dictionary[StringName, Quaternion] = {}
## Weapon slide in the hand: hand → point of the grip zone held in the fist (metres along the handle).
@export var grip_slides: Dictionary[StringName, float] = {}
## Second hand on the weapon: hand holding it → point of the grip zone the other hand holds.
@export var grip_supports: Dictionary[StringName, float] = {}
## Second hand letting go or grabbing between keys (#96): hand holding the weapon → how far the
## other hand is off the handle (0 = on it, 1 = at its own pose). Only inbetweens carry it.
@export var grip_release: Dictionary[StringName, float] = {}
## Hand-over (#10): the hand the body gives a weapon to → the hand holding it in this pose.
@export var weapon_hands: Dictionary[StringName, StringName] = {}
## Stretch zones changed in this pose (#94): [method stretch_key] (hand the body gives the weapon
## to + zone name) → metres added to the character's length for that zone. Missing = no change.
## Blends between keys, so a special attack can grow a blade over a few frames.
@export var weapon_stretch: Dictionary[StringName, float] = {}
## Contact pins: marker name (e.g. &"LeftFoot") → world position kept fixed. Re-solved by IK.
@export var pins: Dictionary[StringName, Vector3] = {}


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2: optional [member character]; older poses stay unassigned.
			return true
	return super(from)


## Key of [member weapon_stretch] for zone [param zone_name] of the weapon the body gives [param hand].
static func stretch_key(hand: StringName, zone_name: String) -> StringName:
	return StringName("%s/%s" % [hand, zone_name])
