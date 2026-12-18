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
