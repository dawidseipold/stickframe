extends SceneTree
## Playtest (#234): every connection of the list, for both characters, plays the clips it should, starts
## smoothly from the pose on screen, and every clip and skill of the tables exists.

## The hips may not jump further than this between two ticks of a connection, in stick pixels, on top of
## the step the clip itself makes there.
const HIP_JUMP_MAX: float = 22.0

var _failures: int = 0


func _initialize() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for character: StringName in PTMoves.CHARACTERS:
		if not only.is_empty() and not only.has(String(character)):
			continue
		for clip_name in PTMoves.all_clips(character):
			_check(ResourceLoader.exists(PTMoves.path_of(character, clip_name)), "%s has the clip %s" % [character, clip_name])
		_play_all(character)
	print("test_playtest: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _play_all(character: StringName) -> void:
	var me := PTFighter.new(character)
	var other := PTFighter.new(&"red" if character == &"blue" else &"blue")
	me.opponent = other
	other.opponent = me
	root.add_child(me)
	root.add_child(other)
	other.can_die = false
	for group: Array in PTLinks.GROUPS:
		for entry: Array in group[1]:
			if PTLinks.fits(character, entry):
				_play(me, other, entry)
	me.free()
	other.free()


func _play(me: PTFighter, other: PTFighter, entry: Array) -> void:
	me.can_die = entry[0] == "Knocked out"
	var show := PTScript.new(me, entry)
	var last := Vector2.INF
	var jump: float = 0.0
	while not show.is_over():
		me.input.advance(show.next())
		other.input.advance(PTInput.none())
		me.advance()
		other.advance()
		me.show_tick()
		if last != Vector2.INF and me.link_tick < me.link_ticks:
			jump = maxf(jump, last.distance_to(me.hips_now()) - me.clip.step(me.tick).length())
		last = me.hips_now()
	show.stop()
	_check(show.came_true(), "%s: %s (played %s)" % [me.character, entry[0], show.seen])
	_check(jump <= HIP_JUMP_MAX, "%s: %s starts smoothly (hips jump %.1f)" % [me.character, entry[0], jump])


func _check(good: bool, what: String) -> void:
	if not good:
		_failures += 1
		printerr("  FAIL: " + what)
