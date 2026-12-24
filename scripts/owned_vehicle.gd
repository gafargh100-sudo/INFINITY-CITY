extends CharacterBody3D

@export var max_speed: float = 22.0
@export var acceleration: float = 10.0
@export var braking: float = 18.0
@export var steering_rate: float = 1.65

var vehicle_id: String = ""
var display_name: String = "Owned Car"
var driver: CharacterBody3D
var city_root: Node3D
var parked: bool = true
var locked: bool = true
var current_speed: float = 0.0
var paint_color := Color(0.12, 0.32, 0.62)
var visual_root: Node3D
var wheel_nodes: Array[Node3D] = []
var wheel_base_rotations: Array[Vector3] = []
var front_wheel_nodes: Array[Node3D] = []
var steering_wheel: Node3D
var steering_wheel_base_rotation := Vector3.ZERO
var wheel_roll: float = 0.0
var active_detail_model_id: String = ""

func _ready() -> void:
	add_to_group("owned_player_vehicle")
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisual"
	visual_root.rotation.y = PI
	add_child(visual_root)
	_build_vehicle()
	active_detail_model_id = _detail_model_for_vehicle()
	if VehicleAssets.has_vehicle_model(active_detail_model_id):
		_load_detail_vehicle_model(active_detail_model_id)
	else:
		VehicleAssets.model_ready.connect(_on_vehicle_model_ready)
		VehicleAssets.request_vehicle_model(active_detail_model_id)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(driver):
		current_speed = move_toward(current_speed, 0.0, braking * delta)
		return
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var joystick := get_tree().get_first_node_in_group("mobile_movement_joystick")
	if is_instance_valid(joystick) and joystick.has_method("get_move_vector"):
		var analog: Vector2 = joystick.get_move_vector()
		if analog.length() > 0.01:
			input_vector = analog
	var throttle := clampf(-input_vector.y, -1.0, 1.0)
	var steer := clampf(input_vector.x, -1.0, 1.0)
	if throttle > 0.0:
		current_speed = move_toward(current_speed, throttle * max_speed, acceleration * delta)
	elif throttle < 0.0:
		current_speed = move_toward(current_speed, throttle * max_speed * 0.38, braking * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, 2.4 * delta)
	if absf(current_speed) > 0.25:
		rotation.y -= steer * steering_rate * delta * signf(current_speed) * clampf(absf(current_speed) / 5.0, 0.25, 1.0)
	_animate_wheels(delta, steer)
	var forward := -global_transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	move_and_slide()
	if is_instance_valid(driver):
		driver.global_position = global_position + Vector3(0, 0.95, 0)

func enter_vehicle(player: CharacterBody3D, world: Node3D) -> bool:
	if locked:
		GameState.set_notice("Your car is locked. Unlock it on your phone first.")
		return false
	if is_instance_valid(driver):
		return false
	driver = player
	city_root = world
	parked = false
	GameState.car_is_parked = false
	GameState.car_is_locked = false
	GameState.car_theft_timer = 0.0
	player.set_physics_process(false)
	var player_collision := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if player_collision:
		player_collision.disabled = true
	player.collision_layer = 0
	player.collision_mask = 0
	player.reparent(self, true)
	player.position = Vector3(0, 0.9, -0.15)
	player.rotation = Vector3.ZERO
	var player_visual := player.get_node_or_null("HumanVisual") as Node3D
	if player_visual:
		player_visual.visible = false
	if player.has_method("set_vehicle_mode"):
		player.set_vehicle_mode(true)
	GameState.set_notice("Driving %s. Push the joystick forward to accelerate and left or right to steer. Tap EXIT CAR to leave." % display_name)
	return true

func exit_vehicle() -> void:
	if not is_instance_valid(driver):
		return
	var player := driver
	driver = null
	var exit_position := global_position + global_transform.basis.x * 2.1
	player.reparent(city_root, true)
	player.global_position = exit_position
	player.rotation.y = rotation.y
	player.set_physics_process(true)
	var player_collision := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if player_collision:
		player_collision.disabled = false
	player.collision_layer = 1
	player.collision_mask = 1
	var player_visual := player.get_node_or_null("HumanVisual") as Node3D
	if player_visual:
		player_visual.visible = true
	if player.has_method("set_vehicle_mode"):
		player.set_vehicle_mode(false)
	current_speed = 0.0
	parked = true
	GameState.car_is_parked = true
	GameState.car_is_locked = locked
	GameState.car_theft_timer = 0.0
	GameState.save_game()
	GameState.set_notice("You parked and exited %s. %s" % [display_name, "The car is locked." if locked else "Remember to lock it on your phone."])

func set_locked(value: bool) -> void:
	locked = value
	if value:
		current_speed = 0.0
	GameState.car_is_locked = value
	GameState.car_is_parked = parked
	GameState.save_game()

func _build_vehicle() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = paint_color
	paint.metallic = 0.42
	paint.roughness = 0.26
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.12, 0.17)
	glass.metallic = 0.3
	glass.roughness = 0.16
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.018, 0.02, 0.025)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.05, 0.7, 4.25)
	body.mesh = body_mesh
	body.material_override = paint
	body.position.y = 0.78
	visual_root.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.65, 0.78, 2.0)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0, 1.48, -0.18)
	visual_root.add_child(cabin)
	for side in [-1.0, 1.0]:
		for axle in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.4
			wheel_mesh.bottom_radius = 0.4
			wheel_mesh.height = 0.24
			wheel.mesh = wheel_mesh
			wheel.material_override = rubber
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(side * 1.04, 0.43, axle)
			visual_root.add_child(wheel)
	var lights := StandardMaterial3D.new()
	lights.albedo_color = Color(0.95, 0.92, 0.72)
	lights.emission_enabled = true
	lights.emission = Color(0.55, 0.48, 0.28)
	for side in [-0.68, 0.68]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.42, 0.18, 0.08)
		lamp.mesh = lamp_mesh
		lamp.material_override = lights
		lamp.position = Vector3(side, 0.88, 2.16)
		visual_root.add_child(lamp)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.45, 4.1)
	collision.shape = shape
	collision.position.y = 0.82
	add_child(collision)

func _detail_model_for_vehicle() -> String:
	match vehicle_id:
		"city_micro":
			return "retro-city-car"
		"economy_hatch":
			return "hot-hatchback"
		"used_sedan", "family_sedan", "executive_sedan":
			return "executive-sedan"
		"compact_sedan":
			return "sport-sedan"
		"city_wagon":
			return "luxury-limousine"
		"urban_crossover", "premium_suv", "luxury_suv":
			return "luxury-suv"
		"delivery_van":
			return "low-van"
		"sport_coupe":
			return "rear-engine-sports-coupe"
		"offroad_4x4":
			return "boxy-off-roader"
		"grand_tourer", "ultra_luxury_gt":
			return "grand-tourer"
		"luxury_sedan":
			return "luxury-limousine"
		"performance_coupe":
			return "muscle-coupe"
		"supercar", "hypercar":
			return "mid-engine-supercar"
		"electric_luxury":
			return "electric-fastback"
	return "executive-sedan"

func _on_vehicle_model_ready(model_id: String) -> void:
	if model_id == active_detail_model_id and is_inside_tree():
		_load_detail_vehicle_model(model_id)

func _load_detail_vehicle_model(model_id: String) -> void:
	var model := VehicleAssets.get_vehicle_model(model_id)
	if model == null:
		return
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	model.name = "DetailedVehicleModel"
	model.scale = Vector3.ONE * 0.92
	model.rotation.y = PI
	visual_root.rotation.y = 0.0
	visual_root.add_child(model)
	wheel_nodes.clear()
	wheel_base_rotations.clear()
	front_wheel_nodes.clear()
	steering_wheel = model.find_child("Steering_Wheel", true, false) as Node3D
	if is_instance_valid(steering_wheel):
		steering_wheel_base_rotation = steering_wheel.rotation
	for wheel_name in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var wheel := model.find_child(wheel_name, true, false) as Node3D
		if is_instance_valid(wheel):
			wheel.rotation_order = Node3D.EULER_ORDER_YXZ
			wheel_nodes.append(wheel)
			wheel_base_rotations.append(wheel.rotation)
			if wheel_name in ["Wheel_FL", "Wheel_FR"]:
				front_wheel_nodes.append(wheel)

func _animate_wheels(delta: float, steer: float) -> void:
	if wheel_nodes.is_empty():
		return
	wheel_roll += current_speed * delta / 0.345
	for index in range(wheel_nodes.size()):
		var wheel := wheel_nodes[index]
		if not is_instance_valid(wheel):
			continue
		var base_rotation: Vector3 = wheel_base_rotations[index]
		var steer_angle := steer * 0.34 if index < 2 else 0.0
		var spin_sign := 1.0 if index % 2 == 0 else -1.0
		wheel.rotation = Vector3(wheel_roll * spin_sign, base_rotation.y + steer_angle, base_rotation.z)
	if is_instance_valid(steering_wheel):
		steering_wheel.rotation = steering_wheel_base_rotation + Vector3(0.0, 0.0, -steer * 0.48)
