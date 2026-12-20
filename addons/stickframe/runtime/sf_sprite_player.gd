class_name SFSpritePlayer
extends Node
## Plays an [SFGameAnimation] on gameplay ticks and fires its events through an [SFEventBus].
##
## Time only moves when the game calls [method advance] (once per gameplay tick, or with the
## ticks an [SFClock] reported), so hitstop and pause are simply ticks that don't come. When
## several ticks pass at once, every event in between fires in order; none are skipped.
## [method seek] moves without firing anything (scrubbing).
##
## [member sprite] is any node with Sprite2D/Sprite3D-like properties (texture, region_enabled,
## region_rect, offset). [member facing] picks which side's baked frames are shown; the same
## animation, ticks and events serve both sides. Nothing is flipped here.
##
## [member smooth] shows the animation's smooth inbetween frames (#138) instead of the stepped
## ones, when it has them: call [method set_fraction] every render frame with the physics
## interpolation fraction so a 120 fps game shows the frame between two ticks. Time, events and
## [signal frame_changed] (stepped frames) work the same in both modes.

## The animation reached its end (not emitted for looping animations).
signal finished(animation: SFGameAnimation)
## The shown frame changed.
signal frame_changed(frame: int)

## Node that shows the frames (Sprite2D or Sprite3D).
@export var sprite: Node
## Passed to handlers as the fighter. Defaults to this node's parent.
@export var fighter: Node
## Which side the fighter is seen from. Changing it swaps to that side's frames right away,
## without touching time or events.
@export var facing: SFGameAnimation.Facing = SFGameAnimation.Facing.RIGHT:
	set(value):
		if value == facing:
			return
		facing = value
		_refresh_frame()

## Show the smooth inbetween frames (#138) when the animation has them; off = the stepped anime
## timing (the default).
@export var smooth: bool = false:
	set(value):
		if value == smooth:
			return
		smooth = value
		_refresh_frame()

## Bus that receives the events. Several players (both fighters) can share one.
var event_bus: SFEventBus = SFEventBus.new()
## Variables the game sets for this fighter; they win over the animation's baked variables when
## "$name" payload values are filled in (docs/EVENTS.md §3).
var variable_overrides: Dictionary = {}

var animation: SFGameAnimation:
	get:
		return _animation
## Ticks since [method play], counting loop passes.
var elapsed_ticks: int:
	get:
		return _elapsed
var current_frame: int:
	get:
		return _frame
## Tick inside one pass of the animation (follows the loop; what the frame data counts).
var local_tick: int:
	get:
		return _local_tick(_elapsed) if _animation != null else 0
var is_playing: bool:
	get:
		return _animation != null and not _finished

var _animation: SFGameAnimation
var _elapsed: int = 0
var _frame: int = -1
## Share (0-1) of the way to the next tick, for the smooth frames.
var _fraction: float = 0.0
var _finished: bool = false
## Ranges that started and haven't ended yet.
var _open_ranges: Array[SFGameEvent] = []


## Starts [param anim] from tick 0. The current animation is cancelled first (its open ranges
## end unless they persist). Events on tick 0 fire now.
func play(anim: SFGameAnimation) -> void:
	cancel()
	_animation = anim
	_elapsed = 0
	_fraction = 0.0
	_finished = anim == null or anim.get_length_ticks() <= 0
	_frame = -1
	_show_frame(0)
	if not _finished:
		_fire_tick(0)


## Stops the current animation. Open ranges end now unless marked persist.
func cancel() -> void:
	for event in _open_ranges:
		if not event.persist:
			event_bus.end_range(event, _get_fighter(), _payload(event))
	_open_ranges.clear()
	_animation = null
	_finished = true


## Moves forward [param ticks] gameplay ticks, firing every event they pass, in order.
func advance(ticks: int = 1) -> void:
	for i in maxi(ticks, 0):
		if _animation == null or _finished:
			return
		_elapsed += 1
		var length: int = _animation.get_length_ticks()
		if not _animation.is_looping() and _elapsed >= length:
			# Natural end: hold the last frame, close every open range.
			_elapsed = length - 1
			_end_ranges(func(_e: SFGameEvent) -> bool: return true)
			_finished = true
			finished.emit(_animation)
			return
		var local_tick: int = _local_tick(_elapsed)
		if _elapsed >= length and local_tick == _loop_start_tick():
			# A new loop pass starts: ranges of the previous pass are over.
			_end_ranges(func(_e: SFGameEvent) -> bool: return true)
		_fraction = 0.0
		_show_frame(_animation.get_frame_at_tick(local_tick))
		_show_smooth()
		_fire_tick(local_tick)


## Shows the frame at [param tick] without firing events or changing open ranges (scrubbing).
func seek(tick: int) -> void:
	if _animation == null:
		return
	_elapsed = maxi(tick, 0)
	_fraction = 0.0
	_show_frame(_animation.get_frame_at_tick(_local_tick(_elapsed)))
	_show_smooth()


## Where the render is between this tick and the next (0-1), e.g.
## [method Engine.get_physics_interpolation_fraction]. Only the smooth frames use it.
func set_fraction(fraction: float) -> void:
	var f: float = clampf(fraction, 0.0, 1.0)
	if is_equal_approx(f, _fraction):
		return
	_fraction = f if is_playing else 0.0
	_show_smooth()


## Whether the smooth frames are on screen now.
func is_showing_smooth() -> bool:
	return smooth and _animation != null and _animation.has_smooth_frames()


## The smooth frame on screen (-1 when the stepped frames are shown).
func get_smooth_frame() -> int:
	return _animation.smooth.get_frame_at(local_tick, _fraction) if is_showing_smooth() else -1


## Tick inside one pass for [param elapsed], following the loop.
func _local_tick(elapsed: int) -> int:
	var length: int = _animation.get_length_ticks()
	if elapsed < length or not _animation.is_looping():
		return mini(elapsed, length - 1)
	var loop_start: int = _loop_start_tick()
	return loop_start + (elapsed - length) % (length - loop_start)


func _loop_start_tick() -> int:
	return _animation.get_frame_start_tick(_animation.loop_from_frame)


## Ends ranges whose last tick has passed, then fires the events of [param local_tick].
func _fire_tick(local_tick: int) -> void:
	_end_ranges(func(e: SFGameEvent) -> bool: return e.end_tick < local_tick)
	var fighter_node: Object = _get_fighter()
	for event in _animation.events:
		if event.tick == local_tick:
			event_bus.fire(event, fighter_node, _payload(event))
			if event.is_range():
				_open_ranges.append(event)


## Ends (in start order) every open range for which [param should_end] is true.
func _end_ranges(should_end: Callable) -> void:
	var fighter_node: Object = _get_fighter()
	for event in _open_ranges.duplicate():
		if should_end.call(event):
			_open_ranges.erase(event)
			event_bus.end_range(event, fighter_node, _payload(event))


func _show_frame(frame: int) -> void:
	if frame == _frame or _animation == null or frame < 0 or frame >= _animation.get_frame_count():
		return
	_frame = frame
	_apply_to_sprite()
	frame_changed.emit(frame)


func _refresh_frame() -> void:
	if _animation != null and _frame >= 0:
		_apply_to_sprite()


func _show_smooth() -> void:
	if is_showing_smooth():
		_apply_to_sprite()


func _apply_to_sprite() -> void:
	if sprite != null:
		var rect: Rect2i
		var pivot: Vector2
		var texture: Texture2D
		if is_showing_smooth():
			var frames: SFSmoothFrames = _animation.smooth
			var i: int = frames.get_frame_at(local_tick, _fraction)
			rect = frames.get_frame_rect(i, facing)
			pivot = frames.get_pivot(i, facing)
			texture = frames.sheet
		else:
			rect = _animation.get_frame_rect(_frame, facing)
			pivot = _animation.get_pivot(_frame, facing)
			texture = _animation.sheet
		sprite.set(&"texture", texture)
		sprite.set(&"centered", true)
		sprite.set(&"region_enabled", true)
		sprite.set(&"region_rect", Rect2(rect))
		var offset: Vector2 = Vector2(rect.size) / 2.0 - pivot
		if sprite is Node3D:
			offset.y = -offset.y  # Sprite3D offsets point up, image pixels point down.
		sprite.set(&"offset", offset)


## The event's payload with "$name" values filled from the animation's variables and
## [member variable_overrides]. Unknown names stay as written, with a warning.
func _payload(event: SFGameEvent) -> Dictionary:
	if _animation == null or (_animation.variables.is_empty() and variable_overrides.is_empty()):
		return event.payload
	var vars: Dictionary = _animation.variables.duplicate()
	vars.merge(variable_overrides, true)
	var missing := PackedStringArray()
	var out: Dictionary = SFVariables.substitute(event.payload, vars, missing)
	if not missing.is_empty():
		push_warning("%s: %s uses unknown variables %s" % [_animation.id, event.type, ", ".join(missing)])
	return out


func _get_fighter() -> Object:
	return fighter if fighter != null else get_parent()
