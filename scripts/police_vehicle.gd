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
var wheel_nodes: Array[Node3D] = []
var wheel_base_facing: Array[float] = []
var wheel_roll_signs: Array[float] = []
var wheel_front_flags: Array[bool] = []
var _steer_angle: float = 0.0
var loaded_asset_id := ""
var using_high_detail_model: bool = false

func _ready() -> void:
	waypoint_index = posmod(patrol_offset, patrol_points.size())
	VehicleAssets.assets_updated.connect(_on_vehicle_assets_updated)
	_build_car()
	AudioManager.attach_vehicle_engine(self, -11.0)
	AudioManager.attach_police_siren(self)

func _physics_process(delta: float) -> void:
	if GameState.is_in_prison or not is_instance_valid(GameState.player):
		velocity = Vector3.ZERO
		return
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
		var target_yaw := atan2(direction.x, direction.z)
		_steer_angle = clampf(wrapf(target_yaw - rotation.y, -PI, PI) * 0.8, -0.5, 0.5)
		rotation.y = lerp_angle(rotation.y, target_yaw, 5.0 * delta)
	move_and_slide()
	var player_near := is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 50.0
	if player_near and not using_high_detail_model and VehicleAssets.has_vehicle("executive_sedan"):
		_build_car_visuals()
	elif not player_near and using_high_detail_model:
		_build_car_visuals()
	_update_wheels(delta, move_speed)
	AudioManager.update_vehicle_engine(self, move_speed, true)
	var siren_active := GameState.wanted_level > 0 and GameState.police_response_timer <= 0.0
	AudioManager.set_police_siren(self, siren_active)
	siren_timer += delta
	if siren_timer >= 0.3:
		siren_timer = 0.0
		siren_phase = not siren_phase
		var active: bool = GameState.wanted_level > 0 and GameState.police_response_timer <= 0.0
		red_light.light_energy = 2.5 if active and siren_phase else 0.0
		blue_light.light_energy = 2.5 if active and not siren_phase else 0.0

func _build_car() -> void:
	visual_root = Node3D.new()
	visual_root.name = "PoliceVehicleVisual"
	add_child(visual_root)
	_build_car_visuals()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.15, 1.55, 4.6)
	collision.shape = shape
	collision.position.y = 0.78
	add_child(collision)
	red_light = OmniLight3D.new()
	red_light.light_color = Color(1,0.04,0.03)
	red_light.omni_range = 7
	red_light.position = Vector3(-0.28, 1.48, 0.0)
	add_child(red_light)
	blue_light = OmniLight3D.new()
	blue_light.light_color = Color(0.04,0.2,1)
	blue_light.omni_range = 7
	blue_light.position = Vector3(0.28, 1.48, 0.0)
	add_child(blue_light)

func _build_car_visuals() -> void:
	for child in visual_root.get_children():
		child.queue_free()
	wheel_nodes.clear()
	wheel_base_facing.clear()
	wheel_roll_signs.clear()
	wheel_front_flags.clear()
	loaded_asset_id = ""
	using_high_detail_model = false
	var white := Color(0.88, 0.9, 0.92)
	var player_near := is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 50.0
	var model := VehicleAssets.get_vehicle_model("executive_sedan") if player_near else null
	if is_instance_valid(model):
		model.name = "HighDetailPoliceCruiser"
		model.scale = Vector3.ONE * 0.85
		visual_root.add_child(model)
		VehicleAssets.apply_vehicle_paint(model, white)
		for wheel in VehicleAssets.collect_vehicle_wheels(model):
			wheel.rotation_order = Node3D.EULER_ORDER_YXZ
			wheel_nodes.append(wheel)
			wheel_base_facing.append(wheel.rotation.y)
			wheel_roll_signs.append(-1.0 if str(wheel.name).ends_with("_FR") or str(wheel.name).ends_with("_RR") else 1.0)
			wheel_front_flags.append(str(wheel.name).contains("_F"))
		loaded_asset_id = "executive_sedan"
		using_high_detail_model = true
	else:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = white
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.06, 0.18, 0.25)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.metallic = 0.3
		VehicleVisuals.add_vehicle_shell(visual_root, paint, glass, 2.1, 4.2, "sedan")
		VehicleVisuals.add_exterior_details(visual_root, 2.1, 4.2, true)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.025, 0.055, 0.12)
	dark.metallic = 0.28
	dark.roughness = 0.35
	for side in [-1.0, 1.0]:
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.055, 0.16, 1.9)
		stripe.mesh = stripe_mesh
		stripe.material_override = dark
		stripe.position = Vector3(side * 0.94, 0.98, 0.08)
		visual_root.add_child(stripe)
	var lightbar := MeshInstance3D.new()
	var lightbar_mesh := BoxMesh.new()
	lightbar_mesh.size = Vector3(0.94, 0.12, 0.22)
	lightbar.mesh = lightbar_mesh
	lightbar.material_override = dark
	lightbar.position = Vector3(0.0, 1.34, 0.0)
	visual_root.add_child(lightbar)
	for side in [-1.0, 1.0]:
		var lens := MeshInstance3D.new()
		var lens_mesh := BoxMesh.new()
		lens_mesh.size = Vector3(0.34, 0.14, 0.2)
		lens.mesh = lens_mesh
		var lens_material := StandardMaterial3D.new()
		lens_material.albedo_color = Color(1.0, 0.025, 0.02) if side < 0.0 else Color(0.025, 0.12, 1.0)
		lens_material.emission_enabled = true
		lens_material.emission = lens_material.albedo_color
		lens.material_override = lens_material
		lens.position = Vector3(side * 0.28, 1.36, 0.0)
		visual_root.add_child(lens)

func _update_wheels(delta: float, speed: float) -> void:
	if not wheel_nodes.is_empty():
		var roll_angle := speed * delta / 0.35
		for index in range(wheel_nodes.size()):
			var wheel := wheel_nodes[index]
			if not is_instance_valid(wheel):
				continue
			var steer := _steer_angle if wheel_front_flags[index] else 0.0
			wheel.rotation = Vector3(roll_angle * wheel_roll_signs[index], wheel_base_facing[index] + steer, 0.0)
		return
	for visual in visual_root.get_children():
		if str(visual.name).begins_with("FrontTyre_") or str(visual.name).begins_with("RearTyre_") or str(visual.name) == "AlloyWheel":
			visual.rotation.x += speed * delta / 0.40

func _on_vehicle_assets_updated() -> void:
	if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 50.0 and not using_high_detail_model and VehicleAssets.has_vehicle("executive_sedan"):
		_build_car_visuals()
