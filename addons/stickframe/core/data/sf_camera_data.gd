@tool
class_name SFCameraData
extends SFVersionedResource
## A camera placed in a scene (docs/CAMERA_DIRECTOR.md §2): its keys over game ticks, its lens, what
## it follows and looks at, its rail, shakes, letterbox and its own pixel scale. The runtime solves
## it into a camera state per tick with [SFCameraSolver]; [SFCamera] shows a state.

enum ProjectionKind { PERSPECTIVE, ORTHOGRAPHIC }

@export var id: StringName
## Name shown in the editor ("Cam 1", "Wide", "Face close-up").
@export var label: String = ""
@export var projection: ProjectionKind = ProjectionKind.PERSPECTIVE
## Keys sorted by tick. Without keys the camera stays at its identity transform.
@export var keys: Array[SFCameraKey] = []
## The camera's position follows this target (key positions become offsets from it).
@export var follow: SFCameraTarget
## The camera turns to look at this target (the keys keep only their roll).
@export var look_at: SFCameraTarget
## Optional path the camera rides; the keys' [member SFCameraKey.rail_t] say where on it. World
## space. Used when it has at least two points.
@export var rail: Curve3D
@export var shakes: Array[SFCameraShake] = []
## Film filters drawn over this camera's picture, in order (#37).
@export var filters: Array[SFFilter] = []
## Art pixels per metre at the focus plane (#24); 0 = the pixel look's value.
@export_range(0.0, 2000.0, 0.1, "or_greater", "suffix:px/m") var pixels_per_metre: float = 0.0
## Distance of the plane the pixel scale is measured at, metres.
@export_range(0.05, 1000.0, 0.01, "or_greater", "suffix:m") var focus_distance: float = 3.0
## Near and far clip planes, metres.
@export var near: float = 0.05
@export var far: float = 500.0


func _init() -> void:
	super()
	follow = SFCameraTarget.new()
	look_at = SFCameraTarget.new()


func get_current_version() -> int:
	return 1


## Keeps [member keys] sorted by tick.
func sort_keys() -> void:
	keys.sort_custom(func(a: SFCameraKey, b: SFCameraKey) -> bool: return a.tick < b.tick)


## The key on [param tick], or null.
func key_at(tick: int) -> SFCameraKey:
	for key in keys:
		if key != null and key.tick == tick:
			return key
	return null


## Adds [param key], replacing a key on the same tick. Returns the key kept.
func set_key(key: SFCameraKey) -> SFCameraKey:
	var old: SFCameraKey = key_at(key.tick)
	if old != null:
		keys.erase(old)
	keys.append(key)
	sort_keys()
	return key


## Moves the key on [param from] to [param to]. Refused when another key is there.
func move_key(from: int, to: int) -> bool:
	var key: SFCameraKey = key_at(from)
	if key == null or to < 0 or (from != to and key_at(to) != null):
		return false
	key.tick = to
	sort_keys()
	return true


func remove_key(tick: int) -> bool:
	var key: SFCameraKey = key_at(tick)
	if key == null:
		return false
	keys.erase(key)
	return true


## Filters of this camera that break the house style (previewed, flagged for a final bake).
func style_warnings() -> Array[SFFilter]:
	var out: Array[SFFilter] = []
	for f in filters:
		if f != null and f.enabled and f.breaks_style():
			out.append(f)
	return out


## True when the camera rides [member rail].
func uses_rail() -> bool:
	return rail != null and rail.point_count >= 2
