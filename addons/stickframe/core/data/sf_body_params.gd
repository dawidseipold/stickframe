@tool
class_name SFBodyParams
extends SFVersionedResource
## Parameters of the parametric stickman (docs/CHARACTER_MODEL.md). Lengths in metres, mass in kg.
## Presets per character live in addons/stickframe/core/model/presets/. Every setter emits
## `changed`, so a [SFStickman] showing these parameters rebuilds live while a slider moves.

enum Hand { LEFT, RIGHT }

@export_group("Size")
## Total standing height. The other lengths are proportions scaled to fit it.
@export_range(0.5, 4.0, 0.01, "suffix:m") var height: float = 1.8:
	set(value):
		height = value
		emit_changed()
@export_range(0.0, 1.0, 0.001, "suffix:m") var head_radius: float = 0.0:
	set(value):
		head_radius = value
		emit_changed()
@export_range(0.0, 1.0, 0.001, "suffix:m") var neck_length: float = 0.0:
	set(value):
		neck_length = value
		emit_changed()
## Keep thin (docs/CHARACTER_MODEL.md).
@export_range(0.0, 1.0, 0.001, "suffix:m") var neck_thickness: float = 0.0:
	set(value):
		neck_thickness = value
		emit_changed()
@export_group("Torso")
@export_range(0.0, 2.0, 0.001, "suffix:m") var torso_length: float = 0.0:
	set(value):
		torso_length = value
		emit_changed()
@export_range(0.0, 2.0, 0.001, "suffix:m") var torso_width: float = 0.0:
	set(value):
		torso_width = value
		emit_changed()
@export_range(0.0, 2.0, 0.001, "suffix:m") var torso_depth: float = 0.0:
	set(value):
		torso_depth = value
		emit_changed()
## Distance between the shoulder joints.
@export_range(0.0, 2.0, 0.001, "suffix:m") var shoulder_width: float = 0.0:
	set(value):
		shoulder_width = value
		emit_changed()
## Distance between the hip joints.
@export_range(0.0, 2.0, 0.001, "suffix:m") var hip_width: float = 0.0:
	set(value):
		hip_width = value
		emit_changed()
## Extra torso volume, 0-1 (purple).
@export_range(0.0, 1.0, 0.01) var belly: float = 0.0:
	set(value):
		belly = value
		emit_changed()
@export_group("Limbs")
@export_range(0.0, 2.0, 0.001, "suffix:m") var upper_arm: float = 0.0:
	set(value):
		upper_arm = value
		emit_changed()
@export_range(0.0, 2.0, 0.001, "suffix:m") var forearm: float = 0.0:
	set(value):
		forearm = value
		emit_changed()
@export_range(0.0, 1.0, 0.001, "suffix:m") var hand: float = 0.0:
	set(value):
		hand = value
		emit_changed()
@export_range(0.0, 2.0, 0.001, "suffix:m") var thigh: float = 0.0:
	set(value):
		thigh = value
		emit_changed()
@export_range(0.0, 2.0, 0.001, "suffix:m") var shin: float = 0.0:
	set(value):
		shin = value
		emit_changed()
@export_range(0.0, 1.0, 0.001, "suffix:m") var foot: float = 0.0:
	set(value):
		foot = value
		emit_changed()
## Height of the ankle joint above the sole.
@export_range(0.0, 0.5, 0.001, "suffix:m") var ankle_height: float = 0.0:
	set(value):
		ankle_height = value
		emit_changed()
## Diameter per segment: &"upper_arm", &"forearm", &"hand", &"thigh", &"shin", &"foot".
@export var limb_thickness: Dictionary[StringName, float] = {}:
	set(value):
		limb_thickness = value
		emit_changed()
@export_group("Eyes")
## Flat eye shape (docs/STYLE.md: narrow, slanted slits).
@export_range(0.0, 0.3, 0.001, "suffix:m") var eye_width: float = 0.0:
	set(value):
		eye_width = value
		emit_changed()
@export_range(0.0, 0.3, 0.001, "suffix:m") var eye_height: float = 0.0:
	set(value):
		eye_height = value
		emit_changed()
## Slant; positive raises the outer corner.
@export_range(-45.0, 45.0, 0.5, "suffix:°") var eye_tilt: float = 0.0:
	set(value):
		eye_tilt = value
		emit_changed()
## Distance between the eye centres.
@export_range(0.0, 0.3, 0.001, "suffix:m") var eye_spacing: float = 0.0:
	set(value):
		eye_spacing = value
		emit_changed()
@export_group("Mass")
@export_range(0.0, 500.0, 0.1, "suffix:kg") var mass: float = 0.0:
	set(value):
		mass = value
		emit_changed()
## Share of [member mass] per segment; empty uses the standard table (#19).
@export var mass_distribution: Dictionary[StringName, float] = {}:
	set(value):
		mass_distribution = value
		emit_changed()
@export var dominant_hand: Hand = Hand.RIGHT:
	set(value):
		dominant_hand = value
		emit_changed()
@export_group("")


func get_current_version() -> int:
	return 1


## Thickness (diameter) of [param segment], or [param fallback] when not set.
func get_thickness(segment: StringName, fallback: float = 0.0) -> float:
	return limb_thickness.get(segment, fallback)
