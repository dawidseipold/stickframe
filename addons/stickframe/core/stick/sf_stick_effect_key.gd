@tool
class_name SFStickEffectKey
extends Resource
## A key of an effect's path (#228, Dawid 2026-12-21: "animate where the effect is"): on
## [member frame] (frames after the effect starts) the effect is at [member spot] and aims at
## [member angle] / [member turn]. Between keys both are interpolated in a straight line.

@export var frame: int = 0
## Clip-space point (X forward, Y down, Z to the side viewer), stick pixels.
@export var spot: Vector3 = Vector3.ZERO
## Degrees on the side view: 0 forward, +90 down, -90 up.
@export var angle: float = 0.0
## Degrees round the vertical: 0 in the side view's plane, +90 straight at its viewer.
@export var turn: float = 0.0
