extends CharacterBody3D

const HUMANOID_ANIMATION = preload("res://scripts/humanoid_animation.gd")

@export var move_speed: float = 5.5
@export var acceleration: float = 18.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var vehicle_mode: bool = false
var default_camera_position := Vector3(0, 1.55, 0)
var default_spring_length: float = 5.2
var visual_root: Node3D
var animation_player: AnimationPlayer
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var activity_timer: float = 0.0
var activity_animation_name: String = ""
var activity_home_position := Vector3.ZERO
var activity_home_rotation := Vector3.ZERO

func _ready() -> void:
	camera_pivot = get_node("CameraPivot")
	spring_arm = get_node("CameraPivot/SpringArm3D") as SpringArm3D
	visual_root = Node3D.new()
	visual_root.name = "HumanVisual"
	add_child(visual_root)
	CharacterAssets.asset_ready.connect(_on_character_asset_ready)
	_load_player_model()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _load_player_model() -> void:
	refresh_character_model()

func _on_character_asset_ready(asset_id: String) -> void:
	if asset_id == GameState.get_active_character_asset_id():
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
		CharacterAssets.request_character_model(asset_id)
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
	visual_root.add_child(model)
	_find_model_animations(model)
func _find_model_animations(node: Node) -> void:
	animation_player = HUMANOID_ANIMATION.find_animation_player(node)
	if not is_instance_valid(animation_player):
		return
	idle_animation = HUMANOID_ANIMATION.find_clip(animation_player, ["idle", "stand"])
	walk_animation = HUMANOID_ANIMATION.find_clip(animation_player, ["walk"])
	run_animation = HUMANOID_ANIMATION.find_clip(animation_player, ["run", "jog", "sprint"])

func _update_model_animation(speed_ratio: float) -> void:
	HUMANOID_ANIMATION.play_locomotion(animation_player, idle_animation, walk_animation, run_animation, speed_ratio)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event is InputEventScreenDrag and event.position.x >= get_viewport().get_visible_rect().size.x * 0.42:
		_rotate_camera(event.relative * 1.45)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if activity_timer > 0.0:
		activity_timer = maxf(0.0, activity_timer - delta)
		velocity = Vector3.ZERO
		move_and_slide()
		if activity_timer <= 0.0:
			_end_activity_pose()
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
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
	_update_model_animation(move_amount)
	move_and_slide()

func _rotate_camera(delta_motion: Vector2) -> void:
	camera_pivot.rotation.y -= delta_motion.x * mouse_sensitivity
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - delta_motion.y * mouse_sensitivity, deg_to_rad(-45.0), deg_to_rad(35.0))

func play_activity(activity: String, duration: float = 8.0) -> void:
	if not is_instance_valid(visual_root):
		return
	activity_timer = maxf(0.5, duration)
	activity_animation_name = ""
	if is_instance_valid(animation_player):
		var keywords: Array[String] = []
		match activity:
			"sit":
				keywords = ["sit", "sitting", "chair"]
			"sleep":
				keywords = ["sleep", "lying", "lie", "rest"]
			"relax":
				keywords = ["relax", "sit", "idle"]
		var clip := HUMANOID_ANIMATION.find_clip(animation_player, keywords)
		if clip != "":
			activity_animation_name = clip
			animation_player.play(clip)
	activity_home_position = visual_root.position
	activity_home_rotation = visual_root.rotation
	if activity_animation_name == "":
		# Safe fallback pose for assets without dedicated activity clips.
		var target_position := activity_home_position
		var target_rotation := activity_home_rotation
		if activity == "sit" or activity == "relax":
			target_position.y -= 0.38
			target_rotation.x += 0.08
		elif activity == "sleep":
			target_position.y += 0.85
			target_rotation.z = PI * 0.5
		var tween := create_tween()
		tween.tween_property(visual_root, "position", target_position, 0.35)
		tween.parallel().tween_property(visual_root, "rotation", target_rotation, 0.35)

func _end_activity_pose() -> void:
	if not is_instance_valid(visual_root):
		return
	if activity_animation_name != "" and is_instance_valid(animation_player):
		animation_player.play(idle_animation) if idle_animation != "" else animation_player.stop()
	else:
		var tween := create_tween()
		tween.tween_property(visual_root, "position", activity_home_position, 0.35)
		tween.parallel().tween_property(visual_root, "rotation", activity_home_rotation, 0.35)
	activity_animation_name = ""

func set_vehicle_mode(enabled: bool) -> void:
	vehicle_mode = enabled
	if not is_instance_valid(camera_pivot) or not is_instance_valid(spring_arm):
		return
	if enabled:
		# Driver eye point: low enough to sit behind the dashboard, forward enough
		# to see the windscreen and road instead of the roof or a chase camera.
		camera_pivot.position = Vector3(0.0, 0.5, 0.42)
		camera_pivot.rotation = Vector3.ZERO
		spring_arm.spring_length = 0.0
	else:
		camera_pivot.position = default_camera_position
		camera_pivot.rotation = Vector3.ZERO
		spring_arm.spring_length = default_spring_length
