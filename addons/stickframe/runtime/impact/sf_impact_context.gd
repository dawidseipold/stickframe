class_name SFImpactContext
extends RefCounted
## What the game knows about one hit (docs/FX.md §3, issue #33). The game fills it when a hit
## lands and hands it to [method SFImpactDirector.plan]; Stickframe never decides that a hit
## happened (the game owns damage, Dawid 2026-12-20). Every field is optional: what the game
## leaves at its default counts as nothing.

## Damage dealt by the hit (the game's units).
var damage: float = 0.0
## Hits in the combo so far, this one included.
var combo: int = 0
## The game counts it as a strong attack (heavy, launcher, ult...).
var heavy: bool = false
## Force of the hit in newtons (physics contact or the move's data).
var force: float = 0.0
## Speed of the striking part (sword tip, fist) at contact, metres per second.
var velocity: float = 0.0
## Distance the hit covers or knocks back, metres.
var distance: float = 0.0
## 0-1 to set the impact's strength by hand (an `impact` event's strength); -1 = from the fields above.
var strength: float = -1.0
## Name of a preset sequence in the rules to play as it is (empty = generated).
var preset: StringName = &""
## Seed of the frames. The same seed and context give the same sequence; give each hit its own.
var rng_seed: int = 0


## A context from an `impact` event's payload (strength, preset) plus the game's [param seed].
static func from_event(payload: Dictionary, hit_seed: int = 0) -> SFImpactContext:
	var c := SFImpactContext.new()
	c.strength = float(payload.get(&"strength", -1.0))
	c.preset = StringName(String(payload.get(&"preset", "")))
	c.rng_seed = hit_seed
	return c
