extends Control

@export var pause_manager:PauseManager

@export var resume_btn:Button
@export var restart_btn:Button
@export var mainmenu_btn:Button
@export_file("*.tscn") var mainmenu_scene_path: String


func _ready() -> void:
	if restart_btn:restart_btn.pressed.connect(restart_game)
	if resume_btn:resume_btn.pressed.connect(resume_game)
	if mainmenu_btn:mainmenu_btn.pressed.connect(quit_game)

func resume_game() -> void:
	if pause_manager:
		pause_manager.resume_game()

func restart_game() -> void:
	ActiveScreen.reload_current_scene()

func quit_game() -> void:
	ActiveScreen.change_scene(mainmenu_scene_path)
