class_name SFDebugOverlay
extends Control
## Debug view of a playing move (docs/EVENTS.md §6, issue #30): a frame data bar (startup, active,
## recovery from the `phase` events, cancel windows under it) with the current tick on it, the
## counts, and the events as labels for a moment after they fire. Runtime-safe: put it over a
## fighter in the game, or over a baked animation in a preview. Draws only, never touches the
## player or the game.

## The player to watch.
@export var player: SFSpritePlayer:
	set(value):
		_disconnect()
		player = value
		_connect()
		_watched = null
		queue_redraw()
## Ticks a fired event's label stays.
@export_range(1, 600) var label_ticks: int = 30
## Most labels shown at once (newest at the bottom).
@export_range(1, 32) var max_labels: int = 6
@export_range(2, 64) var bar_height: int = 10
@export_range(6, 64) var font_size: int = 12
@export_range(0, 32) var padding: int = 4

@export_group("Colours")
@export var startup_colour: Color = Color(0.95, 0.75, 0.2)
@export var active_colour: Color = Color(0.9, 0.25, 0.25)
@export var recovery_colour: Color = Color(0.3, 0.55, 0.95)
@export var cancel_colour: Color = Color(0.3, 0.85, 0.45)
@export var playhead_colour: Color = Color.WHITE
@export var text_colour: Color = Color(0.92, 0.92, 0.95)
@export var background_colour: Color = Color(0.05, 0.05, 0.08, 0.7)
@export_group("")

## Frame data of the animation being played.
var frame_data: SFFrameData = SFFrameData.new()
## Shown labels: {text, at (elapsed tick)}.
var labels: Array[Dictionary] = []

var _watched: SFGameAnimation
var _last_elapsed: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	refresh()


## Catches up with the player (new animation, ticks passed, labels to drop). Called every frame;
## call it yourself after advancing the player in the same frame.
func refresh() -> void:
	if player == null:
		return
	if player.animation != _watched:
		_watched = player.animation
		frame_data = SFFrameData.from_animation(_watched)
		labels.clear()
	var now: int = player.elapsed_ticks
	if now != _last_elapsed:
		if now < _last_elapsed:
			labels.clear()  # seek back or a new play
		_last_elapsed = now
		labels = labels.filter(func(l: Dictionary) -> bool: return now - int(l[&"at"]) <= label_ticks)
		queue_redraw()


## The counts line, e.g. "startup 8  active 3  recovery 14  ·  tick 5 / 25".
func get_summary() -> String:
	var tick: int = player.local_tick if player != null else 0
	var counts: String = "startup %d  active %d  recovery %d" % [
		frame_data.get_total(SFFrameData.STARTUP), frame_data.get_total(SFFrameData.ACTIVE), frame_data.get_total(SFFrameData.RECOVERY)]
	if not frame_data.has_phases():
		counts = "no phase events"
	return "%s  ·  tick %d / %d" % [counts, tick, frame_data.length]


func _connect() -> void:
	if player != null and not player.event_bus.event_fired.is_connected(_on_event):
		player.event_bus.event_fired.connect(_on_event)


func _disconnect() -> void:
	if player != null and player.event_bus.event_fired.is_connected(_on_event):
		player.event_bus.event_fired.disconnect(_on_event)


func _on_event(type: StringName, payload: Dictionary, _fighter: Object) -> void:
	var text: String = String(type)
	if type == &"phase":
		text = "phase: %s" % payload.get(&"phase", "")
	labels.append({&"text": text, &"at": player.elapsed_ticks})
	while labels.size() > max_labels:
		labels.pop_front()
	queue_redraw()


func _phase_colour(phase: StringName) -> Color:
	match phase:
		SFFrameData.ACTIVE:
			return active_colour
		SFFrameData.RECOVERY:
			return recovery_colour
	return startup_colour


func _draw() -> void:
	if player == null or frame_data.length <= 0:
		return
	var font: Font = get_theme_default_font()
	var line: float = font.get_height(font_size)
	var width: float = maxf(size.x - padding * 2, 1.0)
	var lines: int = 1 + labels.size()
	var height: float = padding * 3 + bar_height + 3 + line * lines
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, height)), background_colour)
	var per_tick: float = width / frame_data.length
	var top: float = padding
	for s in frame_data.segments:
		var x0: float = padding + int(s[&"from"]) * per_tick
		var x1: float = padding + int(s[&"to"]) * per_tick
		draw_rect(Rect2(x0, top, x1 - x0, bar_height), _phase_colour(s[&"phase"]))
	for w in frame_data.cancel_windows:
		var x0: float = padding + int(w[&"from"]) * per_tick
		var x1: float = padding + (int(w[&"to"]) + 1) * per_tick
		draw_rect(Rect2(x0, top + bar_height + 1, x1 - x0, 2), cancel_colour)
	var head: float = padding + (player.local_tick + 0.5) * per_tick
	draw_line(Vector2(head, top - 2), Vector2(head, top + bar_height + 3), playhead_colour, 2.0)
	var y: float = top + bar_height + 3 + padding + font.get_ascent(font_size)
	draw_string(font, Vector2(padding, y), get_summary(), HORIZONTAL_ALIGNMENT_LEFT, width, font_size, text_colour)
	for l in labels:
		y += line
		draw_string(font, Vector2(padding, y), String(l[&"text"]), HORIZONTAL_ALIGNMENT_LEFT, width, font_size, text_colour)
