@tool
class_name SFWeapon
extends SFVersionedResource
## An item a character holds (docs/CHARACTER_MODEL.md "Weapon creator", docs/PHYSICS.md).
##
## Drawn in the weapon creator as flat [member parts] (outline + thickness) in the weapon frame:
## X along the handle towards the tip (fist-mounted: along the forearm towards the stump), Y across
## it in the drawing plane, Z the thickness. Points are in that frame, metres. The derived values
## ([member mesh], [member centre_of_mass], [member inertia], [member sweet_spot],
## [member computed_mass]) are written by [method SFWeaponBuilder.bake] so the runtime can read them
## without rebuilding.

enum Handling {
	ONE_HANDED, ## One hand holds it; the other hand is free (or holds its own weapon).
	TWO_HANDED, ## Both hands hold it: hand A at [member grip_a], the other at [member grip_b].
	HAND_AND_A_HALF, ## One hand; power moves add the second hand at [member grip_b].
	FIST_MOUNTED, ## Fixed to the fist and forearm (green's claws): no grip zone, no sliding.
}

@export var id: StringName
@export var display_name: String = ""
@export var handling: Handling = Handling.ONE_HANDED
## Flat colour of the weapon (docs/STYLE.md: dark, solid silhouette).
@export var colour: Color = Color(0.35, 0.36, 0.4)

@export_group("Shape")
@export var parts: Array[SFWeaponPart] = []

@export_group("Weight")
## Total weight the weapon should have. 0 = from [member density] and the drawn volume.
@export_range(0.0, 200.0, 0.01, "suffix:kg") var mass: float = 0.0
## Density of the weapon's material (steel ≈ 7850). Parts scale it with their own factor.
@export_range(1.0, 20000.0, 1.0, "suffix:kg/m³") var density: float = 7850.0
## Move the centre of mass along the weapon to [member balance_point] (the density grows towards
## one end), instead of where the drawn shape puts it.
@export var balance_enabled: bool = false
## Where the centre of mass should sit along X (metres in the weapon frame).
@export var balance_point: float = 0.0

## Density paint: dabs (x, y, radius, strength). Where a dab lies, the density is multiplied by
## 1 + strength with a smooth falloff to its edge (positive = heavier, negative = lighter).
@export var density_paint: PackedVector4Array = PackedVector4Array()

@export_group("Stretch")
## Stretch zones (#94): stretches along X whose length characters and keys may change
## ([method SFWeaponBuilder.stretched]). Names must be unique.
@export var stretches: Array[SFWeaponStretch] = []

@export_group("Grip rules")
## Limit how far the weapon can turn in the hand, in the drawing plane, from the rest grip (off =
## free grip, Dawid 2026-12-18). Rolls about the handle stay free.
@export var grip_limited: bool = false
## Turn range from the rest grip, degrees: towards the little finger (negative) and the thumb.
@export_range(-180.0, 0.0, 0.5, "suffix:°") var grip_turn_min: float = -35.0
@export_range(0.0, 180.0, 0.5, "suffix:°") var grip_turn_max: float = 20.0
## A reverse grip (blade leaving the little-finger side) is allowed, with the same range.
@export var grip_reverse: bool = true

@export_group("Points")
## Grip zone: the stretch of the handle (X range on the handle line through [member grip_a]) where a
## hand may hold. The hand slides along it while posing. Ignored for fist-mounted weapons.
@export var grip_zone: Vector2 = Vector2.ZERO
## Hand A (leading hand) default spot: the fist centre. For a fist-mounted weapon, the wrist.
@export var grip_a: Vector3 = Vector3.ZERO
## Hand B (second hand) default spot, on the same handle line.
@export var grip_b: Vector3 = Vector3.ZERO
## Tip markers (FX, hitboxes, trajectory display). Usually one; more for multi-point blades.
@export var tip_points: PackedVector3Array = PackedVector3Array()
## Cutting edges as segments: points 0-1 are the first edge, 2-3 the second... (hitbox, trail).
@export var edge_points: PackedVector3Array = PackedVector3Array()

@export_group("Derived (baked)")
## Extruded mesh of all parts, in the weapon frame.
@export var mesh: Mesh
## Weight of the drawn shape: [member mass] when set, else volume × density.
@export var computed_mass: float = 0.0
@export var centre_of_mass: Vector3 = Vector3.ZERO
## Inertia tensor about the centre of mass, weapon frame, kg·m².
@export var inertia: Basis = Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
## Centre of percussion for a swing about [member grip_a] in the drawing plane: a hit there
## sends no jolt into the hand. Zero when the weapon has no mass or its centre of mass is at the grip.
@export var sweet_spot: Vector3 = Vector3.ZERO


func get_current_version() -> int:
	return 2


func _migrate_step(from: int) -> bool:
	if from == 1:
		# Version 1 had a hand-set mass and points only; they keep their meaning.
		computed_mass = mass
		return true
	return super(from)


func is_fist_mounted() -> bool:
	return handling == Handling.FIST_MOUNTED


## Whether the second hand holds it by default (two-handed weapons).
func uses_second_hand() -> bool:
	return handling == Handling.TWO_HANDED


## Whether the second hand may hold it at all.
func allows_second_hand() -> bool:
	return handling == Handling.TWO_HANDED or handling == Handling.HAND_AND_A_HALF


## The stretch zone called [param zone_name], or null.
func get_stretch(zone_name: String) -> SFWeaponStretch:
	for z in stretches:
		if z != null and z.name == zone_name:
			return z
	return null


## Extent of the drawn shape along X: (back end, tip end), metres.
func get_length_range() -> Vector2:
	var lo: float = INF
	var hi: float = -INF
	for part in parts:
		for p in part.outline:
			lo = minf(lo, p.x)
			hi = maxf(hi, p.x)
	return Vector2(lo, hi) if lo <= hi else Vector2.ZERO
