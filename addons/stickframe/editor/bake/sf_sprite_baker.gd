@tool
class_name SFSpriteBaker
extends Node
## Bakes a clip into a sprite sheet and an [SFGameAnimation] (docs/RENDERING.md §5, issue #25).
##
## The clip is played tick by tick (60/s) on the character the same way the Pose workspace shows
## it (held drawings, flights, foot steps, grips), rendered through [SFPixelView] and [SFFxView],
## so the sheet is exactly what the editor's pixel look shows, effects included. Each facing is
## rendered on its own: facing left is the same motion with the character turned 180° and seen
## from the other side, never a mirrored sprite (Dawid 2026-12-15).
##
## Ticks whose pictures don't change (a held drawing once its smear is gone) become one frame with
## a longer duration, so holds are durations, not duplicate images; a picture used twice is stored
## once in the sheet. Everything comes from the clip and the profile, never from the clock, so the
## same inputs give byte-identical files.
##
## With [member SFBakeProfile.smooth_steps_per_tick] the bake also renders the smooth motion (no
## held drawings) that many times per tick into a second sheet, [SFSmoothFrames] (#138). Those
## frames keep the stepped origin of their tick, so root motion and events are shared.
##
## Usage (inside the tree, a GPU or lavapipe is needed):
##   var baker := SFSpriteBaker.new(); add_child(baker)
##   var result: SFSpriteBaker.Result = await baker.bake(character, clip, profile)
##   SFSpriteBaker.save(result, png_path, tres_path)

## Emitted after every rendered tick: ticks done and ticks in all.
signal progress(done: int, total: int)

## Bone names of the feet; the fighter's origin is the point between them on the ground.
const FEET: Array[StringName] = [&"LeftFoot", &"RightFoot"]
## Hands that can hold weapons.
const HANDS: Array[StringName] = [&"RightHand", &"LeftHand"]
## Sparks aim along the anchor point's motion over this many ticks before the clash (#188), unless
## it moved less than SPARK_AIM_MIN_MOVE metres (then the settings' angle is used).
const SPARK_AIM_TICKS: int = 3
const SPARK_AIM_MIN_MOVE: float = 0.02
## Half the width of a limb where the body pushes an explosion's gas, metres (#174).
const BODY_PUSH_RADIUS: float = 0.07
## Render layers of the bake's views, away from the editor's (pixel 20, trails 19).
const PIXEL_LAYER: int = 16
const FX_LAYER: int = 15
const EVENT_SCRIPT: Script = preload("res://addons/stickframe/runtime/sf_game_event.gd")

## What [method bake] makes.
class Result:
	extends RefCounted
	var animation: SFGameAnimation
	var sheet: Image
	## Sheet of the smooth inbetween frames (null when none were baked, #138).
	var smooth_sheet: Image
	## Things the animator should look at (drawings cut by the canvas, events that couldn't be
	## placed). The bake still finishes.
	var warnings: PackedStringArray = []


var _stickman: SFStickman
var _rig: SFPoseRig
var _grips: SFGripRig
var _statics: SFPoseStatics
var _camera: Camera3D
var _view: SFPixelView
var _fx: SFFxView
var _draft_effects: bool = false
var _steps: SFStepSettings
var _tuning: SFPhysicsTuning
var _posing: SFPosingSettings
## The clip's physics layer run once before rendering (#21, #173), or null without one.
var _physics: SFPhysicsPass
var _busy: bool = false
var _done: int = 0
var _total: int = 0


## Bakes [param clip] on [param character]. [param profile] null = the character's
## [member SFCharacter.bake], or the defaults. [param loop_from_tick] = first tick of the loop
## (-1 = from a `phase` loop_start event, else the animation plays once). [param loop_travel] =
## metres the character moves forward each time the loop wraps (locomotion cycles,
## [member SFGaitCycle.travel]).
func bake(character: SFCharacter, clip: SFAnimation, profile: SFBakeProfile = null,
		loop_from_tick: int = -1, loop_travel: float = 0.0) -> Result:
	var result := Result.new()
	if _busy:
		result.warnings.append("a bake is already running")
		return result
	if not is_inside_tree():
		result.warnings.append("the baker must be inside the scene tree")
		return result
	if character == null or clip == null or clip.keys.is_empty():
		result.warnings.append("nothing to bake: no character or a clip without keys")
		return result
	_busy = true
	if profile == null:
		profile = character.bake if character.bake != null else SFBakeProfile.new()
	clip = clip.duplicate(true) as SFAnimation
	await _build(character, clip, profile)

	var resolver := SFEventResolver.new()
	var types := SFEventTypes.new()
	types.load_dir()
	var events: Array[SFGameEvent] = resolver.resolve(clip, types.as_dictionary())
	for e in resolver.errors:
		result.warnings.append(e)
	_draft_effects = profile.draft_effects
	if not _explosion_events(events).is_empty() and not SFExplosionSim.is_supported():
		result.warnings.append("%s: explosions need a GPU (Forward+ or Mobile renderer); they are left out" % clip.id)
	var length: int = SFClipTiming.get_length_ticks(clip)
	if loop_from_tick < 0:
		loop_from_tick = _loop_start(events)
	# A simulated explosion (#34) plays out to its end, holding the clip's last drawing.
	for e in _effect_events(events):
		length = maxi(length, e.tick + int(e.payload[&"effect"].length_ticks))

	var facings: Array[int] = [SFGameAnimation.Facing.RIGHT]
	if profile.both_facings:
		facings.append(SFGameAnimation.Facing.LEFT)
	var ground: PackedVector3Array = _ground_track(clip, length)
	var travels: bool = _travels(ground, _pixel_size(profile))
	var steps: int = maxi(profile.smooth_steps_per_tick, 0)
	_done = 0
	_total = length * facings.size() * (1 + steps)
	var shots: Array = []  # per facing: Array[Dictionary] per tick
	var smooth_shots: Array = []  # per facing: Array[Dictionary] per step
	for facing in facings:
		shots.append(await _render_facing(clip, profile, events, length, facing, ground, travels, result))
		if steps > 0:
			smooth_shots.append(await _render_smooth(clip, profile, events, length, facing, ground, travels, steps))
	_teardown()

	var anim := SFGameAnimation.new()
	anim.id = clip.id
	anim.events = events
	var vars: Dictionary[StringName, Variant] = character.variables.duplicate()
	vars.merge(clip.variables, true)
	anim.variables = vars
	result.sheet = _assemble(anim, shots, length, loop_from_tick, profile, result)
	if steps > 0:
		var frames := SFSmoothFrames.new()
		frames.steps_per_tick = steps
		result.smooth_sheet = _assemble_smooth(frames, smooth_shots, profile)
		anim.smooth = frames
	if travels:
		anim.root_motion = _root_motion(ground, length, loop_from_tick, loop_travel)
	result.animation = anim
	_busy = false
	return result


## Writes the sheet PNG and the game animation next to it (folders are made). The animation
## refers to the PNG, so the game imports it like any texture. A [param json_path] also writes the
## plain JSON copy ([method save_json]). Returns the first error.
static func save(result: Result, png_path: String, tres_path: String, json_path: String = "") -> Error:
	if result == null or result.animation == null or result.sheet == null:
		return ERR_INVALID_DATA
	for path in [png_path, tres_path]:
		var err: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if err != OK and err != ERR_ALREADY_EXISTS:
			return err
	var err: Error = result.sheet.save_png(png_path)
	if err != OK:
		return err
	var texture := ImageTexture.create_from_image(result.sheet)
	texture.take_over_path(png_path)
	result.animation.sheet = texture
	# Fixed ids for everything the file refers to, so any bake of the same inputs writes the same
	# bytes (Godot would otherwise pick random ids for a new file).
	var anim: SFGameAnimation = result.animation
	if anim.smooth != null and result.smooth_sheet != null:
		var smooth_png: String = smooth_sheet_path(png_path)
		err = result.smooth_sheet.save_png(smooth_png)
		if err != OK:
			return err
		var smooth_texture := ImageTexture.create_from_image(result.smooth_sheet)
		smooth_texture.take_over_path(smooth_png)
		anim.smooth.sheet = smooth_texture
		anim.smooth.resource_scene_unique_id = "smooth"
		anim.smooth.get_script().set_id_for_path(tres_path, "smooth_script")
		smooth_texture.set_id_for_path(tres_path, "smooth_sheet")
	for i in anim.events.size():
		anim.events[i].resource_scene_unique_id = "event_%d" % i
	EVENT_SCRIPT.set_id_for_path(tres_path, "event_script")
	anim.get_script().set_id_for_path(tres_path, "animation_script")
	texture.set_id_for_path(tres_path, "sheet")
	var saved: Error = ResourceSaver.save(anim, tres_path)
	if saved != OK or json_path.is_empty():
		return saved
	return save_json(result, json_path, png_path.get_file())


## Path of the smooth frames' sheet next to the stepped one: <name>_smooth.png.
static func smooth_sheet_path(png_path: String) -> String:
	return png_path.get_basename() + "_smooth." + png_path.get_extension()


## The game data as plain JSON (docs/DATA_FORMATS.md §3.1): everything [SFGameAnimation] holds,
## readable by a game without Stickframe. Keys are sorted and nothing depends on the clock, so a
## re-bake writes the same bytes. [param sheet_file] is the sheet's file name next to it.
static func save_json(result: Result, json_path: String, sheet_file: String) -> Error:
	if result == null or result.animation == null:
		return ERR_INVALID_DATA
	var err: Error = DirAccess.make_dir_recursive_absolute(json_path.get_base_dir())
	if err != OK and err != ERR_ALREADY_EXISTS:
		return err
	var file := FileAccess.open(json_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(to_game_data(result.animation, sheet_file), "\t", true) + "\n")
	file.close()
	return OK


## [param anim] as plain data: numbers, strings, arrays and dictionaries only.
static func to_game_data(anim: SFGameAnimation, sheet_file: String) -> Dictionary:
	var frames: Array = []
	for i in anim.get_frame_count():
		var frame: Dictionary = {"ticks": anim.frame_ticks[i], "right": _side_data(anim, i, SFGameAnimation.Facing.RIGHT)}
		if anim.has_left_frames():
			frame["left"] = _side_data(anim, i, SFGameAnimation.Facing.LEFT)
		frames.append(frame)
	var events: Array = []
	for e in anim.events:
		events.append({"type": String(e.type), "tick": e.tick, "end_tick": e.end_tick, "persist": e.persist,
			"handler": String(e.handler), "payload": _plain(e.payload)})
	var motion: Array = []
	for v in anim.root_motion:
		motion.append(v.x)
	var data: Dictionary = {
		"format": "stickframe-game-animation", "version": 1, "id": String(anim.id), "sheet": sheet_file,
		"ticks_per_second": SFClock.TICKS_PER_SECOND, "frames": frames, "loop_from_frame": anim.loop_from_frame,
		"root_motion_x": motion, "events": events, "variables": _plain(anim.variables),
	}
	if anim.has_smooth_frames():
		var sm: SFSmoothFrames = anim.smooth
		var smooth_frames: Array = []
		for i in sm.get_frame_count():
			var frame: Dictionary = {"right": _smooth_side_data(sm, i, SFGameAnimation.Facing.RIGHT)}
			if sm.has_left_frames():
				frame["left"] = _smooth_side_data(sm, i, SFGameAnimation.Facing.LEFT)
			smooth_frames.append(frame)
		data["smooth"] = {"steps_per_tick": sm.steps_per_tick, "sheet": smooth_sheet_path(sheet_file), "frames": smooth_frames}
	return data


static func _smooth_side_data(frames: SFSmoothFrames, frame: int, facing: SFGameAnimation.Facing) -> Dictionary:
	var r: Rect2i = frames.get_frame_rect(frame, facing)
	var p: Vector2 = frames.get_pivot(frame, facing)
	var points: Array[Dictionary] = frames.item_points_left if facing == SFGameAnimation.Facing.LEFT else frames.item_points
	return {"rect": [r.position.x, r.position.y, r.size.x, r.size.y], "pivot": [p.x, p.y],
		"points": _plain(points[frame]) if frame < points.size() else {}}


static func _side_data(anim: SFGameAnimation, frame: int, facing: SFGameAnimation.Facing) -> Dictionary:
	var r: Rect2i = anim.get_frame_rect(frame, facing)
	var p: Vector2 = anim.get_pivot(frame, facing)
	var points: Array[Dictionary] = anim.item_points_left if facing == SFGameAnimation.Facing.LEFT else anim.item_points
	return {"rect": [r.position.x, r.position.y, r.size.x, r.size.y], "pivot": [p.x, p.y],
		"points": _plain(points[frame]) if frame < points.size() else {}}


## Godot values as JSON values: vectors become arrays, resources their path, names strings.
static func _plain(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k in value:
				out[String(k)] = _plain(value[k])
			return out
		TYPE_ARRAY:
			return (value as Array).map(func(v: Variant) -> Variant: return _plain(v))
		TYPE_STRING_NAME:
			return String(value)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [value.x, value.y]
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return [value.x, value.y, value.z]
		TYPE_COLOR:
			return [value.r, value.g, value.b, value.a]
		TYPE_OBJECT:
			return (value as Resource).resource_path if value is Resource else null
	return value


# --- Setup ----------------------------------------------------------------------------------------

func _build(character: SFCharacter, clip: SFAnimation, profile: SFBakeProfile) -> void:
	_steps = SFStepSettings.new()
	_tuning = SFPhysicsTuning.new()
	_stickman = SFStickman.new()
	_stickman.name = "BakeStickman"
	add_child(_stickman)
	_stickman.character = character
	_stickman.rebuild_now()
	var model: Node3D = _stickman.get_model()
	_posing = SFPosingSettings.new()
	_rig = SFPoseRig.for_model(model, character.body, _posing)
	_rig.limits = SFJointLimits.make_default()
	_rig.contacts = clip.contacts
	_grips = SFGripRig.new(_rig, model)
	_statics = SFPoseStatics.new(_rig, _grips, model, character.body, _tuning)
	# Airborne keys are measured on the body, as the workspace does when it opens a clip.
	for key in clip.keys:
		if key != null and key.pose != null:
			_apply(key.pose)
			key.airborne = _statics.get_grounded_feet().is_empty()
	# The physics layer (springs, balance, assists) simulated over the clip, as the workspace does.
	_physics = null
	if clip.physics != null and clip.physics.has_work():
		_physics = SFPhysicsRunner.run(clip, _rig, _grips, _statics, func(frame: float) -> SFPose: return _pose_smooth(clip, frame), _posing.surface_depth)

	var look: SFPixelLook = (profile.look.duplicate() as SFPixelLook) if profile.look != null else SFPixelLook.new()
	look.render_layer = PIXEL_LAYER
	var camera := SFCamera.new()
	camera.pixels_per_metre = profile.pixels_per_metre
	_camera = camera
	_camera.name = "BakeCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = profile.canvas.y / camera.get_pixels_per_metre(look.pixels_per_metre)
	_camera.near = 0.05
	_camera.far = profile.distance * 2.0
	_camera.cull_mask = 0
	add_child(_camera)
	_view = SFPixelView.new()
	_view.name = "BakePixelView"
	_view.look = look
	_view.palette = profile.palette
	_view.negative = profile.negative
	_view.resolution = profile.canvas
	_view.follow_camera = _camera
	_view.snap_to_pixels = false  # the bake snaps the camera itself, see _place_camera
	_view.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_view)
	_view.subject = _stickman
	await get_tree().process_frame
	await get_tree().process_frame


func _make_fx(profile: SFBakeProfile, events: Array[SFGameEvent]) -> void:
	if _fx != null:
		remove_child(_fx)
		_fx.free()
	_fx = SFFxView.new()
	_fx.name = "BakeFx"
	_fx.fx_layer = FX_LAYER
	_fx.process_mode = Node.PROCESS_MODE_DISABLED
	if profile.smears != null:
		_fx.settings = profile.smears
	_fx.effects_on = profile.effects_on
	_fx.fire = profile.fire
	_fx.events = events
	add_child(_fx)
	_fx.pixel_view = _view


func _teardown() -> void:
	for node: Node in [_fx, _view, _camera, _stickman]:
		if node != null and is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	_fx = null
	_view = null
	_camera = null
	_stickman = null
	_rig = null
	_grips = null
	_statics = null
	_physics = null


## Shows [param pose] the way the Pose workspace does (bones, pins, grips, weapon lengths), without
## the exaggeration layer: a stretch from an earlier frame is undone first.
func _apply(pose: SFPose) -> void:
	SFDeform.clear(_rig.skeleton)
	_grips.drop_follows()
	_rig.apply(pose)
	_grips.apply_from(pose)
	_statics.reload_weapons()


## [param pose] with the clip's 2D cheats (#17, #164) at [param frame] on top, as the workspace
## shows it. The cheats are drawing-only: the origin, events and root motion come from the pose.
func _show(clip: SFAnimation, pose: SFPose, frame: float) -> void:
	_apply(pose)
	SFDeform.show_at(_rig.skeleton, clip, frame)


func _pose_at(clip: SFAnimation, tick: int) -> SFPose:
	SFDeform.clear(_rig.skeleton)
	var frame: float = SFClipTiming.tick_to_frame(tick, clip.authoring_rate)
	var point_of := func(pose: SFPose) -> Vector3:
		_rig.apply(pose)
		_grips.apply_from(pose)
		return _statics.get_com()
	var feet_of := func(pose: SFPose) -> Dictionary:
		_rig.apply(pose)
		return _statics.get_grounded_ankles()
	var pose: SFPose = SFClipTiming.sample(clip, frame, true, _rig.skeleton, point_of, _tuning.get_gravity(), feet_of, _steps)
	# A held drawing holds its physics too (the workspace's stepped playback does the same).
	return _with_physics(pose, float(SFClipTiming.get_drawn_frame(clip, floori(frame))))


## [param pose] with the physics layer at [param frame] mixed in (the same pose without one).
func _with_physics(pose: SFPose, frame: float) -> SFPose:
	if _physics == null or pose == null:
		return pose
	return _physics.apply(pose, frame)


# --- Rendering ------------------------------------------------------------------------------------

## The fighter's origin at every tick, model space facing +X: the point on the ground between the
## feet of the drawing on screen.
func _ground_track(clip: SFAnimation, length: int) -> PackedVector3Array:
	_stickman.transform = Transform3D.IDENTITY
	var out := PackedVector3Array()
	var last_drawn: int = -1
	for tick in length:
		var drawn: int = SFClipTiming.get_drawn_frame(clip, floori(SFClipTiming.tick_to_frame(tick, clip.authoring_rate)))
		if drawn == last_drawn and not out.is_empty():
			out.append(out[-1])
			continue
		last_drawn = drawn
		var pose: SFPose = _pose_at(clip, tick)
		if pose != null:
			_apply(pose)
		var skeleton: Skeleton3D = _rig.skeleton
		var sum := Vector3.ZERO
		for foot in FEET:
			var i: int = skeleton.find_bone(foot)
			sum += skeleton.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO
		var mid: Vector3 = sum / FEET.size()
		out.append(Vector3(mid.x, 0.0, mid.z))
	return out


## Whether the origin moves at least one art pixel during the clip.
static func _travels(ground: PackedVector3Array, pixel: float) -> bool:
	for p in ground:
		if p.distance_to(ground[0]) >= pixel:
			return true
	return false


func _pixel_size(profile: SFBakeProfile) -> float:
	var ppm: float = profile.look.pixels_per_metre if profile.look != null else SFPixelLook.new().pixels_per_metre
	return 1.0 / (profile.pixels_per_metre if profile.pixels_per_metre > 0.0 else ppm)


## Renders every tick of one facing: {image, pivot, points} in canvas pixels.
func _render_facing(clip: SFAnimation, profile: SFBakeProfile, events: Array[SFGameEvent], length: int,
		facing: int, ground: PackedVector3Array, travels: bool, result: Result) -> Array[Dictionary]:
	_make_fx(profile, events)
	_stickman.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if facing == SFGameAnimation.Facing.LEFT else Transform3D.IDENTITY
	await get_tree().process_frame
	var blasts: Array[Dictionary] = _start_explosions(clip, events, facing)
	var settings: SFSmearSettings = _fx.settings
	var settle: int = maxi(settings.trail_hold, settings.body_max_hold) + 1
	var fire_on: bool = profile.effects_on and profile.fire != null and profile.fire.enabled
	var out: Array[Dictionary] = []
	var last_drawn: int = -1
	var drawn_at: int = 0
	var cut_warned: bool = false
	for tick in length:
		var drawn: int = SFClipTiming.get_drawn_frame(clip, floori(SFClipTiming.tick_to_frame(tick, clip.authoring_rate)))
		if drawn != last_drawn:
			last_drawn = drawn
			drawn_at = tick
			var pose: SFPose = _pose_at(clip, tick)
			if pose != null:
				# A held drawing keeps the cheat of its drawn frame, like the rest of the drawing.
				_show(clip, pose, float(drawn))
		var origin: Vector3 = _stickman.transform * (ground[tick] if travels else ground[0])
		_place_camera(origin, profile)
		_fx.record(tick, tick > 0)
		# A held drawing whose smears are gone looks like the tick before: no need to render it.
		var blasting: bool = _explosions_active(blasts, tick)
		var still: bool = tick > 0 and tick - drawn_at > settle and not fire_on and not blasting
		var shot: Dictionary
		if still:
			shot = out[-1].duplicate()
		else:
			var image: Image = await _fx.render_image()
			image.convert(Image.FORMAT_RGBA8)
			shot = {&"image": image, &"pivot": _project(origin), &"points": _item_points()}
			if blasting:
				shot = await _add_explosions(shot, blasts, tick, profile, facing)
			if not cut_warned and _touches_edge(image):
				cut_warned = true
				result.warnings.append("%s: tick %d touches the edge of the %dx%d canvas (facing %s); raise SFBakeProfile.canvas" % [clip.id, tick, profile.canvas.x, profile.canvas.y, "left" if facing == SFGameAnimation.Facing.LEFT else "right"])
		out.append(shot)
		_done += 1
		progress.emit(_done, _total)
	_free_explosions(blasts)
	return out


## Renders the smooth motion of one facing (#138), [param steps] pictures per tick: the pose between
## keys without holds, with smears measured per step. The camera stays on the stepped origin of
## each tick so the frames share the stepped frames' root motion.
func _render_smooth(clip: SFAnimation, profile: SFBakeProfile, events: Array[SFGameEvent], length: int,
		facing: int, ground: PackedVector3Array, travels: bool, steps: int) -> Array[Dictionary]:
	_make_fx(profile, events)
	_fx.steps_per_tick = steps
	await get_tree().process_frame
	var blasts: Array[Dictionary] = _start_explosions(clip, events, facing)
	var gaps: PackedInt32Array = _drawing_gaps(clip, length)
	var out: Array[Dictionary] = []
	for step in length * steps:
		var tick: int = floori(float(step) / steps)
		var frame: float = SFClipTiming.tick_to_frame(float(step) / steps, clip.authoring_rate)
		var pose: SFPose = _with_physics(_pose_smooth(clip, frame), frame)
		if pose != null:
			_show(clip, pose, frame)
		var origin: Vector3 = _stickman.transform * (ground[tick] if travels else ground[0])
		_place_camera(origin, profile)
		# A smear reaches as far back in time as it does on the stepped drawing of this tick.
		_fx.trail_span_scale = float(gaps[tick] * steps)
		_fx.record(step, step > 0)
		var image: Image = await _fx.render_image()
		image.convert(Image.FORMAT_RGBA8)
		var shot: Dictionary = {&"image": image, &"pivot": _project(origin), &"points": _item_points()}
		if _explosions_active(blasts, tick):
			shot = await _add_explosions(shot, blasts, tick, profile, facing)
		out.append(shot)
		_done += 1
		progress.emit(_done, _total)
	_free_explosions(blasts)
	return out


## Per tick: ticks between the stepped drawing on screen and the drawing before it (the stepped
## smear's reach), or the drawing's own hold for the first one.
static func _drawing_gaps(clip: SFAnimation, length: int) -> PackedInt32Array:
	var starts := PackedInt32Array()
	var last: int = -1
	for tick in length:
		var drawn: int = SFClipTiming.get_drawn_frame(clip, floori(SFClipTiming.tick_to_frame(tick, clip.authoring_rate)))
		if drawn != last:
			last = drawn
			starts.append(tick)
	var out := PackedInt32Array()
	out.resize(length)
	var k: int = 0
	for tick in length:
		while k + 1 < starts.size() and starts[k + 1] <= tick:
			k += 1
		var gap: int
		if k > 0:
			gap = starts[k] - starts[k - 1]
		else:
			gap = (starts[1] if starts.size() > 1 else length) - starts[0]
		out[tick] = maxi(gap, 1)
	return out


func _pose_smooth(clip: SFAnimation, frame: float) -> SFPose:
	SFDeform.clear(_rig.skeleton)
	var point_of := func(pose: SFPose) -> Vector3:
		_rig.apply(pose)
		_grips.apply_from(pose)
		return _statics.get_com()
	var feet_of := func(pose: SFPose) -> Dictionary:
		_rig.apply(pose)
		return _statics.get_grounded_ankles()
	return SFClipTiming.sample(clip, frame, false, _rig.skeleton, point_of, _tuning.get_gravity(), feet_of, _steps)


# --- Simulated effects: explosions (#34, #174), sparks (#180) -------------------------------------

## The clip's `fx` events whose effect is an explosion.
static func _explosion_events(events: Array[SFGameEvent]) -> Array[SFGameEvent]:
	var out: Array[SFGameEvent] = []
	for e in events:
		if e.type == &"fx" and e.payload.get(&"effect") is SFExplosionSettings:
			out.append(e)
	return out


## The clip's `fx` events whose effect is simulated (an explosion, sparks, ice, water, wind or lightning).
static func _effect_events(events: Array[SFGameEvent]) -> Array[SFGameEvent]:
	var out: Array[SFGameEvent] = []
	for e in events:
		var effect: Variant = e.payload.get(&"effect")
		if e.type == &"fx" and (effect is SFExplosionSettings or effect is SFSparkSettings or effect is SFIceSettings or effect is SFWaterSettings or effect is SFWindSettings or effect is SFLightningSettings):
			out.append(e)
	return out


## One simulation per effect event, in world space for this facing, at the event's tick. An
## explosion starts on the ground under its `anchor_bone` (the point between the feet without
## one), ice too, water that rises from the ground (geyser, wave) and a tornado; sparks, other water
## and other wind start
## at the `anchor_point` (a weapon point such as "RightHand/tip"), else at the anchor bone, else at
## the chest.
func _start_explosions(clip: SFAnimation, events: Array[SFGameEvent], facing: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _effect_events(events):
		var s: Resource = e.payload[&"effect"]
		var seed_override: int = int(e.payload.get(&"seed", 0))
		if seed_override != 0:
			s = s.duplicate()
			s.set(&"rng_seed", seed_override)
		var pose: SFPose = _pose_at(clip, e.tick)
		if pose != null:
			_show(clip, pose, float(SFClipTiming.get_drawn_frame(clip, floori(SFClipTiming.tick_to_frame(e.tick, clip.authoring_rate)))))
		var skeleton: Skeleton3D = _rig.skeleton
		var bone: int = skeleton.find_bone(String(e.payload.get(&"anchor_bone", "")))
		var mirror: float = -1.0 if facing == SFGameAnimation.Facing.LEFT else 1.0
		if s is SFSparkSettings:
			var point: Vector3 = _spark_point(e, bone)
			var aim := Vector2.ZERO
			if (s as SFSparkSettings).follow_motion and e.tick > 0:
				# The striking edge's motion over the ticks before the clash (sparks fly that way).
				var back_tick: int = maxi(e.tick - SPARK_AIM_TICKS, 0)
				var before: SFPose = _pose_at(clip, back_tick)
				if before != null:
					_show(clip, before, float(SFClipTiming.get_drawn_frame(clip, floori(SFClipTiming.tick_to_frame(back_tick, clip.authoring_rate)))))
					var moved: Vector3 = point - _spark_point(e, bone)
					aim = Vector2(moved.x * mirror, moved.y)
					if aim.length() < SPARK_AIM_MIN_MOVE:
						aim = Vector2.ZERO
					if pose != null:
						_show(clip, pose, float(SFClipTiming.get_drawn_frame(clip, floori(SFClipTiming.tick_to_frame(e.tick, clip.authoring_rate)))))
			out.append({&"event": e, &"sim": SFSparkSim.new(s as SFSparkSettings, point.y, aim), &"source": point, &"facing": mirror, &"front": (s as SFSparkSettings).in_front})
			continue
		if s is SFWaterSettings and not (s as SFWaterSettings).starts_on_ground():
			var at: Vector3 = _spark_point(e, bone)
			out.append({&"event": e, &"sim": SFWaterSim.new(s as SFWaterSettings, at.y), &"source": at, &"facing": mirror, &"front": (s as SFWaterSettings).in_front})
			continue
		if s is SFWindSettings and not (s as SFWindSettings).starts_on_ground():
			var at: Vector3 = _spark_point(e, bone)
			out.append({&"event": e, &"sim": SFWindSim.new(s as SFWindSettings, at.y), &"source": at, &"facing": mirror, &"front": (s as SFWindSettings).in_front})
			continue
		var local := Vector3.ZERO
		if bone >= 0:
			local = skeleton.get_bone_global_pose(bone).origin
		else:
			for foot in FEET:
				var f: int = skeleton.find_bone(foot)
				local += (skeleton.get_bone_global_pose(f).origin if f >= 0 else Vector3.ZERO) / FEET.size()
		var source: Vector3 = _stickman.transform * Vector3(local.x, 0.0, local.z)
		if s is SFIceSettings:
			out.append({&"event": e, &"sim": SFIceSim.new(s as SFIceSettings), &"source": source, &"facing": mirror, &"front": (s as SFIceSettings).in_front})
			continue
		if s is SFLightningSettings:
			out.append({&"event": e, &"sim": SFLightningSim.new(s as SFLightningSettings), &"source": source, &"facing": mirror, &"front": (s as SFLightningSettings).in_front})
			continue
		if s is SFWaterSettings:
			out.append({&"event": e, &"sim": SFWaterSim.new(s as SFWaterSettings, 0.0), &"source": source, &"facing": mirror, &"front": (s as SFWaterSettings).in_front})
			continue
		if s is SFWindSettings:
			out.append({&"event": e, &"sim": SFWindSim.new(s as SFWindSettings, 0.0), &"source": source, &"facing": mirror, &"front": (s as SFWindSettings).in_front})
			continue
		var sim := SFExplosionSim.new(s as SFExplosionSettings, _draft_effects)
		out.append({&"event": e, &"sim": sim, &"source": source, &"facing": mirror, &"front": false})
	return out


## The effect tick drawn at [param t] ticks after the event (on twos etc.).
static func _effect_shown(sim: Variant, t: int) -> int:
	if sim is SFSparkSim:
		return SFSparkSim.shown_tick(t, sim.settings)
	if sim is SFIceSim:
		return SFIceSim.shown_tick(t, sim.settings)
	if sim is SFLightningSim:
		return SFLightningSim.shown_tick(t, sim.settings)
	if sim is SFWaterSim:
		return SFWaterSim.shown_tick(t, sim.settings)
	if sim is SFWindSim:
		return SFWindSim.shown_tick(t, sim.settings)
	return SFExplosionSim.shown_tick(t, sim.settings)


## The pixels an effect can cover around its anchor.
static func _effect_bounds(sim: Variant, pixel: float) -> Rect2:
	if sim is SFSparkSim:
		return SFSparkSim.get_bounds(sim.settings, pixel)
	if sim is SFIceSim:
		return SFIceSim.get_bounds(sim.settings, pixel)
	if sim is SFLightningSim:
		return SFLightningSim.get_bounds(sim.settings, pixel)
	if sim is SFWaterSim:
		return SFWaterSim.get_bounds(sim.settings, pixel)
	if sim is SFWindSim:
		return SFWindSim.get_bounds(sim.settings, pixel)
	return SFExplosionSim.get_bounds(sim.settings, pixel)


## World position of a spark burst: the event's weapon point ("<Hand>/tip", "/grip", "/grip_2",
## "/sweet_spot"), else [param bone]'s origin, else the chest.
func _spark_point(e: SFGameEvent, bone: int) -> Vector3:
	var skeleton: Skeleton3D = _rig.skeleton
	var named: String = String(e.payload.get(&"anchor_point", ""))
	if named.contains("/"):
		var hand: StringName = StringName(named.get_slice("/", 0))
		var which: String = named.get_slice("/", 1)
		var frames: Dictionary[StringName, Transform3D] = SFFxView.get_item_transforms(_stickman)
		var node: MeshInstance3D = SFWeaponMount.get_weapon_node(_stickman.get_model(), hand)
		var weapon: SFWeapon = node.get_meta(&"shape", node.get_meta(&"weapon", null)) as SFWeapon if node != null else null
		if weapon != null and frames.has(hand):
			var local: Vector3 = weapon.grip_a
			match which:
				"tip":
					local = weapon.tip_points[0] if not weapon.tip_points.is_empty() else weapon.grip_a
				"grip_2":
					local = weapon.grip_b
				"sweet_spot":
					local = weapon.sweet_spot
			return frames[hand] * local
	if bone < 0:
		bone = skeleton.find_bone("Chest")
	if bone < 0:
		return _stickman.transform.origin + Vector3(0, 1.2, 0)
	return _stickman.transform * skeleton.get_bone_global_pose(bone).origin


## The character's side silhouette relative to an explosion's ground point (x forward for this
## facing, y up), as capsules along the bones with their speed since [param before] (#174: the
## body pushes the gas over the whole depth). Returns the capsules and the bone points they use.
func _body_capsules(blast: Dictionary, before: Dictionary, dt_ticks: int) -> Array:
	var skeleton: Skeleton3D = _rig.skeleton
	var source: Vector3 = blast[&"source"]
	var mirror: float = blast[&"facing"]
	var points: Dictionary = {}
	for bone in skeleton.get_bone_count():
		var w: Vector3 = _stickman.transform * skeleton.get_bone_global_pose(bone).origin
		points[bone] = Vector2((w.x - source.x) * mirror, w.y)
	var body: SFBodyParams = _stickman.character.body if _stickman.character != null else null
	var head: int = skeleton.find_bone("Head")
	var out: Array = []
	var dt: float = maxf(dt_ticks, 1) / 60.0
	for bone in skeleton.get_bone_count():
		var parent: int = skeleton.get_bone_parent(bone)
		if parent < 0:
			continue
		var a: Vector2 = points[parent]
		var b: Vector2 = points[bone]
		var mid_now: Vector2 = (a + b) * 0.5
		var vel := Vector2.ZERO
		if before.has(bone) and before.has(parent):
			vel = (mid_now - ((before[bone] as Vector2) + (before[parent] as Vector2)) * 0.5) / dt
		var radius: float = BODY_PUSH_RADIUS
		if bone == head and body != null and body.head_radius > 0.0:
			radius = body.head_radius
		out.append([a, b, radius, vel])
	return [out, points]


## Frees the explosions' GPU memory now (a full grid is large).
static func _free_explosions(blasts: Array[Dictionary]) -> void:
	for b in blasts:
		b[&"sim"].free_gpu()


func _explosions_active(blasts: Array[Dictionary], tick: int) -> bool:
	for b in blasts:
		var e: SFGameEvent = b[&"event"]
		if tick >= e.tick and tick < e.tick + int(b[&"sim"].settings.length_ticks):
			return true
	return false


## Draws the running effects on a canvas grown to hold them, and moves the pivot and points with
## it: explosions behind the character (it stays readable, docs/FX.md §4), sparks in front unless
## set behind.
func _add_explosions(shot: Dictionary, blasts: Array[Dictionary], tick: int, profile: SFBakeProfile, facing: int) -> Dictionary:
	var image: Image = shot[&"image"]
	var pixel: float = _camera.size / float(profile.canvas.y)
	var layers: Array[Array] = []  # [image, top-left in canvas pixels, in front]
	var area := Rect2i(Vector2i.ZERO, image.get_size())
	for b in blasts:
		var e: SFGameEvent = b[&"event"]
		var sim: Variant = b[&"sim"]
		if tick < e.tick or tick >= e.tick + int(sim.settings.length_ticks):
			continue
		var gas: bool = sim is SFExplosionSim
		var shown: int = _effect_shown(sim, tick - e.tick)
		var bounds: Rect2 = _effect_bounds(sim, pixel)
		var size := Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
		var origin := -bounds.position
		if int(b.get(&"shown", -1)) != shown:
			if gas:
				var body: Array = _body_capsules(b, b.get(&"body", {}), shown - int(b.get(&"shown", shown)))
				sim.set_body(body[0])
				b[&"body"] = body[1]
			sim.run_to(shown)
			b[&"shown"] = shown
			# Lightning renders in its own viewport and must be awaited; for the others await returns at once.
			b[&"image"] = await sim.render(size, pixel, origin, -1 if facing == SFGameAnimation.Facing.LEFT else 1, _camera.global_transform.basis)
		var blast: Image = b[&"image"]
		var at := Vector2i((_project(b[&"source"]) - origin).round())
		layers.append([blast, at, bool(b.get(&"front", false))])
		area = area.merge(Rect2i(at, size))
	var out := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	for front in [false, true]:
		if front:
			out.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), -area.position)
		for layer in layers:
			if bool(layer[2]) != front:
				continue
			var blast: Image = layer[0]
			out.blend_rect(blast, Rect2i(Vector2i.ZERO, blast.get_size()), (layer[1] as Vector2i) - area.position)
	var shift := Vector2(-area.position)
	var points: Dictionary = {}
	for name: StringName in shot[&"points"]:
		points[name] = (shot[&"points"][name] as Vector2) + shift
	return {&"image": out, &"pivot": (shot[&"pivot"] as Vector2) + shift, &"points": points}


## Puts the camera so [param origin] lands on [member SFBakeProfile.ground_at] of the canvas,
## on the art-pixel grid of the world (no shimmer between drawings of a still character).
func _place_camera(origin: Vector3, profile: SFBakeProfile) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(profile.yaw_degrees)) * Basis(Vector3.RIGHT, -deg_to_rad(profile.pitch_degrees))
	var pixel: float = _camera.size / float(profile.canvas.y)
	var shift := Vector3((0.5 - profile.ground_at.x) * profile.canvas.x * pixel, (profile.ground_at.y - 0.5) * profile.canvas.y * pixel, profile.distance)
	var xform := Transform3D(basis, origin + basis * shift)
	xform.origin = SFPixelView.snap_position(xform, pixel)
	_camera.global_transform = xform
	_view.sync()


## [param world] in canvas pixels (top-left origin, sub-pixel).
func _project(world: Vector3) -> Vector2:
	var pixel: float = _camera.size / float(_view.resolution.y)
	var local: Vector3 = _camera.global_transform.affine_inverse() * world
	return Vector2(_view.resolution) / 2.0 + Vector2(local.x, -local.y) / pixel


## Weapon points of every held weapon in canvas pixels: "<Hand>/tip", "/grip", "/grip_2",
## "/sweet_spot" (stretched weapons give their stretched points).
func _item_points() -> Dictionary:
	var out: Dictionary = {}
	var model: Node3D = _stickman.get_model()
	var frames: Dictionary[StringName, Transform3D] = SFFxView.get_item_transforms(_stickman)
	for hand in HANDS:
		var node: MeshInstance3D = SFWeaponMount.get_weapon_node(model, hand)
		if node == null or not frames.has(hand):
			continue
		var weapon: SFWeapon = node.get_meta(&"shape", node.get_meta(&"weapon", null)) as SFWeapon
		if weapon == null:
			continue
		var xform: Transform3D = frames[hand]
		var points: Dictionary = {}
		for i in weapon.tip_points.size():
			points[&"tip" if i == 0 else StringName("tip_%d" % i)] = weapon.tip_points[i]
		points[&"grip"] = weapon.grip_a
		if weapon.grip_b != weapon.grip_a:
			points[&"grip_2"] = weapon.grip_b
		if weapon.sweet_spot != Vector3.ZERO:
			points[&"sweet_spot"] = weapon.sweet_spot
		for name: StringName in points:
			out[StringName("%s/%s" % [hand, name])] = _project(xform * (points[name] as Vector3))
	return out


static func _touches_edge(image: Image) -> bool:
	var used: Rect2i = image.get_used_rect()
	if used.size == Vector2i.ZERO:
		return false
	return used.position.x == 0 or used.position.y == 0 or used.end.x == image.get_width() or used.end.y == image.get_height()


# --- Sheet ----------------------------------------------------------------------------------------

## Merges unchanged ticks into frames, crops and packs the pictures, fills [param anim].
func _assemble(anim: SFGameAnimation, shots: Array, length: int, loop_from_tick: int, profile: SFBakeProfile, result: Result) -> Image:
	# A new frame starts where any facing's picture, pivot or points change, and at the loop start.
	var starts: PackedInt32Array = PackedInt32Array()
	var signature: Array = []
	for tick in length:
		var sig: Array = []
		for facing_shots: Array in shots:
			var s: Dictionary = facing_shots[tick]
			sig.append([(s[&"image"] as Image).get_data(), s[&"pivot"], s[&"points"]])
		if tick == 0 or tick == loop_from_tick or sig != signature:
			starts.append(tick)
		signature = sig
	var ticks := PackedInt32Array()
	for i in starts.size():
		ticks.append((starts[i + 1] if i + 1 < starts.size() else length) - starts[i])
	anim.frame_ticks = ticks
	anim.loop_from_frame = starts.find(loop_from_tick) if loop_from_tick >= 0 else -1

	var packed: Dictionary = _pack_sheet(shots, starts, profile)
	for f in shots.size():
		if f == 0:
			anim.frame_rects = packed[&"rects"][f]
			anim.pivots = packed[&"pivots"][f]
			anim.item_points = packed[&"points"][f]
		else:
			anim.frame_rects_left = packed[&"rects"][f]
			anim.pivots_left = packed[&"pivots"][f]
			anim.item_points_left = packed[&"points"][f]
	var sheet: Image = packed[&"sheet"]
	if sheet.get_width() > profile.max_sheet_width:
		result.warnings.append("%s: a drawing is wider than max_sheet_width (%d px)" % [anim.id, profile.max_sheet_width])
	return sheet


## The smooth frames: one per step, packed into their own sheet.
func _assemble_smooth(frames: SFSmoothFrames, shots: Array, profile: SFBakeProfile) -> Image:
	var picks := PackedInt32Array()
	for i in (shots[0] as Array).size():
		picks.append(i)
	var packed: Dictionary = _pack_sheet(shots, picks, profile)
	for f in shots.size():
		if f == 0:
			frames.frame_rects = packed[&"rects"][f]
			frames.pivots = packed[&"pivots"][f]
			frames.item_points = packed[&"points"][f]
		else:
			frames.frame_rects_left = packed[&"rects"][f]
			frames.pivots_left = packed[&"pivots"][f]
			frames.item_points_left = packed[&"points"][f]
	return packed[&"sheet"]


## Crops the pictures [param picks] of every facing in [param shots], stores each distinct one once
## and packs them. Returns {sheet, rects, pivots, points}, the last three per facing per pick.
static func _pack_sheet(shots: Array, picks: PackedInt32Array, profile: SFBakeProfile) -> Dictionary:
	# Unique cropped pictures, in order of first use.
	var crops: Array[Image] = []
	var crop_of: Dictionary = {}  # picture bytes → index in crops
	var offsets: Array[Vector2i] = []
	var uses: Array = []  # per facing: crop index per frame
	for facing_shots: Array in shots:
		var per_frame: Array[int] = []
		for pick in picks:
			var image: Image = facing_shots[pick][&"image"]
			var used: Rect2i = image.get_used_rect()
			var rect: Rect2i = used.grow(profile.margin) if used.size != Vector2i.ZERO else Rect2i(Vector2i.ZERO, Vector2i.ONE)
			var crop: Image = Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
			var inside: Rect2i = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
			if used.size != Vector2i.ZERO:
				crop.blit_rect(image, inside, inside.position - rect.position)
			var bytes: PackedByteArray = crop.get_data()
			var key: String = "%dx%d:%s" % [rect.size.x, rect.size.y, bytes.hex_encode().sha256_text() if bytes.size() > 0 else ""]
			if not crop_of.has(key):
				crop_of[key] = crops.size()
				crops.append(crop)
				offsets.append(rect.position)
			per_frame.append(crop_of[key])
		uses.append(per_frame)

	var placed: Array[Rect2i] = _pack(crops, profile.max_sheet_width)
	var size := Vector2i.ONE
	for r in placed:
		size = Vector2i(maxi(size.x, r.end.x), maxi(size.y, r.end.y))
	var sheet: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i in crops.size():
		sheet.blit_rect(crops[i], Rect2i(Vector2i.ZERO, crops[i].get_size()), placed[i].position)

	var all_rects: Array = []
	var all_pivots: Array = []
	var all_points: Array = []
	for f in uses.size():
		var rects: Array[Rect2i] = []
		var pivots := PackedVector2Array()
		var points: Array[Dictionary] = []
		for i in picks.size():
			var c: int = uses[f][i]
			var shot: Dictionary = shots[f][picks[i]]
			var crop_origin := Vector2(offsets[c])
			rects.append(placed[c])
			pivots.append((shot[&"pivot"] as Vector2) - crop_origin)
			var p: Dictionary = {}
			for name: StringName in shot[&"points"]:
				p[name] = (shot[&"points"][name] as Vector2) - crop_origin
			points.append(p)
		all_rects.append(rects)
		all_pivots.append(pivots)
		all_points.append(points)
	return {&"sheet": sheet, &"rects": all_rects, &"pivots": all_pivots, &"points": all_points}


## Shelf packing: tallest pictures first (ties keep their order), rows up to [param max_width].
## Returns each picture's place, in the input order. Deterministic.
static func _pack(images: Array[Image], max_width: int) -> Array[Rect2i]:
	var order: Array[int] = []
	for i in images.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var ha: int = images[a].get_height()
		var hb: int = images[b].get_height()
		return ha > hb or (ha == hb and a < b))
	var placed: Array[Rect2i] = []
	placed.resize(images.size())
	var x: int = 0
	var y: int = 0
	var row_height: int = 0
	for i in order:
		var s: Vector2i = images[i].get_size()
		if x > 0 and x + s.x > max_width:
			x = 0
			y += row_height
			row_height = 0
		placed[i] = Rect2i(Vector2i(x, y), s)
		x += s.x
		row_height = maxi(row_height, s.y)
	return placed


## Forward travel of the origin per tick (metres, facing space; +X forward, Y stays 0: up and down
## stay in the drawing). On a loop, the loop's first tick carries the move back from the last
## drawing to the first one plus [param loop_travel].
static func _root_motion(ground: PackedVector3Array, length: int, loop_from_tick: int, loop_travel: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(length)
	for tick in range(1, length):
		out[tick] = Vector2(ground[tick].x - ground[tick - 1].x, 0.0)
	if loop_from_tick >= 0 and loop_from_tick < length and length > 0:
		out[loop_from_tick] = Vector2(ground[loop_from_tick].x + loop_travel - ground[length - 1].x, 0.0)
	return out


## First tick of a `phase` loop_start event, or -1.
static func _loop_start(events: Array[SFGameEvent]) -> int:
	for e in events:
		if e.type == &"phase" and String(e.payload.get(&"phase", "")) == "loop_start":
			return e.tick
	return -1
