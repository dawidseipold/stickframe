class_name PTDummy
extends RefCounted
## What the second character does when nobody plays him (#234).

enum Mode { PLAYER, STAND, BLOCK, FIGHT, JUMP }

const LABELS: PackedStringArray = ["player 2", "stands", "blocks", "fights", "jumps"]
const STRIKE_DISTANCE: float = 52.0
const FAR_DISTANCE: float = 260.0
const REST_TICKS: int = 45
const COMBOS: PackedStringArray = ["light", "heavy", "up light", "up heavy", "block", "right light", "right heavy", "dash", "down heavy"]

var mode: Mode = Mode.STAND
var _ticks: int = 0
var _pick: int = 0


func next(me: PTFighter, other: PTFighter) -> PackedByteArray:
	_ticks += 1
	match mode:
		Mode.BLOCK:
			var way: String = "right " if other.body.x > me.body.x else "left "
			return PTInput.from_words(("" if me.facing == (1 if other.body.x > me.body.x else -1) else way) + "block")
		Mode.JUMP:
			return PTInput.from_words("jump" if _ticks % 100 < 3 else "")
		Mode.FIGHT:
			return _fight(me, other)
	return PTInput.none()


func _fight(me: PTFighter, other: PTFighter) -> PackedByteArray:
	if other.state in [&"ko", &"win", &"lie"]:
		return PTInput.none()
	var gap: float = other.body.x - me.body.x
	var way: String = "right" if gap > 0.0 else "left"
	if absf(gap) > FAR_DISTANCE:
		# Two taps, then held: a run.
		var t: int = _ticks % 90
		return PTInput.from_words(way if t < 3 or t > 5 else "")
	if absf(gap) > STRIKE_DISTANCE:
		return PTInput.from_words(way)
	var beat: int = _ticks % REST_TICKS
	if beat == 0:
		_pick = (_pick + 1) % COMBOS.size()
	var words: String = COMBOS[_pick].replace("right", way)
	if words == "block":
		return PTInput.from_words("block")
	return PTInput.from_words(words if beat < 3 else "")
