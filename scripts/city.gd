extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const MOBILE_CONTROLS_SCENE: PackedScene = preload("res://scenes/mobile_controls.tscn")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const MAP_SCRIPT = preload("res://scripts/map_view.gd")
const TRAFFIC_SCRIPT = preload("res://scripts/traffic_vehicle.gd")
const POLICE_SCRIPT = preload("res://scripts/police_vehicle.gd")
const OWNED_VEHICLE_SCRIPT = preload("res://scripts/owned_vehicle.gd")

var building_materials: Array[StandardMaterial3D] = []
var mission_label: Label
var notice_label: Label
var phone_panel: PanelContainer
var phone_details: Label
var objective_marker: Node3D
var map_panel: PanelContainer
var map_view: Control
var minimap_view: Control
var minimap_refresh_timer: float = 0.0
var world_clock_label: Label
var world_clock_refresh_timer: float = 0.0
var places_scroll_touch_index: int = -1
var navigation_label: Label
var navigation_destination: Dictionary = {}
var performance_label: Label
var performance_refresh_timer: float = 0.0
var owned_vehicle: CharacterBody3D
var spawned_vehicle_id: String = ""
var drive_button: Button
var exit_vehicle_button: Button
var aimed_target: Node3D
var aim_marker: MeshInstance3D
var shoot_cooldown: float = 0.0
var combat_status_label: Label

func _ready() -> void:
	_setup_input_actions()
	_create_lighting()
	_create_materials()
	_create_ground()
	_create_roads()
	_create_city_furniture()
	_create_traffic()
	_create_police_patrols()
	_create_buildings()
	_create_destination_buildings()
	_create_player()
	_create_npcs()
	_create_objective_marker()
	_create_mobile_controls()
	_create_title_marker()
	_create_hud()
	GameState.hud_updated.connect(_refresh_hud)
	CharacterAssets.download_status_changed.connect(_on_character_download_status)
	_refresh_hud()
	GameState.set_notice(CharacterAssets.get_status())

func _process(delta: float) -> void:
	world_clock_refresh_timer -= delta
	if world_clock_refresh_timer <= 0.0 and is_instance_valid(world_clock_label):
		world_clock_label.text = "DAY %02d  •  %s" % [GameState.world_day, GameState.get_game_clock_text()]
		world_clock_refresh_timer = 1.0
	minimap_refresh_timer -= delta
	if minimap_refresh_timer <= 0.0 and is_instance_valid(minimap_view):
		minimap_view.queue_redraw()
		minimap_refresh_timer = 0.18
	if is_instance_valid(objective_marker):
		objective_marker.visible = GameState.mission_stage == 1 or GameState.side_mission_stage == 1 or (GameState.shift_active and GameState.job_delivery_stage == 1) or GameState.contract_stage == 1 or GameState.money_favour_active or GameState.hospital_service_stage > 0 or GameState.brad_meeting_active or GameState.brad_meeting_arrived
		if GameState.money_favour_active:
			objective_marker.position = GameState.money_favour_target
		elif GameState.hospital_service_stage == 1 or GameState.hospital_service_stage == 3:
			objective_marker.position = Vector3(-70.0, 0.0, -45.0)
		elif GameState.hospital_service_stage == 2:
			objective_marker.position = Vector3(70.0, 0.0, 45.0)
		elif GameState.brad_meeting_active or GameState.brad_meeting_arrived:
			objective_marker.position = GameState.brad_meeting_target
		elif GameState.contract_stage == 1:
			objective_marker.position = GameState.contract_target
		elif GameState.shift_active and GameState.job_delivery_stage == 1:
			objective_marker.position = GameState.active_job_target
		elif GameState.side_mission_stage == 1:
			objective_marker.position = GameState.side_mission_target
		else:
			objective_marker.position = GameState.objective_position
	if Input.is_action_just_pressed("interact"):
		_interact_with_nearest_npc()
	if Input.is_action_just_pressed("phone"):
		_toggle_phone()
	_sync_owned_vehicle()
	_spawn_released_npcs()
	_update_aim_marker()
	shoot_cooldown = maxf(0.0, shoot_cooldown - delta)
	if Input.is_action_pressed("shoot") and shoot_cooldown <= 0.0:
		_fire_at_aimed_target()
	_sync_objective_navigation()
	_update_navigation_guidance()
	performance_refresh_timer -= delta
	if performance_refresh_timer <= 0.0 and is_instance_valid(performance_label):
		performance_label.text = "FPS %d  •  NODES %d" % [Engine.get_frames_per_second(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
		performance_refresh_timer = 1.0

func _setup_input_actions() -> void:
	_add_key_action("interact", KEY_E)
	_add_key_action("phone", KEY_TAB)
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")

func _add_key_action(action_name: String, key: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action_name, event)

func _create_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 95.0
	sun.shadow_bias = 0.035
	add_child(sun)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.16, 0.30, 0.52)
	sky_material.sky_horizon_color = Color(0.66, 0.72, 0.78)
	sky_material.ground_bottom_color = Color(0.12, 0.15, 0.18)
	sky_material.ground_horizon_color = Color(0.42, 0.45, 0.43)
	sky_material.sun_angle_max = 18.0
	sky_material.sun_curve = 0.12
	env.sky.sky_material = sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.59, 0.68)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.58, 0.65, 0.72)
	env.fog_density = 0.0012
	env.fog_sun_scatter = 0.08
	environment.environment = env
	add_child(environment)

func _create_materials() -> void:
	var colors := [Color(0.16, 0.24, 0.34), Color(0.23, 0.31, 0.42), Color(0.34, 0.38, 0.46), Color(0.18, 0.34, 0.38), Color(0.39, 0.30, 0.24)]
	for color in colors:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.82
		building_materials.append(material)

func _create_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180.0, 300.0)
	mesh.position.z = 45.0
	mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.19, 0.17)
	material.roughness = 1.0
	mesh.material_override = material
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(180.0, 0.2, 300.0)
	collision.shape = shape
	collision.position = Vector3(0.0, -0.1, 45.0)
	ground.add_child(collision)

func _create_roads() -> void:
	_add_road(Vector3(0, 0.015, 0), Vector3(180, 0.03, 12))
	_add_road(Vector3(0, 0.02, 0), Vector3(12, 0.04, 180))
	for x in [-60.0, -30.0, 30.0, 60.0]:
		_add_road(Vector3(x, 0.025, 0), Vector3(7, 0.05, 180))
	for z in [-60.0, -30.0, 30.0, 60.0]:
		_add_road(Vector3(0, 0.03, z), Vector3(180, 0.06, 7))
	_add_road(Vector3(0, 0.025, 135), Vector3(12, 0.05, 120))
	_add_road_markings()
	_add_sidewalks()

func _add_sidewalks() -> void:
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.34,0.37,0.39)
	concrete.roughness = 0.95
	for offset in [-7.8,7.8]:
		var horizontal := MeshInstance3D.new()
		var horizontal_mesh := BoxMesh.new()
		horizontal_mesh.size = Vector3(180,0.12,2.2)
		horizontal.mesh = horizontal_mesh
		horizontal.material_override = concrete
		horizontal.position = Vector3(0,0.08,offset)
		add_child(horizontal)
		var vertical := MeshInstance3D.new()
		var vertical_mesh := BoxMesh.new()
		vertical_mesh.size = Vector3(2.2,0.12,180)
		vertical.mesh = vertical_mesh
		vertical.material_override = concrete
		vertical.position = Vector3(offset,0.08,0)
		add_child(vertical)
	var crossing_material := StandardMaterial3D.new()
	crossing_material.albedo_color = Color(0.85,0.86,0.82)
	for i in range(-3,4):
		for crossing in [Vector3(float(i)*1.5,0.07,7.0),Vector3(float(i)*1.5,0.07,-7.0)]:
			var stripe := MeshInstance3D.new()
			var stripe_mesh := BoxMesh.new()
			stripe_mesh.size = Vector3(0.85,0.04,2.0)
			stripe.mesh = stripe_mesh
			stripe.material_override = crossing_material
			stripe.position = crossing
			add_child(stripe)

func _add_road(position: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.075, 0.085, 0.105)
	material.roughness = 0.95
	mesh.material_override = material
	mesh.position = position
	add_child(mesh)

func _add_road_markings() -> void:
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(0.92, 0.77, 0.34)
	for i in range(-8, 9):
		var dash := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.0, 0.035, 0.16)
		dash.mesh = box
		dash.material_override = line_material
		dash.position = Vector3(float(i) * 5.0, 0.06, 0)
		add_child(dash)


func _create_city_furniture() -> void:
	var lamp_material := StandardMaterial3D.new()
	lamp_material.albedo_color = Color(0.12, 0.15, 0.18)
	var glow_material := StandardMaterial3D.new()
	glow_material.albedo_color = Color(1.0, 0.82, 0.48)
	glow_material.emission_enabled = true
	glow_material.emission = Color(1.0, 0.55, 0.2)
	for position in [Vector3(-45,0,-8),Vector3(-15,0,-8),Vector3(15,0,-8),Vector3(45,0,-8),Vector3(-45,0,8),Vector3(-15,0,8),Vector3(15,0,8),Vector3(45,0,8),Vector3(-8,0,-45),Vector3(-8,0,-15),Vector3(-8,0,15),Vector3(-8,0,45),Vector3(8,0,-45),Vector3(8,0,-15),Vector3(8,0,15),Vector3(8,0,45)]:
		var lamp := Node3D.new()
		lamp.position = position
		add_child(lamp)
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.09
		pole_mesh.bottom_radius = 0.14
		pole_mesh.height = 5.2
		pole.mesh = pole_mesh
		pole.material_override = lamp_material
		pole.position.y = 2.6
		lamp.add_child(pole)
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(1.0,0.12,0.12)
		arm.mesh = arm_mesh
		arm.material_override = lamp_material
		arm.position = Vector3(0.42,5.0,0)
		lamp.add_child(arm)
		var bulb := MeshInstance3D.new()
		var bulb_mesh := SphereMesh.new()
		bulb_mesh.radius = 0.22
		bulb_mesh.height = 0.44
		bulb.mesh = bulb_mesh
		bulb.material_override = glow_material
		bulb.position = Vector3(0.82,4.95,0)
		lamp.add_child(bulb)
	for position in [Vector3(-35,0,-35),Vector3(35,0,-35),Vector3(-35,0,35),Vector3(35,0,35),Vector3(-75,0,0),Vector3(75,0,0)]:
		var tree := Node3D.new()
		tree.position = position
		add_child(tree)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.28
		trunk_mesh.bottom_radius = 0.4
		trunk_mesh.height = 3.0
		trunk.mesh = trunk_mesh
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.28,0.17,0.11)
		trunk.material_override = bark
		trunk.position.y = 1.5
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 2.1
		crown_mesh.height = 3.8
		crown.mesh = crown_mesh
		var foliage := StandardMaterial3D.new()
		foliage.albedo_color = Color(0.12,0.32,0.18)
		crown.material_override = foliage
		crown.position.y = 4.0
		tree.add_child(crown)

func _create_traffic() -> void:
	var traffic_positions := [
		Vector3(-60.0, 0.0, -3.0),
		Vector3(60.0, 0.0, -60.0),
		Vector3(60.0, 0.0, 3.0),
		Vector3(-60.0, 0.0, 60.0)
	]
	for i in range(traffic_positions.size()):
		var vehicle := CharacterBody3D.new()
		vehicle.name = "CityTraffic_%02d" % i
		vehicle.set_script(TRAFFIC_SCRIPT)
		vehicle.set("route_offset", [0,6,5,3][i])
		vehicle.position = traffic_positions[i]
		add_child(vehicle)

func _create_police_patrols() -> void:
	for i in range(2):
		var patrol := CharacterBody3D.new()
		patrol.name = "PolicePatrol_%02d" % i
		patrol.set_script(POLICE_SCRIPT)
		patrol.set("patrol_offset", i)
		patrol.position = Vector3(-60.0 if i == 0 else 60.0, 0.0, -3.0 if i == 0 else 3.0)
		add_child(patrol)

func _create_buildings() -> void:
	var lots := [Vector3(-22, 0, -22), Vector3(22, 0, -22), Vector3(-22, 0, 22), Vector3(22, 0, 22), Vector3(-48, 0, -18), Vector3(48, 0, -18), Vector3(-48, 0, 18), Vector3(48, 0, 18), Vector3(-18, 0, -48), Vector3(18, 0, -48), Vector3(-18, 0, 48), Vector3(18, 0, 48)]
	for i in range(lots.size()):
		var height := 9.0 + float((i * 7) % 5) * 4.0
		_add_building(lots[i], Vector3(10.0, height, 10.0), i)

func _add_building(lot_position: Vector3, size: Vector3, index: int) -> void:
	var building := StaticBody3D.new()
	building.name = "Building_%02d" % index
	building.position = lot_position + Vector3(0, size.y * 0.5, 0)
	add_child(building)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = building_materials[index % building_materials.size()]
	building.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	building.add_child(collision)
	_add_windows(building, size)
	var roof := MeshInstance3D.new()
	var roof_box := BoxMesh.new()
	roof_box.size = Vector3(size.x + 0.8, 0.55, size.z + 0.8)
	roof.mesh = roof_box
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.1,0.13,0.17)
	roof.material_override = roof_material
	roof.position.y = size.y * 0.5 + 0.25
	building.add_child(roof)
	var base := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(size.x + 0.35,0.45,size.z + 0.35)
	base.mesh = base_box
	var base_material := StandardMaterial3D.new()
	base_material.albedo_color = Color(0.22,0.26,0.29)
	base.material_override = base_material
	base.position.y = -size.y * 0.5 + 0.22
	building.add_child(base)
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.55,0.58,0.6)
	for trim_x in [-size.x * 0.42,size.x * 0.42]:
		var trim := MeshInstance3D.new()
		var trim_box := BoxMesh.new()
		trim_box.size = Vector3(0.22,size.y,0.22)
		trim.mesh = trim_box
		trim.material_override = trim_material
		trim.position = Vector3(trim_x,0,size.z * 0.5 + 0.08)
		building.add_child(trim)

func _add_windows(parent: Node3D, size: Vector3) -> void:
	var window_material := StandardMaterial3D.new()
	window_material.albedo_color = Color(0.42, 0.68, 0.82)
	window_material.metallic = 0.18
	window_material.roughness = 0.25
	for floor_index in range(1, int(size.y / 3.0)):
		for side_index in range(2):
			var window := MeshInstance3D.new()
			var pane := BoxMesh.new()
			pane.size = Vector3(1.25, 1.0, 0.08)
			window.mesh = pane
			window.material_override = window_material
			window.position = Vector3(-2.5 + float(side_index) * 5.0, float(floor_index) * 3.0 - size.y * 0.5, size.z * 0.5 + 0.045)
			parent.add_child(window)


func _create_destination_buildings() -> void:
	for location in MAP_SCRIPT.LOCATIONS:
		var kind := str(location.get("building_type", ""))
		var centre: Vector2 = location.get("building_position", Vector2.ZERO)
		if kind == "plaza" or kind == "park":
			_create_open_landmark(location, centre, kind)
			continue
		if kind == "atm":
			_create_atm_kiosk(location, centre)
			continue
		if kind == "prison":
			_create_prison_complex(location, centre)
			_create_location_entrance(location)
			continue
		var building := StaticBody3D.new()
		building.name = "Destination_" + str(location.id)
		building.position = Vector3(centre.x, 4.5, centre.y)
		building.add_to_group("city_locations")
		add_child(building)

		var width := 14.0
		var depth := 12.0
		var height := 9.0
		var wall_material := StandardMaterial3D.new()
		match kind:
			"bank":
				wall_material.albedo_color = Color(0.25, 0.34, 0.43)
				height = 12.0
			"atm":
				wall_material.albedo_color = Color(0.12, 0.35, 0.37)
				width = 4.0
				depth = 3.0
				height = 2.8
			"office":
				wall_material.albedo_color = Color(0.32, 0.39, 0.46)
				height = 10.0
			"university":
				wall_material.albedo_color = Color(0.56, 0.43, 0.29)
				width = 18.0
				depth = 14.0
				height = 10.0
			"hospital":
				wall_material.albedo_color = Color(0.72, 0.75, 0.76)
				height = 10.0
			"market":
				wall_material.albedo_color = Color(0.48, 0.31, 0.22)
				height = 7.0
			"cafe":
				wall_material.albedo_color = Color(0.42, 0.25, 0.19)
				height = 7.0
			"home":
				wall_material.albedo_color = Color(0.48, 0.37, 0.31)
				width = 11.0
				depth = 10.0
				height = 7.0
			"player_home":
				wall_material.albedo_color = Color(0.62, 0.48, 0.34)
				width = 16.0
				depth = 14.0
				height = 8.0
			"weapons":
				wall_material.albedo_color = Color(0.12, 0.19, 0.25)
				width = 17.0
				depth = 14.0
				height = 8.5
			"dealership":
				wall_material.albedo_color = Color(0.16, 0.22, 0.28)
				width = 23.0
				depth = 19.0
				height = 8.0
			"prison":
				wall_material.albedo_color = Color(0.24, 0.29, 0.32)
				width = 20.0
				depth = 18.0
				height = 10.0
		wall_material.roughness = 0.86
		building.position.y = height * 0.5

		# Interior floor and four walls leave a real doorway on the street-facing side.
		_add_destination_piece(building, Vector3(width, 0.35, depth), Vector3(0, -height * 0.5 + 0.175, 0), wall_material, true)
		_add_destination_piece(building, Vector3(width, height, 0.45), Vector3(0, 0, -depth * 0.5), wall_material, true)
		if kind == "weapons" or kind == "dealership":
			for front_x in [-width * 0.5 + 0.35, width * 0.5 - 0.35]:
				_add_destination_piece(building, Vector3(0.7, height, 0.45), Vector3(front_x, 0, depth * 0.5), wall_material, true)
			_add_destination_piece(building, Vector3(width, 1.2, 0.45), Vector3(0, height * 0.5 - 0.6, depth * 0.5), wall_material, true)
		else:
			_add_destination_piece(building, Vector3(width, height, 0.45), Vector3(0, 0, depth * 0.5), wall_material, true)
		var street_side := -1.0 if centre.x > 0.0 else 1.0
		var side_x := street_side * width * 0.5
		_add_destination_piece(building, Vector3(0.45, height, depth), Vector3(-side_x, 0, 0), wall_material, true)
		var door_gap := 3.2
		var side_segment := (depth - door_gap) * 0.5
		_add_destination_piece(building, Vector3(0.45, height, side_segment), Vector3(side_x, 0, -(door_gap + side_segment) * 0.5), wall_material, true)
		_add_destination_piece(building, Vector3(0.45, height, side_segment), Vector3(side_x, 0, (door_gap + side_segment) * 0.5), wall_material, true)
		# Door frame makes the entrance readable without blocking the opening.
		var frame_material := StandardMaterial3D.new()
		frame_material.albedo_color = Color(0.12, 0.16, 0.2)
		for door_z in [-1.7, 1.7]:
			_add_destination_piece(building, Vector3(0.22, 3.4, 0.22), Vector3(side_x, -height * 0.5 + 1.7, door_z), frame_material, false)
		_add_destination_piece(building, Vector3(0.22, 0.22, 3.6), Vector3(side_x, -height * 0.5 + 3.5, 0), frame_material, false)

		var roof_mesh := MeshInstance3D.new()
		var roof_box := BoxMesh.new()
		roof_box.size = Vector3(width + 0.8, 0.35, depth + 0.8)
		roof_mesh.mesh = roof_box
		var roof_material := StandardMaterial3D.new()
		roof_material.albedo_color = Color(0.12, 0.16, 0.2)
		roof_mesh.material_override = roof_material
		roof_mesh.position.y = height * 0.5 + 0.15
		building.add_child(roof_mesh)

		var window_material := StandardMaterial3D.new()
		window_material.albedo_color = Color(0.32, 0.68, 0.82)
		window_material.metallic = 0.12
		window_material.roughness = 0.24
		for side in [-1.0, 1.0]:
			for floor_y in range(1, int(height / 3.0)):
				var window := MeshInstance3D.new()
				var pane := BoxMesh.new()
				pane.size = Vector3(1.7, 1.25, 0.08)
				window.mesh = pane
				window.material_override = window_material
				window.position = Vector3(side * width * 0.25, float(floor_y) * 2.7 - height * 0.5, depth * 0.5 + 0.05)
				building.add_child(window)

		if kind != "weapons" and kind != "dealership":
			var sign := Label3D.new()
			sign.text = str(location.name).to_upper()
			sign.font_size = 24
			sign.position = Vector3(0, height * 0.5 - 1.0, depth * 0.5 + 0.12)
			sign.modulate = Color(1.0, 0.83, 0.45)
			sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			building.add_child(sign)

		if kind == "weapons" or kind == "dealership":
			_add_premium_storefront(building, kind, width, height, depth)
		_create_destination_interior(building, kind, width, depth, height)
		_create_location_entrance(location)


func _create_prison_complex(location: Dictionary, centre: Vector2) -> void:
	var campus := StaticBody3D.new()
	campus.name = "City_Correctional_Campus"
	campus.position = Vector3(centre.x, 0.0, centre.y)
	campus.add_to_group("city_locations")
	add_child(campus)

	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.30, 0.33, 0.34)
	concrete.roughness = 0.96
	var dark_concrete := StandardMaterial3D.new()
	dark_concrete.albedo_color = Color(0.16, 0.19, 0.21)
	dark_concrete.roughness = 0.9
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.12, 0.16, 0.18)
	steel.metallic = 0.62
	steel.roughness = 0.48
	var yard := StandardMaterial3D.new()
	yard.albedo_color = Color(0.24, 0.29, 0.25)
	yard.roughness = 1.0

	# Large secure perimeter, with a controlled vehicle/pedestrian gate at the south.
	_add_destination_piece(campus, Vector3(78.0, 5.5, 1.2), Vector3(0, 2.75, -45.0), concrete, true)
	_add_destination_piece(campus, Vector3(1.2, 5.5, 90.0), Vector3(-39.0, 2.75, 0), concrete, true)
	_add_destination_piece(campus, Vector3(1.2, 5.5, 90.0), Vector3(39.0, 2.75, 0), concrete, true)
	_add_destination_piece(campus, Vector3(29.0, 5.5, 1.2), Vector3(-24.5, 2.75, 45.0), concrete, true)
	_add_destination_piece(campus, Vector3(29.0, 5.5, 1.2), Vector3(24.5, 2.75, 45.0), concrete, true)
	_add_destination_piece(campus, Vector3(20.5, 5.0, 0.7), Vector3(0, 2.5, 45.0), steel, true)
	_add_destination_piece(campus, Vector3(20.5, 0.5, 1.4), Vector3(0, 4.8, 45.0), steel, false)
	_add_destination_piece(campus, Vector3(2.0, 0.5, 1.4), Vector3(-8.5, 4.8, 45.0), steel, false)
	_add_destination_piece(campus, Vector3(2.0, 0.5, 1.4), Vector3(8.5, 4.8, 45.0), steel, false)

	# Razor-wire silhouette and regular fence posts provide a readable secure boundary.
	var wire_material := StandardMaterial3D.new()
	wire_material.albedo_color = Color(0.48, 0.52, 0.53)
	wire_material.metallic = 0.8
	for x in range(-36, 37, 6):
		_add_destination_piece(campus, Vector3(0.12, 1.0, 0.12), Vector3(float(x), 6.0, -45.0), steel, false)
		_add_destination_piece(campus, Vector3(0.12, 1.0, 0.12), Vector3(float(x), 6.0, 45.0), steel, false)
	for x in [-1.0, 1.0]:
		_add_destination_piece(campus, Vector3(0.12, 1.0, 0.12), Vector3(x * 38.5, 6.0, 0), steel, false)

	# Four elevated guard towers with enclosed observation rooms and roof beacons.
	for tower_pos in [Vector3(-35,0,-41), Vector3(35,0,-41), Vector3(-35,0,41), Vector3(35,0,41)]:
		_add_destination_piece(campus, Vector3(1.0, 8.0, 1.0), tower_pos + Vector3(0,4.0,0), dark_concrete, true)
		_add_destination_piece(campus, Vector3(5.0, 2.4, 5.0), tower_pos + Vector3(0,8.0,0), concrete, true)
		_add_destination_piece(campus, Vector3(5.8, 0.35, 5.8), tower_pos + Vector3(0,9.4,0), steel, false)
		var beacon := OmniLight3D.new()
		beacon.light_color = Color(0.92, 0.22, 0.14)
		beacon.light_energy = 0.65
		beacon.omni_range = 7.0
		beacon.position = tower_pos + Vector3(0,10.2,0)
		campus.add_child(beacon)

	# Main inmate accommodation block and a separate administration/mess complex.
	_add_prison_block(campus, "North Cell Block", Vector3(-14,0,-17), Vector3(27,8,22), concrete, dark_concrete, steel)
	_add_prison_block(campus, "South Cell Block", Vector3(14,0,-17), Vector3(27,8,22), concrete, dark_concrete, steel)
	_add_destination_piece(campus, Vector3(20, 7, 13), Vector3(-22,3.5,17), concrete, true)
	_add_destination_piece(campus, Vector3(20.8, 0.45, 13.8), Vector3(-22,7.2,17), dark_concrete, false)
	_add_destination_piece(campus, Vector3(20, 7, 13), Vector3(22,3.5,17), concrete, true)
	_add_destination_piece(campus, Vector3(20.8, 0.45, 13.8), Vector3(22,7.2,17), dark_concrete, false)
	_add_destination_piece(campus, Vector3(25, 0.25, 27), Vector3(0,0.15,15), yard, false)

	# Exercise yard: basketball court markings, benches, pull-up bars and recreation tables.
	_add_destination_piece(campus, Vector3(31,0.08,25), Vector3(0,0.32,0), yard, false)
	var court_line := StandardMaterial3D.new()
	court_line.albedo_color = Color(0.78,0.79,0.72)
	for line_z in [-10.0, 10.0]:
		_add_destination_piece(campus, Vector3(30,0.06,0.12), Vector3(0,0.42,line_z), court_line, false)
	_add_destination_piece(campus, Vector3(0.12,0.06,20), Vector3(0,0.42,0), court_line, false)
	for bench_x in [-13.0, 13.0]:
		_add_destination_piece(campus, Vector3(4.0,0.5,0.8), Vector3(bench_x,0.6,6.0), steel, false)
		_add_destination_piece(campus, Vector3(4.0,0.12,0.8), Vector3(bench_x,1.1,6.0), concrete, false)
	for bar_x in [-7.0, 7.0]:
		_add_destination_piece(campus, Vector3(0.18,2.3,0.18), Vector3(bar_x,1.15,-6.0), steel, false)
		_add_destination_piece(campus, Vector3(4.0,0.16,0.16), Vector3(bar_x,2.3,-6.0), steel, false)

	var sign := Label3D.new()
	sign.text = "CITY CORRECTIONAL FACILITY  •  SECURE CAMPUS"
	sign.font_size = 28
	sign.position = Vector3(0,7,47)
	sign.modulate = Color(0.9,0.78,0.5)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	campus.add_child(sign)

func _add_prison_block(parent: Node3D, block_name: String, origin: Vector3, dimensions: Vector3, wall: Material, floor_material: Material, bars: Material) -> void:
	var block := StaticBody3D.new()
	block.name = block_name
	block.position = origin
	parent.add_child(block)
	_add_destination_piece(block, Vector3(dimensions.x,0.35,dimensions.z), Vector3(0,0.18,0), floor_material, true)
	_add_destination_piece(block, Vector3(dimensions.x,dimensions.y,0.45), Vector3(0,dimensions.y*0.5,-dimensions.z*0.5), wall, true)
	_add_destination_piece(block, Vector3(dimensions.x,0.45,dimensions.z), Vector3(0,dimensions.y,0), floor_material, false)
	for side in [-1.0,1.0]:
		_add_destination_piece(block, Vector3(0.45,dimensions.y,dimensions.z), Vector3(side*dimensions.x*0.5,dimensions.y*0.5,0), wall, true)
	var mattress := StandardMaterial3D.new()
	mattress.albedo_color = Color(0.31,0.36,0.38)
	mattress.roughness = 0.96
	var pillow := StandardMaterial3D.new()
	pillow.albedo_color = Color(0.68,0.69,0.64)
	var porcelain := StandardMaterial3D.new()
	porcelain.albedo_color = Color(0.72,0.74,0.71)
	for partition_x in [-6.0, 0.0, 6.0]:
		_add_destination_piece(block, Vector3(0.12,2.6,7.0), Vector3(partition_x,1.3,-5.0), wall, true)
	for cell_index in range(4):
		var cell_x := -9.0 + float(cell_index)*6.0
		# Raised bunk, mattress and pillow, plus a compact toilet and wash basin.
		_add_destination_piece(block, Vector3(2.3,0.35,0.95), Vector3(cell_x-0.35,0.55,-5.5), floor_material, false)
		_add_destination_piece(block, Vector3(2.2,0.2,0.88), Vector3(cell_x-0.35,0.82,-5.5), mattress, false)
		_add_destination_piece(block, Vector3(0.55,0.12,0.34), Vector3(cell_x-0.35,0.98,-5.82), pillow, false)
		_add_destination_piece(block, Vector3(0.55,0.62,0.55), Vector3(cell_x+1.15,0.5,-2.65), porcelain, false)
		_add_destination_piece(block, Vector3(0.62,0.18,0.42), Vector3(cell_x-1.2,1.0,-2.65), porcelain, false)
		for bar_index in range(5):
			_add_destination_piece(block, Vector3(0.08,2.2,0.08), Vector3(cell_x-1.7+float(bar_index)*0.85,1.3,-3.1), bars, false)
	_add_destination_piece(block, Vector3(4.0,0.25,2.4), Vector3(0,0.8,5.0), floor_material, false)

func _create_atm_kiosk(location: Dictionary, centre: Vector2) -> void:
	var kiosk := StaticBody3D.new()
	kiosk.name = "Infinity_ATM_Kiosk"
	kiosk.position = Vector3(centre.x, 1.35, centre.y)
	kiosk.add_to_group("city_locations")
	add_child(kiosk)
	var shell_material := StandardMaterial3D.new()
	shell_material.albedo_color = Color(0.08, 0.22, 0.27)
	shell_material.metallic = 0.35
	shell_material.roughness = 0.42
	var shell := MeshInstance3D.new()
	var shell_box := BoxMesh.new()
	shell_box.size = Vector3(3.8, 2.7, 2.4)
	shell.mesh = shell_box
	shell.material_override = shell_material
	kiosk.add_child(shell)
	var collision := CollisionShape3D.new()
	var shell_shape := BoxShape3D.new()
	shell_shape.size = shell_box.size
	collision.shape = shell_shape
	kiosk.add_child(collision)
	var screen := MeshInstance3D.new()
	var screen_box := BoxMesh.new()
	screen_box.size = Vector3(1.0, 0.72, 0.08)
	screen.mesh = screen_box
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.08, 0.72, 0.66)
	screen_material.emission_enabled = true
	screen_material.emission = Color(0.02, 0.28, 0.24)
	screen.material_override = screen_material
	screen.position = Vector3(0.0, 0.25, 1.25)
	kiosk.add_child(screen)
	var label := Label3D.new()
	label.text = "INFINITY ATM"
	label.font_size = 28
	label.position = Vector3(0.0, 1.0, 1.26)
	label.modulate = Color(0.45, 0.95, 0.86)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kiosk.add_child(label)

func _create_destination_interior(building: StaticBody3D, kind: String, width: float, depth: float, height: float) -> void:
	var floor_y := -height * 0.5 + 0.65
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32,0.2,0.13)
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = Color(0.18,0.36,0.42)
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.72,0.74,0.7)
	match kind:
		"bank":
			_add_destination_piece(building, Vector3(7.0,1.0,1.0), Vector3(0,floor_y,-2.0), wood, true)
			_add_destination_piece(building, Vector3(2.0,1.8,0.8), Vector3(-3.5,floor_y+0.4,-4.0), pale, true)
			_add_destination_piece(building, Vector3(2.0,1.8,0.8), Vector3(3.5,floor_y+0.4,-4.0), pale, true)
		"office":
			for x in [-3.0,3.0]:
				_add_destination_piece(building, Vector3(2.5,0.18,1.4), Vector3(x,floor_y+0.9,-2.0), wood, true)
				_add_destination_piece(building, Vector3(0.55,1.6,0.55), Vector3(x,floor_y+0.15,-3.8), fabric, true)
		"university":
			for row in range(2):
				for col in range(3):
					_add_destination_piece(building, Vector3(3.4,0.16,0.85), Vector3(-5.0+float(col)*5.0,floor_y+0.8,-3.0+float(row)*3.2), wood, true)
			_add_destination_piece(building, Vector3(7.0,2.0,0.18), Vector3(0,floor_y+2.0,-5.8), pale, false)
		"market":
			for shelf_x in [-4.0,0.0,4.0]:
				_add_destination_piece(building, Vector3(1.0,2.1,5.0), Vector3(shelf_x,floor_y+0.9,-2.0), wood, true)
		"hospital":
			for bed_x in [-3.0,3.0]:
				_add_destination_piece(building, Vector3(2.2,0.35,4.0), Vector3(bed_x,floor_y+0.35,-2.0), pale, true)
				_add_destination_piece(building, Vector3(2.3,0.18,0.25), Vector3(bed_x,floor_y+0.62,-4.0), fabric, false)
		"cafe":
			for table_x in [-3.0,3.0]:
				_add_destination_piece(building, Vector3(1.8,0.15,1.8), Vector3(table_x,floor_y+1.0,-2.0), wood, true)
				_add_destination_piece(building, Vector3(0.45,1.0,0.45), Vector3(table_x,floor_y+0.5,-3.2), fabric, true)
		"home":
			_add_destination_piece(building, Vector3(4.0,1.0,1.4), Vector3(0,floor_y+0.5,-2.0), fabric, true)
		"prison":
			var steel := StandardMaterial3D.new()
			steel.albedo_color = Color(0.22,0.26,0.29)
			var mattress := StandardMaterial3D.new()
			mattress.albedo_color = Color(0.42,0.46,0.43)
			for cell_x in [-5.0,5.0]:
				_add_destination_piece(building, Vector3(3.2,0.35,5.0), Vector3(cell_x,floor_y+0.3,-2.0), mattress, true)
				_add_destination_piece(building, Vector3(3.2,0.18,0.25), Vector3(cell_x,floor_y+0.62,-4.4), steel, true)
				for bar_x in [-1.25,-0.65,0.0,0.65,1.25]:
					_add_destination_piece(building, Vector3(0.09,2.6,0.09), Vector3(cell_x+bar_x,floor_y+1.3,1.2), steel, false)
			_add_destination_piece(building, Vector3(2.0,0.7,1.0), Vector3(0,floor_y+0.35,-4.8), steel, true)
		"player_home":
			# Bedroom: raised bed, headboard and bedside table.
			_add_destination_piece(building, Vector3(3.8,0.42,5.0), Vector3(-4.3,floor_y+0.28,-2.8), pale, true)
			_add_destination_piece(building, Vector3(3.9,0.18,4.6), Vector3(-4.3,floor_y+0.58,-2.8), fabric, false)
			_add_destination_piece(building, Vector3(4.0,1.1,0.25), Vector3(-4.3,floor_y+0.9,-5.2), wood, true)
			_add_destination_piece(building, Vector3(1.0,0.7,1.0), Vector3(-6.8,floor_y+0.35,0.6), wood, true)
			# Kitchen counter and cooker.
			_add_destination_piece(building, Vector3(5.4,1.1,1.2), Vector3(4.2,floor_y+0.55,-4.5), wood, true)
			_add_destination_piece(building, Vector3(1.5,0.12,1.1), Vector3(4.2,floor_y+1.14,-4.5), pale, false)
			_add_destination_piece(building, Vector3(2.0,0.9,0.9), Vector3(5.2,floor_y+0.45,-2.2), pale, true)
			# Living room sofa and coffee table.
			_add_destination_piece(building, Vector3(4.8,1.1,1.5), Vector3(3.2,floor_y+0.55,2.5), fabric, true)
			_add_destination_piece(building, Vector3(2.2,0.35,1.4), Vector3(-0.4,floor_y+0.35,2.5), wood, true)
		"weapons":
			var rack_material := StandardMaterial3D.new()
			rack_material.albedo_color = Color(0.08,0.11,0.14)
			var glass_material := StandardMaterial3D.new()
			glass_material.albedo_color = Color(0.22,0.55,0.66,0.32)
			glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for rack_x in [-5.0,0.0,5.0]:
				_add_destination_piece(building, Vector3(3.4,0.18,1.0), Vector3(rack_x,floor_y+1.0,-4.4), rack_material, true)
				_add_destination_piece(building, Vector3(3.4,0.18,1.0), Vector3(rack_x,floor_y+2.0,-4.4), rack_material, true)
				_add_destination_piece(building, Vector3(3.4,0.12,1.0), Vector3(rack_x,floor_y+3.0,-4.4), glass_material, false)
				for display_index in range(3):
					var display := MeshInstance3D.new()
					var display_mesh := BoxMesh.new()
					display_mesh.size = Vector3(0.22,0.55,1.25)
					display.mesh = display_mesh
					var display_material := StandardMaterial3D.new()
					display_material.albedo_color = Color(0.42,0.48,0.52)
					display.material_override = display_material
					display.position = Vector3(rack_x-0.9+float(display_index)*0.9,floor_y+1.38,-4.4)
					building.add_child(display)
			_add_destination_piece(building, Vector3(5.0,0.9,1.1), Vector3(0,floor_y+0.45,2.7), wood, true)
		"dealership":
			var showroom_floor := StandardMaterial3D.new()
			showroom_floor.albedo_color = Color(0.22,0.25,0.28)
			_add_destination_piece(building, Vector3(18.0,0.08,12.0), Vector3(0,floor_y+0.2,0.2), showroom_floor, false)
			_add_showroom_vehicle(building, Vector3(-6.0,-height*0.5+0.4,-1.0), Color(0.72,0.12,0.09))
			_add_showroom_vehicle(building, Vector3(0.0,-height*0.5+0.4,-1.0), Color(0.12,0.38,0.72))
			_add_showroom_vehicle(building, Vector3(6.0,-height*0.5+0.4,-1.0), Color(0.76,0.68,0.42))
			_add_destination_piece(building, Vector3(4.0,0.12,1.4), Vector3(-7.0,floor_y+0.9,-4.5), wood, false)
			_add_destination_piece(building, Vector3(4.0,0.12,1.4), Vector3(7.0,floor_y+0.9,-4.5), wood, false)


func _add_premium_storefront(building: StaticBody3D, kind: String, width: float, height: float, depth: float) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12,0.35,0.43,0.42) if kind == "dealership" else Color(0.12,0.28,0.35,0.48)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.25
	glass.roughness = 0.18
	# Street-facing display glazing and slim architectural mullions.
	for pane_x in [-width*0.32,-width*0.16,width*0.16,width*0.32]:
		_add_destination_piece(building, Vector3(width*0.13,height*0.62,0.12), Vector3(pane_x,-height*0.02,depth*0.5+0.12), glass, false)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.86,0.65,0.25) if kind == "dealership" else Color(0.12,0.78,0.72)
	trim.emission_enabled = true
	trim.emission = trim.albedo_color * 0.22
	_add_destination_piece(building, Vector3(width+0.6,0.24,0.32), Vector3(0,height*0.5-0.25,depth*0.5+0.2), trim, false)
	var awning := MeshInstance3D.new()
	var awning_mesh := BoxMesh.new()
	awning_mesh.size = Vector3(width+0.4,0.22,1.0)
	awning.mesh = awning_mesh
	awning.material_override = trim
	awning.position = Vector3(0,height*0.5-1.7,depth*0.5+0.42)
	building.add_child(awning)
	var sign := Label3D.new()
	sign.text = "INFINITY ARMORY" if kind == "weapons" else "INFINITY MOTORS  •  SHOWROOM"
	sign.font_size = 30 if kind == "dealership" else 26
	sign.position = Vector3(0,height*0.5-0.9,depth*0.5+0.42)
	sign.modulate = Color(0.48,0.96,0.88) if kind == "weapons" else Color(1.0,0.82,0.42)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	building.add_child(sign)
	for side in [-1.0,1.0]:
		var planter := MeshInstance3D.new()
		var pot := CylinderMesh.new()
		pot.top_radius = 0.55
		pot.bottom_radius = 0.48
		pot.height = 0.75
		planter.mesh = pot
		var pot_material := StandardMaterial3D.new()
		pot_material.albedo_color = Color(0.16,0.18,0.2)
		planter.material_override = pot_material
		planter.position = Vector3(side*(width*0.5+1.1),-height*0.5+0.38,depth*0.5+0.8)
		building.add_child(planter)

func _add_showroom_vehicle(parent: Node3D, origin: Vector3, body_color: Color) -> void:
	var vehicle := Node3D.new()
	vehicle.name = "ShowroomVehicle"
	vehicle.position = origin
	parent.add_child(vehicle)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.55
	paint.roughness = 0.24
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055,0.12,0.16)
	glass.metallic = 0.25
	glass.roughness = 0.12
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.025,0.03,0.035)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.15,0.72,4.25)
	body.mesh = body_mesh
	body.material_override = paint
	body.position.y = 0.78
	vehicle.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.65,0.72,2.05)
	cabin.mesh = cabin_mesh
	cabin.material_override = glass
	cabin.position = Vector3(0,1.43,-0.15)
	vehicle.add_child(cabin)
	for x in [-1.12,1.12]:
		for z in [-1.35,1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.42
			wheel_mesh.bottom_radius = 0.42
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.material_override = rubber
			wheel.rotation.z = PI*0.5
			wheel.position = Vector3(x,0.48,z)
			vehicle.add_child(wheel)
	var headlamp := StandardMaterial3D.new()
	headlamp.albedo_color = Color(0.92,0.95,0.88)
	headlamp.emission_enabled = true
	headlamp.emission = Color(0.7,0.75,0.65)
	for x in [-0.72,0.72]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.42,0.18,0.08)
		lamp.mesh = lamp_mesh
		lamp.material_override = headlamp
		lamp.position = Vector3(x,0.88,2.16)
		vehicle.add_child(lamp)

func _add_destination_piece(parent: Node3D, piece_size: Vector3, piece_position: Vector3, material: Material, solid: bool) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = piece_size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = piece_position
	parent.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = piece_size
		collision.shape = shape
		collision.position = piece_position
		parent.add_child(collision)

func _create_open_landmark(location: Dictionary, centre: Vector2, kind: String) -> void:
	var landmark := Node3D.new()
	landmark.name = "Landmark_" + str(location.id)
	landmark.position = Vector3(centre.x, 0.0, centre.y)
	landmark.add_to_group("city_locations")
	add_child(landmark)
	if kind == "plaza":
		var platform := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 7.0
		disc.bottom_radius = 7.0
		disc.height = 0.18
		platform.mesh = disc
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.48, 0.51, 0.49)
		platform.material_override = stone
		platform.position.y = 0.12
		landmark.add_child(platform)
	else:
		for i in range(5):
			var tree := MeshInstance3D.new()
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.22
			trunk.bottom_radius = 0.32
			trunk.height = 2.2
			tree.mesh = trunk
			var bark := StandardMaterial3D.new()
			bark.albedo_color = Color(0.3, 0.19, 0.12)
			tree.material_override = bark
			tree.position = Vector3(float(i - 2) * 3.0, 1.1, 0.0)
			landmark.add_child(tree)
			var crown := MeshInstance3D.new()
			var foliage := SphereMesh.new()
			foliage.radius = 1.7
			foliage.height = 3.2
			crown.mesh = foliage
			var green := StandardMaterial3D.new()
			green.albedo_color = Color(0.16, 0.38, 0.2)
			crown.material_override = green
			crown.position = tree.position + Vector3(0, 1.8, 0)
			landmark.add_child(crown)
	_create_location_entrance(location)

func _create_location_entrance(location: Dictionary) -> void:
	var target: Vector2 = location.position
	var entrance := Area3D.new()
	entrance.name = "Entrance_" + str(location.id)
	entrance.position = Vector3(target.x, 0.0, target.y)
	entrance.add_to_group("city_location_entrances")
	var trigger := CollisionShape3D.new()
	var trigger_shape := SphereShape3D.new()
	trigger_shape.radius = 2.8
	trigger.shape = trigger_shape
	trigger.position.y = 1.0
	entrance.add_child(trigger)
	entrance.body_entered.connect(_on_city_location_entered.bind(location))
	add_child(entrance)

	var marker := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.0
	ring.height = 0.08
	marker.mesh = ring
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(0.18, 0.78, 0.72)
	marker_material.emission_enabled = true
	marker_material.emission = Color(0.05, 0.35, 0.3)
	marker.material_override = marker_material
	marker.position = Vector3(target.x, 0.12, target.y)
	add_child(marker)

func _on_city_location_entered(body: Node3D, location: Dictionary) -> void:
	if body == GameState.player:
		GameState.set_notice("You arrived at %s in %s." % [location.name, location.district])

func _create_player() -> void:
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 0.2, 9)
	add_child(player)
	GameState.set_player(player)

func _spawn_released_npcs() -> void:
	for record in GameState.take_released_npcs():
		var restored_position: Vector3 = record.get("position", Vector3(0, 0, 0))
		var npc_id := str(record.get("id", "released_resident"))
		var npc_name := str(record.get("name", "Former inmate"))
		var asset_id := str(record.get("asset", "casual-woman"))
		_add_npc(npc_id, npc_name, restored_position, Color.WHITE)
		var residents := get_tree().get_nodes_in_group("talkable_npcs")
		if not residents.is_empty():
			var restored: Node = residents.back()
			restored.set("character_asset_id", asset_id)
			if restored.has_method("_load_character_model"):
				restored.call("_load_character_model")
		GameState.set_notice("%s has been released from City Correctional Facility and returned to the city." % npc_name)

func _create_npcs() -> void:
	_add_npc("maya", "Maya", Vector3(5, 0, 9), Color(0.82, 0.36, 0.52))
	_add_npc("stranger_1", "Daniel", Vector3(-8, 0, 7), Color(0.25, 0.58, 0.82))
	_add_npc("stranger_2", "Amina", Vector3(9, 0, -8), Color(0.72, 0.62, 0.28))
	_add_npc("stranger_3", "David", Vector3(-12, 0, -9), Color(0.36, 0.72, 0.48))
	_add_npc("stranger_4", "Sarah", Vector3(16, 0, 12), Color(0.76, 0.42, 0.64))
	_add_npc("stranger_5", "Ibrahim", Vector3(-18, 0, 14), Color(0.34, 0.58, 0.74))
	_add_npc("stranger_6", "Grace", Vector3(14, 0, -18), Color(0.68, 0.54, 0.3))
	_add_npc("stranger_7", "Leo", Vector3(-20, 0, -16), Color(0.42, 0.68, 0.48))
	_add_npc("brad", "Brad", Vector3(3, 0, 13), Color(0.22, 0.52, 0.88))

	# Additional everyday residents use the same rig-compatible locomotion pipeline.
	# Each entry selects a distinct licensed character outfit/model from CharacterAssets.
	_add_npc("resident_01", "Chika", Vector3(-35, 0, 12), Color.WHITE, "woman-summer-dress")
	_add_npc("resident_02", "Yusuf", Vector3(35, 0, -12), Color.WHITE, "man-hoodie")
	_add_npc("resident_03", "Tunde", Vector3(12, 0, 35), Color.WHITE, "man-flannel-shirt")
	_add_npc("resident_04", "Zara", Vector3(-12, 0, -35), Color.WHITE, "woman-denim-jacket")
	_add_npc("resident_05", "Samuel", Vector3(-55, 0, 10), Color.WHITE, "man-with-backpack")
	_add_npc("resident_06", "Fatima", Vector3(55, 0, -10), Color.WHITE, "woman-puffer-jacket")
	_add_npc("resident_07", "Kemi", Vector3(10, 0, 55), Color.WHITE, "woman-tracksuit")
	_add_npc("resident_08", "Emeka", Vector3(-10, 0, -55), Color.WHITE, "man-shorts-cap")
	_add_npc("resident_09", "Aisha", Vector3(30, 0, 35), Color.WHITE, "woman-dungarees")
	_add_npc("resident_10", "Peter", Vector3(-30, 0, -35), Color.WHITE, "man-polo-shirt")
	_add_npc("resident_11", "Hauwa", Vector3(35, 0, -30), Color.WHITE, "woman-oversized-sweater")
	_add_npc("resident_12", "Kunle", Vector3(-35, 0, 30), Color.WHITE, "older-man-cardigan")

	# Prison residents and officers populate the separate correctional campus.
	_add_npc("guard_01", "Officer Bello", Vector3(-25, 0, 132), Color.WHITE, "soldier")
	_add_npc("guard_02", "Officer Nwosu", Vector3(25, 0, 132), Color.WHITE, "soldier")
	_add_npc("guard_03", "Officer Okafor", Vector3(0, 0, 165), Color.WHITE, "business-man")
	_add_npc("inmate_01", "Chinedu", Vector3(-12, 0, 116), Color.WHITE, "casual-man")
	_add_npc("inmate_02", "Binta", Vector3(12, 0, 116), Color.WHITE, "casual-woman")
	_add_npc("inmate_03", "Musa", Vector3(-8, 0, 145), Color.WHITE, "construction-worker")
	_add_npc("inmate_04", "Grace", Vector3(8, 0, 145), Color.WHITE, "casual-woman")
	for prison_npc_id in ["guard_01", "guard_02", "guard_03", "inmate_01", "inmate_02", "inmate_03", "inmate_04"]:
		for prison_npc in get_tree().get_nodes_in_group("talkable_npcs"):
			if str(prison_npc.get("npc_id")) == prison_npc_id:
				prison_npc.set("wander_radius", 3.5 if prison_npc_id.begins_with("guard") else 5.5)
				prison_npc.set("wander_speed", 1.0 if prison_npc_id.begins_with("guard") else 1.2)
				prison_npc.set("is_in_prison", true)
				prison_npc.set("crime_event_timer", 99999.0)
				break

func _add_npc(npc_id: String, npc_name: String, npc_position: Vector3, _color: Color, character_asset_override: String = "") -> void:
	var npc := CharacterBody3D.new()
	npc.set_script(NPC_SCRIPT)
	npc.set("npc_id", npc_id)
	npc.set("npc_name", npc_name)
	var character_id := "casual-woman"
	if npc_id == "brad":
		character_id = "man-polo-shirt"
	match npc_id:
		"stranger_1":
			character_id = "casual-man"
		"stranger_2":
			character_id = "doctor"
		"stranger_3":
			character_id = "construction-worker"
		"stranger_4":
			character_id = "business-woman"
		"stranger_5":
			character_id = "business-man"
		"stranger_6":
			character_id = "runner-woman"
		"stranger_7":
			character_id = "soldier"
	if not character_asset_override.is_empty():
		character_id = character_asset_override
	npc.set("character_asset_id", character_id)
	if npc_id == "brad":
		npc.set("is_companion", GameState.brad_is_companion)
		npc.set("health", 100)
		npc.set("max_health", 100)
		npc.set("hit_damage_received", 5)
		npc.add_to_group("brad")
		if GameState.brad_meeting_active:
			npc.set("is_meeting", true)
			npc.set("meeting_target", GameState.brad_meeting_target)
	npc.position = npc_position
	if npc_id == "brad" and GameState.brad_meeting_arrived:
		npc.position = GameState.brad_meeting_target
	add_child(npc)
	if npc_id == "brad" and GameState.active_protagonist_id == "brad":
		npc.visible = false
		npc.set_physics_process(false)
		npc.set_process(false)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.88
	npc.add_child(collision)
	var name_tag := Label3D.new()
	name_tag.text = npc_name
	name_tag.position.y = 2.15
	name_tag.font_size = 26
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	npc.add_child(name_tag)

func _create_objective_marker() -> void:
	objective_marker = Node3D.new()
	objective_marker.position = GameState.objective_position
	add_child(objective_marker)
	var marker := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.75
	cylinder.bottom_radius = 0.75
	cylinder.height = 0.12
	marker.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.78, 0.18)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.55, 0.05)
	marker.material_override = material
	marker.position.y = 0.12
	objective_marker.add_child(marker)
	var tag := Label3D.new()
	tag.text = "MISSION / WORK OBJECTIVE"
	tag.position.y = 1.6
	tag.font_size = 28
	tag.modulate = Color(1.0, 0.82, 0.28)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	objective_marker.add_child(tag)

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GameHUD"
	add_child(layer)
	var top := PanelContainer.new()
	top.position = Vector2(16, 16)
	top.custom_minimum_size = Vector2(390, 104)
	layer.add_child(top)
	var top_column := VBoxContainer.new()
	top.add_child(top_column)
	var heading := Label.new()
	heading.text = "INFINITY CITY  •  FRANKLIN"
	heading.add_theme_font_size_override("font_size", 18)
	top_column.add_child(heading)
	mission_label = Label.new()
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_label.custom_minimum_size = Vector2(360, 42)
	top_column.add_child(mission_label)
	notice_label = Label.new()
	notice_label.position = Vector2(16, 132)
	notice_label.custom_minimum_size = Vector2(520, 72)
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(notice_label)
	navigation_label = Label.new()
	navigation_label.position = Vector2(16, 205)
	navigation_label.custom_minimum_size = Vector2(340, 44)
	navigation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(navigation_label)
	performance_label = Label.new()
	performance_label.position = Vector2(16, 265)
	performance_label.text = "FPS --  •  NODES --"
	performance_label.add_theme_font_size_override("font_size", 13)
	layer.add_child(performance_label)
	combat_status_label = Label.new()
	combat_status_label.position = Vector2(16, 320)
	combat_status_label.custom_minimum_size = Vector2(340, 42)
	combat_status_label.text = "COMBAT  •  Tap a character to aim"
	layer.add_child(combat_status_label)
	world_clock_label = Label.new()
	world_clock_label.position = Vector2(1000, 650)
	world_clock_label.custom_minimum_size = Vector2(250, 34)
	world_clock_label.text = "DAY %02d  •  %s" % [GameState.world_day, GameState.get_game_clock_text()]
	world_clock_label.add_theme_font_size_override("font_size", 16)
	world_clock_label.add_theme_color_override("font_color", Color(0.94, 0.82, 0.52))
	layer.add_child(world_clock_label)
	var phone_button := Button.new()
	phone_button.text = "PHONE"
	phone_button.position = Vector2(1080, 18)
	phone_button.custom_minimum_size = Vector2(170, 54)
	phone_button.pressed.connect(_toggle_phone)
	layer.add_child(phone_button)
	drive_button = Button.new()
	drive_button.text = "DRIVE CAR"
	drive_button.position = Vector2(1080, 146)
	drive_button.custom_minimum_size = Vector2(170, 54)
	drive_button.visible = false
	drive_button.pressed.connect(_toggle_vehicle_entry)
	layer.add_child(drive_button)
	exit_vehicle_button = Button.new()
	exit_vehicle_button.text = "EXIT CAR"
	exit_vehicle_button.position = Vector2(1080, 146)
	exit_vehicle_button.custom_minimum_size = Vector2(170, 54)
	exit_vehicle_button.visible = false
	exit_vehicle_button.pressed.connect(_exit_owned_vehicle)
	layer.add_child(exit_vehicle_button)
	var map_button := Button.new()
	map_button.text = "MAP"
	map_button.position = Vector2(1080, 82)
	map_button.custom_minimum_size = Vector2(170, 54)
	map_button.pressed.connect(_toggle_map)
	layer.add_child(map_button)
	var minimap_panel := PanelContainer.new()
	minimap_panel.name = "FixedMinimapFrame"
	minimap_panel.position = Vector2(16, 350)
	minimap_panel.custom_minimum_size = Vector2(188, 188)
	minimap_panel.size = Vector2(188, 188)
	minimap_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(minimap_panel)
	minimap_view = Control.new()
	minimap_view.name = "FixedMinimap"
	minimap_view.set_script(load("res://scripts/map_view.gd"))
	minimap_view.custom_minimum_size = Vector2(176, 176)
	minimap_view.size = Vector2(176, 176)
	minimap_view.set("zoom", 0.82)
	minimap_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_panel.add_child(minimap_view)
	minimap_view.destination_selected.connect(_set_navigation_destination)
	map_panel = PanelContainer.new()
	map_panel.position = Vector2(250, 58)
	map_panel.custom_minimum_size = Vector2(780, 600)
	map_panel.size = Vector2(780, 600)
	map_panel.visible = false
	layer.add_child(map_panel)
	var map_column := VBoxContainer.new()
	map_panel.add_child(map_column)
	var map_heading := Label.new()
	map_heading.text = "CITY MAP  •  EXPLORE DISTRICTS & SET DESTINATION"
	map_heading.add_theme_font_size_override("font_size", 20)
	map_column.add_child(map_heading)
	var map_content := HBoxContainer.new()
	map_column.add_child(map_content)
	map_view = Control.new()
	map_view.set_script(load("res://scripts/map_view.gd"))
	map_view.custom_minimum_size = Vector2(430, 430)
	map_content.add_child(map_view)
	map_view.destination_selected.connect(_set_navigation_destination)
	var places_scroll := ScrollContainer.new()
	places_scroll.custom_minimum_size = Vector2(220, 430)
	places_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	places_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	places_scroll.gui_input.connect(_on_places_scroll_input.bind(places_scroll))
	map_content.add_child(places_scroll)
	var places_column := VBoxContainer.new()
	places_column.custom_minimum_size.x = 210
	places_scroll.add_child(places_column)
	var places_heading := Label.new()
	places_heading.text = "DISCOVER PLACES"
	places_column.add_child(places_heading)
	for location in MAP_SCRIPT.LOCATIONS:
		var place_button := Button.new()
		place_button.text = "%s  ·  %s" % [location.name, location.district]
		place_button.custom_minimum_size = Vector2(200, 46)
		place_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		place_button.pressed.connect(_set_navigation_destination.bind(location))
		places_column.add_child(place_button)
	var map_close := Button.new()
	map_close.text = "CLOSE MAP"
	map_close.pressed.connect(_toggle_map)
	map_column.add_child(map_close)
	phone_panel = preload("res://scripts/phone_ui.gd").new() as PanelContainer
	phone_panel.name = "InfinitySmartphone"
	phone_panel.position = Vector2(870, 58)
	phone_panel.custom_minimum_size = Vector2(370, 590)
	phone_panel.size = Vector2(370, 590)
	phone_panel.visible = false
	layer.add_child(phone_panel)
	phone_panel.connect("map_requested", _toggle_map)

func _on_character_download_status(message: String) -> void:
	GameState.set_notice(message)

func _refresh_hud() -> void:
	if is_instance_valid(mission_label):
		mission_label.text = GameState.get_mission_text()
		notice_label.text = GameState.notice
	if is_instance_valid(phone_panel):
		phone_panel.call("refresh")

func _interact_with_nearest_npc() -> void:
	if not is_instance_valid(GameState.player):
		return
	var nearest_npc: Node3D
	var npc_distance := 3.5
	for candidate in get_tree().get_nodes_in_group("talkable_npcs"):
		if not is_instance_valid(candidate):
			continue
		var distance: float = candidate.global_position.distance_to(GameState.player.global_position)
		if distance < npc_distance:
			npc_distance = distance
			nearest_npc = candidate
	if nearest_npc:
		GameState.talk_to_npc(nearest_npc)
		return
	var nearest_location: Dictionary = {}
	var location_distance := 5.5
	var player_position := Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	for location in MAP_SCRIPT.LOCATIONS:
		var target: Vector2 = location.position
		var distance := player_position.distance_to(target)
		if distance < location_distance:
			location_distance = distance
			nearest_location = location
	if not nearest_location.is_empty():
		GameState.interact_with_location(str(nearest_location.id))
	else:
		GameState.set_notice("Move closer to a person or a marked destination to interact.")


func _set_navigation_destination(location: Dictionary) -> void:
	navigation_destination = location
	if is_instance_valid(map_view):
		map_view.set_destination(location)
	GameState.set_notice("GPS destination set: %s, %s." % [location.name, location.district])
	_toggle_map()

func _sync_objective_navigation() -> void:
	var next_destination: Dictionary = {}
	if GameState.money_favour_active:
		next_destination = {"id":"money_favour","name":"Contact's Favour","district":"Central District","position":Vector2(GameState.money_favour_target.x, GameState.money_favour_target.z)}
	elif GameState.hospital_service_stage == 1 or GameState.hospital_service_stage == 3:
		next_destination = {"id":"hospital_debt_service","name":"Hospital Community Service","district":"Old Town","position":Vector2(-70.0,-45.0)}
	elif GameState.hospital_service_stage == 2:
		next_destination = {"id":"hospital_supply_pickup","name":"Collect Hospital Supplies","district":"Riverside District","position":Vector2(70.0,45.0)}
	elif GameState.brad_meeting_active or GameState.brad_meeting_arrived:
		next_destination = {"id":"brad_meeting","name":"Meet Brad","district":"Agreed Meeting Point","position":Vector2(GameState.brad_meeting_target.x,GameState.brad_meeting_target.z)}
	elif GameState.contract_stage == 1:
		next_destination = {"id":"special_contract","name":"Contract Objective","district":"Central District","position":Vector2(GameState.contract_target.x, GameState.contract_target.z)}
	elif GameState.shift_active and GameState.job_delivery_stage == 1:
		next_destination = {"id":"work_delivery","name":"Work Delivery","district":"Central District","position":Vector2(GameState.active_job_target.x,GameState.active_job_target.z)}
	elif GameState.shift_active and GameState.job_delivery_stage == 2:
		var workplace_ids := {"metro":"metro_office","bank":"city_bank","market":"riverside_market","hospital":"old_town_hospital"}
		var workplace_id := str(workplace_ids.get(GameState.employer_id,""))
		for location in MAP_SCRIPT.LOCATIONS:
			if str(location.id) == workplace_id:
				next_destination = location
				break
	elif GameState.side_mission_stage == 1:
		next_destination = {"id":"daniel_phone","name":"Daniel's Lost Phone","district":"Central District","position":Vector2(GameState.side_mission_target.x,GameState.side_mission_target.z)}
	elif GameState.side_mission_stage == 2:
		var daniel_position := Vector2(-8,7)
		if is_instance_valid(GameState.side_mission_contact):
			daniel_position = Vector2(GameState.side_mission_contact.global_position.x,GameState.side_mission_contact.global_position.z)
		next_destination = {"id":"return_to_daniel","name":"Return to Daniel","district":"Central District","position":daniel_position}
	elif GameState.mission_stage == 1:
		next_destination = {"id":"lost_parcel","name":"Maya's Lost Parcel","district":"Central District","position":Vector2(GameState.objective_position.x,GameState.objective_position.z)}
	elif GameState.mission_stage == 2:
		var maya_position := Vector2(5,9)
		if is_instance_valid(GameState.mission_contact):
			maya_position = Vector2(GameState.mission_contact.global_position.x,GameState.mission_contact.global_position.z)
		next_destination = {"id":"return_to_maya","name":"Return to Maya","district":"Central District","position":maya_position}
	if not next_destination.is_empty():
		if str(navigation_destination.get("id","")) != str(next_destination.id):
			navigation_destination = next_destination
			if is_instance_valid(map_view):
				map_view.set_destination(navigation_destination)
	elif str(navigation_destination.get("id","")) in ["work_delivery","lost_parcel","return_to_maya","daniel_phone","return_to_daniel","special_contract","money_favour","hospital_debt_service","hospital_supply_pickup","brad_meeting"]:
		navigation_destination = {}
		if is_instance_valid(map_view):
			map_view.set_destination({})

func _update_navigation_guidance() -> void:
	if not is_instance_valid(navigation_label):
		return
	if navigation_destination.is_empty() or not is_instance_valid(GameState.player):
		navigation_label.text = "GPS  •  No destination selected. Open MAP to discover places."
		return
	var target: Vector2 = navigation_destination.position
	var current := Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var route := _build_navigation_route(current, target)
	var route_distance := 0.0
	for i in range(route.size() - 1):
		route_distance += route[i].distance_to(route[i + 1])
	var next_waypoint: Vector2 = route[1] if route.size() > 1 else target
	var direction := next_waypoint - current
	var bearing := "N"
	if absf(direction.x) > absf(direction.y):
		bearing = "E" if direction.x > 0.0 else "W"
	else:
		bearing = "S" if direction.y > 0.0 else "N"
	var district := str(navigation_destination.district)
	navigation_label.text = "GPS  •  %s  •  %dm  •  Head %s" % [navigation_destination.name, roundi(route_distance), bearing]
	if route_distance < 3.0:
		navigation_label.text = "ARRIVED  •  %s (%s)" % [navigation_destination.name, district]

func _build_navigation_route(start: Vector2, target: Vector2) -> PackedVector2Array:
	var roads := [-60.0, -30.0, 0.0, 30.0, 60.0]
	var start_road := Vector2(_nearest_road_coordinate(start.x, roads), _nearest_road_coordinate(start.y, roads))
	var target_road := Vector2(_nearest_road_coordinate(target.x, roads), _nearest_road_coordinate(target.y, roads))
	var route := PackedVector2Array([start])
	var start_approach := Vector2(start_road.x, start.y)
	if route[route.size() - 1].distance_to(start_approach) > 0.5:
		route.append(start_approach)
	if route[route.size() - 1].distance_to(start_road) > 0.5:
		route.append(start_road)
	var horizontal_turn := Vector2(target_road.x, start_road.y)
	if route[route.size() - 1].distance_to(horizontal_turn) > 0.5:
		route.append(horizontal_turn)
	if route[route.size() - 1].distance_to(target_road) > 0.5:
		route.append(target_road)
	var target_approach := Vector2(target_road.x, target.y)
	if route[route.size() - 1].distance_to(target_approach) > 0.5:
		route.append(target_approach)
	if route[route.size() - 1].distance_to(target) > 0.5:
		route.append(target)
	return route

func _nearest_road_coordinate(value: float, roads: Array) -> float:
	var selected: float = roads[0]
	var best_distance := absf(value - selected)
	for road_value in roads:
		var candidate := absf(value - float(road_value))
		if candidate < best_distance:
			best_distance = candidate
			selected = float(road_value)
	return selected

func _toggle_map() -> void:
	if is_instance_valid(map_panel):
		map_panel.visible = not map_panel.visible
		if map_panel.visible and is_instance_valid(map_view):
			map_view.queue_redraw()

func _toggle_phone() -> void:
	if is_instance_valid(phone_panel):
		phone_panel.visible = not phone_panel.visible
		_refresh_hud()

func _create_title_marker() -> void:
	var label := Label3D.new()
	label.text = "INFINITY CITY  |  CENTRAL DISTRICT"
	label.font_size = 42
	label.modulate = Color(0.95, 0.78, 0.38)
	label.position = Vector3(0, 8, -18)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _create_mobile_controls() -> void:
	var controls := MOBILE_CONTROLS_SCENE.instantiate()
	add_child(controls)


func _unhandled_input(event: InputEvent) -> void:
	var screen_position := Vector2.ZERO
	var is_tap := false
	if event is InputEventScreenTouch and event.pressed:
		screen_position = event.position
		is_tap = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		screen_position = event.position
		is_tap = true
	if not is_tap or not is_instance_valid(GameState.player):
		return
	var camera := GameState.player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if camera == null:
		return
	var ray_origin := camera.project_ray_origin(screen_position)
	var ray_end := ray_origin + camera.project_ray_normal(screen_position) * 65.0
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider := hit.get("collider") as Node3D
	if is_instance_valid(collider) and collider.is_in_group("talkable_npcs"):
		aimed_target = collider
		if is_instance_valid(combat_status_label):
			combat_status_label.text = "AIMING  •  %s  •  4 hits to defeat" % str(collider.get("npc_name"))
		if is_instance_valid(aim_marker):
			aim_marker.visible = true
	elif is_instance_valid(combat_status_label):
		combat_status_label.text = "COMBAT  •  Tap a character to aim"

func _update_aim_marker() -> void:
	if not is_instance_valid(aimed_target) or not is_instance_valid(aimed_target.get_parent()):
		aimed_target = null
		if is_instance_valid(aim_marker):
			aim_marker.visible = false
		return
	if not is_instance_valid(aim_marker):
		aim_marker = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.48
		ring.outer_radius = 0.62
		aim_marker.mesh = ring
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(1.0, 0.18, 0.12)
		material.emission_enabled = true
		material.emission = Color(0.8, 0.06, 0.03)
		aim_marker.material_override = material
		add_child(aim_marker)
	aim_marker.visible = true
	aim_marker.global_position = aimed_target.global_position + Vector3(0, 0.12, 0)
	aim_marker.rotation.x = PI * 0.5

func _fire_at_aimed_target() -> void:
	if not is_instance_valid(aimed_target):
		return
	if GameState.equipped_weapon_id.is_empty() or int(GameState.weapon_inventory.get(GameState.equipped_weapon_id, 0)) <= 0:
		if is_instance_valid(combat_status_label):
			combat_status_label.text = "NO WEAPON  •  Buy and equip one at INFINITY ARMORY"
		shoot_cooldown = 0.3
		return
	shoot_cooldown = 0.22
	if aimed_target.has_method("take_bullet_hit"):
		aimed_target.call("take_bullet_hit", 25)
		if is_instance_valid(combat_status_label) and is_instance_valid(aimed_target):
			combat_status_label.text = "HIT  •  %s  •  %d%% health" % [str(aimed_target.get("npc_name")), int(aimed_target.get("health"))]
		_show_shot_effect(aimed_target.global_position + Vector3(0, 1.0, 0))
	else:
		aimed_target = null

func _show_shot_effect(end_position: Vector3) -> void:
	if not is_instance_valid(GameState.player):
		return
	var camera := GameState.player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if camera == null:
		return
	var start_position := camera.global_position - camera.global_transform.basis.z * 0.4
	var line := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.018
	cylinder.bottom_radius = 0.018
	cylinder.height = start_position.distance_to(end_position)
	line.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.78, 0.3)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.35, 0.08)
	line.material_override = material
	line.global_position = (start_position + end_position) * 0.5
	line.look_at(end_position, Vector3.UP)
	add_child(line)
	var timer := get_tree().create_timer(0.055)
	timer.timeout.connect(line.queue_free)


func _sync_owned_vehicle() -> void:
	if GameState.active_vehicle_id.is_empty():
		if is_instance_valid(owned_vehicle):
			owned_vehicle.queue_free()
		owned_vehicle = null
		spawned_vehicle_id = ""
		return
	if is_instance_valid(owned_vehicle) and spawned_vehicle_id != GameState.active_vehicle_id:
		owned_vehicle.queue_free()
		owned_vehicle = null
	if not is_instance_valid(owned_vehicle):
		owned_vehicle = CharacterBody3D.new()
		owned_vehicle.set_script(OWNED_VEHICLE_SCRIPT)
		owned_vehicle.name = "PlayerOwnedVehicle"
		owned_vehicle.set("vehicle_id", GameState.active_vehicle_id)
		spawned_vehicle_id = GameState.active_vehicle_id
		var vehicle_info: Dictionary = GameState.VEHICLE_CATALOG.get(GameState.active_vehicle_id, {})
		owned_vehicle.set("display_name", str(vehicle_info.get("name", "Owned Car")))
		var palette := [Color(0.12,0.32,0.62),Color(0.62,0.12,0.1),Color(0.18,0.42,0.3),Color(0.72,0.62,0.28)]
		var vehicle_index := maxi(0, GameState.VEHICLE_CATALOG.keys().find(GameState.active_vehicle_id))
		owned_vehicle.set("paint_color", palette[posmod(vehicle_index, palette.size())])
		owned_vehicle.position = Vector3(58.0, 0.0, -15.0)
		owned_vehicle.set("locked", GameState.car_is_locked)
		add_child(owned_vehicle)
	if is_instance_valid(drive_button):
		var driving := is_instance_valid(owned_vehicle.get("driver"))
		var close_to_car := GameState.player.global_position.distance_to(owned_vehicle.global_position) <= 7.0 if is_instance_valid(GameState.player) else false
		drive_button.visible = close_to_car and not driving
		exit_vehicle_button.visible = driving

func _toggle_vehicle_entry() -> void:
	if not is_instance_valid(owned_vehicle) or not is_instance_valid(GameState.player):
		return
	owned_vehicle.call("enter_vehicle", GameState.player, self)
	_sync_owned_vehicle()

func _exit_owned_vehicle() -> void:
	if is_instance_valid(owned_vehicle):
		owned_vehicle.call("exit_vehicle")
	_sync_owned_vehicle()

func _on_places_scroll_input(event: InputEvent, scroll: ScrollContainer) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			places_scroll_touch_index = event.index
		elif event.index == places_scroll_touch_index:
			places_scroll_touch_index = -1
	elif event is InputEventScreenDrag and event.index == places_scroll_touch_index:
		scroll.scroll_vertical = clampi(scroll.scroll_vertical - roundi(event.relative.y), 0, int(scroll.get_v_scroll_bar().max_value))
		get_viewport().set_input_as_handled()
