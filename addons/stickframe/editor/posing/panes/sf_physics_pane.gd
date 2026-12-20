@tool
class_name SFPhysicsPane
extends SFInspectorPane
## Physics tab (#19, #20, #21, #22, #54): this pose's feet load, effort and body; the physics layer
## with balance assist, stabilise and anime cheat ([SFPhysicsCard]); ragdoll; the stabiliser on the
## body (#54); the whole clip. On ultrawide it is a column of its own next to the inspector.

var feet_bar: SFBar
var balance_label: Label
var effort_grid: GridContainer
var body_grid: GridContainer
var physics_card: SFPhysicsCard
var ragdoll_card: SFRagdollCard
var body_card: SFBodyStabiliserCard
var clip_stats: GridContainer
var clip_lines: VBoxContainer


func _init(workspace: SFPoseWorkspace) -> void:
	super(workspace, "ForcesPane")
	var feet: VBoxContainer = SFUiKit.fold(self, "This pose", true, [], "Feet load, balance, joint effort and the body's mass on the playhead's frame.")
	feet_bar = SFBar.new()
	feet.add_child(feet_bar)
	balance_label = SFUiKit.label("", &"SFDimLabel")
	balance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feet.add_child(balance_label)
	feet.add_child(SFUiKit.label("JOINT EFFORT", &"SFSectionLabel"))
	effort_grid = GridContainer.new()
	effort_grid.columns = 3
	feet.add_child(effort_grid)
	feet.add_child(SFUiKit.label("BODY", &"SFSectionLabel"))
	body_grid = GridContainer.new()
	body_grid.columns = 2
	feet.add_child(body_grid)
	physics_card = SFPhysicsCard.new()
	physics_card.name = "PhysicsCard"
	physics_card.blend_changed.connect(ws.set_physics_blend)
	physics_card.point_removed.connect(ws.remove_physics_point)
	physics_card.part_changed.connect(ws.set_physics_part)
	physics_card.assist_suggested.connect(ws.suggest_balance)
	physics_card.assist_applied.connect(ws.apply_balance_assist)
	physics_card.assist_removed.connect(ws.remove_balance_assist)
	physics_card.assist_amount_changed.connect(ws.set_balance_assist_amount)
	physics_card.weapon_pull_changed.connect(ws.set_weapon_pull)
	physics_card.stabilise_requested.connect(ws.stabilise_clip)
	physics_card.stabilise_cleared.connect(ws.clear_stabilise)
	physics_card.step_keyed.connect(ws.key_step)
	physics_card.strength_limit_toggled.connect(ws.set_weapon_strength_limit)
	physics_card.floor_changed.connect(ws.set_weapon_floor)
	physics_card.cheat_added.connect(ws.add_strength_cheat)
	physics_card.cheat_removed.connect(ws.remove_strength_cheat)
	add_child(physics_card)
	ragdoll_card = SFRagdollCard.new()
	ragdoll_card.name = "RagdollCard"
	ragdoll_card.toggled_on.connect(ws.set_ragdoll)
	ragdoll_card.changed_setting.connect(ws.set_ragdoll_setting)
	ragdoll_card.reseed.connect(func() -> void:
		if ws._clip != null and ws._clip.ragdoll != null:
			ws.set_ragdoll_setting(&"seed", ws._clip.ragdoll.seed + 1))
	ragdoll_card.bake_all.connect(ws.bake_ragdoll.bind(true))
	ragdoll_card.bake_frame.connect(ws.bake_ragdoll.bind(false))
	add_child(ragdoll_card)
	body_card = SFBodyStabiliserCard.new()
	body_card.name = "BodyStabiliserCard"
	body_card.toggled_on.connect(ws.set_body_stabiliser)
	body_card.bake_all.connect(ws.bake_body_stabiliser.bind(true))
	body_card.bake_frame.connect(ws.bake_body_stabiliser.bind(false))
	add_child(body_card)
	var clip: VBoxContainer = SFUiKit.fold(self, "Whole clip", true, [], "Forces over the whole clip: peaks, ground force, the problems found.")
	clip_stats = GridContainer.new()
	clip_stats.columns = 3
	clip.add_child(clip_stats)
	clip_lines = VBoxContainer.new()
	clip.add_child(clip_lines)
	set_clip_readout([], "Add two keys to see forces over time.")


# --- This pose (#19, #20) -------------------------------------------------------------------------

## Shows the forces of the pose on the stage. Returns the feet bar's parts (the Pose tab shows
## them too).
func sync_pose(statics: SFPoseStatics) -> Array:
	var st: SFUiStyle = SFUiKit.style
	var foot_loads: Dictionary = statics.get_foot_loads()
	var left: float = float(foot_loads.get(&"LeftFoot", 0.0))
	var right: float = float(foot_loads.get(&"RightFoot", 0.0))
	var parts: Array = [] if left + right <= 0.0 else [
		["L %d%%" % roundi(left * 100.0), left / (left + right), st.good.darkened(0.25)],
		["R %d%%" % roundi(right * 100.0), right / (left + right), st.good.darkened(0.05)],
	]
	feet_bar.parts = parts
	var poly: PackedVector2Array = statics.get_support_polygon()
	var margin: float = statics.get_balance_margin()
	if poly.size() >= 3:
		balance_label.text = ("Balanced, centre of mass %.0f cm inside the feet" if margin >= 0.0 else "Falls: centre of mass %.0f cm outside the feet") % (absf(margin) * 100.0)
	else:
		balance_label.text = "No support area (in the air or on one edge)"
	balance_label.add_theme_color_override(&"font_color", st.text_dim if margin >= 0.0 or poly.size() < 3 else st.bad)

	var loads: Dictionary = statics.get_joint_loads()
	var sorted: Array = loads.keys()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return loads[a][&"effort"] > loads[b][&"effort"])
	var rows: int = mini(ws.effort_rows, sorted.size())
	while effort_grid.get_child_count() < rows * 3:
		var n: Label = SFUiKit.label("")
		n.custom_minimum_size.x = SFUiKit.px(100)
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		effort_grid.add_child(n)
		effort_grid.add_child(SFBar.new())
		var v: Label = SFUiKit.label("", &"SFDimLabel")
		v.custom_minimum_size.x = SFUiKit.px(44)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		effort_grid.add_child(v)
	for i in effort_grid.get_child_count() / 3:
		var shown: bool = i < rows
		for k in 3:
			(effort_grid.get_child(i * 3 + k) as Control).visible = shown
		if not shown:
			continue
		var j: StringName = sorted[i]
		var effort: float = loads[j][&"effort"]
		(effort_grid.get_child(i * 3) as Label).text = SFPoseWorkspace._nice(j)
		(effort_grid.get_child(i * 3) as Label).tooltip_text = "%.0f N·m" % loads[j][&"torque"]
		var bar: SFBar = effort_grid.get_child(i * 3 + 1)
		bar.value = effort
		bar.colour = SFPoseWorkspace._effort_colour(effort)
		bar.tooltip_text = "%.0f N·m, %d%% of strength" % [loads[j][&"torque"], roundi(effort * 100.0)]
		(effort_grid.get_child(i * 3 + 2) as Label).text = "%d%%" % roundi(effort * 100.0)

	var weapon: float = 0.0
	for hand in statics.weapon_mass:
		weapon += float(statics.weapon_mass[hand])
	var facts: Array = [["Mass", "%.0f kg" % statics.get_total_mass()], ["Weapon", "%.1f kg" % weapon], ["Gravity", "%.1f×" % ws.physics_tuning.gravity_scale]]
	var jump: Dictionary = statics.get_jump_estimate()
	if jump[&"push"] > 0.01:
		facts.append(["Jump", "~%.1f m (push %.0f cm)" % [jump[&"height"], jump[&"push"] * 100.0]])
	_fill_facts(body_grid, facts)
	return parts


func _fill_facts(grid: GridContainer, facts: Array) -> void:
	while grid.get_child_count() < facts.size() * 2:
		var k: Label = SFUiKit.label("", &"SFDimLabel")
		k.custom_minimum_size.x = SFUiKit.px(90)
		grid.add_child(k)
		grid.add_child(SFUiKit.label(""))
	for i in grid.get_child_count() / 2:
		var shown: bool = i < facts.size()
		(grid.get_child(i * 2) as Control).visible = shown
		(grid.get_child(i * 2 + 1) as Control).visible = shown
		if shown:
			(grid.get_child(i * 2) as Label).text = facts[i][0]
			(grid.get_child(i * 2 + 1) as Label).text = facts[i][1]


# --- Physics layer and ragdoll (#21, #22) ---------------------------------------------------------

## Shows the physics layer, balance assist, stabilise and cheat at the playhead.
func sync_layer() -> void:
	var clip: SFAnimation = ws._clip
	if physics_card == null or not physics_card.is_node_ready() or clip == null:
		return
	var frame: int = ws._timeline.frame
	if not ws._assist_suggestion.is_empty() and ws._assist_suggestion[&"frame"] != frame:
		ws._clear_assist_suggestion()
	physics_card.show_layer(clip.physics, frame)
	var kept: SFBalanceAssist = clip.physics.assist_at(frame) if clip.physics != null else null
	physics_card.show_assist(not ws._assist_suggestion.is_empty(), ws._assist_note(), kept)
	var autos: int = 0
	if clip.physics != null:
		for a in clip.physics.assists:
			if a != null and a.auto:
				autos += 1
	physics_card.show_stabilise(autos, ws._stabilise_note, ws.step_marker_at(frame) != null)
	physics_card.show_cheat(clip.physics.cheat_at(frame) if clip.physics != null else Vector2(-1, -1))


func sync_ragdoll() -> void:
	var clip: SFAnimation = ws._clip
	if ragdoll_card != null and ragdoll_card.is_node_ready() and clip != null:
		ragdoll_card.show_settings(clip.ragdoll, SFRagdoll.is_available(), ws._timeline.frame, ws._ragdoll_note)
	if body_card != null and body_card.is_node_ready() and clip != null:
		body_card.show_state(ws._body_tool.is_on(), SFBodyStabiliseTool.is_available(), ws._body_tool.note)


# --- Whole clip (#14, #106) -----------------------------------------------------------------------

## Peaks of the clip's motion analysis ([param analysis], [method SFMotionAnalysis.analyse]).
func show_analysis(analysis: Dictionary) -> void:
	var tiles: Array = [
		["%.1f g" % SFPoseWorkspace._peak_of(analysis.get(&"g_load", [])), "peak load"],
		["%.1f×" % SFPoseWorkspace._peak_of(analysis.get(&"ground_bw", [])), "ground push"],
	]
	var tip: float = 0.0
	for hand: StringName in analysis.get(&"tip_speed", {}):
		tip = maxf(tip, SFPoseWorkspace._peak_of(analysis[&"tip_speed"][hand]))
	if tip > 0.0:
		tiles.append(["%.0f m/s" % tip, "weapon tip"])
	var lines: Array = []
	for line in SFMotionAnalysis.summary(analysis).slice(1):
		lines.append(line)
	set_clip_readout(tiles, "", lines, analysis.get(&"warnings", []).size())


func set_clip_readout(tiles: Array, empty_text: String, lines: Array = [], problems: int = 0) -> void:
	var st: SFUiStyle = SFUiKit.style
	for c in clip_stats.get_children():
		c.queue_free()
	for c in clip_lines.get_children():
		c.queue_free()
	for t: Array in tiles:
		var tile := PanelContainer.new()
		tile.theme_type_variation = &"SFWell"
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", SFUiKit.px(2))
		tile.add_child(col)
		col.add_child(SFUiKit.label(t[0], &"SFBigLabel"))
		col.add_child(SFUiKit.label(t[1], &"SFDimLabel"))
		clip_stats.add_child(tile)
	if not empty_text.is_empty():
		var l: Label = SFUiKit.label(empty_text, &"SFDimLabel")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clip_lines.add_child(l)
	for line: String in lines:
		if line.begins_with("No problems") or line.ends_with("on the timeline"):
			continue
		var l: Label = SFUiKit.label(line, &"SFDimLabel")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clip_lines.add_child(l)
	if problems > 0:
		var warn := PanelContainer.new()
		warn.theme_type_variation = &"SFWarning"
		var row := HBoxContainer.new()
		warn.add_child(row)
		row.add_child(icon_rect(&"warn", st.caution))
		var text: Label = SFUiKit.label("%d problem%s" % [problems, "" if problems == 1 else "s"])
		text.add_theme_color_override(&"font_color", st.caution)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var show: Button = SFUiKit.button("Show the list", &"", "Every problem with its frame; click one to go there.", ws.open_problems, &"SFChipButton")
		show.name = "ShowProblems"
		row.add_child(show)
		SFUiKit.center_row(row)
		clip_lines.add_child(warn)
