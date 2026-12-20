@tool
class_name SFChainPane
extends SFInspectorPane
## Chain tab, the transitions tester (#18): the whole tab is an [SFTransitionsPanel]. While it is
## open the stage shows the result (clips with repeats and transitions), and posing is off so no
## key gets its pose.

var transitions_panel: SFTransitionsPanel


func _init(workspace: SFPoseWorkspace) -> void:
	super(workspace, "ChainPane")
	transitions_panel = SFTransitionsPanel.new()
	transitions_panel.name = "TransitionsPanel"
	transitions_panel.recipes_dir = ws.settings.library_root.path_join("recipes")
	transitions_panel.clip_list = func() -> Array:
		var out: Array = []
		if ws._library != null:
			for path in ws._library.get_all(SFLibrary.Tab.CLIPS):
				out.append([path, path.get_file().get_basename()])
		return out
	# The clip open here, with its unsaved edits, plays as it is now.
	transitions_panel.resolve = func(path: String) -> SFAnimation:
		if path == ws._clip_path and ws._clip != null:
			return ws._clip
		return SFData.load_resource(path) as SFAnimation
	transitions_panel.sampler = func(anim: SFAnimation, frame: float, stepped: bool) -> SFPose:
		return SFClipTiming.sample(anim, frame, stepped, ws._rig.skeleton if ws._rig != null else null, ws._flight_point(), ws._gravity(), ws._feet_of(), ws.step_settings)
	transitions_panel.character = ws.get_character_id
	transitions_panel.frame_changed.connect(func(_f: int) -> void: ws._show_transition_frame())
	transitions_panel.rebuilt.connect(func() -> void: ws._show_transition_frame())
	add_child(transitions_panel)
