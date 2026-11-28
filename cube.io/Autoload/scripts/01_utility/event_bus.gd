extends Node
class_name GlobalEventBus

@warning_ignore("unused_signal")
signal player_died(cells_traveled: int,cause:String)  # Broadcasts when the snake dies, carrying the odometer data

@warning_ignore("unused_signal")
signal revive_accepted     # Broadcasts when the player taps "Revive" in the Lifeline menu

@warning_ignore("unused_signal")
signal revive_expired          # Broadcasts when the timer runs out or the player taps the screen to skip

@warning_ignore("unused_signal")
signal execute_turn(queued_turn:Vector3)     
