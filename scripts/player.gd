extends CharacterBody3D

@export var move_speed: float = 5.5
@export var acceleration: float = 18.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var body_mesh: MeshInstance3D

func _ready() -> void:
	camera_pivot = get_node("CameraPivot")
	body_mesh = get_node("BodyMesh")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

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
	var direction := (camera_basis.x * input_vector.x + camera_basis.z * input_vector.y)
	direction.y = 0.0
	direction = direction.normalized()

	var target_velocity := direction * move_speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	if direction.length() > 0.05:
		var target_angle := atan2(-direction.x, -direction.z)
		body_mesh.rotation.y = lerp_angle(body_mesh.rotation.y, target_angle, 10.0 * delta)

	move_and_slide()

func _rotate_camera(delta_motion: Vector2) -> void:
	camera_pivot.rotation.y -= delta_motion.x * mouse_sensitivity
	camera_pivot.rotation.x = clamp(
		camera_pivot.rotation.x - delta_motion.y * mouse_sensitivity,
		deg_to_rad(-45.0),
		deg_to_rad(35.0)
	)
