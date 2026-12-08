extends CanvasLayer

@export var eligible_cells:int = 5
@export var screen_dimmer:ColorRect
@export var menu_root:Control
@export var cause_label:Label
@export var restart_btn:Button
@export var revive_btn:Button
@export var quit_btn:Button
@export var countdown_label:Label
@export_file("*.tscn") var mainmenu_scene_path: String

var menu_tween:Tween
var menu_visible_pos:Vector2
var menu_hidden_pos:Vector2

func _ready() -> void:
	if screen_dimmer:screen_dimmer.hide()
	if countdown_label:countdown_label.hide()
	
	if menu_root:
		await get_tree().process_frame
		menu_visible_pos = menu_root.position
		menu_hidden_pos = Vector2(menu_visible_pos.x, get_viewport().get_visible_rect().size.y + 50)
		
		menu_root.position = menu_hidden_pos
		menu_root.hide()
	
	if restart_btn:restart_btn.pressed.connect(restart_game)
	if revive_btn:revive_btn.pressed.connect(revive_snake)
	if quit_btn:quit_btn.pressed.connect(quit_game)
	
	EventBus.player_died.connect(on_gameover)

func on_gameover(traveled_cells:int,cause:String) -> void:
	if cause_label:
		cause_label.text = cause
	screen_effect(true)
	panel_effect(true)
	var is_eligible = (traveled_cells >= eligible_cells)
	if revive_btn:revive_btn.disabled = true if !is_eligible else false
	

func revive_snake():
	panel_effect(false)
	screen_effect(false)
	
	initialize_countdown()
	EventBus.revive_accepted.emit()

func initialize_countdown() -> void:
	if countdown_label:
		countdown_label.show()
		for i in range(3,-1,-1):
			var label_text:String = str(i) if i!=0 else "Go!"
			countdown_label.text = label_text
			#play_sound()
			await get_tree().create_timer(0.3,true,false,true).timeout
		countdown_label.hide()

func restart_game() -> void:
	ActiveScreen.reload_current_scene()

func screen_effect(is_paused:bool) -> Tween:
	if not screen_dimmer: return
	
	var active_tween:Tween = create_tween()
	if active_tween and active_tween.is_valid():
		active_tween.kill()
		
	active_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	
	if is_paused:
		screen_dimmer.show()
		active_tween.tween_property(screen_dimmer, "modulate:a", 1.0, 0.3)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		active_tween.tween_property(screen_dimmer, "modulate:a", 0.0, 0.3)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		active_tween.tween_callback(screen_dimmer.hide)
	
	return active_tween

func panel_effect(is_paused: bool) -> Tween:
	if not menu_root: return
	
	if menu_tween and menu_tween.is_valid():
		menu_tween.kill()
		
	menu_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	menu_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	if is_paused:
		menu_root.show()
		menu_tween.tween_property(menu_root, "position", menu_visible_pos, 0.6)
	else:
		menu_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		menu_tween.tween_property(menu_root, "position", menu_hidden_pos, 0.5)
		menu_tween.tween_callback(menu_root.hide)
	return menu_tween

func quit_game() -> void:
	ActiveScreen.change_scene(mainmenu_scene_path)
