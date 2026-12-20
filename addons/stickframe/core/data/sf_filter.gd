@tool
class_name SFFilter
extends SFVersionedResource
## One film filter of a camera (docs/CAMERA_DIRECTOR.md §4, #37): a post pass with a strength that
## can be keyed over scene ticks. Filters that break the house style (docs/STYLE.md: flat colour,
## no gradients, no soft blur) can be previewed but are flagged ([method breaks_style]).

enum Kind {
	## Random noise per pixel and tick (seeded).
	GRAIN,
	## Darkened corners.
	VIGNETTE,
	## Colour grade: tint, contrast and saturation (a LUT texture when set).
	GRADE,
	## Inverted colours (impact frames).
	NEGATIVE,
	## Two flat tones: everything brighter than the cut is light, the rest dark (impact frames).
	THRESHOLD,
	## Red and blue split towards the edges (small).
	CHROMATIC,
	## Streaks out from the centre.
	RADIAL_BLUR,
	## Flat lines rushing towards the centre (manga speed lines).
	SPEED_LINES,
}

## Names shown in the editor, by [enum Kind].
const NAMES: PackedStringArray = ["Grain", "Vignette", "Grade", "Negative", "Threshold", "Chromatic", "Radial blur", "Speed lines"]

@export var kind: Kind = Kind.VIGNETTE
## Off = kept but not drawn.
@export var enabled: bool = true
## Strength 0..1 when [member keys] is empty.
@export_range(0.0, 1.0, 0.01) var strength: float = 0.5
## Keyed strength: x = scene tick, y = strength. Linear between keys, held outside them.
@export var keys: PackedVector2Array = PackedVector2Array()
## GRADE: colour multiplied in.
@export var tint: Color = Color(1.0, 0.92, 0.8)
## GRADE: optional lookup texture (a 2D strip of 16 or 32 blocks).
@export var lut: Texture2D
## THRESHOLD: where light turns dark, 0..1. SPEED_LINES / GRAIN: seed.
@export_range(0.0, 1.0, 0.01) var cut: float = 0.5
@export var rng_seed: int = 1
## SPEED_LINES: colour of the lines.
@export var colour: Color = Color.WHITE


func get_current_version() -> int:
	return 1


## True when this kind of filter makes gradients or soft blur, which the house style doesn't allow
## in a final bake.
static func kind_breaks_style(k: Kind) -> bool:
	return k in [Kind.GRAIN, Kind.VIGNETTE, Kind.GRADE, Kind.CHROMATIC, Kind.RADIAL_BLUR]


func breaks_style() -> bool:
	return kind_breaks_style(kind)


## Why it breaks the style, for the flag's tooltip (empty when it doesn't).
static func style_reason(k: Kind) -> String:
	match k:
		Kind.GRAIN: return "Grain adds noise between the flat colour bands."
		Kind.VIGNETTE: return "A vignette is a soft gradient over the picture."
		Kind.GRADE: return "A grade shifts colours away from the character palettes."
		Kind.CHROMATIC: return "Chromatic split makes coloured fringes, not flat pixels."
		Kind.RADIAL_BLUR: return "Radial blur is a soft blur; the style smears with jagged edges."
	return ""


## Strength on scene [param tick] (0 when off).
func strength_at(tick: float) -> float:
	if not enabled:
		return 0.0
	if keys.is_empty():
		return strength
	var sorted: Array = Array(keys)
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	if tick <= sorted[0].x:
		return sorted[0].y
	for i in range(1, sorted.size()):
		var a: Vector2 = sorted[i - 1]
		var b: Vector2 = sorted[i]
		if tick <= b.x:
			return lerpf(a.y, b.y, (tick - a.x) / maxf(b.x - a.x, 1e-6))
	return sorted[sorted.size() - 1].y


## Keys [param value] on [param tick] (replaces a key on that tick).
func set_key(tick: int, value: float) -> void:
	var out := PackedVector2Array()
	for k in keys:
		if roundi(k.x) != tick:
			out.append(k)
	out.append(Vector2(tick, clampf(value, 0.0, 1.0)))
	keys = out
