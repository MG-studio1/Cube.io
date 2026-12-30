extends CanvasLayer

@export var snake:Snake
@export var item_container:HBoxContainer
@export var size_color:Color = Color(0.004, 0.4, 0.741)
@export var size_tween_duration:float = 0.25
@export var speed_color:Color = Color(0.333, 0.914, 0.353)
@export var speed_tween_duration:float = 0.25
@export var metric_width:float = 55.0

var size_item:HBoxContainer = null
var size_label:Label = null
var size_tween:Tween = null
var speed_item:HBoxContainer = null
var speed_label:Label = null
var speed_tween:Tween = null

var size:float = 0.0:
	set(new_size):
		size = new_size
		if size_label:
			size_label.text = str(snappedf(size, 0.01))

var speed:float = 0.0:
	set(new_speed):
		speed = new_speed
		if speed_label:
			speed_label.text = str(snappedf(speed, 0.01))

func _ready() -> void:
	size_item = create_item(size_color)
	size_label = find_label(size_item)
	if size_label:	size_label.text = str(size)

	speed_item = create_item(speed_color)
	speed_label = find_label(speed_item)
	if speed_label:	speed_label.text = str(speed)

	if snake:
		if snake.length_tracker_component:
			size = snake.length_tracker_component.current_length
			snake.length_tracker_component.length_updated.connect(tween_size)

		speed = snake.speed
		snake.speed_updated.connect(tween_speed)

func tween_size(new_len:float,_segment_count:int) -> void:
	if size_tween:
		size_tween.kill()

	size_tween = create_tween()
	size_tween.set_trans(Tween.TRANS_CUBIC)
	size_tween.set_ease(Tween.EASE_OUT)
	size_tween.tween_property(self, "size", new_len, size_tween_duration)

func tween_speed(new_speed:float) -> void:
	if speed_tween:
		speed_tween.kill()

	speed_tween = create_tween()
	speed_tween.set_trans(Tween.TRANS_CUBIC)
	speed_tween.set_ease(Tween.EASE_OUT)
	speed_tween.tween_property(self, "speed", new_speed, speed_tween_duration)

func find_label(parent: Node) -> Label:
	if parent == null:
		return null

	for child in parent.get_children():
		if is_instance_of(child, Label):
			return child

	return null

func create_item(dot_color:Color) -> HBoxContainer:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 8)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.custom_minimum_size.x = metric_width
	item.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	var dot_size := 12.0
	var dot := PanelContainer.new()
	dot.custom_minimum_size = Vector2(dot_size, dot_size)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER # Vertically centered in the row
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = dot_color # Unique color representing this value
	dot_style.set_corner_radius_all(int(dot_size * 0.5))
	dot.add_theme_stylebox_override("panel", dot_style)

	var label := Label.new()
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size.x = metric_width - dot_size - 8.0
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	item.add_child(dot)
	item.add_child(label)
	if item_container:item_container.add_child(item)

	return item
