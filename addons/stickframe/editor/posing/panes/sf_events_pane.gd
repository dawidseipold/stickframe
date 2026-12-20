@tool
class_name SFEventsPane
extends SFInspectorPane
## Events tab (#27): the whole tab is an [SFEventsPanel]; the timeline shows and drags the same
## events.

var events_panel: SFEventsPanel


func _init(workspace: SFPoseWorkspace) -> void:
	super(workspace, "EventsPane")
	events_panel = SFEventsPanel.new()
	events_panel.name = "EventsPanel"
	events_panel.load_types()
	events_panel.playhead = func() -> int: return ws._timeline.frame if ws._timeline != null else 0
	events_panel.changed.connect(ws._clip_changed)
	events_panel.event_selected.connect(func(e: SFEvent) -> void:
		if ws._timeline != null:
			ws._timeline.selected_event = e)
	add_child(events_panel)
