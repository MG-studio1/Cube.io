extends Node


const cell_size: float = 0.5
var player: Node3D = null 
var assist: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func snap_to_grid(pos: Vector3) -> Vector3:
	return pos.snapped(Vector3(cell_size, cell_size, cell_size))
