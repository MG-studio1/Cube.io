class_name Stasis extends Ability

@export_range(0.00,2.25) var deceleration_amount:float = 0.25

func payload(body:Snake) -> void:
	body.powerup_collected.emit("stasis")
	body.apply_deceleration.emit(deceleration_amount)
	
