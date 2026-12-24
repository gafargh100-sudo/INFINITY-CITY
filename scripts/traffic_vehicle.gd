extends CharacterBody3D

@export var cruise_speed: float = 5.5
@export var route_offset: int = 0
@export var model_index: int = 0
@export var is_taxi: bool = false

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
var _procedural_root: Node3D
var _taxi_model: Node3D
var _wheel_nodes: Array[Node3D] = []

func _ready() -> void:
	waypoint_index = posmod(route_offset, route.size())
	_build_vehicle()
	GameZoneAssets.assets_updated.connect(_refresh_vehicle_model)
	_refresh_vehicle_model()
	_create_exhaust_effect()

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
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 4.0 * delta)
	for wheel in _wheel_nodes:
		if is_instance_valid(wheel):
			wheel.rotate_object_local(Vector3.RIGHT, cruise_speed * delta / 0.34)

func _create_exhaust_effect() -> void:
	var exhaust := GPUParticles3D.new()
	exhaust.name = "ExhaustPuffs"
	exhaust.amount = 8
	exhaust.lifetime = 1.4
	exhaust.explosiveness = 0.0
	exhaust.emitting = true
	var particle_material := ParticleProcessMaterial.new()
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(0.14, 0.08, 0.08)
	particle_material.direction = Vector3(0.0, 0.0, -1.0)
	particle_material.spread = 14.0
	particle_material.initial_velocity_min = 0.15
	particle_material.initial_velocity_max = 0.45
	particle_material.gravity = Vector3(0.0, 0.12, 0.0)
	particle_material.scale_min = 0.06
	particle_material.scale_max = 0.14
	particle_material.color = Color(0.72, 0.76, 0.8, 0.16)
	exhaust.process_material = particle_material
	var puff := SphereMesh.new()
	puff.radius = 0.065
	puff.height = 0.13
	var puff_material := StandardMaterial3D.new()
	puff_material.albedo_color = Color(0.72, 0.76, 0.8, 0.16)
	puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = puff_material
	exhaust.draw_pass_1 = puff
	exhaust.position = Vector3(0.0, 0.62, -2.0)
	add_child(exhaust)

func _build_vehicle() -> void:
	_procedural_root = Node3D.new()
	_procedural_root.name = "ProceduralFallback"
	add_child(_procedural_root)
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
	_procedural_root.add_child(chassis)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.65,0.72,1.9)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0,1.38,-0.15)
	_procedural_root.add_child(cabin)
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
			_procedural_root.add_child(wheel)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0,1.5,4.0)
	collision.shape = shape
	collision.position.y = 0.8
	_procedural_root.add_child(collision)

func _refresh_vehicle_model() -> void:
	if is_instance_valid(_taxi_model):
		return
	var model := GameZoneAssets.get_taxi_model(route_offset) if is_taxi else GameZoneAssets.get_traffic_model(model_index)
	if model == null:
		return
	_taxi_model = model
	_taxi_model.name = "VinishTaxiModel"
	_taxi_model.rotation.y = 0.0
	add_child(_taxi_model)
	_collect_wheels(_taxi_model)
	if is_instance_valid(_procedural_root):
		_procedural_root.queue_free()
		_procedural_root = null

func _collect_wheels(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D and str(child.name).to_lower().begins_with("wheel"):
			_wheel_nodes.append(child as Node3D)
		_collect_wheels(child)
