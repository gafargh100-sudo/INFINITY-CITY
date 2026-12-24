extends CharacterBody3D

@export var max_speed: float = 22.0
@export var acceleration: float = 8.0
@export var braking: float = 16.0
@export var steering_rate: float = 1.25

var vehicle_id: String = ""
var display_name: String = "Owned Car"
var driver: CharacterBody3D
var city_root: Node3D
var parked: bool = true
var locked: bool = true
var current_speed: float = 0.0
var paint_color := Color(0.12, 0.32, 0.62)
var vehicle_marker: Label3D
var visual_root: Node3D
var _last_steer: float = 0.0
var impact_cooldowns: Dictionary = {}
var vehicle_wheels: Array[Node3D] = []
var vehicle_wheel_base_facing: Array[float] = []
var vehicle_wheel_front_flags: Array[bool] = []
var vehicle_wheel_roll_signs: Array[float] = []
var vehicle_steering_wheel: Node3D
var vehicle_steering_base_rotation: Vector3 = Vector3.ZERO
var loaded_vehicle_asset_id: String = ""

func _ready() -> void:
	VehicleAssets.assets_updated.connect(_on_vehicle_assets_updated)
	_build_vehicle()
	add_to_group("owned_player_vehicle")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(driver):
		current_speed = move_toward(current_speed, 0.0, braking * delta)
		AudioManager.update_vehicle_engine(self, current_speed, false)
		return
	# Driving controls are deliberately separated: left/right steers, GAS accelerates,
	# BRAKE slows the car and only selects reverse once the car has stopped.
	var steer := Input.get_axis("move_left", "move_right")
	var joystick := get_tree().get_first_node_in_group("mobile_movement_joystick")
	if is_instance_valid(joystick) and joystick.has_method("get_move_vector"):
		var analog: Vector2 = joystick.get_move_vector()
		steer = clampf(steer + analog.x, -1.0, 1.0)
	var gas := Input.get_action_strength("move_forward")
	var brake := Input.get_action_strength("move_back")
	if gas > 0.05 and brake <= 0.05:
		current_speed = move_toward(current_speed, max_speed, acceleration * gas * delta)
	elif brake > 0.05:
		if current_speed > 0.35:
			current_speed = move_toward(current_speed, 0.0, braking * brake * delta)
		elif current_speed < -0.35:
			current_speed = move_toward(current_speed, 0.0, braking * brake * delta)
		else:
			current_speed = move_toward(current_speed, -max_speed * 0.34, acceleration * 0.48 * brake * delta)
	else:
		var rolling_resistance := 1.8 + absf(current_speed) * 0.10
		current_speed = move_toward(current_speed, 0.0, rolling_resistance * delta)
	var speed_ratio := clampf(absf(current_speed) / 8.0, 0.0, 1.0)
	if absf(current_speed) > 0.25:
		rotation.y += steer * steering_rate * delta * signf(current_speed) * lerpf(0.18, 1.0, speed_ratio)
	_last_steer = steer
	# The front lamps and hood are on the positive-Z end of this vehicle model.
	var forward := global_transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	move_and_slide()
	if is_on_wall() and absf(current_speed) > 0.5:
		current_speed *= 0.32
	_process_pedestrian_impacts(delta)
	AudioManager.update_vehicle_engine(self, current_speed, true)
	if is_instance_valid(visual_root):
		visual_root.rotation.z = lerpf(visual_root.rotation.z, -_last_steer * speed_ratio * 0.055, minf(1.0, delta * 5.0))
		visual_root.rotation.x = lerpf(visual_root.rotation.x, -gas * 0.025 + brake * 0.018, minf(1.0, delta * 4.0))
		if not vehicle_wheels.is_empty():
			_update_high_detail_wheels(delta)
		else:
			for visual in visual_root.get_children():
				if visual.name == "AlloyWheel" or str(visual.name).begins_with("FrontTyre_") or str(visual.name).begins_with("RearTyre_"):
					visual.rotation.x += current_speed * delta / 0.43
				if str(visual.name).begins_with("FrontTyre_"):
					visual.rotation.y = _last_steer * 0.34
	if is_instance_valid(driver):
		# The driver is a child of the vehicle; preserve the driver's seat offset
		# so the first-person camera remains behind the steering wheel.
		var camera := driver.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if is_instance_valid(camera):
			camera.fov = lerpf(camera.fov, 76.0 + speed_ratio * 4.0, minf(1.0, delta * 2.5))
		var steering_wheel := vehicle_steering_wheel
		if not is_instance_valid(steering_wheel):
			steering_wheel = visual_root.get_node_or_null("SteeringWheel") as Node3D
		if is_instance_valid(steering_wheel):
			steering_wheel.rotation = vehicle_steering_base_rotation + Vector3(0.0, 0.0, -_last_steer * 0.52)

func _process_pedestrian_impacts(delta: float) -> void:
	for key in impact_cooldowns.keys():
		impact_cooldowns[key] = maxf(0.0, float(impact_cooldowns[key]) - delta)
	for collision_index in range(get_slide_collision_count()):
		var collision := get_slide_collision(collision_index)
		var pedestrian := collision.get_collider() as Node3D
		if not is_instance_valid(pedestrian) or not pedestrian.is_in_group("talkable_npcs"):
			continue
		var instance_key := str(pedestrian.get_instance_id())
		if float(impact_cooldowns.get(instance_key, 0.0)) > 0.0:
			continue
		if pedestrian.has_method("take_vehicle_hit"):
			pedestrian.call("take_vehicle_hit", absf(current_speed), self)
			impact_cooldowns[instance_key] = 1.0

func enter_vehicle(player: CharacterBody3D, world: Node3D) -> bool:
	if not is_instance_valid(player) or player.global_position.distance_to(global_position) > 4.5:
		GameState.set_notice("Move closer to the driver's door to enter your car.")
		return false
	if locked:
		GameState.set_notice("Your car is locked. Unlock it on your phone first.")
		return false
	if is_instance_valid(driver):
		return false
	driver = player
	city_root = world
	AudioManager.play_door()
	AudioManager.update_vehicle_engine(self, 0.0, true)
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
	player.position = Vector3(-0.45, 0.42, -0.45)
	player.rotation = Vector3.ZERO
	var player_visual := player.get_node_or_null("HumanVisual") as Node3D
	if player_visual:
		player_visual.visible = false
	if player.has_method("set_vehicle_camera_mode"):
		player.call("set_vehicle_camera_mode", true)
	if player.has_method("set_vehicle_mode"):
		player.set_vehicle_mode(true)
	GameState.set_notice("Driving %s. LEFT JOYSTICK = STEER • GAS = ACCELERATE • BRAKE = SLOW / REVERSE AFTER STOP. Stop before exiting." % display_name)
	return true

func exit_vehicle() -> void:
	if not is_instance_valid(driver):
		return
	if absf(current_speed) > 0.8:
		GameState.set_notice("Bring the car to a complete stop before getting out.")
		return
	var player := driver
	driver = null
	_on_vehicle_assets_updated()
	var camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if player.has_method("set_vehicle_camera_mode"):
		player.call("set_vehicle_camera_mode", false)
	if is_instance_valid(camera):
		camera.fov = 70.0
	AudioManager.play_door()
	var exit_position := global_position - global_transform.basis.x * 1.45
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
	AudioManager.update_vehicle_engine(self, 0.0, false)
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
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisualRoot"
	add_child(visual_root)
	_build_vehicle_visuals()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.15, 1.55, 4.6)
	collision.shape = shape
	collision.position.y = 0.78
	add_child(collision)
	vehicle_marker = Label3D.new()
	vehicle_marker.name = "VehicleMarker"
	vehicle_marker.text = "YOUR CAR"
	vehicle_marker.position = Vector3(0, 2.55, 0)
	vehicle_marker.font_size = 30
	vehicle_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vehicle_marker.modulate = Color(1.0, 0.78, 0.28)
	add_child(vehicle_marker)


func _build_vehicle_visuals() -> void:
	for child in visual_root.get_children():
		child.queue_free()
	vehicle_wheels.clear()
	vehicle_wheel_base_facing.clear()
	vehicle_wheel_front_flags.clear()
	vehicle_wheel_roll_signs.clear()
	vehicle_steering_wheel = null
	vehicle_steering_base_rotation = Vector3.ZERO
	loaded_vehicle_asset_id = ""
	var asset_id := _vehicle_asset_id()
	var high_detail_model := VehicleAssets.get_vehicle_model(asset_id) if not asset_id.is_empty() else null
	if is_instance_valid(high_detail_model):
		high_detail_model.name = "HighDetailVehicleModel"
		high_detail_model.scale = Vector3.ONE * _vehicle_asset_scale(asset_id)
		visual_root.add_child(high_detail_model)
		_apply_vehicle_paint(high_detail_model, paint_color)
		_collect_vehicle_parts(high_detail_model)
		loaded_vehicle_asset_id = asset_id
		return
	# Offline and low-bandwidth fallback remains available until the licensed GLB is cached.
	var paint := StandardMaterial3D.new()
	paint.albedo_color = paint_color
	paint.metallic = 0.42
	paint.roughness = 0.26
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.12, 0.17)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.3
	glass.roughness = 0.16
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.018, 0.02, 0.025)
	var style := "sedan"
	if vehicle_id in ["premium_suv", "offroad_4x4", "luxury_suv"]:
		style = "suv" if vehicle_id != "offroad_4x4" else "offroad"
	elif vehicle_id in ["sport_coupe", "performance_coupe", "grand_tourer", "hypercar", "ultra_luxury_gt"]:
		style = "coupe"
	elif vehicle_id == "delivery_van":
		style = "van"
	elif vehicle_id == "city_micro":
		style = "micro"
	VehicleVisuals.add_vehicle_shell(visual_root, paint, glass, 2.05, 4.25, style)
	for side in [-1.0, 1.0]:
		for axle in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.4
			wheel_mesh.bottom_radius = 0.4
			wheel_mesh.height = 0.24
			wheel.name = ("FrontTyre_" if axle > 0.0 else "RearTyre_") + ("Left" if side < 0.0 else "Right")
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
	VehicleVisuals.add_exterior_details(visual_root, 2.05, 4.25)
	_collect_vehicle_parts(visual_root)


func _vehicle_asset_id() -> String:
	if vehicle_id == "offroad_4x4":
		return "boxy_off_roader"
	if vehicle_id in ["premium_suv", "luxury_suv"]:
		return "luxury_suv"
	if vehicle_id in ["sport_coupe", "performance_coupe", "grand_tourer", "hypercar", "ultra_luxury_gt"]:
		return "rear_engine_sports_coupe"
	if vehicle_id == "city_micro":
		return "retro_city_car"
	if vehicle_id == "delivery_van":
		return ""
	return "executive_sedan"


func _vehicle_asset_scale(asset_id: String) -> float:
	match asset_id:
		"executive_sedan", "luxury_suv", "boxy_off_roader":
			return 0.85
		"rear_engine_sports_coupe":
			return 0.98
		"retro_city_car":
			return 1.05
	return 1.0


func _on_vehicle_assets_updated() -> void:
	if is_instance_valid(driver):
		return
	var asset_id := _vehicle_asset_id()
	if not asset_id.is_empty() and asset_id != loaded_vehicle_asset_id and VehicleAssets.has_vehicle(asset_id):
		_build_vehicle_visuals()


func _collect_vehicle_parts(node: Node) -> void:
	if node is Node3D:
		var part := node as Node3D
		var part_name := str(part.name)
		if part_name.begins_with("Wheel_"):
			part.rotation_order = Node3D.EULER_ORDER_YXZ
			vehicle_wheels.append(part)
			vehicle_wheel_base_facing.append(part.rotation.y)
			vehicle_wheel_front_flags.append(part_name.contains("_F"))
			vehicle_wheel_roll_signs.append(-1.0 if part_name.ends_with("_FR") or part_name.ends_with("_RR") else 1.0)
		elif part_name == "Steering_Wheel" or part_name == "SteeringWheel":
			vehicle_steering_wheel = part
			vehicle_steering_base_rotation = part.rotation
	for child in node.get_children():
		_collect_vehicle_parts(child)


func _update_high_detail_wheels(delta: float) -> void:
	var roll_angle := current_speed * delta / 0.35
	for wheel_index in range(vehicle_wheels.size()):
		var wheel := vehicle_wheels[wheel_index]
		if not is_instance_valid(wheel):
			continue
		var steer_angle := _last_steer * 0.38 if vehicle_wheel_front_flags[wheel_index] else 0.0
		wheel.rotation = Vector3(roll_angle * vehicle_wheel_roll_signs[wheel_index], vehicle_wheel_base_facing[wheel_index] + steer_angle, 0.0)


func _apply_vehicle_paint(node: Node, tint: Color) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source_material := mesh_instance.get_active_material(surface_index)
				if source_material != null and source_material.resource_name.to_lower().contains("paint"):
					var paint_material := source_material.duplicate() as StandardMaterial3D
					if paint_material != null:
						paint_material.albedo_color = tint
						mesh_instance.set_surface_override_material(surface_index, paint_material)
	for child in node.get_children():
		_apply_vehicle_paint(child, tint)
