extends CharacterBody3D

const VEHICLE_ASSETS_SCRIPT = preload("res://scripts/vehicle_assets.gd")

const MAP_VIEW_SCRIPT = preload("res://scripts/map_view.gd")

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
var current_speed: float = 0.0
var rng := RandomNumberGenerator.new()
var visual_root: Node3D
var _using_imported_vehicle := false
var _using_game_zone_model := false
var style_id := "sedan-01"
var _blocked_time := 0.0
var _collision: CollisionShape3D
var commuter_profile: Dictionary = {}
var commuter_enabled: bool = false
var commuter_hour: int = -1
var commute_active: bool = false
var commute_points: PackedVector3Array = PackedVector3Array()
var commute_index: int = 0
var commute_destination: Vector3 = Vector3.ZERO
var _router
var driver_model: Node3D

func _ready() -> void:
	rng.randomize()
	_router = MAP_VIEW_SCRIPT.new()
	horn_timer = rng.randf_range(12.0, 28.0)
	waypoint_index = posmod(route_offset, route.size())
	_build_vehicle()
	var fleet := get_tree().get_nodes_in_group("ambient_and_commuter").size()
	add_to_group("ambient_and_commuter")
	style_id = VehicleStyle.TRAFFIC_STYLES[fleet % VehicleStyle.TRAFFIC_STYLES.size()]
	var length := VehicleStyle.length_of(style_id)
	(_collision.shape as BoxShape3D).size = Vector3(2.0, 1.6, length - 0.3)
	RoadTraffic.register(self, length * 0.5)
	GameZoneAssets.assets_updated.connect(_on_game_zone_assets_updated)
	call_deferred("_on_game_zone_assets_updated")
	VehicleAssets.asset_ready.connect(_on_vehicle_asset_ready)
	VehicleAssets.request_vehicle("city-car")
	AudioManager.attach_vehicle_engine(self, -12.0)

func configure_commuter(profile: Dictionary) -> void:
	commuter_profile = profile.duplicate(true)
	commuter_enabled = true
	add_to_group("commuter_vehicles")
	commuter_hour = -1
	if is_instance_valid(visual_root):
		var driver_tag := Label3D.new()
		driver_tag.text = "%s  •  %s" % [str(commuter_profile.get("driver", "DRIVER")), str(commuter_profile.get("job", "COMMUTER"))]
		driver_tag.position.y = 2.45
		driver_tag.font_size = 18
		driver_tag.modulate = Color(0.94, 0.88, 0.65)
		driver_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(driver_tag)
	CharacterAssets.asset_ready.connect(_on_driver_asset_ready)
	var asset_id := str(commuter_profile.get("asset", "business-man"))
	CharacterAssets.request_character_model(asset_id)
	_update_commute_schedule(true)

# A parked commuter car is put away, so it never stands in the road.
func _set_parked(value: bool) -> void:
	visible = not value
	if is_instance_valid(_collision):
		_collision.set_deferred("disabled", value)
	if value:
		remove_from_group("road_vehicles")
	else:
		add_to_group("road_vehicles")

func sync_resident_state() -> void:
	_set_parked(commuter_enabled and not commute_active)
	if is_instance_valid(driver_model):
		driver_model.visible = commute_active
	var resident_id := str(commuter_profile.get("resident_id", ""))
	if resident_id.is_empty():
		return
	for resident in get_tree().get_nodes_in_group("resident_life_npcs"):
		if str(resident.get("npc_id")) != resident_id:
			continue
		if commute_active:
			resident.visible = false
			resident.remove_from_group("talkable_npcs")
			resident.set_physics_process(false)
			resident.set_process(false)
			if is_instance_valid(driver_model):
				driver_model.visible = true
		else:
			resident.global_position = commute_destination + global_transform.basis.x * 2.5
			resident.visible = true
			resident.add_to_group("talkable_npcs")
			resident.set_physics_process(true)
			resident.set_process(true)
			if is_instance_valid(driver_model):
				driver_model.visible = false
		return

func _update_commute_schedule(force: bool = false) -> void:
	if not commuter_enabled:
		return
	var hour := GameState.game_hour
	if not force and hour == commuter_hour:
		return
	commuter_hour = hour
	var target: Vector3 = commuter_profile.get("home", global_position)
	var start_hour := int(commuter_profile.get("start_hour", 8))
	var end_hour := int(commuter_profile.get("end_hour", 17))
	if hour >= start_hour and hour < end_hour:
		target = commuter_profile.get("work", global_position)
	elif hour >= end_hour and hour < 19:
		target = commuter_profile.get("leisure", commuter_profile.get("home", global_position))
	var start := Vector2(global_position.x, global_position.z)
	commute_destination = target
	var finish := Vector2(target.x, target.z)
	if start.distance_to(finish) < 3.0:
		commute_active = false
		commute_points.clear()
		current_speed = 0.0
		sync_resident_state()
		return
	var road_route: PackedVector2Array = RoadTraffic.keep_right(RoadRouter.drive(start, finish))
	commute_points = PackedVector3Array()
	for point in road_route:
		commute_points.append(Vector3(point.x, 0.0, point.y))
	commute_index = 0
	commute_active = commute_points.size() > 1
	if commute_active:
		# Pull out from the road itself, never across lawns and pavements.
		var ahead := commute_points[1] - commute_points[0]
		var right := Vector3(-ahead.z, 0.0, ahead.x).normalized() * RoadTraffic.LANE_OFFSET
		commute_points[0] += right
		commute_points[commute_points.size() - 1] += right if commute_points.size() == 2 else Vector3.ZERO
		global_position = commute_points[0]
		commute_index = 1
		rotation.y = atan2(ahead.x, ahead.z)
	sync_resident_state()

func _physics_process(delta: float) -> void:
	var direction := Vector3.ZERO
	if commuter_enabled:
		_update_commute_schedule()
		if commute_active and commute_index < commute_points.size():
			var target := commute_points[commute_index]
			direction = target - global_position
			direction.y = 0.0
			if direction.length() < 1.0:
				commute_index += 1
				if commute_index >= commute_points.size():
					commute_active = false
					sync_resident_state()
					direction = Vector3.ZERO
				else:
					target = commute_points[commute_index]
					direction = target - global_position
					direction.y = 0.0
	else:
		var loop_target := route[waypoint_index]
		direction = loop_target - global_position
		direction.y = 0.0
		if direction.length() < 1.2:
			waypoint_index = (waypoint_index + 1) % route.size()
			loop_target = route[waypoint_index]
			direction = loop_target - global_position
			direction.y = 0.0
	if direction.length() > 0.1:
		direction = direction.normalized()
		if _must_wait_at_signal(direction):
			direction = Vector3.ZERO
			current_speed = 0.0
		var clear := RoadTraffic.speed_factor(self, direction) if direction.length() > 0.1 else 0.0
		# Never stay wedged: after a long wait, creep on.
		_blocked_time = _blocked_time + delta if clear < 0.05 and direction.length() > 0.1 else 0.0
		if _blocked_time > 9.0:
			clear = 0.35
		if _blocked_time > 12.0:
			_blocked_time = 0.0
		current_speed = move_toward(current_speed, cruise_speed * clear, (16.0 if cruise_speed * clear < current_speed else 4.0) * delta)
		velocity = direction * current_speed
		move_and_slide()
		if _using_imported_vehicle:
			VEHICLE_ASSETS_SCRIPT.update_wheel_motion(visual_root, current_speed, 5.5)
		else:
			for visual in visual_root.get_children():
				if str(visual.name).begins_with("FrontTyre_") or str(visual.name).begins_with("RearTyre_") or str(visual.name) == "AlloyWheel":
					visual.rotation.x += current_speed * delta / 0.40
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 4.0 * delta)
	else:
		current_speed = 0.0
		velocity = Vector3.ZERO
	AudioManager.update_vehicle_engine(self, current_speed, direction.length() > 0.1)
	horn_timer -= delta
	if horn_timer <= 0.0:
		horn_timer = rng.randf_range(18.0, 36.0)
		if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 22.0 and rng.randf() < 0.38:
			AudioManager.play_horn_at(self)


func _build_vehicle() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = [Color(0.72,0.12,0.1),Color(0.12,0.3,0.65),Color(0.78,0.68,0.22),Color(0.16,0.17,0.19)][posmod(route_offset,4)]
	paint.metallic = 0.35
	paint.roughness = 0.32
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08,0.2,0.27)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.3
	glass.roughness = 0.2
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisualRoot"
	add_child(visual_root)
	VehicleVisuals.add_vehicle_shell(visual_root, paint, glass, 2.0, 4.0, "sedan")
	VehicleVisuals.add_exterior_details(visual_root, 2.0, 4.0, true)
	var collision := CollisionShape3D.new()
	_collision = collision
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.6, 3.7)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)
	SceneryBatcher.bake_body.bind(visual_root).call_deferred()


func _on_driver_asset_ready(asset_id: String) -> void:
	if asset_id != str(commuter_profile.get("asset", "business-man")) or is_instance_valid(driver_model):
		return
	var model := CharacterAssets.get_character_model(asset_id)
	if model == null:
		return
	driver_model = model
	driver_model.name = "TrafficDriver"
	driver_model.scale = Vector3.ONE * 0.58
	driver_model.rotation.y = PI
	driver_model.position = Vector3(0.42, 0.34, -0.48)
	driver_model.visible = commute_active
	add_child(driver_model)

func _on_game_zone_assets_updated() -> void:
	if _using_game_zone_model or not VehicleStyle.apply(visual_root, style_id):
		return
	_using_game_zone_model = true
	_using_imported_vehicle = true


func _on_vehicle_asset_ready(asset_id: String) -> void:
	if asset_id != "city-car" or _using_imported_vehicle or not is_instance_valid(visual_root):
		return
	var model := VehicleAssets.instantiate_vehicle(asset_id)
	if model == null:
		return
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	model.name = "ImportedTrafficVehicle"
	visual_root.add_child(model)
	_using_imported_vehicle = true


func _must_wait_at_signal(direction: Vector3) -> bool:
	for signal_node in get_tree().get_nodes_in_group("city_traffic_signals"):
		if not is_instance_valid(signal_node) or not signal_node.has_method("holds"):
			continue
		if bool(signal_node.call("holds", global_position, direction)):
			return true
	return false
