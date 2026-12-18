@tool
class_name SFPalette
extends SFVersionedResource
## A character's pixel palette (docs/RENDERING.md §4): the light ramp the pixel look cuts into
## [member SFPixelLook.levels] steps, plus flat colours for items and eyes.
##
## The ramp is five colours at [member stops], darkest first. [method from_colour] makes it from
## the character's base colour with the factors of the approved red look (Dawid, 2026-12-18):
## 0.27, 0.58, 0.86 and 1.0 of the base, then 30 % towards white at the top.

const STOPS: PackedFloat32Array = [0.0, 0.35, 0.62, 0.85, 1.0]
## Share of the base colour at the first four stops.
const SHADE_FACTORS: PackedFloat32Array = [0.27, 0.58, 0.86, 1.0]
## How far the brightest stop goes from the base colour towards white.
const HIGHLIGHT_TO_WHITE: float = 0.3
## Red's sword in the v45 look: near black.
const DEFAULT_ITEM_COLOUR: Color = Color8(5, 5, 5)

@export var ramp: PackedColorArray = PackedColorArray()
@export var stops: PackedFloat32Array = STOPS
## Weapons and other held items: one flat colour.
@export var item_colour: Color = DEFAULT_ITEM_COLOUR
## Eyes: one flat colour, unaffected by light (docs/STYLE.md).
@export var eye_colour: Color = Color.BLACK


func get_current_version() -> int:
	return 1


## The palette made from [param base]: the ramp from [constant SHADE_FACTORS] and
## [constant HIGHLIGHT_TO_WHITE].
static func from_colour(base: Color, item: Color = DEFAULT_ITEM_COLOUR, eye: Color = Color.BLACK) -> SFPalette:
	var palette := SFPalette.new()
	var colours := PackedColorArray()
	for factor in SHADE_FACTORS:
		colours.append(Color(base.r * factor, base.g * factor, base.b * factor))
	colours.append(base.lerp(Color.WHITE, HIGHLIGHT_TO_WHITE))
	palette.ramp = colours
	palette.item_colour = item
	palette.eye_colour = eye
	return palette


## The palette of [param character]: its own colour and eye colour.
static func for_character(character: SFCharacter) -> SFPalette:
	if character == null:
		return from_colour(Color.WHITE)
	return from_colour(character.colour, DEFAULT_ITEM_COLOUR, character.eye_colour)


## The mirror-match palette (game rule): every colour inverted. Light parts turn dark and the
## other way round, like a photo negative.
func negative() -> SFPalette:
	var out := SFPalette.new()
	var colours := PackedColorArray()
	for c in ramp:
		colours.append(c.inverted())
	out.ramp = colours
	out.stops = stops.duplicate()
	out.item_colour = item_colour.inverted()
	out.eye_colour = eye_colour.inverted()
	return out


## The ramp colour at [param x] (0 = darkest, 1 = brightest), as the post pass reads it.
func sample(x: float) -> Color:
	if ramp.is_empty():
		return Color.WHITE
	for i in range(ramp.size() - 1):
		if x <= stops[i + 1]:
			var span: float = maxf(stops[i + 1] - stops[i], 0.00001)
			return ramp[i].lerp(ramp[i + 1], clampf((x - stops[i]) / span, 0.0, 1.0))
	return ramp[ramp.size() - 1]
