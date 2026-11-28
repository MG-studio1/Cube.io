class_name MassSynth extends Ability


func payload(body:Snake) -> void:
	body.grow_segment.emit()
