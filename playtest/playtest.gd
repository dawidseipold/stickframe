extends Node
## The playtest (#234): blue and red on a small stage, played with the clips Dawid picked, to feel the
## animations and how they connect. Two players on one keyboard or pads, or a dummy; lists that play
## every connection and every clip; slow motion and stepping. Not part of the plugin.

const P1_START: float = -90.0
const P2_START: float = 90.0
const SPEEDS: PackedFloat32Array = [1.0, 0.5, 0.25, 0.1]
## Heights of the picture in stick pixels; the window shows them with whole pixels at 1080p.
const VIEWS: PackedInt32Array = [270, 360, 540, 720]
const VIEW_LABELS: PackedStringArray = ["near", "middle", "far", "whole", "by itself"]
const VIEW_AUTO: int = 4
const VIEW_ROOM: float = 170.0
## The part of a view the two may fill before the next one is taken.
const VIEW_FILL: float = 0.92
## Below this enlargement whole pixels would change the view too much.
const WHOLE_FROM: float = 1.75
## Window height the interface is drawn for; it grows with bigger windows.
const INTERFACE_HEIGHT: float = 720.0
const PAGES_AT_ONCE: int = 6
const CAMERA_LIFT: float = 0.30
## Ticks everything stands still when a strike lands. Skills have none: many hits in a row looked like lag.
const HITSTOP: Dictionary = {&"light": 4, &"heavy": 7}
const WIN_AFTER: int = 70
const AGAIN_AFTER: int = 330
## The speed test: name, what is pressed.
const TESTS: Array = [
	["standing", [["", 200]]],
	["skill 1", [["special", 2], ["", 200]]],
	["skill 2", [["right special", 2], ["", 200]]],
	["skill 3", [["down", 1], ["down special", 2], ["", 200]]],
	["skill 4", [["up", 1], ["up special", 2], ["", 200]]],
	["ult", [["special heavy", 2], ["", 600]]],
	["standing again", [["", 200]]],
]
const TEST_SKIP: int = 10
const PANEL_WIDTH: float = 380.0

const NO_PICTURES: String = "%d clips have no ready pictures, so they are drawn live and STUTTER.\nplaytest/baked/ is not in git: copy it here or make it, see playtest/README.md"
const WARNING_INK: Color = Color("#c4161c")
const INK: Color = Color("#2b2a29")
const PAPER: Color = Color(0.98, 0.975, 0.96, 0.94)

const HELP: String = """PLAYER 1          PLAYER 2             PAD
A D               ← →                  stick       walk, tap twice: run
W S               ↑ ↓                  stick       aim, crouch
Space             ,  or Num 0          X           jump, again in the air: second jump
F                 .  or Num 1          A           light attack (+ direction)
G                 /  or Num 2          Y           heavy attack (+ direction)
H                 '  or Num 3          B           skill 1, + ahead 2, + down 3, + up 4
H + G             ' + /                B + Y       ult
R                 ;  or Num 4          RB          block (+ direction)
T                 L  or Num 5          LB          dash, + back: dodge, + down: step back
E                 K  or Num 6          stick in    in the air: hold a wall or a ledge
Q                 O  or Num 7          Back        taunt

ON A LEDGE   direction: look   ·   jump: off   ·   up + jump: climb   ·   attack   ·   grab: let go
IN THE AIR   down: fast fall   ·   S + Space on a platform: down through it

Tab    lists: connections, clips, skills          1 2 3 4 5    next skill 1-4, ult (Shift: back)
F1     this help                                  F2           swap characters
F3     what the second one does                   F4           speed 1, 1/2, 1/4, 1/10
F6     zoom                                       F7           knock-outs on / off
P      pause      N    one tick                   Backspace    start again
F11    full screen                                F9           speed test (35 s)"""

var fighters: Array[PTFighter] = []
var inputs_pads: Array[int] = [-1, -1]
var dummy := PTDummy.new()
var script_running: PTScript
var speed_index: int = 0
var paused: bool = false
var knock_outs: bool = true

var _view := SubViewport.new()
var _screen := TextureRect.new()
var _camera := Camera2D.new()
var _stage := PTStage.new()
var _zoom: int = VIEW_AUTO
var _view_height: float = 360.0
var _due: float = 0.0
var _hitstop: int = 0
var _over_ticks: int = 0
var _step_once: bool = false
var _loop: bool = false
var _again: Array = []

## Clips being read on other threads: [task, box for the clip, part, laid out at once, what it is].
var _to_load: Array = []
var _loading := Label.new()
## Clips read without their pictures: those are drawn while playing, which stutters.
var _without_pictures: int = 0
var _warning := Label.new()
## Clips whose pages go to the graphics card next, those being laid out [task, clip], those in use.
var _to_send: Array[PTClip] = []
var _making: Array = []
var _held: Array[PTClip] = []
## Pages no longer used, dropped one a frame.
var _to_drop: Array = []
var _warm: Array[Sprite2D] = []
## Until everything is read and on the graphics card.
var _preparing: bool = true
var _perf := PTPerf.new()
var _test_step: int = -1
var _test_rows := PackedStringArray()
var _test_times := PackedFloat64Array()
var _test_vsync: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED
var _test_text := Label.new()
var _test_panel: PanelContainer
var _frame_ms: float = 16.0
var _names: Array[Label] = []
var _lines: Array[Label] = []
var _bars: Array[ColorRect] = []
var _poise_bars: Array[ColorRect] = []
var _status := Label.new()
var _help: PanelContainer
var _panel: PanelContainer
var _link_list := ItemList.new()
var _clip_list := ItemList.new()
var _skill_rows := VBoxContainer.new()
## [player, number of the skill] -> the label with its name.
var _skill_labels: Dictionary = {}
var _loop_box := CheckBox.new()


func _ready() -> void:
	get_window().title = "Stickframe playtest"
	if DisplayServer.get_name() != "headless":
		get_window().min_size = Vector2i(960, 540)
		get_window().size_changed.connect(_fit_interface)
		get_window().mode = Window.MODE_MAXIMIZED
		_fit_interface()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.disable_3d = true
	_view.snap_2d_transforms_to_pixel = true
	_view.size = Vector2i(640, 360)
	add_child(_view)
	_stage.position.y = 3.0
	_view.add_child(_stage)
	_view.add_child(_camera)
	_screen.texture = _view.get_texture()
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_build_interface()
	_build_warm()
	_read_clips()
	Input.joy_connection_changed.connect(func(_d: int, _c: bool) -> void: _share_pads())
	_share_pads()


## Reads every clip ahead, so no move waits for its pictures the first time. The moves and the first
## choices are laid out on pages at once, see _hold_picked for the others.
func _read_clips() -> void:
	for first: bool in [true, false]:
		for character: StringName in PTMoves.CHARACTERS:
			var parts: Dictionary = {}
			for slot: StringName in PTMoves.CHARACTERS[character].keys() + PTMoves.SKILL_SLOTS + [&"ult"]:
				var names: PackedStringArray = PTMoves.options(character, slot)
				for i in (mini(names.size(), 1) if first else names.size()):
					_read_clip(character, names[i], PTMoves.part_of(character, slot), first, parts)
					if slot == &"ult" and ResourceLoader.exists(PTMoves.path_of(character, names[i] + "_opponent")):
						_read_clip(character, names[i] + "_opponent", Vector2i(0, -1), first, parts)


func _read_clip(character: StringName, clip_name: String, part: Vector2i, first: bool, known: Dictionary) -> void:
	var key: String = "%s%s" % [clip_name, part]
	if known.has(key) or _to_load.any(func(l: Array) -> bool: return l[4] == [character, clip_name, part]):
		return
	known[key] = true
	var box: Array = [null]
	var task: int = WorkerThreadPool.add_task(func() -> void: _make_clip(box, character, clip_name, part, first))
	_to_load.append([task, box, part, first, [character, clip_name, part]])


func _make_clip(box: Array, character: StringName, clip_name: String, part: Vector2i, with_pages: bool) -> void:
	box[0] = PTClip.new(character, clip_name, part)
	if with_pages:
		box[0].make_pages()


## Puts pages of the clips in use on the graphics card: all before the start, one a frame while playing.
func _send_pages() -> void:
	var count: int = PAGES_AT_ONCE if _preparing else 1
	for i in _warm.size():
		_warm[i].texture = null
		if i >= count or _to_send.is_empty():
			continue
		var made: PTClip = _to_send[0]
		if not made.send_page():
			_to_send.pop_front()
		if not made.pages.is_empty():
			_warm[i].texture = made.pages[-1]


## Every new page is drawn once at once, one pixel of it, with the shaders the fighters use, so the
## graphics card has all of it at hand before the first real use.
func _build_warm() -> void:
	for i in PAGES_AT_ONCE:
		var sprite := Sprite2D.new()
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0, 0, 1, 1)
		if i % 2 == 0:
			sprite.material = PTFighter.leftover_material(&"blue")
		_camera.add_child(sprite)
		_warm.append(sprite)


## The picked skills and ult of both, and the ones before and after them in the list, keep their pictures
## on the graphics card, so the next choice is ready too.
func _hold_picked() -> void:
	var picked: Array[PTClip] = []
	for by: int in [0, 1, -1]:
		for f in fighters:
			for slot: StringName in f.options:
				var made: PTClip = PTClip.of(f.character, slot, f.options[slot] + by)
				if made != null and not made in picked:
					picked.append(made)
	for old in _held:
		if not old in picked and not old.is_making:
			_to_drop.append_array(old.free_pages())
			_to_send.erase(old)
	for made in picked:
		if made.places.is_empty() and not made.is_making:
			made.is_making = true
			_making.append([WorkerThreadPool.add_task(made.make_pages), made])
	_held = picked


func _take_made_pages() -> void:
	for m: Array in _making.duplicate():
		if WorkerThreadPool.is_task_completed(m[0]):
			WorkerThreadPool.wait_for_task_completion(m[0])
			_making.erase(m)
			m[1].is_making = false
			if m[1] in _held:
				_to_send.append(m[1])
			else:
				_to_drop.append_array(m[1].free_pages())


func _fit_interface() -> void:
	get_window().content_scale_factor = maxf(1.0, get_window().size.y / INTERFACE_HEIGHT)


## The first pad belongs to player 1, the second to player 2.
func _share_pads() -> void:
	var pads: Array[int] = Input.get_connected_joypads()
	inputs_pads = [pads[0] if pads.size() > 0 else -1, pads[1] if pads.size() > 1 else -1]


func _begin(first: StringName, second: StringName) -> void:
	for f in fighters:
		f.queue_free()
	fighters.clear()
	for character: StringName in [second, first]:
		var f := PTFighter.new(character)
		_view.add_child(f)
		f.struck.connect(_on_struck)
		fighters.push_front(f)
	fighters[0].opponent = fighters[1]
	fighters[1].opponent = fighters[0]
	_hold_picked()
	restart(true)
	_fill_lists()


func restart(entrances: bool) -> void:
	_stop_script()
	_over_ticks = 0
	_hitstop = 0
	fighters[0].place(Vector2(P1_START, 0.0), 1)
	fighters[1].place(Vector2(P2_START, 0.0), -1)
	if entrances:
		for f in fighters:
			f.perform(&"intro")
	_show_all()


# --- Time ----------------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	_take_read_clips()
	if _preparing:
		return
	if paused and not _step_once:
		return
	_due += 1.0 if _step_once else SPEEDS[speed_index]
	_step_once = false
	if _due < 1.0:
		return
	_due -= 1.0
	_tick()


func _take_read_clips() -> void:
	_take_made_pages()
	_send_pages()
	_to_drop.pop_back()
	if not fighters.is_empty():
		if _preparing:
			_loading.text = "Loading pictures, %d clips to go" % (_to_send.size() + _making.size())
			if _to_send.is_empty() and _making.is_empty():
				_preparing = false
				_loading.hide()
				_perf.loaded()
		return
	var waiting: Array = []
	for l: Array in _to_load:
		if WorkerThreadPool.is_task_completed(l[0]):
			WorkerThreadPool.wait_for_task_completion(l[0])
			PTClip.keep(l[1][0], l[2])
			# The ults' opponents are only a figure, which is quick enough to draw live.
			if l[1][0].baked.is_empty() and not l[1][0].name.ends_with("_opponent"):
				_without_pictures += 1
				_warning.text = NO_PICTURES % _without_pictures
				_warning.show()
			if l[3]:
				_to_send.append(l[1][0])
		else:
			waiting.append(l)
	_to_load = waiting
	if fighters.is_empty():
		_loading.text = "Loading, %d clips to go" % _to_load.size()
		if _to_load.is_empty():
			_begin(&"blue", &"red")


func _exit_tree() -> void:
	_perf.finish()
	for l: Array in _to_load + _making:
		WorkerThreadPool.wait_for_task_completion(l[0])


func _tick() -> void:
	var held: Array[PackedByteArray] = [PTInput.from_devices(0, inputs_pads[0]), PTInput.none()]
	if dummy.mode == PTDummy.Mode.PLAYER:
		held[1] = PTInput.from_devices(1, inputs_pads[1])
	elif script_running == null:
		held[1] = dummy.next(fighters[1], fighters[0])
	if script_running != null:
		if held[0].has(1) and _test_step < 0:
			# Taking over with the keys ends the list's show.
			_stop_script()
		elif script_running.is_over() and _test_step < 0:
			_script_over()
		if script_running != null:
			held = [script_running.next(), PTInput.none()]
	for i in 2:
		fighters[i].input.advance(held[i])
	if _hitstop > 0:
		_hitstop -= 1
		for f in fighters:
			f.input.hold_buffer()
		return
	for f in fighters:
		f.can_die = knock_outs or script_running != null
	for f in fighters:
		f.advance()
	_part_bodies()
	_show_all()
	_follow_round()


func _show_all() -> void:
	for f in fighters:
		f.show_tick()
	if paused or speed_index > 0:
		# Looked at tick by tick: show this tick, not the one before.
		for f in fighters:
			f.settle_picture()
	_move_camera()
	_write_status()


## Two standing bodies don't stay inside each other.
func _part_bodies() -> void:
	var gap: float = fighters[1].body.x - fighters[0].body.x
	if absf(gap) > 10.0 or absf(fighters[1].body.y - fighters[0].body.y) > 20.0:
		return
	for f in fighters:
		if f.state in [&"idle", &"guard"]:
			f.nudge(-1.0 if (f == fighters[0]) == (gap >= 0.0) else 1.0)


func _follow_round() -> void:
	if script_running != null:
		return
	var loser: PTFighter = null
	for f in fighters:
		if f.state == &"ko":
			loser = f
	if loser == null:
		_over_ticks = 0
		return
	_over_ticks += 1
	if _over_ticks >= WIN_AFTER and loser.opponent.state in [&"idle", &"guard", &"walk", &"run", &"tired"]:
		loser.opponent.perform(&"victory")
	if _over_ticks > AGAIN_AFTER:
		restart(true)


func _on_struck(_by: PTFighter, slot: StringName, _impact: int) -> void:
	if String(slot).contains("skill"):
		return
	_hitstop = HITSTOP[&"light"] if String(slot).contains("light") else HITSTOP[&"heavy"]


# --- Picture ---------------------------------------------------------------------------------------------

func _move_camera() -> void:
	var a: Vector2 = fighters[0].hips_now()
	var b: Vector2 = fighters[1].hips_now()
	var alone: bool = script_running != null
	var middle: Vector2 = a if alone else (a + b) * 0.5
	var height: float = VIEWS[1] if _zoom == VIEW_AUTO else VIEWS[_zoom]
	var aspect: float = _screen.size.x / maxf(_screen.size.y, 1.0)
	if _zoom == VIEW_AUTO and not alone:
		var need: float = maxf((absf(a.x - b.x) + VIEW_ROOM) / aspect, absf(a.y - b.y) + VIEW_ROOM)
		height = VIEWS[VIEWS.size() - 1]
		for i in range(VIEWS.size() - 2, -1, -1):
			if need < VIEWS[i] * VIEW_FILL:
				height = VIEWS[i]
	elif _zoom == VIEW_AUTO:
		height = VIEWS[0]
	_view_height = move_toward(_view_height, _whole_pixels(height), 6.0)
	_view.size = Vector2i(roundi(_view_height * aspect / 2.0) * 2, roundi(_view_height / 2.0) * 2)
	var target := Vector2(middle.x, minf(middle.y + 20.0 - _view_height * (0.5 - CAMERA_LIFT) + 10.0, -_view_height * 0.5 + _view_height * CAMERA_LIFT * 0.7))
	if _panel.visible:
		target.x -= PANEL_WIDTH * 0.5 * _view_height / maxf(_screen.size.y, 1.0)
	var to: Vector2 = _camera.position.lerp(target, 0.16)
	if _camera.position.distance_to(target) > 700.0:
		to = target
	_camera.position = to


## The height nearest to [param height] at which one drawn pixel is a whole number of screen pixels.
func _whole_pixels(height: float) -> float:
	var screen: float = get_window().size.y
	var times: float = roundf(screen / height)
	return height if times < 2.0 or screen / height < WHOLE_FROM else screen / times


func _write_status() -> void:
	for i in 2:
		var f: PTFighter = fighters[i]
		_names[i].text = "%s%s" % [String(f.character).to_upper(), "" if i == 0 else "  (%s)" % PTDummy.LABELS[dummy.mode]]
		_names[i].add_theme_color_override(&"font_color", PTMoves.COLORS[f.character].darkened(0.25))
		var line: String = "%s   %s   %d / %d" % [f.slot, f.clip.name, f.tick + 1, f.clip.length]
		if f.link_tick < f.link_ticks:
			line += "\nconnection %d / %d" % [f.link_tick + 1, f.link_ticks]
		_lines[i].text = line
		_bars[i].size.x = 300.0 * maxf(f.hp, 0.0) / PTFighter.HP_MAX
		_poise_bars[i].size.x = 300.0 * maxf(f.poise, 0.0) / PTFighter.POISE_MAX
		_bars[i].color = PTMoves.COLORS[f.character]
	var parts := PackedStringArray(["Tab lists", "F1 help", "%d FPS" % roundi(1000.0 / maxf(_frame_ms, 0.01))])
	if _test_step >= 0:
		parts.append("SPEED TEST, hands off the keys")
	if _zoom != VIEW_AUTO:
		parts.append("zoom: " + VIEW_LABELS[_zoom])
	if speed_index > 0:
		parts.append("speed %s" % ["1", "1/2", "1/4", "1/10"][speed_index])
	if paused:
		parts.append("PAUSED, N: one tick")
	if not knock_outs:
		parts.append("no knock-outs")
	if not fighters[0].clip.is_baked(fighters[0].facing < 0) and not fighters[0].clip.is_baked(false):
		parts.append("this clip has no ready pictures")
	if script_running != null:
		parts.append("showing: " + String(script_running.entry[0]))
	_status.text = "     ".join(parts)


# --- Keys --------------------------------------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		PTInput.note_tap(event.physical_keycode)
	if not event is InputEventKey or not event.pressed or event.echo and event.keycode != KEY_N or _preparing:
		return
	match event.physical_keycode:
		KEY_TAB:
			_panel.visible = not _panel.visible
		KEY_F1:
			_help.visible = not _help.visible
		KEY_F2:
			_begin(fighters[1].character, fighters[0].character)
		KEY_F3:
			dummy.mode = ((dummy.mode + 1) % PTDummy.Mode.size()) as PTDummy.Mode
		KEY_F4:
			speed_index = (speed_index + 1) % SPEEDS.size()
		KEY_F6:
			_zoom = (_zoom + 1) % VIEW_LABELS.size()
		KEY_F7:
			knock_outs = not knock_outs
		KEY_F9:
			if _test_panel.visible:
				_test_panel.hide()
			else:
				_start_speed_test()
		KEY_F11:
			var full: bool = get_window().mode == Window.MODE_FULLSCREEN
			get_window().mode = Window.MODE_MAXIMIZED if full else Window.MODE_FULLSCREEN
		KEY_P, KEY_ESCAPE:
			paused = not paused
		KEY_N:
			paused = true
			_step_once = true
		KEY_BACKSPACE:
			restart(false)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			_change_skill(0, event.physical_keycode - KEY_1, -1 if event.shift_pressed else 1)
	_write_status()


func _change_skill(player: int, index: int, by: int) -> void:
	var slot: StringName = (PTMoves.SKILL_SLOTS + ([&"ult"] as Array[StringName]))[index]
	var count: int = PTMoves.options(fighters[player].character, slot).size()
	if count == 0:
		return
	fighters[player].options[slot] = posmod(fighters[player].options[slot] + by, count)
	_hold_picked()
	_name_skill(player, index)


# --- Speed test ---------------------------------------------------------------------------------------------

## Measures real frames on this computer: standing, then every picked skill and the ult, with the screen's
## limit off, and shows them side by side. If a skill takes as long as standing still, its effects cost nothing
## that could be seen.
func _start_speed_test() -> void:
	if _test_step >= 0:
		return
	_test_rows = PackedStringArray(["SPEED TEST: %s, %s" % [RenderingServer.get_video_adapter_name(), get_window().size],
		"%-26s %9s %9s %9s %9s" % ["", "frames/s", "average", "slowest 1%", "slowest"]])
	_test_vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	paused = false
	speed_index = 0
	_test_step = 0
	_next_test()


func _next_test() -> void:
	_test_times.clear()
	_stop_script()
	if _test_step >= TESTS.size():
		_test_step = -1
		DisplayServer.window_set_vsync_mode(_test_vsync)
		_test_rows.append("")
		var refresh: float = DisplayServer.screen_get_refresh_rate()
		if refresh > 0.0:
			_test_rows.append("Your screen shows a new picture every %.1f ms." % (1000.0 / refresh))
		_test_rows.append("F9 closes this.")
		_test_text.text = "\n".join(_test_rows)
		_test_panel.show()
		print(_test_text.text)
		restart(false)
		return
	script_running = PTScript.new(fighters[0], [TESTS[_test_step][0], "near", TESTS[_test_step][1], []])


func _process(delta: float) -> void:
	_frame_ms = lerpf(_frame_ms, delta * 1000.0, 0.05)
	if not _preparing and not paused:
		_perf.add(delta * 1000.0, fighters, "pages to send %d, being laid out %d" % [_to_send.size(), _making.size()])
	if _test_step < 0:
		return
	_test_times.append(delta * 1000.0)
	if script_running != null and not script_running.is_over():
		return
	# The first frames still belong to the change of scene.
	var times: PackedFloat64Array = _test_times.slice(mini(TEST_SKIP, _test_times.size() - 1))
	var total: float = 0.0
	for t in times:
		total += t
	times.sort()
	var average: float = total / times.size()
	_test_rows.append("%-26s %9d %6.2f ms %7.2f ms %6.2f ms" % [TESTS[_test_step][0], roundi(1000.0 / average), average,
		times[int(times.size() * 0.99)], times[-1]])
	_test_step += 1
	_next_test()


# --- Lists ---------------------------------------------------------------------------------------------------

func _play_link(entry: Array) -> void:
	_stop_script()
	_again = entry
	paused = false
	_hitstop = 0
	script_running = PTScript.new(fighters[0], entry)


func _script_over() -> void:
	_stop_script()
	if _loop and not _again.is_empty():
		script_running = PTScript.new(fighters[0], _again)
	else:
		restart(false)


func _stop_script() -> void:
	if script_running != null:
		script_running.stop()
	script_running = null


func _fill_lists() -> void:
	var me: StringName = fighters[0].character
	_link_list.clear()
	for group: Array in PTLinks.GROUPS:
		_heading(_link_list, group[0])
		for entry: Array in group[1]:
			if PTLinks.fits(me, entry):
				_link_list.set_item_metadata(_link_list.add_item("   " + entry[0]), entry)
	_clip_list.clear()
	_heading(_clip_list, "%s: every clip in the game" % String(me).to_upper())
	for slot: StringName in PTMoves.CHARACTERS[me]:
		_clip_list.set_item_metadata(_clip_list.add_item("   %s   (%s)" % [String(slot).replace("_", " "), PTMoves.options(me, slot)[0]]), slot)
	_fill_skills()


func _heading(list: ItemList, text: String) -> void:
	var i: int = list.add_item(text.to_upper(), null, false)
	list.set_item_custom_fg_color(i, Color(INK, 0.6))


func _fill_skills() -> void:
	for child in _skill_rows.get_children():
		child.queue_free()
	_skill_labels.clear()
	for player in 2:
		var f: PTFighter = fighters[player]
		var title := Label.new()
		title.text = "%s (player %d)" % [String(f.character).to_upper(), player + 1]
		_skill_rows.add_child(title)
		var slots: Array[StringName] = PTMoves.SKILL_SLOTS + ([&"ult"] as Array[StringName])
		for i in slots.size():
			var names: PackedStringArray = PTMoves.options(f.character, slots[i])
			if names.is_empty():
				continue
			var row := HBoxContainer.new()
			for by: int in [-1, 1]:
				var b := _button("<" if by < 0 else ">", _change_skill.bind(player, i, by))
				row.add_child(b)
			var play_it := _button("play", func() -> void: _stop_script(); f.perform(slots[i]))
			row.add_child(play_it)
			var label := Label.new()
			_skill_labels[[player, i]] = label
			_name_skill(player, i)
			label.clip_text = true
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.add_theme_font_size_override(&"font_size", 13)
			row.add_child(label)
			_skill_rows.add_child(row)
		if PTMoves.SKILL_PREFIXES[f.character].is_empty():
			var note := Label.new()
			note.text = "Red's new skills and ult are not made yet:\nhis old v44 skills stand in."
			note.add_theme_font_size_override(&"font_size", 13)
			_skill_rows.add_child(note)


func _name_skill(player: int, index: int) -> void:
	var f: PTFighter = fighters[player]
	var slot: StringName = (PTMoves.SKILL_SLOTS + ([&"ult"] as Array[StringName]))[index]
	var names: PackedStringArray = PTMoves.options(f.character, slot)
	_skill_labels[[player, index]].text = "%s  %d/%d  %s" % [["H", "H+ahead", "H+down", "H+up", "H+G"][index],
		f.options[slot] + 1, names.size(), names[f.options[slot]]]


# --- Building the interface -----------------------------------------------------------------------------------

func _build_interface() -> void:
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = _theme()
	add_child(ui)
	for i in 2:
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_preset(Control.PRESET_TOP_LEFT if i == 0 else Control.PRESET_TOP_RIGHT)
		box.position = Vector2(20, 14) if i == 0 else Vector2(-320, 14)
		ui.add_child(box)
		var back := ColorRect.new()
		back.color = Color(INK, 0.18)
		back.position.y = 26
		back.size = Vector2(300, 14)
		box.add_child(back)
		var bar := ColorRect.new()
		bar.position.y = 26
		bar.size = Vector2(300, 9)
		box.add_child(bar)
		var poise := ColorRect.new()
		poise.color = INK
		poise.position.y = 36
		poise.size = Vector2(300, 4)
		box.add_child(poise)
		var title := Label.new()
		box.add_child(title)
		var line := Label.new()
		line.position.y = 44
		line.add_theme_font_size_override(&"font_size", 13)
		box.add_child(line)
		_bars.append(bar)
		_poise_bars.append(poise)
		_names.append(title)
		_lines.append(line)
	_status.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_status.position = Vector2(20, -34)
	ui.add_child(_status)
	_loading.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_loading.position = Vector2(20, -34)
	_loading.text = "Loading"
	ui.add_child(_loading)
	_warning.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_warning.position = Vector2(20, -90)
	_warning.add_theme_color_override(&"font_color", WARNING_INK)
	_warning.hide()
	ui.add_child(_warning)
	_build_panel(ui)
	var help_text := Label.new()
	help_text.text = HELP
	_help = _text_panel(help_text)
	ui.add_child(_help)
	_test_panel = _text_panel(_test_text)
	_test_panel.hide()
	ui.add_child(_test_panel)


func _text_panel(text: Label) -> PanelContainer:
	var panel := PanelContainer.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "monospace"])
	text.add_theme_font_override(&"font", mono)
	text.add_theme_font_size_override(&"font_size", 14)
	panel.add_child(text)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	return panel


func _build_panel(ui: Control) -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_panel.offset_left = 12
	_panel.offset_top = 92
	_panel.offset_right = 12 + PANEL_WIDTH
	_panel.offset_bottom = -48
	_panel.hide()
	ui.add_child(_panel)
	var tabs := TabContainer.new()
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	_panel.add_child(tabs)
	var links := VBoxContainer.new()
	links.name = "Connections"
	tabs.add_child(links)
	_loop_box.text = "again and again"
	_loop_box.focus_mode = Control.FOCUS_NONE
	_loop_box.toggled.connect(func(on: bool) -> void: _loop = on)
	links.add_child(_loop_box)
	links.add_child(_link_list)
	_clip_list.name = "Clips"
	tabs.add_child(_clip_list)
	var scroll := ScrollContainer.new()
	scroll.name = "Skills"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_skill_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_skill_rows)
	tabs.add_child(scroll)
	for list: ItemList in [_link_list, _clip_list]:
		list.focus_mode = Control.FOCUS_NONE
		list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.add_theme_font_size_override(&"font_size", 14)
	_link_list.item_clicked.connect(func(i: int, _at: Vector2, _b: int) -> void: _on_picked(_link_list, i))
	_clip_list.item_clicked.connect(func(i: int, _at: Vector2, _b: int) -> void: _on_picked(_clip_list, i))


func _on_picked(list: ItemList, index: int) -> void:
	var what: Variant = list.get_item_metadata(index)
	if what is Array:
		_play_link(what)
	elif what is StringName:
		_stop_script()
		paused = false
		fighters[0].place(Vector2(P1_START, 0.0), 1)
		fighters[0].perform(what)


func _button(text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(pressed)
	return b


func _theme() -> Theme:
	var t := Theme.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(12)
	paper.border_color = Color(INK, 0.25)
	paper.set_border_width_all(1)
	t.set_stylebox(&"panel", &"PanelContainer", paper)
	var clear := StyleBoxEmpty.new()
	t.set_stylebox(&"panel", &"TabContainer", clear)
	t.set_stylebox(&"panel", &"ItemList", clear)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(INK, 0.08)
	for state: StringName in [&"hovered", &"selected", &"selected_focus", &"hovered_selected", &"hovered_selected_focus"]:
		t.set_stylebox(state, &"ItemList", hover)
	for kind: StringName in [&"Label", &"CheckBox", &"ItemList"]:
		t.set_color(&"font_color", kind, INK)
	# Readable over the dark walls too.
	t.set_color(&"font_outline_color", &"Label", Color(PAPER, 1.0))
	t.set_constant(&"outline_size", &"Label", 5)
	for state: StringName in [&"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_selected_color", &"font_hovered_color", &"font_hovered_selected_color"]:
		t.set_color(state, &"CheckBox", INK)
		t.set_color(state, &"ItemList", INK)
	return t
