@tool
class_name SFStickParticles
extends RefCounted
## Draws the plugin's simulated effects (sparks, lightning, explosion, ice, water, wind) on the stick
## model (#228). Each [SFStickEffect] of such a kind carries the plugin's own settings resource
## ([member SFStickEffect.settings]), so every control of the effect is there; this class runs one
## seeded simulation per effect, in metres at the game's pixel scale, starting where its anchor was
## on its first frame, and draws it through the current [SFStickView] behind or in front of the
## figure. Keep one instance per preview or bake: it caches the running simulations and the images
## already drawn. [method draw] is a coroutine (lightning renders in its own viewport): await it.

## Art pixels per metre: the stick model is drawn at the game camera's scale.
const PIXELS_PER_METRE: float = 39.1
## Ticks back along the anchor's path that aim sparks and water along the swing (as in the 3D bake).
const AIM_TICKS: int = 3
## Smallest anchor move (stick pixels) that still aims an effect; below it the settings' angle wins.
const AIM_MIN_MOVE: float = 0.8
## Explosions placed higher than this above the floor (metres) start in the air over the real floor.
const LIFT_MIN_METRES: float = 0.05
## Space kept behind an explosion's emitter, metres.
const ROOM_BEHIND_METRES: float = 2.5

## Simulations that draw stick effects (SFStickEffect.KINDS names which kind runs which).
const SIMULATIONS: Array[StringName] = [&"sparks", &"lightning", &"explosion", &"ice", &"water", &"wind"]

## The cheaper explosion grid (preview); a bake uses the full one.
var preview: bool = false

## Effect instance id -> {sim, signature, images: {view key: [shown tick, image, origin]}}.
var _runs: Dictionary = {}


static func is_simulated(kind: StringName) -> bool:
	return SIMULATIONS.has(SFStickEffect.simulation_of(kind))


## A fresh settings resource for [param kind]: the plugin's defaults with the kind's own presets
## (e.g. the ice attack). Null if the kind isn't simulated.
static func make_settings(kind: StringName) -> Resource:
	var s: Resource = _plain_settings(SFStickEffect.simulation_of(kind))
	if s != null:
		var preset: Dictionary = SFStickEffect.KINDS[kind][7]
		for key: StringName in preset:
			s.set(key, preset[key])
	return s


static func _plain_settings(simulation: StringName) -> Resource:
	match simulation:
		&"sparks":
			return SFSparkSettings.new()
		&"lightning":
			return SFLightningSettings.new()
		&"explosion":
			return SFExplosionSettings.new()
		&"ice":
			return SFIceSettings.new()
		&"water":
			return SFWaterSettings.new()
		&"wind":
			return SFWindSettings.new()
	return null


## Ticks the effect runs for (its settings' own length).
static func length_ticks(e: SFStickEffect) -> int:
	var s: Resource = e.get_settings()
	return int(s.get(&"length_ticks")) if s != null else 0


## Whether [param e] starts on the ground under its anchor (ice, explosion, lightning, a geyser, a
## wave, a tornado) rather than at the anchor itself.
static func starts_on_ground(e: SFStickEffect) -> bool:
	var s: Resource = e.get_settings()
	if s is SFWaterSettings:
		return (s as SFWaterSettings).starts_on_ground()
	if s is SFWindSettings:
		return (s as SFWindSettings).starts_on_ground()
	return s is SFIceSettings or s is SFExplosionSettings or s is SFLightningSettings


## Where the effect starts, in clip space: its anchor on its first frame (on the ground below it
## for effects that rise from the ground).
static func source_of(clip: SFStickClip, e: SFStickEffect) -> Vector3:
	return SFStickEffect.start_point(clip, e, starts_on_ground(e))


## The camera basis of [param view] in the simulations' world (x forward, y up, z to the side viewer).
static func view_basis(view: SFStickView) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(view.yaw)) * Basis(Vector3.RIGHT, -deg_to_rad(view.pitch))


## The pixels the effect can cover around its source (canvas pixels, any view).
static func bounds_of(e: SFStickEffect) -> Rect2:
	if e.get_settings() == null:
		return Rect2()
	return bounds_of_settings(_effective_settings(e, Vector2.ZERO), pixels_per_metre(e))


## Art pixels per metre of effect [param e]: its size scales the whole simulation as drawn
## (Dawid 2026-12-21: "what scale it has").
static func pixels_per_metre(e: SFStickEffect) -> float:
	return PIXELS_PER_METRE * clampf(e.size, 0.1, 4.0)


## The pixels settings [param s] can cover around their source (canvas pixels, any view), drawn at
## [param ppm] pixels per metre.
static func bounds_of_settings(s: Resource, ppm: float = PIXELS_PER_METRE) -> Rect2:
	var pixel: float = 1.0 / ppm
	var r := Rect2()
	if s is SFSparkSettings:
		r = SFSparkSim.get_bounds(s, pixel)
	elif s is SFIceSettings:
		r = SFIceSim.get_bounds(s, pixel)
	elif s is SFLightningSettings:
		r = SFLightningSim.get_bounds(s, pixel)
	elif s is SFWaterSettings:
		r = SFWaterSim.get_bounds(s, pixel)
	elif s is SFWindSettings:
		r = SFWindSim.get_bounds(s, pixel)
	elif s is SFExplosionSettings:
		r = SFExplosionSim.get_bounds(s, pixel)
	# Turned views see the depth too: make it as wide on both sides as its widest side.
	var side: float = maxf(-r.position.x, r.end.x)
	return Rect2(-side, r.position.y, side * 2.0, r.size.y)


## Draws the simulated effects running at clip tick [param tick] (60 per second) into
## [param image], the figure drawn through [param view]. A coroutine.
func draw(image: Image, clip: SFStickClip, tick: int, view: SFStickView) -> void:
	if clip == null or clip.effects.is_empty():
		return
	var behind: Array = []
	var front: Array = []
	var alive: Dictionary = {}
	for e in clip.effects:
		if not is_simulated(e.kind) or e.get_settings() == null:
			continue
		var local: int = tick - roundi(e.frame * float(SFStickTiming.TICKS_PER_SECOND) / clip.rate)
		if local < 0 or local >= length_ticks(e):
			continue
		if SFStickEffect.simulation_of(e.kind) == &"explosion" and not SFExplosionSim.is_supported():
			continue
		alive[e.get_instance_id()] = true
		var layer: Array = await _layer(clip, e, local, view)
		if layer.is_empty():
			continue
		var s: Resource = e.get_settings()
		if s.get(&"in_front") == true:
			front.append(layer)
		else:
			behind.append(layer)
	if behind.is_empty() and front.is_empty():
		return
	var figure: Image = image.duplicate()
	if not behind.is_empty():
		image.fill(Color(0, 0, 0, 0))
		for layer in behind:
			_blend(image, layer)
		image.blend_rect(figure, Rect2i(Vector2i.ZERO, figure.get_size()), Vector2i.ZERO)
	for layer in front:
		_blend(image, layer)


## Frees the simulations (the explosion's GPU memory).
func clear() -> void:
	for id: int in _runs:
		var sim: Object = _runs[id][&"sim"]
		if sim != null and sim.has_method(&"free_gpu"):
			sim.call(&"free_gpu")
	_runs.clear()


static func _blend(image: Image, layer: Array) -> void:
	var src: Image = layer[0]
	image.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), layer[1])


## [image, top-left on the canvas] of effect [param e] at its own tick [param local].
func _layer(clip: SFStickClip, e: SFStickEffect, local: int, view: SFStickView) -> Array:
	var run: Dictionary = _run_for(clip, e)
	var sim: Object = run[&"sim"]
	var shown: int = _shown(sim, local)
	var bounds: Rect2 = bounds_of_settings(sim.get(&"settings"), pixels_per_metre(e))
	var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	var origin: Vector2 = -bounds.position
	var key: String = "%.2f|%.2f|%.2f" % [view.yaw, view.pitch, e.turn]
	var images: Dictionary = run[&"images"]
	var cached: Array = images.get(key, [])
	var picture: Image
	if not cached.is_empty() and int(cached[0]) == shown:
		picture = cached[1]
	else:
		if int(sim.get(&"tick")) > shown:
			sim.call(&"reset")
		sim.call(&"run_to", shown)
		picture = await sim.call(&"render", size, 1.0 / pixels_per_metre(e), origin, 1, _turned_basis(e, view))
		images[key] = [shown, picture]
	if picture == null:
		return []
	var place: Vector3 = run[&"source"]
	var ice := sim.get(&"settings") as SFIceSettings
	if ice != null and ice.attack == SFIceSettings.Attack.CLUSTER and not e.moves.is_empty():
		# A hanging crystal follows its path (ice on the ground stays where it grew).
		place = e.move_at(local * clip.rate / float(SFStickTiming.TICKS_PER_SECOND))[0]
	var at: Vector2 = view.to_screen(place) - origin
	return [picture, Vector2i(at.round())]


## The camera an effect is drawn with: the view's, turned the other way for ice skills aimed in 3D
## (their simulation always heads forward, so the camera turns round it instead).
static func _turned_basis(e: SFStickEffect, view: SFStickView) -> Basis:
	var b: Basis = view_basis(view)
	if SFStickEffect.simulation_of(e.kind) == &"ice":
		var turn: float = e.turn if e.moves.is_empty() else float(e.move_at(0.0)[2])
		if e.aim == SFStickEffect.Aim.FIXED or not e.moves.is_empty():
			b = Basis(Vector3.UP, deg_to_rad(turn)) * b
	return b


func _shown(sim: Object, local: int) -> int:
	var s: Resource = sim.get(&"settings")
	if sim is SFSparkSim:
		return SFSparkSim.shown_tick(local, s)
	if sim is SFIceSim:
		return SFIceSim.shown_tick(local, s)
	if sim is SFLightningSim:
		return SFLightningSim.shown_tick(local, s)
	if sim is SFWaterSim:
		return SFWaterSim.shown_tick(local, s)
	if sim is SFWindSim:
		return SFWindSim.shown_tick(local, s)
	return SFExplosionSim.shown_tick(local, s)


## The effect's simulation, made again when the effect, its settings or its source changed.
func _run_for(clip: SFStickClip, e: SFStickEffect) -> Dictionary:
	var source: Vector3 = source_of(clip, e)
	var aim: Vector2 = _aim(clip, e)
	var sig: String = _signature(e, source, aim)
	var id: int = e.get_instance_id()
	var run: Dictionary = _runs.get(id, {})
	if not run.is_empty() and run[&"signature"] == sig:
		return run
	if not run.is_empty() and run[&"sim"].has_method(&"free_gpu"):
		run[&"sim"].call(&"free_gpu")
	var s: Resource = _effective_settings(e, aim)
	var ppm: float = pixels_per_metre(e)
	source = lift_into_air(s, source, ppm)
	var height: float = -source.y / ppm
	var sim: Object
	if s is SFSparkSettings:
		sim = SFSparkSim.new(s, height, aim / ppm)
	elif s is SFWaterSettings:
		sim = SFWaterSim.new(s, height)
	elif s is SFWindSettings:
		sim = SFWindSim.new(s, height)
	elif s is SFIceSettings:
		sim = SFIceSim.new(s)
	elif s is SFLightningSettings:
		sim = SFLightningSim.new(s)
	else:
		sim = SFExplosionSim.new(s, preview)
		(sim as SFExplosionSim).emitter_path = blast_path(clip, e, s)
	run = {&"sim": sim, &"signature": sig, &"source": source, &"images": {}}
	_runs[id] = run
	return run


## An explosion placed in the air (a figure jumping, a skill dragged up high) starts up there,
## but its simulation keeps the real floor, so the fire doesn't spread on an invisible ground:
## raises [param s]'s emitter and space by the height and returns the source on the floor.
static func lift_into_air(s: Resource, source: Vector3, ppm: float = PIXELS_PER_METRE) -> Vector3:
	var height: float = -source.y / ppm
	if not s is SFExplosionSettings or height <= LIFT_MIN_METRES:
		return source
	var blast := s as SFExplosionSettings
	blast.offset.y += height
	blast.area.y += height
	return Vector3(source.x, 0.0, source.z)


## The settings the simulation runs with: the effect's own, seeded by the effect's seed, aimed by
## its fixed angle (degrees on the side view, 0 forward, +90 down) when it has one.
static func _effective_settings(e: SFStickEffect, aim: Vector2) -> Resource:
	var s: Resource = e.get_settings().duplicate()
	if e.rng_seed != 0 and &"rng_seed" in s:
		s.set(&"rng_seed", e.rng_seed)
	if e.aim == SFStickEffect.Aim.FIXED and &"direction_degrees" in s and (s is SFSparkSettings or s is SFWaterSettings):
		s.set(&"direction_degrees", 90.0 + e.angle)
	if s is SFSparkSettings:
		(s as SFSparkSettings).follow_motion = e.aim == SFStickEffect.Aim.FOLLOW_MOTION and aim != Vector2.ZERO
	_tune(s, e.reach, e.amount)
	if s is SFExplosionSettings:
		# A fixed angle, or the first key of the path, aims the blast in 3D.
		var blast := s as SFExplosionSettings
		if not e.moves.is_empty():
			var m: Array = e.move_at(0.0)
			blast.tilt_degrees = 90.0 + float(m[1])
			blast.turn_degrees = m[2]
		elif e.aim == SFStickEffect.Aim.FIXED:
			blast.tilt_degrees = 90.0 + e.angle
			blast.turn_degrees = e.turn
		_make_room(blast, e.aim == SFStickEffect.Aim.FIXED or not e.moves.is_empty())
	return s


## Keeps the fire inside its simulated space: some room behind the emitter always (flames and
## smoke curl back over the caster), and room all round when it can be aimed anywhere.
static func _make_room(s: SFExplosionSettings, any_way: bool) -> void:
	var left: float = s.area_shift - s.area.x * 0.5
	var right: float = s.area_shift + s.area.x * 0.5
	if any_way:
		var half: float = maxf(s.offset.x - left, right - s.offset.x)
		s.area_shift = s.offset.x
		s.area.x = half * 2.0
		return
	var need: float = s.offset.x - ROOM_BEHIND_METRES
	if left > need:
		s.area.x += left - need
		s.area_shift -= (left - need) * 0.5


## Applies an effect's reach (how far it flies or spreads) and amount (how much of it) to the
## simulation's own settings [param s].
static func _tune(s: Resource, reach: float, amount: float) -> void:
	if is_equal_approx(reach, 1.0) and is_equal_approx(amount, 1.0):
		return
	if s is SFExplosionSettings:
		var x := s as SFExplosionSettings
		x.a_speed *= reach
		x.b_speed *= reach
		x.a_spread *= reach
		x.b_spread *= reach
		x.wind *= reach
		x.offset.x *= reach
		x.area_shift *= reach
		# Room for a longer reach; a shorter one keeps the space (smoke still rises).
		x.area *= maxf(reach, 1.0)
		x.a_count = roundi(x.a_count * amount)
		x.b_count = roundi(x.b_count * amount)
	elif s is SFIceSettings:
		var ice := s as SFIceSettings
		ice.reach = clampf(ice.reach * reach, 0.1, 4.0)
		ice.density = clampf(ice.density * amount, 0.1, 4.0)
	elif s is SFLightningSettings:
		var l := s as SFLightningSettings
		l.fan_spread *= reach
		l.ground_arc_reach *= reach
		l.land_radius *= reach
		l.fan_bolts = roundi(l.fan_bolts * amount)
		l.ground_arc_count = roundi(l.ground_arc_count * amount)
		l.ion_count = roundi(l.ion_count * amount)
		l.debris_count = roundi(l.debris_count * amount)
	elif s is SFSparkSettings:
		var sp := s as SFSparkSettings
		sp.speed *= reach
		sp.count = maxi(1, roundi(sp.count * amount))


## The emitter basis of a blast aimed at side-view [param angle] and [param turn] (simulation world).
static func blast_basis(angle: float, turn: float) -> Basis:
	return Basis(Vector3.UP, -deg_to_rad(turn)) * Basis(Vector3.BACK, -deg_to_rad(90.0 + angle))


## The path of an explosion with keys: per tick, where its emitter is and how it has turned since
## the start (simulation metres: x forward, y up). Grows [param s]'s space to hold the path.
static func blast_path(clip: SFStickClip, e: SFStickEffect, s: SFExplosionSettings) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if e.moves.is_empty():
		return out
	var m0: Array = e.move_at(0.0)
	var start: Vector3 = m0[0]
	var undo: Basis = blast_basis(m0[1], m0[2]).inverse()
	var reach := Vector3.ZERO
	for t in s.length_ticks + 1:
		var m: Array = e.move_at(t * clip.rate / float(SFStickTiming.TICKS_PER_SECOND))
		var d: Vector3 = (m[0] as Vector3) - start
		var off := Vector3(d.x, -d.y, d.z) / pixels_per_metre(e)
		reach = Vector3(maxf(reach.x, absf(off.x)), maxf(reach.y, off.y), maxf(reach.z, absf(off.z)))
		out.append(Transform3D(blast_basis(m[1], m[2]) * undo, off))
	s.area += Vector3(reach.x * 2.0, reach.y, reach.z * 2.0)
	return out


## Sparks fly along the anchor's motion over the ticks before they start (world: x forward, y up,
## stick pixels); zero when it barely moved or the effect has a fixed angle.
static func _aim(clip: SFStickClip, e: SFStickEffect) -> Vector2:
	if e.aim != SFStickEffect.Aim.FOLLOW_MOTION or SFStickEffect.simulation_of(e.kind) != &"sparks":
		return Vector2.ZERO
	var start_tick: int = roundi(e.frame * float(SFStickTiming.TICKS_PER_SECOND) / clip.rate)
	if start_tick <= 0:
		return Vector2.ZERO
	var now: Vector3 = SFStickEffect.anchor_point(SFStickTiming.pose_at_tick(clip, start_tick), e.anchor)
	var before: Vector3 = SFStickEffect.anchor_point(SFStickTiming.pose_at_tick(clip, maxi(start_tick - AIM_TICKS, 0)), e.anchor)
	var moved: Vector3 = now - before
	if Vector2(moved.x, moved.y).length() < AIM_MIN_MOVE:
		return Vector2.ZERO
	return Vector2(moved.x, -moved.y)


static func _signature(e: SFStickEffect, source: Vector3, aim: Vector2) -> String:
	var parts: Array = [e.kind, e.rng_seed, e.aim, e.angle, e.turn, e.size, e.reach, e.amount, source, aim]
	for k in e.moves:
		parts.append([k.frame, k.spot, k.angle, k.turn])
	var s: Resource = e.get_settings()
	for p: Dictionary in s.get_property_list():
		var value: Variant = s.get(p["name"])
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE and typeof(value) != TYPE_OBJECT:
			parts.append(value)
	return var_to_str(parts).sha1_text()
