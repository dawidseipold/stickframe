@tool
class_name SFPosingSettings
extends Resource
## Tunables of the posing tools (#12). Defaults match the plugin's stickman: the fighter faces +X,
## its right side is +Z and Y is up (docs/ARCHITECTURE.md).

## How a drag on the neck spreads over the spine, from the hips up (Spine, Chest, UpperChest).
## Shares are normalised, so only their ratio matters. Even shares bend the back as one curve
## instead of folding at one joint.
@export var spine_shares: PackedFloat32Array = [1.0, 1.0, 1.0]
## Iterations that bring the neck onto the cursor when the bend is spread over several bones.
@export_range(1, 16) var spine_iterations: int = 4
## Bend direction used only when a pinned limb is perfectly straight and has no bend side yet.
## Knees bend forward, elbows backward.
@export var knee_hint: Vector3 = Vector3(1, 0, 0)
@export var elbow_hint: Vector3 = Vector3(-1, 0, 0)
## A pinned limb never straightens past this share of its full length, so the bend side survives.
@export_range(0.9, 1.0, 0.0001) var max_reach: float = 0.9995
## Angle step while snapping (Ctrl held), in degrees.
@export_range(0.5, 45.0, 0.5, "suffix:°") var angle_snap: float = 5.0
## A drag is ignored when the bone points almost straight into the view: below this projected
## length (metres) its angle in the view plane is undefined.
@export_range(0.0, 0.05, 0.0001, "suffix:m") var min_projected_length: float = 0.002

@export_group("Library (#6)")
## Folder the library searches for clips and poses (any depth).
@export_dir var library_root: String = "res://stickframe"
## Where a new clip / pose is saved the first time.
@export_dir var new_clip_dir: String = "res://stickframe/clips"
@export_dir var new_pose_dir: String = "res://stickframe/poses"

@export_group("Statics (#19, #20)")
## Share of the shin+foot mass that sits in the foot.
@export_range(0.0, 1.0, 0.01) var foot_mass_share: float = 0.15
## A sole or toe lower than this counts as touching the ground (metres).
@export_range(0.0, 0.2, 0.001, "suffix:m") var contact_tolerance: float = 0.03
## Half the width of a foot's contact patch, and how far the heel reaches behind the ankle.
@export_range(0.0, 0.2, 0.001, "suffix:m") var foot_half_width: float = 0.045
@export_range(0.0, 0.2, 0.001, "suffix:m") var heel_back: float = 0.05
## Shortest lever used by the jump estimate, so a joint right above the foot doesn't give infinite force.
@export_range(0.005, 0.5, 0.001, "suffix:m") var min_lever: float = 0.05
## Balance assist: steps and when it is close enough (metres).
@export_range(1, 50) var balance_iterations: int = 12
@export_range(0.0, 0.05, 0.0005, "suffix:m") var balance_tolerance: float = 0.002
## Balance assist (#20): the order it tries corrections in (hips, free_leg, torso, free_arm, and
## effort #54, which runs last even on a balanced pose),
## how far inside the feet it aims, the turn per try and the most tries per correction.
@export var assist_order: PackedStringArray = ["hips", "free_leg", "torso", "free_arm", "effort"]
@export_range(0.0, 0.1, 0.001, "suffix:m") var assist_margin: float = 0.02
@export_range(0.5, 15.0, 0.5, "suffix:°") var assist_step: float = 4.0
@export_range(1, 100) var assist_iterations: int = 30
## Hip turns tried to lift the free leg off the ground, and how much the knee bends with it.
@export var assist_lift_angles: PackedFloat32Array = [15.0, 30.0, 45.0, 60.0]
@export_range(0.0, 2.0, 0.05) var assist_knee_share: float = 1.2
## Effort stage (#54): the weapon arm turns (shoulder, elbow, wrist; shorter lever) until no joint
## needs more than this share of its strength, without losing balance.
@export_range(0.5, 1.5, 0.01) var assist_effort_limit: float = 1.0
## Weapon against a plane contact (#53): a point more than this far behind a plane (m) is past a
## thin wall, not in it.
@export_range(0.01, 1.0, 0.01, "suffix:m") var surface_depth: float = 0.2
## Stabilise clip (#54): frames where the centre of mass moves faster than this (m/s) count as an
## intended move (a lunge, a run) and are left alone; slower ones must stand balanced.
@export_range(0.0, 3.0, 0.05, "suffix:m/s") var stabilise_speed: float = 0.35
## Stabilise clip: a moving frame whose capture point is this far (m) outside the feet is a fall
## that needs a step.
@export_range(0.0, 0.3, 0.005, "suffix:m") var capture_tolerance: float = 0.03
## Key the step (#54): frames from a step marker to the key where the foot lands.
@export_range(1, 24) var step_key_frames: int = 4
## Key the step: how much lower the hips are in the stance after the step (m).
@export_range(0.0, 0.3, 0.005, "suffix:m") var step_sink: float = 0.05
## Stabilise clip: one correction every this many frames over an unbalanced stretch; they blend
## into each other in between.
@export_range(1, 12) var stabilise_spacing: int = 2
## Each radian of change costs this much margin (m), so the smallest change wins.
@export_range(0.0, 0.1, 0.001) var assist_change_cost: float = 0.01
## How a torso twist (ring about a spine bone's own up axis) spreads over Hips, Spine, Chest,
## UpperChest. Normalised; the hips take a little so the pelvis follows the chest.
@export var twist_shares: PackedFloat32Array = [0.1, 0.25, 0.3, 0.35]

@export_group("Motion (#14, #20)")
## Accelerations come from positions this many ticks apart (second difference). Wider = smoother:
## even spacing between keys turns the velocity at a key in one tick, which no body does.
@export_range(1, 30) var accel_window_ticks: int = 4
## Grip of the soles on the floor: sideways force above this share of the vertical one slips.
@export_range(0.0, 2.0, 0.01) var floor_friction: float = 0.8
## In the air the body falls freely; a centre of mass that moves otherwise by more than this share
## of gravity needs a support that isn't there.
@export_range(0.0, 2.0, 0.01) var air_tolerance: float = 0.25
## Tipping over: how far (metres) the zero-moment point may leave the support area before it counts.
@export_range(0.0, 0.1, 0.001, "suffix:m") var tip_tolerance: float = 0.01
## Impact estimate: how long a hit lasts and how much of the weapon's mass goes into it.
@export_range(0.001, 0.2, 0.001, "suffix:s") var impact_time: float = 0.02
@export_range(0.0, 3.0, 0.01) var impact_mass_share: float = 1.0
## Takeoff and landing summaries look this many ticks around the moment the feet leave or touch.
@export_range(1, 30) var landing_window_ticks: int = 6
## A hand or foot closer than this to a contact that catches it attaches by itself (#118), and one
## dragged further than this from its contact lets go.
@export_range(0.0, 0.5, 0.005, "suffix:m") var attach_distance: float = 0.06
## How far the palm surface is from the fist centre: a flat hand (#124) lies this far from it.
@export_range(0.0, 0.1, 0.001, "suffix:m") var palm_offset: float = 0.02
