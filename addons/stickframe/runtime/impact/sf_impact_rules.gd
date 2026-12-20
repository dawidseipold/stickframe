@tool
class_name SFImpactRules
extends Resource
## How a hit's context becomes an impact (docs/FX.md §3, issue #33). Everything here is a tunable:
## how much each fact about the hit counts towards the impact's strength, and the bands that turn
## that strength into frames, hitstop and shake. The game passes its facts ([SFImpactContext]),
## Stickframe answers with a plan ([SFImpactPlan]); the game decides what to apply.
##
## Strength = Σ weight × min(fact / full, 1) + heavy bonus, clamped to 0-1.

## Block names [SFImpactView] can draw.
const BLOCKS: PackedStringArray = ["black", "white", "white_lines", "black_spikes", "palette", "cone", "disc",
	"rings", "lightning", "split", "ink", "hatch", "tint"]

@export_group("Strength")
## Damage that counts fully.
@export var damage_full: float = 30.0
@export_range(0.0, 1.0, 0.01) var damage_weight: float = 0.35
## Combo length that counts fully.
@export var combo_full: int = 10
@export_range(0.0, 1.0, 0.01) var combo_weight: float = 0.15
## Force (N) that counts fully.
@export var force_full: float = 3000.0
@export_range(0.0, 1.0, 0.01) var force_weight: float = 0.3
## Speed of the striking part (m/s) that counts fully.
@export var velocity_full: float = 12.0
@export_range(0.0, 1.0, 0.01) var velocity_weight: float = 0.2
## Distance (m) that counts fully.
@export var distance_full: float = 3.0
@export_range(0.0, 1.0, 0.01) var distance_weight: float = 0.0
## Added when the game marks the hit as a strong attack.
@export_range(0.0, 1.0, 0.01) var heavy_bonus: float = 0.25

@export_group("Bands")
## From weakest to strongest; a hit uses the last band whose min_intensity it reaches.
@export var bands: Array[SFImpactBand] = []

@export_group("Presets")
## Hand-built sequences by name: block names in order, played as they are (an `impact` event's
## preset, or the game's choice).
@export var presets: Dictionary[StringName, PackedStringArray] = {}
## Ticks each frame of a preset holds.
@export_range(1, 12) var preset_ticks: int = 2


## Strength 0-1 of a hit.
func intensity_of(c: SFImpactContext) -> float:
	if c == null:
		return 0.0
	if c.strength >= 0.0:
		return clampf(c.strength, 0.0, 1.0)
	var s: float = 0.0
	s += damage_weight * _part(c.damage, damage_full)
	s += combo_weight * _part(float(c.combo), float(combo_full))
	s += force_weight * _part(c.force, force_full)
	s += velocity_weight * _part(c.velocity, velocity_full)
	s += distance_weight * _part(c.distance, distance_full)
	if c.heavy:
		s += heavy_bonus
	return clampf(s, 0.0, 1.0)


## The band for strength [param intensity] (null without bands).
func band_for(intensity: float) -> SFImpactBand:
	var found: SFImpactBand = null
	for b in bands:
		if b != null and intensity >= b.min_intensity:
			found = b
	return found


static func _part(value: float, full: float) -> float:
	return clampf(value / full, 0.0, 1.0) if full > 0.0 else 0.0


## The rules from docs/animation/IMPACT_FRAMES.md: light hits get none or one frame, medium 2-3,
## heavy the full sequence with a flash on contact, longer hitstop and shake.
static func make_default() -> SFImpactRules:
	var r := SFImpactRules.new()
	r.bands = [
		_band(&"light", 0.0, 0, 1, [], ["black_spikes", "black"], 3, 0.0, 0),
		_band(&"medium", 0.35, 2, 3, ["black", "white_lines"], ["black_spikes", "palette", "cone", "disc", "rings"], 6, 2.0, 8),
		_band(&"heavy", 0.7, 4, 6, ["black", "white", "white_lines"], ["black_spikes", "palette", "cone", "disc", "rings", "lightning", "split", "ink", "hatch", "tint"], 10, 5.0, 16),
	]
	r.presets = {
		&"flash": PackedStringArray(["black"]),
		&"heavy_classic": PackedStringArray(["black", "white_lines", "black_spikes", "palette", "cone"]),
	}
	return r


static func _band(band_name: StringName, from: float, lo: int, hi: int, openers: Array, blocks: Array, hitstop: int, shake: float, shake_ticks: int) -> SFImpactBand:
	var b := SFImpactBand.new()
	b.name = band_name
	b.min_intensity = from
	b.frames_min = lo
	b.frames_max = hi
	b.openers = PackedStringArray(openers)
	b.blocks = PackedStringArray(blocks)
	b.hitstop_ticks = hitstop
	b.shake_amount = shake
	b.shake_ticks = shake_ticks
	return b
