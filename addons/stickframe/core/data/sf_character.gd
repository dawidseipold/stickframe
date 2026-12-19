@tool
class_name SFCharacter
extends SFVersionedResource
## One character: body parameters, colours, weapons and tunables (docs/DATA_FORMATS.md §2).

@export var id: StringName
@export var display_name: String = ""
@export var body: SFBodyParams:
	set(value):
		body = value
		emit_changed()
## Ready-made body shown instead of the generated stickman: a scene with a Skeleton3D named
## "Skeleton" using SkeletonProfileHumanoid names, rests without rotation, facing +X
## (core/model/bodies/, MakeHuman level-2 bodies from #66). Empty = generate from [member body].
@export var model: PackedScene:
	set(value):
		model = value
		emit_changed()
@export_group("Palette")
@export var colour: Color = Color.WHITE:
	set(value):
		colour = value
		emit_changed()
## Far-side limbs. Alpha 0 means automatic (colour × 0.73, docs/CHARACTER_MODEL.md).
@export var shadow_colour: Color = Color(0, 0, 0, 0):
	set(value):
		shadow_colour = value
		emit_changed()
## Flat eye colour (docs/STYLE.md: eyes only, one colour per character).
@export var eye_colour: Color = Color.WHITE:
	set(value):
		eye_colour = value
		emit_changed()
@export_group("Weapons")
## Weapon in the right hand (#10). Each hand is a slot; dual wield = one weapon per slot. A
## two-handed weapon takes this slot and uses the left hand for its second grip. Empty = keep what
## the [member model] already holds.
@export var right_hand: SFWeapon:
	set(value):
		right_hand = value
		emit_changed()
## Weapon in the left hand (#10). Ignored while [member right_hand] is two-handed.
@export var left_hand: SFWeapon:
	set(value):
		left_hand = value
		emit_changed()
## Lengths of [member right_hand]'s stretch zones on this character (#94): zone name → metres.
## Zones not listed keep the length drawn in the weapon creator (e.g. blue's longer spear shaft).
@export var right_hand_lengths: Dictionary[StringName, float] = {}:
	set(value):
		right_hand_lengths = value
		emit_changed()
## Lengths of [member left_hand]'s stretch zones on this character.
@export var left_hand_lengths: Dictionary[StringName, float] = {}:
	set(value):
		left_hand_lengths = value
		emit_changed()
@export_group("")
## Weapons this character can use (a library; what it holds is [member right_hand] and
## [member left_hand]).
@export var weapons: Array[SFWeapon] = []
## Pose the balance controller returns to and the character can hold indefinitely (#75,
## docs/PHYSICS.md §4.1). Empty = none yet (blue, purple and green wait for their idle pick).
@export var rest_pose: SFRestPose:
	set(value):
		rest_pose = value
		emit_changed()
## Locomotion cycles (walk, run...) the editor fills the way between keys with (#105).
## Empty = none yet; [SFGaitGenerator] makes presets.
@export var locomotion: SFLocomotionSet:
	set(value):
		locomotion = value
		emit_changed()
## Physics tunables remembered per character (docs/PHYSICS.md). Keys fixed by #19-#22.
@export var physics: Dictionary[StringName, Variant] = {}
## How this character's clips are baked into sprites (#25). Null = the defaults.
@export var bake: SFBakeProfile
## Character variables readable by events as $name (docs/EVENTS.md §3).
@export var variables: Dictionary[StringName, Variant] = {}

## Shadow multiplier used when [member shadow_colour] is automatic.
const AUTO_SHADOW_FACTOR: float = 0.73


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	if from == 1:
		# v1 had an untyped `bake_profile` placeholder; nothing ever wrote into it.
		take_legacy(&"bake_profile")
		return true
	return super(from)


## The far-side colour: [member shadow_colour], or the automatic one.
func get_shadow_colour() -> Color:
	if shadow_colour.a > 0.0:
		return shadow_colour
	return Color(colour.r * AUTO_SHADOW_FACTOR, colour.g * AUTO_SHADOW_FACTOR, colour.b * AUTO_SHADOW_FACTOR, colour.a)
