@tool
class_name SFPixelLook
extends SFVersionedResource
## Settings of the pixel look (docs/RENDERING.md): pixel density, light and colour steps. The
## defaults are the look Dawid approved on 2026-12-18 for red (v45 pixels, 8 colours, the "less
## light" variant, light fixed to the character).

## Art pixels per metre at the character in the game camera. 39.1 = 112 pixels for 2.86 m, the
## v44/v45 cell height, which made red about 56 pixels tall in his hunched idle.
@export_range(4.0, 400.0, 0.1, "suffix:px/m") var pixels_per_metre: float = 112.0 / 2.8645
## The light pass renders this many screen pixels per art pixel in each direction; each art pixel
## takes the majority and the mean light of its block. 4 keeps edges clean stair steps.
@export_range(1, 8) var supersample: int = 4
## Colour steps of the ramp (8 approved; 16 was rejected).
@export_range(2, 32) var levels: int = 8
## Light after the light pass: (light ^ power) × scale. 1.15 and 0.88 = "less light".
@export_range(0.1, 4.0, 0.01) var light_power: float = 1.15
@export_range(0.0, 2.0, 0.01) var light_scale: float = 0.88

@export_group("Light (fixed to the character)")
## Light every surface gets.
@export_range(0.0, 1.0, 0.01) var fill: float = 0.12
## Key light from in front of the character, raised by [member key_up] and moved to his right by
## [member key_side].
@export_range(0.0, 1.0, 0.01) var key_strength: float = 0.6
@export_range(-2.0, 2.0, 0.01) var key_up: float = 0.7
@export_range(-2.0, 2.0, 0.01) var key_side: float = 0.35
## Where the key light starts and stops rising (dot of normal and light direction).
@export var key_range: Vector2 = Vector2(-0.45, 0.95)
## Soft light from the viewer's upper left, so volumes read from every side.
@export_range(0.0, 1.0, 0.01) var form_strength: float = 0.28
@export var form_direction: Vector3 = Vector3(-0.4, 0.6, 0.7)
@export_group("Outline")
## A one-pixel outline around the silhouette (#24). Off in the approved look (Dawid 2026-12-18:
## no outlines); a style may switch it on.
@export var outline_enabled: bool = false
## Outline colour; alpha 0 = the darkest colour of the ramp.
@export var outline_colour: Color = Color(0, 0, 0, 0)
@export_group("")

## Render layer (1-20) the pixel copies of the meshes live on. Only pixel cameras see it; other
## cameras should leave it out of their cull mask.
@export_range(1, 20) var render_layer: int = 20


func get_current_version() -> int:
	return 1


## The cull-mask bit of [member render_layer].
func layer_bit() -> int:
	return 1 << (render_layer - 1)
