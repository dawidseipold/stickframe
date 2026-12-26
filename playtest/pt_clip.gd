class_name PTClip
extends RefCounted
## A clip as the playtest plays it (#234): its poses, pictures and the places it passes, per tick.
## Made once per clip and part ([method of]).

## Feet this far above the clip's ground count as off it (stick pixels).
const OFF_GROUND: float = 3.0

var character: StringName
var name: String
var clip: SFStickClip
## Part of the clip that is played.
var first: int = 0
var length: int = 1
var poses: Array[SFStickPose] = []
## Hips, and the lower foot's height, per tick (clip space, Y down).
var hips := PackedVector2Array()
var feet := PackedFloat32Array()
## Ticks off the ground: from air_from up to (not with) air_to. Equal = never.
var air_from: int = 0
var air_to: int = 0
## Marker kind -> ticks.
var marks: Dictionary = {}
var baked: Dictionary = {}

var _live: Dictionary = {}
var _drawing: Dictionary = {}
var _particles: SFStickParticles

static var _cache: Dictionary = {}


static func of(character_id: StringName, slot: StringName, option: int = 0) -> PTClip:
	var names: PackedStringArray = PTMoves.options(character_id, slot)
	if names.is_empty():
		return null
	return named(character_id, names[posmod(option, names.size())], PTMoves.part_of(character_id, slot))


static func named(character_id: StringName, clip_name: String, part: Vector2i = Vector2i(0, -1)) -> PTClip:
	var key: String = _key(character_id, clip_name, part)
	if not _cache.has(key):
		_cache[key] = PTClip.new(character_id, clip_name, part)
	return _cache[key]


static func _key(character_id: StringName, clip_name: String, part: Vector2i) -> String:
	return "%s/%s/%s" % [character_id, clip_name, part]


static func is_loaded(character_id: StringName, clip_name: String, part: Vector2i = Vector2i(0, -1)) -> bool:
	return _cache.has(_key(character_id, clip_name, part))


## Takes a clip made on another thread, unless it was needed and made before.
static func keep(made: PTClip, part: Vector2i) -> void:
	var key: String = _key(made.character, made.name, part)
	if not _cache.has(key):
		_cache[key] = made


## Forgets every clip, e.g. after they were changed in the editor.
static func forget_all() -> void:
	_cache.clear()


func _init(character_id: StringName, clip_name: String, part: Vector2i) -> void:
	character = character_id
	name = clip_name
	var path: String = PTMoves.path_of(character, clip_name)
	clip = load(path)
	var whole: int = SFStickTiming.length_ticks(clip)
	first = part.x
	length = (mini(part.y, whole - 1) if part.y >= 0 else whole - 1) - first + 1
	for tick in length:
		var pose: SFStickPose = SFStickTiming.pose_at_tick(clip, first + tick)
		poses.append(pose)
		hips.append(Vector2(pose.points[2].x, pose.points[2].y))
		feet.append(maxf(pose.points[8].y, pose.points[10].y))
	for m in clip.markers:
		var tick: int = roundi(m.frame * 60.0 / clip.rate) - first
		if tick >= 0 and tick < length:
			marks[m.kind] = marks.get(m.kind, PackedInt32Array()) + PackedInt32Array([tick])
	_find_air()
	baked = PTBake.load_bake(character, path)


func _find_air() -> void:
	air_from = length
	for tick in length:
		if feet[tick] < -OFF_GROUND:
			air_from = tick
			break
	air_to = air_from
	if air_from == length:
		return
	if marks.has(&"land"):
		air_to = marks[&"land"][0]
		return
	for tick in range(air_from, length):
		if feet[tick] < -OFF_GROUND:
			air_to = tick + 1


## First tick of marker [param kind], or [param otherwise].
func mark(kind: StringName, otherwise: int) -> int:
	return marks[kind][0] if marks.has(kind) else otherwise


func impacts() -> PackedInt32Array:
	return marks.get(&"impact", PackedInt32Array())


## From here on the next move may start: the end of the strike, or of the clip.
func out_tick() -> int:
	return mark(&"out", length)


func starts_in_air() -> bool:
	return air_from == 0


func ends_in_air() -> bool:
	return air_to >= length and air_from < length


func in_air(tick: int) -> bool:
	return tick >= air_from and tick < air_to


## Way the hips go from [param tick] - 1 to [param tick].
func step(tick: int) -> Vector2:
	return hips[clampi(tick, 0, length - 1)] - hips[clampi(tick - 1, 0, length - 1)]


func is_baked(left: bool) -> bool:
	return not baked.is_empty() and not baked[&"ticks_left" if left else &"ticks_right"].is_empty()


## Picture of [param tick] (PTBake), or null while a clip without a bake is still being drawn.
func picture(tick: int, left: bool) -> Variant:
	if is_baked(left):
		return baked[&"pictures"][baked[&"ticks_left" if left else &"ticks_right"][first + tick]]
	var key: int = tick * 2 + int(left)
	if _live.has(key):
		return _live[key]
	if not _drawing.has(key):
		_drawing[key] = true
		_draw_live(tick, left, key)
	return _live.get(key)


func _draw_live(tick: int, left: bool, key: int) -> void:
	if _particles == null:
		_particles = SFStickParticles.new()
	_live[key] = await PTBake.draw_tick(clip, first + tick, left, _particles)
