class_name HealthComponent extends Node

signal game_over_triggered(cause: String)

@export var bite_tolerance: float = 0.1
@export var grace_period_time: float = 1.0
var is_dead: bool = false
var is_invulnerable: bool = false



func check_self_bite(head_position: Vector3, active_segments: Array[Node3D], cell_size: float) -> void:
	if is_dead or is_invulnerable:   # Bypass the bite check during the post-revive grace period and when dead
		return
	var start_index = 3
	if active_segments.size() <= start_index:
		return
	var death_distance = cell_size * bite_tolerance
	var death_distance_squared = death_distance * death_distance
	for i in range(start_index, active_segments.size()):
		var segment = active_segments[i]
		if is_instance_valid(segment):
			var offset = head_position - segment.global_position
			if offset.length_squared() < death_distance_squared:
				trigger_death("index_0")
				return

func trigger_death(cause: String) -> void:
	if is_dead:
		return
	is_dead = true
	game_over_triggered.emit(cause)

func on_revive() -> void:
	is_dead = false
	is_invulnerable = true
	get_tree().create_timer(grace_period_time).timeout.connect(func(): is_invulnerable = false)
