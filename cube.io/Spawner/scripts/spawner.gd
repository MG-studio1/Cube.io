extends Node3D
class_name Spawner

@export_category("Spawning Logic")
@export_group("Spawning_Range")
@export var min_grid:Vector3 = Vector3(-21.5,-21.5,-21.5)
@export var max_grid:Vector3 = Vector3(21.5,21.5,21.5)
@export_group("Spawning_Object")
@export var spawn_pool: Array[SpawnItem] = [] 
@export var initial_spawn_count: int = 75
@export var max_spawnable_objects: int = 75
@export var spawn_interval: float = 2.5 

var cell_size: float = Global.cell_size
var player: Snake

var active_spawned_objects: Array[Node3D] = []
var base_grid: Array[Vector3]

var spawn_timer:Timer

var spawn_shape: BoxShape3D
var spawn_query: PhysicsShapeQueryParameters3D
var total_spawn_weight: float = 0.0

func _ready() -> void:
	await get_tree().process_frame
	player = Global.player
	
	setup_physics_cache()
	calculate_total_weight()
	generate_base_grid()
	
	EventBus.player_died.connect(on_player_died)
	EventBus.revive_accepted.connect(on_player_revived)
	
	for i in range(initial_spawn_count):
		spawn_object()
	create_spawn_timer()

func setup_physics_cache() -> void:
	spawn_shape = BoxShape3D.new()
	spawn_shape.size = Vector3(cell_size, cell_size, cell_size)
	spawn_query = PhysicsShapeQueryParameters3D.new()
	spawn_query.shape = spawn_shape

func calculate_total_weight() -> void:
	total_spawn_weight = 0.0
	for item in spawn_pool:
		if item and item.item_scene:
			total_spawn_weight += item.spawn_weight

func generate_base_grid() -> void:
	base_grid.clear()
	# Pre-allocate memory
	var expected_size = int(max_grid.x - min_grid.x + 1) * int(max_grid.y - min_grid.y + 1) * int(max_grid.z - min_grid.z + 1)
	base_grid.resize(expected_size)
	
	var index = 0
	for x in range(min_grid.x, max_grid.x + 1):
		for y in range(min_grid.y, max_grid.y + 1):
			for z in range(min_grid.z, max_grid.z + 1):
				base_grid[index] = Vector3(x, y, z) * cell_size
				index += 1
				
	base_grid.resize(index)     # Chop off any empty trailing Vector3(0,0,0) slots 

func spawn_object() -> void:
	if active_spawned_objects.size() >= max_spawnable_objects:
		return
	var choosen_item:PackedScene = choose_random_item()
	if not choosen_item:
		return
	
	var safe_pos = get_safe_spawn_point()
	if safe_pos != null:
		var new_obj = choosen_item.instantiate()
		get_parent().add_child.call_deferred(new_obj)
		new_obj.set_deferred("global_position", safe_pos)
		
		new_obj.set_meta("assigned_cell", safe_pos)
		
		active_spawned_objects.append(new_obj)
		new_obj.tree_exited.connect(on_object_eaten.bind(new_obj))

func choose_random_item() -> PackedScene:
	if spawn_pool.is_empty() or total_spawn_weight == 0.0:
		return null
	
	var random_roll = randf_range(0.0, total_spawn_weight)
	var current_weight: float = 0.0
	
	for item in spawn_pool:
		if item and item.item_scene:
			current_weight += item.spawn_weight
			if random_roll <= current_weight:
				return item.item_scene
				
	return null

func get_safe_spawn_point():
	if base_grid.is_empty():
		return null
	
	var max_attempts = 50 
	
	for attempt in range(max_attempts):
		var random_index = randi() % base_grid.size()
		var test_cell = base_grid[random_index]
		
		# 1. Check if the player is occupying this cell
		var overlaps_player = false
		if player:
			if test_cell == player.grid_movement.current_cell:
				overlaps_player = true
			else:
				for segment in player.segment_component.active_segments:
					if is_instance_valid(segment) and Global.snap_to_grid(segment.global_position) == test_cell:
						overlaps_player = true
						break
						
		if overlaps_player:
			continue
			
		# 2. Check if physics objects block this cell (Fails during _ready loop)
		if is_cell_blocked_by_physics(test_cell):
			continue
			
		# 3.Check active array for things spawned in the exact same frame
		var overlaps_spawns = false
		for obj in active_spawned_objects:
			if is_instance_valid(obj):
				var occupied_pos = obj.get_meta("assigned_cell") if obj.has_meta("assigned_cell") else obj.global_position  # Read the memory tag if it exists. If not, fallback to physics position.
				if occupied_pos.is_equal_approx(test_cell):
					overlaps_spawns = true
					break
				
		if overlaps_spawns:
			continue
			
		return test_cell   # If it passes all 3 checks, it is mathematically safe.
	return null

func is_cell_blocked_by_physics(cell_coordinates: Vector3) -> bool:
	var space_state = get_world_3d().direct_space_state
	spawn_query.transform = Transform3D(Basis(), cell_coordinates)
	var result = space_state.intersect_shape(spawn_query)
	return not result.is_empty()

func on_object_eaten(destroyed_obj: Node3D) -> void:
	active_spawned_objects.erase(destroyed_obj)

func clean_active_objects_array() -> void:
	active_spawned_objects = active_spawned_objects.filter(func filter(obj): return is_instance_valid(obj))

func on_spawn_timer_timeout() -> void:
	clean_active_objects_array()
	if active_spawned_objects.size() < max_spawnable_objects:
		spawn_object()

func create_spawn_timer() -> void:
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.autostart = true
	spawn_timer.timeout.connect(on_spawn_timer_timeout)
	add_child(spawn_timer)

func on_player_died(_cells: int, _cause: String) -> void:
	if spawn_timer:
		spawn_timer.paused = true

func on_player_revived() -> void:
	if spawn_timer:
		spawn_timer.paused = false
