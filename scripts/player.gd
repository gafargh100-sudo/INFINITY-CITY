extends CharacterBody3D

const WARDROBE_SCRIPT = preload("res://scripts/character_wardrobe.gd")

@export var move_speed: float = 5.5
@export var acceleration: float = 18.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var visual_root: Node3D
var animation_player: AnimationPlayer
var idle_animation := ""
var walk_animation := ""
var run_animation := ""

func _ready() -> void:
	camera_pivot = get_node("CameraPivot")
	visual_root = Node3D.new()
	visual_root.name = "HumanVisual"
	add_child(visual_root)
	CharacterAssets.assets_updated.connect(_load_player_model)
	_load_player_model()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _load_player_model() -> void:
	refresh_character_model()

func refresh_character_model() -> void:
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	animation_player = null
	idle_animation = ""
	walk_animation = ""
	run_animation = ""
	var asset_id := GameState.get_active_character_asset_id()
	var model: Node3D = CharacterAssets.get_character_model(asset_id)
	if model == null:
		for model_path in ["res://assets/characters/" + asset_id + ".glb", "res://assets/characters/young_black_man.glb"]:
			if ResourceLoader.exists(model_path):
				var packed := load(model_path) as PackedScene
				if packed != null:
					model = packed.instantiate()
					break
	if model == null:
		return
	model.name = "PlayerHuman"
	model.scale = Vector3.ONE * 0.94
	# The downloaded rig faces +Z; Godot character movement faces -Z.
	# Turn the rig around so its chest and feet point in the travel direction.
	model.rotation.y = PI
	_apply_character_material_quality(model)
	WARDROBE_SCRIPT.apply(model, "brad" if GameState.active_protagonist_id == "brad" else "franklin", asset_id)
	visual_root.add_child(model)
	_find_model_animations(model)
func _find_model_animations(node: Node) -> void:
	if node is AnimationPlayer:
		animation_player = node
		for animation_name in animation_player.get_animation_list():
			var lower := str(animation_name).to_lower()
			if idle_animation == "" and (lower.contains("idle") or lower.contains("stand")):
				idle_animation = str(animation_name)
			if walk_animation == "" and lower.contains("walk"):
				walk_animation = str(animation_name)
			if run_animation == "" and (lower.contains("run") or lower.contains("jog")):
				run_animation = str(animation_name)
	for child in node.get_children():
		_find_model_animations(child)

func _update_model_animation(speed_ratio: float) -> void:
	if not is_instance_valid(animation_player):
		return
	var clip := idle_animation
	if speed_ratio > 0.08:
		clip = walk_animation if walk_animation != "" else idle_animation
	if speed_ratio > 0.72 and run_animation != "":
		clip = run_animation
	if clip != "" and animation_player.current_animation != clip:
		animation_player.play(clip, 0.18)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event is InputEventScreenDrag:
		_rotate_camera(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if GameState.is_in_prison:
		velocity = Vector3.ZERO
		_update_model_animation(0.0)
		move_and_slide()
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var joystick := get_tree().get_first_node_in_group("mobile_movement_joystick")
	if is_instance_valid(joystick) and joystick.has_method("get_move_vector"):
		var analog_vector: Vector2 = joystick.get_move_vector()
		if analog_vector.length() > 0.01:
			input_vector = analog_vector
	var move_amount := clampf(input_vector.length(), 0.0, 1.0)
	var camera_basis := camera_pivot.global_transform.basis
	var direction := camera_basis.x * input_vector.x + camera_basis.z * input_vector.y
	direction.y = 0.0
	direction = direction.normalized()
	var analog_speed := lerpf(1.35, 7.2, move_amount)
	var target_velocity := direction * analog_speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
	if direction.length() > 0.05:
		var target_angle := atan2(-direction.x, -direction.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_angle, 10.0 * delta)
	move_and_slide()
	var actual_speed := Vector2(velocity.x, velocity.z).length()
	_update_model_animation(actual_speed / 7.2)
	if is_on_floor() and actual_speed > 0.8:
		AudioManager.play_footstep()

func _rotate_camera(delta_motion: Vector2) -> void:
	camera_pivot.rotation.y -= delta_motion.x * mouse_sensitivity
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - delta_motion.y * mouse_sensitivity, deg_to_rad(-45.0), deg_to_rad(35.0))

func _apply_character_material_quality(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source := mesh_instance.get_active_material(surface_index)
				if source is StandardMaterial3D:
					var material := source.duplicate() as StandardMaterial3D
					material.roughness = clampf(material.roughness, 0.42, 0.88)
					material.metallic = minf(material.metallic, 0.22)
					mesh_instance.set_surface_override_material(surface_index, material)
	for child in node.get_children():
		_apply_character_material_quality(child)
