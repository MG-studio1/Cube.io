extends CanvasLayer

@export var debug_panel:DebugPanel
@export var screen_cover:ColorRect
@export var transition_time:float = 0.4

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen_cover.modulate.a = 0.0
	screen_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE

func reload_current_scene() -> void:
	execute_transition("")

func change_scene(scene_path: String) -> void:
	execute_transition(scene_path)

func execute_transition(path: String) -> void:
	screen_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	
	var tween = create_tween()
	tween.tween_property(screen_cover, "modulate:a", 1.0, transition_time)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	
	var is_paused = get_tree().paused
	if is_paused:
		get_tree().paused = !get_tree().paused
	if path == "":
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	
	tween = create_tween()
	tween.tween_property(screen_cover, "modulate:a", 0.0, transition_time)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	
	screen_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
