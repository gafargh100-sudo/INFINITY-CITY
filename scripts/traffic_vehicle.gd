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

func _ready() -> void:
	rng.randomize()
	horn_timer = rng.randf_range(12.0, 28.0)
	waypoint_index = posmod(route_offset, route.size())
	_build_vehicle()
	AudioManager.attach_vehicle_engine(self, -12.0)

func _physics_process(_delta: float) -> void:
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
	AudioManager.update_vehicle_engine(self, cruise_speed, true)
	horn_timer -= get_physics_process_delta_time()
	if horn_timer <= 0.0:
		horn_timer = rng.randf_range(18.0, 36.0)
		if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 22.0 and rng.randf() < 0.38:
			AudioManager.play_horn_at(self)
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 4.0 * get_physics_process_delta_time())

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
	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.0,0.65,4.0)
	chassis.mesh = chassis_mesh
	chassis.material_override = paint
	chassis.position.y = 0.75
	add_child(chassis)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.65,0.72,1.9)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0,1.38,-0.15)
	add_child(cabin)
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
			add_child(wheel)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0,1.5,4.0)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)
	VehicleVisuals.add_exterior_details(self, 2.0, 4.0)
