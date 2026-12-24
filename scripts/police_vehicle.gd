extends CharacterBody3D

@export var patrol_offset: int = 0
@export var pursuit_speed: float = 9.5
@export var catch_distance: float = 3.2

var patrol_points: Array[Vector3] = [Vector3(-60,0,-3), Vector3(60,0,-3), Vector3(60,0,60), Vector3(-60,0,60)]
var waypoint_index: int = 0
var red_light: OmniLight3D
var blue_light: OmniLight3D
var siren_timer: float = 0.0
var siren_phase: bool = false
var visual_root: Node3D
var police_model_id: String = "low-police"
var wheel_nodes: Array[Node3D] = []
var wheel_base_rotations: Array[Vector3] = []
var wheel_roll: float = 0.0

func _ready() -> void:
	waypoint_index = posmod(patrol_offset, patrol_points.size())
	visual_root = Node3D.new()
	visual_root.name = "PoliceVisual"
	visual_root.rotation.y = PI
	add_child(visual_root)
	_build_car()
	if VehicleAssets.has_vehicle_model(police_model_id):
		_load_police_model(police_model_id)
	else:
		VehicleAssets.model_ready.connect(_on_police_model_ready)
		VehicleAssets.request_vehicle_model(police_model_id)

func _physics_process(delta: float) -> void:
	if GameState.is_in_prison or not is_instance_valid(GameState.player):
		velocity = Vector3.ZERO
		return
	wheel_roll += velocity.length() * delta / 0.34
	for index in range(wheel_nodes.size()):
		var wheel := wheel_nodes[index]
		if is_instance_valid(wheel):
			var base_rotation: Vector3 = wheel_base_rotations[index]
			wheel.rotation = Vector3(wheel_roll * (1.0 if index % 2 == 0 else -1.0), base_rotation.y, base_rotation.z)
	var npc_target: Node3D = null
	var npc_distance: float = 999999.0
	for suspect in get_tree().get_nodes_in_group("npc_wanted"):
		if suspect is Node3D:
			var suspect_node := suspect as Node3D
			var suspect_distance: float = global_position.distance_to(suspect_node.global_position)
			if suspect_distance < npc_distance:
				npc_distance = suspect_distance
				npc_target = suspect_node
	var target_position: Vector3
	var move_speed: float
	var target_is_player: bool = false
	if GameState.wanted_level > 0 and GameState.police_response_timer <= 0.0:
		target_position = GameState.player.global_position
		move_speed = pursuit_speed + float(maxi(0, GameState.wanted_level - 1)) * 1.8
		target_is_player = true
	elif is_instance_valid(npc_target):
		target_position = npc_target.global_position
		move_speed = pursuit_speed
	else:
		target_position = patrol_points[waypoint_index]
		move_speed = 4.2
		if global_position.distance_to(target_position) < 4.0:
			waypoint_index = (waypoint_index + 1) % patrol_points.size()
			target_position = patrol_points[waypoint_index]
	var offset: Vector3 = target_position - global_position
	offset.y = 0.0
	if target_is_player and offset.length() <= catch_distance:
		GameState.arrest_player()
		velocity = Vector3.ZERO
		return
	if not target_is_player and is_instance_valid(npc_target) and offset.length() <= catch_distance:
		GameState.record_npc_arrest(npc_target)
		velocity = Vector3.ZERO
		return
	var direction: Vector3 = offset.normalized()
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 5.0 * delta)
	move_and_slide()
	siren_timer += delta
	if siren_timer >= 0.3:
		siren_timer = 0.0
		siren_phase = not siren_phase
		var active: bool = GameState.wanted_level > 0 and GameState.police_response_timer <= 0.0
		red_light.light_energy = 2.5 if active and siren_phase else 0.0
		blue_light.light_energy = 2.5 if active and not siren_phase else 0.0

func _build_car() -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.88,0.9,0.92)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.035,0.05,0.07)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.06,0.18,0.25)
	glass.metallic = 0.3
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.1,0.72,4.2)
	body.mesh = body_mesh
	body.material_override = white
	body.position.y = 0.78
	visual_root.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.7,0.8,2.0)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0,1.48,-0.15)
	visual_root.add_child(cabin)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(2.12,0.2,2.4)
	stripe.mesh = stripe_mesh
	stripe.material_override = dark
	stripe.position = Vector3(0,0.9,0.2)
	visual_root.add_child(stripe)
	red_light = OmniLight3D.new()
	red_light.light_color = Color(1,0.04,0.03)
	red_light.omni_range = 7
	red_light.position = Vector3(-0.3,2.1,-0.1)
	add_child(red_light)
	blue_light = OmniLight3D.new()
	blue_light.light_color = Color(0.04,0.2,1)
	blue_light.omni_range = 7
	blue_light.position = Vector3(0.3,2.1,-0.1)
	add_child(blue_light)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.1,1.5,4.2)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)

func _on_police_model_ready(model_id: String) -> void:
	if model_id == police_model_id and is_inside_tree():
		_load_police_model(model_id)

func _load_police_model(model_id: String) -> void:
	var model := VehicleAssets.get_vehicle_model(model_id)
	if model == null:
		return
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	model.name = "LowPolyPoliceModel"
	model.scale = Vector3.ONE * 0.92
	model.rotation.y = PI
	visual_root.rotation.y = 0.0
	visual_root.add_child(model)
	wheel_nodes.clear()
	wheel_base_rotations.clear()
	for wheel_name in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var wheel := model.find_child(wheel_name, true, false) as Node3D
		if is_instance_valid(wheel):
			wheel.rotation_order = Node3D.EULER_ORDER_YXZ
			wheel_nodes.append(wheel)
			wheel_base_rotations.append(wheel.rotation)
