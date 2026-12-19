@tool
class_name SFTrailStyle
extends SFVersionedResource
## The look of a weapon trail: a shader drawn on the trail ribbon plus its colours and settings.
## Every power gets its own shader (Dawid, 2026-12-19): white wind for plain steel, fire for red,
## dripping poison, lightning... Styles draw flat colours only, change on a stepped clock so they
## read as 2D drawings, and are pixelated with the character (docs/STYLE.md).
##
## The ribbon a style receives (see [SFWeaponTrail]): UV.x = age (0 newest, 1 dies), UV.y = across
## the edge (0 inner end, 1 tip side), COLOR.r = strength from speed (0-1), COLOR.g = the sample's
## tick / 1000 (for patterns that stay with the trail), and the uniforms below.

## Built-in style shaders.
const WIND: Shader = preload("res://addons/stickframe/core/fx/shaders/sf_trail_wind.gdshader")
const FIRE: Shader = preload("res://addons/stickframe/core/fx/shaders/sf_trail_fire.gdshader")
## The blade's own smear (always under the power trail's front, in the item's colour).
const BLADE: Shader = preload("res://addons/stickframe/core/fx/shaders/sf_trail_blade.gdshader")

@export var id: StringName
@export var shader: Shader
## Flat colours from the darkest to the brightest. The shader picks among them; it never blends.
@export var colours: PackedColorArray = PackedColorArray()
## The pattern changes every this many ticks (2 = on twos).
@export_range(1, 12) var step_ticks: int = 2
## Extra shader uniforms by name (shader-specific: streak count, gaps, flame height...).
@export var parameters: Dictionary[StringName, Variant] = {}


func get_current_version() -> int:
	return 1


## Plain steel: white wind streaks with grey breaks.
static func make_wind() -> SFTrailStyle:
	var s := SFTrailStyle.new()
	s.id = &"wind"
	s.shader = WIND
	s.colours = PackedColorArray([Color8(92, 96, 112), Color8(168, 174, 186), Color8(226, 230, 236), Color8(255, 255, 255)])
	s.parameters = {&"teeth": 6.0, &"jag": 0.55, &"gaps": 0.35, &"streaks": 14.0, &"rim": 0.1}
	return s


## Fire (red's power): flame tongues licking off the trail, the fire ramp of docs/STYLE.md.
static func make_fire() -> SFTrailStyle:
	var s := SFTrailStyle.new()
	s.id = &"fire"
	s.shader = FIRE
	s.colours = PackedColorArray([Color8(112, 22, 14), Color8(196, 36, 10), Color8(244, 84, 12), Color8(255, 150, 20), Color8(255, 214, 60), Color8(255, 248, 180)])
	s.parameters = {&"tongues": 5.0, &"lick": 0.5, &"lift": 0.18, &"tear": 0.75, &"pieces": 5.0, &"rim": 0.08}
	return s


## The blade smear: the swept area in [param colour] with a toothed old end.
static func make_blade(colour: Color) -> SFTrailStyle:
	var s := SFTrailStyle.new()
	s.id = &"blade"
	s.shader = BLADE
	s.colours = PackedColorArray([colour])
	s.parameters = {&"teeth": 7.0, &"jag": 0.7, &"blade_colour": colour}
	return s


## A material for the ribbon with this style's settings.
func make_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader if shader != null else WIND
	apply_to(m)
	return m


func apply_to(m: ShaderMaterial) -> void:
	var cs: Array[Color] = []
	for i in 8:
		cs.append(colours[mini(i, colours.size() - 1)] if not colours.is_empty() else Color.WHITE)
	m.set_shader_parameter(&"colours", cs)
	m.set_shader_parameter(&"colour_count", mini(colours.size(), 8))
	m.set_shader_parameter(&"step_ticks", step_ticks)
	for key: StringName in parameters:
		m.set_shader_parameter(key, parameters[key])
