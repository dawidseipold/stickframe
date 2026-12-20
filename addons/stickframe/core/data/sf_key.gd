@tool
class_name SFKey
extends SFVersionedResource
## A key on an animation's timeline (docs/ANIMATION_SYSTEM.md "Keys").

enum Kind { KEY, BREAKDOWN, INBETWEEN_OVERRIDE }
## How a flight that starts at this key moves the body ([SFFlight], #89).
## FIT_KEYS (default): an arc in the take-off direction that lands on the landing key's spot on
## its frame; the inbetweens spread along it and the gravity of the arc follows (anime cheat).
## MOMENTUM: the centre of mass keeps its take-off velocity under game gravity; the landing key
## should sit where and when that arc lands. LANDING_SPOT: the arc keeps the take-off direction
## and hits the landing key's spot under game gravity; take-off speed and landing frame follow.
enum FlightMode { MOMENTUM, LANDING_SPOT, FIT_KEYS }
## How a foot that changes place on the ground from this key to the next gets there ([SFFootStep],
## #102). AUTO: it lifts in an arc whose height and timing come from the step's length and time
## ([SFStepSettings]). CUSTOM: the arc of [member step_height], [member step_lift_at],
## [member step_land_at] and [member step_peak_at]. SLIDE: the feet glide along the ground.
enum StepMode { AUTO, CUSTOM, SLIDE }

## Identity inside its animation, given by [method SFAnimation.add_key]. Events bind to it, so
## they follow the key when it moves or keys are inserted before it. 0 = not assigned yet.
@export var id: int = 0
## Frame on the animation's authoring grid.
@export var frame: int = 0
@export var kind: Kind = Kind.KEY
@export var pose: SFPose
## Drawings this key is held for (1s / 2s / 3s).
@export_range(1, 12) var hold: int = 1
## Spacing preset to the next key (even, slow-in/out, favour A/B, snap...). Presets and custom
## curves are defined by the spacing charts (#15). The inbetween modes of [SFEasing] (even, smooth,
## ease_in, ease_out) are the first presets (#96); empty = even.
@export var spacing: StringName = &""
## Inbetween mode per body part to the next key, overriding [member spacing] for that part
## (#96): part name of [constant SFEasing.PARTS] → mode. Missing parts use [member spacing].
@export var part_spacing: Dictionary[StringName, StringName] = {}
## When this key holds the weapon with both hands and the next one doesn't: the share of the way
## to the next key where the second hand lets go (it then moves to its pose in the next key).
@export_range(0.0, 1.0, 0.01) var release_at: float = 0.3
## When the next key has the second hand on the weapon and this one doesn't: the share of the way
## where the hand reaches the weapon and holds on.
@export_range(0.0, 1.0, 0.01) var catch_at: float = 0.7
## Custom spacing curve to the next key when [member spacing] is custom (#15). Unused: charts
## are [member spacing_chart].
@export var spacing_curve: Curve
## Spacing chart to the next key when [member spacing] is [constant SFEasing.CHART] (#15): where
## each drawn inbetween sits, as a share of the way (0..1, in order). Presets fill it; the user
## drags its ticks. Resampled when the number of inbetweens changes ([SFSpacing.resample]).
@export var spacing_chart: PackedFloat32Array = PackedFloat32Array()
## No foot touches the ground in this pose. Set by the editor from the pose's contacts; a run of
## airborne keys is a flight that ends at the next key on the ground (#89).
@export var airborne: bool = false
## Mode of the flight that starts at this key (only read on a flight's first airborne key).
@export var flight_mode: FlightMode = FlightMode.FIT_KEYS
## Steps from this key to the next (#102). The values below are only read in CUSTOM mode.
@export var step_mode: StepMode = StepMode.AUTO
## How far the ankle rises above its straight path at the top of the arc (metres).
@export_range(0.0, 2.0, 0.005, "suffix:m") var step_height: float = 0.15
## Share of the way to the next key where the foot leaves the ground and where it lands.
@export_range(0.0, 1.0, 0.01) var step_lift_at: float = 0.1
@export_range(0.0, 1.0, 0.01) var step_land_at: float = 0.9
## Share of the foot's path where it is highest.
@export_range(0.05, 0.95, 0.01) var step_peak_at: float = 0.4
## The pose stored in an old file was empty and was replaced by a neighbour key's pose when the
## clip was loaded (#111, [method SFAnimation._recover_lost_poses]). The editor warns on this key
## until a pose is set on it again.
@export var pose_lost: bool = false
## Hands and feet that must not attach to a contact on this key (#118): the user switched their
## pin off here. The others attach by themselves when they come close to a contact.
@export var attach_off: Array[StringName] = []


func get_current_version() -> int:
	return 6


func _migrate_step(from: int) -> bool:
	match from:
		1:
			# v2: airborne + flight_mode (#89). Old keys count as on the ground until the editor
			# measures their contacts.
			return true
		2:
			# v3: step_mode and the custom step arc (#102). Old keys step automatically.
			return true
		3:
			# v4: pose_lost (#111), set by the clip's own migration.
			return true
		4:
			# v5: attach_off (#118). Every hand and foot may attach.
			return true
		5:
			# v6: spacing_chart (#15). Old keys have none (their spacing modes stay).
			return true
	return super(from)
