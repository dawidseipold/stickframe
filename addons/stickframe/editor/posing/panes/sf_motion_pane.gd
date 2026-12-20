@tool
class_name SFMotionPane
extends SFInspectorPane
## Motion tab (#105, #102, #89): walk / run / jump to the next key, steps, the flight under the
## playhead and when the second hand lets go or grabs.

var travel_card: SFTravelCard
## Steps between keys (#102): mode strip, custom arc sliders, what the automatic step does.
var step_strip: PanelContainer
var step_sliders: Dictionary[StringName, HSlider] = {}
var step_label: Label
# Flights (#89).
var flight_section: Control
var flight_label: Label
var flight_mode: OptionButton
var flight_fix_button: Button
var release_label: Label
var release_slider: HSlider
var catch_label: Label
var catch_slider: HSlider


func _init(workspace: SFPoseWorkspace) -> void:
	super(workspace, "MotionPane")
	travel_card = SFTravelCard.new()
	travel_card.name = "TravelCard"
	travel_card.fill_requested.connect(ws.fill_travel)
	travel_card.keep_requested.connect(ws.keep_travel)
	travel_card.remove_requested.connect(ws.remove_travel)
	travel_card.gait_changed.connect(ws.set_travel_gait)
	travel_card.slack_changed.connect(ws.set_travel_slack)
	travel_card.arm_changed.connect(ws.set_travel_arm)
	travel_card.problems_requested.connect(func() -> void:
		var found: Array[Dictionary] = ws.travel_problems()
		if not found.is_empty():
			ws.go_to_problem(found[0]))
	add_child(travel_card)
	_build_step_section()
	var flight: VBoxContainer = SFUiKit.section(self, "Flight (jump)")
	flight_section = flight.get_parent()
	flight_label = SFUiKit.label("", &"SFDimLabel")
	flight_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flight.add_child(flight_label)
	flight_mode = OptionButton.new()
	flight_mode.add_item("Fit to keys", SFKey.FlightMode.FIT_KEYS)
	flight_mode.add_item("Momentum", SFKey.FlightMode.MOMENTUM)
	flight_mode.add_item("Landing spot", SFKey.FlightMode.LANDING_SPOT)
	flight_mode.tooltip_text = "Fit to keys: an arc in the take-off direction that lands on your landing key, on its frame; the frames between spread along it (gravity of the arc is cheated to fit).\nMomentum: keeps the take-off velocity, game gravity; the ghost shows where he really lands.\nLanding spot: hits your landing key's spot with game gravity; take-off speed and landing frame follow."
	flight_mode.focus_mode = Control.FOCUS_NONE
	flight_mode.item_selected.connect(func(index: int) -> void: ws.set_flight_mode(flight_mode.get_item_id(index)))
	flight.add_child(flight_mode)
	flight_fix_button = SFUiKit.button("Move landing key here", &"ground", "Move the landing key (and every key after it) to where and when the arc lands.", ws.move_landing_key)
	flight.add_child(flight_fix_button)

	var hand: VBoxContainer = SFUiKit.fold(self, "Second hand", true, [], "When the second hand lets go of the weapon or grabs it on the way to the next key.")
	release_label = SFUiKit.label("", &"SFDimLabel")
	hand.add_child(release_label)
	release_slider = HSlider.new()
	release_slider.max_value = 1.0
	release_slider.step = 0.01
	release_slider.tooltip_text = "This key has the second hand on the weapon and the next one doesn't: where on the way it lets go. It then moves to its pose in the next key."
	release_slider.value_changed.connect(func(v: float) -> void: ws.set_hand_timing(v, NAN))
	hand.add_child(release_slider)
	catch_label = SFUiKit.label("", &"SFDimLabel")
	hand.add_child(catch_label)
	catch_slider = HSlider.new()
	catch_slider.max_value = 1.0
	catch_slider.step = 0.01
	catch_slider.tooltip_text = "The next key has the second hand on the weapon and this one doesn't: where on the way the hand reaches the weapon and holds on."
	catch_slider.value_changed.connect(func(v: float) -> void: ws.set_hand_timing(NAN, v))
	hand.add_child(catch_slider)


## Steps (#102): a foot on the ground in this key and the next at another place lifts on the way.
func _build_step_section() -> void:
	var steps: VBoxContainer = SFUiKit.fold(self, "Steps", true, [], "How a foot that changes place on the ground lifts on the way to the next key (#102).")
	step_strip = SFUiKit.segmented([
		[&"", "Auto", "A foot that changes place lifts in an arc; height and timing come from the step's length and time."],
		[&"", "Custom", "Set the arc yourself: height, when the foot leaves and lands, where it is highest."],
		[&"", "Slide", "The feet glide along the ground (a shuffle or a slide)."],
	], func(i: int) -> void: ws.set_step_mode(i as SFKey.StepMode))
	steps.add_child(step_strip)
	step_label = SFUiKit.label("", &"SFDimLabel")
	step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	steps.add_child(step_label)
	step_sliders[&"step_height"] = SFUiKit.slider_row(steps, "Height", 0.0, 0.8, 0.005, 0.15, func(v: float) -> void: ws.set_step_value(&"step_height", v), " m")
	step_sliders[&"step_lift_at"] = SFUiKit.slider_row(steps, "Lifts at", 0.0, 1.0, 0.01, 0.1, func(v: float) -> void: ws.set_step_value(&"step_lift_at", v))
	step_sliders[&"step_land_at"] = SFUiKit.slider_row(steps, "Lands at", 0.0, 1.0, 0.01, 0.9, func(v: float) -> void: ws.set_step_value(&"step_land_at", v))
	step_sliders[&"step_peak_at"] = SFUiKit.slider_row(steps, "Highest at", 0.05, 0.95, 0.01, 0.4, func(v: float) -> void: ws.set_step_value(&"step_peak_at", v))
	step_sliders[&"step_height"].tooltip_text = "How far the ankle rises above its straight path at the top of the arc."
	step_sliders[&"step_lift_at"].tooltip_text = "Share of the way to the next key where the foot leaves the ground. When both feet change place, the rear one steps first and the other one after it."
	step_sliders[&"step_land_at"].tooltip_text = "Share of the way to the next key where the foot is down on its spot again."
	step_sliders[&"step_peak_at"].tooltip_text = "Share of the foot's path where it is highest. Lower: it rises quickly and comes down slowly onto its spot."


## Shows the settings of [param key], the key whose section the playhead is in (null = none: the
## controls are off).
func sync(key: SFKey) -> void:
	release_slider.editable = key != null
	catch_slider.editable = key != null
	sync_travel(key)
	if key == null:
		return
	release_slider.set_value_no_signal(key.release_at)
	catch_slider.set_value_no_signal(key.catch_at)
	release_label.text = "Second hand lets go at %d %%" % roundi(key.release_at * 100.0)
	catch_label.text = "Second hand grabs at %d %%" % roundi(key.catch_at * 100.0)
	sync_steps(key)


# --- Walk / run between keys (#105) ---------------------------------------------------------------

func sync_travel(key: SFKey) -> void:
	if travel_card == null or not travel_card.is_node_ready():
		return
	var clip: SFAnimation = ws._clip
	var b: SFKey = SFClipTiming.get_segment(clip, key.frame)[&"b"] if key != null and clip != null else null
	var travel: SFTravel = clip.find_travel(key.id) if key != null and clip != null else null
	travel_card.show_travel(b != null and b.frame - key.frame >= 2, travel, travel != null and travel.is_current(key, b))
	travel_card.show_problems(ws.travel_problems().size() if travel != null else 0)


# --- Steps (#102) ---------------------------------------------------------------------------------

func sync_steps(key: SFKey) -> void:
	if step_strip == null:
		return
	for b in SFUiKit.segment_buttons(step_strip):
		b.disabled = key == null
	for field: StringName in step_sliders:
		step_sliders[field].editable = key != null and key.step_mode != SFKey.StepMode.SLIDE
		if key != null:
			step_sliders[field].set_value_no_signal(key.get(field))
	if key == null:
		step_label.text = ""
		return
	SFUiKit.select_segment(step_strip, key.step_mode)
	var step_settings: SFStepSettings = ws.step_settings
	if key.step_mode == SFKey.StepMode.AUTO:
		step_sliders[&"step_lift_at"].set_value_no_signal(step_settings.lift_at)
		step_sliders[&"step_land_at"].set_value_no_signal(step_settings.land_at)
		step_sliders[&"step_peak_at"].set_value_no_signal(step_settings.peak_at)
	var lines: PackedStringArray = []
	for step in ws._step_plan:
		if step[&"planted"]:
			continue
		var name: String = "Left foot" if step[&"foot"] == &"LeftFoot" else "Right foot"
		var length: float = Vector2(step[&"to"].x - step[&"from"].x, step[&"to"].z - step[&"from"].z).length()
		lines.append("%s steps %.2f m, lifts %.2f m, %d-%d %%." % [name, length, step[&"height"], roundi(step[&"lift_at"] * 100.0), roundi(step[&"land_at"] * 100.0)])
		if key.step_mode == SFKey.StepMode.AUTO and lines.size() == 1:
			step_sliders[&"step_height"].set_value_no_signal(step[&"height"])
	if key.step_mode == SFKey.StepMode.SLIDE:
		step_label.text = "Feet glide along the ground to the next key."
	elif lines.is_empty():
		step_label.text = "No foot changes place on the ground to the next key."
	else:
		step_label.text = "\n".join(lines)


# --- Flights (#89) --------------------------------------------------------------------------------

## Shown only while the playhead is in a flight, so the tab stays short.
func sync_flight() -> void:
	if flight_label == null:
		return
	var flight: Dictionary = ws._flight
	var fix: Dictionary = ws._flight_fix
	var solution: Dictionary = ws._flight_solution
	var in_flight: bool = not flight.is_empty()
	flight_section.visible = in_flight
	flight_mode.visible = in_flight
	flight_fix_button.visible = in_flight and not fix.is_empty()
	if not in_flight:
		flight_label.text = "Not in the air here. A flight starts at a key with no foot on the ground."
		return
	var first: SFKey = flight[&"first"]
	flight_mode.select(flight_mode.get_item_index(first.flight_mode))
	var line: String = SFMotionAnalysis.flight_line({&"first_frame": first.frame, &"solution": solution, &"fix": fix})
	var v: Vector3 = solution.get(&"v0", Vector3.ZERO)
	flight_label.text = "%s.\nTake-off %.1f m/s (%.1f forward, %.1f up)." % [line, v.length(), Vector2(v.x, v.z).length(), v.y]
	if not fix.is_empty():
		flight_fix_button.text = "Move landing key to frame %d" % fix[&"frame"]
