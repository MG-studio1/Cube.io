class_name NavigationComponent extends Node3D

@export_category("Trail Visuals")
@export var dot_mesh: Mesh
@export var dot_material:ShaderMaterial
@export var dot_size: float = 0.2
@export var dot_spacing: float = 0.4 # Lower = more dense line
@export var allow_nav:bool = false

var _dots: Array[MeshInstance3D] = []

var _powerup_materials: Dictionary = {}
var _target_powerup_type: StringName = &""
var _active_dot_material: ShaderMaterial
var _navigation_update_time: float = 0.0
var _cached_powerups: Array[Node] = []
var _nav_refresh_interval: float = 0.12

func _ready() -> void:
	_active_dot_material = dot_material

func _get_powerup_type_key(powerup: Powerup3d) -> StringName:
	if powerup.ability != null:
		var ability_script := powerup.ability.get_script() as Script
		if ability_script != null and not ability_script.resource_path.is_empty():
			return StringName(ability_script.resource_path)
	if not powerup.scene_file_path.is_empty():
		return StringName(powerup.scene_file_path)
	return &""

func _cache_powerup_material(powerup: Powerup3d, type_key: StringName) -> void:
	if _powerup_materials.has(type_key):
		return
	if not (powerup.powerup_mesh is GeometryInstance3D):
		push_error("Powerup '%s' must have a GeometryInstance3D powerup_mesh." % powerup.name)
		return

	var geometry := powerup.powerup_mesh as GeometryInstance3D
	var source_material := geometry.get_active_material(0) as ShaderMaterial
	if source_material == null:
		push_error("Powerup '%s' must have a ShaderMaterial on surface 0." % powerup.name)
		return

	var material := source_material.duplicate() as ShaderMaterial
	if material == null:
		push_error("Could not duplicate the navigation material for powerup '%s'." % powerup.name)
		return
	_powerup_materials[type_key] = material

func _sync_powerup_materials(powerups: Array[Node]) -> void:
	var active_types: Dictionary = {}
	for node in powerups:
		if not is_instance_valid(node) or not (node is Powerup3d) or not node.is_node_ready():
			continue
		var powerup := node as Powerup3d
		var type_key := _get_powerup_type_key(powerup)
		if type_key.is_empty():
			push_error("Powerup '%s' needs an ability script or scene path to identify its type." % powerup.name)
			continue
		active_types[type_key] = true
		_cache_powerup_material(powerup, type_key)

	for type_key in _powerup_materials.keys():
		if active_types.has(type_key):
			continue
		var removed_material := _powerup_materials[type_key] as ShaderMaterial
		_powerup_materials.erase(type_key)
		if _active_dot_material == removed_material:
			_target_powerup_type = &""
			_active_dot_material = dot_material
			for dot in _dots:
				if dot.material_override == removed_material:
					dot.material_override = dot_material

func _select_powerup_material(powerup: Powerup3d) -> bool:
	if not is_instance_valid(powerup):
		return false
	var type_key := _get_powerup_type_key(powerup)
	if not _powerup_materials.has(type_key):
		return false
	if type_key != _target_powerup_type:
		_target_powerup_type = type_key
		_active_dot_material = _powerup_materials[type_key] as ShaderMaterial
		for dot in _dots:
			dot.material_override = _active_dot_material
	return true

func process_navigation(body: CharacterBody3D, cell_size: float) -> void:
	if not allow_nav :
		hide_all_dots()
		return
	_navigation_update_time -= 1.0 / Engine.physics_ticks_per_second
	if _navigation_update_time <= 0.0:
		_navigation_update_time = _nav_refresh_interval
		_cached_powerups = get_tree().get_nodes_in_group("powerups")
		var valid_powerups: Array[Node] = []
		for node in _cached_powerups:
			if is_instance_valid(node):
				valid_powerups.append(node)
		_cached_powerups = valid_powerups
		_sync_powerup_materials(_cached_powerups)
	if _cached_powerups.is_empty():
		hide_all_dots()
		return
		
	var nearest = get_nearest_node(body.global_position, _cached_powerups)
	if not nearest:
		hide_all_dots()
		return
		
	draw_grid_route(body, nearest, cell_size)

func get_nearest_node(origin: Vector3, nodes: Array[Node]) -> Node3D:
	var nearest: Node3D = null
	var min_dist = INF
	for node in nodes:
		if not is_instance_valid(node) or not (node is Powerup3d):
			continue
		var powerup := node as Powerup3d
		if powerup.current_state == Powerup3d.State.IDLE:
			var dist = origin.distance_to(node.global_position)
			if dist < min_dist:
				min_dist = dist
				nearest = node
	return nearest

func draw_grid_route(body: CharacterBody3D, target: Node3D, cell_size: float) -> void:
	if not is_instance_valid(target):
		hide_all_dots()
		return
	var powerup := target as Powerup3d
	if powerup == null or not _select_powerup_material(powerup):
		hide_all_dots()
		return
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
			var dot = get_or_create_dot(active_dot_index, _active_dot_material)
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
