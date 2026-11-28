extends Node3D
class_name CameraPivot

signal camera_add_trauma(amount: float)

@export_group("Tracking")
@export var target: CharacterBody3D
@export var camera: Camera3D
@export var local_offset: Vector3 = Vector3(0.0, 1.5, 4.0)

@export_group("Cinematics")
@export var enable_death_cam_pan: bool = true # THE TOGGLE: Turns the side-pan on/off
@export var death_pan_angle: float = 90.0 # Degrees to rotate the camera (90 is full side-profile)

@export_group("Camera Shake (Juice)")
@export var max_offset: Vector2 = Vector2(0.8, 0.8)
@export var max_roll: float = 0.1 
@export var trauma_decay: float = 1.5 
@export var noise_speed: float = 60.0 

@export_group("Smoothing Physics")
@export var position_smooth_speed: float = 6.0
@export var rotation_smooth_speed: float = 4.0

var trauma: float = 0.0
var time: float = 0.0
var noise: FastNoiseLite = FastNoiseLite.new()
var is_dead: bool = false # Tracks the state to lock the camera

func _ready() -> void:
	top_level = true
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	
	EventBus.player_died.connect(on_death)
	EventBus.revive_accepted.connect(on_revive) # Must listen for revival to snap back!
	
	if camera:
		camera_add_trauma.connect(add_trauma)
		CameraSettings.active_camera = camera
		camera.fov = CameraSettings.get_fov()
		camera.global_position.y = CameraSettings.get_camera_height()
	
	position_smooth_speed = CameraSettings.get_follow_speed()
	rotation_smooth_speed = CameraSettings.get_rotation_speed()
	death_pan_angle = CameraSettings.get_death_pan_angle()
	
	CameraSettings.follow_speed_changed.connect(func(val): position_smooth_speed = val)
	CameraSettings.rotation_speed_changed.connect(func(val): rotation_smooth_speed = val)
	CameraSettings.camera_height_changed.connect(func(val): if camera:camera.global_position.y = val)
	CameraSettings.death_pan_angle_changed.connect(func(val): death_pan_angle = val)

func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		var current_basis = global_transform.basis
		var target_basis = target.global_transform.basis
		
		if is_dead and enable_death_cam_pan:
			target_basis = target_basis.rotated(Vector3.UP, deg_to_rad(death_pan_angle))
		
		global_transform.basis = current_basis.slerp(target_basis, rotation_smooth_speed * delta).orthonormalized()
		
		var ideal_position = target.global_position + (target_basis * local_offset)
		global_position = global_position.lerp(ideal_position, position_smooth_speed * delta)

func _process(delta: float) -> void:
	if not camera: return
	
	trauma = maxf(trauma - trauma_decay * delta, 0.0)
	var shake_power = trauma * trauma
	
	if shake_power == 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		camera.rotation.z = 0.0
		return
	
	time += delta * noise_speed
	
	var noise_x = noise.get_noise_2d(time, 0.0)
	var noise_y = noise.get_noise_2d(0.0, time)
	var noise_z = noise.get_noise_2d(time, time)
	
	camera.h_offset = max_offset.x * shake_power * noise_x
	camera.v_offset = max_offset.y * shake_power * noise_y
	camera.rotation.z = max_roll * shake_power * noise_z

func add_trauma(amount: float) -> void:
	if amount <= 0.0: return
	trauma = clampf(trauma + amount, 0.0, 1.0)

func on_death(_cells: int, cause: String) -> void:
	is_dead = true
	var death_trauma_amount: float = 0.8 if cause != "index_0" else 1.0
	camera_add_trauma.emit(death_trauma_amount)

func on_revive() -> void:
	is_dead = false 
