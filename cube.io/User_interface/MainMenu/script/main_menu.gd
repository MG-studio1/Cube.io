extends Control

@export var start_btn:Button
@export var quit_btn:Button
@export_file("*.tscn") var gameplay_scene_path: String

func _ready() -> void:
	if start_btn:
		start_btn.pressed.connect(on_start_pressed)
	if quit_btn:
		quit_btn.pressed.connect(on_quit_pressed)

func on_start_pressed() -> void:
	ActiveScreen.change_scene(gameplay_scene_path)

func on_quit_pressed() -> void:
	get_tree().quit()
