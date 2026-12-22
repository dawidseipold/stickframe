extends RefCounted
## Writes an ult as a duel (#231): blue and an opponent on one clock. Every call moves the clock or
## hangs something on it, so blows, reactions and effects stay together when a beat gets longer.
## specs() gives two clips: blue's (with the effects) and "<id>_opponent" (the grey stickman).
## Poses use the params of variant_kit.gd; the opponent's are in his own terms (lean < 0 = thrown
## back), he faces blue by himself.

const Kit := preload("res://tools/variants/variant_kit.gd")
const OPPONENT_COLOR := Color("#8b8b93")
const OPPONENT: StringName = &"opponent"

## How the opponent looks when hit, in the air unless it says so.
const FOLDED: Dictionary = {"lean": 58.0, "bow": -6.0, "head": 26.0, "fa": [21, 14], "ba": [14, 20], "r": [12, -12], "l": [14, -8]}
const ARCHED: Dictionary = {"lean": -42.0, "bow": 6.0, "head": -26.0, "fa": [20, 16], "ba": [12, 24], "r": [2, 14], "l": [8, 12]}
const LIMP: Dictionary = {"lean": -30.0, "bow": 5.0, "head": -26.0, "fa": [8, 27], "ba": [-2, 31], "r": [-6, 18], "l": [6, 18]}
const TWISTED: Dictionary = {"lean": 20.0, "bow": -4.0, "head": 14.0, "fa": [-12, 24], "ba": [14, 20], "r": [-14, 8], "l": [16, 4]}
const LYING: Dictionary = {"h": 5.0, "lean": -84.0, "bow": 0.0, "head": 4.0, "fa": [29, 1], "ba": [25, 0], "r": [-6, -5], "l": [-4, -5]}
const KNEELING: Dictionary = {"h": 17.0, "lean": 22.0, "bow": -4.0, "head": 22.0, "fa": [8, 16], "ba": [-15, 14], "r": [4, -20], "l": [8, -19]}
const FLIGHT: Dictionary = {"lean": 50.0, "bow": -2.0, "head": 0.0, "r": [17, -1], "g": 13.0, "grip": true, "fa": [16, 16], "ba": [-29, 8]}
const GATHERED: Dictionary = {"lean": 12.0, "bow": -5.0, "head": 0.0, "r": [-13, -5], "g": 14.0, "grip": true, "fa": [13, 12], "ba": [-4, 18]}

var id: String
var notes: String
var now: int = 0
var hits: Array = []
var _blue: Array = [[0, {}]]
var _foe: Array = [[0, {}]]
var _effects: Array = []
var _foe_start: Dictionary
var _x: float = 0.0
var _h: float = 30.0
var _yaw: float = 0.0


func _init(clip_id: String, text: String, foe_x: float = 110.0) -> void:
	id = clip_id
	notes = text
	_foe_start = Kit.guard(foe_x, {"yaw": 180.0, "lean": 4.0, "r": [9, -5], "l": [13, -1], "a": 0.0, "grip": false})


## Blue's next key, [param ticks] later; the clock moves on.
func b(ticks: int, params: Dictionary = {}, ease: String = "io") -> void:
	now += ticks
	var p: Dictionary = params.duplicate(true)
	if p.has("yaw"):
		_yaw = p["yaw"]
	else:
		p["yaw"] = _yaw
	_x = p.get("x", _x)
	_h = p.get("h", _h)
	_blue.append([now, p, ease])


## A blow lands now: marker, and both figures hang for [param stop] ticks.
func hit(stop: int = 0) -> void:
	hits.append(now)
	if stop > 0:
		b(stop)


## The opponent moves to [param params] over [param ticks], starting [param offset] from now.
func f(ticks: int, params: Dictionary, ease: String = "io", offset: int = 0) -> void:
	var from: int = now + offset
	var last: int = _foe[-1][0]
	if from > last:
		_foe.append([from, {}])
	_foe.append([maxi(from, last) + ticks, params.duplicate(true), ease])


## An effect starting [param offset] from now.
func fx(kind: String, more: Dictionary, offset: int = 0) -> void:
	var e: Dictionary = more.duplicate(true)
	e["k"] = kind
	e["f"] = maxi(0, now + offset)
	_effects.append(e)


## Blue as lightning: gathers for [param wind] ticks facing his way, then is at [x, h] in [param ticks].
## Leaves a bolt behind.
func dart(x: float, h: float, wind: int = 4, ticks: int = 3, more: Dictionary = {}) -> void:
	var left: bool = x < _x
	if left != (absf(wrapf(_yaw, -180.0, 180.0)) > 90.0):
		_yaw += 180.0
	var slope: float = clampf(rad_to_deg(atan2(h - _h, maxf(absf(x - _x), 1.0))), -70.0, 70.0)
	if wind > 0:
		b(wind, Kit.mix(GATHERED, {"a": slope, "yaw": _yaw}), "out")
	fx("bolt_dash", {"size": 1.3}, -1)
	b(ticks, Kit.mix(Kit.mix(FLIGHT, {"x": x, "h": h, "a": slope}), more), "snap")


## Blue's and the opponent's clips.
func specs() -> Array[Dictionary]:
	return [
		{"id": id, "notes": notes, "keys": _blue, "effects": _effects, "markers": {"in": 2, "impact": hits}},
		{"id": id + "_opponent", "notes": "The opponent's side of %s, on the same clock." % id, "keys": _foe, "start": _foe_start, "character": OPPONENT, "color": OPPONENT_COLOR, "bare": true},
	]
