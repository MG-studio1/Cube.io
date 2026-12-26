class_name Overclock extends Ability

@export_range(0.0,2.0,0.1) var speed_amount:float = 0.25


func payload(body:Snake) -> void:
	body.powerup_collected.emit("overclock")
	body.apply_speed.emit(speed_amount)
