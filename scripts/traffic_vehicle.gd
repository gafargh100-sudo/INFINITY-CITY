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
var visual_root: Node3D
var wheel_nodes: Array[Node3D] = []
var wheel_base_rotations: Array[Vector3] = []
var wheel_roll: float = 0.0
var traffic_model_id: String = ""

func _ready() -> void:
	waypoint_index = posmod(route_offset, route.size())
	visual_root = Node3D.new()
	visual_root.name = "TrafficVisual"
	visual_root.rotation.y = PI
	add_child(visual_root)
	_build_vehicle()
	traffic_model_id = ["low-sedan", "low-hatchback", "low-suv", "low-van"][posmod(route_offset, 4)]
	if VehicleAssets.has_vehicle_model(traffic_model_id):
		_load_traffic_model(traffic_model_id)
	else:
		VehicleAssets.model_ready.connect(_on_traffic_model_ready)
		VehicleAssets.request_vehicle_model(traffic_model_id)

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
	wheel_roll += cruise_speed * delta / 0.34
	for index in range(wheel_nodes.size()):
		var wheel := wheel_nodes[index]
		if is_instance_valid(wheel):
			var base_rotation: Vector3 = wheel_base_rotations[index]
			wheel.rotation = Vector3(wheel_roll * (1.0 if index % 2 == 0 else -1.0), base_rotation.y, base_rotation.z)
	move_and_slide()
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 4.0 * get_physics_process_delta_time())

func _build_vehicle() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = [Color(0.72,0.12,0.1),Color(0.12,0.3,0.65),Color(0.78,0.68,0.22),Color(0.16,0.17,0.19)][posmod(route_offset,4)]
	paint.metallic = 0.35
	paint.roughness = 0.32
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08,0.2,0.27)
	glass.metallic = 0.3
	glass.roughness = 0.2
	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.0,0.65,4.0)
	chassis.mesh = chassis_mesh
	chassis.material_override = paint
	chassis.position.y = 0.75
	visual_root.add_child(chassis)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.65,0.72,1.9)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0,1.38,-0.15)
	visual_root.add_child(cabin)
	for side in [-1.0,1.0]:
		for axle in [-1.25,1.25]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.38
			wheel_mesh.bottom_radius = 0.38
			wheel_mesh.height = 0.22
			wheel.mesh = wheel_mesh
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.025,0.025,0.03)
			wheel.material_override = rubber
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(side * 1.0,0.42,axle)
			visual_root.add_child(wheel)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0,1.5,4.0)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)

func _on_traffic_model_ready(model_id: String) -> void:
	if model_id == traffic_model_id and is_inside_tree():
		_load_traffic_model(model_id)

func _load_traffic_model(model_id: String) -> void:
	var model := VehicleAssets.get_vehicle_model(model_id)
	if model == null:
		return
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	model.name = "LowPolyTrafficModel"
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
