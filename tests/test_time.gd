extends "res://tests/sf_test_suite.gd"
## Deterministic clock and random streams (#8).
## Run: godot --headless --path . --script res://tests/test_time.gd

## Uneven render deltas, as an editor preview would see them.
const JITTER_DELTAS: Array[float] = [0.016, 0.017, 0.033, 0.001, 0.05, 0.0167, 0.008, 0.1, 0.016]
## Golden values for base seed 1234, stream &"fire": its seed and first three randi(). Recorded
## with Godot 4.8-stable. If they change, old bakes would no longer reproduce.
const GOLDEN_FIRE_SEED: int = 1076870866619718171
const GOLDEN_FIRE: Array[int] = [1335092542, 2209855490, 2169251992]


func _initialize() -> void:
	_check_ticks_follow_frames()
	_check_hitstop()
	_check_pause()
	_check_advance_seconds()
	_check_clock_is_deterministic()
	_check_random_streams()
	_check_random_snapshot()
	_check_random_golden_values()
	finish()


func _check_ticks_follow_frames() -> void:
	var clock := SFClock.new()
	for i in 10:
		clock.advance_frame()
	expect(clock.tick_index == 10 and clock.frame_index == 10, "10 frames advance 10 ticks")
	expect(SFClock.seconds_to_ticks(1.0) == 60 and is_equal_approx(SFClock.ticks_to_seconds(30), 0.5), "60 ticks per second")


func _check_hitstop() -> void:
	var clock := SFClock.new()
	clock.advance_frame()
	clock.hitstop(5)
	var frozen: int = 0
	while not clock.advance_frame():
		frozen += 1
	expect(frozen == 5, "hitstop(5) freezes exactly 5 frames")
	clock.hitstop(8)
	clock.advance_frame()
	clock.advance_frame()
	clock.hitstop(3)
	expect(clock.hitstop_remaining == 6, "overlapping hitstop keeps the longer one")


func _check_pause() -> void:
	var clock := SFClock.new()
	clock.hitstop(3)
	clock.pause()
	for i in 10:
		clock.advance_frame()
	expect(clock.tick_index == 0 and clock.hitstop_remaining == 3, "pause stops ticks and freezes the hitstop timer")
	clock.resume()
	for i in 4:
		clock.advance_frame()
	expect(clock.tick_index == 1, "after resume the hitstop finishes, then ticks continue")
	clock.reset()
	expect(clock.tick_index == 0 and clock.frame_index == 0 and not clock.is_paused, "reset clears everything")


func _check_advance_seconds() -> void:
	var clock := SFClock.new()
	var ticks: int = 0
	for i in 600:
		ticks += clock.advance_seconds(1.0 / 144.0)
	expect(ticks == 250, "144 fps render for 600 frames gives 250 ticks (got %d)" % ticks)
	clock.reset()
	expect(clock.advance_seconds(10.0) == SFClock.TICKS_PER_SECOND, "a long stall is capped at one second of frames")


func _check_clock_is_deterministic() -> void:
	expect(_run_clock_script() == _run_clock_script(), "same inputs give the same tick trace")


func _run_clock_script() -> PackedInt32Array:
	var clock := SFClock.new()
	var trace := PackedInt32Array()
	for round_i in 20:
		for delta in JITTER_DELTAS:
			trace.append(clock.advance_seconds(delta))
		if round_i % 3 == 0:
			clock.hitstop(round_i % 7)
		if round_i == 10:
			clock.pause()
		if round_i == 12:
			clock.resume()
	trace.append(clock.tick_index)
	return trace


func _check_random_streams() -> void:
	var a := SFRandom.new(1234)
	var b := SFRandom.new(1234)
	for i in 50:
		b.stream(&"debris").randf()
	expect(_draw(a.stream(&"fire"), 10) == _draw(b.stream(&"fire"), 10), "drawing from one stream doesn't change another")
	var c := SFRandom.new(1235)
	expect(_draw(SFRandom.new(1234).stream(&"fire"), 10) != _draw(c.stream(&"fire"), 10), "different base seed, different numbers")
	expect(SFRandom.stream_seed(1234, &"fire") != SFRandom.stream_seed(1234, &"smoke"), "different streams have different seeds")


func _check_random_snapshot() -> void:
	var rnd := SFRandom.new(77)
	_draw(rnd.stream(&"fire"), 5)
	var saved: Dictionary[StringName, int] = rnd.snapshot()
	var first: PackedFloat64Array = _draw(rnd.stream(&"fire"), 5)
	_draw(rnd.stream(&"sparks"), 3)
	rnd.restore(saved)
	expect(_draw(rnd.stream(&"fire"), 5) == first, "restore rewinds a stream")
	expect(_draw(rnd.stream(&"sparks"), 3) == _draw(SFRandom.new(77).stream(&"sparks"), 3), "stream made after the snapshot starts over")


func _check_random_golden_values() -> void:
	expect(SFRandom.stream_seed(1234, &"fire") == GOLDEN_FIRE_SEED, "stream seed matches the recorded golden value")
	var rng: RandomNumberGenerator = SFRandom.new(1234).stream(&"fire")
	var got: Array[int] = [rng.randi(), rng.randi(), rng.randi()]
	expect(got == GOLDEN_FIRE, "random numbers match the recorded golden values")


func _draw(rng: RandomNumberGenerator, count: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i in count:
		out.append(rng.randf())
	return out
