class_name SegmentComponent extends Node

@export_group("Body Properties")
@export var segment_scene: PackedScene
@export var initial_segment_size: int = 3

@export var length_tracker_component:LengthTrackerComponent

var active_segments: Array[Node3D] = []
var trail_history: Array[Transform3D] = []

func initialize_history(start_transform: Transform3D) -> void:
	trail_history.append(start_transform)
	

func spawn_initial_tail(parent_node: Node, start_pos: Vector3, speed: float, cell_size: float) -> void:
	if not segment_scene:
		return
	for i in range(initial_segment_size):
		var new_segment = segment_scene.instantiate()
		new_segment.speed = speed
		new_segment.cell_size = cell_size
		parent_node.add_child(new_segment)
		new_segment.global_position = start_pos
		active_segments.append(new_segment)
	
	if length_tracker_component:
		length_tracker_component.initialize(active_segments.size())

func record_history(head_transform: Transform3D) -> void:
	trail_history.push_front(head_transform)
	var required_history = active_segments.size() + 1 + 5 # plus 5 for when execute_rewind is called so as to know where to rewind
	while trail_history.size() > required_history:
		trail_history.pop_back()

func move_segments() -> void:
	for i in range(active_segments.size()):
		var segment = active_segments[i]
		var history_index = i 
		if history_index < trail_history.size():
			var target_transform = trail_history[history_index]
			if segment.has_method("set_target_transform"):
				segment.set_target_transform(target_transform)

func spawn_segment(parent_node: Node, speed: float, cell_size: float) -> void:
	if not segment_scene or trail_history.is_empty():
		return
	var new_segment = segment_scene.instantiate()
	new_segment.speed = speed
	new_segment.cell_size = cell_size
	var anchor_index = trail_history.size() - 6 if trail_history.size() > 6 else trail_history.size() - 1
	var spawn_anchor = trail_history[anchor_index]
	parent_node.add_child(new_segment)
	new_segment.global_position = spawn_anchor.origin
	new_segment.global_transform.basis = spawn_anchor.basis.orthonormalized()
	active_segments.append(new_segment)

func update_segment_properties(speed: float, cell_size: float) -> void:
	for segment in active_segments:
		if is_instance_valid(segment):
			segment.speed = speed
			segment.cell_size = cell_size

func amputate_segments(count: int) -> void:
	if count <= 0 or active_segments.size() < initial_segment_size:
		return
	var actual_removals = min(count, active_segments.size())
	for i in range(actual_removals):
		var severed_segment = active_segments.pop_back()
		if is_instance_valid(severed_segment):
			severed_segment.queue_free()

func process_segment_interpolation(delta: float) -> void:
	for segment in active_segments:
		if is_instance_valid(segment) and segment.is_moving:
			var to_target = segment.target_position - segment.global_position
			var distance_to_target = to_target.length()
			var step = segment.speed * delta
			
			if step >= distance_to_target:
				segment.global_position = segment.target_position
				segment.is_moving = false
			else:
				segment.global_position = segment.global_position.move_toward(segment.target_position, step)

func execute_rewind(rewind_count: int, head_node: Node3D) -> void:
	var max_safe_rewind = trail_history.size() - active_segments.size() - 1 
	var actual_rewind = min(rewind_count, max(1, max_safe_rewind))
	
	trail_history = trail_history.slice(actual_rewind)
	
	var new_head_anchor = trail_history.front() 
	head_node.global_position = new_head_anchor.origin
	head_node.global_transform.basis = new_head_anchor.basis.orthonormalized()
	
	for i in range(active_segments.size()): 
		var segment = active_segments[i]
		if i < trail_history.size():
			var target_anchor = trail_history[i]
			segment.global_position = target_anchor.origin
			segment.global_transform.basis = target_anchor.basis.orthonormalized()
			
			if segment.has_method("set_target_transform"):
				segment.set_target_transform(target_anchor)
				segment.is_moving = false
