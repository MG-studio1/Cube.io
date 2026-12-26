extends Node
class_name SnakeDebug
@export var allow_debug:bool = true
@export var length_tracker_component: LengthTrackerComponent


func _process(_delta: float) -> void:
	if not allow_debug or not ActiveScreen.debug_panel.visible:
		return
	
	if length_tracker_component:
		ActiveScreen.debug_panel.add_property("CurrentLength",length_tracker_component.current_length,4)
		ActiveScreen.debug_panel.add_property("PeakLength",length_tracker_component.highest_length,5)
		ActiveScreen.debug_panel.add_property("LowestLength",length_tracker_component.lowest_length,6)
