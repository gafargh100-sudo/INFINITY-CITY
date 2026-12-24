extends CharacterBody3D

@export var taxi_model_index: int = 0
@export var cruise_speed: float = 7.0

const TAXI_RANK_POSITION := Vector3(60.0, 0.0, -15.0)
const ROAD_GRID := [-60.0, -30.0, 0.0, 30.0, 60.0]

var _model: Node3D
var _taxi_driver: Node3D
var _taxi_meter: Node3D
var _fallback: Node3D
var _wheel_nodes: Array[Node3D] = []
var _route_points: Array[Vector3] = []
var _route_index: int = 0
var _driver: CharacterBody3D
var _city_root: Node3D
var _ride_active: bool = false
var _destination_name: String = ""
var _engine_audio: AudioStreamPlayer3D

func _ready() -> void:
	add_to_group("player_transport_vehicle")
	_build_fallback()
	global_position = TAXI_RANK_POSITION
	GameZoneAssets.assets_updated.connect(_refresh_taxi_model)
	CharacterAssets.assets_updated.connect(_refresh_taxi_driver)
	_refresh_taxi_model()
	_refresh_taxi_driver()
	_create_engine_audio()

func is_available() -> bool:
	return not _ride_active and not is_instance_valid(_driver)

func start_ride(player: CharacterBody3D, destination: Dictionary, city_root: Node3D) -> bool:
	if not is_available() or not is_instance_valid(player):
		return false
	var destination_2d: Vector2 = destination.get("position", Vector2.ZERO)
	var destination_3d := Vector3(destination_2d.x, 0.0, destination_2d.y)
	_destination_name = str(destination.get("name", "your destination"))
	_route_points = _build_road_route(global_position, destination_3d)
	_play_vehicle_sound("car_door_open")
	_play_vehicle_sound("engine_start")
	_route_index = 0
	_driver = player
	_city_root = city_root
	_ride_active = true
	player.set_physics_process(false)
	var player_collision := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if is_instance_valid(player_collision):
		player_collision.disabled = true
	player.collision_layer = 0
	player.collision_mask = 0
	player.reparent(self, true)
	player.position = Vector3(0.0, 0.95, 0.0)
	player.rotation = Vector3.ZERO
	var player_visual := player.get_node_or_null("HumanVisual") as Node3D
	if is_instance_valid(player_visual):
		player_visual.visible = false
	if player.has_method("set_vehicle_mode"):
		player.call("set_vehicle_mode", true)
	GameState.set_notice("Taxi is on the way to %s. Enjoy your ride." % _destination_name)
	return true

func _physics_process(delta: float) -> void:
	if not _ride_active:
		return
	if not is_instance_valid(_driver):
		_ride_active = false
		_route_points.clear()
		return
	if is_instance_valid(_engine_audio):
		if not _engine_audio.playing:
			_engine_audio.play()
		_engine_audio.pitch_scale = clampf(0.9 + cruise_speed / 35.0, 0.9, 1.35)
	if _route_index >= _route_points.size():
		_finish_ride()
		return
	var target := _route_points[_route_index]
	var offset := target - global_position
	offset.y = 0.0
	if offset.length() <= 1.8:
		_route_index += 1
		if _route_index >= _route_points.size():
			_finish_ride()
		return
	var direction := offset.normalized()
	velocity.x = direction.x * cruise_speed
	velocity.z = direction.z * cruise_speed
	velocity.y = 0.0
	rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 5.0 * delta)
	move_and_slide()
	_driver.global_position = global_position + Vector3(0.0, 0.95, 0.0)
	for wheel in _wheel_nodes:
		if is_instance_valid(wheel):
			wheel.rotate_object_local(Vector3.RIGHT, cruise_speed * delta / 0.34)

func _build_road_route(start: Vector3, destination: Vector3) -> Array[Vector3]:
	var start_x := _nearest_road(start.x)
	var start_z := _nearest_road(start.z)
	var end_x := _nearest_road(destination.x)
	var end_z := _nearest_road(destination.z)
	var candidates: Array[Vector3] = [
		start,
		Vector3(start_x, 0.0, start.z),
		Vector3(start_x, 0.0, start_z),
		Vector3(start_x, 0.0, end_z),
		Vector3(end_x, 0.0, end_z),
		Vector3(end_x, 0.0, destination.z),
		destination
	]
	var result: Array[Vector3] = []
	for point in candidates:
		if result.is_empty() or result.back().distance_to(point) > 0.5:
			result.append(point)
	return result

func _nearest_road(value: float) -> float:
	var selected: float = ROAD_GRID[0]
	var best_distance := absf(value - selected)
	for road_value in ROAD_GRID:
		var distance := absf(value - road_value)
		if distance < best_distance:
			best_distance = distance
			selected = road_value
	return selected

func _finish_ride() -> void:
	_play_vehicle_sound("car_door_close")
	_play_vehicle_sound("engine_turn_off")
	if is_instance_valid(_engine_audio):
		_engine_audio.stop()
	if is_instance_valid(_driver):
		var player := _driver
		_driver = null
		player.reparent(_city_root, true)
		player.global_position = global_position + global_transform.basis.x * 2.2
		player.rotation.y = rotation.y
		player.set_physics_process(true)
		var player_collision := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if is_instance_valid(player_collision):
			player_collision.disabled = false
		player.collision_layer = 1
		player.collision_mask = 1
		var player_visual := player.get_node_or_null("HumanVisual") as Node3D
		if is_instance_valid(player_visual):
			player_visual.visible = true
		if player.has_method("set_vehicle_mode"):
			player.call("set_vehicle_mode", false)
	_ride_active = false
	velocity = Vector3.ZERO
	_route_points.clear()
	global_position = TAXI_RANK_POSITION
	rotation = Vector3.ZERO
	_cycle_taxi_model()
	GameState.set_notice("You arrived at %s. Thank you for using Infinity Taxi." % _destination_name)
	_destination_name = ""

func _build_fallback() -> void:
	_fallback = Node3D.new()
	_fallback.name = "TaxiFallback"
	add_child(_fallback)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.92, 0.72, 0.16)
	paint.metallic = 0.25
	paint.roughness = 0.34
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.045, 0.14, 0.2)
	glass.metallic = 0.2
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.0, 0.68, 4.2)
	body.mesh = body_mesh
	body.material_override = paint
	body.position.y = 0.76
	_fallback.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.62, 0.74, 2.0)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0.0, 1.43, -0.12)
	_fallback.add_child(cabin)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.5, 4.2)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)


func _cycle_taxi_model() -> void:
	if is_instance_valid(_model):
		_model.queue_free()
	_model = null
	_taxi_meter = null
	_wheel_nodes.clear()
	taxi_model_index = posmod(taxi_model_index + 1, 6)
	_refresh_taxi_model()

func _refresh_taxi_model() -> void:
	if not is_instance_valid(_model):
		var imported := GameZoneAssets.get_taxi_model(taxi_model_index)
		if imported == null:
			return
		_model = imported
		_model.name = "VinishBoardableTaxi"
		_model.rotation.y = 0.0
		add_child(_model)
		_collect_wheels(_model)
		if is_instance_valid(_fallback):
			_fallback.queue_free()
			_fallback = null
	if not is_instance_valid(_taxi_meter):
		_taxi_meter = GameZoneAssets.get_taxi_prop_model("taxi-meter")
		if is_instance_valid(_taxi_meter):
			_taxi_meter.name = "TaxiFareMeter"
			_taxi_meter.position = Vector3(0.0, 1.08, 0.52)
			_taxi_meter.scale = Vector3.ONE * 0.72
			_model.add_child(_taxi_meter)

func _refresh_taxi_driver() -> void:
	if is_instance_valid(_taxi_driver):
		return
	_taxi_driver = CharacterAssets.get_character_model("business-man")
	if _taxi_driver == null:
		return
	_taxi_driver.name = "InfinityTaxiDriver"
	_taxi_driver.scale = Vector3.ONE * 0.68
	_taxi_driver.position = Vector3(-0.48, 0.12, 0.22)
	_taxi_driver.rotation.y = 0.0
	add_child(_taxi_driver)
	var animation_player := _find_animation_player(_taxi_driver)
	if animation_player != null:
		for animation_name in animation_player.get_animation_list():
			var lower := str(animation_name).to_lower()
			if lower.contains("idle") or lower.contains("stand"):
				animation_player.play(str(animation_name))
				break

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _collect_wheels(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D and str(child.name).to_lower().begins_with("wheel"):
			_wheel_nodes.append(child as Node3D)
		_collect_wheels(child)


func _create_engine_audio() -> void:
	var engine_path := "res://assets/audio/engine_cruise_loop.ogg"
	if not ResourceLoader.exists(engine_path):
		engine_path = "res://assets/audio/engine_idle_loop.ogg"
	if not ResourceLoader.exists(engine_path):
		return
	var engine_stream := load(engine_path) as AudioStreamOggVorbis
	if engine_stream == null:
		return
	engine_stream.loop = true
	_engine_audio = AudioStreamPlayer3D.new()
	_engine_audio.name = "TaxiEngineLoop"
	_engine_audio.stream = engine_stream
	_engine_audio.volume_db = -16.0
	_engine_audio.max_distance = 45.0
	add_child(_engine_audio)

func _play_vehicle_sound(sound_id: String) -> void:
	var sound_path := "res://assets/audio/" + sound_id + ".ogg"
	if not ResourceLoader.exists(sound_path):
		return
	var stream := load(sound_path) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.name = "TaxiSound_" + sound_id
	player.stream = stream
	player.volume_db = -7.0
	player.max_distance = 48.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
