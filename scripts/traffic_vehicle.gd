extends CharacterBody3D

@export var cruise_speed: float = 5.5
@export var route_offset: int = 0

var route: Array[Vector3] = [
	Vector3(-60.0, 0.0, -3.0),
	Vector3(60.0, 0.0, -3.0),
	Vector3(60.0, 0.0, 60.0),
	Vector3(-60.0, 0.0, 60.0),
	Vector3(-60.0, 0.0, 3.0),
	Vector3(60.0, 0.0, 3.0),
	Vector3(60.0, 0.0, -60.0),
	Vector3(-60.0, 0.0, -60.0)
]
var waypoint_index: int = 0
var horn_timer: float = 0.0
var rng := RandomNumberGenerator.new()
var visual_root: Node3D
var wheel_nodes: Array[Node3D] = []
var wheel_base_facing: Array[float] = []
var wheel_roll_signs: Array[float] = []
var wheel_front_flags: Array[bool] = []
var _steer_angle: float = 0.0
var loaded_asset_id := ""
var using_high_detail_model: bool = false

func _ready() -> void:
	rng.randomize()
	horn_timer = rng.randf_range(12.0, 28.0)
	waypoint_index = posmod(route_offset, route.size())
	VehicleAssets.assets_updated.connect(_on_vehicle_assets_updated)
	_build_vehicle()
	AudioManager.attach_vehicle_engine(self, -12.0)

func _physics_process(delta: float) -> void:
	var target := route[waypoint_index]
	var direction := target - global_position
	direction.y = 0.0
	if direction.length() < 3.0:
		waypoint_index = (waypoint_index + 1) % route.size()
		target = route[waypoint_index]
		direction = target - global_position
		direction.y = 0.0
	direction = direction.normalized()
	velocity = direction * cruise_speed
	move_and_slide()
	var player_near := is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 45.0
	if player_near and not using_high_detail_model and VehicleAssets.has_vehicle(_traffic_asset_id()):
		_build_vehicle_visuals()
	elif not player_near and using_high_detail_model:
		_build_vehicle_visuals()
	AudioManager.update_vehicle_engine(self, cruise_speed, true)
	_update_wheels(delta)
	horn_timer -= delta
	if horn_timer <= 0.0:
		horn_timer = rng.randf_range(18.0, 36.0)
		if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 22.0 and rng.randf() < 0.38:
			AudioManager.play_horn_at(self)
	if direction.length() > 0.1:
		var target_yaw := atan2(direction.x, direction.z)
		_steer_angle = clampf(wrapf(target_yaw - rotation.y, -PI, PI) * 0.72, -0.48, 0.48)
		rotation.y = lerp_angle(rotation.y, target_yaw, 4.0 * delta)

func _build_vehicle() -> void:
	visual_root = Node3D.new()
	visual_root.name = "TrafficVehicleVisual"
	add_child(visual_root)
	_build_vehicle_visuals()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.1, 1.55, 4.6)
	collision.shape = shape
	collision.position.y = 0.78
	add_child(collision)

func _build_vehicle_visuals() -> void:
	for child in visual_root.get_children():
		child.queue_free()
	wheel_nodes.clear()
	wheel_base_facing.clear()
	wheel_roll_signs.clear()
	wheel_front_flags.clear()
	loaded_asset_id = ""
	using_high_detail_model = false
	var asset_id := _traffic_asset_id()
	var player_near := is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 45.0
	var model := VehicleAssets.get_vehicle_model(asset_id) if player_near else null
	if is_instance_valid(model):
		model.name = "HighDetailTrafficModel"
		model.scale = Vector3.ONE * _asset_scale(asset_id)
		visual_root.add_child(model)
		VehicleAssets.apply_vehicle_paint(model, _traffic_paint())
		_collect_wheels(model)
		loaded_asset_id = asset_id
		using_high_detail_model = true
		return
	var paint := StandardMaterial3D.new()
	paint.albedo_color = _traffic_paint()
	paint.metallic = 0.52
	paint.roughness = 0.25
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08, 0.2, 0.27)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.3
	glass.roughness = 0.2
	var body_style := ["sedan", "suv", "coupe", "micro"][posmod(route_offset, 4)]
	VehicleVisuals.add_vehicle_shell(visual_root, paint, glass, 2.0, 4.0, body_style)
	VehicleVisuals.add_exterior_details(visual_root, 2.0, 4.0, true)

func _traffic_asset_id() -> String:
	return ["executive_sedan", "luxury_suv", "rear_engine_sports_coupe", "retro_city_car"][posmod(route_offset, 4)]

func _traffic_paint() -> Color:
	return [Color(0.72, 0.12, 0.1), Color(0.12, 0.3, 0.65), Color(0.78, 0.68, 0.22), Color(0.16, 0.17, 0.19)][posmod(route_offset, 4)]

func _asset_scale(asset_id: String) -> float:
	match asset_id:
		"executive_sedan", "luxury_suv":
			return 0.85
		"rear_engine_sports_coupe":
			return 0.98
		"retro_city_car":
			return 1.05
	return 1.0

func _collect_wheels(root: Node) -> void:
	for wheel in VehicleAssets.collect_vehicle_wheels(root):
		wheel.rotation_order = Node3D.EULER_ORDER_YXZ
		wheel_nodes.append(wheel)
		wheel_base_facing.append(wheel.rotation.y)
		wheel_roll_signs.append(-1.0 if str(wheel.name).ends_with("_FR") or str(wheel.name).ends_with("_RR") else 1.0)
		wheel_front_flags.append(str(wheel.name).contains("_F"))

func _update_wheels(delta: float) -> void:
	if not wheel_nodes.is_empty():
		var roll_angle := cruise_speed * delta / 0.35
		for index in range(wheel_nodes.size()):
			var wheel := wheel_nodes[index]
			if not is_instance_valid(wheel):
				continue
			var steer := _steer_angle if wheel_front_flags[index] else 0.0
			wheel.rotation = Vector3(roll_angle * wheel_roll_signs[index], wheel_base_facing[index] + steer, 0.0)
		return
	for visual in visual_root.get_children():
		if str(visual.name).begins_with("FrontTyre_") or str(visual.name).begins_with("RearTyre_") or str(visual.name) == "AlloyWheel":
			visual.rotation.x += cruise_speed * delta / 0.40

func _on_vehicle_assets_updated() -> void:
	var asset_id := _traffic_asset_id()
	if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 45.0 and asset_id != loaded_asset_id and VehicleAssets.has_vehicle(asset_id):
		_build_vehicle_visuals()
