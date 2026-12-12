class_name Segment extends Node3D

@export var body: Node3D

var speed: float = 4.5
var cell_size: float = Global.cell_size

var target_position: Vector3
var is_moving: bool = false


func set_target_transform(new_transform: Transform3D) -> void:
	target_position = new_transform.origin
	global_transform.basis = new_transform.basis.orthonormalized()
	is_moving = true
