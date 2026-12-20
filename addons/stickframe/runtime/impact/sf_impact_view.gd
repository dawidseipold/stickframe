@tool
class_name SFImpactView
extends Node2D
## Draws impact frames (docs/FX.md §3, docs/animation/IMPACT_FRAMES.md, issue #33): flat fields,
## the fighters as flat silhouettes and seeded shapes (spikes, concentration lines, cracks, rings,
## shards) from the contact point, leaning in the hit's direction. Put it in the game's art-pixel
## viewport over the fight, sized to it; it is hidden while no sequence plays.
##
## Feed it a plan from [method SFImpactDirector.plan] with [method play], then call
## [method advance] once per tick that the impact should move on (the game decides whether the
## sequence runs during its hitstop). Everything is drawn with plain polygons at art resolution:
## no anti-aliasing, no gradients, and the same plan always draws the same pixels.

## A frame of the sequence is on screen.
signal frame_shown(index: int, block: StringName)
## The sequence ended (the view hides itself).
signal finished()

const SILHOUETTE_SHADER: Shader = preload("res://addons/stickframe/runtime/impact/sf_impact_silhouette.gdshader")

## Size of the area drawn, art pixels (the game's pixel viewport).
@export var size: Vector2i = Vector2i(480, 270)
## Flat colours (null = red's, [SFImpactPalette]).
@export var palette: SFImpactPalette
## Shape lengths are tuned for this height in art pixels and scale with [member size].
@export var reference_height: float = 270.0

var plan: SFImpactPlan
## Contact point, art pixels of this view.
var contact: Vector2 = Vector2.ZERO
## Direction of the hit (normalised).
var direction: Vector2 = Vector2.RIGHT
var is_playing: bool:
	get:
		return plan != null and _index >= 0 and _index < plan.frames.size()

var _index: int = -1
var _held: int = 0
var _sources: Array[Dictionary] = []
var _sprites: Array[Sprite2D] = []
var _material: ShaderMaterial


func _init() -> void:
	visible = false


## Starts [param impact_plan] at [param at] (contact, art pixels) with the hit going towards
## [param towards]. [param silhouettes]: the fighters to show as flat shapes, each
## { texture: Texture2D, region: Rect2 (optional, sheet region), position: Vector2 (top-left of the
## picture in this view), flip_h: bool (optional) }.
func play(impact_plan: SFImpactPlan, at: Vector2, towards: Vector2 = Vector2.RIGHT, silhouettes: Array[Dictionary] = []) -> void:
	plan = impact_plan
	contact = at
	direction = towards.normalized() if towards.length() > 0.0 else Vector2.RIGHT
	_sources = silhouettes.duplicate()
	_build_silhouettes()
	_index = -1
	_held = 0
	if plan == null or plan.frames.is_empty():
		_end()
		return
	show_frame(0)


## Moves the sequence on by [param ticks] gameplay ticks.
func advance(ticks: int = 1) -> void:
	for i in maxi(ticks, 0):
		if not is_playing:
			return
		_held += 1
		if _held >= int(plan.frames[_index][&"ticks"]):
			if _index + 1 >= plan.frames.size():
				_end()
				return
			show_frame(_index + 1)


## Stops and hides.
func stop() -> void:
	_end()


## Shows frame [param index] of the plan now (previews, tests).
func show_frame(index: int) -> void:
	if plan == null or index < 0 or index >= plan.frames.size():
		return
	_index = index
	_held = 0
	visible = true
	_style_silhouettes(StringName(plan.frames[index][&"block"]))
	queue_redraw()
	frame_shown.emit(index, StringName(plan.frames[index][&"block"]))


## The block on screen (empty when nothing plays).
func get_block() -> StringName:
	return StringName(plan.frames[_index][&"block"]) if is_playing else &""


func _end() -> void:
	_index = -1
	visible = false
	for s in _sprites:
		s.visible = false
	queue_redraw()
	finished.emit()


func _colours() -> SFImpactPalette:
	return palette if palette != null else SFImpactPalette.new()


# --- Silhouettes ----------------------------------------------------------------------------------

func _build_silhouettes() -> void:
	for s in _sprites:
		s.queue_free()
	_sprites.clear()
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SILHOUETTE_SHADER
	for src in _sources:
		var tex: Texture2D = src.get(&"texture") as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var region: Rect2 = src.get(&"region", Rect2())
		if region.size != Vector2.ZERO:
			sprite.region_enabled = true
			sprite.region_rect = region
		sprite.position = (src.get(&"position", Vector2.ZERO) as Vector2).round()
		sprite.flip_h = bool(src.get(&"flip_h", false))
		sprite.material = _material.duplicate()
		add_child(sprite, false, Node.INTERNAL_MODE_BACK)
		_sprites.append(sprite)


## Silhouette colour and mode per block (mode 0 = filled, 1 = outline, -1 = hidden).
func _silhouette_style(block: StringName) -> Array:
	var c: SFImpactPalette = _colours()
	match block:
		&"black":
			return [c.ink, -1]
		&"white":
			return [c.ink, 0]
		&"white_lines", &"palette", &"split", &"hatch", &"tint":
			return [c.ink, 0]
		&"ink":
			return [c.ink, 1]
		&"cone":
			return [c.deep, 0]
		&"lightning":
			return [c.hot, 0]
	return [c.paper, 0]


func _style_silhouettes(block: StringName) -> void:
	var style: Array = _silhouette_style(block)
	for s in _sprites:
		s.visible = int(style[1]) >= 0
		var m: ShaderMaterial = s.material as ShaderMaterial
		m.set_shader_parameter(&"fill", style[0])
		m.set_shader_parameter(&"mode", maxi(int(style[1]), 0))


# --- Drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	if not is_playing:
		return
	var frame: Dictionary = plan.frames[_index]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(frame[&"seed"])
	draw_block(StringName(frame[&"block"]), rng)


## Draws [param block]'s field and shapes (not the silhouettes).
func draw_block(block: StringName, rng: RandomNumberGenerator) -> void:
	var c: SFImpactPalette = _colours()
	var k: float = float(size.y) / maxf(reference_height, 1.0)
	match block:
		&"black":
			_field(c.ink)
		&"white":
			_field(c.paper)
		&"white_lines":
			_field(c.paper)
			_concentration(rng, c.ink, 26, Vector2(14, 34) * k, k)
		&"black_spikes":
			_field(c.ink)
			_spikes(rng, c.paper, 11, 18 * k, 120 * k, 3 * k, 9 * k)
			_spikes(rng, c.hot, 7, 10 * k, 60 * k, 2 * k, 5 * k)
		&"palette":
			_field(c.hot)
			_spikes(rng, c.paper, 9, 30 * k, 140 * k, 4 * k, 10 * k)
			_spikes(rng, c.ink, 6, 12 * k, 50 * k, 2 * k, 5 * k)
		&"cone":
			_field(c.ink)
			_wedge(rng, c.paper, 12, k)
			_shards(rng, c.hot, 9, k)
		&"disc":
			_field(c.ink)
			draw_circle(contact, 24 * k, c.paper)
			draw_circle(contact, 20 * k, c.ink)
			draw_circle(contact, 16 * k, c.hot)
		&"rings":
			_field(c.ink)
			var radii: Array[float] = [10.0, 22.0, 38.0, 58.0, 82.0]
			for i in radii.size():
				var r: float = radii[i] * k * rng.randf_range(0.9, 1.1)
				draw_arc(contact, r, 0.0, TAU, 96, c.paper if i % 2 == 0 else c.hot, maxf(2.0, 6.0 - i) * k)
		&"lightning":
			_field(c.ink)
			for i in 5:
				var pts: PackedVector2Array = _wander(rng, rng.randi_range(6, 9), 0.9, Vector2(8, 16) * k, rng.randf() * TAU)
				draw_polyline(pts, c.hot, 5.0 * k)
				draw_polyline(pts, c.paper, 2.0 * k)
		&"split":
			_field(c.paper)
			var across: Vector2 = direction.orthogonal()
			var far: float = Vector2(size).length()
			draw_colored_polygon(PackedVector2Array([contact + across * far, contact - across * far,
				contact - across * far + direction * far, contact + across * far + direction * far]), c.ink)
		&"ink":
			_field(c.paper)
			_cracks(rng, c.ink, 7, k)
		&"hatch":
			_field(c.paper)
			var step: int = maxi(roundi(5 * k), 3)
			for x in range(-size.y, size.x, step):
				draw_line(Vector2(x, 0), Vector2(x + size.y, size.y), c.ink, 1.0)
			draw_circle(contact, 40 * k, c.paper)
			_spikes(rng, c.paper, 10, 40 * k, 110 * k, 6 * k, 12 * k)
		&"tint":
			_field(c.hot)
			for i in 18:
				var p := Vector2(rng.randf_range(-60, size.x), rng.randf_range(0, size.y))
				var length: float = rng.randf_range(40, 140) * k
				draw_line(p, p - direction * length, c.deep, float(rng.randi_range(2, 5)) * k)
			for i in 6:
				var p := Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y))
				draw_line(p, p - direction * rng.randf_range(30, 80) * k, c.paper, 1.0)
		_:
			_field(c.ink)


func _field(colour: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(size)), colour)


func _triangle(from: Vector2, angle: float, length: float, width: float, colour: Color) -> void:
	var along := Vector2.from_angle(angle)
	var side: Vector2 = along.orthogonal() * width * 0.5
	draw_colored_polygon(PackedVector2Array([from + side, from - side, from + along * length]), colour)


## Star spikes from the contact point: uneven lengths and gaps (never a perfect star).
func _spikes(rng: RandomNumberGenerator, colour: Color, count: int, lo: float, hi: float, w_lo: float, w_hi: float) -> void:
	var base: float = rng.randf() * TAU
	for i in count:
		var a: float = base + i * TAU / count + rng.randf_range(-0.25, 0.25)
		_triangle(contact, a, rng.randf_range(lo, hi), rng.randf_range(w_lo, w_hi), colour)


## Concentration lines converging on the contact point from outside the frame.
func _concentration(rng: RandomNumberGenerator, colour: Color, count: int, gap: Vector2, k: float) -> void:
	var far: float = Vector2(size).length()
	for i in count:
		var a: float = rng.randf() * TAU
		var out_point: Vector2 = contact + Vector2.from_angle(a) * far
		var in_point: Vector2 = contact + Vector2.from_angle(a) * rng.randf_range(gap.x, gap.y)
		var side: Vector2 = Vector2.from_angle(a).orthogonal() * rng.randf_range(2.0, 7.0) * k
		draw_colored_polygon(PackedVector2Array([out_point + side, out_point - side, in_point]), colour)


## A shock cone: streaks in the hit's direction.
func _wedge(rng: RandomNumberGenerator, colour: Color, count: int, k: float) -> void:
	var dir_angle: float = direction.angle()
	for i in count:
		var a: float = dir_angle + rng.randf_range(-0.45, 0.45)
		var start: Vector2 = contact - Vector2.from_angle(a) * rng.randf_range(0.0, 10.0) * k
		_triangle(start, a, rng.randf_range(40, 150) * k, rng.randf_range(2, 6) * k, colour)


## Geometric shards flying out in the hit's direction.
func _shards(rng: RandomNumberGenerator, colour: Color, count: int, k: float) -> void:
	var dir_angle: float = direction.angle()
	for i in count:
		var a: float = dir_angle + rng.randf_range(-0.8, 0.8)
		var centre: Vector2 = contact + Vector2.from_angle(a) * rng.randf_range(14, 70) * k
		var s: float = rng.randf_range(2, 5) * k
		var b: float = rng.randf_range(0, PI)
		draw_colored_polygon(PackedVector2Array([centre + Vector2.from_angle(b) * s * 1.6, centre + Vector2.from_angle(b + PI / 2) * s,
			centre + Vector2.from_angle(b + PI) * s * 1.6, centre + Vector2.from_angle(b + 3 * PI / 2) * s]), colour)


## Branching cracks from the contact point, thinner towards their ends.
func _cracks(rng: RandomNumberGenerator, colour: Color, count: int, k: float) -> void:
	var base: float = rng.randf() * TAU
	for i in count:
		var a0: float = base + i * TAU / count + rng.randf_range(-0.3, 0.3)
		var p: Vector2 = contact
		var pts := PackedVector2Array([p])
		for s in rng.randi_range(4, 6):
			var a: float = a0 + rng.randf_range(-0.35, 0.35)
			p += Vector2.from_angle(a) * rng.randf_range(10, 22) * k
			pts.append(p)
			if rng.randf() < 0.35:
				var b: float = a + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.5, 0.9)
				draw_line(p, p + Vector2.from_angle(b) * rng.randf_range(8, 16) * k, colour, 1.0)
		for j in pts.size() - 1:
			draw_line(pts[j], pts[j + 1], colour, maxf(1.0, (3.0 - j) * k))


## A jagged path from the contact point (lightning).
func _wander(rng: RandomNumberGenerator, steps: int, turn: float, step_len: Vector2, angle: float) -> PackedVector2Array:
	var p: Vector2 = contact
	var pts := PackedVector2Array([p])
	var a: float = angle
	for i in steps:
		a += rng.randf_range(-turn, turn)
		p += Vector2.from_angle(a) * rng.randf_range(step_len.x, step_len.y)
		pts.append(p)
	return pts
