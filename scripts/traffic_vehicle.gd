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
	AudioManager.update_vehicle_engine(self, cruise_speed, true)
	for visual in get_children():
		if str(visual.name).begins_with("FrontTyre_") or str(visual.name).begins_with("RearTyre_") or str(visual.name) == "AlloyWheel":
			visual.rotation.x += cruise_speed * delta / 0.40
	horn_timer -= get_physics_process_delta_time()
	if horn_timer <= 0.0:
		horn_timer = rng.randf_range(18.0, 36.0)
		if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 22.0 and rng.randf() < 0.38:
			AudioManager.play_horn_at(self)
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 4.0 * delta)

func _build_vehicle() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = [Color(0.72,0.12,0.1),Color(0.12,0.3,0.65),Color(0.78,0.68,0.22),Color(0.16,0.17,0.19)][posmod(route_offset,4)]
	paint.metallic = 0.52
	paint.roughness = 0.25
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08,0.2,0.27)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.3
	glass.roughness = 0.2
	var body_style := ["sedan", "suv", "coupe", "micro"][posmod(route_offset, 4)]
	VehicleVisuals.add_vehicle_shell(self, paint, glass, 2.0, 4.0, body_style)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0,1.5,4.0)
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)
	VehicleVisuals.add_exterior_details(self, 2.0, 4.0, true)
