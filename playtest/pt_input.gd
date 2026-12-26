class_name PTInput
extends RefCounted
## What a player holds and has just pressed (#234). Filled from the keyboard and a pad, by the dummy
## or by a connection's script; the fighter only reads it.

enum { LEFT, RIGHT, UP, DOWN, JUMP, LIGHT, HEAVY, SPECIAL, BLOCK, DASH, GRAB, TAUNT, COUNT }

const NAMES: Dictionary = {
	"left": LEFT, "right": RIGHT, "up": UP, "down": DOWN, "jump": JUMP, "light": LIGHT, "heavy": HEAVY,
	"special": SPECIAL, "block": BLOCK, "dash": DASH, "grab": GRAB, "taunt": TAUNT,
}
## Same keys as The Destroyers (its README), plus taunt.
const KEYS: Array = [
	[[KEY_A], [KEY_D], [KEY_W], [KEY_S], [KEY_SPACE], [KEY_F], [KEY_G], [KEY_H], [KEY_R], [KEY_T], [KEY_E], [KEY_Q]],
	[[KEY_LEFT], [KEY_RIGHT], [KEY_UP], [KEY_DOWN], [KEY_COMMA, KEY_KP_0], [KEY_PERIOD, KEY_KP_1], [KEY_SLASH, KEY_KP_2],
		[KEY_APOSTROPHE, KEY_KP_3], [KEY_SEMICOLON, KEY_KP_4], [KEY_L, KEY_KP_5], [KEY_K, KEY_KP_6], [KEY_O, KEY_KP_7]],
]
const PAD: Array = [
	[JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_DPAD_RIGHT], [JOY_BUTTON_DPAD_UP], [JOY_BUTTON_DPAD_DOWN], [JOY_BUTTON_X],
	[JOY_BUTTON_A], [JOY_BUTTON_Y], [JOY_BUTTON_B], [JOY_BUTTON_RIGHT_SHOULDER], [JOY_BUTTON_LEFT_SHOULDER],
	[JOY_BUTTON_RIGHT_STICK], [JOY_BUTTON_BACK],
]
const STICK_DEAD: float = 0.45
## A press waits this long for the moment it can be used.
const BUFFER_TICKS: int = 8
## Two presses of a direction this close are a run.
const DOUBLE_TAP_TICKS: int = 14
const NEVER: int = -1000

var held: PackedByteArray = PackedByteArray()
var _pressed_at: PackedInt32Array = PackedInt32Array()
var _tapped_at: PackedInt32Array = PackedInt32Array()
## Direction held when each action was pressed (x, y).
var _pressed_way: Array[Vector2i] = []
var _tick: int = 0
## -1 / 1 when a direction was tapped twice and is still held.
var run_way: int = 0


func _init() -> void:
	held.resize(COUNT)
	_pressed_at.resize(COUNT)
	_pressed_at.fill(NEVER)
	_tapped_at.resize(COUNT)
	_tapped_at.fill(NEVER)
	_pressed_way.resize(COUNT)
	_pressed_way.fill(Vector2i.ZERO)


func clear() -> void:
	_init()
	run_way = 0


## Next tick, with [param now] = what is held (COUNT bytes).
func advance(now: PackedByteArray) -> void:
	_tick += 1
	for i in COUNT:
		if now[i] and not held[i]:
			if i <= RIGHT:
				if _tick - _tapped_at[i] <= DOUBLE_TAP_TICKS:
					run_way = -1 if i == LEFT else 1
				_tapped_at[i] = _tick
			_pressed_at[i] = _tick
			_pressed_way[i] = Vector2i(int(now[RIGHT]) - int(now[LEFT]), int(now[UP]) - int(now[DOWN]))
	held = now.duplicate()
	if run_way != 0 and x() != run_way:
		run_way = 0


## Freezes the waiting presses (hitstop).
func hold_buffer() -> void:
	for i in COUNT:
		_pressed_at[i] += 1
	_tick += 1


func x() -> int:
	return int(held[RIGHT]) - int(held[LEFT])


## -1 down, 1 up.
func y() -> int:
	return int(held[UP]) - int(held[DOWN])


## Whether [param action] was pressed within the buffer; takes the press.
func take(action: int) -> bool:
	if _tick - _pressed_at[action] > BUFFER_TICKS:
		return false
	_pressed_at[action] = NEVER
	return true


## Direction held when [param action] was last pressed, or the one held now if there is one.
func way_of(action: int) -> Vector2i:
	var now := Vector2i(x(), y())
	return now if now != Vector2i.ZERO else _pressed_way[action]


func waiting(action: int) -> bool:
	return _tick - _pressed_at[action] <= BUFFER_TICKS


static func none() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(COUNT)
	return out


## "right light" -> held bytes.
static func from_words(words: String) -> PackedByteArray:
	var out: PackedByteArray = none()
	for word in words.split(" ", false):
		out[NAMES[word]] = 1
	return out


## Keys that went down since the last tick, so a tap shorter than a tick counts too.
static var _taps: Dictionary = {}


static func note_tap(key: Key) -> void:
	_taps[key] = true


static func from_devices(player: int, pad: int) -> PackedByteArray:
	var out: PackedByteArray = none()
	for i in COUNT:
		for key: Key in KEYS[player][i]:
			if Input.is_physical_key_pressed(key) or _taps.has(key):
				out[i] = 1
			_taps.erase(key)
		if pad >= 0:
			for button: JoyButton in PAD[i]:
				if Input.is_joy_button_pressed(pad, button):
					out[i] = 1
	if pad >= 0:
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		out[LEFT] |= int(stick.x < -STICK_DEAD)
		out[RIGHT] |= int(stick.x > STICK_DEAD)
		out[UP] |= int(stick.y < -STICK_DEAD)
		out[DOWN] |= int(stick.y > STICK_DEAD)
		out[BLOCK] |= int(Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > STICK_DEAD)
		out[DASH] |= int(Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > STICK_DEAD)
	return out
