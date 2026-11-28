class_name Powerup3d extends Area3D

@export_group("VFX")
@export var ability: Ability
@export var particles: GPUParticles3D
@export var powerup_mesh: Node3D
@export_subgroup("Powerup_color")
@export var center_color:Color = Color(0.970, 0.970, 1.0)
@export var edge_color:Color = Color(0.8, 0.8, 0.8)
@export_group("SFX")
@export var audio_bus:StringName = &"sfx"
@export var pickup_sound_file: AudioStream
@export var randomize_pitch:bool = true

enum State {ADDED, IDLE, SELECTED}
var current_state: State = State.ADDED

func _ready() -> void:
	on_reload()

func added_state() -> void:
	current_state = State.ADDED
	set_deferred("monitoring", false)
	await added_vfx() 
	idle_state()

func idle_state() -> void:
	current_state = State.IDLE
	set_deferred("monitoring", true)

func selected_state(body: Snake) -> void:
	current_state = State.SELECTED
	set_deferred("monitoring", false)
	if ability:
		ability.payload(body)
	selected_vfx()

func on_body_entered(body: Node3D) -> void:
	if current_state == State.IDLE and body is Snake:
		if powerup_mesh:
			powerup_mesh.visible = false
		selected_state(body)

func selected_vfx() -> void:
	if particles:
		particles.emitting = true
		if pickup_sound_file:
			AudioManager.play_sfx(pickup_sound_file,audio_bus,randomize_pitch)
		await particles.finished
	queue_free()

func added_vfx() -> void:
	if not powerup_mesh:
		return
	var tween = create_tween()
	tween.tween_property(powerup_mesh, "scale", Vector3(1.2, 1.2, 1.2), 0.75) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(powerup_mesh, "scale", Vector3(1.0, 1.0, 1.0), 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished

func on_reload() -> void:
	if particles:
		particles.one_shot = true
		if particles.draw_pass_1:
			var unique_mesh = particles.draw_pass_1.duplicate()   # 1. Duplicate the mesh so this specific particle system owns it
			
			if unique_mesh.material:         # 2. Extract and duplicate the material from that mesh
				var unique_particle_mat = unique_mesh.material.duplicate()
				
				unique_particle_mat.set_shader_parameter("center_color", center_color)   # 3. Inject the powerup's colors into the particle's shader
				unique_particle_mat.set_shader_parameter("edge_color", edge_color)
				
				unique_mesh.material = unique_particle_mat       # 4. Reassign the material to the mesh, and the mesh to the pass
			
			particles.draw_pass_1 = unique_mesh
	
	if powerup_mesh and powerup_mesh is GeometryInstance3D:
		powerup_mesh.scale = Vector3.ZERO
		
		var unique_material = powerup_mesh.get_active_material(0).duplicate()   # Duplicate the material so this specific powerup has its own unique instance
		powerup_mesh.set_surface_override_material(0, unique_material)
		unique_material.set_shader_parameter("center_color", center_color)
		unique_material.set_shader_parameter("edge_color", edge_color)
	if not body_entered.is_connected(on_body_entered):
		body_entered.connect(on_body_entered)
	added_state()
