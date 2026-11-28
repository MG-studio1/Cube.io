extends Node

signal input_mode_changed(new_mode: int)
signal button_layout_changed(new_layout:int)
signal mapping_changed()

enum InputMode {
	FULL_BUTTON,
	HYBRID,
	FULL_SWIPE 
}

enum ButtonLayout{
	BUTTON_LAYOUT_A,
	BUTTON_LAYOUT_B
}

enum HybridSlot {
	BUTTONS,
	HORIZONTAL_SWIPE,
	VERTICAL_SWIPE
}

enum SwipeZone {
	LEFT_SCREEN,
	RIGHT_SCREEN,
	GLOBAL
}

var current_mode: int = InputMode.FULL_SWIPE
var current_layout: int = ButtonLayout.BUTTON_LAYOUT_B

var hybrid_mapping: Dictionary = {
	"yaw": HybridSlot.HORIZONTAL_SWIPE,
	"pitch": HybridSlot.VERTICAL_SWIPE,
	"roll": HybridSlot.BUTTONS
}

var full_swipe_mapping: Dictionary = {
	"yaw": {"zone": SwipeZone.GLOBAL, "swipe_type": "horizontal"},
	"pitch": {"zone": SwipeZone.LEFT_SCREEN, "swipe_type": "vertical"},
	"roll": {"zone": SwipeZone.RIGHT_SCREEN, "swipe_type": "vertical"}
}

func set_input_mode(mode: int) -> void:
	current_mode = mode
	input_mode_changed.emit(current_mode)
	mapping_changed.emit()

func set_button_layout(layout: int) -> void:
	current_layout = layout
	button_layout_changed.emit(layout)
	mapping_changed.emit()

func set_hybrid_mapping(axis: String, slot: int) -> void:
	if not hybrid_mapping.has(axis): return
	
	# Validation: Ensure axis only uses permitted slots[cite: 4].
	if not _is_hybrid_slot_valid_for_axis(axis, slot):
		return
		
	# Validation: Prevent Swipe conflicts. Only two actions can use swipes.
	# If a swipe slot is chosen, unassign it from any other axis using it.
	if slot != HybridSlot.BUTTONS:
		for key in hybrid_mapping.keys():
			if key != axis and hybrid_mapping[key] == slot:
				hybrid_mapping[key] = HybridSlot.BUTTONS # Revert the stolen slot to buttons
				
	hybrid_mapping[axis] = slot
	mapping_changed.emit()

func _is_hybrid_slot_valid_for_axis(axis: String, slot: int) -> bool:
	if slot == HybridSlot.BUTTONS: 
		return true
		
	match axis:
		"yaw":
			# Yaw can only be horizontal swipe or buttons[cite: 4].
			return slot == HybridSlot.HORIZONTAL_SWIPE
		"pitch":
			# Pitch can only be vertical swipe or buttons[cite: 4].
			return slot == HybridSlot.VERTICAL_SWIPE
		"roll":
			# Roll can be horizontal swipe, vertical swipe, or buttons[cite: 4].
			return slot == HybridSlot.HORIZONTAL_SWIPE or slot == HybridSlot.VERTICAL_SWIPE
	return false

func set_full_swipe_mapping(axis: String, zone: int, swipe_type: String) -> void:
	if not full_swipe_mapping.has(axis): return
	
	# 1. Base Validation
	if not _is_full_swipe_valid_for_axis(axis, zone, swipe_type):
		return
		
	# 2. Apply the requested change
	full_swipe_mapping[axis] = {"zone": zone, "swipe_type": swipe_type}
	
	# 3. Trigger the auto-resolver to fix any newly created paradoxes
	_resolve_full_swipe_conflicts(axis)
	
	mapping_changed.emit()

func _is_full_swipe_valid_for_axis(axis: String, zone: int, swipe_type: String) -> bool:
	match axis:
		"yaw":
			# Yaw is strictly horizontal, but can be Global
			return swipe_type == "horizontal" and zone in [SwipeZone.LEFT_SCREEN, SwipeZone.RIGHT_SCREEN, SwipeZone.GLOBAL]
		"pitch":
			# Pitch is strictly vertical, and can be Global
			return swipe_type == "vertical" and zone in [SwipeZone.LEFT_SCREEN, SwipeZone.RIGHT_SCREEN, SwipeZone.GLOBAL]
		"roll":
			# Roll can be either direction, but NEVER Global
			return swipe_type in ["horizontal", "vertical"] and zone in [SwipeZone.LEFT_SCREEN, SwipeZone.RIGHT_SCREEN]
	return false

func _resolve_full_swipe_conflicts(trigger_axis: String) -> void:
	var trigger_data = full_swipe_mapping[trigger_axis]
	var is_trigger_global = (trigger_data["zone"] == SwipeZone.GLOBAL)
	
	# RULE 1: Only ONE axis can be GLOBAL at a time.
	if is_trigger_global:
		for other_axis in full_swipe_mapping.keys():
			if other_axis != trigger_axis and full_swipe_mapping[other_axis]["zone"] == SwipeZone.GLOBAL:
				# Demote the competing global axis to the Left Screen as a safe fallback
				full_swipe_mapping[other_axis]["zone"] = SwipeZone.LEFT_SCREEN
				
	# RULE 2: If a swipe type goes GLOBAL, Roll MUST switch to the opposite direction.
	if is_trigger_global:
		if trigger_data["swipe_type"] == "horizontal":
			# Yaw took the whole horizontal plane. Roll must become vertical.
			full_swipe_mapping["roll"]["swipe_type"] = "vertical"
		elif trigger_data["swipe_type"] == "vertical":
			# Pitch took the whole vertical plane. Roll must become horizontal.
			full_swipe_mapping["roll"]["swipe_type"] = "horizontal"
			
	# RULE 3: No two axes can share the exact same (zone, swipe_type).
	# Because Yaw is purely Horizontal and Pitch is purely Vertical, 
	# the ONLY possible conflict is between Roll and whatever axis shares its swipe type.
	var target_overlap_axis = "yaw" if full_swipe_mapping["roll"]["swipe_type"] == "horizontal" else "pitch"
	
	if full_swipe_mapping["roll"]["zone"] == full_swipe_mapping[target_overlap_axis]["zone"]:
		# Conflict detected! Roll is sitting on top of another axis.
		# Force Roll to the opposite side of the screen.
		if full_swipe_mapping[target_overlap_axis]["zone"] == SwipeZone.LEFT_SCREEN:
			full_swipe_mapping["roll"]["zone"] = SwipeZone.RIGHT_SCREEN
		else:
			full_swipe_mapping["roll"]["zone"] = SwipeZone.LEFT_SCREEN
