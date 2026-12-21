@tool
class_name SFStickPose
extends SFVersionedResource
## One drawing of the stick model (#228): the v44 prototype's 11 points and its weapon, plus depth.
##
## Points are stick pixels in clip space: X forward on the side view, Y DOWN (as in v44), the ground
## at Y 0, Z towards the viewer of the side view. Seen from the side (Z ignored) a pose is exactly the
## v44 frame, so prototype clips move over 1:1; Z lets a leg or the weapon be posed from another
## angle, and the weapon's pitch shortens it on the side view (docs/STICK_MODEL.md).
## Indices: 0 head, 1 upper torso, 2 hips (root), 3-4 left elbow/hand, 5-6 right elbow/hand,
## 7-8 knee/foot of one leg, 9-10 knee/foot of the other (SFStickRig).

## Weapon kinds, as in v44 (`w`).
enum Weapon { NONE, SCYTHE, CLEAVER, SPEAR, HAMMER, HALF_MOONS }

@export var points: PackedVector3Array = PackedVector3Array()
@export var weapon: Weapon = Weapon.NONE
## Weapon direction on the side view, degrees (0 = forward/right, +90 = down), v44 `a`.
@export var weapon_angle: float = 0.0
## Weapon tilt towards the viewer of the side view, degrees (0 = flat on the side view). Shortens it.
@export var weapon_pitch: float = 0.0
## Weapon scale (v44 `size`); the weapon keeps its real size, this is the character's item scale.
@export var weapon_size: float = 1.0
## Second angle of the half-moons (v44 `second`); NAN = opposite the first.
@export var weapon_second_angle: float = NAN
## Which point holds the weapon: 6 right hand, 4 left hand, -1 free (at [member weapon_free]).
@export var weapon_hand: int = 6
@export var weapon_free: Vector3 = Vector3.ZERO
## The other hand holds the weapon too (v44 `both`): its hand is drawn as a grip.
@export var both_hands: bool = false
## Where the other hand holds the weapon: pixels along it from the holding hand (before
## [member weapon_size]; minus = towards the pommel). NAN = the weapon's own place (v44 `socket`).
@export var grip_socket: float = NAN
## Draw order of the weapon on the side view, in SFStickRaster's layer scale: -1 behind the body,
## 4 in front of the body but behind the near arm, 5.5 in front of the near arm (v44 behind24 / frontProp).
@export var weapon_layer: float = 5.5
## Back bow in pixels, sideways from the line hips → torso (v44 `bend`).
@export var bend: float = 0.0
## Where the eyes look: 1 ahead, 0 at the viewer, -1 back (v44 `gaze`); and up/down (v44 `lookY33`).
@export var gaze: float = 1.0
@export var look_y: float = 0.0
## How far the body is turned towards the viewer, 0-1 (v44 `turnDepth`): spreads shoulder and hips.
@export var turn: float = 0.0
## Foot angles in degrees for feet 8 and 10 (v44 `toes`); empty = the plain v44 foot.
@export var toes: PackedFloat32Array = PackedFloat32Array()
## Plain feet point backwards (v44 `mirrorFeet`).
@export var mirror_feet: bool = false
## Off the ground: feet drawn hanging (v44 `air`).
@export var airborne: bool = false
## Hands and feet stuck to the floor, the wall or its edge (#228 contacts): they stay where they
## are while the rest of the body is posed, and stay put between two keys that both pin them.
@export var pinned: PackedInt32Array = PackedInt32Array()


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	# 1 -> 2: grip_socket added (NAN = the weapon's own place).
	return from == 1


static func make_default() -> SFStickPose:
	var p := SFStickPose.new()
	p.points = SFStickRig.rest_points()
	p.weapon = Weapon.CLEAVER
	p.weapon_angle = -107.0
	p.weapon_size = 0.94
	p.weapon_layer = 5.5
	p.bend = -1.0
	return p


## The point the weapon hangs from (its root), clip space.
func weapon_root() -> Vector3:
	if weapon_hand < 0 or weapon_hand >= points.size():
		return weapon_free
	return points[weapon_hand]


## Unit direction of the weapon, clip space (Y down).
func weapon_direction() -> Vector3:
	var a: float = deg_to_rad(weapon_angle)
	var p: float = deg_to_rad(weapon_pitch)
	return Vector3(cos(a) * cos(p), sin(a) * cos(p), sin(p))


func set_weapon_direction(dir: Vector3) -> void:
	if dir.length_squared() < 1e-9:
		return
	dir = dir.normalized()
	weapon_pitch = rad_to_deg(asin(clampf(dir.z, -1.0, 1.0)))
	if Vector2(dir.x, dir.y).length_squared() > 1e-9:
		weapon_angle = rad_to_deg(atan2(dir.y, dir.x))
