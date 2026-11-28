class_name InputComponent extends Node

@export var max_buffer_size: int = 2
@export_range(0.01, 0.20) var swipe_screen_percentage: float = 0.05

var input_buffer: Array[Vector3] = []
var swipe_start_position: Vector2 = Vector2.ZERO
var swipe_start_zone: int = 0 # Locks the screen side where the touch originated
var is_swiping: bool = false 
var dynamic_swipe_distance: float = 50.0

func _ready() -> void:
	update_swipe_threshold() 
	get_tree().root.size_changed.connect(update_swipe_threshold)
	
	# Listen for UI Button presses from the DynamicVirtualController
	EventBus.execute_turn.connect(buffer_turn)

func update_swipe_threshold() -> void:
	var screen_size = get_viewport().get_visible_rect().size
	var shortest_edge = minf(screen_size.x, screen_size.y)
	dynamic_swipe_distance = shortest_edge * swipe_screen_percentage

func _unhandled_input(event: InputEvent) -> void:
	# Keep Keyboard debugging
	if event.is_action_pressed("move_up"): buffer_turn(Vector3(0, 1, 0)) 
	elif event.is_action_pressed("move_down"): buffer_turn(Vector3(0, -1, 0))
	elif event.is_action_pressed("move_left"): buffer_turn(Vector3(-1, 0, 0))
	elif event.is_action_pressed("move_right"): buffer_turn(Vector3(1, 0, 0))
	elif event.is_action_pressed("rot_left"): buffer_turn(Vector3(0, 0, -1))
	elif event.is_action_pressed("rot_right"): buffer_turn(Vector3(0, 0, 1))
	
	if event is InputEventScreenTouch:
		if event.pressed:
			# STATE LOCKING & ZONE DETECTION
			swipe_start_position = event.position
			is_swiping = true
			
			# Determine which side of the screen the swipe started on
			var screen_width = get_viewport().get_visible_rect().size.x
			if swipe_start_position.x < (screen_width / 2.0):
				swipe_start_zone = ControlSettings.SwipeZone.LEFT_SCREEN
			else:
				swipe_start_zone = ControlSettings.SwipeZone.RIGHT_SCREEN
		else:
			is_swiping = false
		
	elif event is InputEventScreenDrag and is_swiping:
		var swipe_vector = event.position - swipe_start_position
		
		if swipe_vector.length() >= dynamic_swipe_distance:
			is_swiping = false # Consume the swipe
			
			# DYNAMIC SWIPE EVALUATION
			var is_horizontal = abs(swipe_vector.x) > abs(swipe_vector.y)
			var swipe_type = "horizontal" if is_horizontal else "vertical"
			
			var target_axis = _query_settings_for_axis(swipe_type, swipe_start_zone)
			if target_axis != "":
				var turn_vector = _map_axis_to_vector(target_axis, swipe_vector, is_horizontal)
				buffer_turn(turn_vector)

# Consults the Data Layer to find out which action owns this swipe
func _query_settings_for_axis(swipe_type: String, start_zone: int) -> String:
	var mode = ControlSettings.current_mode
	
	if mode == ControlSettings.InputMode.FULL_BUTTON:
		return "" # Swipes are completely disabled in Full Button mode
		
	if mode == ControlSettings.InputMode.HYBRID:
		var target_slot = ControlSettings.HybridSlot.HORIZONTAL_SWIPE if swipe_type == "horizontal" else ControlSettings.HybridSlot.VERTICAL_SWIPE
		for axis in ControlSettings.hybrid_mapping:
			if ControlSettings.hybrid_mapping[axis] == target_slot:
				return axis
				
	elif mode == ControlSettings.InputMode.FULL_SWIPE:
		for axis in ControlSettings.full_swipe_mapping:
			var data = ControlSettings.full_swipe_mapping[axis]
			if data["swipe_type"] == swipe_type:
				# It's a match if the zones align, or if this axis is mapped globally
				if data["zone"] == start_zone or data["zone"] == ControlSettings.SwipeZone.GLOBAL:
					return axis
					
	return ""

# Translates the physical finger movement into the exact Vector3 the Snake expects
func _map_axis_to_vector(axis: String, swipe_vector: Vector2, is_horizontal: bool) -> Vector3:
	var dir_sign = 0.0
	
	if is_horizontal:
		dir_sign = sign(swipe_vector.x) # +1 is Right, -1 is Left
	else:
		dir_sign = sign(swipe_vector.y) # +1 is Down, -1 is Up
		
	match axis:
		"yaw":
			# X-axis turn (Yaw)
			return Vector3(dir_sign, 0, 0)
		"pitch":
			# Y-axis turn (Pitch). In Godot UI, Y goes down. 
			# Swiping UP (negative Y) should pitch UP (+1). So we invert dir_sign.
			return Vector3(0, -dir_sign, 0)
		"roll":
			# Z-axis turn (Roll).
			return Vector3(0, 0, dir_sign)
			
	return Vector3.ZERO

func buffer_turn(direction: Vector3) -> void:
	if input_buffer.size() < max_buffer_size:
		input_buffer.append(direction)

func get_next_turn() -> Vector3:
	if not input_buffer.is_empty():
		return input_buffer.pop_front()
	return Vector3.ZERO
