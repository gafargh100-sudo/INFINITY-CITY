extends CharacterBody3D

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

func _ready() -> void:
	camera_pivot = get_node("CameraPivot")
	visual_root = Node3D.new()
	visual_root.name = "HumanVisual"
	add_child(visual_root)
	_load_player_model()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _load_player_model() -> void:
	var model_path := "res://assets/characters/casual-man.glb"
	if not ResourceLoader.exists(model_path):
		model_path = "res://assets/characters/young_black_man.glb"
	if not ResourceLoader.exists(model_path):
		push_warning("Human character asset missing. Download the rigged character ZIP and extract it into assets/characters/.")
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_error("Could not load player human model: " + model_path)
		return
	var model := packed.instantiate()
	model.name = "PlayerHuman"
	model.scale = Vector3.ONE * 0.94
	visual_root.add_child(model)
	_find_model_animations(model)

func _find_model_animations(node: Node) -> void:
	if node is AnimationPlayer:
		animation_player = node
		for animation_name in animation_player.get_animation_list():
			var lower := str(animation_name).to_lower()
			if idle_animation == "" and (lower.contains("idle") or lower.contains("stand")):
				idle_animation = str(animation_name)
			if walk_animation == "" and (lower.contains("walk") or lower.contains("run")):
				walk_animation = str(animation_name)
	for child in node.get_children():
		_find_model_animations(child)

func _update_model_animation(moving: bool) -> void:
	if not is_instance_valid(animation_player):
		return
	var clip := walk_animation if moving and walk_animation != "" else idle_animation
	if clip != "" and animation_player.current_animation != clip:
		animation_player.play(clip)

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
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera_basis := camera_pivot.global_transform.basis
	var direction := camera_basis.x * input_vector.x + camera_basis.z * input_vector.y
	direction.y = 0.0
	direction = direction.normalized()
	var target_velocity := direction * move_speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
	if direction.length() > 0.05:
		var target_angle := atan2(-direction.x, -direction.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_angle, 10.0 * delta)
	_update_model_animation(direction.length() > 0.05)
	move_and_slide()

func _rotate_camera(delta_motion: Vector2) -> void:
	camera_pivot.rotation.y -= delta_motion.x * mouse_sensitivity
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - delta_motion.y * mouse_sensitivity, deg_to_rad(-45.0), deg_to_rad(35.0))
