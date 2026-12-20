@tool
class_name SFImpactPalette
extends Resource
## The flat colours of impact frames (docs/animation/IMPACT_FRAMES.md §4): black, white (cream),
## and the character's hot colour with a deep shade. No gradients, nothing else.

@export var ink: Color = Color8(18, 11, 26)
@export var paper: Color = Color8(255, 252, 226)
@export var hot: Color = Color8(255, 52, 29)
@export var deep: Color = Color8(150, 20, 24)


## Red's impact colours (the defaults) tinted to [param palette]'s character: hot = its brightest
## saturated stop, deep = its second darkest.
static func from_palette(palette: SFPalette) -> SFImpactPalette:
	var p := SFImpactPalette.new()
	if palette == null or palette.ramp.size() < 4:
		return p
	p.hot = palette.ramp[palette.ramp.size() - 2]
	p.deep = palette.ramp[1]
	return p
