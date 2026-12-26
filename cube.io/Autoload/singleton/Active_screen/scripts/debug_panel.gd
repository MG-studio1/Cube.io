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
	var target
	target = property_container.find_child(title,true,false)
	if !target:
		target = Label.new()
		target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		target.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		property_container.add_child(target)
		target.name = title
		target.text = target.name + ": " + str(value)
	elif visible:
		target.text = title + ": " + str(value)
		property_container.move_child(target,order)

func _process(_delta: float) -> void:
	if visible:
		add_property("FPS",Engine.get_frames_per_second(),0)
