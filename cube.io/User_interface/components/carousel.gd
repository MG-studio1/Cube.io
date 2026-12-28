@tool
class_name CarouselContainer
extends Node2D

@export var spacing: float = 20.0
@export var infinite_loop: bool = false

@export var wraparound_enabled: bool = false
@export var wraparound_radius: float = 300.0
@export var wraparound_height: float = 50.0

@export_range(0.0, 1.0) var opacity_strength: float = 0.5
@export_range(0.0, 1.0) var scale_strength: float = 0.25
@export_range(0.01, 0.99, 0.01) var scale_min: float = 0.1

@export var animation_duration: float = 0.3
@export var selected_index: int = 0
@export var follow_button_focus: bool = false
@export var position_offset_node: Control = null

@export var swipe_threshold: float = 300.0

var touch_start_pos: Vector2
var touch_start_x: float = 0.0
var is_touching: bool = false
var input_enabled: bool = true

var active_tween: Tween
var _editor_signature: String = ""

func _enter_tree() -> void:
	if Engine.is_editor_hint():
		set_process(true)
		call_deferred("_refresh_editor_preview")

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		_refresh_editor_preview()

func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(true)
		call_deferred("_refresh_editor_preview")
		return

	await get_tree().process_frame
	_connect_card_clicks()
	update_carousel_visuals(0.0) # Instant setup on load without animation
	focus_active_item()

func _refresh_editor_preview() -> void:
	if not is_inside_tree() or not position_offset_node:
		return

	var signature := "%d|%d|%f|%f|%f|%f|%f|%f|%f|%f|%f|%f|%f" % [
		position_offset_node.get_child_count(),
		selected_index,
		spacing,
		wraparound_radius,
		wraparound_height,
		opacity_strength,
		scale_strength,
		scale_min,
		animation_duration,
		swipe_threshold,
		float(infinite_loop),
		float(wraparound_enabled),
		float(follow_button_focus),
	]
	for child in position_offset_node.get_children():
		if child is Control:
			signature += "|%d:%f:%f" % [child.get_index(), child.size.x, child.size.y]

	if signature == _editor_signature:
		return

	_editor_signature = signature
	update_carousel_visuals(0.0)

## Automatically connects click/press events on all child buttons/controls
func _connect_card_clicks() -> void:
	if !position_offset_node: return
	for child in position_offset_node.get_children():
		if child is BaseButton:
			if not child.pressed.is_connected(_on_card_pressed.bind(child)):
				child.pressed.connect(_on_card_pressed.bind(child))

## When any side or center card is clicked, it becomes the new selected index
func _on_card_pressed(card: Control) -> void:
	selected_index = card.get_index()
	update_carousel_visuals()
	focus_active_item()

## Core function handling all math logic and tweening animations
func update_carousel_visuals(duration: float = animation_duration) -> void:
	if !position_offset_node or position_offset_node.get_child_count() == 0:
		return
	
	var child_count = position_offset_node.get_child_count()
	selected_index = clamp(selected_index, 0, child_count - 1)
	
	if active_tween and active_tween.is_running():
		active_tween.kill()

	var editor_preview := Engine.is_editor_hint()
	if not editor_preview:
		active_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	for i in position_offset_node.get_children():
		var dist_from_center: float = float(i.get_index() - selected_index)
		
		# Infinite loop wrapping logic
		if infinite_loop:
			var half_count = child_count / 2.0
			if dist_from_center > half_count:
				dist_from_center -= child_count
			elif dist_from_center < -half_count:
				dist_from_center += child_count
		
		var item_width: float = i.size.x
		var stride: float = item_width + spacing
		var target_pos := Vector2.ZERO

		# Layout Logic: Wraparound Arc vs Linear Position
		if wraparound_enabled:
			var max_index_range = max(1, (child_count - 1) / 2.0)
			var angle = clamp(dist_from_center / max_index_range, -1.0, 1.0) * PI
			var x = sin(angle) * wraparound_radius
			var y = cos(angle) * wraparound_height
			target_pos = Vector2(x, y - wraparound_height) - i.size / 2.0
		else:
			var target_x: float = (dist_from_center * stride) - (item_width / 2.0)
			var target_y: float = -i.size.y / 2.0
			target_pos = Vector2(target_x, target_y)
		
		# 1. Animate Position
		if editor_preview:
			i.position = target_pos
		else:
			active_tween.tween_property(i, "position", target_pos, duration)
		
		# 2. Animate Scale (Shrinking side items)
		i.pivot_offset = i.size / 2.0
		var target_scale = clamp(1.0 - (scale_strength * abs(dist_from_center)), scale_min, 1.0)
		if editor_preview:
			i.scale = Vector2.ONE * target_scale
		else:
			active_tween.tween_property(i, "scale", Vector2.ONE * target_scale, duration)
		
		# 3. Animate Opacity (Fading side items)
		var target_opacity = clamp(1.0 - (opacity_strength * abs(dist_from_center)), 0.0, 1.0)
		if editor_preview:
			i.modulate = Color(i.modulate.r, i.modulate.g, i.modulate.b, target_opacity)
		else:
			active_tween.tween_property(i, "modulate:a", target_opacity, duration)
		
		# 4. Managing Depth, Z-Index, and Clicks
		if i.get_index() == selected_index:
			i.z_index = 10 # Selected item rendered in front
			i.mouse_filter = Control.MOUSE_FILTER_STOP
			i.focus_mode = Control.FOCUS_ALL
		else:
			i.z_index = 10 - int(abs(dist_from_center)) # Layered behind based on distance
			i.mouse_filter = Control.MOUSE_FILTER_STOP
			i.focus_mode = Control.FOCUS_NONE
	
	# 5. Offsetting the Parent Container
	var target_offset_x = 0.0
	if not (wraparound_enabled or infinite_loop):
		var selected_child = position_offset_node.get_child(selected_index)
		if selected_child:
			var selected_width = selected_child.size.x
			var selected_target_x = -(selected_width / 2.0)
			target_offset_x = -selected_target_x

	if editor_preview:
		position_offset_node.position.x = target_offset_x
	else:
		active_tween.tween_property(position_offset_node, "position:x", target_offset_x, duration)

func left() -> void:
	var child_count = position_offset_node.get_child_count()
	if child_count == 0: return
	
	var new_index = selected_index - 1
	if new_index < 0:
		if infinite_loop:
			new_index = child_count - 1
		else:
			new_index = 0
	selected_index = new_index
	update_carousel_visuals()

func right() -> void:
	var child_count = position_offset_node.get_child_count()
	if child_count == 0: return

	var new_index = selected_index + 1
	if new_index >= child_count:
		if infinite_loop:
			new_index = 0
		else:
			new_index = child_count - 1
	selected_index = new_index
	update_carousel_visuals()

func focus_active_item() -> void:
	var active_child = position_offset_node.get_child(selected_index)
	if active_child is Control:
		active_child.focus_mode = Control.FOCUS_ALL
		active_child.grab_focus()

func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled
	set_process_unhandled_input(enabled)

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if !position_offset_node or position_offset_node.get_child_count() == 0:
		return
	
	# 1. Keyboard / Gamepad Inputs
	if event.is_action_pressed("ui_left"):
		left()
		focus_active_item()
		get_viewport().set_input_as_handled()
	
	elif event.is_action_pressed("ui_right"):
		right()
		focus_active_item()
		get_viewport().set_input_as_handled()
	
	# 2. Touch Press Start (Mobile) or Mouse Click Start (Desktop testing)
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_start_x = event.position.x
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			touch_start_x = event.position.x

	# 3. Continuous Dragging Logic (Triggers multiple swipes if dragged far enough)
	elif event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var drag_dist = event.position.x - touch_start_x
		
		# A while loop allows multiple thresholds to trigger in a single fast drag motion
		while abs(drag_dist) >= swipe_threshold:
			if drag_dist < 0:
				right() # Swiped left (<-), shift carousel right to view next item
				touch_start_x -= swipe_threshold # Shift anchor point forward
			else:
				left() # Swiped right (->), shift carousel left to view prev item
				touch_start_x += swipe_threshold # Shift anchor point backward
			
			focus_active_item()
			# Re-evaluate remaining drag distance after shifting the anchor
			drag_dist = event.position.x - touch_start_x
			get_viewport().set_input_as_handled()
