extends CharacterBody3D

@export var patrol_offset: int = 0
@export var pursuit_speed: float = 9.5
@export var catch_distance: float = 3.2

var patrol_points: Array[Vector3] = [Vector3(-61.8,0,-2.5), Vector3(-61.8,0,61.8), Vector3(61.8,0,61.8), Vector3(61.8,0,-2.5)]
var waypoint_index: int = 0
var red_light: OmniLight3D
var blue_light: OmniLight3D
var siren_timer: float = 0.0
var siren_phase: bool = false
var visual_root: Node3D
var beacon_pivot: Node3D
var _using_imported_vehicle := false

func _ready() -> void:
	waypoint_index = posmod(patrol_offset, patrol_points.size())
	_build_car()
	RoadTraffic.register(self, 2.25)
	VehicleAssets.asset_ready.connect(_on_vehicle_asset_ready)
	VehicleAssets.request_vehicle("police")
	GameZoneAssets.assets_updated.connect(_apply_shared_style)
	call_deferred("_apply_shared_style")
	AudioManager.attach_vehicle_engine(self, -11.0)
	AudioManager.attach_police_siren(self)

func _physics_process(delta: float) -> void:
	if GameState.is_in_prison or not is_instance_valid(GameState.player):
		velocity = Vector3.ZERO
		AudioManager.set_police_siren(self, false)
		if is_instance_valid(red_light):
			red_light.light_energy = 0.0
		if is_instance_valid(blue_light):
			blue_light.light_energy = 0.0
		return
	var npc_target: Node3D = null
	var npc_distance: float = 999999.0
	for suspect in get_tree().get_nodes_in_group("npc_wanted"):
		# Only someone nearby: a patrol does not cut across the whole map.
		if suspect is Node3D and global_position.distance_to((suspect as Node3D).global_position) < 45.0:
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
		target_position = _patrol_target(delta)
		move_speed = 4.2
	if target_is_player or is_instance_valid(npc_target):
		_road = PackedVector2Array()  # Plan the way back afresh afterwards.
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
	# Patrols queue like everyone else; a pursuit does not.
	if not target_is_player and not is_instance_valid(npc_target):
		move_speed *= maxf(0.15, RoadTraffic.speed_factor(self, direction))
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 5.0 * delta)
	move_and_slide()
	AudioManager.update_vehicle_engine(self, move_speed, true)
	var siren_active := GameState.wanted_level > 0 and GameState.police_response_timer <= 0.0
	AudioManager.set_police_siren(self, siren_active)
	if _using_imported_vehicle:
		VehicleAssets.update_wheel_motion(visual_root, move_speed, 5.5)
		if siren_active and is_instance_valid(beacon_pivot):
			beacon_pivot.rotation.y += delta * 5.5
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
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.3
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisualRoot"
	add_child(visual_root)
	VehicleVisuals.add_vehicle_shell(visual_root, white, glass, 2.1, 4.2, "sedan")
	var stripe := MeshInstance3D.new()
	var stripe_mesh := Shapes.box(Vector3(2.12,0.2,2.4))
	stripe.mesh = stripe_mesh
	stripe.material_override = dark
	stripe.position = Vector3(0,0.9,0.2)
	visual_root.add_child(stripe)
	red_light = OmniLight3D.new()
	red_light.light_color = Color(1,0.04,0.03)
	red_light.omni_range = 7
	red_light.position = Vector3(-0.3,1.92,-0.1)
	add_child(red_light)
	blue_light = OmniLight3D.new()
	blue_light.light_color = Color(0.04,0.2,1)
	blue_light.omni_range = 7
	blue_light.position = Vector3(0.3,1.92,-0.1)
	add_child(blue_light)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.05,1.8,5.1)
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	VehicleVisuals.add_exterior_details(visual_root, 2.1, 4.2, true)
	SceneryBatcher.bake_body.bind(visual_root).call_deferred()


var _using_shared_style := false


func _apply_shared_style() -> void:
	if _using_shared_style or not VehicleStyle.apply(visual_root, "police-car-01"):
		return
	_using_shared_style = true
	_using_imported_vehicle = true
	beacon_pivot = null


func _on_vehicle_asset_ready(asset_id: String) -> void:
	if asset_id != "police" or _using_imported_vehicle or not is_instance_valid(visual_root):
		return
	var model := VehicleAssets.instantiate_vehicle(asset_id)
	if model == null:
		return
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	model.name = "ImportedPoliceVehicle"
	visual_root.add_child(model)
	beacon_pivot = model.find_child("beacon", true, false) as Node3D
	_using_imported_vehicle = true


var _road := PackedVector2Array()
var _road_index := 0
var _stuck := 0.0
var _stuck_at := Vector3.ZERO


# Patrols go by road, in the right-hand lane, from one corner of the beat to the next.
func _patrol_target(delta: float) -> Vector3:
	var here := Vector2(global_position.x, global_position.z)
	if _road_index >= _road.size():
		var goal := patrol_points[waypoint_index]
		if here.distance_to(Vector2(goal.x, goal.z)) < 6.0:
			waypoint_index = (waypoint_index + 1) % patrol_points.size()
			goal = patrol_points[waypoint_index]
		_road = RoadTraffic.keep_right(RoadRouter.drive(here, Vector2(goal.x, goal.z)))
		_road.append(Vector2(goal.x, goal.z))
		_road_index = 1
	var point := _road[_road_index]
	if here.distance_to(point) < 1.0:
		_road_index += 1
	# Wedged somewhere and nobody close enough to see: back onto the road.
	_stuck += delta
	if _stuck >= 5.0:
		if global_position.distance_to(_stuck_at) < 2.0 and is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) > 40.0:
			global_position = Vector3(point.x, global_position.y, point.y)
		_stuck = 0.0
		_stuck_at = global_position
	return Vector3(point.x, 0.0, point.y)

