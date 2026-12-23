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

func _ready() -> void:
	waypoint_index = posmod(patrol_offset, patrol_points.size())
	_build_car()

func _physics_process(delta: float) -> void:
	for suspect in get_tree().get_nodes_in_group("npc_wanted"):
		if is_instance_valid(suspect) and global_position.distance_to(suspect.global_position) < 3.0:
			GameState.record_npc_arrest(suspect)
	if GameState.is_in_prison or not is_instance_valid(GameState.player):
		velocity = Vector3.ZERO
		return
	var npc_target: Node3D
	var npc_distance := 999999.0
	for suspect in get_tree().get_nodes_in_group("npc_wanted"):
		if is_instance_valid(suspect):
			var suspect_distance := global_position.distance_to(suspect.global_position)
			if suspect_distance < npc_distance:
				npc_distance = suspect_distance
				npc_target = suspect
	if GameState.wanted_level > 0 and GameState.police_response_timer <= 0.0:
		var offset := GameState.player.global_position - global_position
		offset.y = 0.0
		if offset.length() <= catch_distance:
			GameState.arrest_player()
			velocity = Vector3.ZERO
			return
		var direction := offset.normalized()
		velocity.x = direction.x * pursuit_speed
		velocity.z = direction.z * pursuit_speed
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 5.0 * delta)
	elif is_instance_valid(npc_target):
		var offset := npc_target.global_position - global_position
		offset.y = 0.0
		if offset.length() <= catch_distance:
			GameState.record_npc_arrest(npc_target)
			velocity = Vector3.ZERO
			return
		var direction := offset.normalized()
		velocity.x = direction.x * pursuit_speed
		velocity.z = direction.z * pursuit_speed
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 5.0 * delta)
	else:
		var offset := patrol_points[waypoint_index] - global_position
		offset.y = 0.0
		if offset.length() < 4.0:
			waypoint_index = (waypoint_index + 1) % patrol_points.size()
			offset = patrol_points[waypoint_index] - global_position
			offset.y = 0.0
		var direction := offset.normalized()
		velocity.x = direction.x * 4.2
		velocity.z = direction.z * 4.2
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 3.0 * delta)
	move_and_slide()
	siren_timer += delta
	if siren_timer >= 0.3:
		siren_timer = 0.0
		siren_phase = not siren_phase
		var active := GameState.wanted_level > 0 and GameState.police_response_timer <= 0.0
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
	add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.7,0.8,2.0)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0,1.48,-0.15)
	add_child(cabin)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(2.12,0.2,2.4)
	stripe.mesh = stripe_mesh
	stripe.material_override = dark
	stripe.position = Vector3(0,0.9,0.2)
	add_child(stripe)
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
