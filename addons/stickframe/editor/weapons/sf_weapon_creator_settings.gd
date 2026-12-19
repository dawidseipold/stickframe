@tool
class_name SFWeaponCreatorSettings
extends Resource
## Tunables of the weapon creator (#10). Editor-only.

## Pixel snap: points land on a grid this size. One game pixel ≈ 2.6 cm at game scale
## (docs/STYLE.md), so a part narrower than that disappears in the game.
@export_range(0.001, 0.1, 0.001, "suffix:m") var snap_size: float = 0.013
## Start with pixel snap on.
@export var snap_enabled: bool = true
## Size of one game pixel, for the "1 px" grid lines and width warnings.
@export_range(0.001, 0.1, 0.001, "suffix:m") var game_pixel: float = 0.026
## Major grid lines every this many metres.
@export_range(0.01, 1.0, 0.01, "suffix:m") var major_grid: float = 0.1
## Pixels per metre when a weapon is opened (before "Fit").
@export var default_zoom: float = 400.0
@export var min_zoom: float = 40.0
@export var max_zoom: float = 6000.0
## How close (pixels) the cursor must be to grab a point or an edge.
@export var pick_radius: float = 9.0
## Thickness of a new part.
@export_range(0.001, 0.5, 0.001, "suffix:m") var new_part_thickness: float = 0.02
## Density brush defaults: radius (m) and strength per dab.
@export_range(0.005, 0.5, 0.005, "suffix:m") var brush_radius: float = 0.05
@export_range(0.05, 5.0, 0.05) var brush_strength: float = 0.5
## Half the size of a new rectangle part, metres.
@export var new_rect_half_size: Vector2 = Vector2(0.1, 0.03)

@export_group("Colours")
@export var background: Color = Color(0.13, 0.14, 0.16)
@export var grid_minor: Color = Color(1, 1, 1, 0.05)
@export var grid_major: Color = Color(1, 1, 1, 0.13)
@export var axis: Color = Color(1, 1, 1, 0.3)
@export var part_fill: Color = Color(0.55, 0.57, 0.63, 0.55)
@export var part_selected: Color = Color(0.75, 0.8, 0.95, 0.75)
@export var part_invalid: Color = Color(1.0, 0.3, 0.25)
@export var vertex: Color = Color(1, 1, 1)
@export var grip_zone: Color = Color(0.35, 0.9, 0.45, 0.8)
@export var grip_point: Color = Color(0.35, 0.9, 0.45)
@export var tip: Color = Color(1.0, 0.65, 0.2)
@export var edge: Color = Color(1.0, 0.3, 0.3)
@export var centre_of_mass: Color = Color(0.4, 0.75, 1.0)
@export var sweet_spot: Color = Color(1.0, 0.9, 0.25)
@export var balance: Color = Color(0.85, 0.5, 1.0)
@export var paint_heavy: Color = Color(1.0, 0.35, 0.2)
@export var paint_light: Color = Color(0.3, 0.6, 1.0)
@export var stretch: Color = Color(0.3, 0.85, 0.95)
