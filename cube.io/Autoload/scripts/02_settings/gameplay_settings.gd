extends Node

signal volume_changed(bus_name: String, linear_val: float)
signal fov_changed(new_fov: float)
signal vsync_changed(is_on: bool)
signal aa_changed(aa_index: int)
signal  nav_assist_changed(is_on:bool)
signal follow_speed_changed(new_speed: float)
signal rotation_speed_changed(new_speed: float)
signal camera_height_changed(new_height: float)
signal death_pan_angle_changed(new_angle: float)

var active_camera: Camera3D
var assist_navigation:bool = false
var camera_follow_speed: float = 6.0
var camera_rotation_speed: float = 4.0
var camera_y_height: float = 1.5
var death_pan_angle: float = 90.0

func set_volume(bus_name: String, linear_val: float) -> void:
	var bus_idx = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0: return
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(linear_val))
	volume_changed.emit(bus_name, linear_val)

func get_volume(bus_name: String) -> float:
	var bus_idx = AudioServer.get_bus_index(bus_name)
	return db_to_linear(AudioServer.get_bus_volume_db(bus_idx)) if bus_idx >= 0 else 0.0

func set_fov(new_fov: float) -> void:
	if is_instance_valid(active_camera):
		active_camera.fov = new_fov
		fov_changed.emit(new_fov)

func get_fov() -> float:
	return active_camera.fov if is_instance_valid(active_camera) else 75.0

func set_vsync(is_on: bool) -> void:
	var mode = DisplayServer.VSYNC_ENABLED if is_on else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)
	vsync_changed.emit(is_on)

func get_vsync() -> bool:
	return DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED

func set_nav_assist(is_on:bool) -> void:
	assist_navigation = is_on
	nav_assist_changed.emit(is_on)

func get_nav_assist() -> bool:
	return assist_navigation

func set_aa(index: int) -> void:
	get_viewport().msaa_3d = index as Viewport.MSAA
	aa_changed.emit(index)

func get_aa() -> int:
	return get_viewport().msaa_3d as int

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
	camera_y_height = val
	camera_height_changed.emit(val)

func get_camera_height() -> float:
	return camera_y_height

func set_death_pan_angle(val: float) -> void:
	death_pan_angle = val
	death_pan_angle_changed.emit(val)

func get_death_pan_angle() -> float:
	return death_pan_angle
