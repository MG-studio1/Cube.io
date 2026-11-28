extends Node

signal fov_changed(new_fov: float)
signal follow_speed_changed(new_speed: float)
signal rotation_speed_changed(new_speed: float)
signal camera_height_changed(new_height: float)
signal death_pan_angle_changed(new_angle: float)

var active_camera: Camera3D
var camera_follow_speed: float = 6.0
var camera_rotation_speed: float = 4.0
var camera_height: float = 1.5
var death_pan_angle: float = 90.0

func set_fov(new_fov: float) -> void:
	if is_instance_valid(active_camera):
		active_camera.fov = new_fov
		fov_changed.emit(new_fov)

func get_fov() -> float:
	return active_camera.fov if is_instance_valid(active_camera) else 75.0

func set_follow_speed(val: float) -> void:
	camera_follow_speed = val
	follow_speed_changed.emit(val)

func get_follow_speed() -> float:
	return camera_follow_speed

func set_rotation_speed(val: float) -> void:
	camera_rotation_speed = val
	rotation_speed_changed.emit(val)

func get_rotation_speed() -> float:
	return camera_rotation_speed

func set_camera_height(val: float) -> void:
	camera_height = val
	camera_height_changed.emit(val)

func get_camera_height() -> float:
	return camera_height

func set_death_pan_angle(val: float) -> void:
	death_pan_angle = val
	death_pan_angle_changed.emit(val)

func get_death_pan_angle() -> float:
	return death_pan_angle
