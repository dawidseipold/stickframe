class_name PTBake
extends RefCounted
## Pictures of a clip, one per tick and facing, as the playtest shows them (#234): the figure with
## all its effects, drawn by the same code as Stickframe's preview and bake. A picture is an array
## [x, y, width, height, pixels]: where its corner sits from the clip's origin, and its RGBA pixels
## packed as lossless WebP.

const DIR: String = "res://playtest/baked"
const VERSION: int = 2
## Room for drawings that reach past the figure: weapon and trail, then skills drawn on the stick model.
const FIGURE_ROOM: float = 90.0
const SKILL_ROOM: float = 230.0
## Room under the ground line.
const BELOW: int = 40


static func file_of(character: StringName, path: String) -> String:
	return "%s/%s_%s.bin" % [DIR, character, path.get_file().get_basename()]


## Whether [param path] is baked as it is now. An exported game has no sources to compare with.
static func is_fresh(character: StringName, path: String) -> bool:
	var file := FileAccess.open(file_of(character, path), FileAccess.READ)
	if file == null or file.get_32() != VERSION:
		return false
	var hash_then: String = file.get_pascal_string()
	return not FileAccess.file_exists(path) or hash_then == _mark(path)


## Changes when the clip's file does, but not with the line ends git gives it on Windows.
static func _mark(path: String) -> String:
	return FileAccess.get_file_as_string(path).replace("\r", "").md5_text()


## {ticks_right, ticks_left: PackedInt32Array (tick -> picture), pictures: Array} or {} when not baked.
static func load_bake(character: StringName, path: String) -> Dictionary:
	if not is_fresh(character, path):
		return {}
	var file := FileAccess.open(file_of(character, path), FileAccess.READ)
	file.get_32()
	file.get_pascal_string()
	return file.get_var()


## Bakes and saves [param clip]; returns the file's size.
static func bake(character: StringName, path: String, clip: SFStickClip, facings: Array[bool]) -> int:
	var data: Dictionary = {&"ticks_right": PackedInt32Array(), &"ticks_left": PackedInt32Array(), &"pictures": []}
	var known: Dictionary = {}
	for left in facings:
		var particles := SFStickParticles.new()
		var ticks := PackedInt32Array()
		for tick in SFStickTiming.length_ticks(clip):
			var picture: Array = await draw_tick(clip, tick, left, particles)
			var key: int = hash(picture)
			if not known.has(key):
				known[key] = data[&"pictures"].size()
				data[&"pictures"].append(picture)
			ticks.append(known[key])
		particles.clear()
		data[&"ticks_left" if left else &"ticks_right"] = ticks
	var file := FileAccess.open(file_of(character, path), FileAccess.WRITE)
	file.store_32(VERSION)
	file.store_pascal_string(_mark(path))
	file.store_var(data)
	var size: int = file.get_position()
	file.close()
	return size


## One tick of [param clip] with its effects. A coroutine when the clip has simulated effects.
static func draw_tick(clip: SFStickClip, tick: int, left: bool, particles: SFStickParticles) -> Array:
	var area: Rect2 = _area(clip)
	var origin := Vector2(area.end.x if left else -area.position.x, -area.position.y).round()
	var view := SFStickView.new(180.0 if left else 0.0, Vector3.ZERO, origin)
	var pose: SFStickPose = SFStickTiming.pose_at_tick(clip, tick)
	var image: Image = SFStickRaster.render(pose, clip.color, Vector2i(area.size), view)
	var frame: int = floori(tick * float(clip.rate) / SFStickTiming.TICKS_PER_SECOND)
	SFStickFx.apply(image, clip, frame, view, tick * 1000.0 / SFStickTiming.TICKS_PER_SECOND - frame * 1000.0 / clip.rate)
	if particles != null:
		await particles.draw(image, clip, tick, view)
	return pack(image, origin)


## [param image], whose pixel [param origin] is the clip's origin, as a picture.
static func pack(image: Image, origin: Vector2) -> Array:
	var used: Rect2i = image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return [0, 0, 0, 0, PackedByteArray()]
	var cut: Image = image.get_region(used)
	return [used.position.x - int(origin.x), used.position.y - int(origin.y), used.size.x, used.size.y,
		cut.save_webp_to_buffer(false)]


## A picture's pixels as an image, or null when it is empty.
static func unpack(picture: Array) -> Image:
	if picture[2] <= 0:
		return null
	var image := Image.new()
	image.load_webp_from_buffer(picture[4])
	image.convert(Image.FORMAT_RGBA8)
	return image


## The part of clip space the clip and its effects can reach.
static func _area(clip: SFStickClip) -> Rect2:
	if clip.has_meta(&"pt_area"):
		return clip.get_meta(&"pt_area")
	var box := Rect2(0.0, -60.0, 1.0, 60.0)
	for tick in SFStickTiming.length_ticks(clip):
		for p in SFStickTiming.pose_at_tick(clip, tick).points:
			box = box.expand(Vector2(p.x, p.y))
	var figure: Rect2 = box.grow(FIGURE_ROOM)
	var out: Rect2 = figure
	for e in clip.effects:
		if SFStickParticles.is_simulated(e.kind):
			var source: Vector3 = SFStickParticles.source_of(clip, e)
			var room: Rect2 = SFStickParticles.bounds_of(e)
			out = out.merge(Rect2(room.position + Vector2(source.x, source.y), room.size))
		elif not e.kind in [&"weapon_trail", &"body_smear", &"fire_trail"]:
			out = out.merge(box.grow(SKILL_ROOM))
	out = out.expand(Vector2(0.0, BELOW))
	out.size.y = BELOW - out.position.y
	out = Rect2(out.position.floor(), out.size.ceil())
	clip.set_meta(&"pt_area", out)
	return out
