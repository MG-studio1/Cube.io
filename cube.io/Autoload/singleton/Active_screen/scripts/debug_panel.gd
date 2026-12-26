class_name DebugPanel extends PanelContainer

@export var property_container:VBoxContainer

func _ready() -> void:
	visible = false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("debug"):
		visible = !visible

func add_property(title:String,value,order:int) -> void:
	if not visible or not property_container:
		return
	var target = property_container.find_child(title, false, false)
	if !target:
		target = Label.new()
		target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		target.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		property_container.add_child(target)
		target.name = title

	target.text = title + ": " + str(value)

	var child_count = property_container.get_child_count()
	if child_count > 0:
		var target_index = clampi(order, 0, child_count - 1)
		if property_container.get_child(target_index) != target:
			property_container.move_child(target, target_index)

func _process(_delta: float) -> void:
	if visible:
		add_property("FPS",Engine.get_frames_per_second(),0)
