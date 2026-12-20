class_name SFCameraTrackPlayer
extends Node
## Plays an [SFScene]'s edited camera work live (#38): the game's own [member camera] follows the
## shots, transitions and time track, with the film pass's values for its own screen pass. The game
## owns the fighters: it answers where an actor's part is through [member point_of]
## ((SFCameraTarget, int scene tick) -> Vector3, world space) and reads [method get_speed] to slow its
## own clock in slow-mo. Deterministic: the same scene and points give the same camera.

signal finished

@export var scene: SFScene:
	set(value):
		scene = value
		_dirty = true
## The camera to drive (an SFCamera also takes each camera's pixel scale).
@export var camera: Camera3D
## Advance by itself at 60 ticks/s in _process. Off = the game calls [method advance].
@export var autoplay: bool = true
## Where the game's fighters are: (SFCameraTarget, scene tick) -> Vector3. Empty = targets ignored.
var point_of: Callable = Callable()
## Added to every camera transform: where the scene's origin is in the game's world.
var origin: Transform3D = Transform3D.IDENTITY

var _shown := PackedFloat32Array()
var _states: Dictionary = {}
var _index: int = 0
var _playing: bool = false
var _time: float = 0.0
var _dirty: bool = true
var _picture: Dictionary = {}


## Solves the cameras again (after [member point_of] or the scene changed).
func prepare() -> void:
	_dirty = false
	_states.clear()
	if scene == null:
		_shown = PackedFloat32Array()
		return
	var length: int = scene.get_length()
	for cam in scene.scene_cameras:
		if cam != null:
			_states[cam.id] = SFCameraSolver.solve(cam, length, point_of)
	_shown = SFShotSolver.shown_times(scene, length)


func play() -> void:
	if _dirty:
		prepare()
	_index = 0
	_time = 0.0
	_playing = not _shown.is_empty()
	_apply()


func is_playing() -> bool:
	return _playing


## Shown ticks in the whole edit.
func get_length() -> int:
	if _dirty:
		prepare()
	return _shown.size()


## Scene time on the shown tick (fraction in slow-mo).
func get_scene_time() -> float:
	return _shown[_index] if _index < _shown.size() else 0.0


## How fast the scene runs now (1 = normal, 0.25 = slow-mo, 0 = a hold): slow the game clock with it.
func get_speed() -> float:
	if _index + 1 >= _shown.size():
		return 1.0
	return _shown[_index + 1] - _shown[_index]


## The current picture ([method SFShotSolver.picture]).
func get_picture() -> Dictionary:
	return _picture


## Film pass values on the shown tick ([method SFFilm.uniforms]).
func get_film() -> Dictionary:
	var cam: SFCameraData = scene.find_camera(_picture.get(&"camera", &"")) if scene != null else null
	return SFFilm.uniforms(cam, scene, get_scene_time())


func advance(ticks: int = 1) -> void:
	if not _playing:
		return
	_index += ticks
	if _index >= _shown.size():
		_index = _shown.size() - 1
		_playing = false
		_apply()
		finished.emit()
		return
	_apply()


func _process(delta: float) -> void:
	if not autoplay or not _playing:
		return
	_time += delta
	var steps: int = floori(_time * SFClock.TICKS_PER_SECOND)
	if steps > 0:
		_time -= steps / float(SFClock.TICKS_PER_SECOND)
		advance(steps)


func _apply() -> void:
	if scene == null or _shown.is_empty():
		return
	_picture = SFShotSolver.picture(scene, _states, get_scene_time())
	var state: SFCameraState = _picture.get(&"state")
	if camera == null or state == null:
		return
	if camera is SFCamera:
		var data: SFCameraData = scene.find_camera(_picture[&"camera"])
		if data != null:
			(camera as SFCamera).show_data(data)
		(camera as SFCamera).apply_state(state)
		if camera.is_inside_tree():
			camera.global_transform = origin * state.transform
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL if state.projection == SFCameraData.ProjectionKind.ORTHOGRAPHIC else Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = state.fov
		camera.size = state.size
		camera.global_transform = origin * state.transform if camera.is_inside_tree() else state.transform
