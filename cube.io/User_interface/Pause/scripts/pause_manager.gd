extends CanvasLayer
class_name PauseManager

@export var pause_btn:TextureButton
@export var screen_dimmer:ColorRect
@export var countdown_label:Label
@export var pause_menu:Control

var is_counting_down:bool = false:
	set(value):
		is_counting_down = value
		if pause_btn:
			pause_btn.visible = !value
var is_game_over:bool = false:
	set(value):
		is_game_over = value
		if pause_btn:
			pause_btn.visible = !value

var menu_hidden_pos: Vector2
var menu_visible_pos: Vector2
var menu_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if pause_btn:pause_btn.pressed.connect(pause_game)
	
	if screen_dimmer:
		screen_dimmer.modulate.a = 0.0
		screen_dimmer.hide()
	
	if countdown_label:
		countdown_label.hide()
	
	if pause_menu:
		await get_tree().process_frame     # Wait a frame to ensure Control nodes have calculated their size/rects
		
		menu_visible_pos = pause_menu.position
		menu_hidden_pos = Vector2(menu_visible_pos.x, get_viewport().get_visible_rect().size.y + 50)
		
		pause_menu.position = menu_hidden_pos
		pause_menu.hide()
	
	EventBus.player_died.connect(func(_cells,_cause):is_game_over = true)
	EventBus.revive_accepted.connect(func():is_game_over = false)

func pause_game() -> void:
	get_tree().paused = true
	if pause_btn:pause_btn.visible = false
	screen_effect(true)
	panel_effect(true)

func resume_game() -> void:
	if is_counting_down:return
	is_counting_down = true
	
	var panel_tween = panel_effect(false)
	var screen_tween = screen_effect(false)
	
	# Await the panel animation to finish (since both run concurrently for ~0.3s)
	if panel_tween:
		await panel_tween.finished
	elif screen_tween:
		await screen_tween.finished
	
	if countdown_label:
		countdown_label.show()
		for i in range(3,-1,-1):
			var label_text = str(i) if i!=0 else "Go!"
			countdown_label.text = label_text
			#play_sound()
			await get_tree().create_timer(0.35,true,false,true).timeout
		countdown_label.hide()
	
	get_tree().paused = false
	is_counting_down = false
	if pause_btn:pause_btn.visible = true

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
	if not pause_menu: return
	
	if menu_tween and menu_tween.is_valid():
		menu_tween.kill()
		
	menu_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	menu_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	if is_paused:
		pause_menu.show()
		menu_tween.tween_property(pause_menu, "position", menu_visible_pos, 0.4)
	else:
		menu_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		menu_tween.tween_property(pause_menu, "position", menu_hidden_pos, 0.3)
		menu_tween.tween_callback(pause_menu.hide)
	return menu_tween

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if is_counting_down or is_game_over: 
			return
		#print(is_game_over,is_counting_down)
		if get_tree().paused:
			resume_game()
		else:
			pause_game()
