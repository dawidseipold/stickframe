extends RefCounted
## Blue's twenty ults (#231, second take): nine to twelve seconds each, ice and lightning together,
## the opponent part of the scene (Dawid 2026-12-22: the first twenty felt like skills; bolts always
## come from the sky, ice in the air is a crystal, not a shelf). One unbroken action on the stage, no
## cameras. Storyboards approved by Dawid 2026-12-22. Written with duel_kit.gd; the opponent stands
## at x 110 at the start.

const Kit := preload("res://tools/variants/variant_kit.gd")
const Duel := preload("res://tools/variants/duel_kit.gd")
const BOW: Dictionary = {"h": 31.0, "lean": 48.0, "bow": -4.0, "head": 12.0, "r": [-4, -14], "a": 34.0, "g": -10.0}
const TALL: Dictionary = {"h": 31.5, "lean": 0.0, "bow": 0.0, "head": 0.0, "R": [8, 33], "a": 89.0, "g": 13.0, "grip": true}
const SITTING: Dictionary = {"h": 17.0, "lean": 2.0, "bow": -1.0, "head": 6.0, "r": [8, -14], "a": 0.0, "g": 16.0}
## The last cut of a scene, low and far through.
const THROUGH: Dictionary = {"lean": 48.0, "bow": -3.0, "r": [18, -2], "a": 0.0, "fa": [16, 16], "ba": [-29, 8], "h": 27.0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Duel in [_judgement(), _prison(), _pinball(), _rod(), _stairs(), _mill(), _seven(), _moon(), _frozen_time(), _heart(),
			_last_snow(), _tomb(), _hundred(), _shadows(), _chase(), _seasons(), _glacier_spear(), _eye(), _dragon(), _winters_end()]:
		out.append_array(d.specs())
	return out


## Standing tall at [param x].
static func _tall(x: float, more: Dictionary = {}) -> Dictionary:
	return Kit.mix(Kit.mix(TALL, {"f": [x + 6, 0], "b": [x - 7, 0]}), more)


static func _bow(x: float) -> Dictionary:
	return Kit.mix(BOW, {"f": [x + 4, 0], "b": [x - 4, 0]})


## How a scene ends: the spear shakes out, a long look at what is left, and one calm gesture.
static func _outro(d: Duel, x: float, gesture: String) -> void:
	d.b(4, {"ring": 3.0}, "out")
	d.b(34)
	d.stand(18, x, _tall(x))
	match gesture:
		"bow":
			d.b(14, _bow(x), "out")
			d.b(26)
			d.b(14, _tall(x))
		"turn":
			d.b(14, {"yaw": d.turned()})
			d.b(12, {"x": x - 9, "b": [x - 22, 0]}, "lin")
			d.b(12, {"x": x - 18, "f": [x - 24, 0]}, "lin")
			d.b(16, {"head": 10})
			d.b(20)
			return
		"head":
			d.b(10, {"head": 18}, "out")
			d.b(34)
		"spin":
			d.b(8, {"r": [8, 14], "a": 90, "g": 7}, "out")
			d.b(8, {"a": 450}, "lin")
			d.b(8, {"a": 810}, "lin")
			d.b(10, _tall(x, {"a": 809}), "out")
			d.b(24)
			return
	d.stand(14, x)


static func _judgement() -> Duel:
	var d := Duel.new("ult_01_sad_nieba", "Sąd nieba: he sends the opponent into the sky, strikes him there from every side, locks him in a crystal and calls the sky down on it.")
	d.plant(0)
	d.fx("ice_frost_ground", {"to": [16, 0], "size": 0.8, "reach": 0.7, "s": {"hold_ticks": 40}})
	d.sky(14, 1.5)
	d.fx("bolt_weapon", {"len": 520})
	d.fx("bolt_cage", {"size": 1.2}, 14)
	d.f(8, {"lean": -8, "h": 27, "r": [10, 4], "l": [13, 6]}, "out", 2)
	d.b(30, {"h": 30, "lean": 1, "head": -4, "R": [10, 20]})
	d.stand(9, -8, {"h": 18, "lean": 24, "bow": -4, "b": [-26, 0], "f": [6, 0], "a": 0}, "out")
	d.b(4)
	d.combo([["flat", -1, 26, 6, 9], ["spin", -1, 12, 14, 8], ["up", -1, 6, 150, 16]])
	d.combo([["flat", 1, -30, 14, 7], ["down", -1, 34, 8, 7], ["spin", 1, -26, 14, 7], ["over", -1, 22, -6, 7], ["up", 1, -16, 26, 9]])
	# Down and up again.
	d.swing("over", -1, 0, 0, 2, 5)
	d.crash(4, 150, 1.0)
	d.sky(150, 1.7, 4)
	d.land(12, 86)
	d.drag(230, 90)
	d.combo([["spin", 1, -40, 10, 8], ["flat", 1, -40, 8, 7]])
	d.swing("down", 1, 0, 0, 1, 4)
	d.crash(5, 136, 1.0)
	d.land(10, 74)
	d.b(9)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(-2, 210, 16, 1.4)
	d.b(6, {"head": -14}, "out")
	d.b(6, {"h": 18, "lean": 14, "bow": -4, "r": [-8, -6], "a": 70}, "out")
	var spots: Array = [[204, 236], [62, 190], [212, 186], [70, 250], [206, 222], [66, 204]]
	for i in spots.size():
		d.dart(spots[i][0], spots[i][1], maxi(2, 5 - i))
		d.fx("bolt_fist", {"spot": [134, 212], "size": 1.3 + i * 0.15, "seed": i + 1}, -2)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var pose: Dictionary = [Duel.TWISTED, Duel.ARCHED, Duel.FOLDED, Duel.LIMP, Duel.TWISTED, Duel.ARCHED][i]
		d.f(2, Kit.mix(pose, {"x": 134 + side * 7, "h": 210 + i * 2, "flip": d.foe_flip + side * 34}), "snap", -2)
		d.hit(2)
	d.f(3, {"x": 134, "h": 222}, "out")
	d.freeze(92, 1.35)
	d.land(16, 2)
	d.b(16)
	d.b(18, _tall(0, {"h": 32, "R": [8, 40], "head": -14}))
	d.b(28, {"R": [8, 47], "lean": -6, "head": -18})
	d.b(3, {"h": 19, "lean": 18, "bow": -4, "head": 4, "R": [13, 17], "a": 90, "f": [12, 0], "b": [-16, 0]}, "snap")
	d.judgement(136)
	d.hit(8)
	_outro(d, 0, "head")
	return d


static func _prison() -> Duel:
	var d := Duel.new("ult_02_wiezienie_zimy", "Więzienie zimy: he locks the opponent in ice, turns away, and comes back as lightning through the walls until nothing stands.")
	d.b(9, _bow(0), "out")
	d.b(16, {"lean": 50})
	d.b(8, {"x": -2, "h": 17, "lean": 8, "bow": -1, "head": 0, "f": [13, 0], "b": [-18, 3], "R": [-9, 30], "a": 80, "g": 14, "l": [12, 8]}, "out")
	d.b(3, {"h": 16, "lean": 42, "bow": -3, "R": [-6, 26], "a": 84, "L": [22, 1]}, "snap")
	d.fx("ice_shards", {"to": [38, 0], "size": 0.7, "reach": 0.55, "s": {"hold_ticks": 24}})
	d.f(5, {"lean": -14, "h": 28, "r": [12, 6], "l": [15, 8]}, "out", 5)
	d.ice("ice_spike", 50, {"to": [112, 0], "size": 0.5}, 11)
	d.f(8, {"lean": 18, "h": 25, "r": [8, -14], "l": [12, -12]}, "io", 12)
	d.f(7, {"lean": -12, "h": 27, "r": [-8, 6], "l": [12, 10]})
	d.f(7, {"lean": 14, "h": 25, "r": [10, -10], "l": [4, 8]})
	d.b(34, {"lean": 38})
	d.b(8, {"h": 24, "lean": 0, "bow": 2, "l": [10, 19], "head": -8}, "out")
	d.b(3, {"h": 15, "lean": 46, "bow": -4, "L": [24, 1], "head": 2}, "snap")
	d.ice("ice_prison", 246, {"spot": [122, 0], "size": 1.1, "reach": 0.8})
	d.f(5, {"lean": 8, "h": 26, "r": [4, 10], "l": [8, 12], "head": 10}, "snap", 4)
	d.hit(5)
	d.b(18, {"lean": 42})
	d.b(14, _tall(-2, {"x": -2, "yaw": 180}))
	d.b(12, {"x": -12, "f": [-22, 0]}, "lin")
	d.b(12, {"x": -22, "b": [-28, 0]}, "lin")
	d.fx("bolt_weapon", {"len": 420}, -4)
	d.fx("bolt_storm", {"to": [60, 0], "size": 1.0, "len": 60}, -6)
	d.b(26, {"head": 14})
	d.b(4, {"head": -6}, "snap")
	var right: bool = true
	for i in 9:
		d.dart(236.0 if right else -14.0, 24.0 + (i % 3) * 18.0, maxi(2, 7 - i), 3)
		d.fx("bolt_fist", {"spot": [112, 34 + (i % 3) * 18], "size": 1.4 + i * 0.1, "seed": i + 2}, -2)
		if i % 2 == 0:
			d.sky(92 + i * 6, 1.4 if i < 6 else 1.7)
		d.f(2, {"lean": -16 if right else 22, "h": 27, "head": -18 if right else 16}, "snap", -2)
		d.hit(1)
		right = not right
	d.b(5, {"x": 256, "h": 18, "lean": 14, "bow": -3, "r": [2, -8], "a": 0, "f": [272, 0], "b": [238, 0]}, "out")
	d.stand(9, 256, {"h": 19, "lean": 20, "bow": -3, "a": 4, "r": [-14, -8], "f": [270, 0], "b": [242, 0]})
	d.b(28, {"h": 17.5})
	d.fx("bolt_dash", {"size": 2.0}, -1)
	d.b(4, Kit.mix(THROUGH, {"x": -34}), "snap")
	d.fx("bolt_fist", {"spot": [112, 40], "size": 2.6}, -2)
	d.b(4, {"x": -46, "h": 18, "lean": 18, "bow": -3, "r": [15, -4], "f": [-28, 0], "b": [-68, 0]}, "out")
	d.b(18, {"lean": 14, "head": 6})
	# It lets go of him, but the scene does not.
	d.ice("ice_burst", 24, {"spot": [112, 0], "size": 1.0, "reach": 0.8, "seed": 5}, -2)
	d.erupt(6, 150, 14, 0.8)
	d.b(6)
	d.combo([["down", 1, -20, 20, 7], ["flat", -1, 30, 14, 7], ["spin", 1, -20, 18, 7], ["up", -1, 6, 34, 12]])
	d.freeze(58, 1.25)
	d.land(14, -40)
	d.b(6)
	d.stand(12, -40, _tall(-40, {"x": -40}))
	d.b(20, {"head": 12})
	d.b(2, {"head": -4}, "snap")
	d.judgement(118)
	d.b(12)
	_outro(d, -40, "bow")
	return d


static func _pinball() -> Duel:
	var d := Duel.new("ult_03_miedzy_scianami", "Między ścianami: two walls of ice rise, the opponent is thrown from one to the other, higher each time, and both come down as one bolt.")
	d.plant(0)
	d.sky(12, 1.5)
	d.ice("ice_rampart", 330, {"to": [272, 0], "size": 1.15, "reach": 0.5, "s": {"crack_ticks": 8}}, 6)
	d.ice("ice_rampart", 326, {"to": [-104, 0], "turn": 180, "size": 1.15, "reach": 0.5, "seed": 4, "s": {"crack_ticks": 8}}, 12)
	d.f(8, {"lean": -10, "h": 27, "r": [11, 4], "l": [14, 6], "head": -8}, "out", 8)
	d.hit(4)
	d.b(30, {"h": 23, "lean": 8, "head": -4})
	d.fx("bolt_weapon", {"len": 420})
	d.combo([["up", -1, 6, 60, 11], ["spin", 1, -14, 16, 7], ["flat", -1, 20, 8, 7], ["over", 1, -10, -10, 7]])
	d.swing("down", -1, 0, 0, 1, 4)
	d.crash(5, 128, 0.7)
	d.land(11, 58)
	d.b(9)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(0, 66, 11, 0.8)
	d.b(4)
	d.set_fly(7)
	d.swing("flat", -1, 0, 0, 1, 6)
	var walls: Array = [[236, 70], [-62, 98], [234, 126], [-58, 156], [232, 186], [-52, 214]]
	for i in walls.size():
		var wall: Array = walls[i]
		var right: bool = wall[0] > 100
		d.f(maxi(5, 9 - i), Kit.mix(Duel.LIMP if i % 2 == 0 else Duel.TWISTED, {"x": wall[0], "h": wall[1], "flip": d.foe_flip - 360}), "lin")
		d.dart(wall[0] - (58 if right else -58), wall[1] + 8, maxi(2, 4 - i), 4)
		d.b(maxi(1, 3 - i), Kit.mix(Duel.GATHERED, {"r": [-12, 2], "a": 160}), "out")
		d.f(2, Kit.mix(Duel.ARCHED, {"x": wall[0] + (4 if right else -4)}), "snap", -2)
		d.b(2, {"r": [15, 2], "a": 0, "lean": 28, "bow": -2}, "snap")
		d.fx("bolt_fist", {"spot": [wall[0], wall[1]], "size": 1.5 + 0.2 * i, "seed": i + 3})
		d.hit(3)
	d.f(9, Kit.mix(Duel.ARCHED, {"x": 90, "h": 236, "flip": d.foe_flip - 360}), "up")
	d.dart(92, 170, 2, 4)
	d.face(1)
	d.b(2, {"yaw": d.turned(0), "r": [8, 16], "a": 100, "lean": -10, "bow": 4}, "snap")
	d.fx("bolt_fist", {"spot": [92, 228], "size": 2.0})
	d.f(12, Kit.mix(Duel.LIMP, {"x": 92, "h": 270, "flip": d.foe_flip - 120}), "up")
	d.hit(2)
	d.b(6)
	d.dashes(6, 70)
	d.set_fly(4)
	d.combo([["spin", -1, 14, -20, 8], ["spin", 1, -14, -10, 8]])
	d.swing("over", -1, 0, 0, 1, 5)
	d.crash(5, 100, 1.2)
	d.land(16, 40)
	d.b(6)
	d.pounce(190, 0)
	d.b(6)
	d.set_fly(5)
	d.combo([["up", -1, 0, 34, 10]])
	d.freeze(46, 1.15)
	d.b(12, {"x": 66, "h": 318, "lean": -8, "bow": 4, "r": [4, 16], "a": 150, "fa": [15, 16], "ba": [-12, 24], "head": -4}, "up")
	d.b(22, {"h": 322, "a": 156}, "out")
	d.b(3, {"x": 72, "h": 306, "lean": 34, "bow": -4, "r": [15, -6], "a": -48}, "snap")
	d.fx("bolt_fist", {"spot": [98, 284], "size": 2.4})
	d.hit(7)
	d.judgement(102, 0, 0.9)
	d.b(4, {"x": 58, "h": 17, "lean": 34, "bow": -5, "r": [14, -4], "a": -14, "f": [76, 0], "b": [34, 0]}, "lin")
	d.fx("bolt_nova", {"spot": [102, 20], "size": 1.8})
	d.hit(6)
	_outro(d, 50, "turn")
	return d


static func _rod() -> Duel:
	var d := Duel.new("ult_04_piorunochron", "Piorunochron: the thrown spear carries the opponent into the sky and every bolt finds it.")
	d.stand(10, -4, {"h": 27, "lean": -8, "r": [-10, 7], "a": 8, "l": [14, 4]}, "out")
	d.fx("bolt_weapon", {"len": 60})
	d.sky(-30, 1.2)
	d.sky(30, 1.2, 8)
	d.b(18, {"h": 25, "lean": -14, "bow": 4})
	d.parry()
	d.combo([["up", -1, 10, 6, 8], ["spin", -1, 20, 0, 8], ["flat", -1, 34, 4, 9]])
	d.b(9, {"x": 60, "h": 26, "lean": -22, "bow": 5, "r": [-19, 4], "a": 34, "l": [16, 10], "f": [78, 0], "b": [40, 0]}, "out")
	d.b(8, {"h": 25})
	d.b(2, {"x": 72, "h": 25, "lean": 24, "bow": -4, "r": [16, 12], "a": 40, "l": [-6, -8]}, "snap")
	var hx: float = d.foe.x
	d.fx("bolt_fist", {"size": 2.0})
	d.b(3, {"x": 78, "lean": 36, "r": [18, -4], "W": [hx - 6, 48], "a": 60}, "lin")
	d.f(2, Kit.mix(Duel.FOLDED, {"x": hx, "h": 44}), "snap", -2)
	d.hit(3)
	d.f(16, Kit.mix(Duel.ARCHED, {"x": 140, "h": 232, "flip": -20}), "up")
	d.b(16, {"x": 80, "h": 25, "lean": 20, "r": [10, -14], "f": [94, 0], "b": [62, 0], "W": [134, 226], "a": 78}, "up")
	d.freeze(150, 1.1, Duel.ARCHED)
	# He stands below and conducts.
	d.b(16, {"h": 31, "lean": -2, "bow": 1, "head": -14, "r": [4, -14], "l": [2, -18], "f": [86, 0], "b": [72, 0]})
	for i in 6:
		var left: bool = i % 2 == 0
		d.b(maxi(4, 11 - i), {"l": [2, 6], "r": [4, 4]} , "out")
		d.b(2, {"l": [12, 18] if left else [4, -6], "r": [4, -10] if left else [12, 17], "head": -20, "lean": -6}, "snap")
		d.fx("bolt_strike", {"to": [140 + (i % 3 - 1) * 5, 0], "size": 1.3 + i * 0.16, "seed": i + 3}, -2)
		d.fx("bolt_nova", {"spot": [140, 236], "size": 0.8 + i * 0.12, "seed": i}, 0)
		d.f(2, {"lean": -50 if left else -20, "head": -30 if left else 10}, "snap", 0)
		d.hit(5)
	d.b(12, {"h": 18, "lean": 18, "bow": -4, "r": [2, -14], "l": [6, -14], "head": -6, "f": [92, 0], "b": [66, 0]}, "out")
	d.b(8)
	d.fx("bolt_dash", {"size": 1.6})
	d.b(4, {"x": 118, "h": 262, "lean": -6, "bow": 3, "r": [10, 8], "l": [2, 16], "fa": [14, 18], "ba": [-10, 26]}, "snap")
	d.b(3, {"hold": true, "grip": true, "r": [8, 12], "a": 110}, "snap")
	d.fx("bolt_weapon", {"len": 200})
	d.cut_ice("ice_crystal", 150)
	d.f(6, Kit.mix(Duel.ARCHED, {"x": 136, "h": 214, "flip": -40}), "out")
	d.set_fly(7)
	d.combo([["spin", -1, 26, -10, 7], ["flat", 1, -34, 10, 7], ["over", -1, 26, -14, 7], ["up", 1, -20, 30, 9], ["spin", -1, 14, 8, 7], ["down", 1, -16, -10, 7], ["up", -1, 10, 26, 10]])
	d.f(4, Kit.mix(Duel.LIMP, {"x": 142, "h": 232, "flip": 360.0 * roundf(d.foe_flip / 360.0)}), "out", 8)
	d.b(12, {"x": 106, "h": 292, "yaw": d.facing(106), "lean": -14, "bow": 5, "r": [0, 17], "a": 158, "fa": [14, 18], "ba": [-10, 26]}, "out")
	d.b(12)
	d.ice("ice_spikes", 40, {"to": [80, 0], "size": 0.9, "reach": 0.7})
	d.b(3, {"x": 124, "h": 244, "lean": 36, "bow": -4, "r": [14, -6], "a": -40}, "snap")
	d.fx("bolt_fist", {"spot": [142, 226], "size": 2.4})
	d.hit(7)
	d.judgement(146)
	d.b(4, {"x": 96, "h": 17, "lean": 34, "bow": -5, "r": [14, -4], "a": -12, "f": [114, 0], "b": [72, 0]}, "lin")
	d.hit(6)
	_outro(d, 88, "spin")
	return d


static func _stairs() -> Duel:
	var d := Duel.new("ult_05_schody_burzy", "Schody burzy: pillars of ice rise under his feet; on every step he strikes the opponent higher.")
	d.stand(10, 0, _bow(0), "out")
	d.b(14)
	d.fx("bolt_weapon", {"len": 460})
	d.combo([["spin", -1, -10, 8, 9], ["flat", -1, 16, 8, 7], ["up", -1, 4, 50, 11], ["spin", 1, -16, 12, 7]])
	d.swing("over", -1, 0, 0, 1, 4)
	d.crash(5, 136, 0.7)
	d.land(10, 180)
	d.b(4)
	d.drag(40, 70)
	d.combo([["flat", -1, 40, 10, 8], ["spin", -1, 40, 8, 8]])
	d.swing("down", -1, 0, 0, 1, 4)
	d.crash(5, 136, 0.7)
	d.land(10, 60)
	d.b(8)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(0, 96, 12, 0.8)
	var steps: Array = [[70, 44], [190, 82], [86, 122], [196, 162], [96, 204], [186, 244]]
	for i in steps.size():
		var x: float = steps[i][0]
		var top: float = steps[i][1]
		var side: float = -1.0 if x < d.foe.x else 1.0
		d.face(-side)
		d.ice("ice_spike", 44 + i * 4, {"to": [x, 0], "size": 0.55 + top / 190.0, "reach": 0.45, "seed": i + 2}, 0)
		if i == 0:
			d.b(8, {"x": x - 20, "h": 60, "lean": 10, "r": [-10, -4], "a": 20, "fa": [12, 16], "ba": [-8, 24]}, "up")
		d.b(6, {"x": x, "h": top + 34, "lean": 14, "bow": -4, "r": [-12, -6], "a": -38, "fa": [12, 20], "ba": [-10, 22]}, "out")
		d.b(3, {"h": top + 28}, "out")
		d.b(2, {"h": top + 40, "lean": -10, "bow": 4, "r": [10, 15], "a": 108, "fa": [8, 26], "ba": [-10, 28]}, "snap")
		d.fx("bolt_fist", {"spot": [d.foe.x, d.foe.y], "size": 1.4 + i * 0.14, "seed": i + 5})
		if i % 2 == 1:
			d.sky(d.foe.x, 1.6)
		d.f(2, Kit.mix(Duel.ARCHED if i % 2 == 0 else Duel.TWISTED, {"h": d.foe.y + 4}), "snap", -1)
		d.hit(3)
		d.f(11, {"x": 138 + (i % 2) * 6, "h": 126.0 + i * 36.0, "flip": d.foe_flip - 300}, "up")
	d.dashes(5, 64)
	# The last step: over him.
	d.b(12, {"x": 150, "h": 372, "lean": -10, "bow": 4, "r": [2, 17], "a": 96, "fa": [14, 17], "ba": [-10, 24], "head": 8}, "up")
	d.freeze(70, 1.2)
	d.b(18, {"h": 378, "a": 90, "lean": 0})
	d.b(8, {"h": 380, "flip": 180, "r": [2, 14], "a": 90, "lean": 0, "bow": 0, "fa": [3, 30], "ba": [-3, 31]}, "io")
	d.b(22)
	d.b(4, {"h": 330, "x": 146}, "in")
	d.fx("bolt_fist", {"spot": [144, 306], "size": 2.6})
	d.hit(6)
	d.judgement(144, 0, 1.0)
	d.b(4, {"h": 84, "x": 146}, "lin")
	d.b(8, {"x": 90, "h": 96, "flip": 360, "lean": 8, "r": [2, 2], "a": 60, "fa": [12, 18], "ba": [-6, 24]}, "out")
	d.land(11, 30)
	d.b(10)
	_outro(d, 26, "bow")
	return d


static func _mill() -> Duel:
	var d := Duel.new("ult_06_mlyn_polarny", "Młyn polarny: the turning spear draws the opponent in and lifts him on a spiral of ice and current.")
	d.b(14)
	d.parry()
	d.combo([["flat", 1, -20, 8, 7], ["spin", -1, 40, 14, 8], ["over", -1, 30, -10, 7]])
	d.crash(5, 176, 0.5)
	d.land(10, 60)
	d.f(16, Kit.mix(Duel.KNEELING, {"x": 180}))
	d.f(10, {"h": 27, "lean": 8, "head": 6, "fa": [9, 26], "ba": [-10, 27]})
	d.stand(12, 40, {"h": 31, "lean": -2, "r": [5, 16], "a": 90, "g": 7, "f": [50, 0], "b": [30, 0]}, "out")
	d.fx("bolt_weapon", {"len": 520})
	d.fx("ice_frost_ground", {"to": [50, 0], "size": 0.9, "reach": 0.8, "s": {"hold_ticks": 90}})
	d.b(14, {"a": 450}, "in")
	d.f(20, {"lean": 22, "h": 26, "x": 104, "r": [6, 10], "l": [10, 12], "head": 10}, "io", -4)
	d.b(9, {"a": 810}, "lin")
	d.b(8, {"a": 1170}, "lin")
	d.fx("bolt_cage", {"size": 1.6, "spot": [60, 0]}, -8)
	d.f(16, Kit.mix(Duel.TWISTED, {"x": 92, "h": 40, "flip": -30}), "in")
	d.b(8, {"a": 1530}, "lin")
	d.b(8, {"a": 1890}, "lin")
	# Up the spiral: he turns at the centre, the opponent goes round.
	var turns: int = 5
	for i in turns * 2:
		var right: bool = i % 2 == 0
		var high: float = 50.0 + i * 20.0
		var wide: float = 62.0 + i * 3.0
		d.f(7, Kit.mix([Duel.LIMP, Duel.TWISTED, Duel.ARCHED][i % 3], {"x": 90 + (wide if right else -wide), "h": high + 12, "flip": d.foe_flip - 110}), "lin")
		d.b(5, {"x": 90, "h": high, "lean": 10, "bow": -2, "r": [15, 0], "a": 1888, "yaw": d.turned(), "fa": [8, 25], "ba": [-10, 26], "g": 12}, "lin")
		d.b(2, {"h": high + 6}, "lin")
		d.fx("bolt_fist", {"spot": [90 + (wide if right else -wide), high + 14], "size": 1.1 + i * 0.08, "seed": i + 1})
		if i % 3 == 1:
			d.ice("ice_crystal", 40, {"air": [90 + (wide if right else -wide), high - 6], "size": 0.55 + i * 0.03, "seed": i + 3})
		if i % 4 == 2:
			d.sky(90 + (wide if right else -wide), 1.5)
		d.hit(1)
	d.f(9, Kit.mix(Duel.LIMP, {"x": 92, "h": 296, "flip": d.foe_flip - 200}), "up")
	d.b(9, {"x": 60, "h": 306, "lean": -10, "bow": 4, "r": [2, 17], "a": 1950, "fa": [15, 16], "ba": [-12, 24], "yaw": d.facing(60)}, "up")
	d.b(3)
	d.dashes(7, 74)
	d.b(9, {"x": 60, "h": 322, "lean": -10, "bow": 4, "r": [2, 17], "a": 1950, "fa": [15, 16], "ba": [-12, 24], "yaw": d.facing(60)}, "up")
	d.freeze(40, 1.3)
	d.b(22, {"h": 326, "a": 1956}, "out")
	d.b(14)
	d.b(3, {"x": 66, "h": 296, "lean": 34, "bow": -4, "r": [15, -6], "a": 1756}, "snap")
	d.fx("bolt_fist", {"spot": [96, 292], "size": 2.6})
	d.hit(6)
	d.judgement(112)
	d.fx("ice_icicles", {"to": [30, 0], "size": 1.0, "reach": 0.7, "amount": 1.3}, -4)
	d.b(5, {"x": 62, "h": 270, "a": 1770}, "out")
	d.land(18, 34)
	d.b(8)
	_outro(d, 30, "head")
	return d


static func _seven() -> Duel:
	var d := Duel.new("ult_07_siedem_nieb", "Siedem nieb: seven blows upward leave seven crystals in the air; he falls back through all of them with the opponent on the point.")
	d.plant(0, 12, 8)
	d.sky(-26, 1.2)
	d.sky(30, 1.4, 6)
	d.fx("bolt_weapon", {"len": 620})
	d.f(8, {"lean": -8, "h": 27, "r": [10, 4], "l": [13, 6]}, "out", 2)
	d.b(26)
	d.parry()
	d.combo([["flat", 1, -10, 8, 7], ["spin", 1, -20, 10, 8]])
	d.carry(-60, 110, 30)
	d.combo([["spin", -1, 40, 10, 8]])
	d.swing("down", -1, 0, 0, 1, 4)
	d.crash(5, 130, 0.7)
	d.land(9, 80)
	d.b(8)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(0, 60, 9, 0.7)
	var sizes: Array = [0.5, 0.55, 0.6, 0.65, 0.7, 0.75, 0.85]
	var spread: Array = [0, 14, -12, 16, -14, 12, 0]
	for i in 7:
		var here: Vector2 = d.foe
		d.swing("up", -1.0 if i % 2 == 0 else 1.0, 0, 0, 1, 2)
		d.f(11, {"x": 140 + spread[i], "h": 70.0 + i * 40.0, "flip": d.foe_flip - 180}, "up")
		d.set_fly(11)
		if i > 0:
			d.crystal([here.x, here.y], sizes[i], i + 1)
	d.b(11, {"x": 116, "h": 352, "lean": -10, "bow": 4, "r": [2, 17], "a": 96, "fa": [14, 17], "ba": [-10, 24]}, "up")
	d.freeze(56, 1.2)
	d.b(16, {"h": 358, "head": 10})
	d.b(18)
	d.b(8, {"x": 134, "h": 360, "lean": 0, "bow": 0, "flip": 180, "r": [2, 12], "a": 90, "fa": [3, 30], "ba": [-3, 31]}, "io")
	d.b(8)
	# Seven crystals on the way down.
	d.f(3, Kit.mix(Duel.FOLDED, {"x": 136, "h": 306, "flip": 360.0 * floorf(d.foe_flip / 360.0)}), "snap", 2)
	d.b(4, {"h": 352}, "in")
	for i in range(6, 0, -1):
		var y: float = 30.0 + i * 40.0
		d.fx("bolt_fist", {"spot": [138, y + 14], "size": 2.4 - i * 0.12, "seed": i})
		if i % 2 == 0:
			d.sky(138 + (i - 3) * 14, 1.6)
		d.f(4, {"h": y}, "lin")
		d.b(4, {"h": y + 48}, "lin")
		d.hit(1)
	d.close_crystals()
	d.judgement(138, 0, 1.05)
	d.b(3, {"h": 82}, "lin")
	d.b(10, {"x": 82, "h": 92, "flip": 360, "lean": 8, "r": [2, 2], "a": 60, "fa": [12, 18], "ba": [-6, 24]}, "out")
	d.land(11, 26)
	d.b(10)
	_outro(d, 22, "spin")
	return d


static func _moon() -> Duel:
	var d := Duel.new("ult_08_ksiezyc_w_pelni", "Księżyc w pełni: he draws a ring of crystals in the sky, throws the opponent into it, and cuts the moon in two.")
	d.stand(12, 0, _tall(0, {"head": -14}))
	d.b(18)
	d.fx("bolt_weapon", {"len": 560})
	d.b(7, {"h": 18, "lean": 18, "bow": -4, "r": [-8, -8], "a": 30, "f": [12, 0], "b": [-14, 0], "head": 0}, "out")
	d.b(4)
	# Eight crystals on a circle round (120, 200), each drawn by the point.
	var centre := Vector2(120, 206)
	var ring: float = 84.0
	var ticks_each: int = 7
	for i in 8:
		var a: float = -PI * 0.5 - TAU * i / 8.0
		var p: Vector2 = centre + Vector2(cos(a), sin(a)) * ring
		d.b(ticks_each, {"x": centre.x + cos(a) * 34.0, "h": centre.y + sin(a) * 34.0, "lean": 0, "bow": -2, "r": [14, 2] if cos(a) >= 0.0 else [-14, 4], "a": rad_to_deg(a) + 360.0, "fa": [10, 22], "ba": [-8, 27]}, "lin" if i > 0 else "up")
		d.crystal([p.x, p.y], 0.5, i + 1, 0)
		d.fx("bolt_fist", {"spot": [p.x, p.y], "size": 0.9, "seed": i})
	d.land(13, 40)
	d.b(6)
	d.f(6, {"lean": -10, "h": 27, "head": -16, "r": [10, 6], "l": [12, 9]}, "out")
	d.combo([["flat", -1, 8, 6, 7], ["spin", -1, 20, 10, 8]])
	d.carry(250, 70, 20)
	d.combo([["spin", 1, -30, 8, 7]])
	d.swing("down", 1, 0, 0, 1, 4)
	d.crash(5, 140, 0.7)
	d.land(9, 80)
	d.pounce(46, -20)
	d.b(4)
	d.set_fly(4)
	d.swing("up", -1, 0, 0, 1, 4)
	d.f(14, Kit.mix(Duel.ARCHED, {"x": centre.x, "h": centre.y, "flip": d.foe_flip - 300}), "up")
	d.b(14, {"head": -16}, "out")
	d.f(3, Kit.mix(Duel.LIMP, {"flip": 360.0 * roundf(d.foe_flip / 360.0)}), "out")
	# From every side of the ring.
	for i in 7:
		var a: float = TAU * (i * 3 % 8) / 8.0 + PI * 0.5
		d.dart(centre.x + cos(a) * 78.0, centre.y + sin(a) * 66.0, maxi(2, 5 - i), 3)
		d.fx("bolt_fist", {"spot": [centre.x, centre.y], "size": 1.3 + i * 0.12, "seed": i + 4}, -1)
		if i % 2 == 0:
			d.sky(centre.x + (i - 3) * 8, 1.6)
		d.f(2, Kit.mix([Duel.TWISTED, Duel.ARCHED, Duel.FOLDED][i % 3], {"x": centre.x + cos(a) * 6, "h": centre.y + sin(a) * 6}), "snap", -1)
		d.hit(2)
	d.b(10, {"x": 70, "h": 322, "lean": -10, "bow": 4, "r": [2, 17], "a": 150, "fa": [15, 16], "ba": [-12, 24], "yaw": d.facing(70)}, "up")
	d.f(8, Kit.mix(Duel.LIMP, {"x": centre.x, "h": centre.y}), "out")
	d.b(28, {"h": 328, "a": 158}, "out")
	d.fx("bolt_dash", {"size": 2.0})
	d.b(4, {"x": 78, "h": 40, "lean": 36, "bow": -5, "r": [15, -6], "a": -30}, "snap")
	d.b(4, {"h": 16, "f": [96, 0], "b": [52, 0], "a": -14}, "out")
	d.close_crystals(14)
	d.b(18, {"head": 8})
	d.judgement(centre.x + 6)
	d.hit(8)
	_outro(d, 62, "turn")
	return d


static func _frozen_time() -> Duel:
	var d := Duel.new("ult_09_zamarzniety_czas", "Zamarznięty czas: the opponent freezes in the middle of his blow; blue walks round him, sets twelve crystals in the air, and lets time go.")
	d.stand(10, 0, _tall(0))
	d.b(10)
	# He attacks: a run and a leap.
	d.f(8, {"x": 100, "h": 26, "lean": 22, "fa": [14, 22], "ba": [-14, 20], "r": [-12, -4], "l": [10, 0]}, "in")
	d.f(12, {"x": 62, "h": 66, "lean": 24, "bow": 4, "fa": [16, 14], "ba": [-16, 18], "r": [-10, 16], "l": [12, 6]}, "up")
	d.b(20)
	d.b(2, {"l": [14, 8], "head": -6}, "snap")
	d.ice("ice_crystal", 330, {"air": [62, 68], "size": 1.15, "seed": 2})
	d.fx("ice_frost_ground", {"to": [20, 0], "size": 1.0, "reach": 0.9, "s": {"hold_ticks": 240}})
	d.hit(8)
	d.b(16, {"l": [4, -16], "head": 0})
	# Round him, in no hurry; every gesture leaves a crystal.
	var x: float = 0.0
	var set_down: Array = [[-34, 70], [-24, 118], [6, 150], [44, 166], [86, 166], [122, 148], [150, 112], [158, 66]]
	for i in set_down.size():
		x += 16.0
		d.b(10, {"x": x, "h": 31, "lean": 2, "f" if i % 2 == 0 else "b": [x + 9, 0], "b" if i % 2 == 0 else "f": [x - 8, 0], "R": [8, 33], "a": 89, "l": [8, 14] if i % 2 == 0 else [4, -14], "head": -8}, "lin")
		d.b(3, {"l": [14, 16]}, "snap")
		d.crystal(set_down[i], 0.42, i + 3)
		d.fx("bolt_fist", {"spot": set_down[i], "size": 0.8, "seed": i})
	d.b(12, {"x": 150, "f": [160, 0], "b": [140, 0], "l": [2, -16], "head": 0})
	d.fx("bolt_weapon", {"len": 260})
	d.b(20, {"head": 12})
	# A cut through the frozen moment, there and back.
	d.stand(8, 152, {"h": 19, "lean": 20, "bow": -3, "a": 2, "r": [-14, -8], "f": [166, 0], "b": [138, 0]}, "out")
	d.b(8)
	for i in 5:
		d.dart(-30.0 if i % 2 == 0 else 168.0, 26.0 + i * 14.0, maxi(2, 5 - i), 3)
		d.fx("bolt_fist", {"spot": [62, 66], "size": 1.4 + i * 0.2, "seed": i}, -1)
		d.sky(40 + i * 12, 1.5)
		d.hit(2)
	d.land(12, -44)
	d.b(6)
	d.stand(14, -44, _tall(-44, {"x": -44, "l": [10, 14], "head": -4}))
	d.b(20)
	d.b(2, {"l": [16, -4]}, "snap")
	d.gather_crystals(62, 68, 4)
	d.cut_ice("ice_crystal", 330, -5)
	d.f(10, Kit.mix(Duel.ARCHED, {"x": 80, "h": 190, "flip": -200}), "up", 4)
	d.fx("bolt_nova", {"spot": [64, 70], "size": 2.0}, 2)
	d.b(12, {"head": -14})
	d.f(8, Kit.mix(Duel.LIMP, {"x": 84, "h": 200, "flip": -260}), "out")
	d.b(3)
	d.set_fly(5)
	d.combo([["flat", 1, -30, 8, 7], ["spin", -1, 34, 12, 7], ["over", 1, -26, 6, 7], ["up", -1, 14, 30, 10]])
	d.freeze(44, 1.2)
	d.land(16, -44)
	d.b(8)
	d.stand(10, -44, _tall(-44, {"x": -44, "l": [10, 16], "head": -12}))
	d.b(8)
	d.b(2, {"l": [16, -6], "head": 0}, "snap")
	d.judgement(88)
	d.hit(8)
	_outro(d, -44, "bow")
	return d


static func _heart() -> Duel:
	var d := Duel.new("ult_10_serce_lodowca", "Serce lodowca: ice grows out of the opponent himself; the current runs down the spear into its heart until the glacier bursts.")
	d.stand(9, -8, {"h": 20, "lean": 18, "bow": -3, "a": 0, "r": [-14, -7], "b": [-26, 0], "f": [6, 0]}, "out")
	d.b(12)
	d.combo([["flat", -1, 14, 4, 8], ["up", -1, 4, 50, 11], ["spin", -1, 14, 10, 8], ["down", 1, -20, -20, 7]])
	d.swing("flat", -1, 0, 0, 1, 5)
	d.f(5, Kit.mix(Duel.FOLDED, {"h": 74, "flip": 360.0 * roundf(d.foe_flip / 360.0)}), "out")
	var c: Vector2 = Vector2(d.foe.x, 74)
	var hold: int = 236
	d.ice("ice_crystal", hold, {"air": [c.x, c.y], "size": 0.9, "seed": 4})
	d.ice("ice_spike", hold - 10, {"to": [c.x, 0], "size": 0.8, "reach": 0.5, "seed": 5}, 6)
	d.b(8)
	d.land(10, c.x - 78)
	d.fx("bolt_weapon", {"len": 260})
	# He pushes the current in: three times deeper, the glacier grows.
	for i in 3:
		d.stand(10, c.x - 84, {"h": 20, "lean": -6, "bow": 1, "r": [-15, -5], "a": 24, "f": [c.x - 72, 0], "b": [c.x - 102, 0]}, "out")
		d.b(8 - i * 2)
		d.b(2, {"x": c.x - 62, "h": 21, "lean": 26, "r": [15, 4], "a": 26, "f": [c.x - 46, 0], "b": [c.x - 86, 0]}, "snap")
		d.fx("bolt_fist", {"spot": [c.x, c.y], "size": 1.6 + i * 0.5, "seed": i})
		d.sky(c.x + (i - 1) * 14, 1.6 + i * 0.15)
		d.ice("ice_crystal", hold - 62 - i * 36, {"air": [c.x + (i - 1) * 26, c.y + 14 + i * 16], "size": 0.7 + i * 0.15, "seed": 8 + i})
		d.f(2, {"lean": 40 + i * 8, "head": 30}, "snap")
		d.hit(5)
		d.fx("bolt_nova", {"spot": [c.x, c.y], "size": 1.0 + i * 0.3, "len": 22})
		d.b(12, {"ring": 1.5}, "out")
	# He lets go and turns his back on it.
	d.b(12, _tall(c.x - 84, {"x": c.x - 84, "yaw": 180}))
	d.b(12, {"x": c.x - 96, "f": [c.x - 106, 0]}, "lin")
	d.b(12, {"x": c.x - 108, "b": [c.x - 114, 0]}, "lin")
	d.b(18, {"head": 14})
	d.cut_ice("ice_crystal", hold)
	d.ice("ice_burst", 26, {"spot": [c.x, 0], "size": 1.0, "reach": 0.8, "seed": 6})
	d.fx("bolt_nova", {"spot": [c.x, c.y], "size": 2.4})
	d.f(14, Kit.mix(Duel.ARCHED, {"x": c.x + 14, "h": 250, "flip": d.foe_flip - 420}), "up")
	_blow_and_wait(d, 16)
	d.b(4, {"head": -8}, "snap")
	d.f(6, Kit.mix(Duel.LIMP, {"h": 256}), "out")
	d.b(8, {"yaw": 360, "head": -16})
	d.set_fly(6)
	d.combo([["spin", -1, 30, 6, 7], ["flat", 1, -40, 8, 7], ["over", -1, 34, -10, 7], ["down", 1, -30, -14, 7], ["spin", -1, 26, 20, 7], ["up", -1, -6, 34, 10]])
	d.freeze(62, 1.35)
	d.land(16, c.x - 100)
	d.b(6)
	d.plant(c.x - 100, 16, 18)
	d.judgement(c.x + 16)
	d.hit(8)
	_outro(d, c.x - 100, "head")
	return d


## An event marker now, then [param ticks] of watching it.
static func _blow_and_wait(d: Duel, ticks: int) -> void:
	d.hits.append(d.now)
	d.b(ticks)


static func _last_snow() -> Duel:
	var d := Duel.new("ult_11_ostatni_snieg", "Ostatni śnieg: he waits with closed eyes; three attacks shatter only ice, the fourth moment is his.")
	d.stand(12, 0, _tall(0, {"head": 14}))
	d.fx("ice_hail", {"to": [-60, 0], "size": 0.4, "reach": 1.6, "amount": 0.5, "s": {"hold_ticks": 30}}, -8)
	d.b(22)
	# Three attacks: where he stood there is only ice.
	var spots: Array = [[0, 1.0], [170, -1.0], [20, 1.0]]
	var goes: Array = [180, -20, 190]
	for i in 3:
		var at: float = spots[i][0]
		var s: float = spots[i][1]
		var from: float = d.foe.x
		d.f(9, {"x": lerpf(from, at, 0.4), "h": 27, "lean": 26, "fa": [14, 20], "ba": [-16, 18], "r": [-12, 0], "l": [10, 2], "yaw": 180 if s > 0 else 0, "flip": 0}, "in")
		d.f(5, {"x": at + s * 26, "h": 30, "lean": 34, "r": [18, 0], "l": [-10, 0], "fa": [18, 20], "ba": [-22, 14]}, "snap")
		d.b(12, {"head": 10})
		d.fx("bolt_dash", {"size": 1.3})
		d.ice("ice_spike", 16, {"to": [at, 0], "size": 0.55, "reach": 0.4, "seed": i + 2}, -2)
		var to: float = goes[i]
		d.b(3, Kit.mix(Duel.FLIGHT, {"x": to, "h": 34, "yaw": d.towards(to)}), "snap")
		d.hits.append(d.now)
		d.f(8, {"x": at + s * 8, "lean": 10, "head": 14, "r": [8, -8], "l": [12, -6]}, "out")
		d.stand(6, to, _tall(to, {"x": to, "head": 12}), "out")
		d.sky(at, 1.4)
		d.b(14 - i * 2)
	# The fourth moment.
	d.fx("bolt_weapon", {"len": 420})
	d.combo([["spin", 1, -8, 8, 8], ["up", -1, 20, 80, 13], ["flat", 1, -34, 20, 7], ["over", -1, 30, 14, 8], ["spin", 1, -30, 22, 8]])
	d.swing("over", -1, 0, 0, 1, 5)
	d.crash(6, 110, 1.0)
	d.land(14, 170)
	d.drag(10, 90)
	d.combo([["flat", -1, 50, 20, 8], ["spin", -1, 40, 30, 8], ["up", -1, 10, 40, 10]])
	d.dashes(6)
	d.freeze(74, 1.2)
	d.land(15, -30)
	d.stand(8, -30, {"h": 18, "lean": 24, "bow": -4, "a": 20, "r": [-15, -6], "f": [-16, 0], "b": [-52, 0]}, "out")
	d.b(28, {"h": 17})
	d.fx("bolt_dash", {"size": 2.2})
	d.b(4, Kit.mix(THROUGH, {"x": 226, "h": 60, "a": 10}), "snap")
	d.b(9, {"x": 246, "h": 17, "lean": 18, "bow": -3, "r": [15, -4], "a": -6, "f": [264, 0], "b": [222, 0]}, "down")
	d.b(24, {"head": 12})
	d.judgement(d.foe.x)
	d.hit(8)
	_outro(d, 246, "head")
	return d


static func _tomb() -> Duel:
	var d := Duel.new("ult_12_grobowiec_wojownika", "Grobowiec wojownika: walls close round the opponent, the current jumps between them, and a mountain of ice from the sky is the lid.")
	d.b(9, _bow(0), "out")
	d.b(14)
	d.combo([["spin", -1, 6, 8, 8], ["flat", -1, 10, 6, 7], ["up", -1, 4, 70, 11], ["spin", 1, -20, 12, 7], ["flat", -1, 24, 8, 7], ["over", 1, -14, 8, 7]])
	d.swing("down", -1, 0, 0, 1, 4)
	d.crash(5, 140, 0.7)
	d.b(4)
	d.pounce(90, 10)
	d.combo([["spin", -1, -10, 6, 7]])
	d.swing("over", 1, 0, 0, 1, 4)
	d.crash(5, 140, 0.7)
	d.b(9, {"x": 30, "h": 40, "lean": 0, "bow": 0, "r": [2, 0], "a": 60, "fa": [10, 20], "ba": [-6, 26]}, "up")
	d.land(8, 0)
	d.f(16, Kit.mix(Duel.KNEELING, {"x": 142}), "io")
	d.plant(0, 8, 3)
	d.ice("ice_rampart", 330, {"to": [214, 0], "size": 0.95, "reach": 0.45, "seed": 3})
	d.hit(6)
	d.sky(214, 1.5)
	d.f(10, {"h": 28, "lean": 4, "fa": [9, 27], "ba": [-9, 27], "head": 0})
	d.b(9, {"h": 32, "lean": -6, "R": [10, 46]}, "out")
	d.b(3, {"h": 19, "lean": 16, "R": [13, 17]}, "snap")
	d.ice("ice_rampart", 310, {"to": [64, 0], "turn": 180, "size": 0.95, "reach": 0.45, "seed": 6})
	d.f(6, {"lean": -14, "h": 27, "r": [10, 8], "l": [12, 10], "head": -10}, "out")
	d.hit(6)
	d.sky(64, 1.5)
	d.fx("bolt_weapon", {"len": 330})
	d.b(12, {"h": 24})
	# Thrusts through the wall, the current inside.
	for i in 8:
		var far: bool = i % 2 == 1
		d.dart(262.0 if far else 18.0, 30.0 + (i % 3) * 14.0, maxi(3, 7 - i), 3, {"lean": 30, "x": 262.0 if far else 18.0})
		d.face(-1.0 if far else 1.0)
		d.b(4, Kit.mix(Duel.GATHERED, {"a": 6, "yaw": d.turned(0)}), "out")
		d.b(2, {"r": [18, 0], "lean": 34, "bow": -2, "x": 238.0 if far else 42.0}, "snap")
		d.fx("bolt_chain", {"angle": 180 if far else 0, "size": 1.1, "len": 18})
		d.fx("bolt_fist", {"spot": [142, 40 + (i % 3) * 8], "size": 1.4 + i * 0.12, "seed": i + 1}, 1)
		d.f(2, {"lean": -20 if far else 26, "h": 26 + i * 2, "head": 14, "r": [6, 12], "l": [10, 10]}, "snap", 0)
		d.hit(3)
	d.f(9, Kit.mix(Duel.KNEELING, {"head": 28}), "out")
	# The lid.
	d.b(10, {"x": 40, "h": 180, "lean": -4, "bow": 2, "r": [6, 14], "a": 80, "fa": [12, 20], "ba": [-8, 27], "yaw": d.facing(40)}, "up")
	d.b(8, {"x": 90, "h": 262, "a": 90, "lean": -8, "r": [4, 17]}, "out")
	d.ice("ice_crystal", 52, {"air": [140, 268], "size": 1.7, "seed": 9})
	d.b(34, {"h": 270, "head": 6})
	d.b(3, {"h": 256, "x": 96, "lean": 32, "bow": -4, "r": [15, -6], "a": -50}, "snap")
	d.fx("bolt_fist", {"spot": [138, 250], "size": 2.6})
	d.hit(6)
	d.judgement(144, 0, 1.1)
	d.cut_ice("ice_rampart", 300, 4)
	d.b(6, {"x": 90, "h": 240, "lean": 8, "a": 20}, "out")
	d.land(17, 4)
	d.b(10)
	_outro(d, 0, "bow")
	return d


static func _hundred() -> Duel:
	var d := Duel.new("ult_13_sto_pchniec", "Sto pchnięć: three calm steps, then thrusts past counting that lift the opponent off the ground; the last one carries him through a wall of ice.")
	d.stand(10, 0, _tall(0))
	for i in 3:
		d.b(13, {"x": 12.0 * (i + 1), "f" if i % 2 == 0 else "b": [12.0 * (i + 1) + 9, 0], "b" if i % 2 == 0 else "f": [12.0 * (i + 1) - 8, 0]}, "lin")
	d.fx("bolt_weapon", {"len": 480}, -10)
	d.stand(9, 34, {"h": 21, "lean": -4, "bow": 1, "r": [-14, -8], "a": 0, "f": [48, 0], "b": [20, 0]}, "out")
	d.b(12)
	var angles: Array[float] = [-6, 12, 2, 20, 8, -2, 16, 6, 24, 10]
	for i in 34:
		var a: float = angles[i % 10] + i * 0.7
		var x: float = 50.0 + i * 0.35
		d.b(2, {"x": x, "h": 23, "lean": 24, "bow": -3, "r": [15, -3 + a * 0.4], "a": a, "f": [66, 0], "b": [30, 0]}, "snap")
		var fy: float = 32.0 + i * 1.2
		d.f(1, Kit.mix(Duel.FOLDED if i % 2 == 0 else Duel.TWISTED, {"x": 122 + (i % 3) * 3, "h": fy, "flip": 0}), "snap", -1)
		if i % 2 == 0:
			d.fx("bolt_fist", {"spot": [118, fy + 6 + (i % 5) * 4 - 8], "size": 0.7 + i * 0.025, "seed": i + 1})
		if i % 6 == 3:
			d.ice("ice_crystal", 0, {"air": [122, fy], "size": 0.4 + i * 0.008, "seed": i, "s": {"air_fade_ticks": 14, "density": 0.6}})
		if i % 8 == 5:
			d.sky(122 + (i % 3) * 12, 1.4)
		d.hits.append(d.now)
		d.b(1, {"lean": 16, "r": [-4, -4 + a * 0.2]}, "lin")
	d.f(5, Kit.mix(Duel.LIMP, {"x": 128, "h": 74, "flip": 0}), "out")
	d.combo([["up", -1, 6, 70, 12], ["spin", -1, 10, 10, 7], ["over", 1, -10, -20, 7]])
	d.swing("down", -1, 0, 0, 1, 4)
	d.crash(5, 150, 0.8)
	d.land(9, 210)
	d.b(4)
	d.drag(20, 90)
	d.combo([["flat", -1, 40, 10, 8], ["spin", -1, 40, 20, 8]])
	d.dashes(6)
	d.set_fly(4)
	d.swing("over", -1, 0, 0, 1, 5)
	d.crash(5, 150, 1.0)
	d.land(12, 80)
	d.b(8)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(0, 60, 11, 0.8)
	d.b(6)
	d.freeze(34, 0.9, Duel.FOLDED)
	d.ice("ice_rampart", 70, {"to": [240, 0], "size": 1.1, "reach": 0.5, "seed": 5})
	d.land(9, 40)
	d.stand(8, 34, {"h": 18, "lean": -10, "bow": 3, "r": [-18, -5], "a": 16, "f": [50, 0], "b": [14, 0]}, "out")
	d.b(12)
	d.fx("bolt_dash", {"size": 2.2})
	d.b(3, {"x": d.foe.x - 60, "h": d.foe.y - 8, "lean": 44, "bow": -3, "r": [18, -1], "a": 6, "fa": [16, 16], "ba": [-29, 8]}, "snap")
	d.fx("bolt_fist", {"spot": [d.foe.x, d.foe.y], "size": 2.4})
	d.hit(4)
	d.f(6, Kit.mix(Duel.FOLDED, {"x": 214, "h": 46}), "lin")
	d.b(6, {"x": 154, "h": 38}, "lin")
	d.sky(214, 1.8)
	d.fx("bolt_fist", {"spot": [214, 46], "size": 2.6})
	d.hit(6)
	d.f(10, Kit.mix(Duel.LIMP, {"x": 222, "h": 40}), "in")
	d.b(5, {"x": 148, "h": 18, "lean": 24, "f": [166, 0], "b": [124, 0], "a": -4}, "out")
	d.b(16, {"head": 10})
	d.judgement(220, 0, 0.8)
	d.hit(6)
	_outro(d, 138, "turn")
	return d


static func _shadows() -> Duel:
	var d := Duel.new("ult_14_trzy_cienie", "Trzy cienie: he leaves ice where he stood and strikes from the next place already; at the end the real one comes from above.")
	d.stand(10, 0, _tall(0))
	d.b(12, {"head": 8})
	d.fx("bolt_weapon", {"len": 560})
	# Three places round the opponent, a figure of ice in each.
	for spot: Array in [[-10, 3], [60, 4], [186, 5]]:
		d.fx("bolt_dash", {"size": 1.3})
		d.ice("ice_spike", 54, {"to": [spot[0], 0], "size": 0.5, "reach": 0.35, "seed": spot[1]}, 2)
		d.b(3, Kit.mix(Duel.FLIGHT, {"x": spot[0], "h": 34, "yaw": d.towards(spot[0])}), "snap")
		d.sky(spot[0], 1.3)
		d.stand(6, spot[0], {"h": 22, "lean": 14, "a": 10}, "out")
		d.b(6)
	d.f(10, {"lean": -8, "head": -14, "r": [9, 5], "l": [12, 8], "h": 27}, "out")
	d.combo([["flat", 1, -10, 6, 6], ["spin", -1, 10, 8, 6], ["up", 1, 4, 60, 10], ["flat", -1, 26, 6, 6], ["down", 1, -26, 10, 6], ["spin", -1, 24, 12, 6],
		["over", 1, -24, 10, 6], ["flat", -1, 24, 12, 6], ["up", 1, -10, 26, 8], ["spin", -1, 10, 12, 6], ["spin", 1, -10, 12, 6]])
	d.swing("over", -1, 0, 0, 1, 5)
	d.crash(5, 130, 1.2)
	d.sky(100, 1.6, 4)
	d.sky(160, 1.6, 8)
	d.land(14, 40)
	d.b(12)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(0, 176, 15, 1.3)
	d.b(10, {"head": -10})
	d.set_fly(5)
	d.combo([["flat", -1, 40, -10, 7], ["flat", 1, -50, -10, 7], ["spin", -1, 30, -10, 7]])
	d.swing("down", 1, 0, 0, 1, 4)
	d.crash(5, 116, 1.0)
	d.land(12, 60)
	d.pounce(176, 14)
	d.b(6)
	d.freeze(82, 1.25)
	d.dart(214, 170, 3, 3)
	d.fx("bolt_fist", {"spot": [130, 178], "size": 1.8})
	d.hit(2)
	d.dart(44, 190, 3, 3)
	d.fx("bolt_fist", {"spot": [130, 178], "size": 2.0})
	d.hit(2)
	d.dart(120, 330, 3, 4, {"lean": 0, "r": [2, 14], "a": 90, "fa": [12, 18], "ba": [-8, 26]})
	d.b(22, {"h": 334, "head": 12, "yaw": d.facing(120)})
	d.b(8, {"flip": 180, "lean": 0, "bow": 0, "r": [2, 12], "a": 90, "fa": [3, 30], "ba": [-3, 31]})
	d.b(18)
	d.b(4, {"x": 128, "h": 236}, "in")
	d.fx("bolt_fist", {"spot": [130, 186], "size": 2.6})
	d.hit(5)
	d.judgement(132, 0, 1.0)
	d.b(4, {"h": 82}, "lin")
	d.b(9, {"x": 70, "h": 92, "flip": 360, "lean": 8, "r": [2, 2], "a": 60, "fa": [12, 18], "ba": [-6, 24]}, "out")
	d.land(11, 16)
	d.b(8)
	_outro(d, 12, "spin")
	return d


static func _chase() -> Duel:
	var d := Duel.new("ult_15_poscig", "Pościg: a road of ice runs ahead of him, he rides it with the opponent on the point, throws him off its end and catches him in the air.")
	d.stand(9, -40, {"h": 19, "lean": 18, "bow": -3, "a": 4, "r": [-14, -7], "f": [-26, 0], "b": [-58, 0], "x": -40}, "out")
	d.fx("bolt_weapon", {"len": 520})
	d.sky(-40, 1.5)
	d.b(18, {"h": 18})
	d.fx("ice_shards", {"to": [-10, 0], "size": 0.6, "reach": 1.1, "s": {"hold_ticks": 70}})
	d.b(8, {"x": 40, "h": 21, "lean": 30, "r": [12, -4], "a": 0, "f": [58, 0], "b": [16, 0]}, "in")
	d.b(4, {"x": 62, "f": [80, 0], "b": [38, 0], "r": [17, -2]}, "snap")
	d.f(3, Kit.mix(Duel.FOLDED, {"x": 122, "h": 36}), "snap", -2)
	d.fx("bolt_fist", {"spot": [118, 40], "size": 1.8})
	d.hit(4)
	# The ride, there and back on ice, sparks from the sky behind him.
	d.f(14, {"x": 264, "h": 40}, "lin")
	d.b(14, {"x": 204, "f": [222, 0], "b": [180, 0]}, "lin")
	for i in 4:
		d.sky(100 + i * 34, 1.3, -12 + i * 4)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.fx("bolt_fist", {"spot": [262, 50], "size": 1.8})
	d.f(13, Kit.mix(Duel.ARCHED, {"x": 190, "h": 128, "flip": -320}), "up")
	d.hit(3)
	d.set_fly(10)
	d.combo([["flat", 1, -60, 16, 8], ["flat", 1, -60, 18, 8], ["spin", 1, -40, -20, 8]])
	d.swing("down", 1, 0, 0, 1, 4)
	d.crash(5, 10, 0.9)
	d.fx("ice_shards", {"to": [20, 0], "size": 0.7, "reach": 1.1, "seed": 4, "s": {"hold_ticks": 60}}, 4)
	d.land(13, 74)
	d.b(8)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(10, 80, 12, 0.9)
	d.b(6)
	d.combo([["flat", -1, 50, 14, 8], ["spin", -1, 50, 10, 8]])
	d.carry(262, 120, 30)
	d.combo([["spin", 1, -30, 4, 7]])
	d.swing("down", 1, 0, 0, 1, 4)
	d.crash(5, 76, 0.8)
	d.land(9, 10)
	d.b(6)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(10, 90, 12, 0.9)
	d.combo([["flat", -1, 40, 22, 8], ["spin", -1, 40, 24, 8], ["up", -1, 40, 60, 10], ["over", 1, -40, 10, 8], ["spin", 1, -40, 14, 8]])
	d.dashes(5)
	d.freeze(56, 1.2)
	d.land(16, 40)
	# The road goes up to him.
	d.ice("ice_spikes", 60, {"to": [70, 0], "size": 1.0, "reach": 0.5, "s": {"rhythm": 0}})
	d.stand(8, 36, {"h": 18, "lean": 22, "bow": -4, "a": 40, "r": [-14, -7], "f": [50, 0], "b": [18, 0]}, "out")
	d.b(20)
	var t: Vector2 = d.foe
	d.fx("bolt_dash", {"size": 2.0})
	d.b(4, {"x": t.x + 30, "h": t.y + 66, "lean": 40, "r": [17, 2], "a": 48, "fa": [14, 18], "ba": [-26, 14]}, "snap")
	d.fx("bolt_fist", {"spot": [t.x, t.y], "size": 2.2}, -2)
	d.b(8, {"x": t.x + 48, "h": t.y + 84, "lean": -8, "bow": 4, "r": [2, 17], "a": 150, "yaw": d.towards(-999)}, "out")
	d.b(10)
	d.b(3, {"x": t.x + 40, "h": t.y + 40, "lean": 34, "bow": -4, "r": [15, -6], "a": -40}, "snap")
	d.fx("bolt_fist", {"spot": [t.x, t.y], "size": 2.6})
	d.hit(6)
	d.judgement(t.x - 10)
	d.b(6, {"h": t.y + 30, "a": -10, "lean": 16}, "out")
	d.land(15, t.x + 74)
	d.b(8)
	_outro(d, t.x + 74, "head")
	return d


static func _seasons() -> Duel:
	var d := Duel.new("ult_16_taniec_czterech_por", "Taniec czterech pór: four poses, four kinds of ice, four ways to throw him; then all of them at once.")
	d.b(10, _bow(0), "out")
	d.b(14)
	d.fx("bolt_weapon", {"len": 600}, 10)
	# Spring: from below.
	d.b(10, {"x": 14, "h": 20, "lean": 14, "bow": -3, "yaw": 360, "r": [6, -9], "a": -30, "f": [30, 0], "b": [-8, 0], "g": 12, "grip": true, "head": 0}, "io")
	d.b(8)
	d.ice("ice_shards", 40, {"to": [50, 0], "size": 0.7, "reach": 0.6})
	d.combo([["up", -1, 4, 40, 10], ["spin", -1, 16, 10, 8]])
	d.crash(8, 160, 0.4)
	# Summer: thunder on the ground.
	d.land(12, 70)
	d.f(14, Kit.mix(Duel.KNEELING, {"x": 164}))
	d.b(10, {"h": 31, "lean": -8, "bow": 3, "R": [8, 46], "a": 90}, "out")
	d.b(6)
	d.b(3, {"h": 18, "lean": 20, "bow": -4, "r": [14, -4], "a": -12}, "snap")
	for i in 3:
		d.sky(110 + i * 27, 1.4 + i * 0.15, i * 4)
	d.f(9, Kit.mix(Duel.ARCHED, {"x": 206, "h": 60, "flip": -180}), "up", 6)
	d.f(7, Kit.mix(Duel.LYING, {"x": 224, "flip": -360}), "in")
	d.hit(20)
	# Autumn: icicles like leaves, he passes between them.
	d.b(8, {"yaw": d.turned(180), "x": 88, "h": 30, "lean": 0, "bow": 1, "r": [6, 14], "a": 70, "f": [98, 0], "b": [78, 0]}, "out")
	d.fx("ice_icicles", {"to": [130, 0], "size": 0.8, "reach": 0.5, "amount": 1.6, "s": {"hold_ticks": 26}}, -4)
	d.f(14, {"h": 28, "lean": 10, "head": 10, "fa": [9, 26], "ba": [-9, 27], "x": 220, "r": [6, -8], "l": [10, -6], "flip": -360}, "io")
	d.b(18)
	d.dart(270, 40, 5, 4)
	d.fx("bolt_fist", {"spot": [220, 40], "size": 1.8}, -2)
	d.f(2, Kit.mix(Duel.TWISTED, {"x": 214, "h": 40}), "snap", -2)
	d.hit(3)
	d.f(9, {"x": 150, "h": 66}, "out")
	d.set_fly(9)
	d.combo([["spin", 1, -20, 20, 8], ["over", 1, -10, -10, 7]])
	d.crash(7, 104, 0.8)
	d.land(12, 160)
	d.pounce(100, 0)
	d.combo([["spin", -1, 30, 14, 7], ["flat", 1, -40, 10, 7], ["over", -1, 20, 10, 7]])
	d.swing("down", 1, 0, 0, 1, 4)
	d.crash(6, 104, 0.9)
	d.land(13, 180)
	d.b(6)
	# Winter: everything stands still.
	d.stand(10, 180, {"h": 17, "lean": 30, "bow": -4, "a": 10, "r": [-10, -10], "f": [194, 0], "b": [162, 0]}, "out")
	d.b(6)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(4, 170, 16, 1.5)
	d.b(12, {"head": -12})
	d.dashes(8)
	d.freeze(76, 1.4)
	d.land(14, 180)
	d.stand(12, 180, _tall(180, {"x": 180}))
	d.b(8, {"head": -14})
	# All four at once.
	d.ice("ice_crown", 50, {"spot": [110, 0], "size": 0.7, "reach": 0.8, "seed": 3})
	d.ice("ice_crystal", 44, {"air": [40, 130], "size": 0.8, "seed": 5}, 6)
	d.ice("ice_crystal", 40, {"air": [176, 230], "size": 0.8, "seed": 6}, 10)
	d.fx("bolt_storm", {"to": [30, 0], "size": 1.1, "len": 40}, 6)
	d.b(30, {"R": [8, 46], "lean": -6, "head": -18})
	d.b(3, {"h": 19, "lean": 18, "bow": -4, "head": 4, "R": [13, 17], "f": [193, 0], "b": [164, 0]}, "snap")
	d.judgement(112, 0, 0.9)
	d.hit(8)
	_outro(d, 180, "bow")
	return d


static func _glacier_spear() -> Duel:
	var d := Duel.new("ult_17_wlocznia_lodowca", "Włócznia lodowca: ice grows over the spear until the weapon is bigger than he is; three great blows, then he throws the mountain itself.")
	d.stand(12, 0, {"h": 32, "lean": -8, "bow": 3, "head": -10, "r": [4, 17], "a": 88, "f": [9, 0], "b": [-10, 0]}, "out")
	d.fx("bolt_weapon", {"len": 60})
	d.sky(4, 1.6, 6)
	d.ice("ice_crystal", 62, {"air": [8, 128], "size": 0.9, "seed": 3}, 10)
	d.f(10, {"lean": -8, "head": -16, "h": 27, "r": [9, 5], "l": [12, 8]}, "out", 12)
	d.b(44, {"h": 31})
	# First blow: down.
	d.b(4, {"x": 50, "h": 21, "lean": 32, "bow": -4, "r": [15, -6], "a": -14, "head": 4, "f": [68, 0], "b": [26, 0]}, "snap")
	d.ice("ice_wave", 60, {"to": [104, 0], "size": 0.9, "reach": 0.7})
	d.fx("bolt_fist", {"spot": [112, 34], "size": 2.0})
	d.f(13, Kit.mix(Duel.ARCHED, {"x": 140, "h": 104, "flip": -330}), "up")
	d.hit(7)
	# Second: rising, the ice follows the point.
	d.b(7, {"x": 78, "h": 60, "lean": 10, "bow": -3, "r": [-10, -8], "a": -40, "fa": [13, 14], "ba": [-8, 22]}, "up")
	d.b(3, {"x": 92, "h": 96, "lean": -14, "bow": 5, "r": [9, 16], "a": 112}, "snap")
	d.ice("ice_crystal", 30, {"air": [140, 118], "size": 1.0, "seed": 5})
	d.fx("bolt_fist", {"spot": [140, 112], "size": 2.2})
	d.sky(140, 1.6)
	d.f(14, Kit.mix(Duel.LIMP, {"x": 150, "h": 214, "flip": -700}), "up")
	d.hit(5)
	# Third: a full turn that throws him across the sky.
	d.dart(98, 212, 6, 4)
	d.b(6, {"yaw": d.turned(360), "r": [16, 0], "a": -2, "lean": 16}, "lin")
	d.ice("ice_crystal", 26, {"air": [150, 214], "size": 1.1, "seed": 6})
	d.fx("bolt_fist", {"spot": [150, 214], "size": 2.4})
	d.f(8, Kit.mix(Duel.TWISTED, {"x": 246, "h": 150, "flip": -900}), "lin")
	d.hit(5)
	d.crash(6, 262, 1.2)
	d.sky(262, 1.8, 6)
	d.land(16, 60)
	d.b(16)
	d.b(3, {"h": 30, "lean": -12, "bow": 4, "r": [8, 16], "a": 104}, "snap")
	d.erupt(-50, 96, 13, 1.0)
	d.b(6)
	d.combo([["spin", -1, 20, 14, 7], ["flat", 1, -50, 12, 7], ["over", -1, 30, 10, 7], ["up", 1, -20, 40, 10], ["spin", -1, 30, 10, 7], ["flat", 1, -20, 6, 7]])
	d.swing("over", -1, 0, 0, 1, 5)
	d.crash(6, 262, 1.0)
	d.land(16, 60)
	d.b(6)
	d.f(20, Kit.mix(Duel.KNEELING, {"x": 262}), "io")
	# The throw.
	d.b(12, {"x": 52, "h": 150, "lean": -20, "bow": 5, "r": [-16, 10], "a": -20, "l": [16, 6], "fa": [16, 18], "ba": [-16, 20]}, "up")
	d.ice("ice_crystal", 36, {"air": [78, 226], "size": 1.5, "seed": 8}, -6)
	d.b(10, {"h": 206, "lean": -30, "bow": 6, "r": [-20, 8], "a": -36}, "out")
	d.b(20, {"h": 210})
	d.b(3, {"x": 64, "h": 200, "lean": 34, "bow": -5, "r": [16, 4], "a": -40, "l": [-8, -8]}, "snap")
	d.fx("bolt_fist", {"size": 2.6})
	d.b(4, {"x": 70, "h": 190, "lean": 50, "r": [12, -14], "W": [236, 66], "a": -44}, "lin")
	d.f(2, Kit.mix(Duel.FOLDED, {"h": 20, "x": 264}), "snap", -2)
	d.sky(262, 1.9)
	d.ice("ice_spike", 60, {"to": [262, 0], "size": 1.1, "reach": 0.5, "seed": 9})
	d.b(8, {"h": 170, "lean": 20, "W": [236, 66]}, "out")
	d.b(14, {"x": 74, "h": 31, "lean": 10, "bow": -2, "r": [4, -10], "l": [6, -8], "fa": [9, 25], "ba": [-9, 27]}, "down")
	d.b(4, {"h": 18, "lean": 20, "f": [88, 0], "b": [56, 0]}, "out")
	d.b(12, {"h": 31, "lean": 0, "bow": 0, "head": -6, "r": [4, -14], "l": [2, -18], "f": [82, 0], "b": [66, 0]})
	d.b(16, {"r": [10, 17]})
	d.b(2, {"r": [16, -4]}, "snap")
	d.judgement(262, 0, 0.8)
	d.b(26)
	d.fx("bolt_dash", {"size": 1.6})
	d.b(3, {"x": 214, "f": [222, 0], "b": [204, 0], "r": [12, 4], "l": [2, -16]}, "snap")
	d.b(6, {"hold": true, "grip": true, "r": [6, 0], "a": 90}, "out")
	_outro(d, 210, "turn")
	return d


static func _eye() -> Duel:
	var d := Duel.new("ult_18_oko_burzy", "Oko burzy: he sits down in the middle of the stage while the storm keeps the opponent away; then he stands up and the whole storm has one point.")
	d.stand(16, 60, Kit.mix(SITTING, {"x": 60, "f": [73, 0], "b": [43, 3]}))
	d.f(10, {"x": 160, "lean": 6, "fa": [9, 26], "ba": [-9, 27]}, "io", -14)
	d.fx("ice_frost_ground", {"to": [70, 0], "size": 1.0, "reach": 0.8, "s": {"hold_ticks": 160}})
	d.fx("bolt_cage", {"spot": [60, 0], "size": 1.6})
	d.b(16, {"head": 12})
	# He tries four times.
	var tries: Array = [[104, "bolt"], [120, "ice"], [-6, "bolt"], [18, "ice"]]
	for i in 4:
		var x: float = tries[i][0]
		var right: bool = x > 60
		var away: float = 1.0 if right else -1.0
		if i == 2:
			d.f(11, Kit.mix(Duel.TWISTED, {"x": 60, "h": 120, "flip": 0, "yaw": 180}), "up")
			d.f(10, {"x": -40, "h": 28, "lean": 6, "fa": [10, 26], "ba": [-9, 27], "yaw": 0, "bow": 0, "head": 0}, "down")
			d.b(22, {"head": 6})
		d.f(8, {"x": x, "h": 30, "lean": 28, "fa": [15, 20], "ba": [-15, 18], "r": [14, 2], "l": [10, 6], "head": 0, "flip": 0}, "in")
		d.b(9)
		if tries[i][1] == "bolt":
			d.sky(x, 1.7)
		else:
			d.ice("ice_spike", 24, {"to": [x + away * 6, 0], "size": 0.8, "reach": 0.4, "seed": i + 2}, -2)
		d.f(2, Kit.mix(Duel.ARCHED, {"x": x + away * 8, "h": 40}), "snap", 0)
		d.f(10, {"x": x + away * 52, "h": 28, "lean": -10, "fa": [12, 25], "ba": [-10, 27], "bow": 0, "head": -8, "r": [8, 2], "l": [12, 4]}, "out")
		d.hit(3)
		d.b(14 - i)
	# He stands up.
	d.fx("bolt_weapon", {"len": 420})
	d.fx("bolt_storm", {"to": [-30, 0], "size": 1.2, "len": 70})
	d.b(18, _tall(60, {"x": 60, "head": 0}))
	d.b(12)
	d.combo([["flat", 1, -4, 8, 7], ["up", 1, 40, 80, 13], ["spin", -1, 30, 14, 7], ["over", 1, -28, 12, 7], ["flat", -1, 34, 16, 7], ["spin", 1, -30, 18, 7], ["up", -1, 20, 40, 11]])
	d.dashes(6)
	d.set_fly(4)
	d.swing("over", -1, 0, 0, 1, 5)
	d.crash(6, 156, 1.1)
	d.land(14, 90)
	d.pounce(170, 0)
	d.b(6)
	d.freeze(84, 1.4)
	d.land(16, 60)
	d.b(6)
	d.stand(14, 60, Kit.mix(SITTING, {"x": 60, "f": [73, 0], "b": [43, 3], "head": 10}))
	d.b(26)
	d.b(3, {"h": 28, "lean": -10, "bow": 4, "r": [8, 16], "a": 80, "f": [70, 0], "b": [48, 0], "head": -12}, "snap")
	d.fx("bolt_cage", {"spot": [d.foe.x, 0], "size": 1.8}, -4)
	d.b(8)
	d.b(2, {"h": 19, "lean": 24, "bow": -4, "r": [15, -4], "a": -10, "head": 0}, "snap")
	d.judgement(d.foe.x, 0, 1.0)
	d.hit(8)
	_outro(d, 56, "head")
	return d


static func _dragon() -> Duel:
	var d := Duel.new("ult_19_smok_zimy", "Smok zimy: a wave of ice winds over the stage like a dragon, carries the opponent, throws him into the sky, and closes round him as a crown.")
	d.b(12)
	d.parry()
	d.combo([["flat", 1, -10, 6, 7], ["spin", 1, -10, 10, 8]])
	d.swing("over", -1, 0, 0, 1, 4)
	d.crash(5, 110, 0.5)
	d.land(13, -20)
	d.f(16, Kit.mix(Duel.KNEELING, {"x": 116}))
	d.f(10, {"h": 28, "lean": 4, "head": 0, "fa": [9, 27], "ba": [-9, 27]})
	d.plant(-20, 12, 6)
	d.fx("bolt_weapon", {"len": 560})
	d.sky(-20, 1.6)
	d.b(18, {"h": 21})
	# The dragon wakes: along the ground, under him, up.
	d.fx("ice_wave", {"to": [10, 0], "size": 0.8, "reach": 0.8, "s": {"hold_ticks": 10}})
	d.f(8, {"lean": -14, "h": 27, "r": [11, 6], "l": [13, 9], "head": -12}, "out", 4)
	d.f(12, Kit.mix(Duel.ARCHED, {"x": 180, "h": 70, "flip": -180}), "up")
	d.b(24, {"h": 24, "lean": 10})
	d.hits.append(d.now)
	# It carries him: a body of crystals in the air, he runs along its back.
	var body: Array = [[196, 92], [220, 134], [196, 176], [150, 196], [100, 188], [54, 204], [22, 240], [58, 278], [110, 286]]
	d.b(6, {"x": 10, "h": 18, "lean": 20, "r": [-12, -6], "a": 10, "f": [24, 0], "b": [-8, 0]}, "out")
	d.dart(140, 90, 0, 4)
	for i in body.size():
		var p: Array = body[i]
		d.f(9, Kit.mix([Duel.LIMP, Duel.TWISTED, Duel.ARCHED][i % 3], {"x": p[0], "h": p[1] + 8, "flip": d.foe_flip - 70}), "lin")
		d.ice("ice_crystal", 46 + (body.size() - i) * 4, {"air": [p[0], p[1] - 8], "size": 0.55 + i * 0.05, "seed": i + 2}, 4)
		var from: Array = body[maxi(0, i - 1)]
		d.b(9, {"x": lerpf(from[0], p[0], 0.4), "h": lerpf(from[1], p[1], 0.4) + 34, "lean": 24, "bow": -2, "r": [12 if i % 2 == 0 else -8, 0], "a": -10 if i % 2 == 0 else 150, "fa": [16, 18] if i % 2 == 0 else [-12, 24], "ba": [-16, 22] if i % 2 == 0 else [14, 18], "yaw": d.towards(p[0])}, "lin")
		if i % 2 == 0:
			d.fx("bolt_fist", {"spot": [p[0], p[1] + 8], "size": 1.3 + i * 0.08, "seed": i})
		if i % 3 == 1:
			d.sky(p[0], 1.7)
		d.hit(1)
	d.set_fly(4)
	d.swing("over", -1, 0, 0, 1, 5)
	d.crash(6, 120, 1.2)
	d.land(16, 60)
	d.b(4)
	d.drag(226, 90)
	d.combo([["spin", 1, -40, 16, 8]])
	d.carry(0, 100, 50)
	d.combo([["flat", -1, 20, 20, 8], ["up", -1, 4, 40, 10]])
	d.freeze(62, 1.3)
	d.b(12, {"x": d.foe.x - 40, "h": d.foe.y + 62, "lean": -10, "bow": 4, "r": [2, 17], "a": 150, "yaw": d.facing(d.foe.x - 40), "head": 4}, "up")
	d.b(28, {"a": 158})
	d.b(3, {"x": d.foe.x - 36, "h": d.foe.y + 22, "lean": 34, "bow": -4, "r": [15, -6], "a": -40}, "snap")
	d.fx("bolt_fist", {"spot": [d.foe.x, d.foe.y], "size": 2.6})
	d.hit(6)
	d.judgement(d.foe.x + 4, 0, 1.25)
	d.b(8, {"lean": 10, "a": 10, "r": [2, 2]}, "out")
	d.land(19, 0)
	d.b(12)
	_outro(d, -4, "spin")
	return d


static func _winters_end() -> Duel:
	var d := Duel.new("ult_20_koniec_zimy", "Koniec zimy: the whole ground freezes; every step he takes throws the opponent onto the next spike, and one last blow sends all the ice into the sky.")
	d.b(10, _bow(0), "out")
	d.b(18)
	d.b(9, {"x": -2, "h": 17, "lean": 8, "bow": -1, "head": 0, "f": [13, 0], "b": [-18, 3], "R": [-9, 30], "a": 80, "g": 14, "l": [12, 8]}, "out")
	d.b(3, {"h": 16, "lean": 42, "bow": -3, "R": [-6, 26], "a": 84, "L": [22, 1]}, "snap")
	d.fx("ice_frost_ground", {"to": [20, 0], "size": 1.1, "reach": 1.2, "s": {"hold_ticks": 320}})
	d.sky(24, 1.6)
	d.f(8, {"lean": 14, "h": 26, "r": [10, -10], "l": [6, 8], "head": 10}, "out", 8)
	d.hit(4)
	d.b(22, {"lean": 38})
	d.fx("bolt_weapon", {"len": 520})
	d.b(14, _tall(0, {"x": 0, "l": [2, -16]}))
	# Five steps, five spikes.
	var to: Array = [[150, 70], [84, 92], [172, 112], [96, 136], [160, 160]]
	for i in 5:
		var x: float = 14.0 + i * 13.0
		d.b(8, {"x": x, "h": 31, "lean": 2, "f" if i % 2 == 0 else "b": [x + 11, 5], "R": [8, 38]}, "out")
		d.b(3, {"h": 28, "f" if i % 2 == 0 else "b": [x + 11, 0], "R": [9, 28]}, "snap")
		d.ice("ice_spike", 60, {"to": [d.foe.x, 0], "size": 0.6 + d.foe.y / 260.0, "reach": 0.4, "seed": i + 2})
		if i % 2 == 1:
			d.sky(d.foe.x, 1.6)
		d.fx("bolt_fist", {"spot": [d.foe.x, maxf(20.0, d.foe.y - 10)], "size": 1.4 + i * 0.12, "seed": i})
		d.hit(2)
		d.f(12, Kit.mix(Duel.ARCHED if i % 2 == 0 else Duel.TWISTED, {"x": to[i][0], "h": to[i][1], "flip": d.foe_flip - 300}), "up")
	d.b(9)
	d.b(5, {"h": 18, "lean": 20, "bow": -4, "r": [-10, -8], "a": 40, "f": [80, 0], "b": [48, 0]}, "out")
	d.combo([["spin", -1, 20, 14, 7], ["flat", 1, -40, 10, 7], ["over", -1, 30, 12, 7], ["down", 1, -20, 0, 7], ["spin", -1, 10, 16, 7]])
	d.swing("over", 1, 0, 0, 1, 5)
	d.crash(5, 124, 1.0)
	d.land(15, 60)
	d.pounce(120, 0)
	d.combo([["spin", 1, -20, 10, 7], ["flat", -1, 40, 10, 7]])
	d.dashes(6)
	d.set_fly(4)
	d.swing("over", 1, 0, 0, 1, 5)
	d.crash(5, 124, 1.3)
	d.land(15, 20)
	d.b(14)
	# The end of winter: everything goes up.
	d.b(16, _tall(18, {"x": 18, "h": 32.5, "R": [9, 47], "lean": -6, "head": -10}))
	d.b(20)
	d.b(3, {"h": 17, "lean": 20, "bow": -5, "R": [13, 17], "head": 6, "f": [32, 0], "b": [0, 0]}, "snap")
	d.ice("ice_crown", 26, {"spot": [124, 0], "size": 0.8, "reach": 0.9, "seed": 4})
	d.f(17, Kit.mix(Duel.LIMP, {"x": 128, "h": 236, "flip": d.foe_flip - 380}), "up", 2)
	var shards: Array = [[60, 90], [196, 104], [84, 170], [178, 186], [44, 226], [214, 250], [128, 130]]
	for i in shards.size():
		d.ice("ice_crystal", 58 - i * 3, {"air": shards[i], "size": 0.5 + (i % 3) * 0.12, "seed": i + 5}, 4 + i * 3)
		d.sky(shards[i][0], 1.4 + (i % 3) * 0.15, 14 + i * 5)
	d.hit(6)
	d.b(34, {"h": 20, "head": -16})
	d.b(9, {"h": 31, "lean": -8, "bow": 3, "R": [9, 44]}, "out")
	d.b(3, {"h": 17, "lean": 20, "bow": -5, "R": [13, 17], "head": 4}, "snap")
	d.judgement(130, 0, 1.1)
	d.hit(8)
	_outro(d, 16, "bow")
	return d
