class_name VFXComponent extends Node

@export_category("Swallow VFX")
@export var body: MeshInstance3D
@export var swallow_speed: float = 0.15

@export_category("Collision VFX")
@export var collision_vfx: PackedScene
@export var shake_speed: float = 0.1
@export var shake_intensity: float = 0.005

func run_digestion_sequence(active_segments: Array[Node3D]) -> void:
	send_peristaltic_wave(1.15, active_segments)
	await get_tree().create_timer(swallow_speed).timeout
	send_peristaltic_wave(1.3, active_segments)
	await get_tree().create_timer(swallow_speed).timeout
	send_peristaltic_wave(1.15, active_segments)
	
	var travel_time = swallow_speed * active_segments.size()
	await get_tree().create_timer(travel_time).timeout

func trigger_death_vfx(global_pos: Vector3, parent_node: Node, active_segments: Array[Node3D]) -> void:
	if collision_vfx:
		var vfx = collision_vfx.instantiate()
		parent_node.add_child(vfx)
		vfx.global_position = global_pos
		
	trigger_shake_sequence(active_segments)

func trigger_shake_sequence(active_segments: Array[Node3D]) -> void:
	send_shake_wave(shake_intensity, active_segments)
	await get_tree().create_timer(shake_speed).timeout
	send_shake_wave(-shake_intensity * 1.5, active_segments)
	await get_tree().create_timer(shake_speed).timeout
	send_shake_wave(shake_intensity * 0.5, active_segments)

func send_peristaltic_wave(peak_scale: float, active_segments: Array[Node3D]) -> void:
	var head = body if body else get_parent()
	apply_bulge_tween(head, peak_scale)
	await get_tree().create_timer(swallow_speed).timeout
	
	for segment in active_segments:
		var body_part = segment.get("body") if "body" in segment else segment
		if is_instance_valid(body_part):
			apply_bulge_tween(body_part, peak_scale)
			await get_tree().create_timer(swallow_speed).timeout

func send_shake_wave(offset_x: float, active_segments: Array[Node3D]) -> void:
	var head_mesh = body if body else get_parent().get_node_or_null("MeshInstance3D")
	apply_shake_tween(head_mesh, offset_x)
	
	await get_tree().create_timer(shake_speed).timeout
	for segment in active_segments:
		if is_instance_valid(segment):
			var segment_mesh = segment.get("body") if "body" in segment else segment.get_node_or_null("MeshInstance3D")
			apply_shake_tween(segment_mesh, offset_x)
			await get_tree().create_timer(shake_speed).timeout

func apply_bulge_tween(target_node: Node3D, peak_scale: float) -> void:
	if not is_instance_valid(target_node):
		return
	var tween = create_tween()
	tween.tween_property(target_node, "scale", Vector3(peak_scale, peak_scale, peak_scale), swallow_speed * 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(target_node, "scale", Vector3.ONE, swallow_speed * 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func apply_shake_tween(visual_node: Node3D, offset_x: float) -> void:
	if not is_instance_valid(visual_node):
		return
	var tween = create_tween()
	tween.tween_property(visual_node, "position:x", offset_x, shake_speed * 0.4) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual_node, "position:x", 0.0, shake_speed * 0.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
