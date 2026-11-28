extends Control

@export var layout_a_root:Control
@export var layout_b_root:Control

func _ready() -> void:
	ControlSettings.button_layout_changed.connect(update_controller_ui)
	update_controller_ui()

func update_controller_ui(_null_value = null) -> void:
	var mode = ControlSettings.current_mode
	var layout = ControlSettings.current_layout
	
	if mode == ControlSettings.InputMode.FULL_SWIPE:
		if layout_a_root:layout_a_root.visible = false
		if layout_b_root:layout_b_root.visible = false
		return
	
	var is_layout_a = (layout == ControlSettings.ButtonLayout.BUTTON_LAYOUT_A)
	if layout_a_root:layout_a_root.visible = is_layout_a
	if layout_b_root:layout_b_root.visible = not is_layout_a
	
