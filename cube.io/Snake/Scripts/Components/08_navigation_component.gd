class_name NavigationComponent extends Node3D

@export_category("Trail Visuals")
@export var dot_mesh: Mesh
@export var dot_material:ShaderMaterial
@export var dot_size: float = 0.2
@export var dot_spacing: float = 0.4 # Lower = more dense line
@export var allow_nav:bool = false

var _dots: Array[MeshInstance3D] = []


func process_navigation(body: CharacterBody3D, cell_size: float) -> void:
	if not allow_nav :
		hide_all_dots()
		_dots.clear()
		return
	var powerups = get_tree().get_nodes_in_group("powerups")
	if powerups.is_empty():
		hide_all_dots()
		return
		
	var nearest = get_nearest_node(body.global_position, powerups)
	if not nearest:
		hide_all_dots()
		return
		
	draw_grid_route(body, nearest, cell_size)

func get_nearest_node(origin: Vector3, nodes: Array[Node]) -> Node3D:
	var nearest: Node3D = null
	var min_dist = INF
	for node in nodes:
		var powerup_state = node is Powerup3d and node.current_state == Powerup3d.State.IDLE
		if node is Node3D and powerup_state:
			var dist = origin.distance_to(node.global_position)
			if dist < min_dist:
				min_dist = dist
				nearest = node
	return nearest

func draw_grid_route(body: CharacterBody3D, target: Node3D, cell_size: float) -> void:
	if target is Powerup3d:
		set_material_property(target)
	# 1. Setup the starting coordinates
	var current_cell = Global.snap_to_grid(body.global_position)
	var target_cell = Global.snap_to_grid(target.global_position)
	
	# Clean the forward vector to ensure strict grid alignment
	var raw_fwd = -body.global_transform.basis.z
	var current_dir = Vector3(round(raw_fwd.x), round(raw_fwd.y), round(raw_fwd.z))
	
	# 2. Build the Cell-by-Cell Route
	var path_cells: Array[Vector3] = []
	var router_pos = current_cell
	var steps = 0
	
	# Smart Orthogonal Router: Steps through the grid until it hits the target cell
	while router_pos.distance_to(target_cell) > 0.1 and steps < 200:
		steps += 1
		var best_dir = Vector3.ZERO
		var min_dist = INF
		
		# Strategy A: Try to keep going straight to avoid zigzag lines
		var straight_neighbor = router_pos + (current_dir * cell_size)
		if straight_neighbor.distance_to(target_cell) < router_pos.distance_to(target_cell):
			best_dir = current_dir
		else:
			# Strategy B: If straight doesn't help, find the best 90-degree turn
			var dirs = [Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
			for d in dirs:
				if d == -current_dir: continue # Prevent 180-degree backtracking
				
				var neighbor = router_pos + (d * cell_size)
				var dist = neighbor.distance_to(target_cell)
				if dist < min_dist:
					min_dist = dist
					best_dir = d
					
		router_pos += (best_dir * cell_size)
		current_dir = best_dir
		path_cells.append(router_pos)

	# 3. Interpolate the Dots along the generated route
	var waypoints = [body.global_position]
	waypoints.append_array(path_cells)
	
	var active_dot_index = 0
	for i in range(waypoints.size() - 1):
		var p1 = waypoints[i]
		var p2 = waypoints[i+1]
		var segment_length = p1.distance_to(p2)
		var num_dots_in_segment = max(1, int(segment_length / dot_spacing))
		
		for j in range(num_dots_in_segment):
			var dot = get_or_create_dot(active_dot_index,dot_material)
			var fraction = float(j) / float(num_dots_in_segment)
			dot.global_position = p1.lerp(p2, fraction)
			dot.show()
			active_dot_index += 1

	# 4. Hide any unused dots left over in the pool
	for i in range(active_dot_index, _dots.size()):
		_dots[i].hide()

# Dynamic Object Pool: Expands automatically based on route length
func get_or_create_dot(index: int,material:ShaderMaterial) -> MeshInstance3D:
	if index >= _dots.size():
		var dot = MeshInstance3D.new()
		dot.mesh = dot_mesh
		dot.material_override = material
		dot.scale = Vector3.ONE * dot_size
		dot.top_level = true # Frees the dot from the snake's local rotation
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_dots.append(dot)
	return _dots[index]

func hide_all_dots() -> void:
	for dot in _dots:
		dot.hide()

func set_material_property(powerup:Powerup3d) -> void:
	if not dot_material:
		return
	
	dot_material.set_shader_parameter("center_color", powerup.center_color)
	dot_material.set_shader_parameter("edge_color", powerup.edge_color)
