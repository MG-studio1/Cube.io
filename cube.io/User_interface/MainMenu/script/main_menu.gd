extends Control

@export var start_btn:Button
@export var quit_btn:Button
@export_file("*.tscn") var gameplay_scene_path: String
@export var panels:Array[Control] = []
@export var btn_panels:Array[Button] = []
@export var transition_duration: float = 0.5
@export var menu_container:Control
@export var carousel:CarouselContainer

var active_panel: Control = null
var menu_open: bool = true
var menu_open_height: float = 0.0
var active_transition: Tween
var focus_btn: Button

func _ready() -> void:
	initialize()
	if start_btn:
		start_btn.pressed.connect(on_start_pressed)
	if quit_btn:
		quit_btn.pressed.connect(on_quit_pressed)

func on_start_pressed() -> void:
	await exit_menu()
	ActiveScreen.change_scene(gameplay_scene_path)

func on_quit_pressed() -> void:
	await exit_menu()
	get_tree().quit()

func initialize() -> void:
	if menu_container:
		menu_open_height = menu_container.position.y

	for panel in panels:
		if not is_instance_valid(panel):
			continue
		panel.visible = false
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.anchor_top = -0.95
		panel.anchor_bottom = 0.0
		panel.modulate.a = 0.0

	for button in btn_panels:
		if not is_instance_valid(button):
			continue
		if not button.has_meta(&"panel_id"):
			continue
		for panel in panels:
			if not is_instance_valid(panel):
				continue
			if not panel.has_meta(&"panel_id"):
				continue
			if button.get_meta(&"panel_id") == panel.get_meta(&"panel_id"):
				button.pressed.connect(func() -> void:
					focus_btn = button
					open_panel(panel)
				)

func _unhandled_input(event: InputEvent) -> void:
	if not active_panel:
		return
	if event.is_action_pressed("ui_cancel"):
		close_active_panel()
		get_viewport().set_input_as_handled()

func open_panel(panel: Control) -> void:
	if not menu_open or not is_instance_valid(panel) or active_panel == panel:
		return
	transition(false, panel)

func close_active_panel() -> void:
	if not active_panel or menu_open:
		return
	transition(true, active_panel)

func transition(open_menu: bool, panel: Control) -> void:
	if active_transition and active_transition.is_valid():
		active_transition.kill()

	active_transition = create_tween().set_parallel(true)
	active_transition.set_trans(Tween.TRANS_CUBIC)
	active_transition.set_ease(Tween.EASE_IN_OUT)
	menu_open = open_menu

	if menu_container:
		if open_menu:
			menu_container.visible = true
			if carousel:
				carousel.set_input_enabled(true)
		else:
			if carousel:
				carousel.set_input_enabled(false)

		var menu_target := menu_open_height if open_menu else get_viewport_rect().size.y
		active_transition.tween_property(menu_container, "position:y", menu_target, transition_duration)
		active_transition.tween_property(menu_container, "modulate:a", 1.0 if open_menu else 0.0, transition_duration)

	if open_menu:
		if is_instance_valid(active_panel):
			var closing_panel := active_panel
			closing_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			active_transition.tween_property(closing_panel, "anchor_top", -0.95, transition_duration)
			active_transition.tween_property(closing_panel, "anchor_bottom", 0.0, transition_duration)
			active_transition.tween_property(closing_panel, "modulate:a", 0.0, transition_duration)
			active_transition.chain().tween_callback(func() -> void:
				closing_panel.visible = false
				active_panel = null
				call_deferred("_restore_menu_focus")
			)
	else:
		panel.visible = true
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		active_panel = panel
		active_transition.tween_property(panel, "anchor_top", 0.025, transition_duration)
		active_transition.tween_property(panel, "anchor_bottom", 0.975, transition_duration)
		active_transition.tween_property(panel, "modulate:a", 1.0, transition_duration)

	if not open_menu:
		active_transition.chain().tween_callback(func() -> void:
			menu_container.visible = false
		)

func _restore_menu_focus() -> void:
	if not menu_open or not menu_container or not menu_container.visible:
		return
	if is_instance_valid(focus_btn):
		focus_btn.grab_focus()

func exit_menu() -> void:
	if not menu_container:
		return
	if active_transition and active_transition.is_valid():
		active_transition.kill()

	menu_open = false
	if carousel:
		carousel.set_input_enabled(false)

	active_transition = menu_container.create_tween().set_parallel(true)
	active_transition.set_trans(Tween.TRANS_CUBIC)
	active_transition.set_ease(Tween.EASE_IN_OUT)
	active_transition.tween_property(menu_container, "position:y", get_viewport_rect().size.y, transition_duration)
	active_transition.tween_property(menu_container, "modulate:a", 0.0, transition_duration)
	if is_instance_valid(active_panel):
		active_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		active_transition.tween_property(active_panel, "anchor_top", -0.95, transition_duration)
		active_transition.tween_property(active_panel, "anchor_bottom", 0.0, transition_duration)
		active_transition.tween_property(active_panel, "modulate:a", 0.0, transition_duration)
	active_transition.chain().tween_callback(func() -> void:
		menu_container.visible = false
		if is_instance_valid(active_panel):
			active_panel.visible = false
		active_panel = null
	)
	if carousel:
		carousel.set_input_enabled(false)
	menu_open = false
	await active_transition.finished