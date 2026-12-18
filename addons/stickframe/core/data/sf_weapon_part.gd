@tool
class_name SFWeaponPart
extends SFVersionedResource
## One part of a weapon drawn in the weapon creator (#10): a flat outline in the weapon's drawing
## plane, extruded by [member thickness] and centred on that plane (docs/CHARACTER_MODEL.md,
## "Weapon creator"). Blade, guard, handle and head are separate parts so each can have its own
## thickness and density.
##
## Weapon frame: X runs along the handle towards the tip (or, for a fist-mounted weapon, along the
## forearm towards the stump), Y across it in the drawing plane, Z is the thickness. Metres.

@export var name: String = "Part":
	set(value):
		name = value
		emit_changed()
## The outline, in order (either winding). At least three points; must not cross itself.
@export var outline: PackedVector2Array = PackedVector2Array():
	set(value):
		outline = value
		emit_changed()
## Round: every slice along X is a circle as wide as the outline there (shafts, handles, poles);
## [member thickness] is not used. Flat: the outline extruded by [member thickness].
@export var round: bool = false:
	set(value):
		round = value
		emit_changed()
@export_range(0.001, 1.0, 0.001, "suffix:m") var thickness: float = 0.02:
	set(value):
		thickness = value
		emit_changed()
## Density of this part relative to the weapon's material (1 = same; 0.2 = a wooden handle on a
## steel blade; 2 = a lead-filled pommel).
@export_range(0.0, 10.0, 0.01) var density_scale: float = 1.0:
	set(value):
		density_scale = value
		emit_changed()


func get_current_version() -> int:
	return 1


## True when the outline can be extruded (three points or more, not crossing itself).
func is_valid() -> bool:
	return outline.size() >= 3 and not Geometry2D.triangulate_polygon(outline).is_empty()


## Signed area of the outline in m² (positive when counter-clockwise).
func get_signed_area() -> float:
	var area: float = 0.0
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		area += a.x * b.y - b.x * a.y
	return area * 0.5
