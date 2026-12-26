class_name Purge extends Ability

@export var segment_count:int = 1

func payload(body:Snake) -> void:
	body.powerup_collected.emit("purge")
	body.amputate_segments(segment_count)
