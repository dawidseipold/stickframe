extends RefCounted
## Blue's taunts, entrances and victories (#231): six slots, five ways each, no effects and no aura
## (storyboards approved by Dawid 2026-12-22). Calm and respectful, never mocking. Key format:
## variant_kit.gd.

const Kit := preload("res://tools/variants/variant_kit.gd")
const TALL: Dictionary = {"h": 31.5, "lean": 0.0, "bow": 0.0, "head": 0.0, "f": [5, 0], "b": [-6, 0], "R": [8, 33], "a": 89.0, "g": 13.0}
const BOW: Dictionary = {"h": 31.0, "lean": 48.0, "bow": -4.0, "head": 12.0, "f": [4, 0], "b": [-4, 0], "r": [-4, -14], "a": 34.0, "g": -10.0}


static func clips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_bows(out)
	_invitations(out)
	_shows(out)
	_silences(out)
	_entrances(out)
	_victories(out)
	return out


static func _bows(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("taunt_bow_1_krotki", "A short bow.", [[8, TALL, "out"], [7, {"lean": 24, "bow": -2, "head": 8, "r": [5, -12], "a": 84}, "out"], [7, {}], [9, TALL]], {"back": 10}),
		Kit.seq("taunt_bow_2_gleboki", "A deep bow, the spear behind his back.", [[12, Kit.mix(BOW, {"lean": 4, "bow": 0, "head": 0}), "out"], [12, BOW, "out"], [22, {"lean": 50}], [15, {"lean": 2, "bow": 0, "head": 0}]], {"back": 12}),
		Kit.seq("taunt_bow_3_glowa", "Only the head.", [[8, TALL, "out"], [6, {"head": 26}, "out"], [11, {"head": 28}], [9, {"head": 0}]], {"back": 10}),
		Kit.seq("taunt_bow_4_dlon_na_piersi", "A hand on his chest.", [[10, Kit.mix(TALL, {"l": [7, -7]}), "out"], [11, {"lean": 30, "bow": -3, "head": 10, "l": [7, -8], "r": [4, -13], "a": 80}, "out"], [15, {}], [12, Kit.mix(TALL, {"l": [7, -7]})]], {"back": 11}),
		Kit.seq("taunt_bow_5_w_polowie", "He stops halfway: the eyes stay on the opponent.", [[9, TALL, "out"], [7, {"lean": 20, "head": -6, "r": [5, -12], "a": 85}, "out"], [26, {"lean": 21, "head": -10}], [7, {"lean": 32, "head": 8}, "out"], [6, {}], [10, TALL]], {"back": 10}),
	])


static func _invitations(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("taunt_invite_1_dlon", "An open hand: please.", [[10, Kit.mix(TALL, {"l": [2, -16]}), "out"], [9, {"l": [21, -4], "lean": 5}, "out"], [18, {"l": [21, -3]}], [9, {"l": [2, -16], "lean": 0}]], {"back": 10}),
		Kit.seq("taunt_invite_2_grot_opada", "The point sinks to the ground: come.", [[14, {"h": 31, "lean": 2, "r": [6, -10], "a": -26, "g": 12, "f": [7, 0], "b": [-8, 0]}], [22, {"a": -27, "head": 4}], [6, {"head": 0}]], {"back": 12}),
		Kit.seq("taunt_invite_3_miejsce", "A step back; he makes room.", [[9, {"x": -9, "b": [-27, 0], "h": 29, "r": [4, -10], "a": 60}], [9, {"x": -18, "f": [-11, 0], "h": 31, "lean": 0, "l": [18, -8], "r": [-4, -14], "a": 80}, "out"], [18, {"l": [20, -9], "lean": 6}], [12, Kit.guard(-18)]], {"back": false}),
		Kit.seq("taunt_invite_4_skinienie", "One nod.", [[8, TALL, "out"], [5, {"head": -8}, "out"], [5, {"head": 20}, "out"], [6, {"head": 0}], [12, {}]], {"back": 10}),
		Kit.seq("taunt_invite_5_linia", "He draws a line on the ground in front of him: up to here.", [[9, {"h": 25, "lean": 24, "bow": -2, "r": [4, -9], "a": -34, "g": 11, "f": [12, 0], "b": [-11, 0]}, "out"], [12, {"r": [16, -7], "a": -28, "lean": 28}], [5, {}], [12, Kit.mix(TALL, {"f": [9, 0], "b": [-9, 0]})], [12, {}]], {"back": 10}),
	])


static func _shows(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("taunt_spear_1_mlynek", "A windmill in front of him.", [[7, {"h": 31, "lean": -2, "r": [6, 20], "a": 90, "g": 7, "f": [8, 0], "b": [-8, 0]}, "out"], [10, {"a": 360}, "in"], [8, {"a": 720}, "lin"], [8, {"a": 1080}, "lin"], [8, {"a": 1170, "r": [6, 10]}, "out"], [10, {"R": [8, 34], "a": 1169, "g": 13}, "out"], [12, {}]], {"back": 10}),
		Kit.seq("taunt_spear_2_kark", "Round the nape of his neck and back into the hand.", [[8, {"h": 31, "lean": 2, "r": [8, 6], "a": 90, "g": 9}, "out"], [9, {"r": [-1, 10], "a": 178, "lean": 8, "head": 8}], [10, {"r": [-6, 6], "a": 356, "yaw": 0}, "lin"], [8, {"r": [8, 4], "a": 450, "lean": 0, "head": 0}, "out"], [10, {"R": [8, 34], "a": 449, "g": 13}, "out"], [10, {}]], {"back": 10}),
		Kit.seq("taunt_spear_3_z_reki_do_reki", "From hand to hand without looking.", [[8, {"h": 31, "lean": 0, "r": [10, -4], "a": 86, "l": [-8, -10]}, "out"], [7, {"W": [2, 52], "a": 60, "r": [4, -14], "l": [-6, -4]}], [7, {"W": [-12, 40], "a": 100, "l": [-10, -8], "r": [2, -18]}, "out"], [9, {"a": 96}], [7, {"W": [2, 54], "a": 120, "l": [-4, -6], "r": [6, -8]}], [6, {"hold": true, "r": [10, -4], "a": 88, "l": [-4, -16]}, "out"], [10, {}]], {"back": 12}),
		Kit.seq("taunt_spear_4_podrzut", "Up, one turn, caught without raising his eyes.", [[8, {"h": 28, "lean": 4, "r": [9, -10], "a": 84, "g": 10}, "out"], [3, {"h": 31.5, "r": [9, 10], "a": 92}, "snap"], [13, {"W": [11, 112], "a": 270, "r": [6, -10], "l": [-2, -18], "lean": 0}, "out"], [13, {"W": [10, 66], "a": 449, "r": [9, 4]}, "in"], [4, {"hold": true, "r": [9, 2], "a": 449, "h": 30}, "out"], [8, {"h": 31}], [12, {}]], {"back": 11}),
		Kit.seq("taunt_spear_5_trzy_pozy", "A free form: high, low, long.", [[10, {"x": 0, "h": 31.5, "lean": -8, "bow": 2, "r": [3, 16], "a": 130, "g": 11, "fa": [16, 14], "b": [-3, 0]}, "out"], [12, {"a": 134}], [9, {"x": 6, "h": 17, "lean": 10, "bow": -2, "yaw": 180, "r": [-10, -6], "a": 178, "f": [21, 0], "b": [-12, 1]}, "in"], [5, {"yaw": 360, "h": 17, "r": [-12, -6], "a": 176}, "out"], [12, {}], [4, Kit.stab(14, 0, {"f": [31, 0], "b": [-10, 0], "yaw": 360, "r": [17, -3]}), "snap"], [6, {"ring": 2.0}, "out"], [14, {}]], {"back": 14}),
	])


static func _silences(out: Array[Dictionary]) -> void:
	out.append_array([
		Kit.seq("taunt_silence_1_oczy", "He closes his eyes and listens.", [[10, TALL, "out"], [8, {"head": 10}], [40, {"head": 12, "h": 30.8}], [8, {"head": 0}]], {"back": 10}),
		Kit.seq("taunt_silence_2_pieta", "He sits down on his heel.", [[14, {"h": 17, "lean": 2, "bow": -1, "f": [13, 0], "b": [-17, 3], "r": [8, -14], "a": 0, "g": 16, "head": 6}], [38, {"h": 16.6, "head": 9}], [12, {"h": 27, "lean": 4, "b": [-9, 0], "head": 0}]], {"back": 9}),
		Kit.seq("taunt_silence_3_plecami", "He turns his back. It is trust, not contempt.", [[13, Kit.mix(TALL, {"yaw": 180}), "out"], [34, {"h": 31}], [5, {"yaw": 200, "head": 6}], [10, {"yaw": 330}]], {"back": 9}),
		Kit.seq("taunt_silence_4_czeka", "He waits, leaning on the shaft.", [[12, {"h": 29.5, "lean": 9, "bow": -2, "R": [15, 42], "a": 96, "g": 7, "f": [4, 0], "b": [-10, 0], "head": 4}], [34, {"h": 29, "head": 7, "lean": 10}], [6, {"head": 0}]], {"back": 11}),
		Kit.seq("taunt_silence_5_gest", "A hand, palm down: quiet.", [[9, Kit.mix(TALL, {"l": [14, 4]}), "out"], [12, {"l": [18, -8]}], [24, {"l": [18, -9]}], [8, {"l": [2, -16]}]], {"back": 10}),
	])


static func _entrances(out: Array[Dictionary]) -> void:
	var walk: Array = []
	for i in 4:
		var x: float = -72.0 + 18.0 * i
		walk.append([12, {"x": x + 9, "h": 31.3, "lean": 3, "f" if i % 2 == 0 else "b": [x + 18, 0], "b" if i % 2 == 0 else "f": [x, 0], "R": [6, 32], "a": 84.0 + 5.0 * (i % 2)}, "lin"])
	out.append_array([
		Kit.seq("intro_1_wchodzi", "He walks in and bows.", walk + [[10, Kit.mix(TALL, {"x": 0})], [12, BOW, "out"], [16, {}], [12, TALL], [12, Kit.GUARD]], {"start": {"x": -78, "h": 31, "lean": 3, "f": [-72, 0], "b": [-88, 0], "R": [6, 32], "a": 88}, "back": false}),
		Kit.seq("intro_2_wlocznia_spada", "The spear falls out of the sky and he takes it without moving anything but his arm.", [[26, {"W": [16, 260], "a": 90, "head": 0}], [14, {"W": [15, 66], "a": 90, "r": [10, 6]}, "in"], [3, {"hold": true, "r": [11, 5], "a": 90, "h": 30}, "snap"], [4, {"h": 29, "r": [11, -6], "ring": 2.0}, "out"], [12, TALL], [14, {}], [11, Kit.mix(Kit.GUARD, {"f": [5, 0], "b": [-6, 0]})]], {"start": Kit.mix(TALL, {"R": [2, 22], "l": [-2, -20], "W": [16, 330], "a": 90, "grip": false}), "back": false}),
		Kit.seq("intro_3_siedzi", "He has been sitting there for a while. He gets up.", [[30, {"h": 16.6, "head": 10}], [8, {"head": -4}, "out"], [16, {"h": 28, "lean": 8, "b": [-8, 0], "f": [10, 0], "r": [2, -8], "a": 40, "g": 13, "head": 0}], [12, TALL], [12, {}], [11, Kit.GUARD]], {"start": {"h": 17, "lean": 2, "bow": -1, "f": [13, 0], "b": [-17, 3], "r": [8, -14], "a": 0, "g": 16, "head": 8}, "back": false}),
		Kit.seq("intro_4_konczy_forme", "He finishes his form as if nobody had come.", [[7, {"yaw": 180, "x": -8, "f": [2, 0], "b": [-20, 0], "h": 24}, "in"], [7, {"yaw": 360, "x": 0, "h": 21, "f": [16, 0], "b": [-20, 0], "lean": 18, "r": [-12, -6], "a": 178}, "out"], [12, {}], [4, Kit.stab(8, 0, {"yaw": 360, "f": [25, 0], "b": [-15, 0]}), "snap"], [6, {"ring": 2.0}, "out"], [14, {}], [16, Kit.mix(TALL, {"yaw": 360, "x": 4, "f": [10, 0], "b": [-2, 0]})], [14, {}], [11, Kit.guard(3, {"yaw": 360, "f": [11, 0], "b": [-5, 0]})]], {"start": {"x": -14, "h": 31, "lean": -8, "bow": 2, "f": [-4, 0], "b": [-24, 0], "r": [3, 15], "a": 130, "g": 11}, "back": false}),
		Kit.seq("intro_5_wbija_kolec", "The butt strikes the ground once. Then he waits.", [[10, {"h": 32, "R": [9, 46], "a": 90, "lean": -3}, "out"], [3, {"h": 29, "R": [10, 17], "a": 90, "lean": 4}, "snap"], [5, {"ring": 1.5}, "out"], [34, {"h": 30, "lean": 1, "R": [10, 20]}], [12, Kit.mix(Kit.GUARD, {"f": [5, 0], "b": [-6, 0]})]], {"start": TALL, "back": false}),
	])


static func _victories(out: Array[Dictionary]) -> void:
	var leave: Array = []
	for i in 4:
		var x: float = -14.0 - 17.0 * i
		leave.append([13, {"x": x, "h": 31, "lean": 3, "yaw": 180, "f" if i % 2 == 0 else "b": [x + 10, 0], "b" if i % 2 == 0 else "f": [x - 10, 0]}, "lin"])
	out.append_array([
		Kit.seq("victory_1_uklon", "A bow to the one who lost.", [[14, TALL], [12, {}], [14, BOW, "out"], [30, {"lean": 50}], [16, TALL], [16, {}]], {"back": false}),
		Kit.seq("victory_2_odejscie", "The spear goes onto his back and he walks away.", [[14, TALL], [9, {"r": [4, 10], "a": 150, "g": 9}], [10, {"r": [-9, -10], "a": 62, "l": [0, -19], "wl": -1}, "out"], [12, {"yaw": 180, "x": -4, "f": [4, 0], "b": [-12, 0]}]] + leave, {"back": false}),
		Kit.seq("victory_3_wydech", "One long breath out.", [[12, TALL], [16, {"h": 32.2, "lean": -5, "bow": 2, "head": -10}], [30, {"h": 29.5, "lean": 5, "bow": -2, "head": 12}], [18, {"h": 31, "lean": 0, "bow": 0, "head": 0}], [14, {}]], {"back": false}),
		Kit.seq("victory_4_klek", "He kneels with the spear upright.", [[12, TALL], [14, {"h": 17, "lean": 4, "bow": -1, "f": [13, 0], "b": [-17, 3], "R": [12, 28], "a": 90}], [10, {"head": 16}], [38, {"head": 18, "h": 16.6}]], {"back": false}),
		Kit.seq("victory_5_spojrzenie", "He is already leaving, and looks back once.", [[12, TALL], [14, {"yaw": 180, "x": -2, "f": [5, 0], "b": [-9, 0]}], [12, {"x": -12, "f": [-22, 0]}, "lin"], [12, {"x": -20, "b": [-26, 0]}, "out"], [10, {"yaw": 215, "head": 8}, "out"], [26, {"head": 10}], [10, {"yaw": 180, "head": 0}]], {"back": false}),
	])
