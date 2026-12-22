extends RefCounted
## Blue's ults (#231, second take): five to ten seconds each, ice and lightning together, the
## opponent part of the scene (Dawid 2026-12-22: the first twenty felt like skills). One unbroken
## action on the stage, no cameras. Written with duel_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Duel := preload("res://tools/variants/duel_kit.gd")
const BOW: Dictionary = {"h": 31.0, "lean": 48.0, "bow": -4.0, "head": 12.0, "f": [4, 0], "b": [-4, 0], "r": [-4, -14], "a": 34.0, "g": -10.0}
const TALL: Dictionary = {"h": 31.5, "lean": 0.0, "bow": 0.0, "head": 0.0, "f": [5, 0], "b": [-6, 0], "R": [8, 33], "a": 89.0, "g": 13.0, "grip": true}
## Ice hanging in the air: no frost, rubble or cracks where there is no ground.
const HANGING: Dictionary = {"frost": false, "ground_cracks": false, "rubble": false, "mist": 0.3}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Duel in [_judgement(), _prison(), _pinball()]:
		out.append_array(d.specs())
	return out


static func _hanging(more: Dictionary) -> Dictionary:
	return Kit.mix(HANGING, more)


static func _judgement() -> Duel:
	var d := Duel.new("ult_01_sad_nieba", "Sąd nieba: he sends the opponent into the sky, strikes him there from every side, locks him in ice and calls the sky down on it.")
	# The sky answers first.
	d.b(10, TALL, "out")
	d.b(6, {"h": 32.5, "R": [9, 44], "lean": -5}, "out")
	d.b(3, {"h": 29, "R": [10, 17], "lean": 5}, "snap")
	d.fx("ice_frost_ground", {"to": [16, 0], "size": 0.8, "reach": 0.7, "s": {"hold_ticks": 40}})
	d.fx("bolt_quick", {"to": [14, 0], "size": 1.4}, -2)
	d.fx("bolt_aura", {"len": 62})
	d.fx("bolt_weapon", {"len": 330})
	d.fx("bolt_cage", {"size": 1.2}, 16)
	d.f(8, {"lean": -8, "h": 27, "r": [10, 4], "l": [13, 6]}, "out", 2)
	d.b(5, {"ring": 1.5}, "out")
	d.b(26, {"h": 30, "lean": 1, "head": -4, "R": [10, 20]})
	d.b(9, Kit.load_up(-8, 0, {"h": 18, "lean": 24, "bow": -4, "b": [-26, 0], "f": [6, 0]}), "out")
	d.b(5)
	# Through the guard, then up.
	d.fx("bolt_dash", {"size": 1.4})
	d.b(3, Kit.stab(66, 0, {"h": 20, "lean": 32, "r": [18, -3]}), "snap")
	d.fx("bolt_fist", {"size": 1.6})
	d.f(2, Kit.mix(Duel.FOLDED, {"x": 114, "h": 36}), "snap")
	d.hit(7)
	d.b(6, {"x": 82, "h": 17, "lean": 26, "r": [2, -10], "a": -26, "f": [98, 0], "b": [62, 0]}, "out")
	d.b(3, {"x": 92, "h": 33, "lean": -14, "bow": 4, "r": [8, 16], "a": 104, "f": [100, 0], "b": [80, 0]}, "snap")
	d.fx("ice_spike", {"to": [124, 0], "size": 1.7, "seed": 4}, -1)
	d.fx("bolt_rising", {"to": [116, 0], "size": 1.4}, 0)
	d.f(16, Kit.mix(Duel.ARCHED, {"x": 132, "h": 214, "flip": -300}), "up")
	d.hit(3)
	d.b(8, {"h": 31, "head": -14}, "out")
	d.b(5, {"h": 19, "lean": 14, "bow": -4, "r": [-8, -6], "a": 70}, "out")
	# Five passes in the sky, faster each time.
	var spots: Array = [[196, 238], [64, 196], [204, 188], [82, 252], [176, 262]]
	for i in spots.size():
		d.dart(spots[i][0], spots[i][1], 5 - i if i < 4 else 2)
		d.fx("bolt_fist", {"spot": [132, 214 + i * 2], "size": 1.3 + i * 0.15, "seed": i + 1}, -2)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var pose: Dictionary = [Duel.TWISTED, Duel.ARCHED, Duel.FOLDED, Duel.LIMP, Duel.ARCHED][i]
		d.f(2, Kit.mix(pose, {"x": 132 + side * 7, "h": 216 + i * 2, "flip": -300 + side * 34}), "snap", -2)
		d.hit(2)
	# Locked in ice. Silence.
	d.fx("ice_nova", {"spot": [134, 200], "size": 0.75, "s": _hanging({"hold_ticks": 34, "crack_ticks": 6, "lean_degrees": 74.0})}, 0)
	d.fx("ice_prison", {"spot": [134, 196], "size": 0.62, "seed": 3, "s": _hanging({"hold_ticks": 34, "crack_ticks": 6, "lean_degrees": 22.0})}, 4)
	d.f(6, Kit.mix(Duel.LIMP, {"x": 134, "h": 226, "flip": -360}), "out", 1)
	d.b(6, {"x": 172, "h": 250, "lean": 6, "bow": -1, "r": [4, 8], "a": 70, "fa": [10, 24], "ba": [-8, 28]}, "out")
	d.b(15, {"x": 6, "h": 30, "lean": 12, "yaw": 720, "r": [2, -6], "a": 40}, "down")
	d.b(4, {"x": 2, "h": 17, "lean": 20, "bow": -4, "f": [16, 0], "b": [-18, 0]}, "out")
	d.b(14)
	d.b(16, Kit.mix(TALL, {"x": 0, "h": 32, "f": [7, 0], "b": [-7, 0], "R": [8, 40], "head": -14}))
	d.b(22, {"R": [8, 47], "lean": -6, "head": -18})
	# The sky comes down.
	d.fx("lightning", {"to": [134, 0], "size": 1.0}, -3)
	d.b(3, {"h": 19, "lean": 18, "bow": -4, "head": 4, "R": [13, 17], "a": 90, "f": [12, 0], "b": [-16, 0]}, "snap")
	d.f(3, Kit.mix(Duel.LYING, {"x": 136, "flip": -360}), "lin")
	d.fx("bolt_nova", {"spot": [134, 205], "size": 1.8}, -1)
	d.fx("ice_crown", {"spot": [136, 0], "size": 0.95, "reach": 0.8, "seed": 6, "s": {"hold_ticks": 34}}, 3)
	d.fx("bolt_ground", {"spot": [136, 0], "size": 2.2, "len": 46}, 3)
	d.f(5, {"h": 20, "lean": -60, "fa": [18, 14], "ba": [10, 18]}, "out")
	d.f(6, Kit.mix(Duel.LYING, {"x": 140, "flip": -360}), "in")
	d.hit(6)
	d.b(4, {"ring": 3.0}, "out")
	d.b(50, {"h": 20})
	d.b(18, Kit.mix(TALL, {"x": 0, "f": [7, 0], "b": [-7, 0]}))
	d.b(14, {"head": 14})
	d.b(20)
	d.b(14, Kit.guard(0, {"yaw": 720}))
	return d


static func _prison() -> Duel:
	var d := Duel.new("ult_02_wiezienie_zimy", "Więzienie zimy: he locks the opponent in ice, turns away, and comes back as lightning through the walls until nothing stands.")
	d.b(9, BOW, "out")
	d.b(14, {"lean": 50})
	d.b(9, {"x": -2, "h": 17, "lean": 8, "bow": -1, "head": 0, "f": [13, 0], "b": [-18, 3], "R": [-9, 30], "a": 80, "g": 14, "l": [12, 8]}, "out")
	d.b(3, {"h": 16, "lean": 42, "bow": -3, "R": [-6, 26], "a": 84, "L": [22, 1]}, "snap")
	d.fx("ice_shards", {"to": [38, 0], "size": 0.7, "reach": 0.55, "s": {"hold_ticks": 24}})
	d.f(5, {"lean": -14, "h": 28, "r": [12, 6], "l": [15, 8]}, "out", 5)
	d.fx("ice_spike", {"to": [112, 0], "size": 0.5, "s": {"hold_ticks": 40}}, 11)
	d.f(8, {"lean": 18, "h": 25, "r": [8, -14], "l": [12, -12]}, "io", 14)
	d.f(7, {"lean": -12, "h": 27, "r": [-8, 6], "l": [12, 10]})
	d.b(26, {"lean": 38})
	d.b(8, {"h": 24, "lean": 0, "bow": 2, "l": [10, 19], "head": -8}, "out")
	d.b(3, {"h": 15, "lean": 46, "bow": -4, "L": [24, 1], "head": 2}, "snap")
	d.fx("ice_prison", {"spot": [122, 0], "size": 1.1, "reach": 0.8, "s": {"hold_ticks": 184, "crack_ticks": 6}}, 2)
	d.f(5, {"lean": 8, "h": 26, "r": [4, 10], "l": [8, 12], "head": 10}, "snap", 4)
	d.hit(5)
	d.b(22, {"lean": 42})
	# He turns away; only the clouds move.
	d.b(14, Kit.mix(TALL, {"x": -2, "yaw": 180, "f": [5, 0], "b": [-9, 0]}))
	d.b(12, {"x": -12, "f": [-22, 0]}, "lin")
	d.b(12, {"x": -22, "b": [-28, 0]}, "lin")
	d.fx("bolt_weapon", {"len": 300}, -4)
	d.b(16, {"head": 14})
	d.fx("bolt_storm", {"to": [60, 0], "size": 1.0, "len": 60}, -14)
	d.b(4, {"head": -6}, "snap")
	# Seven passes through the walls.
	var right: bool = true
	for i in 7:
		var x: float = 226.0 if right else -8.0
		d.dart(x, 24.0 + (i % 3) * 16.0, maxi(2, 6 - i), 3)
		d.fx("bolt_fist", {"spot": [112, 34 + (i % 3) * 16], "size": 1.4 + i * 0.12, "seed": i + 2}, -2)
		if i % 2 == 0:
			d.fx("bolt_quick", {"to": [92 + i * 7, 0], "size": 1.3, "seed": i + 1}, -1)
		d.f(2, {"lean": -16 if right else 22, "h": 27, "head": -18 if right else 16}, "snap", -2)
		d.hit(1)
		right = not right
	# One slow breath, one last cut.
	d.b(5, {"x": 250, "h": 18, "lean": 14, "bow": -3, "r": [2, -8], "a": 0, "f": [264, 0], "b": [232, 0]}, "out")
	d.b(8, Kit.mix(Kit.load_up(252, 4, {"h": 19, "lean": 20, "bow": -3, "yaw": 540, "grip": true}), {}))
	d.b(22, {"h": 17.5})
	d.fx("bolt_dash", {"size": 2.0}, -1)
	d.b(4, {"x": -34, "h": 26, "lean": 48, "r": [18, -2], "a": 0, "fa": [16, 16], "ba": [-29, 8]}, "snap")
	d.fx("bolt_fist", {"spot": [112, 40], "size": 2.6}, -2)
	d.b(4, {"x": -46, "h": 18, "lean": 18, "bow": -3, "r": [15, -4], "f": [-28, 0], "b": [-68, 0]}, "out")
	d.b(20, {"lean": 14, "head": 6})
	# It lets go: up he goes, and the sky takes him.
	d.fx("ice_burst", {"spot": [112, 0], "size": 1.2, "seed": 5}, -2)
	d.fx("bolt_rising", {"to": [104, 0], "size": 2.0})
	d.f(13, Kit.mix(Duel.LIMP, {"x": 118, "h": 176, "flip": -200}), "up")
	d.f(7, {"h": 184, "flip": -260}, "lin")
	d.b(14, Kit.mix(TALL, {"x": -46, "f": [-51, 0], "b": [-40, 0]}))
	d.fx("lightning", {"to": [118, 0], "size": 1.0}, 2)
	d.f(4, Kit.mix(Duel.LYING, {"x": 120, "flip": -360}), "lin", 6)
	d.fx("bolt_ground", {"spot": [120, 0], "size": 2.0, "len": 40}, 9)
	d.fx("ice_nova", {"spot": [120, 0], "size": 1.1, "seed": 8}, 9)
	d.f(4, {"h": 16, "lean": -64, "fa": [20, 12], "ba": [12, 16]}, "out")
	d.f(5, Kit.mix(Duel.LYING, {"x": 124, "flip": -360}), "in")
	d.b(10)
	d.hit()
	d.b(30, {"head": 10})
	d.b(16, BOW.merged({"x": -46, "f": [-42, 0], "b": [-50, 0]}, true), "out")
	d.b(24)
	d.b(14, Kit.guard(-46, {"yaw": 540}))
	return d


static func _pinball() -> Duel:
	var d := Duel.new("ult_03_miedzy_scianami", "Między ścianami: two walls of ice rise, the opponent is thrown from one to the other, higher each time, and both come down as one bolt.")
	d.b(8, {"h": 32, "lean": -6, "bow": 2, "R": [10, 46], "a": 90, "g": 14}, "out")
	d.b(5)
	d.b(3, {"h": 20, "lean": 14, "bow": -3, "R": [12, 17]}, "snap")
	d.fx("bolt_ground", {"spot": [12, 0], "size": 1.8, "len": 30})
	d.fx("ice_rampart", {"to": [272, 0], "size": 1.15, "reach": 0.5, "s": {"hold_ticks": 128, "crack_ticks": 8}}, 6)
	d.fx("ice_rampart", {"to": [-104, 0], "turn": 180, "size": 1.15, "reach": 0.5, "seed": 4, "s": {"hold_ticks": 124, "crack_ticks": 8}}, 12)
	d.f(8, {"lean": -10, "h": 27, "r": [11, 4], "l": [14, 6], "head": -8}, "out", 8)
	d.hit(4)
	d.b(26, {"h": 23, "lean": 8, "head": -4})
	d.fx("bolt_weapon", {"len": 250})
	d.b(8, Kit.load_up(-6, 0, {"h": 19, "lean": 20, "bow": -3, "r": [-13, -6], "a": 186}), "out")
	d.b(3, {"x": 78, "h": 21, "lean": 26, "r": [15, 2], "a": -4, "f": [96, 0], "b": [56, 0]}, "snap")
	d.fx("bolt_fist", {"size": 1.8, "spot": [112, 42]})
	d.f(2, Kit.mix(Duel.FOLDED, {"x": 118, "h": 40}), "snap")
	d.hit(5)
	# From wall to wall.
	var walls: Array = [[236, 74], [-62, 116], [234, 158], [-54, 198]]
	for i in walls.size():
		var wall: Array = walls[i]
		var right: bool = wall[0] > 100
		d.f(8 - i, Kit.mix(Duel.LIMP if i % 2 == 0 else Duel.TWISTED, {"x": wall[0], "h": wall[1], "flip": -360 * (i + 1)}), "lin")
		# He is there first.
		d.dart(wall[0] - (58 if right else -58), wall[1] + 8, 3, 4)
		d.b(maxi(1, 3 - i), Kit.mix(Duel.GATHERED, {"r": [-12, 2], "a": 160}), "out")
		d.f(2, Kit.mix(Duel.ARCHED, {"x": wall[0] + (4 if right else -4)}), "snap", -2)
		d.b(2, {"r": [15, 2], "a": 0, "lean": 28, "bow": -2}, "snap")
		d.fx("bolt_fist", {"spot": [wall[0], wall[1]], "size": 1.5 + 0.25 * i, "seed": i + 3})
		d.hit(3)
	# Up through the middle, over everything.
	d.f(8, Kit.mix(Duel.ARCHED, {"x": 90, "h": 246, "flip": -1500}), "up")
	d.dart(92, 176, 2, 4)
	d.b(2, {"yaw": 1080, "r": [8, 16], "a": 100, "lean": -10, "bow": 4}, "snap")
	d.fx("bolt_fist", {"spot": [92, 236], "size": 2.0})
	d.f(12, Kit.mix(Duel.LIMP, {"x": 92, "h": 286, "flip": -1620}), "up")
	d.hit(2)
	d.b(9, {"x": 66, "h": 318, "lean": -8, "bow": 4, "r": [4, 16], "a": 150, "fa": [15, 16], "ba": [-12, 24]}, "up")
	d.b(12, {"x": 68, "h": 321, "a": 156}, "out")
	d.b(3, {"x": 72, "h": 306, "lean": 34, "bow": -4, "r": [15, -6], "a": -48}, "snap")
	d.fx("bolt_fist", {"spot": [94, 284], "size": 2.2})
	d.f(2, Kit.mix(Duel.FOLDED, {"x": 96, "h": 282, "flip": -1620}), "snap", -1)
	d.hit(8)
	# Down as one bolt.
	d.fx("lightning", {"to": [98, 0], "size": 1.0}, -1)
	d.f(4, Kit.mix(Duel.LYING, {"x": 100, "flip": -1800}), "lin")
	d.b(4, {"x": 72, "h": 17, "lean": 34, "bow": -5, "r": [14, -4], "a": -14, "f": [88, 0], "b": [46, 0]}, "lin")
	d.fx("ice_crown", {"spot": [112, 0], "size": 0.9, "reach": 0.75, "seed": 9, "s": {"hold_ticks": 26}})
	d.fx("bolt_ground", {"spot": [100, 0], "size": 2.4, "len": 44})
	d.fx("bolt_nova", {"spot": [100, 20], "size": 2.0})
	d.f(5, {"h": 18, "lean": -62, "fa": [18, 14], "ba": [10, 18]}, "out", 1)
	d.f(6, Kit.mix(Duel.LYING, {"x": 104, "flip": -1800}), "in")
	d.hit(5)
	d.b(4, {"h": 15, "ring": 3.0}, "out")
	d.b(44)
	d.b(16, Kit.mix(TALL, {"x": 66, "f": [73, 0], "b": [58, 0]}))
	d.b(10, {"yaw": 1260, "head": 0})
	d.b(24, {"head": 10})
	d.b(16, Kit.guard(66, {"yaw": 1260}))
	return d
