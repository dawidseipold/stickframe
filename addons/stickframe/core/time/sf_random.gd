class_name SFRandom
extends RefCounted
## Seeded random streams. Each named stream (e.g. &"fire", &"debris") has its own generator whose
## seed comes from the base seed and the name, so drawing from one stream never changes another
## and adding a new stream never changes existing results. Same base seed, same numbers.

const _FNV_OFFSET: int = 0x811C9DC5
const _FNV_OFFSET_ALT: int = 0x050C5D1F
const _FNV_PRIME: int = 0x01000193
const _MASK_32: int = 0xFFFFFFFF

var base_seed: int:
	get:
		return _base_seed

var _base_seed: int = 0
var _streams: Dictionary[StringName, RandomNumberGenerator] = {}


func _init(seed_value: int = 0) -> void:
	_base_seed = seed_value


## The generator of stream [param name], created on first use.
func stream(name: StringName) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = _streams.get(name)
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = stream_seed(_base_seed, name)
		_streams[name] = rng
	return rng


## Every stream's state, to rewind with [method restore] (scrubbing, replays).
func snapshot() -> Dictionary[StringName, int]:
	var states: Dictionary[StringName, int] = {}
	for name: StringName in _streams:
		states[name] = _streams[name].state
	return states


## Puts streams back to a [method snapshot]. Streams created after it start over from their seed.
func restore(states: Dictionary[StringName, int]) -> void:
	for name: StringName in _streams.keys():
		if states.has(name):
			_streams[name].state = states[name]
		else:
			_streams.erase(name)
	for name: StringName in states:
		stream(name).state = states[name]


## Starts every stream over from its seed.
func reset() -> void:
	_streams.clear()


## The seed of stream [param name] under [param base]: stable across runs, platforms and
## Godot versions (own FNV-1a hash, not String.hash()).
static func stream_seed(base: int, name: StringName) -> int:
	var bytes: PackedByteArray = ("%d:%s" % [base, name]).to_utf8_buffer()
	var high: int = _fnv1a_32(bytes, _FNV_OFFSET)
	var low: int = _fnv1a_32(bytes, _FNV_OFFSET_ALT)
	return (high << 32) | low


static func _fnv1a_32(bytes: PackedByteArray, offset: int) -> int:
	var h: int = offset
	for b in bytes:
		h = ((h ^ b) * _FNV_PRIME) & _MASK_32
	return h
