class_name MassSynth extends Ability


func payload(body:Snake) -> void:
	body.powerup_collected.emit("mass_synth")
	body.grow_segment.emit()
