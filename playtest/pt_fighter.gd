class_name PTFighter
extends Node2D
## A character of the playtest (#234): plays its clips by state and input and connects them.
##
## Every change of clip is a connection: the first ticks of the new clip are drawn live, as drawings
## between the pose that was on screen and the clip ([PTPose.between]), so nothing jumps and nothing
## waits. Movement comes from the clips (their hips), so feet and effects stay where they were
## animated; only falling, air drift and knockback are the playtest's own.

signal clip_started(fighter: PTFighter, slot: StringName, linked: int)
signal struck(attacker: PTFighter, slot: StringName, impact: int)

## How the clip that plays moves the fighter: with its hips, not at all (the fighter's own speed
## moves him, his hips stay on it), or like the second until the ground comes at the "land" marker.
enum Drive { CLIP, BODY, FALL }

# Tuning of the playtest's own movement, stick pixels and ticks.
const GRAVITY: float = 0.34
const FALL_MAX: float = 9.0
const AIR_ACCEL: float = 0.22
const AIR_SPEED: float = 3.6
const AIR_TAKEOVER_MAX := Vector2(9.0, 7.0)
const HOP_SPEED: float = 3.0
const FAST_FALL_SPEED: float = 15.0
const WALL_SLIDE_SPEED: float = 3.7
const WALL_GAP: float = 9.0
const WALL_REACH: float = 34.0
const LEDGE_REACH := Vector2(46.0, 60.0)
## Falling further than this lands hard.
const HEAVY_LAND_FALL: float = 125.0
const LAUNCH_SPEED := Vector2(1.6, -7.2)
const LIE_TICKS: int = 22
## Special and heavy this close together are the ult.
const ULT_PRESS_TICKS: int = 5
# Connections: ticks from the distance of the poses.
const LINK_PER_TICK: float = 26.0
const LINK_MIN: int = 3
const LINK_MAX: int = 7
const LINK_STEP: int = 9
# Guard of a character with a spear-on-the-shoulder stance (blue): ready near the opponent.
const READY_DISTANCE: float = 130.0
const RELAX_DISTANCE: float = 190.0
const GUARD_TICKS: int = 45
const BREATH_TICKS: float = 105.0
const BREATH: float = 0.9
const HISTORY: int = 24
## Room around the joints for the body's thickness and the weapon, when a figure is taken out of a picture.
const FIGURE_MARGIN: float = 22.0
## Ticks a slow picture may be late before the game waits for it.
const WAIT_MAX: int = 3
const CANVAS := Vector2i(260, 230)
const CANVAS_AT := Vector2(130.0, 140.0)

## A strike can land this long after its impact; ice and fire of a skill keep growing for longer.
const HIT_TICKS: int = 3
const SKILL_HIT_TICKS: int = 18
const HP_MAX: float = 100.0
const POISE_MAX: float = 100.0
const POISE_REGEN: float = 0.12
const TIRED_HP: float = 0.25
const DAMAGE: Dictionary = {&"light": 4.0, &"heavy": 9.0, &"skill": 9.0}
const ULT_DAMAGE: float = 35.0
const POISE_DAMAGE: Dictionary = {&"light": 16.0, &"heavy": 34.0, &"skill": 34.0}
const DIRECTIONS: Dictionary = {
	Vector2i(0, 1): &"look_up", Vector2i(1, 1): &"look_up_forward", Vector2i(1, 0): &"look_forward",
	Vector2i(1, -1): &"look_down_forward", Vector2i(0, -1): &"look_down", Vector2i(-1, -1): &"look_down_back",
	Vector2i(-1, 0): &"look_back", Vector2i(-1, 1): &"look_up_back",
}

var character: StringName
var opponent: PTFighter
var input := PTInput.new()
## Chosen option of the skill slots and the ult.
var options: Dictionary = {}

## Feet (on the ground) or where they would be under the hips (in the air), world space.
var body := Vector2.ZERO
var facing: int = 1
var speed := Vector2.ZERO
var state: StringName = &"idle"
var slot: StringName = &"idle"
var clip: PTClip
var tick: int = 0
var drive: Drive = Drive.CLIP
var hp: float = HP_MAX
var poise: float = POISE_MAX
var can_die: bool = true
## Ticks of the connection that is running and how many it has.
var link_tick: int = 0
var link_ticks: int = 0

var _origin := Vector2.ZERO
var _stand: float = 30.0
var _state_ticks: int = 0
var _hold: int = -1
var _next: Callable
var _jumps_left: int = 1
var _dashes_left: int = 1
var _hit_done: PackedInt32Array = PackedInt32Array()
var _touched: bool = false
var _was_near_edge: bool = false
var _platform_skip: int = 0
var _look_way := Vector2i.ZERO
var _launched: bool = false
## Highest place since he left the ground.
var _top: float = 0.0

# What was on screen: clip-space pose, its facing yaw and the hips in the world.
var _shown: SFStickPose
var _shown_yaw: float = 0.0
var _shown_hips := Vector2.ZERO
var _from: SFStickPose
var _from_yaw: float = 0.0
var _from_hips := Vector2.ZERO
var _link_steps: bool = false
var _history: Array = []
var _time: int = 0
var _trail: SFStickEffect
var _smear: SFStickEffect
var _fire: SFStickEffect

var _sprite := Sprite2D.new()
var _leftover := Sprite2D.new()
## Pictures being painted: {task, sprite, where, flipped, image}.
var _jobs: Array[Dictionary] = []
## For PTPerf: ticks that kept the last picture because the next was not drawn yet, and the longest drawing.
static var late_ticks: int = 0
static var longest_paint_ms: float = 0.0
var _waited: int = 0
# Effects of a clip that was cut short, still running where they were: clip, tick, origin, left.
var _rest: Array = []


func _init(character_id: StringName) -> void:
	character = character_id
	_leftover.centered = false
	_sprite.centered = false
	_leftover.material = leftover_material(character)
	add_child(_leftover)
	add_child(_sprite)
	clip = PTClip.of(character, &"idle")
	_stand = -clip.hips[0].y
	_smear = SFStickEffect.make(&"body_smear", 0)
	for e in clip.clip.effects:
		if e.kind == &"fire_trail":
			_fire = e
	if _fire == null:
		_trail = SFStickEffect.make(&"weapon_trail", 0)
	for name in PTMoves.SKILL_SLOTS + [&"ult"]:
		options[name] = 0


static func leftover_material(character_id: StringName) -> ShaderMaterial:
	var cut := ShaderMaterial.new()
	cut.shader = preload("res://playtest/pt_leftover.gdshader")
	var shades: Array[PackedByteArray] = SFStickRaster.shades(PTMoves.COLORS[character_id])
	cut.set_shader_parameter(&"near_shade", Color8(shades[0][0], shades[0][1], shades[0][2]))
	cut.set_shader_parameter(&"far_shade", Color8(shades[1][0], shades[1][1], shades[1][2]))
	return cut


func place(at: Vector2, way: int) -> void:
	body = at
	facing = way
	speed = Vector2.ZERO
	hp = HP_MAX
	poise = POISE_MAX
	_history.clear()
	_shown = null
	_rest.clear()
	_leftover.texture = null
	_launched = false
	input.clear()
	_idle()


# --- Playing clips ---------------------------------------------------------------------------------

func has(name: StringName) -> bool:
	return not PTMoves.options(character, name).is_empty()


## Plays [param name] in [param new_state]. [param more]: drive, at (first tick), hold (tick to stay on),
## link (ticks of the connection, -1 = by distance), origin (Vector2), next (Callable when it is over).
func play(new_state: StringName, name: StringName, more: Dictionary = {}) -> void:
	var made: PTClip = more.get("clip", null)
	if made == null:
		made = PTClip.of(character, name, options.get(name, 0))
	if made == null:
		return
	_keep_effects()
	clip = made
	slot = name
	if state != new_state:
		_state_ticks = 0
	state = new_state
	tick = more.get("at", 0)
	drive = more.get("drive", Drive.CLIP)
	_hold = more.get("hold", -1)
	_next = more.get("next", Callable())
	_hit_done.clear()
	_touched = false
	_origin = more.get("origin", _origin_for(tick))
	_start_link(more.get("link", -1))
	clip_started.emit(self, name, link_ticks)


## Origin of the clip so that its hips (in the air) or its feet's ground are where the body is.
func _origin_for(at_tick: int) -> Vector2:
	var hips: Vector2 = clip.hips[at_tick]
	var y: float = body.y
	if clip.in_air(at_tick) or clip.feet[at_tick] < -PTClip.OFF_GROUND:
		y = body.y - _stand - hips.y
	return Vector2(body.x - facing * hips.x, y)


func _start_link(ticks: int) -> void:
	link_tick = 0
	link_ticks = 0
	if _shown == null:
		return
	var to: SFStickPose = clip.poses[tick]
	var apart: float = PTPose.distance(_shown, to)
	var yaw: float = _yaw()
	var turns: bool = absf(wrapf(yaw - _shown_yaw, -180.0, 180.0)) > 1.0
	if ticks < 0:
		ticks = 0 if apart < 12.0 and not turns else clampi(roundi(apart / LINK_PER_TICK) + 1, LINK_MIN, LINK_MAX)
	# A strike must be fully in the clip by the time it lands.
	for impact in clip.impacts():
		if impact > tick:
			ticks = mini(ticks, maxi(impact - tick - 2, 1))
			break
	if ticks <= 0:
		return
	link_ticks = ticks
	_from = _shown
	_from_yaw = _shown_yaw
	_from_hips = _shown_hips
	_link_steps = not turns and ticks >= LINK_MIN and not clip.in_air(tick) and is_grounded() and speed == Vector2.ZERO


func _yaw() -> float:
	return 0.0 if facing > 0 else 180.0


func is_grounded() -> bool:
	return not state in [&"air", &"air_move", &"jump", &"hang", &"wall", &"launched", &"air_block"]


## Moves him aside by [param by] pixels.
func nudge(by: float) -> void:
	body.x += by
	_origin.x += by


func hips_now() -> Vector2:
	return _shown_hips


func is_acting() -> bool:
	return state in [&"attack", &"air_move", &"skill", &"ult", &"move"]


# --- One tick --------------------------------------------------------------------------------------

## Advances one tick. The input must have been advanced before.
func advance() -> void:
	_time += 1
	_state_ticks += 1
	poise = minf(poise + POISE_REGEN, POISE_MAX)
	if link_tick < link_ticks:
		link_tick += 1
	if _platform_skip > 0:
		_platform_skip -= 1
	_think()
	_top = body.y if is_grounded() and not clip.in_air(tick) else minf(_top, body.y)
	_move()
	_strike()


func _think() -> void:
	match state:
		&"idle", &"guard", &"walk", &"run", &"crouch", &"wall_idle", &"tired":
			_think_ground()
		&"block":
			_think_block()
		&"air":
			_think_air()
		&"jump":
			if clip.in_air(tick) and tick >= clip.air_from + 2:
				_think_air()
			elif tick >= clip.air_to and tick >= clip.mark(&"land", clip.air_to) + 2:
				_cancel_into()
		&"air_move":
			if tick >= clip.out_tick():
				_think_air()
		&"attack", &"move", &"skill":
			if _turn_into_ult():
				return
			var chained: bool = _touched and tick >= clip.impacts()[-1] + 2 if not clip.impacts().is_empty() else false
			if chained or tick >= clip.out_tick():
				_cancel_into(chained and tick < clip.out_tick())
		&"land":
			if _state_ticks >= 4:
				_cancel_into()
		&"hang":
			_think_hang()
		&"wall":
			_think_wall()
		&"lie":
			if _state_ticks >= LIE_TICKS and hp > 0.0 and (opponent == null or opponent.state != &"ult"):
				var slow: bool = hp < HP_MAX * 0.5
				play(&"move", &"get_up_slow" if slow else &"get_up", {"link": 4})


## Standing, walking, running, crouching: anything can start.
func _think_ground() -> void:
	if _start_action():
		return
	var way: int = input.x()
	if input.y() < 0 and way == 0:
		if state != &"crouch":
			play(&"crouch", &"crouch", {"hold": _crouch_hold(), "link": 4})
		return
	if state == &"crouch":
		if tick < _crouch_rise():
			tick = _crouch_rise()
			_hold = -1
		if way == 0:
			return
	if way != 0:
		_go(way)
		return
	match state:
		&"walk":
			_idle(LINK_STEP)
		&"run":
			play(&"move", &"run_stop")
		&"wall_idle":
			_idle(LINK_STEP)
		&"guard":
			if _state_ticks >= GUARD_TICKS and not _opponent_within(RELAX_DISTANCE):
				play(&"move", &"relax", {"next": _idle})
		&"idle":
			if hp < HP_MAX * TIRED_HP and _state_ticks > 60:
				play(&"tired", &"tired", {"link": LINK_STEP})
			elif has(&"ready") and _opponent_within(READY_DISTANCE) and _state_ticks > 20:
				play(&"move", &"ready", {"next": _guard})
			else:
				_watch_edge()


func _go(way: int) -> void:
	var gap: float = absf(PTStage.wall_ahead(body, way) - body.x)
	if state == &"wall_idle" and way == facing:
		return
	if gap < WALL_REACH and state != &"run":
		if way == facing and state == &"walk":
			_at_wall(&"move", &"wall_approach", way, {"next": _wall_idle})
		else:
			facing = way
			_wall_idle()
		return
	if state == &"run":
		var clip_in: PTClip = PTClip.of(character, &"wall_run_in")
		if way != facing:
			play(&"move", &"run_turn", {"next": _turned.bind(&"run")})
		elif gap <= absf(clip_in.clip.wall_x - clip_in.hips[0].x) + 8.0:
			_at_wall(&"move", &"wall_run_in", way)
		elif input.run_way == 0 and input.x() == way:
			pass
		return
	if input.run_way == way:
		facing = way
		play(&"move", &"run_start", {"next": _run})
		return
	if state == &"walk":
		if way != facing:
			play(&"move", &"walk_turn", {"next": _turned.bind(&"walk")})
		return
	facing = way
	play(&"walk", &"walk", {"link": LINK_STEP})


func _turned(then: StringName) -> void:
	# The clip ends turned round: on screen he already looks the other way.
	_shown = PTPose.world(_shown, 180.0, Vector2(_shown.points[2].x, _shown.points[2].y))
	facing = -facing
	_shown_yaw = _yaw()
	if then == &"run" and input.x() == facing:
		_run()
	elif input.x() == facing:
		play(&"walk", &"walk", {"link": 5})
	elif then == &"run":
		play(&"move", &"run_stop")
	else:
		_idle(LINK_STEP)


func _run() -> void:
	if input.x() == facing:
		play(&"run", &"run")
	else:
		play(&"move", &"run_stop")


func _wall_idle() -> void:
	_at_wall(&"wall_idle", &"wall_idle", facing, {"link": -1 if slot == &"wall_approach" else LINK_STEP})


func _at_wall(new_state: StringName, name: StringName, way: int, more: Dictionary = {}) -> void:
	var made: PTClip = PTClip.of(character, name)
	facing = way
	more["origin"] = Vector2(PTStage.wall_ahead(body, way) - way * made.clip.wall_x, body.y)
	play(new_state, name, more)


## Attacks, skills, dashes, jumps, block, taunt from the ground. True when something started.
func _start_action() -> bool:
	var way: int = input.x()
	var up: int = input.y()
	if input.take(PTInput.SPECIAL):
		var aim: Vector2i = input.way_of(PTInput.SPECIAL)
		var name: StringName = &"skill4" if aim.y > 0 else (&"skill3" if aim.y < 0 else (&"skill2" if aim.x != 0 else &"skill1"))
		if has(name):
			_face(aim.x)
			play(&"skill", name)
			return true
	for strength: Array in [[PTInput.LIGHT, "light"], [PTInput.HEAVY, "heavy"]]:
		if input.take(strength[0]):
			var aim: Vector2i = input.way_of(strength[0])
			_attack(strength[1], aim.x, aim.y)
			return true
	if input.take(PTInput.JUMP):
		if up < 0 and PTStage.is_platform(body):
			_drop()
		else:
			_jump(way)
		return true
	if input.take(PTInput.DASH):
		if up < 0:
			play(&"move", &"step_back")
		elif way != 0 and way != facing and state != &"walk" and state != &"run":
			play(&"move", &"dodge")
		else:
			_face(way)
			play(&"move", &"dash")
		return true
	if input.held[PTInput.BLOCK]:
		_block()
		return true
	if input.take(PTInput.TAUNT):
		play(&"move", &"taunt")
		return true
	return false


## Special and heavy pressed together: the one that came first gives way to the ult.
func _turn_into_ult() -> bool:
	if _state_ticks > ULT_PRESS_TICKS or not has(&"ult"):
		return false
	if state == &"skill" and input.take(PTInput.HEAVY) or state == &"attack" and slot.begins_with("heavy") and input.take(PTInput.SPECIAL):
		_ult()
		return true
	return false


func _attack(strength: String, way: int, up: int) -> void:
	var name: String = "side"
	if state == &"run" and way == facing:
		name = "run"
	elif up > 0:
		name = "up" if way == 0 else "diag"
	elif up < 0 and has(StringName(strength + "_down")):
		name = "down"
	_face(way)
	play(&"attack", StringName("%s_%s" % [strength, name]))


func _face(way: int) -> void:
	if way != 0:
		facing = way


## Out of a move that is past its strike: the next action, or walking off. [param only_actions]: a
## chain out of a hit, before the recovery.
func _cancel_into(only_actions: bool = false) -> void:
	if _start_action() or only_actions:
		return
	var way: int = input.x()
	if way != 0 and state != &"move" or way != 0 and tick >= clip.out_tick() and not slot in [&"relax", &"ready"]:
		if slot == &"dash" and way == facing or input.run_way == facing and way == facing:
			play(&"run", &"run")
			return
		facing = way
		if absf(PTStage.wall_ahead(body, way) - body.x) < WALL_REACH:
			_wall_idle()
		else:
			play(&"walk", &"walk", {"link": LINK_STEP - 2})


func _jump(way: int) -> void:
	_jumps_left = 1
	_dashes_left = 1
	var name: StringName = &"jump_up"
	if state == &"run":
		name = &"jump_run"
	elif state == &"walk" and way == facing:
		name = &"jump_walk"
	elif way != 0:
		name = &"jump_side"
		facing = way
	play(&"jump", name)


func _drop() -> void:
	_jumps_left = 1
	_dashes_left = 1
	_platform_skip = 24
	play(&"jump", &"platform_drop")


func _block() -> void:
	var up: int = input.y()
	var way: int = input.x()
	_face(way)
	var name: StringName = &"block_side"
	if up > 0:
		name = &"block_up" if way == 0 else &"block_diag"
	_block_with(&"block", name)


func _block_with(new_state: StringName, name: StringName) -> void:
	if slot == name and state == new_state and tick <= _hold and _hold >= 0:
		return
	var made: PTClip = PTClip.of(character, name)
	var hold: int = maxi(made.impacts()[0] - 1, 1)
	# Another direction of the guard that is already up: straight to the held drawing.
	var up_already: bool = state == new_state
	play(new_state, name, {"hold": hold, "at": hold if up_already else 0, "drive": Drive.BODY if new_state == &"air_block" else Drive.CLIP, "link": 3})


func _think_block() -> void:
	if tick > _hold and _hold < 0:
		# Pushed by a blow: the rest of the clip plays, then the guard comes up again.
		if tick >= clip.impacts()[0] + 9:
			if input.held[PTInput.BLOCK]:
				_block()
			elif tick >= clip.out_tick():
				_cancel_into()
		return
	if input.held[PTInput.BLOCK]:
		_block()
	else:
		_settle(5)


## In the air: attacks, dashes, the second jump, fast fall, block, walls and ledges.
func _think_air() -> void:
	var way: int = input.x()
	var up: int = input.y()
	for strength: Array in [[PTInput.LIGHT, "light"], [PTInput.HEAVY, "heavy"]]:
		if input.take(strength[0]):
			way = input.way_of(strength[0]).x
			up = input.way_of(strength[0]).y
			var name: String = "side"
			if up != 0:
				name = ("up" if up > 0 else "down") if way == 0 else ("diag_up" if up > 0 else "diag_down")
			_take_over()
			_face(way)
			play(&"air_move", StringName("air_%s_%s" % [strength[1], name]), {"drive": Drive.BODY})
			return
	if input.waiting(PTInput.JUMP) and _jumps_left > 0:
		input.take(PTInput.JUMP)
		_jumps_left -= 1
		_take_over()
		_face(way)
		play(&"jump", &"jump_double")
		return
	if input.waiting(PTInput.DASH) and _dashes_left > 0:
		input.take(PTInput.DASH)
		_dashes_left -= 1
		_take_over()
		var back: bool = way != 0 and way != facing
		play(&"air_move", &"air_dodge" if back else &"air_dash")
		return
	if input.take(PTInput.GRAB) and _grab():
		return
	if input.held[PTInput.BLOCK]:
		_take_over()
		_air_block()
		return
	if up < 0 and way == 0 and state != &"air_move" and (state != &"jump" or clip.step(tick).y > 0.0) and slot != &"fast_fall" and slot != &"platform_drop":
		_take_over()
		speed.y = FAST_FALL_SPEED
		play(&"air", &"fast_fall", {"drive": Drive.FALL})


func _air_block() -> void:
	var up: int = input.y()
	var way: int = input.x()
	var name: StringName = &"block_air_side"
	if up != 0:
		name = (&"block_air_up" if up > 0 else &"block_air_down") if way == 0 else (&"block_air_diag_up" if up > 0 else &"block_air_diag_down")
	_face(way)
	_block_with(&"air_block", name)


## The clip was moving him; from now on his own speed does, starting with the clip's.
func _take_over() -> void:
	if drive == Drive.CLIP and state in [&"jump", &"air_move"]:
		var step: Vector2 = clip.step(tick)
		speed = Vector2(step.x * facing, step.y).clamp(-AIR_TAKEOVER_MAX, AIR_TAKEOVER_MAX)
	drive = Drive.BODY


func _grab() -> bool:
	for way: int in [facing, -facing]:
		var corner: Vector2 = PTStage.ledge_near(Vector2(body.x, body.y - _stand - 40.0), way, LEDGE_REACH)
		if corner.x != PTStage.NONE:
			_hang(corner, way)
			return true
	for way: int in [facing, -facing]:
		var wall: float = PTStage.wall_ahead(body, way)
		if absf(wall - body.x) < LEDGE_REACH.x:
			facing = way
			speed = Vector2.ZERO
			_jumps_left = 1
			_dashes_left = 1
			var made: PTClip = PTClip.of(character, &"wall_hold")
			play(&"wall", &"wall_hold", {"origin": Vector2(wall - way * made.clip.wall_x, body.y - _stand - made.hips[0].y)})
			return true
	return false


func _hang(corner: Vector2, way: int) -> void:
	facing = way
	speed = Vector2.ZERO
	_jumps_left = 1
	_dashes_left = 1
	var name: StringName = &"ledge_grab" if has(&"ledge_grab") else &"hang"
	_at_ledge(&"hang", name, corner, {"next": _hang_on.bind(corner), "link": LINK_MAX if name == &"hang" else -1})


func _hang_on(corner: Vector2) -> void:
	_at_ledge(&"hang", &"hang", corner, {"next": _hang_on.bind(corner)})


func _at_ledge(new_state: StringName, name: StringName, corner: Vector2, more: Dictionary = {}) -> void:
	var made: PTClip = PTClip.of(character, name)
	more["origin"] = Vector2(corner.x - facing * made.clip.wall_x, corner.y - made.clip.wall_top)
	play(new_state, name, more)


func _corner() -> Vector2:
	return Vector2(_origin.x + facing * clip.clip.wall_x, _origin.y + clip.clip.wall_top)


func _think_hang() -> void:
	var up: int = input.y()
	var corner: Vector2 = _corner()
	if input.take(PTInput.JUMP):
		if up > 0:
			_at_ledge(&"jump", &"ledge_climb", corner)
		elif up < 0:
			_let_go()
		else:
			_at_ledge(&"jump", &"ledge_jump", corner)
	elif input.take(PTInput.LIGHT) or input.take(PTInput.HEAVY):
		_at_ledge(&"attack", &"ledge_attack", corner)
	elif input.take(PTInput.GRAB):
		_let_go()
	elif slot == &"ledge_grab":
		return
	else:
		var way := Vector2i(input.x() * facing, up)
		if way != Vector2i.ZERO and way != _look_way:
			_look_way = way
			_at_ledge(&"hang", DIRECTIONS[way], corner, {"next": _hang_on.bind(corner), "hold": clip_middle(DIRECTIONS[way])})
		elif way == Vector2i.ZERO:
			_look_way = way
			_hold = -1


## Middle of a look: where the head is furthest.
func clip_middle(name: StringName) -> int:
	return PTClip.of(character, name).length / 2


func _think_wall() -> void:
	if input.take(PTInput.JUMP):
		if has(&"wall_jump"):
			var made: PTClip = PTClip.of(character, &"wall_jump")
			var wall: float = _origin.x + facing * clip.clip.wall_x
			play(&"jump", &"wall_jump", {"origin": Vector2(wall - facing * made.clip.wall_x, body.y - _stand - made.hips[0].y)})
		else:
			_let_go()
			speed = Vector2(-facing * HOP_SPEED, -HOP_SPEED)
	elif input.take(PTInput.GRAB) or input.y() < 0 and slot == &"wall_hold" and has(&"wall_jump"):
		_let_go()


func _let_go() -> void:
	speed = Vector2(-facing * 1.2, 0.0)
	_fall(6)


func _ult() -> void:
	var made: PTClip = PTClip.of(character, &"ult", options[&"ult"])
	# Keep the whole scene between the walls.
	var low: float = INF
	var high: float = -INF
	for p in made.hips:
		low = minf(low, p.x * facing)
		high = maxf(high, p.x * facing)
	var x: float = clampf(body.x, PTStage.LEFT_WALL + 60.0 - low, PTStage.RIGHT_WALL - 60.0 - high)
	if absf(body.y) < 1.0 and x < PTStage.BLOCK.y + 60.0 and x + high > PTStage.BLOCK.x - 60.0:
		x = PTStage.BLOCK.x - 60.0 - high
	body.x = x
	play(&"ult", &"ult")
	if opponent != null:
		opponent.suffer_ult(self)


## Plays the other half of [param by]'s ult.
func suffer_ult(by: PTFighter) -> void:
	var made: PTClip = PTClip.named(by.character, by.clip.name + "_opponent")
	facing = by.facing
	speed = Vector2.ZERO
	play(&"ult_victim", &"ult_opponent", {"clip": made, "origin": by._origin, "next": _end_ult_victim, "link": 6})


## The thrown one stays down until the ult is over; it leaves him alive, the scene goes on.
func _end_ult_victim() -> void:
	hp = maxf(hp - ULT_DAMAGE, 1.0)
	body.y = _origin.y
	_lie()


## Plays [param name] by itself: for the list of clips, entrances and the winner.
func perform(name: StringName, option: int = -1) -> void:
	if option >= 0:
		options[name] = option
	var made: PTClip = PTClip.of(character, name, options.get(name, 0))
	if made == null:
		return
	speed = Vector2.ZERO
	body.y = PTStage.floor_under(body)
	if name == &"ult":
		_ult()
	elif name == &"victory":
		play(&"win", name)
	elif name == &"intro":
		play(&"intro", name, {"link": 0, "origin": Vector2(body.x - facing * made.hips[-1].x, body.y)})
	elif made.clip.has_wall() or made.starts_in_air():
		play(&"show", name, {"origin": Vector2(body.x - facing * made.hips[0].x, body.y), "next": _idle})
	else:
		play(&"move", name)


# --- Clips that go on by themselves ------------------------------------------------------------------

func _idle(link: int = -1) -> void:
	play(&"idle", &"idle", {"link": link})


func _guard() -> void:
	play(&"guard", &"relax", {"hold": 0})


func _lie() -> void:
	state = &"lie"
	_state_ticks = 0
	_hold = clip.length - 1
	tick = _hold


func _fall(link: int = 5) -> void:
	drive = Drive.BODY
	if state in [&"jump", &"air_move"]:
		_take_over()
	play(&"air", &"air_dash", {"drive": Drive.BODY, "hold": 0, "link": link})


## A clip is over: go on by what is held and where he is.
func _settle(link: int = -1) -> void:
	if PTStage.floor_under(body) > body.y + PTStage.SNAP:
		_fall()
		return
	body.y = PTStage.floor_under(body)
	speed = Vector2.ZERO
	var way: int = input.x()
	if way != 0 and way == facing and slot in [&"dash", &"jump_run", &"light_run", &"run_start"]:
		_run()
	elif way != 0 and way == facing and slot == &"jump_walk":
		play(&"walk", &"walk")
	elif slot in [&"jump_run", &"light_run"]:
		play(&"move", &"run_stop")
	elif has(&"relax") and slot != &"relax" and PTPose.distance(_shown, PTClip.of(character, &"relax").poses[0]) < PTPose.distance(_shown, PTClip.of(character, &"idle").poses[0]):
		play(&"guard", &"relax", {"hold": 0, "link": link})
	else:
		_idle(link)


func _opponent_within(way: float) -> bool:
	return opponent != null and opponent.hp > 0.0 and absf(opponent.body.x - body.x) < way and absf(opponent.body.y - body.y) < 60.0


## Standing with the toes over an edge: he loses his balance once.
func _watch_edge() -> void:
	var ends: Vector2 = PTStage.surface_ends(body)
	var near: bool = body.x - ends.x < 9.0 or ends.y - body.x < 9.0
	if near and not _was_near_edge and _state_ticks > 15:
		_was_near_edge = true
		var way: int = -1 if body.x - ends.x < 9.0 else 1
		facing = way
		play(&"move", &"off_balance")
	elif not near:
		_was_near_edge = false


func _crouch_hold() -> int:
	return _crouch_rise() - 1


func _crouch_rise() -> int:
	return PTClip.of(character, &"crouch").mark(&"rise", 40)


# --- Movement ----------------------------------------------------------------------------------------

func _move() -> void:
	if state == &"lie" or state == &"ko" and tick >= clip.length - 1:
		return
	var before: int = tick
	var over: bool = false
	if _hold >= 0 and tick >= _hold:
		tick = _hold
	elif tick >= clip.length - 1:
		over = true
	else:
		tick += 1
	match drive:
		Drive.CLIP:
			_move_with_clip(before, over)
		Drive.BODY:
			_move_body()
		Drive.FALL:
			_move_falling()
	if over and drive != Drive.FALL:
		_over()


func _move_with_clip(before: int, over: bool) -> void:
	var loops: bool = slot in [&"run", &"walk"]
	if over and loops:
		return
	if loops and is_zero_approx(clip.hips[-1].x - clip.hips[0].x):
		# A cycle on the spot: he moves at the speed of the foot on the ground.
		_origin.x += facing * _cycle_speed()
	body.x = _origin.x + facing * clip.hips[tick].x
	_keep_out_of_walls()
	if state == &"wall":
		if slot == &"wall_hold" and not has(&"wall_jump"):
			_slide()
		else:
			body.y = _origin.y + clip.hips[tick].y + _stand
		return
	if state in [&"hang", &"ult", &"ult_victim", &"intro"]:
		# Lying down, the hips are lower than standing: never under the scene's ground.
		var off_ground: bool = clip.in_air(tick) or clip.feet[tick] < -PTClip.OFF_GROUND
		var up: float = clip.hips[tick].y + _stand if off_ground else 0.0
		body.y = _origin.y + (up if state == &"hang" else minf(up, 0.0))
		return
	if clip.in_air(tick):
		body.y = _origin.y + clip.hips[tick].y + _stand
		# Coming down onto something higher than the clip's own ground.
		if clip.step(tick).y > 0.0 and state in [&"jump", &"air_move"]:
			var floor_y: float = PTStage.floor_under(Vector2(body.x, body.y - clip.step(tick).y), _platform_skip > 0)
			if body.y >= floor_y and tick < clip.air_to - 2:
				body.y = floor_y
				_land()
		return
	var ground: float = _origin.y + (clip.feet[tick] if clip.clip.has_wall() and not is_nan(clip.clip.wall_top) else 0.0)
	if before < clip.air_to and tick >= clip.air_to and clip.air_to > clip.air_from or not loops or slot in [&"run", &"walk"]:
		var under: float = PTStage.floor_under(Vector2(body.x, ground))
		if under > ground + PTStage.SNAP:
			body.y = ground
			speed = Vector2(clip.step(tick).x * facing, 0.0).clamp(-AIR_TAKEOVER_MAX, AIR_TAKEOVER_MAX)
			_jumps_left = 1
			_dashes_left = 1
			drive = Drive.BODY
			state = &"air"
			_fall()
			return
		body.y = under
		_origin.y += under - ground


func _cycle_speed() -> float:
	if not clip.clip.has_meta(&"pt_speed"):
		var steps: Array[float] = []
		for t in range(1, clip.length):
			for foot: int in [8, 10]:
				var a: Vector3 = clip.poses[t - 1].points[foot]
				var b: Vector3 = clip.poses[t].points[foot]
				if a.y > -PTClip.OFF_GROUND and b.y > -PTClip.OFF_GROUND:
					steps.append(a.x - b.x)
		steps.sort()
		clip.clip.set_meta(&"pt_speed", steps[steps.size() / 2] if not steps.is_empty() else 1.0)
	return clip.clip.get_meta(&"pt_speed")


func _keep_out_of_walls() -> void:
	if clip.clip.has_wall():
		return
	for way: int in [-1, 1]:
		var over: float = (body.x - (PTStage.wall_ahead(body, way) - way * WALL_GAP)) * way
		if over > 0.0 and over < 120.0:
			body.x -= over * way
			_origin.x -= over * way


func _move_body() -> void:
	var way: int = input.x() if state in [&"air", &"air_move", &"air_block"] else 0
	if way != 0:
		speed.x = move_toward(speed.x, way * maxf(AIR_SPEED, absf(speed.x) if signf(speed.x) == way else 0.0), AIR_ACCEL)
	speed.y = minf(speed.y + GRAVITY, FALL_MAX)
	_shift(speed)


func _shift(by: Vector2) -> void:
	var from: Vector2 = body
	body += by
	_keep_out_of_walls()
	if state == &"launched" and absf(body.x - from.x - by.x) > 0.5 and absf(speed.x) > 1.0:
		_bounce(1 if by.x > 0.0 else -1)
		return
	if speed.y >= 0.0:
		var floor_y: float = PTStage.floor_under(Vector2(body.x, from.y), _platform_skip > 0)
		if body.y >= floor_y:
			body.y = floor_y
			_land()
			return
	_origin = Vector2(body.x - facing * clip.hips[tick].x, body.y - _stand - clip.hips[tick].y)


func _land() -> void:
	var hard: bool = body.y - _top > HEAVY_LAND_FALL
	speed = Vector2.ZERO
	_jumps_left = 1
	_dashes_left = 1
	if _launched:
		_launched = false
		# Down on his back: the last part of the fall after a broken guard.
		var fall: PTClip = PTClip.of(character, &"guard_break_air")
		var at: int = fall.mark(&"land", 0)
		drive = Drive.CLIP
		play(&"down", &"guard_break_air", {"at": at, "next": _lie, "link": 4, "origin": Vector2(body.x - facing * fall.hips[at].x, body.y)})
		return
	drive = Drive.CLIP
	if input.held[PTInput.BLOCK] and state == &"air_block":
		state = &"idle"
		_block()
		return
	if input.run_way == facing and not hard:
		play(&"run", &"run", {"link": 5})
		return
	var made: PTClip = PTClip.of(character, &"land_heavy" if hard else &"land_light")
	var touch: int = made.mark(&"land", 0)
	play(&"land", &"land_heavy" if hard else &"land_light", {"at": touch, "link": 2,
		"origin": Vector2(body.x - facing * made.hips[touch].x, body.y)})


## Down to the "land" marker with his own speed, as long as it takes; then the clip goes on.
func _move_falling() -> void:
	var land: int = clip.mark(&"land", clip.length - 1)
	if tick >= land:
		tick = land - 1
	var from: Vector2 = body
	speed.y = maxf(speed.y, FAST_FALL_SPEED if slot == &"fast_fall" else speed.y + GRAVITY)
	body.y += speed.y
	body.x += speed.x
	_keep_out_of_walls()
	var floor_y: float = PTStage.floor_under(Vector2(body.x, from.y), _platform_skip > 0)
	if body.y >= floor_y:
		body.y = floor_y
		speed = Vector2.ZERO
		_jumps_left = 1
		_dashes_left = 1
		tick = land
		drive = Drive.CLIP
		state = &"down" if slot == &"guard_break_air" else &"land"
		_state_ticks = 0
		_origin = Vector2(body.x - facing * clip.hips[tick].x, body.y)
		return
	_origin = Vector2(body.x - facing * clip.hips[tick].x, body.y - _stand - clip.hips[tick].y)


## Red down a wall on his blade: the sliding part goes round until the ground.
func _slide() -> void:
	var land: int = clip.mark(&"land", clip.length - 1)
	var grip: int = clip.mark(&"impact", 0) + 4
	if tick >= land - 3:
		tick = grip
	if tick > grip:
		body.y += WALL_SLIDE_SPEED
	var floor_y: float = PTStage.floor_under(body)
	if body.y >= floor_y:
		body.y = floor_y
		tick = land
		state = &"land"
		_state_ticks = 0
		_origin.y = body.y
		return
	_origin.y = body.y - _stand - clip.hips[tick].y


func _over() -> void:
	if state in [&"wall", &"ko", &"lie", &"win"]:
		_hold = clip.length - 1
		return
	if slot in [&"idle", &"wall_idle", &"tired"] or slot in [&"run", &"walk"]:
		# Round again; a cycle that travels goes on from where it is.
		_origin.x += facing * (clip.hips[-1].x - clip.hips[0].x + (clip.step(clip.length - 1).x if absf(clip.hips[-1].x - clip.hips[0].x) > 1.0 else 0.0))
		tick = 0
		return
	if _next.is_valid():
		var then: Callable = _next
		_next = Callable()
		then.call()
		return
	if state == &"launched" or drive == Drive.BODY and state in [&"air_move", &"air_block", &"air"] or clip.ends_in_air():
		_fall(4)
		return
	_settle()


# --- Blows -------------------------------------------------------------------------------------------

func _strike() -> void:
	if not state in [&"attack", &"air_move", &"skill"] or opponent == null:
		return
	var impacts: PackedInt32Array = clip.impacts()
	var reach: int = SKILL_HIT_TICKS if state == &"skill" else HIT_TICKS
	for i in impacts.size():
		if _hit_done.has(i) or tick < impacts[i] or tick > impacts[i] + reach:
			continue
		if _touches(opponent):
			_hit_done.append(i)
			_touched = true
			struck.emit(self, slot, i)
			opponent.take_blow(self, slot)
			return


## Whether anything drawn at this tick (weapon, body or effect) is on [param other]'s body.
func _touches(other: PTFighter) -> bool:
	if other._shown == null or other.state in [&"lie", &"ko", &"ult_victim", &"down"]:
		return false
	var picture: Variant = clip.picture(tick, facing < 0)
	if picture == null or picture[2] <= 0:
		return false
	var box := Rect2(other._shown_hips, Vector2.ZERO)
	for p in PTPose.world(other._shown, other._shown_yaw, other._shown_hips).points:
		box = box.expand(Vector2(p.x, p.y))
	var at: Vector2 = _origin.round() + Vector2(picture[0], picture[1])
	var both: Rect2i = Rect2i(box.grow(3.0)).intersection(Rect2i(Vector2i(at), Vector2i(picture[2], picture[3])))
	if both.size.x <= 0 or both.size.y <= 0:
		return false
	var image: Image = PTBake.unpack(picture).get_region(Rect2i(both.position - Vector2i(at), both.size))
	return image.get_used_rect().size.x > 0


func take_blow(by: PTFighter, with: StringName) -> void:
	var kind: StringName = &"light" if String(with).contains("light") else (&"heavy" if String(with).contains("heavy") else &"skill")
	var way: int = 1 if by.body.x > body.x else -1
	if by.body.x == body.x:
		way = -by.facing
	if state in [&"block", &"air_block"] and facing == way:
		_take_blocked(by, kind)
		return
	hp -= DAMAGE[kind]
	facing = way
	var airborne: bool = state in [&"air", &"air_move", &"jump", &"air_block", &"launched", &"hang", &"wall"]
	if hp <= 0.0:
		if can_die:
			hp = 0.0
			_knock_out(airborne)
			return
		hp = HP_MAX
	speed = Vector2.ZERO
	if airborne or String(with).ends_with("_up") or String(with).begins_with("skill") and with != &"skill2":
		_launched = kind != &"light" or String(with).ends_with("_up") or _launched
		speed = Vector2(-way * LAUNCH_SPEED.x, LAUNCH_SPEED.y * (0.75 if airborne else 1.0) * (0.8 if kind == &"light" else 1.0))
		play(&"launched", &"hit_air", {"drive": Drive.BODY, "link": 2})
		return
	if kind == &"light":
		play(&"hurt", &"hit_light", {"link": 2})
		return
	var wall: float = PTStage.wall_ahead(body, -way)
	if absf(wall - body.x) < 80.0:
		_bounce(-way)
	else:
		play(&"hurt", &"hit_heavy", {"link": 2})


## Thrown with his back into the wall on side [param way].
func _bounce(way: int) -> void:
	facing = -way
	speed = Vector2.ZERO
	_launched = false
	var made: PTClip = PTClip.of(character, &"wall_bounce")
	var wall: float = PTStage.wall_ahead(body, way)
	drive = Drive.CLIP
	play(&"hurt", &"wall_bounce", {"link": 4, "origin": Vector2(wall - facing * made.clip.wall_x, PTStage.floor_under(body))})


func _take_blocked(by: PTFighter, kind: StringName) -> void:
	poise -= POISE_DAMAGE[kind]
	var in_air: bool = state == &"air_block"
	if poise <= 0.0:
		poise = POISE_MAX
		if in_air:
			speed = Vector2(-facing * 1.5, 1.0)
			play(&"down", &"guard_break_air", {"drive": Drive.FALL, "next": _lie, "link": 2})
		else:
			play(&"hurt", &"guard_break", {"link": 2})
		return
	_hold = -1
	tick = clip.impacts()[0]
	if kind == &"heavy" and by.is_grounded() and not in_air:
		by.lose_balance()


## His heavy blow bounced off a guard.
func lose_balance() -> void:
	if state == &"attack":
		play(&"move", &"off_balance", {"link": 5})


func _knock_out(airborne: bool) -> void:
	speed = Vector2.ZERO
	if airborne:
		_launched = false
		play(&"ko", &"guard_break_air", {"drive": Drive.FALL, "link": 3})
	else:
		play(&"ko", &"knockout", {"link": 3})


# --- On screen ---------------------------------------------------------------------------------------

## Draws this tick: the clip's picture, or a live drawing while a connection runs.
func show_tick() -> void:
	var target: SFStickPose = clip.poses[tick]
	var at: Vector2 = _origin + Vector2(facing * clip.hips[tick].x, clip.hips[tick].y)
	var pose: SFStickPose = target
	var yaw: float = _yaw()
	var live: bool = false
	if state == &"guard":
		pose = PTPose.breathe(target, sin(_time / BREATH_TICKS * TAU) * BREATH)
		at.y = _origin.y + pose.points[2].y
		live = true
	elif state == &"air" and slot == &"air_dash":
		pose = _falling_pose(target)
		live = true
	elif slot == &"ult_opponent":
		live = true
	if link_tick < link_ticks:
		live = true
		var t: float = float(link_tick + 1) / (link_ticks + 1)
		# The old pose, moved into the new clip's space.
		var from_at := Vector2((_from_hips.x - _origin.x) * facing, _from_hips.y - _origin.y)
		var from: SFStickPose = PTPose.moved(_from, from_at - Vector2(_from.points[2].x, _from.points[2].y))
		pose = PTPose.between(from, pose, t, _link_steps)
		yaw = _from_yaw + wrapf(yaw - _from_yaw, -180.0, 180.0) * SFStickTiming.ease_in_out(t)
		at = _origin + Vector2(facing * pose.points[2].x, pose.points[2].y)
		if is_grounded() and not state in [&"ult", &"ult_victim", &"hang"]:
			var low: float = _origin.y + maxf(pose.points[8].y, pose.points[10].y) - body.y
			if low > 0.0:
				pose = PTPose.moved(pose, Vector2(0.0, -low))
				at.y -= low
	_shown = pose
	_shown_yaw = _yaw() if link_tick >= link_ticks else yaw
	_shown_hips = at
	_history.push_front([PTPose.world(pose, yaw, at), 1000.0 / 60.0])
	if _history.size() > HISTORY:
		_history.resize(HISTORY)
	if _waited < WAIT_MAX and _jobs.any(func(job: Dictionary) -> bool: return job.has(&"task") and not WorkerThreadPool.is_task_completed(job[&"task"])):
		# Not drawn yet: the last picture stays a tick longer, the game doesn't wait.
		_waited += 1
		late_ticks += 1
		if not _rest.is_empty():
			_rest[1] += 1
		return
	settle_picture()
	var picture: Variant = null
	if not live:
		var left: bool = facing < 0
		var mirrored: bool = left and not clip.is_baked(true) and clip.is_baked(false)
		picture = clip.picture(tick, left and not mirrored)
		if picture != null:
			var where: Vector2 = _origin.round() + Vector2(-picture[0] - picture[2] if mirrored else picture[0], picture[1])
			_show_picture(_sprite, clip, clip.picture_index(tick, left and not mirrored) if clip.is_ready() else -1, picture, where, mirrored)
	if picture == null:
		var history: Array = _history.slice(0) if slot != &"ult_opponent" else []
		_paint(_sprite, _draw_live.bind(pose, yaw, at, history, _time), at.round() - CANVAS_AT)
	_show_rest()


## A picture of [param from]: from the graphics card, or unpacked while its pages are not there yet.
func _show_picture(sprite: Sprite2D, from: PTClip, index: int, picture: Array, where: Vector2, flipped: bool = false) -> void:
	if index < 0:
		_paint(sprite, func() -> Image: return PTBake.unpack(picture), where, flipped)
		return
	var place: Variant = from.places[index]
	_jobs.append({&"sprite": sprite, &"where": where, &"flipped": flipped, &"page": null if place == null else from.pages[place[0]],
		&"region": Rect2() if place == null else place[1]})


## Pictures are unpacked and drawn on other threads, so a tick never waits for a big one. They show at
## the next tick, all of them one tick late alike.
func _paint(sprite: Sprite2D, draw: Callable, where: Vector2, flipped: bool = false) -> void:
	var job: Dictionary = {&"sprite": sprite, &"where": where, &"flipped": flipped}
	job[&"task"] = WorkerThreadPool.add_task(func() -> void:
		var from: int = Time.get_ticks_usec()
		job[&"image"] = draw.call()
		job[&"ms"] = (Time.get_ticks_usec() - from) / 1000.0, true)
	_jobs.append(job)


## Shows what was last painted, waiting for it if it isn't done.
func settle_picture() -> void:
	for job in _jobs:
		var sprite: Sprite2D = job[&"sprite"]
		var region := Rect2()
		if job.has(&"task"):
			WorkerThreadPool.wait_for_task_completion(job[&"task"])
			var image: Image = job[&"image"]
			longest_paint_ms = maxf(longest_paint_ms, job[&"ms"])
			sprite.texture = null if image == null else ImageTexture.create_from_image(image)
		else:
			sprite.texture = job[&"page"]
			region = job[&"region"]
		sprite.region_enabled = region.has_area()
		sprite.region_rect = region
		sprite.position = job[&"where"]
		sprite.flip_h = job[&"flipped"]
		if job.has(&"box"):
			(sprite.material as ShaderMaterial).set_shader_parameter(&"box", job[&"box"] + Vector4(region.position.x, region.position.y, region.position.x, region.position.y))
	_jobs.clear()
	_waited = 0


func _exit_tree() -> void:
	settle_picture()


## The figure drawn now, with its trail, smear and fire when there is a [param history] to draw them from.
func _draw_live(pose: SFStickPose, yaw: float, at: Vector2, history: Array, time: int) -> Image:
	var corner: Vector2 = at.round() - CANVAS_AT
	var view := SFStickView.new(yaw, pose.points[2], CANVAS_AT + (at - at.round()))
	var image: Image = SFStickRaster.render(pose, PTMoves.COLORS[character], CANVAS, view)
	if history.size() > 1:
		var world := SFStickView.new(0.0, Vector3.ZERO, Vector2.ZERO)
		world.snap = false
		world.anchor = -corner
		world.update()
		var figure: Image = image.duplicate()
		SFStickFx.smear(image, history, time * 1000.0 / 60.0, world, PTMoves.COLORS[character], _smear)
		if _fire != null and pose.weapon != SFStickPose.Weapon.NONE:
			SFStickFx.fire(image, figure, history, 0.0, time / 60.0, world, _fire)
		elif _trail != null and pose.weapon != SFStickPose.Weapon.NONE:
			SFStickFx.trail(image, history, 0.0, world, _trail)
	return image


## Falling: from the drawing in the air towards the first drawing of the landing, by speed.
func _falling_pose(target: SFStickPose) -> SFStickPose:
	var down: SFStickPose = PTClip.of(character, &"land_light").poses[0]
	var w: float = clampf(speed.y / FALL_MAX, 0.0, 1.0)
	var pose: SFStickPose = SFStickRig.blend(target, PTPose.moved(down, Vector2(target.points[2].x - down.points[2].x, target.points[2].y - down.points[2].y)), w)
	var sway: float = sin(_time * 0.22) * 1.3
	for foot: int in [8, 10]:
		SFStickRig.reach(pose, foot, pose.points[foot] + Vector3(sway if foot == 8 else -sway, 0.0, 0.0))
	return pose


# --- Effects left behind by a clip that was cut ---------------------------------------------------------

func _keep_effects() -> void:
	if clip == null or tick >= clip.length - 2 or tick < 1 or clip.clip.effects.is_empty():
		return
	for e in clip.clip.effects:
		if not e.kind in [&"weapon_trail", &"body_smear", &"fire_trail"] and tick + clip.first >= e.frame:
			_rest = [clip, tick, _origin.round(), facing < 0]
			return


func _show_rest() -> void:
	if _rest.is_empty():
		return
	_rest[1] += 1
	var from: PTClip = _rest[0]
	if _rest[1] >= from.length:
		_rest = []
		_leftover.texture = null
		return
	var left: bool = _rest[3]
	var picture: Variant = from.picture(_rest[1], left) if from.is_baked(left) else null
	if picture == null or picture[2] <= 0:
		_leftover.texture = null
		return
	var at := Vector2(picture[0], picture[1])
	_show_picture(_leftover, from, from.picture_index(_rest[1], left) if from.is_ready() else -1, picture, _rest[2] + at)
	_jobs[-1][&"box"] = _figure_box(from.poses[_rest[1]], left, at)


## Where the figure and its weapon are in a picture whose corner is at [param corner]; the leftover's
## shader takes them out there and leaves the effects.
func _figure_box(pose: SFStickPose, left: bool, corner: Vector2) -> Vector4:
	var side: float = -1.0 if left else 1.0
	var box := Rect2(pose.points[2].x * side, pose.points[2].y, 0.0, 0.0)
	var tip: Vector3 = pose.weapon_root() + pose.weapon_direction() * SFStickFx.TIP[pose.weapon] * pose.weapon_size
	for p: Vector3 in Array(pose.points) + [pose.weapon_root(), tip]:
		box = box.expand(Vector2(p.x * side, p.y))
	box = box.grow(FIGURE_MARGIN)
	return Vector4(box.position.x - corner.x, box.position.y - corner.y, box.end.x - corner.x, box.end.y - corner.y)
