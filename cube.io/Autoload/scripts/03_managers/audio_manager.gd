extends Node

var audio_pool: Array[AudioStreamPlayer] = []
var pool_size: int = 8


func _ready() -> void:
	for i in range(pool_size):
		var player = AudioStreamPlayer.new()
		add_child(player)
		audio_pool.append(player)

func play_sfx(sound_resource: AudioStream,audio_bus:StringName, randomize_pitch: bool = false) -> void:
	if not sound_resource:
		return
	for player in audio_pool:
		if not player.playing:
			player.stream = sound_resource
			player.bus  = audio_bus
			if randomize_pitch:
				player.pitch_scale = randf_range(0.9, 1.1)
			else:
				player.pitch_scale = 1.0
			player.play()
			return
