extends CharacterBody3D

@export var max_speed: float = 22.0
@export var acceleration: float = 10.0
@export var braking: float = 18.0
@export var steering_rate: float = 1.65
@export var model_index: int = 2

var vehicle_id: String = ""
var display_name: String = "Owned Car"
var driver: CharacterBody3D
var city_root: Node3D
var parked: bool = true
var locked: bool = true
var current_speed: float = 0.0
var paint_color := Color(0.12, 0.32, 0.62)
var _imported_model: Node3D
var _wheel_nodes: Array[Node3D] = []
var _backfire_effect: AnimatedSprite3D
var _backfire_cooldown: float = 0.0
var _engine_audio: AudioStreamPlayer3D
var _engine_idle_stream: AudioStreamOggVorbis
var _engine_cruise_stream: AudioStreamOggVorbis
var _engine_is_cruising: bool = false

func _ready() -> void:
	_build_vehicle()
	add_to_group("owned_player_vehicle")
	GameZoneAssets.assets_updated.connect(_refresh_vehicle_model)
	_refresh_vehicle_model()
	_create_backfire_effect()
	_create_engine_audio()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(driver):
		current_speed = move_toward(current_speed, 0.0, braking * delta)
		if is_instance_valid(_engine_audio) and _engine_audio.playing:
			_engine_audio.stop()
		_engine_is_cruising = false
		return
	if is_instance_valid(_engine_audio):
		var cruising := absf(current_speed) > 5.0
		if cruising != _engine_is_cruising:
			_engine_audio.stream = _engine_cruise_stream if cruising and is_instance_valid(_engine_cruise_stream) else _engine_idle_stream
			_engine_audio.play()
			_engine_is_cruising = cruising
		elif not _engine_audio.playing:
			_engine_audio.play()
		_engine_audio.pitch_scale = clampf(0.9 + absf(current_speed) / 38.0, 0.9, 1.45)
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var joystick := get_tree().get_first_node_in_group("mobile_movement_joystick")
	if is_instance_valid(joystick) and joystick.has_method("get_move_vector"):
		var analog: Vector2 = joystick.get_move_vector()
		if analog.length() > 0.01:
			input_vector = analog
	var throttle := clampf(-input_vector.y, -1.0, 1.0)
	_backfire_cooldown = maxf(0.0, _backfire_cooldown - delta)
	if throttle > 0.92 and current_speed > 10.0 and _backfire_cooldown <= 0.0:
		_play_backfire()
		_backfire_cooldown = 3.0
	var steer := clampf(input_vector.x, -1.0, 1.0)
	if throttle > 0.0:
		current_speed = move_toward(current_speed, throttle * max_speed, acceleration * delta)
	elif throttle < 0.0:
		current_speed = move_toward(current_speed, throttle * max_speed * 0.38, braking * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, 2.4 * delta)
	if absf(current_speed) > 0.25:
		rotation.y -= steer * steering_rate * delta * signf(current_speed) * clampf(absf(current_speed) / 5.0, 0.25, 1.0)
	var forward := -global_transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	move_and_slide()
	for wheel in _wheel_nodes:
		if is_instance_valid(wheel):
			wheel.rotate_object_local(Vector3.RIGHT, current_speed * delta / 0.34)
	if is_instance_valid(driver):
		driver.global_position = global_position + Vector3(0, 0.95, 0)

func enter_vehicle(player: CharacterBody3D, world: Node3D) -> bool:
	if locked:
		GameState.set_notice("Your car is locked. Unlock it on your phone first.")
		return false
	if is_instance_valid(driver):
		return false
	_play_vehicle_sound("car_door_open")
	_play_vehicle_sound("engine_start")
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
	_play_vehicle_sound("car_door_close")
	_play_vehicle_sound("engine_turn_off")
	if is_instance_valid(_engine_audio):
		_engine_audio.stop()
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
	add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.65, 0.78, 2.0)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0, 1.48, -0.18)
	add_child(cabin)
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
			add_child(wheel)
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
		add_child(lamp)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.45, 4.1)
	collision.shape = shape
	collision.position.y = 0.82
	add_child(collision)


func _refresh_vehicle_model() -> void:
	if is_instance_valid(_imported_model):
		return
	var model := GameZoneAssets.get_traffic_model(model_index)
	if model == null:
		return
	_imported_model = model
	_imported_model.name = "VinishOwnedVehicleModel"
	# Vinish low-poly cars face +Z; the player car drives along -Z.
	_imported_model.rotation.y = PI
	add_child(_imported_model)
	_collect_vehicle_wheels(_imported_model)
	for child in get_children():
		if child is MeshInstance3D:
			child.queue_free()

func _collect_vehicle_wheels(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D and str(child.name).to_lower().begins_with("wheel"):
			_wheel_nodes.append(child as Node3D)
		_collect_vehicle_wheels(child)


func _create_backfire_effect() -> void:
	var texture_path := "res://assets/vfx/exhaust_backfire_sheet_512.png"
	if not ResourceLoader.exists(texture_path):
		return
	var sheet := load(texture_path) as Texture2D
	if sheet == null:
		return
	var frames := SpriteFrames.new()
	frames.add_animation("backfire")
	frames.set_animation_speed("backfire", 30.0)
	frames.set_animation_loop("backfire", false)
	for frame_index in range(64):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(Vector2((frame_index % 8) * 64, int(frame_index / 8) * 64), Vector2(64, 64))
		frames.add_frame("backfire", atlas)
	_backfire_effect = AnimatedSprite3D.new()
	_backfire_effect.name = "VinishExhaustBackfire"
	_backfire_effect.sprite_frames = frames
	_backfire_effect.animation = "backfire"
	_backfire_effect.position = Vector3(0.0, 0.72, 2.12)
	_backfire_effect.scale = Vector3.ONE * 0.7
	_backfire_effect.visible = false
	_backfire_effect.animation_finished.connect(_on_backfire_finished)
	add_child(_backfire_effect)

func _play_backfire() -> void:
	if not is_instance_valid(_backfire_effect):
		return
	_backfire_effect.visible = true
	_backfire_effect.frame = 0
	_backfire_effect.play("backfire")

func _on_backfire_finished() -> void:
	if is_instance_valid(_backfire_effect):
		_backfire_effect.visible = false


func _create_engine_audio() -> void:
	var idle_path := "res://assets/audio/engine_idle_loop.ogg"
	var cruise_path := "res://assets/audio/engine_cruise_loop.ogg"
	if ResourceLoader.exists(idle_path):
		_engine_idle_stream = load(idle_path) as AudioStreamOggVorbis
	if ResourceLoader.exists(cruise_path):
		_engine_cruise_stream = load(cruise_path) as AudioStreamOggVorbis
	if _engine_idle_stream == null:
		return
	_engine_idle_stream.loop = true
	if is_instance_valid(_engine_cruise_stream):
		_engine_cruise_stream.loop = true
	_engine_audio = AudioStreamPlayer3D.new()
	_engine_audio.name = "VehicleEngineLoop"
	_engine_audio.stream = _engine_idle_stream
	_engine_audio.volume_db = -17.0
	_engine_audio.max_distance = 42.0
	add_child(_engine_audio)

func play_horn() -> void:
	_play_vehicle_sound("car_horn")

func _play_vehicle_sound(sound_id: String) -> void:
	var sound_path := "res://assets/audio/" + sound_id + ".ogg"
	if not ResourceLoader.exists(sound_path):
		return
	var stream := load(sound_path) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.name = "VehicleSound_" + sound_id
	player.stream = stream
	player.volume_db = -7.0
	player.max_distance = 48.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
