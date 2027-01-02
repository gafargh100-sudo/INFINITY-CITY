extends CharacterBody3D

@export var max_speed: float = 22.0
@export var acceleration: float = 8.0
@export var braking: float = 16.0
@export var steering_rate: float = 1.25

var vehicle_id: String = ""
var display_name: String = "Owned Car"
var driver: CharacterBody3D
var city_root: Node3D
var parked: bool = true
var locked: bool = true
var current_speed: float = 0.0
# Set when EXIT is pressed on the move: the car brakes itself, then you get out.
var exit_requested: bool = false
var paint_color := Color(0.12, 0.32, 0.62)
var vehicle_marker: Label3D
var visual_root: Node3D
var vehicle_collision_shape: CollisionShape3D
var _last_steer: float = 0.0
var _vehicle_asset_id := "saloon"
var _using_imported_vehicle := false
var impact_cooldowns: Dictionary = {}
var vehicle_condition: float = 100.0
var collision_damage_cooldown: float = 0.0
var damage_mark_count: int = 0
var damage_records: Array[Dictionary] = []
var front_lamp_damaged: bool = false
var rear_lamp_damaged: bool = false

func _ready() -> void:
	var handling := VehicleStyle.handling_of(vehicle_id)
	max_speed = handling[0]
	acceleration = handling[1]
	braking = handling[2]
	steering_rate = handling[3]
	_build_vehicle()
	_restore_vehicle_damage_profile()
	add_to_group("owned_player_vehicle")
	collision_mask |= BuildingBlocks.LAYER
	_vehicle_asset_id = _select_vehicle_asset()
	VehicleAssets.asset_ready.connect(_on_vehicle_asset_ready)
	VehicleAssets.request_vehicle(_vehicle_asset_id)
	GameZoneAssets.assets_updated.connect(_apply_shared_style)
	call_deferred("_apply_shared_style")

func _physics_process(delta: float) -> void:
	collision_damage_cooldown = maxf(0.0, collision_damage_cooldown - delta)
	if not is_instance_valid(driver):
		current_speed = move_toward(current_speed, 0.0, braking * delta)
		if _using_imported_vehicle and is_instance_valid(visual_root):
			VehicleAssets.update_wheel_motion(visual_root, 0.0)
		AudioManager.update_vehicle_engine(self, current_speed, false)
		return
	if StoryCinematicDirector.is_playing():
		current_speed = move_toward(current_speed, 0.0, braking * delta)
		velocity.x = move_toward(velocity.x, 0.0, braking * delta)
		velocity.z = move_toward(velocity.z, 0.0, braking * delta)
		move_and_slide()
		AudioManager.update_vehicle_engine(self, current_speed, true)
		return
	# Driving controls are deliberately separated: left/right steers,
	# BRAKE slows the car and only selects reverse once the car has stopped.
	var steer := Input.get_axis("move_left", "move_right")
	var joystick := get_tree().get_first_node_in_group("mobile_movement_joystick")
	if is_instance_valid(joystick) and joystick.has_method("get_move_vector"):
		var analog: Vector2 = joystick.get_move_vector()
		# Small thumb movements steer gently for parking; the edge is full lock.
		steer = clampf(steer + signf(analog.x) * pow(absf(analog.x), 1.5), -1.0, 1.0)
	var gas := Input.get_action_strength("move_forward")
	var brake := Input.get_action_strength("move_back")
	if exit_requested:
		# A fresh press of GAS changes your mind.
		if Input.is_action_just_pressed("move_forward"):
			exit_requested = false
		elif absf(current_speed) <= 0.8:
			exit_vehicle()
			return
		else:
			gas = 0.0
			brake = 0.0
			current_speed = move_toward(current_speed, 0.0, braking * (1.6 + _boost_ratio() * 0.6) * delta)
	if gas > 0.05 and brake <= 0.05:
		var forward_ratio := clampf(current_speed / maxf(max_speed, 0.1), 0.0, 1.0)
		var engine_pull := lerpf(1.0, 0.48, forward_ratio)
		var condition_ratio := clampf(vehicle_condition / 100.0, 0.0, 1.0)
		var damaged_max_speed := max_speed * lerpf(0.52, 1.0, condition_ratio)
		if WorldData.on_highway(Vector2(global_position.x, global_position.z)):
			damaged_max_speed *= WorldData.HIGHWAY_BOOST
		current_speed = move_toward(current_speed, damaged_max_speed, acceleration * lerpf(0.48, 1.0, condition_ratio) * gas * engine_pull * delta)
	elif brake > 0.05:
		if current_speed > 0.45 or current_speed < -0.45:
			# Brakes are sized for the speed, so a fast car can still stop.
			current_speed = move_toward(current_speed, 0.0, braking * brake * (1.0 + _boost_ratio() * 0.5) * delta)
		else:
			# Reverse is deliberately slower than forward travel and engages only
			# after the car has nearly stopped, like a simple automatic gearbox.
			var reverse_condition_ratio := clampf(vehicle_condition / 100.0, 0.0, 1.0)
			current_speed = move_toward(current_speed, -max_speed * lerpf(0.20, 0.32, reverse_condition_ratio), acceleration * 0.42 * reverse_condition_ratio * brake * delta)
	else:
		var rolling_resistance := 1.35 + absf(current_speed) * 0.075
		current_speed = move_toward(current_speed, 0.0, rolling_resistance * delta)
	var speed_ratio := clampf(absf(current_speed) / maxf(max_speed, 0.1), 0.0, 1.0)
	# Steering is deliberately quick for parking, then progressively heavier
	# at speed. Reverse steering follows the direction of travel.
	var steering_response := lerpf(1.38, 0.48, speed_ratio) - _boost_ratio() * 0.12
	if absf(current_speed) > 0.18:
		var steering_damage := (1.0 - clampf(vehicle_condition / 100.0, 0.0, 1.0)) * 0.18
		rotation.y -= steer * (1.0 + steering_damage) * steering_rate * steering_response * delta * signf(current_speed)
	_last_steer = steer
	# Preserve a little lateral momentum so turns feel like a car with weight,
	# while tyre grip steadily pulls the vehicle back toward its heading.
	var forward := global_transform.basis.z
	var desired_planar_velocity := forward * current_speed
	var planar_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var tyre_grip := lerpf(8.5, 4.2, speed_ratio)
	planar_velocity = planar_velocity.lerp(desired_planar_velocity, 1.0 - exp(-tyre_grip * delta))
	velocity.x = planar_velocity.x
	velocity.z = planar_velocity.z
	velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	move_and_slide()
	if is_on_wall() and absf(current_speed) > 0.5:
		var impact_speed := absf(current_speed)
		var impact := get_last_slide_collision()
		if impact != null:
			_apply_collision_damage(impact, impact_speed)
			var impact_normal := impact.get_normal()
			current_speed *= 0.28
			var planar_after_impact := Vector3(velocity.x, 0.0, velocity.z).slide(impact_normal)
			velocity.x = planar_after_impact.x
			velocity.z = planar_after_impact.z
	_process_pedestrian_impacts(delta)
	AudioManager.update_vehicle_engine(self, current_speed, true)
	if is_instance_valid(visual_root):
		# Subtle body roll and pitch communicate weight transfer without making
		# the camera or low-poly fallback model wobble excessively.
		visual_root.rotation.z = lerpf(visual_root.rotation.z, -_last_steer * speed_ratio * 0.075, minf(1.0, delta * 4.5))
		var longitudinal_load := -gas * 0.035 + brake * 0.045
		visual_root.rotation.x = lerpf(visual_root.rotation.x, longitudinal_load, minf(1.0, delta * 3.8))
		if _using_imported_vehicle:
			VehicleAssets.update_wheel_motion(visual_root, current_speed, 5.5)
			var front_left := visual_root.find_child("wheel-front-left", true, false) as Node3D
			var front_right := visual_root.find_child("wheel-front-right", true, false) as Node3D
			if is_instance_valid(front_left):
				front_left.rotation.y = -_last_steer * 0.34
			if is_instance_valid(front_right):
				front_right.rotation.y = -_last_steer * 0.34
		else:
			for visual in visual_root.get_children():
				if visual.name == "AlloyWheel" or str(visual.name).begins_with("FrontTyre_") or str(visual.name).begins_with("RearTyre_"):
					visual.rotation.x += current_speed * delta / 0.43
				if str(visual.name).begins_with("FrontTyre_"):
					visual.rotation.y = -_last_steer * 0.34
	if is_instance_valid(driver):
		var camera := driver.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if is_instance_valid(camera) and float(driver.get("cinematic_time_remaining")) <= 0.0:
			camera.fov = lerpf(camera.fov, 72.0 + speed_ratio * 12.0 + _boost_ratio() * 6.0, minf(1.0, delta * 2.5))
			var spring := camera.get_parent() as SpringArm3D
			if is_instance_valid(spring):
				# The camera drops back as the car gathers speed, to show more road.
				spring.spring_length = lerpf(spring.spring_length, 6.6 + speed_ratio * 0.8 + _boost_ratio() * 1.2, minf(1.0, delta * 2.0))
		var steering_wheel := visual_root.get_node_or_null("SteeringWheel") as Node3D
		if not is_instance_valid(steering_wheel):
			steering_wheel = visual_root.find_child("steering", true, false) as Node3D
		if is_instance_valid(steering_wheel):
			steering_wheel.rotation.z = _last_steer * 0.52


## 0 up to the normal top speed, 1 flat out on the highway.
func _boost_ratio() -> float:
	return clampf((absf(current_speed) - max_speed) / (max_speed * (WorldData.HIGHWAY_BOOST - 1.0)), 0.0, 1.0)


func _apply_collision_damage(collision: KinematicCollision3D, impact_speed: float) -> void:
	if impact_speed < 5.0 or collision_damage_cooldown > 0.0:
		return
	collision_damage_cooldown = 0.85
	var damage := clampf((impact_speed - 4.0) * 2.4, 4.0, 32.0)
	vehicle_condition = maxf(0.0, vehicle_condition - damage)
	if not is_instance_valid(visual_root) or damage_records.size() >= 8:
		_save_vehicle_damage_profile()
		return
	var local_hit := visual_root.to_local(collision.get_position())
	var local_normal := (visual_root.global_transform.basis.inverse() * collision.get_normal()).normalized()
	local_hit.y = clampf(local_hit.y, 0.48, 1.45)
	_add_collision_visual(local_hit, local_normal, damage, damage_mark_count)
	damage_records.append({"position": local_hit, "normal": local_normal, "damage": damage})
	_deform_vehicle_panels(collision.get_position(), collision.get_normal(), damage)
	damage_mark_count += 1
	if local_hit.z > 0.7 and impact_speed > 10.0:
		front_lamp_damaged = true
	elif local_hit.z < -0.7 and impact_speed > 10.0:
		rear_lamp_damaged = true
	_apply_lamp_damage()
	_save_vehicle_damage_profile()
	GameState.set_notice("%s damaged in the collision. Vehicle condition: %d%%." % [display_name, roundi(vehicle_condition)])


func _add_collision_visual(local_hit: Vector3, local_normal: Vector3, damage: float, index: int) -> void:
	if not is_instance_valid(visual_root):
		return
	var mark := MeshInstance3D.new()
	mark.name = "CollisionDamageMark_%02d" % index
	var mark_mesh := Shapes.box(Vector3(0.24 + damage * 0.004, 0.075 + damage * 0.001, 0.025))
	mark.mesh = mark_mesh
	var scrape_material := StandardMaterial3D.new()
	scrape_material.albedo_color = Color(0.12, 0.13, 0.14)
	scrape_material.roughness = 0.94
	mark.material_override = scrape_material
	mark.position = local_hit + local_normal * 0.025
	mark.rotation.y = PI * 0.5 if absf(local_normal.x) > absf(local_normal.z) else 0.0
	visual_root.add_child(mark)


func _restore_vehicle_damage_profile() -> void:
	if vehicle_id.is_empty() or not is_instance_valid(visual_root):
		return
	var saved: Dictionary = GameState.get_vehicle_damage_profile(vehicle_id)
	if saved.is_empty():
		return
	vehicle_condition = clampf(float(saved.get("condition", 100.0)), 0.0, 100.0)
	front_lamp_damaged = bool(saved.get("front_lamp_damaged", false))
	rear_lamp_damaged = bool(saved.get("rear_lamp_damaged", false))
	var impacts: Array = saved.get("impacts", [])
	damage_records.clear()
	damage_mark_count = 0
	for impact in impacts:
		if not impact is Dictionary:
			continue
		var local_hit: Vector3 = impact.get("position", Vector3.ZERO)
		var local_normal: Vector3 = impact.get("normal", Vector3.UP)
		var impact_damage := clampf(float(impact.get("damage", 8.0)), 1.0, 32.0)
		damage_records.append({"position": local_hit, "normal": local_normal, "damage": impact_damage})
		_add_collision_visual(local_hit, local_normal, impact_damage, damage_mark_count)
		var world_hit := visual_root.to_global(local_hit)
		var world_normal := (visual_root.global_transform.basis * local_normal).normalized()
		_deform_vehicle_panels(world_hit, world_normal, impact_damage)
		damage_mark_count += 1
	_apply_lamp_damage()


func _apply_lamp_damage() -> void:
	if not is_instance_valid(visual_root):
		return
	if front_lamp_damaged:
		var front_lamp := visual_root.find_child("Headlamp", true, false) as Node3D
		if is_instance_valid(front_lamp):
			front_lamp.visible = false
	if rear_lamp_damaged:
		var rear_lamp := visual_root.find_child("TailLamp", true, false) as Node3D
		if is_instance_valid(rear_lamp):
			rear_lamp.visible = false


func _save_vehicle_damage_profile() -> void:
	GameState.set_vehicle_damage_profile(vehicle_id, {
		"condition": vehicle_condition,
		"impacts": damage_records.duplicate(true),
		"front_lamp_damaged": front_lamp_damaged,
		"rear_lamp_damaged": rear_lamp_damaged
	})


# Tints whatever body the car is wearing; dark tyres stay dark.
func apply_saved_paint() -> void:
	var wanted := str(GameState.vehicle_paint.get(vehicle_id, ""))
	if wanted.is_empty() or not is_instance_valid(visual_root):
		return
	var tint := Color.WHITE
	for entry in GasStation.COLOURS:
		if str(entry[0]) == wanted:
			tint = entry[1]
	if not _using_imported_vehicle:
		if is_instance_valid(_body_paint):
			_body_paint.albedo_color = tint
		return
	for item in visual_root.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		if part.mesh == null or part.material_override != null or str(part.name).begins_with("Collision"):
			continue
		for surface in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(surface)
			if source is BaseMaterial3D:
				var painted := source.duplicate() as BaseMaterial3D
				painted.albedo_color = tint
				part.set_surface_override_material(surface, painted)


func repair_vehicle() -> void:
	vehicle_condition = 100.0
	damage_mark_count = 0
	damage_records.clear()
	front_lamp_damaged = false
	rear_lamp_damaged = false
	if is_instance_valid(visual_root):
		_restore_original_vehicle_meshes(visual_root)
		_remove_vehicle_damage_visuals(visual_root)
	_apply_lamp_damage()
	GameState.clear_vehicle_damage_profile(vehicle_id)
	GameState.set_notice("%s has been repaired. Vehicle condition restored to 100%%." % display_name)


func _restore_original_vehicle_meshes(node: Node) -> void:
	if node is MeshInstance3D and node.has_meta("undamaged_mesh"):
		(node as MeshInstance3D).mesh = node.get_meta("undamaged_mesh")
	for child in node.get_children():
		_restore_original_vehicle_meshes(child)

func _remove_vehicle_damage_visuals(node: Node) -> void:
	for child in node.get_children():
		var child_name := str(child.name)
		if child_name.begins_with("CollisionDamageMark_") or child_name.begins_with("CollisionDent_"):
			child.queue_free()
		else:
			_remove_vehicle_damage_visuals(child)


func _deform_vehicle_panels(world_hit: Vector3, world_normal: Vector3, damage: float) -> void:
	if not is_instance_valid(visual_root):
		return
	var radius := 0.52 + damage * 0.009
	var depth := 0.018 + damage * 0.0018
	var panel_names := ["body", "panel", "door", "hood", "bonnet", "bumper", "fender", "quarter", "boot", "trunk"]
	var meshes: Array[Node] = []
	_collect_deformable_meshes(visual_root, meshes, panel_names)
	var deformed_any := false
	for node in meshes:
		var panel := node as MeshInstance3D
		if not is_instance_valid(panel) or not (panel.mesh is ArrayMesh) or (panel.mesh as ArrayMesh).get_blend_shape_count() > 0:
			continue
		var source := panel.mesh as ArrayMesh
		var rebuilt := ArrayMesh.new()
		var panel_hit := panel.to_local(world_hit)
		var panel_normal := (panel.global_transform.basis.inverse() * world_normal).normalized()
		var changed := false
		for surface_index in range(source.get_surface_count()):
			var arrays := source.surface_get_arrays(surface_index)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				rebuilt.add_surface_from_arrays(source.surface_get_primitive_type(surface_index), arrays)
				continue
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if vertices.is_empty():
				rebuilt.add_surface_from_arrays(source.surface_get_primitive_type(surface_index), arrays)
				continue
			var surface_changed := false
			for vertex_index in range(vertices.size()):
				var distance := vertices[vertex_index].distance_to(panel_hit)
				if distance < radius:
					var falloff := 1.0 - distance / radius
					vertices[vertex_index] -= panel_normal * depth * falloff * falloff
					surface_changed = true
			if surface_changed:
				arrays[Mesh.ARRAY_VERTEX] = vertices
				changed = true
			rebuilt.add_surface_from_arrays(source.surface_get_primitive_type(surface_index), arrays)
			var material := source.surface_get_material(surface_index)
			if material != null:
				rebuilt.surface_set_material(surface_index, material)
		if changed:
			if not panel.has_meta("undamaged_mesh"):
				panel.set_meta("undamaged_mesh", source)
			panel.mesh = rebuilt
			deformed_any = true
	if not deformed_any and damage_mark_count < 8:
		# Imported models often use BoxMesh or compressed mesh formats. A dark,
		# shallow panel depression keeps collision damage visible on those assets.
		var dent := MeshInstance3D.new()
		dent.name = "CollisionDent_%02d" % damage_mark_count
		var dent_mesh := SphereMesh.new()
		dent_mesh.radius = radius * 0.48
		dent_mesh.height = depth * 1.8
		dent.mesh = dent_mesh
		var dent_material := StandardMaterial3D.new()
		dent_material.albedo_color = paint_color.darkened(0.42)
		dent_material.roughness = 0.88
		dent.material_override = dent_material
		dent.position = visual_root.to_local(world_hit) + visual_root.global_transform.basis.inverse() * world_normal * 0.012
		dent.look_at(dent.global_position + world_normal, Vector3.UP)
		visual_root.add_child(dent)

func _collect_deformable_meshes(node: Node, output: Array[Node], panel_names: Array) -> void:
	if node is MeshInstance3D:
		var lower_name := str(node.name).to_lower()
		var excluded := lower_name.contains("wheel") or lower_name.contains("tyre") or lower_name.contains("tire") or lower_name.contains("glass") or lower_name.contains("window") or lower_name.contains("lamp") or lower_name.contains("light")
		var matches_panel := false
		for panel_name in panel_names:
			if lower_name.contains(str(panel_name)):
				matches_panel = true
				break
		if not excluded and (matches_panel or node.get_parent() == visual_root):
			output.append(node)
	for child in node.get_children():
		_collect_deformable_meshes(child, output, panel_names)

func _process_pedestrian_impacts(delta: float) -> void:
	for key in impact_cooldowns.keys():
		impact_cooldowns[key] = maxf(0.0, float(impact_cooldowns[key]) - delta)
	for collision_index in range(get_slide_collision_count()):
		var collision := get_slide_collision(collision_index)
		var pedestrian := collision.get_collider() as Node3D
		if not is_instance_valid(pedestrian) or not pedestrian.is_in_group("talkable_npcs"):
			continue
		var instance_key := str(pedestrian.get_instance_id())
		if float(impact_cooldowns.get(instance_key, 0.0)) > 0.0:
			continue
		if pedestrian.has_method("take_vehicle_hit"):
			pedestrian.call("take_vehicle_hit", absf(current_speed), self)
			impact_cooldowns[instance_key] = 1.0

func enter_vehicle(player: CharacterBody3D, world: Node3D) -> bool:
	if not is_instance_valid(player) or player.global_position.distance_to(global_position) > 4.5:
		GameState.set_notice("Move closer to the driver's door to enter your car.")
		return false
	if locked:
		GameState.set_notice("Your car is locked. Unlock it on your phone first.")
		return false
	if is_instance_valid(driver):
		return false
	driver = player
	city_root = world
	exit_requested = false
	AudioManager.play_door()
	_play_vehicle_clip("door-open")
	get_tree().create_timer(0.85).timeout.connect(Callable(self, "_play_vehicle_clip").bind("door-close"), CONNECT_ONE_SHOT)
	AudioManager.update_vehicle_engine(self, 0.0, true)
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
	player.position = Vector3(0.42, 0.42, -0.45) if _using_imported_vehicle else Vector3(-0.45, 0.42, -0.45)
	player.rotation = Vector3.ZERO
	var player_visual := player.get_node_or_null("HumanVisual") as Node3D
	if player_visual:
		player_visual.visible = false
	if player.has_method("set_vehicle_camera_mode"):
		player.call("set_vehicle_camera_mode", true)
	if player.has_method("set_vehicle_mode"):
		player.set_vehicle_mode(true)
	GameState.set_notice("Driving %s. LEFT JOYSTICK = STEER • GAS = ACCELERATE • BRAKE = SLOW / REVERSE AFTER STOP. Stop before exiting." % display_name)
	return true

func exit_vehicle() -> void:
	if not is_instance_valid(driver):
		return
	if absf(current_speed) > 0.8:
		exit_requested = true
		GameState.set_notice("Stopping to let you out...")
		return
	exit_requested = false
	if not is_instance_valid(city_root):
		city_root = get_parent() as Node3D
	if not is_instance_valid(city_root):
		GameState.set_notice("Vehicle exit is temporarily unavailable. Please try again.")
		return
	var player := driver
	driver = null
	var camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if player.has_method("set_vehicle_camera_mode"):
		player.call("set_vehicle_camera_mode", false)
	if is_instance_valid(camera):
		camera.fov = 70.0
	AudioManager.play_door()
	_play_vehicle_clip("door-open")
	get_tree().create_timer(0.85).timeout.connect(Callable(self, "_play_vehicle_clip").bind("door-close"), CONNECT_ONE_SHOT)
	var exit_position := global_position - global_transform.basis.x * 1.45
	player.reparent(city_root, true)
	player.global_position = exit_position
	# The body stays world-aligned; only the camera takes the car's heading.
	player.rotation = Vector3.ZERO
	player.set("look_rotation", Vector3(-0.12, wrapf(rotation.y + PI, -PI, PI), 0.0))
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
	velocity = Vector3.ZERO
	AudioManager.update_vehicle_engine(self, 0.0, false)
	parked = true
	# The car locks itself behind you, so it cannot be stolen.
	locked = true
	GameState.car_is_parked = true
	GameState.car_is_locked = true
	GameState.car_theft_timer = 0.0
	GameState.save_game()
	GameState.set_notice("You parked %s. It locked itself; DRIVE unlocks it." % display_name)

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
	_body_paint = paint
	paint.metallic = 0.42
	paint.roughness = 0.26
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.12, 0.17)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.3
	glass.roughness = 0.16
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.018, 0.02, 0.025)
	visual_root = Node3D.new()
	visual_root.name = "VehicleVisualRoot"
	add_child(visual_root)
	var style := "sedan"
	if vehicle_id in ["premium_suv", "offroad_4x4", "luxury_suv"]:
		style = "suv" if vehicle_id != "offroad_4x4" else "offroad"
	elif vehicle_id in ["sport_coupe", "performance_coupe", "grand_tourer", "hypercar", "ultra_luxury_gt"]:
		style = "coupe"
	elif vehicle_id == "delivery_van":
		style = "van"
	elif vehicle_id == "city_micro":
		style = "micro"
	var body_width := 2.05
	var body_length := 4.25
	match style:
		"micro":
			body_width = 1.78
			body_length = 3.35
		"suv", "offroad":
			body_width = 2.22
			body_length = 4.62
		"van":
			body_width = 2.18
			body_length = 4.72
		"coupe":
			body_width = 1.96
			body_length = 4.48
	VehicleVisuals.add_vehicle_shell(visual_root, paint, glass, body_width, body_length, style)
	for side in [-1.0, 1.0]:
		for axle in [-body_length * 0.32, body_length * 0.32]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.4
			wheel_mesh.bottom_radius = 0.4
			wheel_mesh.height = 0.24
			wheel.name = ("FrontTyre_" if axle > 0.0 else "RearTyre_") + ("Left" if side < 0.0 else "Right")
			wheel.mesh = wheel_mesh
			wheel.material_override = rubber
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(side * body_width * 0.51, 0.43, axle)
			visual_root.add_child(wheel)
	var lights := StandardMaterial3D.new()
	lights.albedo_color = Color(0.95, 0.92, 0.72)
	lights.emission_enabled = true
	lights.emission = Color(0.55, 0.48, 0.28)
	for side in [-body_width * 0.33, body_width * 0.33]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := Shapes.box(Vector3(0.42, 0.18, 0.08))
		lamp.mesh = lamp_mesh
		lamp.material_override = lights
		lamp.position = Vector3(side, 0.88, body_length * 0.51)
		visual_root.add_child(lamp)
	vehicle_collision_shape = CollisionShape3D.new()
	vehicle_collision_shape.name = "VehicleCollisionShape"
	var shape := BoxShape3D.new()
	shape.size = Vector3(body_width + 0.12, 1.55, body_length + 0.70)
	vehicle_collision_shape.shape = shape
	vehicle_collision_shape.position.y = 0.78
	add_child(vehicle_collision_shape)
	VehicleVisuals.add_exterior_details(visual_root, body_width, body_length)
	VehicleVisuals.add_vehicle_identity_details(visual_root, vehicle_id, body_width, body_length)
	vehicle_marker = Label3D.new()
	vehicle_marker.name = "VehicleMarker"
	vehicle_marker.text = "YOUR CAR"
	vehicle_marker.position = Vector3(0, 2.55, 0)
	vehicle_marker.font_size = 30
	vehicle_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vehicle_marker.modulate = Color(1.0, 0.78, 0.28)
	add_child(vehicle_marker)
	apply_saved_paint()


func _select_vehicle_asset() -> String:
	if vehicle_id in ["premium_suv", "offroad_4x4", "luxury_suv"]:
		return "suv"
	if vehicle_id in ["city_micro", "economy_hatch"]:
		return "city-car"
	# Use the dedicated saloon model for the broad sedan/wagon/GT catalogue.
	# Previously every non-SUV silently received the compact city-car model,
	# making owned cars look undersized beside the boardable taxis.
	return "saloon"


var _using_shared_style := false
var _body_paint: StandardMaterial3D

func _apply_shared_style() -> void:
	if _using_shared_style or not VehicleStyle.apply(visual_root, VehicleStyle.owned_style(vehicle_id)):
		return
	_using_shared_style = true
	_using_imported_vehicle = true
	damage_mark_count = 0
	_fit_imported_vehicle_collision(visual_root.get_child(0) as Node3D)
	_restore_vehicle_damage_profile()
	apply_saved_paint()
	if is_instance_valid(driver):
		driver.position = Vector3(0.42, 0.42, -0.45)


func _on_vehicle_asset_ready(asset_id: String) -> void:
	if asset_id != _vehicle_asset_id or _using_imported_vehicle or not is_instance_valid(visual_root):
		return
	var model := VehicleAssets.instantiate_vehicle(asset_id)
	if model == null:
		return
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	damage_mark_count = 0
	model.name = "ImportedVehicleModel"
	visual_root.add_child(model)
	_fit_imported_vehicle_collision(model)
	var fitted_box := vehicle_collision_shape.shape as BoxShape3D
	if is_instance_valid(fitted_box):
		VehicleVisuals.add_vehicle_identity_details(visual_root, vehicle_id, fitted_box.size.x, fitted_box.size.z)
	_using_imported_vehicle = true
	_restore_vehicle_damage_profile()
	apply_saved_paint()
	if is_instance_valid(driver):
		driver.position = Vector3(0.42, 0.42, -0.45)


func _fit_imported_vehicle_collision(model: Node3D) -> void:
	if not is_instance_valid(vehicle_collision_shape):
		return
	var bounds := AABB()
	var has_bounds := false
	for item in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if not is_instance_valid(mesh_instance) or mesh_instance.mesh == null:
			continue
		var mesh_bounds := mesh_instance.get_aabb()
		for corner_index in range(8):
			var point := to_local(mesh_instance.to_global(mesh_bounds.get_endpoint(corner_index)))
			if not has_bounds:
				bounds = AABB(point, Vector3.ZERO)
				has_bounds = true
			else:
				bounds = bounds.expand(point)
	if not has_bounds:
		return
	# Imported models often have different authoring origins. Centre the body
	# over the vehicle root and place its lowest mesh point on the road plane.
	model.position -= Vector3(bounds.position.x + bounds.size.x * 0.5, bounds.position.y, bounds.position.z + bounds.size.z * 0.5)
	var fitted_shape := BoxShape3D.new()
	fitted_shape.size = Vector3(clampf(bounds.size.x + 0.18, 1.7, 2.65), clampf(bounds.size.y + 0.12, 1.0, 2.2), clampf(bounds.size.z + 0.30, 3.2, 5.8))
	vehicle_collision_shape.shape = fitted_shape
	vehicle_collision_shape.position = Vector3(0.0, maxf(bounds.size.y * 0.5, 0.68), 0.0)


func _play_vehicle_clip(clip_name: String) -> void:
	if _using_imported_vehicle and is_instance_valid(visual_root):
		VehicleAssets.play_clip(visual_root, clip_name)
