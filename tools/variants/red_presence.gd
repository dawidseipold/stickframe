extends RefCounted
## Red showing who he is (#43): his entrance, his victory, his taunts and his stance. Taunts 1-5 are the v44 clips aura,
## aura1-aura4 and stance no. 1 is v44's idle, the new ones follow; v44 had no entrance and no victory. Fire is his, so it
## goes off round him. Entrances and taunts end in the stance, victories stay in their last pose. The free arm hangs or acts,
## it never rests on the blade; the back is never hollow. Both sides. Key format: variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Red := preload("res://tools/variants/figure_red.gd")
const Stance := preload("res://tools/variants/blue_stance.gd")

const LICK: float = 0.6
## Out of the picture.
const SKY: float = 300.0
## The sword across the neck in one hand, the other arm hanging, as in the picked walk.
const ON_NECK: Dictionary = {"r": [8, 4], "a": 172, "l": [-4, -18]}
## Upright, the sword on the shoulder in one hand, the other arm hanging.
const PROUD: Dictionary = {"h": 27, "lean": 0, "bow": -2, "head": 26, "r": [9, -9], "a": 118, "l": [-3, -19]}
## The sword stuck deep in the ground (Dawid 2026-12-26: deeper): how high the holding point is then, its angle, and the tilt
## that shortens the blade by what is in the ground.
const STUCK_HAND: float = 23.0
const DEEP: float = 44.0
const STUCK: float = -90.0
const BREATH: int = 30


static func clips() -> Array[Dictionary]:
	return Red.both_sides(_intros() + _victories() + _taunts() + _stances())


static func _feet(x: float, front: float, back: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix({"x": x, "f": [x + front, 0], "b": [x - back, 0]}, more)


static func _intro(id: String, notes: String, start: Dictionary, phases: Array, x: float, effects: Array = []) -> Dictionary:
	return Red.seq(id, notes, phases, {"start": Kit.mix(Red.IDLE, start), "home": Red.IDLE, "back": 14, "end_x": x, "effects": effects, "fire": LICK, "trail": false, "tail": true, "end_hold": 10})


static func _taunt(id: String, notes: String, phases: Array, effects: Array = []) -> Dictionary:
	return Red.seq(id, notes, phases, {"start": Red.IDLE, "home": Red.IDLE, "back": 12, "effects": effects, "fire": LICK, "trail": false})


## Ends in the last pose of [param phases], breathing in it twice.
static func _victory(id: String, notes: String, phases: Array, effects: Array = []) -> Dictionary:
	var h: float = Red.last(phases, "h", 27.0)
	var head: float = Red.last(phases, "head", 30.0)
	var breath: Array = [[BREATH, {"h": h - 0.8, "head": head + 4.0}], [BREATH, {"h": h, "head": head}]]
	var spec: Dictionary = Red.seq(id, notes, phases + breath + breath, {"start": Red.IDLE, "back": false, "effects": effects, "fire": LICK, "trail": false})
	spec["end_hold"] = 6
	return spec


## The fire on the blade starts at [param at] only (he comes from out of the picture before).
static func _lit_from(at: int, spec: Dictionary) -> Dictionary:
	spec["effects"][0]["f"] = at
	spec["effects"][0]["len"] -= at
	return spec


static func _intros() -> Array[Dictionary]:
	var step := func(x: float, other: bool, more: Dictionary) -> Dictionary:
		var feet: Dictionary = {"f": [x + 13, 0], "ba": [-12, 18]} if not other else {"b": [x + 10, 0], "fa": [-9, 19]}
		return Kit.mix(Kit.mix({"x": x, "h": 25}, feet), more)
	var drag: Dictionary = {"lean": 16, "bow": -5, "head": 28, "r": [-13, -12], "a": 212, "l": [6, -18]}
	return [
		_intro("intro_01_meteor", "Meteor: out of the sky like a burning stone, the ground blows up, and he gets up out of the crater slowly.", {"h": SKY, "x": -60, "lean": 60, "bow": -6, "head": 20, "fa": [13, 8], "ba": [9, 11], "r": [-6, 12], "a": 150, "l": [4, 4]}, [
			[12, {}], [5, {"x": 0, "h": 22, "lean": 48}, "lin"], [1, _feet(2, 15, 18, {"h": 10, "lean": 58, "bow": -6, "head": 24, "r": [14, -2], "a": -30, "L": [16, 1]}), "lin", "impact"], [26, {"h": 9.5, "head": 28}],
			[14, {"h": 20, "lean": 34, "head": 34, "r": [8, -9], "a": -60, "l": [4, -18]}], [8, {"h": 26, "lean": 8, "head": 24, "r": [-2, 8], "a": -210}, "in"]], 2,
			[Red.burst(17, 2.2, 5, [6, 14]), Red.flames(20, 30, 1.0, 2), Red.flames(20, -40, 0.9, 4), Red.pillar(19, 4, 1.2, 3)]),
		_lit_from(23, _intro("intro_02_ze_slupa", "Out of the pillar: a column of fire stands up, burns, and he walks out of it with the sword on his neck.", {"x": -6, "h": SKY, "lean": 6, "fa": [8, 25], "ba": [-8, 25]}, [
			[14, {}], [1, _feet(-6, 8, 8, Kit.mix(ON_NECK, {"h": 26, "lean": 8, "bow": -3, "head": 34})), "lin"], [14, {"head": 36}],
			[9, step.call(8, false, {"lean": 12, "head": 28, "l": [-9, -15]})], [9, step.call(22, true, {"l": [7, -17]})], [9, step.call(36, false, {"l": [-9, -15]})], [8, _feet(44, 8, 7, {"h": 26, "lean": 4, "head": 24, "l": [-3, -18]}), "out"], [8, {}]], 44,
			[Red.pillar(4, -4, 1.3, 2), Red.pillar(10, -6, 1.7, 5), Red.burst(12, 1.0, 3, [-6, 12]), Red.flames(20, -30, 0.7, 4)])),
		_intro("intro_03_ciagnie", "Drag: he comes in dragging the point behind him, it leaves a burning line, and throws the sword up onto his shoulder.", _feet(-90, 8, 7, Kit.mix(drag, {"h": 25})), [
			[9, step.call(-74, false, {"l": [-6, -17]})], [9, step.call(-56, true, {"l": [8, -16]})], [9, step.call(-38, false, {"l": [-6, -17]})], [9, step.call(-20, true, {"l": [8, -16]})], [8, _feet(-6, 12, 9, {"h": 22, "lean": 30, "head": 26, "l": [-8, -12]}), "out"],
			[4, {"x": 0, "h": 27, "lean": -4, "bow": -3, "r": [6, 16], "a": 92, "l": [-8, -12]}, "snap"], [3, {"r": [8, -6], "a": 124, "h": 24, "lean": 6}, "in", "impact"], [8, {"h": 25}]], 0.0,
			[Red.flames(8, -106, 0.6, 2), Red.flames(17, -88, 0.6, 3), Red.flames(26, -70, 0.65, 5), Red.flames(35, -52, 0.7, 2), Red.slash(44, 6, 4, 1.1), Red.burst(50, 0.7, 3, [-14, 40])]),
		_intro("intro_04_wyrywa", "The sword first: it falls out of the sky burning and sticks in the ground; he lands behind it and tears it out.", {"x": -16, "h": SKY, "lean": 20, "bow": -5, "head": 24, "fa": [11, 14], "ba": [2, 18], "l": [-10, 4], "r": [10, 4], "W": [14, SKY], "stuck": STUCK, "tilt": DEEP}, [
			[8, {}], [4, {"W": [14, STUCK_HAND]}, "lin", "impact"], [14, {}], [5, {"h": 24}, "in"], [2, _feet(-14, 15, 14, {"h": 13, "lean": 44, "bow": -6, "head": 26, "r": [8, -14], "l": [-6, -14]}), "out", "land"], [9, {"h": 14}],
			[9, _feet(-8, 12, 12, {"h": 24, "lean": 20, "bow": -4, "head": 22, "R": [22, STUCK_HAND], "l": [-5, -17]})], [6, {"h": 21, "lean": 28, "x": -10}], [1, {"hold": true, "a": 270}],
			[4, {"x": -6, "h": 28, "lean": -8, "bow": -2, "r": [10, 15], "a": 440, "tilt": 0, "l": [-12, -6]}, "snap"], [12, {"h": 27.5}]], 0.0,
			[Red.burst(12, 1.4, 5, [14, 6]), Red.flames(14, 26, 0.7, 2), Red.burst(59, 0.8, 3, [16, 8]), Red.slash(59, 6, 4, 1.2), Red.pillar(62, 14, 1.0, 4)]),
		_intro("intro_05_salto", "Wheel: over his head out of the dark, he and the sword one burning wheel, and he hits the ground with it.", {"x": -150, "h": 70, "lean": 40, "bow": -5.5, "head": 26, "flip": 0, "r": [4, 12], "a": 110, "l": [3, 11], "fa": [13, 8], "ba": [9, 11]}, [
			[7, {"x": -84, "h": 104, "flip": 260}, "lin"], [7, {"x": -28, "h": 66, "flip": 560}, "lin"], [4, {"x": -4, "h": 24, "flip": 720, "lean": 40, "r": [17, 0], "a": 710, "l": [15, 0], "fa": [13, 19], "ba": [-8, 20]}, "lin"], [1, _feet(0, 15, 18, {"h": 13, "lean": 54, "bow": -6, "head": 24, "r": [15, -5], "a": 686, "l": [13, -6]}), "lin", "impact"], [18, {"h": 12.5}],
			[6, {"h": 24, "lean": 14, "bow": -4, "r": [0, 8], "a": 850, "l": [6, -12]}, "in"]], 0.0, [Red.slash(1, 18, 6, 1.5), Red.burst(18, 1.6, 5, [44, 6]), Red.flames(20, 56, 1.0, 2)]),
		_intro("intro_06_smuga", "Streak: a line of fire shoots across the ground, and he stands at the end of it with his back half turned, looking over.", {"x": -190, "h": 20, "lean": 78, "bow": -2, "head": 12, "r": [-18, -2], "a": 181, "l": [-18, 2], "fa": [25, 9], "ba": [-26, 5]}, [
			[10, {}], [5, {"x": -12}, "snap"], [3, _feet(4, 17, 19, {"h": 15, "lean": 34, "bow": -6, "head": 28, "r": [-16, -5], "a": 190, "l": [12, -4]}), "out", "land"], [14, {"x": 0, "h": 15}], [8, {"h": 26, "lean": 4, "bow": -3, "r": [-4, 8], "a": 150, "l": [-2, -18]}, "io"]], 0.0,
			[Red.burst(10, 1.0, 4, [-180, 12]), {"k": "blaze_lance", "f": 11, "len": 8, "angle": 0, "size": 2.0, "spot": [-170, 18]}, Red.flames(16, -70, 0.9, 2), Red.flames(18, -30, 0.8, 3)]),
	]


static func _victories() -> Array[Dictionary]:
	return [
		_victory("victory_01_odchodzi", "Walks off: the sword onto the neck, he turns his back and walks, it blows up behind him, he does not look.", [
			[8, Kit.mix(ON_NECK, {"h": 26, "lean": 4, "head": 24, "yaw": 0})], [12, _feet(-2, 8, 8, {"yaw": 180, "lean": 6, "bow": -3, "head": 26})],
			[10, {"x": -14, "h": 25, "lean": 10, "f": [-26, 0], "ba": [-10, 18], "l": [-8, -15]}], [10, {"x": -28, "b": [-39, 0], "fa": [-9, 19], "l": [7, -16]}], [10, {"x": -42, "f": [-54, 0], "ba": [-10, 18], "l": [-8, -15]}], [10, _feet(-52, 8, 8, {"h": 26, "lean": 5, "head": 30, "l": [-3, -18]}), "out"]],
			[Red.burst(42, 2.3, 5, [60, 24]), Red.pillar(44, 60, 1.6, 3), Red.flames(48, 30, 0.9, 2)]),
		_victory("victory_02_w_niebo", "To the sky: he winds up low and throws the sword straight up over his head, a column of fire goes up with it.", [
			[8, {"h": 16, "lean": 44, "bow": -6, "head": 24, "r": [-14, -9], "a": 202, "l": [10, -12], "f": [12, 0], "b": [-13, 0]}, "out"], [4, {"h": 28, "lean": -4, "bow": -1, "head": -6, "r": [6, 19], "a": 446, "l": [-10, -12], "f": [10, 0], "b": [-9, 0]}, "snap", "impact"], [20, {"head": -4}],
			[14, {"h": 26.5, "lean": 2, "bow": -3, "head": 24, "r": [6, 17], "a": 450, "l": [-3, -18]}]],
			[Red.slash(8, 7, 4, 1.4), Red.pillar(11, 6, 2.0, 3), Red.pillar(18, 6, 1.8, 5), Red.pillar(25, 6, 1.6, 2), Red.flames(13, 24, 0.9, 2), Red.flames(13, -46, 0.9, 4)]),
		_victory("victory_03_oparty", "Leaning: the sword into the ground, the ground cracks with fire, he leans his elbow on the handle and looks down at the other one.", [
			[7, {"h": 28, "lean": -6, "bow": -2, "head": 14, "r": [10, 17], "a": 90, "l": [6, 16]}, "out"], [3, {"x": 1, "h": 20, "lean": 34, "bow": -6, "head": 24, "R": [17, STUCK_HAND], "a": -90, "tilt": DEEP, "L": [14, 26], "f": [10, 0], "b": [-13, 0]}, "snap", "impact"], [12, {"h": 19}],
			[14, {"x": 4, "h": 25, "lean": 22, "bow": -4, "head": 34, "R": [13, STUCK_HAND], "l": [-5, -18], "f": [16, 0], "b": [2, 0]}]],
			[Red.burst(10, 1.5, 5, [18, 5]), Red.flames(12, 30, 0.9, 2), Red.flames(12, -26, 0.8, 4), Red.pillar(16, 40, 0.9, 3)]),
		_victory("victory_04_podrzut", "Toss: he throws the sword spinning over his head, does not look, and catches it straight onto his shoulder.", [
			[6, {"h": 17, "lean": 24, "bow": -5, "head": 22, "r": [12, -10], "a": 60, "l": [-6, -14], "f": [10, 0], "b": [-10, 0]}, "out"], [3, {"h": 28, "lean": -4, "bow": -2, "head": -12, "r": [9, 17], "a": 90}, "snap"], [1, {"W": [9, 60], "stuck": 100}],
			[12, {"h": 27, "lean": 0, "head": 24, "r": [4, -17], "l": [-3, -19], "W": [12, 128], "stuck": 820}, "out"], [12, {"head": 28, "r": [9, -4], "W": [9, 44], "stuck": 1550}, "in"], [1, {"hold": true, "a": 1558}], [2, {"h": 24, "lean": 6, "bow": -4, "r": [9, -10]}, "out", "impact"], [10, Kit.mix(PROUD, {"a": 1558, "head": 32})]],
			[Red.burst(9, 0.6, 3, [10, 62]), Red.slash(10, 12, 6, 1.1), Red.slash(23, 11, 4, 1.1), Red.burst(35, 1.0, 5, [-4, 48])]),
		_victory("victory_05_krag", "Ring: twice round with the sword at full stretch, a ring of fire stands round him, and he stands in it with his head down.", [
			[6, {"h": 17, "lean": 34, "bow": -5, "head": 22, "yaw": -50, "r": [-15, -6], "a": 186, "l": Red.FREE_HAND, "f": [11, 0], "b": [-12, 0]}, "out"], [5, {"h": 19, "lean": 24, "yaw": 220, "r": [-18, -2], "a": 180, "f": [4, 0], "ba": [-9, 14]}, "lin"], [6, {"yaw": 580, "a": 178}, "lin"], [4, _feet(0, 13, 15, {"h": 16, "lean": 34, "yaw": 720, "r": [-16, -6], "a": 188, "l": [11, -8]}), "out", "impact"], [10, {}],
			[14, {"h": 26, "lean": 6, "bow": -4, "head": 42, "r": [-6, -16], "a": 226, "l": [4, -19], "f": [9, 0], "b": [-8, 0]}]],
			[Red.slash(6, 14, 3, 1.7), Red.pillar(18, 46, 1.3, 2), Red.pillar(18, -46, 1.3, 4), Red.flames(20, 20, 1.0, 3), Red.flames(20, -60, 1.0, 5), Red.pillar(28, 46, 1.1, 5), Red.pillar(28, -46, 1.1, 3)]),
		_victory("victory_06_siada", "Sits down: the sword goes into the ground behind him, he drops down against the blade, one arm on his knee, and has time.", [
			[6, {"h": 28, "lean": -4, "bow": -3, "head": 18, "r": [-2, 17], "a": 130, "l": [-3, -18]}, "out"], [4, {"x": 2, "h": 22, "lean": -2, "bow": -4, "head": 26, "R": [-14, STUCK_HAND], "a": 268, "tilt": DEEP, "l": [8, -14], "f": [11, 0], "b": [-4, 0]}, "snap", "impact"], [5, {}], [1, {"W": [-12, STUCK_HAND], "stuck": 268, "tilt": DEEP}],
			[10, {"x": -3, "h": 5, "lean": -14, "bow": -4, "head": 40, "f": [17, 0], "b": [9, 0], "r": [7, -13], "l": [13, -3]}, "in", "land"], [6, {"lean": -18, "head": 44}, "out"], [14, {"head": 36}]],
			[Red.burst(10, 1.3, 5, [-12, 5]), Red.flames(12, -40, 0.8, 4), Red.flames(12, 10, 0.7, 2), Red.pillar(28, -34, 0.9, 3)]),
	]


static func _taunts() -> Array[Dictionary]:
	return [
		_taunt("taunt_06_chodz_tu", "Come here: the sword across the neck, the free hand waves him over, twice.", [
			[8, Kit.mix(ON_NECK, {"h": 25, "lean": 12, "bow": -4, "head": 22, "l": [18, -5]}), "out"], [5, {"l": [19, 0], "lean": 14}], [4, {"l": [11, 8], "lean": 4, "head": 14}, "snap"], [4, {}], [5, {"l": [19, 0], "lean": 14, "head": 24}, "io"], [4, {"l": [11, 8], "lean": 4, "head": 14}, "snap"], [12, {}], [8, {"l": [-3, -18], "lean": 4, "head": 26}]]),
		_taunt("taunt_07_rozlozone_rece", "Well?: both arms thrown wide, chest open, a column of fire on each side: hit me.", [
			[7, {"h": 20, "lean": 30, "bow": -6, "head": 30, "r": [6, -12], "a": 150, "l": [6, -13]}, "out"], [4, _feet(0, 12, 12, {"h": 26, "lean": -8, "bow": -3, "head": 20, "r": [-17, 4], "a": 170, "l": [17, 6]}), "snap", "impact"], [24, {"lean": -10, "head": 14}], [5, {"h": 24, "lean": 4, "head": 24}]],
			[Red.pillar(10, 40, 1.4, 2), Red.pillar(10, -40, 1.4, 4), Red.pillar(19, 40, 1.2, 5), Red.pillar(19, -40, 1.2, 3)]),
		_taunt("taunt_08_ryk", "Roar: he winds himself up small and roars, the fire bursts out of him, the ground burns.", [
			[10, _feet(0, 12, 13, {"h": 14, "lean": 50, "bow": -6, "head": 34, "r": [-12, -8], "a": 194, "l": [-6, -14]}), "out"], [4, {"h": 15}], [3, {"h": 21, "lean": 26, "bow": -5, "head": -8, "r": [-17, -3], "a": 176, "l": [-16, -4], "ring": 3.0}, "snap", "impact"], [24, {"h": 20.5, "head": -12}], [6, {"h": 24, "lean": 12, "head": 24, "r": [-8, 4], "a": 150, "l": [2, -17]}]],
			[Red.burst(16, 1.7, 5, [2, 30]), Red.flames(18, 22, 1.0, 2), Red.flames(18, -60, 1.0, 4), Red.pillar(22, 0, 1.0, 3)]),
		_taunt("taunt_09_podrzut", "Toss: the sword off the shoulder, one spin in the air, caught without looking.", [
			[4, {"h": 23, "lean": 12, "bow": -4, "r": [10, -12], "a": 80, "l": [-3, -18]}, "out"], [2, {"h": 28, "lean": 0, "r": [10, 12], "a": 92}, "snap"], [1, {"W": [11, 58], "stuck": 100}], [9, {"h": 26.5, "head": 26, "r": [6, -14], "W": [13, 96], "stuck": 440}, "out"], [8, {"r": [10, -4], "W": [10, 46], "stuck": 826}, "in"], [1, {"hold": true, "a": 830}], [2, {"h": 24, "lean": 6, "r": [10, -13]}, "out", "impact"], [8, {"h": 25}]],
			[Red.slash(7, 9, 6, 0.9), Red.slash(16, 8, 4, 0.9), Red.burst(25, 0.6, 3, [-4, 46])]),
		_taunt("taunt_10_siedzi_na_mieczu", "Bored: the sword into the ground, he leans on it with both arms, chin on the hands, and waits.", [
			[5, {"h": 27, "lean": 0, "r": [11, 13], "a": 80, "l": [6, 10]}, "out"], [3, {"x": 1, "h": 22, "lean": 26, "bow": -6, "head": 20, "R": [16, STUCK_HAND + 2], "a": -90, "tilt": DEEP - 4, "L": [14, 28], "f": [6, 0], "b": [-13, 0]}, "snap", "impact"], [10, {"h": 20, "lean": 38, "head": 14}], [16, {"head": 22, "f": [6, 0]}], [16, {"head": 14}], [6, {"h": 23, "lean": 20, "R": [14, 32], "tilt": 10, "l": [6, -10]}]],
			[Red.burst(8, 0.8, 3, [17, 4])]),
	]


## A loop of one breath in [param pose].
static func _stance(id: String, notes: String, pose: Dictionary, sway: Dictionary) -> Dictionary:
	var loop: Dictionary = Stance._idle(id, notes, Kit.mix(Red.IDLE, pose), sway)
	loop["effects"] = [{"k": "fire_trail", "f": 0, "len": int(loop["keys"][-1][0]) + 1, "size": LICK}]
	return loop


static func _stances() -> Array[Dictionary]:
	var sway: Dictionary = {"h": [0.7, 1], "lean": [1.4, 1], "head": [2.5, 1], "a": [1.6, 1], "l": [[0.7, 0.4], 1]}
	return [
		_stance("idle_02_na_karku", "On the neck: as he walks, the sword across the neck in one hand, the other arm hangs.", Kit.mix(ON_NECK, {"h": 26, "lean": 8, "bow": -3, "head": 24, "f": [9, 0], "b": [-8, 0]}), sway),
		_stance("idle_03_wleczony", "Trailing: hunched, the point on the ground behind him, the free arm hangs ahead.", {"h": 24, "lean": 22, "bow": -5, "head": 26, "r": [-10, -13], "a": 214, "l": [6, -18], "f": [11, 0], "b": [-10, 0]}, sway),
		_stance("idle_04_gotowy", "Ready: low on both legs, the sword drawn back flat, the free hand ahead of him.", {"h": 19, "lean": 34, "bow": -5, "head": 22, "r": [-15, -3], "a": 184, "l": [12, -9], "f": [15, 0], "b": [-16, 0]}, sway),
		_stance("idle_05_na_barku", "On the shoulder: upright, the sword on the shoulder in one hand, the other arm hangs.", Kit.mix(PROUD, {"f": [9, 0], "b": [-8, 0]}), sway),
		_stance("idle_06_wbity", "Planted: the point in the ground ahead of him, one hand on the handle, his weight on it.", {"x": 0, "h": 25, "lean": 16, "bow": -4, "head": 26, "R": [17, STUCK_HAND + 3], "a": 270, "tilt": 36, "l": [-3, -18], "f": [10, 0], "b": [-9, 0]}, {"h": [0.6, 1], "lean": [1.4, 1], "head": [3.0, 1], "l": [[0.7, 0.4], 1]}),
	]
