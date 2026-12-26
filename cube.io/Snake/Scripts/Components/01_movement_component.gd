extends Node
class_name MovementComponent

signal cell_reached_signal(cell: Vector3)
signal wall_collision_detected()

var target_cell: Vector3
var current_cell: Vector3
var queued_turn: Vector3 = Vector3.ZERO

func initialize(body: CharacterBody3D, cell_size: float) -> void:
	var forward_dir = -body.global_transform.basis.z
	current_cell = Global.snap_to_grid(body.global_position)
	target_cell = current_cell + (forward_dir * cell_size)

func process_movement(delta: float, body: CharacterBody3D, speed: float, cell_size: float) -> void:
	var to_target = target_cell - body.global_position
	var distance = to_target.length_squared()
	var step = speed * delta
	if distance <= step * step:
		snap_to_cell(body, cell_size)
		return

	body.velocity = to_target / sqrt(distance) * speed
	body.move_and_slide()

	if body.get_slide_collision_count() > 0:
		wall_collision_detected.emit()

func is_at_cell(current_pos: Vector3, speed: float, delta: float) -> bool:
	return (speed * delta) >= current_pos.distance_to(target_cell)

func snap_to_cell(body: CharacterBody3D, cell_size: float) -> void:
	var forward_dir = -body.global_transform.basis.z
	body.global_position = target_cell
	current_cell = Global.snap_to_grid(target_cell)
	
	## Broadcast that the physical snap occurred, allowing Root to update tail/health
	cell_reached_signal.emit(current_cell)
	
	# Calculate the next target cell
	var raw_target = current_cell + (forward_dir * cell_size)
	target_cell = Global.snap_to_grid(raw_target)

func apply_turn(body: CharacterBody3D, cell_size: float) -> void:
	if queued_turn.x != 0:
		var yaw_rads = queued_turn.x * deg_to_rad(-90)
		body.rotate_object_local(Vector3.UP, yaw_rads)
	elif queued_turn.y != 0:
		var pitch_rads = queued_turn.y * deg_to_rad(90)
		body.rotate_object_local(Vector3.RIGHT, pitch_rads)
	elif queued_turn.z != 0:
		var roll_rads = queued_turn.z * deg_to_rad(90)
		body.rotate_object_local(Vector3.FORWARD, roll_rads)
	
	queued_turn = Vector3.ZERO
	body.global_transform = body.global_transform.orthonormalized() 
	update_orientation(body, cell_size)

func update_orientation(body: CharacterBody3D, cell_size: float) -> void:
	var raw_forward = -body.global_transform.basis.z
	var forward_dir = Vector3( 
		round(raw_forward.x), 
		round(raw_forward.y), 
		round(raw_forward.z)
	)
	var raw_target_cell = current_cell + (forward_dir * cell_size)
	target_cell = Global.snap_to_grid(raw_target_cell)
