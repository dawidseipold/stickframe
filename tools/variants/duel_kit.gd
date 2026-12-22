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
## Where the opponent is (hips) and how far he has turned over.
var foe: Vector2
var foe_flip: float = 0.0
var _fly: int = 0
var _flip: float = 0.0
var _blows: int = 0
var _x: float = 0.0
var _h: float = 30.0
var _yaw: float = 0.0


func _init(clip_id: String, text: String, foe_x: float = 110.0) -> void:
	id = clip_id
	notes = text
	foe = Vector2(foe_x, 30.0)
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
	foe = Vector2(params.get("x", foe.x), params.get("h", foe.y))
	foe_flip = params.get("flip", foe_flip)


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


## Blue turns towards [param direction] (1 right, -1 left).
func face(direction: float) -> void:
	var left: bool = absf(wrapf(_yaw, -180.0, 180.0)) > 90.0
	if left != (direction < 0.0):
		_yaw += 180.0


## His turn plus [param more] degrees (half a turn when nothing is said); the clock is not touched.
func turned(more: float = 180.0) -> float:
	_yaw += more
	return _yaw


## The turn that faces the opponent from the place [param x].
func facing(x: float) -> float:
	face(1.0 if foe.x >= x else -1.0)
	return _yaw


## Turns towards the place [param x] and gives the new turn.
func towards(x: float) -> float:
	face(1.0 if x >= _x else -1.0)
	return _yaw


## How long the opponent is still in flight, when he was thrown by hand.
func set_fly(ticks: int) -> void:
	_fly = ticks


## A crystal in the air at [param at] that stays until close_crystals() is called.
## Its pieces are gone after [param fade] ticks (0 = they fall to the ground).
func crystal(at: Array, size: float, seed: int, fade: int = 34) -> void:
	fx("ice_crystal", {"air": at, "size": size, "seed": seed, "s": {"hold_ticks": 0, "crack_ticks": 6, "air_fade_ticks": fade}, "open": true})


## Every crystal still waiting breaks [param offset] from now.
func close_crystals(offset: int = 0) -> void:
	for e: Dictionary in _effects:
		if e.get("open", false):
			e.erase("open")
			e["s"]["hold_ticks"] = maxi(0, now + offset - int(e["f"]) - 12)


## Every crystal still waiting flies into [param x], [param h] and breaks there, [param offset] from now.
func gather_crystals(x: float, h: float, offset: int = 0) -> void:
	for e: Dictionary in _effects:
		if e.get("open", false):
			var at: Array = e["air"]
			var hit_at: int = now + offset - int(e["f"])
			e["moves"] = [[0, at[0], 0.0], [hit_at - 8, at[0], 0.0], [hit_at, lerpf(at[0], x, 0.85), (h - float(at[1])) * 0.85]]
	close_crystals(offset - 9)


## The last long [param kind] planned for about [param planned] ticks breaks [param offset] from now instead.
func cut_ice(kind: String, planned: int, offset: int = 0) -> void:
	for e: Dictionary in _effects:
		if e["k"] == kind and int(e["s"]["hold_ticks"]) > planned / 3 and int(e["f"]) + int(e["s"]["hold_ticks"]) + 14 > now - 60:
			e["s"]["hold_ticks"] = maxi(0, now + offset - int(e["f"]) - 14)


## Blue stands or crouches on the ground at [param x] facing the opponent.
func stand(ticks: int, x: float, params: Dictionary = {}, ease: String = "io") -> void:
	face(1.0 if foe.x >= x else -1.0)
	var p: Dictionary = Kit.mix({"x": x, "h": 30.0, "lean": 4.0, "bow": -1.0, "head": 0.0, "f": [x + 9, 0], "b": [x - 10, 0], "r": [-4, -10], "a": 14.0, "g": 14.0, "grip": true}, params)
	b(ticks, p, ease)


## Blue drops out of the air to the ground at [param x].
func land(ticks: int, x: float) -> void:
	face(1.0 if foe.x >= x else -1.0)
	b(ticks, {"x": x, "h": 31.0, "lean": 12.0, "bow": -2.0, "r": [2, -6], "a": 40.0, "fa": [9, 25], "ba": [-9, 27], "grip": true, "g": 14.0}, "down")
	b(4, {"h": 17.0, "lean": 20.0, "bow": -4.0, "f": [x + 14, 0], "b": [x - 20, 0]}, "out")


## He lifts the spear and drives the butt into the ground at [param x].
func plant(x: float, up_ticks: int = 10, still: int = 4) -> void:
	stand(up_ticks, x, {"h": 32.0, "lean": -6.0, "bow": 2.0, "R": [10, 46], "a": 90.0, "head": -6.0}, "out")
	b(still)
	b(3, {"h": 19.0, "lean": 16.0, "bow": -4.0, "head": 4.0, "R": [13, 17], "a": 90.0, "f": [x + 13, 0], "b": [x - 16, 0]}, "snap")


## Ice that breaks [param until] ticks from [param offset]: [param last] is how long it grows.
func ice(kind: String, until: int, more: Dictionary, offset: int = 0) -> void:
	var grows: Dictionary = {"ice_crystal": 12, "ice_crown": 20, "ice_prison": 14, "ice_nova": 20, "ice_burst": 20, "ice_spike": 14, "ice_rampart": 14}
	var e: Dictionary = more.duplicate(true)
	e["s"] = Kit.mix({"hold_ticks": maxi(0, until - int(grows.get(kind, 30))), "crack_ticks": 6}, more.get("s", {}))
	fx(kind, e, offset)


## A bolt from the sky onto the ground at [param x].
func sky(x: float, size: float = 1.3, offset: int = 0) -> void:
	fx("bolt_strike" if size >= 1.5 else "bolt_quick", {"to": [x, 0], "size": size, "seed": _effects.size() + 1}, offset - 2)


## One blow from [param side] (-1 left of him, 1 right): blue is there as the opponent arrives,
## strikes, and sends him [param dx], [param dh] further over [param fly] ticks. Kinds: up, down, flat
## (thrust), spin (a full turn), over (a somersault). Blows alternate between lightning and ice.
func swing(kind: String, side: float, dx: float, dh: float, fly: int = 8, stop: int = 2) -> void:
	var start: Dictionary = {"up": [-42.0, -6.0], "down": [155.0, 14.0], "flat": [0.0, 0.0], "spin": [-6.0, 0.0], "over": [150.0, 18.0]}
	var air: bool = foe.y > 48.0 or kind == "over"
	var x: float = foe.x + side * 48.0
	var h: float = maxf(foe.y, 42.0) + float(start[kind][1]) if air else 21.0
	var wind: int = maxi(4, _fly)
	var far: bool = Vector2(_x, _h).distance_to(Vector2(x, h)) > 80.0
	face(-side)
	var ready: Dictionary = Kit.mix(GATHERED, {"x": x, "h": h, "a": start[kind][0], "yaw": _yaw, "flip": _flip})
	if not air:
		ready = Kit.mix(ready, {"f": [x + 13, 0], "b": [x - 15, 0]})
	if far:
		if wind > 6:
			b(wind - 4, {"head": -4.0}, "out")
			wind = 4
		fx("bolt_dash", {"size": 1.3})
	b(wind, ready, "out")
	var blow: Dictionary
	var ticks: int = 2
	match kind:
		"up": blow = {"a": 112.0, "r": [8, 16], "lean": -12.0, "bow": 4.0, "h": h + (12.0 if air else 9.0)}
		"down": blow = {"a": -26.0, "r": [15, -6], "lean": 32.0, "bow": -4.0, "h": h - (6.0 if air else 2.0)}
		"flat": blow = {"a": 0.0, "r": [18, -1], "lean": 40.0, "bow": -2.0, "x": x - side * 12.0}
		"spin":
			_yaw += 360.0
			ticks = 5
			blow = {"a": -4.0, "r": [15, 0], "lean": 18.0, "yaw": _yaw, "x": x - side * 6.0}
		"over":
			_flip += 360.0
			ticks = 5
			blow = {"a": -22.0, "r": [15, -4], "lean": 26.0, "bow": -4.0, "flip": _flip}
	if air:
		blow = Kit.mix(blow, {"fa": [16, 17], "ba": [-22, 18]})
	else:
		blow = Kit.mix(blow, {"f": [x + 18, 0], "b": [x - 22, 0]} if kind != "up" else {"f": [x + 10, 0], "b": [x - 9, 0]})
	b(ticks, blow, "snap")
	var grow: float = minf(0.6, _blows * 0.05)
	if _blows % 2 == 0:
		fx("bolt_fist", {"spot": [foe.x, foe.y + 6.0], "size": 1.4 + grow, "seed": _blows + 1}, -1)
	else:
		ice("ice_crystal", 0, {"air": [foe.x, maxf(foe.y, 26.0)], "size": 0.42 + grow * 0.4, "seed": _blows + 1, "s": {"air_fade_ticks": 16, "density": 0.6}}, -2)
	_blows += 1
	var pose: Dictionary = {"up": ARCHED, "down": FOLDED, "flat": FOLDED, "spin": TWISTED, "over": LIMP}[kind]
	f(2, Kit.mix(pose, {"x": foe.x - side * 5.0, "h": foe.y + 1.0}), "snap", -1)
	hit(stop)
	f(fly, {"x": foe.x + dx, "h": foe.y + dh, "flip": foe_flip - 40.0 - absf(dh)}, "up" if dh > 20.0 else "lin")
	_fly = fly


## Blows one after another: [kind, side, dx, dh, fly].
func combo(list: Array) -> void:
	for c: Array in list:
		swing(c[0], c[1], c[2], c[3], c[4] if c.size() > 4 else 8)


## The opponent hits the ground at [param x] after [param ticks], bounces and lies there.
func crash(ticks: int, x: float, big: float = 1.0, offset: int = 0) -> void:
	var turn: float = 360.0 * floorf(foe_flip / 360.0)
	f(ticks, Kit.mix(LYING, {"x": x, "flip": turn}), "lin", offset)
	var at: int = offset + ticks
	fx("bolt_ground", {"spot": [x, 0], "size": 1.4 + big * 0.6, "len": 30}, at)
	ice("ice_nova", 34, {"spot": [x, 0], "size": 0.55 + 0.25 * big, "seed": _effects.size()}, at)
	f(5, {"h": 10.0 + 8.0 * big, "lean": -62.0, "fa": [18, 14], "ba": [10, 18]}, "out")
	f(6, Kit.mix(LYING, {"x": x + 4.0, "flip": turn}), "in")
	_fly = 0


## The ground throws him up again: a spike of ice under him.
func erupt(dx: float, h: float, ticks: int = 14, size: float = 1.1) -> void:
	ice("ice_spike", 26, {"to": [foe.x, 0], "size": size, "seed": _effects.size()}, -1)
	f(ticks, Kit.mix(ARCHED, {"x": foe.x + dx, "h": h, "flip": foe_flip - 360.0}), "up")
	hits.append(now)
	_fly = ticks


## He hangs locked in a crystal for [param ticks] (it breaks then).
func freeze(ticks: int, size: float = 1.15, pose: Dictionary = LIMP) -> void:
	ice("ice_crystal", ticks, {"air": [foe.x, foe.y], "size": size, "seed": _effects.size()})
	f(4, Kit.mix(pose, {"x": foe.x, "h": foe.y + 2.0, "flip": 360.0 * roundf(foe_flip / 360.0)}), "out")
	_fly = 0


## The great strike on [param x], [param offset] from now; it takes the opponent down with it.
func judgement(x: float, offset: int = 0, crown: float = 0.95) -> void:
	fx("lightning", {"to": [x, 0], "size": 1.0}, offset - 3)
	var turn: float = 360.0 * floorf(foe_flip / 360.0)
	f(4 if foe.y > 40.0 else 2, Kit.mix(LYING, {"x": x, "flip": turn}), "lin", offset)
	ice("ice_crown", 60, {"spot": [x, 0], "size": crown, "reach": 0.8, "seed": _effects.size()}, offset + 3)
	fx("bolt_ground", {"spot": [x, 0], "size": 2.2, "len": 46}, offset + 3)
	f(5, {"h": 20.0, "lean": -60.0, "fa": [18, 14], "ba": [10, 18]}, "out")
	f(6, Kit.mix(LYING, {"x": x + 4.0, "flip": turn}), "in")
	hits.append(now + offset)
	_fly = 0


## [param count] cuts straight through the hanging opponent, each from another side, ever faster.
func dashes(count: int, reach: float = 78.0) -> void:
	var c: Vector2 = foe
	for i in count:
		var a: float = 0.35 + PI * (i % 2) + 0.7 * (i % 3) - 0.5
		var at := Vector2(c.x + cos(a) * reach, maxf(26.0, c.y + sin(a) * reach * 0.6))
		dart(at.x, at.y, maxi(2, 6 - i), 3)
		if i % 3 == 2:
			ice("ice_crystal", 4, {"air": [c.x, maxf(26.0, c.y)], "size": 0.5 + i * 0.04, "seed": i + 1, "s": {"air_fade_ticks": 18, "density": 0.6}}, -6)
		else:
			fx("bolt_fist", {"spot": [c.x, c.y], "size": 1.3 + i * 0.12, "seed": i + 1}, -1)
		f(2, Kit.mix([TWISTED, ARCHED, FOLDED, LIMP][i % 4], {"x": c.x + cos(a) * 7.0, "h": c.y + 3.0 + i, "flip": foe_flip + cos(a) * 40.0}), "snap", -2)
		hit(1)
	_fly = 0


## He takes the opponent on the point and carries him to a wall of ice at [param to_x]; bolts fall
## behind them. The opponent comes off it again, [param back] towards the middle.
func carry(to_x: float, back: float = 60.0, lift: float = 40.0) -> void:
	var s: float = 1.0 if to_x > foe.x else -1.0
	ice("ice_rampart", 44, {"to": [to_x + s * 22.0, 0], "turn": 0 if s > 0.0 else 180, "size": 0.75 + foe.y / 400.0, "reach": 0.4, "seed": _effects.size()}, -4)
	var y: float = foe.y
	face(s)
	b(maxi(5, _fly), Kit.mix(GATHERED, {"x": foe.x - s * 66.0, "h": maxf(22.0, y - 4.0), "a": 2.0}), "out")
	b(2, Kit.mix(FLIGHT, {"x": foe.x - s * 52.0, "h": maxf(24.0, y - 6.0), "a": 2.0}), "snap")
	fx("bolt_fist", {"spot": [foe.x, y], "size": 1.8})
	f(2, Kit.mix(FOLDED, {"x": foe.x + s * 3.0, "flip": 360.0 * roundf(foe_flip / 360.0)}), "snap", -1)
	hit(3)
	var from: float = foe.x
	f(11, {"x": to_x, "h": maxf(y, 34.0)}, "lin")
	for i in 3:
		sky(lerpf(from, to_x, 0.2 + 0.3 * i), 1.3, 3 + i * 3)
	b(11, {"x": to_x - s * 54.0, "h": maxf(28.0, y - 6.0)}, "lin")
	fx("bolt_fist", {"spot": [to_x, maxf(y, 34.0)], "size": 2.2})
	f(2, Kit.mix(ARCHED, {"x": to_x + s * 3.0}), "snap", -1)
	hit(5)
	b(4, Kit.mix(GATHERED, {"x": to_x - s * 60.0, "a": -30.0}), "out")
	b(2, {"a": 100.0, "r": [8, 16], "lean": -10.0, "bow": 4.0}, "snap")
	f(11, {"x": to_x - s * back, "h": maxf(y, 34.0) + lift, "flip": foe_flip + s * 330.0}, "up")
	hit(2)
	_fly = 9


## He ploughs the lying opponent through the ground to [param to_x], ice standing up in the furrow,
## and throws him up to [param up] at the end of it.
func drag(to_x: float, up: float = 100.0) -> void:
	var s: float = 1.0 if to_x > foe.x else -1.0
	face(s)
	b(8, Kit.mix(GATHERED, {"x": foe.x - s * 46.0, "h": 40.0, "a": -30.0}), "down")
	b(3, {"x": foe.x - s * 40.0, "h": 18.0, "lean": 40.0, "bow": -4.0, "r": [15, -6], "a": -16.0, "f": [foe.x - s * 22.0, 0], "b": [foe.x - s * 66.0, 0]}, "snap")
	fx("bolt_ground", {"spot": [foe.x, 0], "size": 1.8, "len": 26})
	hit(3)
	var ride: int = maxi(10, int(absf(to_x - foe.x) / 9.0))
	var from: float = foe.x
	fx("ice_shards", {"to": [from + s * 6.0, 0], "turn": 0 if s > 0.0 else 180, "size": 0.55, "reach": absf(to_x - from) / 130.0, "s": {"hold_ticks": 34}, "seed": _effects.size()})
	f(ride, {"x": to_x, "lean": -70.0, "h": 8.0, "fa": [22, 10], "ba": [17, 4]}, "lin")
	for i in 2:
		sky(lerpf(from, to_x, 0.25 + 0.4 * i), 1.4, 4 + i * 6)
	b(ride, {"x": to_x - s * 42.0, "f": [to_x - s * 24.0, 0], "b": [to_x - s * 68.0, 0]}, "lin")
	b(4, {"h": 17.0, "r": [10, -10], "a": -20.0}, "out")
	b(2, {"h": 31.0, "lean": -14.0, "bow": 5.0, "r": [8, 17], "a": 108.0}, "snap")
	fx("bolt_fist", {"spot": [to_x, 24], "size": 1.8})
	f(12, Kit.mix(ARCHED, {"x": to_x + s * 8.0, "h": up, "flip": foe_flip - 330.0}), "up")
	hit(3)
	_fly = 9


## From high above onto the lying opponent: the ground breaks under him and gives him back,
## [param up] high.
func pounce(up: float = 110.0, dx: float = 0.0) -> void:
	face(1.0 if foe.x >= _x else -1.0)
	var x: float = foe.x
	b(5, {"h": 17.0, "lean": 24.0, "bow": -5.0, "r": [-8, -8], "a": 30.0}, "out")
	b(11, {"x": x - 8.0, "h": 168.0, "lean": -8.0, "bow": 4.0, "r": [3, 17], "a": 100.0, "fa": [15, 14], "ba": [-8, 22], "head": 6.0}, "up")
	sky(x - 60.0, 1.4)
	sky(x + 60.0, 1.4, 4)
	b(7, {"h": 172.0, "r": [3, 15], "a": -90.0, "lean": 8.0}, "io")
	b(4, {"x": x - 4.0, "h": 50.0, "lean": 14.0, "bow": -5.0, "r": [6, 2], "a": -90.0, "fa": [12, 12], "ba": [-2, 16]}, "in")
	fx("bolt_ground", {"spot": [x, 0], "size": 2.2, "len": 34})
	ice("ice_burst", 24, {"spot": [x, 0], "size": 0.6, "reach": 0.7, "seed": _effects.size()})
	f(2, {"h": 9.0, "fa": [22, 20], "ba": [14, 22], "lean": -66.0}, "snap", -1)
	hit(5)
	f(13, Kit.mix(ARCHED, {"x": x + dx, "h": up, "flip": foe_flip - 330.0}), "up")
	b(8, {"x": x - 46.0, "h": 58.0, "lean": 10.0, "a": 10.0, "r": [0, 0]}, "out")
	_fly = 6


## The opponent comes at blue himself: two blows that meet only the shaft (ice jumps off it), one that
## meets nothing, and an answer that leaves him open.
func parry() -> void:
	var s: float = 1.0 if foe.x > _x else -1.0
	var turn: float = 360.0 * roundf(foe_flip / 360.0)
	var at: float = _x + s * 27.0
	face(s)
	b(4, {"h": 27.0, "lean": 0.0, "bow": 1.0, "r": [9, -2], "a": 62.0, "g": 14.0, "grip": true, "head": 0.0, "f": [_x + s * 11.0, 0], "b": [_x - s * 12.0, 0]}, "out")
	f(9, {"x": lerpf(foe.x, at, 0.55), "h": 27.0, "lean": 26.0, "bow": -2.0, "head": 0.0, "fa": [14, 20], "ba": [-16, 18], "r": [-12, 0], "l": [10, 2], "flip": turn, "yaw": 180.0 if s > 0.0 else 0.0}, "in", -2)
	b(7)
	for i in 2:
		f(3, {"x": at, "h": 28.0, "lean": 22.0, "r": [18, 4 - i * 8] if i == 0 else [-8, 0], "l": [-6, 0] if i == 0 else [18, 2], "fa": [16, 23], "ba": [-18, 20]}, "snap", 2)
		b(5, {"a": 62.0 if i == 0 else 118.0, "r": [11, 2 - i * 3]}, "out")
		ice("ice_crystal", 0, {"air": [lerpf(_x, at, 0.62), 40.0 - i * 6.0], "size": 0.3, "seed": i + 3, "s": {"air_fade_ticks": 14, "density": 0.6}}, -3)
		b(3, {"x": _x - s * 4.0, "lean": -6.0}, "out")
		f(4, {"lean": 8.0, "r": [-8, 2], "l": [8, 4]}, "out", -1)
		b(4)
	f(5, {"x": at + s * 4.0, "h": 24.0, "lean": 4.0, "r": [-16, 6], "l": [12, 2]}, "out")
	b(5)
	f(3, {"x": at - s * 14.0, "h": 24.0, "lean": 40.0, "r": [19, 0], "l": [-10, 2], "fa": [20, 17], "ba": [-24, 10]}, "snap")
	var behind: float = at + s * 34.0
	fx("bolt_dash", {"size": 1.2})
	b(3, {"x": behind, "h": 25.0, "lean": 20.0, "f": [behind + s * 14.0, 0], "b": [behind - s * 14.0, 0]}, "snap")
	sky(at - s * 14.0, 1.5, 2)
	face(-s)
	b(5, {"a": 62.0, "f": [behind - s * 12.0, 0], "b": [behind + s * 12.0, 0], "lean": 6.0}, "io")
	f(7, Kit.mix(ARCHED, {"x": at - s * 10.0, "h": 27.0, "fa": [10, 26], "ba": [-8, 27], "yaw": 0.0 if s > 0.0 else 180.0}), "snap", -1)
	hit(4)
	_fly = 3


## Blue's and the opponent's clips.
func specs() -> Array[Dictionary]:
	for e: Dictionary in _effects:
		if e["k"] == "bolt_weapon" and int(e["f"]) + int(e.get("len", 0)) > int(hits[-1]) + 40:
			e["len"] = int(hits[-1]) + 40 - int(e["f"])
	return [
		{"id": id, "notes": notes, "keys": _blue, "effects": _effects, "markers": {"in": 2, "impact": hits}},
		{"id": id + "_opponent", "notes": "The opponent's side of %s, on the same clock." % id, "keys": _foe, "start": _foe_start, "character": OPPONENT, "color": OPPONENT_COLOR, "bare": true},
	]
