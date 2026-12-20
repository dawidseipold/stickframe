@tool
class_name SFImpactBand
extends Resource
## One strength band of [SFImpactRules] (docs/FX.md §3): from [member min_intensity] up, how many
## impact frames a hit gets, which blocks they are drawn from, how long each holds, and the
## hitstop and shake suggested to the game.

@export var name: StringName = &""
## The band starts at this impact strength (0-1).
@export_range(0.0, 1.0, 0.01) var min_intensity: float = 0.0
## Frames in the sequence (picked between the two with the hit's seed). 0 = no impact frame.
@export_range(0, 12) var frames_min: int = 0
@export_range(0, 12) var frames_max: int = 1
## Ticks each impact frame holds (impact frames are on ones: 1 drawing at 24 fps ≈ 2-3 ticks).
@export var ticks_per_frame: Vector2i = Vector2i(2, 3)
## Blocks the first frame may be (black or white flash on contact). Empty = any of [member blocks].
@export var openers: PackedStringArray = PackedStringArray()
## Blocks the other frames are picked from; a block never follows itself.
@export var blocks: PackedStringArray = PackedStringArray()
## Suggested freeze, gameplay ticks (the game decides, through its own clock).
@export_range(0, 60) var hitstop_ticks: int = 0
## Suggested screen shake: amplitude in art pixels and how long it decays, ticks.
@export_range(0.0, 32.0, 0.5) var shake_amount: float = 0.0
@export_range(0, 120) var shake_ticks: int = 0
