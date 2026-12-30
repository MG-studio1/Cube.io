class_name Snake extends CharacterBody3D

signal on_cell_reached(cell:Vector3)
signal apply_speed(new_speed:float)
signal apply_deceleration
signal grow_segment
signal powerup_collected(powerup_name:String)
signal speed_updated(new_speed: float)

@export_group("Components")
@export var grid_movement: MovementComponent
@export var segment_component: SegmentComponent
@export var input_component: InputComponent
@export var health_component: HealthComponent
@export var vfx_component: VFXComponent
@export var audio_component: SFXComponent
@export var nav_assist_component: NavigationComponent
@export var speed_metric_component: SpeedMetricComponent
@export var length_tracker_component: LengthTrackerComponent
@export var consumption_tracker_component: ConsumptionTracker

@export_group("Body Properties")
@export var speed: float = 2.0:
	set(new_speed):
		var speed_changed: bool = not is_equal_approx(speed, new_speed)
		speed = new_speed
		if is_inside_tree() and segment_component:
			segment_component.update_segment_properties(speed, cell_size)
		if speed_changed and is_inside_tree():
			speed_updated.emit(speed)


var cell_size: float = Global.cell_size:
	set(new_size):
		cell_size = new_size
		if is_inside_tree() and segment_component:
			segment_component.update_segment_properties(speed, cell_size)

var cells_traveled: int = 0
var _segment_properties_initialized: bool = false
var _last_segment_speed: float = 0.0
var _last_segment_cell_size: float = 0.0

func _ready() -> void:
	if Global.player == null:
		Global.player = self
	components_reload()
	
	EventBus.revive_accepted.connect(on_revive_executed)
	grow_segment.connect(segment_grow)
	apply_speed.connect(apply_speed_boost)
	apply_deceleration.connect(_apply_deceleration)
	if consumption_tracker_component:
		powerup_collected.connect(consumption_tracker_component.on_consumable_collected)

func components_reload():
	if health_component:
		health_component.game_over_triggered.connect(on_game_over_triggered)
	
	if speed_metric_component:
		speed_metric_component.initialize(self,speed)
	
	if grid_movement:
		grid_movement.initialize(self, cell_size)
		grid_movement.wall_collision_detected.connect(on_wall_collision)
		grid_movement.cell_reached_signal.connect(on_grid_cell_reached)
	
	if segment_component and grid_movement:
		segment_component.initialize_history(global_transform)
		segment_component.spawn_initial_tail.call_deferred(get_parent(), grid_movement.current_cell, speed, cell_size)

func _physics_process(delta: float) -> void:
	if health_component and health_component.is_dead:
		return
	
	if speed_metric_component and segment_component and length_tracker_component:
		speed = speed_metric_component.process_speed(delta,length_tracker_component.current_length)
		if not _segment_properties_initialized or speed != _last_segment_speed or cell_size != _last_segment_cell_size:
			segment_component.update_segment_properties(speed, cell_size)
			_last_segment_speed = speed
			_last_segment_cell_size = cell_size
			_segment_properties_initialized = true
	
	if ActiveScreen.debug_panel.visible:
		ActiveScreen.debug_panel.add_property("Snake_Speed", speed, 2)
	
	if segment_component:
		segment_component.process_segment_interpolation(delta)
	
	if grid_movement:
		grid_movement.process_movement(delta, self, speed, cell_size)
		
	if health_component and segment_component:
		health_component.check_self_bite(global_position, segment_component.active_segments, cell_size)
	
	if nav_assist_component:
		nav_assist_component.process_navigation(self, cell_size)

func on_grid_cell_reached(cell: Vector3) -> void:
	cells_traveled += 1
	ActiveScreen.debug_panel.add_property("Cells",cells_traveled,1)
	if segment_component:
		segment_component.record_history(global_transform)
	if health_component and health_component.is_dead:
		return
	if audio_component:
		audio_component.play_movement_sound()
	if segment_component:
		segment_component.move_segments()
	if input_component:
		var next_turn = input_component.get_next_turn()
		if next_turn != Vector3.ZERO:
			grid_movement.queued_turn = next_turn
			grid_movement.apply_turn(self, cell_size)
	elif grid_movement and grid_movement.queued_turn != Vector3.ZERO:
		grid_movement.apply_turn(self, cell_size)
	on_cell_reached.emit(cell)

func on_wall_collision() -> void:
	if health_component:
		health_component.trigger_death("index_1")

func on_turn_requested(direction: Vector3) -> void:
	if grid_movement:
		grid_movement.queued_turn = direction

func segment_grow() -> void:
	if segment_component and vfx_component:
		vfx_component.run_digestion_sequence(segment_component.active_segments)
		segment_component.spawn_segment(get_parent(), speed, cell_size)
		if length_tracker_component:
			length_tracker_component.on_segments_added()

func on_game_over_triggered(cause: String) -> void:
	EventBus.player_died.emit(cells_traveled,cause)
	if audio_component:
		audio_component.play_death_sound()
	if vfx_component and segment_component:
		vfx_component.trigger_death_vfx(global_position, get_parent(), segment_component.active_segments)

func apply_speed_boost(add_speed: float) -> void:
	if speed_metric_component:
		speed_metric_component.apply_overclock(add_speed)

func _apply_deceleration(amount: float) -> void:
	if speed_metric_component:
		speed_metric_component.apply_stasis(amount)

func amputate_segments(count: int) -> void:
	if segment_component and vfx_component:
		vfx_component.run_digestion_sequence(segment_component.active_segments)
		segment_component.amputate_segments(count)
		if length_tracker_component:
			length_tracker_component.on_segments_removed(count)

func on_revive_executed(rewind_cells: int = 5) -> void:
	if not health_component or not health_component.is_dead:
		return
	
	segment_component.execute_rewind(rewind_cells, self)
	health_component.on_revive()
	if grid_movement:
		grid_movement.current_cell = Global.snap_to_grid(global_position)
		grid_movement.target_cell = grid_movement.current_cell
		grid_movement.queued_turn = Vector3.ZERO
