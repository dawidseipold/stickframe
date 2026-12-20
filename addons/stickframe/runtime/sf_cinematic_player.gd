class_name SFCinematicPlayer
extends TextureRect
## Plays a pre-rendered [SFCinematic] (#38) in the game: one frame per [member SFCinematic
## .ticks_per_frame] gameplay ticks, nearest filtered, stretched to its rect keeping the aspect.
## Drive it from the game's tick ([method advance]) so hitstop and pause behave like everything else,
## or let it run on its own clock ([member autoplay]). Missing frames warn and show nothing.

signal finished

@export var cinematic: SFCinematic:
	set(value):
		cinematic = value
		_cache.clear()
		restart()
## Advance by itself at 60 ticks/s in _process. Off = the game calls [method advance].
@export var autoplay: bool = true

var _tick: int = 0
var _playing: bool = false
var _time: float = 0.0
var _cache: Dictionary[int, Texture2D] = {}


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Starts again from the first frame.
func restart() -> void:
	_tick = 0
	_time = 0.0
	_playing = cinematic != null and not cinematic.frame_paths.is_empty()
	_show()


func is_playing() -> bool:
	return _playing


func get_tick() -> int:
	return _tick


## Moves on by [param ticks] gameplay ticks. Emits [signal finished] once after the last frame.
func advance(ticks: int = 1) -> void:
	if not _playing:
		return
	_tick += ticks
	if _tick >= cinematic.get_length_ticks():
		_tick = cinematic.get_length_ticks() - 1
		_playing = false
		_show()
		finished.emit()
		return
	_show()


func _process(delta: float) -> void:
	if not autoplay or not _playing:
		return
	_time += delta
	var steps: int = floori(_time * SFClock.TICKS_PER_SECOND)
	if steps > 0:
		_time -= steps / float(SFClock.TICKS_PER_SECOND)
		advance(steps)


func _show() -> void:
	if cinematic == null:
		texture = null
		return
	var i: int = cinematic.frame_at(_tick)
	texture = _frame(i) if i >= 0 else null


func _frame(i: int) -> Texture2D:
	if _cache.has(i):
		return _cache[i]
	var path: String = cinematic.frame_path(i)
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var image := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if image != null:
			tex = ImageTexture.create_from_image(image)
	if tex == null:
		push_warning("SFCinematicPlayer: frame %s is missing." % path)
	_cache[i] = tex
	return tex
