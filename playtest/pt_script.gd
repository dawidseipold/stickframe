class_name PTScript
extends RefCounted
## Plays a connection of [PTLinks] on a fighter: what he holds each tick, and the blows he takes.

const TIMEOUT: int = 240
## He stands this long first, so the way out of the stance is seen too.
const STAND_FIRST: int = 20

var entry: Array
var seen: Array[StringName] = []
var _step: int = 0
var _ticks: int = 0
var _waited: int = 0
var _fighter: PTFighter


func _init(fighter: PTFighter, from: Array) -> void:
	_fighter = fighter
	entry = from
	var place: Array = PTLinks.PLACES[entry[1]]
	if fighter.opponent != null:
		fighter.opponent.place(Vector2(place[3], 0.0), 1 if place[3] < place[0] else -1)
	fighter.place(Vector2(place[0], place[1]), place[2])
	fighter.clip_started.connect(_on_clip)


func _on_clip(_who: PTFighter, slot: StringName, _linked: int) -> void:
	seen.append(slot)


func stop() -> void:
	if _fighter.clip_started.is_connected(_on_clip):
		_fighter.clip_started.disconnect(_on_clip)


func is_over() -> bool:
	return _step >= entry[2].size()


## What is held this tick.
func next() -> PackedByteArray:
	if is_over():
		return PTInput.none()
	if _waited < STAND_FIRST:
		_waited += 1
		return PTInput.none()
	var step: Array = entry[2][_step]
	var words := PackedStringArray()
	for word in String(step[0]).split(" ", false):
		if word.begins_with("hit:"):
			if _ticks == 0:
				_blow(word.trim_prefix("hit:"))
		elif word.begins_with("play:"):
			if _ticks == 0:
				_fighter.perform(StringName(word.trim_prefix("play:")))
		else:
			words.append(word)
	_ticks += 1
	var until: Variant = step[1]
	if until is int and _ticks >= until or until is StringName and (_reached(until) or _ticks > TIMEOUT):
		_step += 1
		_ticks = 0
	return PTInput.from_words(" ".join(words))


func _reached(until: StringName) -> bool:
	match until:
		&"@air":
			return _fighter.clip.in_air(_fighter.tick) and _fighter.tick >= _fighter.clip.air_from + 6
		&"@top":
			return _fighter.clip.in_air(_fighter.tick) and _fighter.clip.step(_fighter.tick + 1).y >= 0.0 and _fighter.tick >= _fighter.clip.air_from + 3
	return _fighter.slot == until


func _blow(kind: String) -> void:
	var by: PTFighter = _fighter.opponent
	match kind:
		"light":
			_fighter.take_blow(by, &"light_side")
		"heavy":
			_fighter.take_blow(by, &"heavy_side")
		"heavy_up":
			_fighter.take_blow(by, &"heavy_up")
		"wall":
			_fighter.take_blow(by, &"heavy_side")
		"break":
			_fighter.poise = 1.0
			_fighter.take_blow(by, &"heavy_side")
		"tired":
			_fighter.hp = 10.0
		"ko":
			_fighter.hp = 1.0
			_fighter.take_blow(by, &"heavy_side")


## Whether the expected clips have come, in order (others may lie between them).
func came_true() -> bool:
	var at: int = 0
	for slot in seen:
		if at < entry[3].size() and slot == entry[3][at]:
			at += 1
	return at == entry[3].size()
