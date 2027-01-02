extends CharacterBody3D

const MAP_VIEW_SCRIPT = preload("res://scripts/map_view.gd")
const VEHICLE_ASSETS_SCRIPT = preload("res://scripts/vehicle_assets.gd")

@export var cruise_speed: float = 7.0
@export var taxi_id: int = 0

var visual_root: Node3D
var passenger: CharacterBody3D
var city_root: Node3D
var route_points: PackedVector3Array = PackedVector3Array()
var route_index: int = 0
var trip_active: bool = false
var pickup_active: bool = false
var pickup_arrived: bool = false
var fare_quote: int = 0
var destination_name: String = ""
var current_speed: float = 0.0
var available: bool = true
var _using_imported_vehicle := false
var _using_game_zone_model := false
var _stall_time := 0.0
var style_id := "yellow-city-cab"
var _stall_from := Vector3.ZERO
var _router
var driver_model: Node3D
var driver_asset_id: String = "business-man"
var driver_name: String = "BALA"
var availability_marker: Label3D

func _ready() -> void:
	add_to_group("city_taxis")
	_router = MAP_VIEW_SCRIPT.new()
	_build_taxi()
	style_id = VehicleStyle.TAXI_STYLES[posmod(taxi_id - 1, VehicleStyle.TAXI_STYLES.size())]
	RoadTraffic.register(self, VehicleStyle.length_of(style_id) * 0.5)
	GameZoneAssets.assets_updated.connect(_on_game_zone_assets_updated)
	call_deferred("_on_game_zone_assets_updated")
	VehicleAssets.asset_ready.connect(_on_vehicle_asset_ready)
	VehicleAssets.request_vehicle("city-car")
	CharacterAssets.asset_ready.connect(_on_driver_asset_ready)
	var driver_assets := ["business-man", "casual-man", "business-woman"]
	var driver_names := ["BALA", "CHIDI", "AMAKA"]
	driver_asset_id = driver_assets[posmod(taxi_id - 1, driver_assets.size())]
	driver_name = driver_names[posmod(taxi_id - 1, driver_names.size())]
	CharacterAssets.request_character_model(driver_asset_id)
	AudioManager.attach_vehicle_engine(self, -10.0)

func _physics_process(delta: float) -> void:
	if not trip_active and not pickup_active:
		current_speed = move_toward(current_speed, 0.0, 8.0 * delta)
		AudioManager.update_vehicle_engine(self, current_speed, false)
		return
	if route_index >= route_points.size():
		if pickup_active:
			_finish_pickup()
		else:
			_finish_trip()
		return
	var target := route_points[route_index]
	var offset := target - global_position
	offset.y = 0.0
	if offset.length() < 1.6:
		route_index += 1
		if route_index >= route_points.size():
			if pickup_active:
				_finish_pickup()
			else:
				_finish_trip()
			return
		target = route_points[route_index]
		offset = target - global_position
		offset.y = 0.0
	if offset.length_squared() < 0.01:
		return
	var direction := offset.normalized()
	if _must_wait_at_signal(direction):
		current_speed = move_toward(current_speed, 0.0, 12.0 * delta)
		velocity = Vector3.ZERO
		AudioManager.update_vehicle_engine(self, current_speed, false)
		return
	var clear := RoadTraffic.speed_factor(self, direction)
	_recover_if_stalled(delta, target)
	# After a long queue the driver squeezes past rather than waiting forever.
	if _stall_time > 3.0:
		clear = maxf(clear, 0.3)
	current_speed = move_toward(current_speed, cruise_speed * clear, (16.0 if cruise_speed * clear < current_speed else 5.0) * delta)
	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed
	velocity.y = -ProjectSettings.get_setting("physics/3d/default_gravity") * delta
	rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 3.5 * delta)
	move_and_slide()
	AudioManager.update_vehicle_engine(self, current_speed, true)
	if _using_imported_vehicle and is_instance_valid(visual_root):
		VEHICLE_ASSETS_SCRIPT.update_wheel_motion(visual_root, current_speed, 5.5)
	if is_instance_valid(passenger):
		var camera := passenger.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if is_instance_valid(camera):
			camera.fov = lerpf(camera.fov, 70.0 + clampf(current_speed / 20.0, 0.0, 1.0) * 3.0, delta * 2.0)

func can_board(player: Node3D) -> bool:
	return (available or pickup_arrived) and not trip_active and not pickup_active and not is_instance_valid(passenger) and is_instance_valid(player) and player.global_position.distance_to(global_position) <= 4.5

func board(player: CharacterBody3D, world: Node3D) -> bool:
	if not can_board(player):
		GameState.set_notice("Move closer to the taxi's rear passenger door.")
		return false
	passenger = player
	city_root = world
	available = false
	pickup_arrived = false
	if is_instance_valid(availability_marker):
		availability_marker.visible = false
	AudioManager.play_door()
	player.set_physics_process(false)
	var shape := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if is_instance_valid(shape):
		shape.disabled = true
	player.collision_layer = 0
	player.collision_mask = 0
	player.reparent(self, true)
	player.position = Vector3(-0.48, 0.40, -0.05)
	player.rotation = Vector3.ZERO
	var visual := player.get_node_or_null("HumanVisual") as Node3D
	if is_instance_valid(visual):
		visual.visible = false
	if player.has_method("set_vehicle_camera_mode"):
		player.call("set_vehicle_camera_mode", true)
	if player.has_method("set_vehicle_mode"):
		player.call("set_vehicle_mode", true)
	GameState.set_notice("Taxi boarded. Open the city map and choose your destination. The fare is shown before you confirm.")
	return true

static func calculate_fare_for_distance(distance: float) -> int:
	return maxi(20, 20 + roundi(maxf(0.0, distance) * 2.2))

# The taxi stops at the kerb nearest the destination, never inside a building.
func _route_to_location(location: Dictionary) -> PackedVector2Array:
	var start := Vector2(global_position.x, global_position.z)
	var points := RoadTraffic.keep_right(RoadRouter.drive(start, location.get("position", Vector2.ZERO)))
	# Set down at the kerb side of the road, not in the middle of it.
	if points.size() > 1:
		var ahead := (points[points.size() - 1] - points[points.size() - 2]).normalized()
		points[points.size() - 1] += Vector2(-ahead.y, ahead.x) * RoadTraffic.LANE_OFFSET
	if start.distance_to(points[0]) > 0.5:
		points.insert(0, start)
	return points

func quote_fare(location: Dictionary) -> int:
	var route: PackedVector2Array = _route_to_location(location)
	if route.size() < 2:
		return 0
	var distance := 0.0
	for i in range(route.size() - 1):
		distance += route[i].distance_to(route[i + 1])
	return calculate_fare_for_distance(distance)

func start_trip(location: Dictionary) -> bool:
	if not is_instance_valid(passenger) or trip_active:
		return false
	var route: PackedVector2Array = _route_to_location(location)
	if route.size() < 2:
		GameState.set_notice("You are already there.")
		return false
	var distance := 0.0
	for index in range(route.size() - 1):
		distance += route[index].distance_to(route[index + 1])
	fare_quote = calculate_fare_for_distance(distance)
	if GameState.wallet < fare_quote:
		GameState.set_notice("Taxi fare is $%d. You only have $%d cash. Withdraw cash or choose a closer destination." % [fare_quote, GameState.wallet])
		return false
	GameState.wallet -= fare_quote
	GameState.hud_updated.emit()
	GameState.save_game()
	destination_name = str(location.get("name", "Dropped Pin"))
	route_points = PackedVector3Array()
	for point in route:
		route_points.append(Vector3(point.x, 0.0, point.y))
	route_index = 1 if route_points.size() > 1 else 0
	_stall_time = 0.0
	_stall_from = global_position
	trip_active = true
	GameState.set_notice("Taxi to %s. $%d paid. Your driver is following the city roads." % [destination_name, fare_quote])
	return true

# Jumps to the end of a paid ride.
func skip_trip() -> void:
	if not trip_active or route_points.size() < 2:
		return
	var last := route_points[route_points.size() - 1]
	var heading := last - route_points[route_points.size() - 2]
	global_position = Vector3(last.x, global_position.y, last.z)
	if heading.length_squared() > 0.01:
		rotation.y = atan2(heading.x, heading.z)
	route_index = route_points.size()
	_finish_trip()

# Traffic can box a taxi in; after a few seconds, move on to the next corner.
func _recover_if_stalled(delta: float, target: Vector3) -> void:
	_stall_time += delta
	if _stall_time < 4.0:
		return
	if global_position.distance_to(_stall_from) < 1.5:
		global_position = Vector3(target.x, global_position.y, target.z)
		route_index += 1
	_stall_time = 0.0
	_stall_from = global_position

func _finish_trip() -> void:
	trip_active = false
	current_speed = 0.0
	velocity = Vector3.ZERO
	AudioManager.update_vehicle_engine(self, 0.0, false)
	GameState.set_notice("Arrived near %s. Your $%d taxi fare is paid. Tap EXIT TAXI to leave." % [destination_name, fare_quote])

func exit_passenger() -> void:
	if not is_instance_valid(passenger):
		return
	if trip_active:
		GameState.set_notice("Please wait until the taxi reaches your destination before exiting.")
		return
	var player := passenger
	passenger = null
	var camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if player.has_method("set_vehicle_camera_mode"):
		player.call("set_vehicle_camera_mode", false)
	if is_instance_valid(camera):
		camera.fov = 70.0
	AudioManager.play_door()
	var destination_parent: Node = city_root if is_instance_valid(city_root) else get_parent()
	if not is_instance_valid(destination_parent):
		passenger = player
		GameState.set_notice("Taxi exit is temporarily unavailable. Please try again.")
		return
	player.reparent(destination_parent, true)
	player.global_position = global_position + global_transform.basis.x * 1.5
	# The body stays world-aligned; only the camera takes the car's heading.
	player.rotation = Vector3.ZERO
	player.set("look_rotation", Vector3(-0.12, wrapf(rotation.y + PI, -PI, PI), 0.0))
	player.set_physics_process(true)
	var shape := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if is_instance_valid(shape):
		shape.disabled = false
	player.collision_layer = 1
	player.collision_mask = 1
	var visual := player.get_node_or_null("HumanVisual") as Node3D
	if is_instance_valid(visual):
		visual.visible = true
	if player.has_method("set_vehicle_mode"):
		player.call("set_vehicle_mode", false)
	available = true
	if is_instance_valid(availability_marker):
		availability_marker.text = "%s • AVAILABLE TAXI" % driver_name
		availability_marker.visible = true
	GameState.set_notice("You left the taxi. Find another taxi whenever you need a ride.")

func _build_taxi() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.92, 0.68, 0.08)
	paint.metallic = 0.28
	paint.roughness = 0.3
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.11, 0.15)
	glass.metallic = 0.25
	glass.roughness = 0.2
	visual_root = Node3D.new()
	visual_root.name = "TaxiVisualRoot"
	add_child(visual_root)
	VehicleVisuals.add_vehicle_shell(visual_root, paint, glass, 2.0, 4.0, "sedan")
	VehicleVisuals.add_exterior_details(visual_root, 2.0, 4.0, true)
	var sign_mesh := MeshInstance3D.new()
	sign_mesh.name = "TaxiRoofSign"
	var sign_box := Shapes.box(Vector3(0.72, 0.28, 0.34))
	sign_mesh.mesh = sign_box
	var sign_material := StandardMaterial3D.new()
	sign_material.albedo_color = Color(0.96, 0.96, 0.84)
	sign_material.emission_enabled = true
	sign_material.emission = Color(0.5, 0.45, 0.25)
	sign_mesh.material_override = sign_material
	sign_mesh.position = Vector3(0.0, 1.72, -0.15)
	add_child(sign_mesh)
	var label := Label3D.new()
	label.text = "TAXI"
	label.font_size = 30
	label.position = Vector3(0.0, 1.92, -0.15)
	label.modulate = Color(0.12, 0.12, 0.10)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.6, 3.9)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)
	availability_marker = Label3D.new()
	availability_marker.text = "%s • AVAILABLE TAXI" % driver_name
	availability_marker.position.y = 2.5
	availability_marker.font_size = 24
	availability_marker.modulate = Color(1.0, 0.82, 0.28)
	availability_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(availability_marker)
	SceneryBatcher.bake_body.bind(visual_root).call_deferred()


func _on_driver_asset_ready(asset_id: String) -> void:
	if asset_id != driver_asset_id or is_instance_valid(driver_model):
		return
	var model := CharacterAssets.get_character_model(asset_id)
	if model == null:
		return
	driver_model = model
	driver_model.name = "TaxiDriver"
	driver_model.scale = Vector3.ONE * 0.62
	driver_model.rotation.y = PI
	driver_model.position = Vector3(0.42, 0.34, -0.48)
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
	model.name = "ImportedTaxiVehicle"
	visual_root.add_child(model)
	_using_imported_vehicle = true


func dispatch_pickup(target: Vector3) -> bool:
	if not available or trip_active or pickup_active or pickup_arrived or is_instance_valid(passenger):
		return false
	var route := _route_to_location({"position": Vector2(target.x, target.z)})
	route_points = PackedVector3Array()
	for point in route:
		route_points.append(Vector3(point.x, 0.0, point.y))
	if route_points.size() < 2:
		return false
	route_index = 1
	_stall_time = 0.0
	_stall_from = global_position
	pickup_active = true
	available = false
	if is_instance_valid(availability_marker):
		availability_marker.visible = true
		availability_marker.text = "TAXI EN ROUTE"
	GameState.set_notice("A taxi accepted your request and is driving to your pickup point.")
	return true

func _finish_pickup() -> void:
	pickup_active = false
	pickup_arrived = true
	route_points.clear()
	route_index = 0
	current_speed = 0.0
	velocity = Vector3.ZERO
	available = false
	if is_instance_valid(availability_marker):
		availability_marker.text = "%s • YOUR TAXI IS HERE" % driver_name
		availability_marker.visible = true
	AudioManager.update_vehicle_engine(self, 0.0, false)
	GameState.set_notice("%s has arrived at your pickup point. Walk close and tap BOARD TAXI." % driver_name)

func _must_wait_at_signal(direction: Vector3) -> bool:
	for signal_node in get_tree().get_nodes_in_group("city_traffic_signals"):
		if not is_instance_valid(signal_node) or not signal_node.has_method("is_green_for"):
			continue
		if global_position.distance_to(signal_node.global_position) <= 3.6 and not bool(signal_node.call("is_green_for", direction)):
			return true
	return false
