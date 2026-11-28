class_name SFXComponent extends Node

@export_category("Audio Settings")
@export var randomize_pitch: bool = true

@export_category("Sound Effects")
@export var audio_bus:StringName = &"sfx"
@export_subgroup("Movement")
@export var grid_sound: AudioStream
@export var grid_volume: float = -10.0

@export_subgroup("Game Over")
@export var death_sound: AudioStream
@export var death_volume: float = -10.0

func play_movement_sound() -> void:
	pass

func play_death_sound() -> void:
	pass
