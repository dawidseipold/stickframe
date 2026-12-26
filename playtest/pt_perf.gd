class_name PTPerf
extends RefCounted
## Writes down how smoothly the playtest runs on this computer (#234): every slow frame with what was
## going on, and a table per clip. The file is rewritten every few seconds, since stopping the game from
## the editor gives no warning.

const FILE: String = "perf_log.txt"
const SAVE_EVERY_MS: int = 4000
## A frame counts as slow from this many times the usual one, but not under SLOW_MS.
const SLOW_TIMES: float = 1.8
const SLOW_MS: float = 12.0
const SLOW_KEPT: int = 400

var _slow := PackedStringArray()
var _slow_count: int = 0
## Clip -> [frames, sum of ms, worst ms, slow frames, ticks shown late, longest live drawing ms].
var _clips: Dictionary = {}
var _usual_ms: float = 16.0
var _saved_at: int = 0
var _loading_ms: int = 0
var _late_before: int = 0
var _saving: int = -1


func loaded() -> void:
	_loading_ms = Time.get_ticks_msec()


## One frame that took [param ms] while [param fighters] did what they show now.
func add(ms: float, fighters: Array[PTFighter], doing: String) -> void:
	var name: String = fighters[0].clip.name
	var row: Array = _clips.get_or_add(name, [0, 0.0, 0.0, 0, 0, 0.0])
	var late: int = PTFighter.late_ticks - _late_before
	_late_before = PTFighter.late_ticks
	row[0] += 1
	row[1] += ms
	row[2] = maxf(row[2], ms)
	row[4] += late
	row[5] = maxf(row[5], PTFighter.longest_paint_ms)
	PTFighter.longest_paint_ms = 0.0
	if ms > maxf(SLOW_MS, _usual_ms * SLOW_TIMES):
		row[3] += 1
		_slow_count += 1
		if _slow.size() < SLOW_KEPT:
			_slow.append("%8.2f s %7.1f ms  script %5.1f  ticks %5.1f  late %d  %s/%d link %d/%d | %s/%d  %s" % [
				Time.get_ticks_msec() / 1000.0, ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, late, name, fighters[0].tick,
				fighters[0].link_tick, fighters[0].link_ticks, fighters[1].clip.name, fighters[1].tick, doing])
	_usual_ms = lerpf(_usual_ms, ms, 0.02)
	if Time.get_ticks_msec() - _saved_at > SAVE_EVERY_MS:
		_saved_at = Time.get_ticks_msec()
		save()


func save() -> void:
	finish()
	var text: String = _text()
	_saving = WorkerThreadPool.add_task(func() -> void: _write(text))


func finish() -> void:
	if _saving >= 0:
		WorkerThreadPool.wait_for_task_completion(_saving)
		_saving = -1


static func path() -> String:
	return ("res://playtest/" if OS.has_feature("editor") else "user://") + FILE


static func _write(text: String) -> void:
	var file := FileAccess.open(path(), FileAccess.WRITE)
	if file != null:
		file.store_string(text)


func _text() -> String:
	var window: Vector2i = DisplayServer.window_get_size()
	var lines := PackedStringArray([
		"Godot %s, %s, %s" % [Engine.get_version_info()[&"string"], OS.get_name(), "debug" if OS.is_debug_build() else "release"],
		"card %s, %s %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version()],
		"effects drawn in %s" % ("C++" if SFFast.is_available() else "GDScript (slow: the library did not load)"),
		"processor %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()],
		"window %s, screen %.0f Hz, vsync %d" % [window, DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_vsync_mode()],
		"pictures on the card %.0f MB, memory %.0f MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, OS.get_static_memory_usage() / 1e6],
		"ready to play after %.1f s" % (_loading_ms / 1000.0),
		"usual frame %.1f ms, slow frames %d" % [_usual_ms, _slow_count],
		"", "%-42s %7s %8s %8s %6s %6s %9s" % ["clip", "frames", "average", "worst", "slow", "late", "drawn in"]])
	for name: String in _clips:
		var r: Array = _clips[name]
		lines.append("%-42s %7d %8.2f %8.1f %6d %6d %9.1f" % [name, r[0], r[1] / r[0], r[2], r[3], r[4], r[5]])
	lines.append("")
	return "\n".join(lines + _slow) + "\n"
