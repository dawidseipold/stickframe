extends SceneTree
## Renders a preview sheet of the impact frames (#33) on a real baked drawing of a character:
## every block, then three generated sequences (light, medium, heavy) with their hitstop and shake.
## Needs a renderer (a GPU, or lavapipe under xvfb):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/impact/preview.gd -- [character.tres] [out.png]

const SIDE := Vector3(0, 0, 1)
const CELL := Vector2i(240, 135)
const SCALE: int = 2


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var character_path: String = args[0] if args.size() > 0 else "res://addons/stickframe/core/model/presets/red.tres"
	var out_path: String = args[1] if args.size() > 1 else "user://impact_preview.png"
	await process_frame
	var character: SFCharacter = SFData.load_resource(character_path) as SFCharacter
	var drawing: Dictionary = await _bake_strike(character)
	if drawing.is_empty():
		printerr("could not bake the strike drawing")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.size = CELL
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	var view := SFImpactView.new()
	view.size = CELL
	view.palette = SFImpactPalette.from_palette(SFPalette.for_character(character)) if character.id != &"red" else SFImpactPalette.new()
	viewport.add_child(view)

	var image: Image = drawing[&"image"]
	var at: Vector2 = Vector2(80, 131) - (drawing[&"pivot"] as Vector2)  # the feet near the bottom left
	var contact: Vector2 = at + (drawing[&"tip"] as Vector2)
	var silhouettes: Array[Dictionary] = [{&"texture": ImageTexture.create_from_image(image), &"position": at}]
	var plain: Image = _plain_frame(image, at)

	var cells: Array[Image] = []
	var labels: Array[String] = []
	for block in SFImpactRules.BLOCKS:
		var p := SFImpactPlan.new()
		p.frames = [{&"block": StringName(block), &"ticks": 2, &"seed": 11}]
		view.play(p, contact, Vector2(1, -0.15), silhouettes)
		cells.append(await _grab(viewport))
		labels.append(block)
	var rows: Array = []
	var rules := SFImpactRules.make_default()
	for strength in [0.2, 0.5, 0.95]:
		var c := SFImpactContext.new()
		c.strength = strength
		c.rng_seed = 3
		var plan: SFImpactPlan = SFImpactDirector.plan(c, rules)
		var row: Array[Image] = [plain]
		for i in plan.frames.size():
			view.play(plan, contact, Vector2(1, -0.15), silhouettes)
			view.show_frame(i)
			row.append(await _grab(viewport))
		row.append(plain)
		rows.append({&"images": row, &"text": "%s %.2f: %s  (hitstop %d, shake %.1f px / %d ticks)" % [plan.band, plan.intensity, " ".join(plan.get_blocks()), plan.hitstop_ticks, plan.shake_amount, plan.shake_ticks]})
		print(rows[-1][&"text"])

	var cols: int = 5
	var gap: int = 6
	var grid_rows: int = ceili(float(cells.size()) / cols)
	var max_row: int = 0
	for r in rows:
		max_row = maxi(max_row, (r[&"images"] as Array).size())
	var width: int = maxi(cols, max_row) * (CELL.x + gap) + gap
	var height: int = (grid_rows + rows.size()) * (CELL.y + gap) + gap
	var sheet := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	sheet.fill(Color8(36, 37, 43))
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(gap + (i % cols) * (CELL.x + gap), gap + (i / cols) * (CELL.y + gap)))
	for r in rows.size():
		var imgs: Array = rows[r][&"images"]
		for i in imgs.size():
			sheet.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(gap + i * (CELL.x + gap), gap + (grid_rows + r) * (CELL.y + gap)))
	sheet.resize(width * SCALE, height * SCALE, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out_path)
	print("blocks: ", ", ".join(labels))
	print("wrote ", ProjectSettings.globalize_path(out_path))
	quit()


func _plain_frame(image: Image, at: Vector2) -> Image:
	var out := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	out.fill(Color8(36, 37, 43))
	out.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(at.round()))
	return out


func _grab(viewport: SubViewport) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


## One baked drawing of the character at the end of a sword strike: {image, pivot, tip}.
func _bake_strike(character: SFCharacter) -> Dictionary:
	var stickman := SFStickman.new()
	root.add_child(stickman)
	stickman.character = character
	stickman.rebuild_now()
	var rig: SFPoseRig = SFPoseRig.for_model(stickman.get_model(), character.body)
	rig.reset_all()
	rig.put_on_ground()
	rig.drag_handle(&"RightLowerArm", rig.get_handle_position(&"RightUpperArm") + Vector3(0.3, 0.0, 0), SIDE)
	rig.drag_handle(&"RightHand", rig.get_handle_position(&"RightLowerArm") + Vector3(0.3, -0.02, 0), SIDE)
	var key := SFKey.new()
	key.frame = 0
	key.hold = 2
	key.pose = rig.capture()
	var clip := SFAnimation.new()
	clip.id = &"impact_preview"
	clip.add_key(key)
	stickman.queue_free()
	var profile := SFBakeProfile.new()
	profile.effects_on = false
	profile.both_facings = false
	var baker := SFSpriteBaker.new()
	root.add_child(baker)
	var result: SFSpriteBaker.Result = await baker.bake(character, clip, profile)
	baker.queue_free()
	if result.animation == null:
		return {}
	var anim: SFGameAnimation = result.animation
	var image: Image = result.sheet.get_region(anim.frame_rects[0])
	var points: Dictionary = anim.item_points[0]
	return {&"image": image, &"pivot": anim.pivots[0], &"tip": points.get(&"RightHand/tip", Vector2(image.get_size()) / 2.0)}
