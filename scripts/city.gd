extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const MOBILE_CONTROLS_SCENE: PackedScene = preload("res://scenes/mobile_controls.tscn")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const MAP_SCRIPT = preload("res://scripts/map_view.gd")

var building_materials: Array[StandardMaterial3D] = []
var mission_label: Label
var notice_label: Label
var phone_panel: PanelContainer
var phone_details: Label
var objective_marker: Node3D
var map_panel: PanelContainer
var map_view: Control
var navigation_label: Label
var navigation_destination: Dictionary = {}

func _ready() -> void:
	_setup_input_actions()
	_create_lighting()
	_create_materials()
	_create_ground()
	_create_roads()
	_create_buildings()
	_create_player()
	_create_npcs()
	_create_objective_marker()
	_create_mobile_controls()
	_create_title_marker()
	_create_hud()
	GameState.hud_updated.connect(_refresh_hud)
	_refresh_hud()

func _process(_delta: float) -> void:
	if is_instance_valid(objective_marker):
		objective_marker.visible = GameState.mission_stage == 1
	if Input.is_action_just_pressed("interact"):
		_interact_with_nearest_npc()
	if Input.is_action_just_pressed("phone"):
		_toggle_phone()
	_update_navigation_guidance()

func _setup_input_actions() -> void:
	_add_key_action("interact", KEY_E)
	_add_key_action("phone", KEY_TAB)

func _add_key_action(action_name: String, key: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action_name, event)

func _create_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.56, 0.72)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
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
	plane.size = Vector2(180.0, 180.0)
	mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.19, 0.17)
	material.roughness = 1.0
	mesh.material_override = material
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(180.0, 0.2, 180.0)
	collision.shape = shape
	collision.position.y = -0.1
	ground.add_child(collision)

func _create_roads() -> void:
	_add_road(Vector3(0, 0.015, 0), Vector3(180, 0.03, 12))
	_add_road(Vector3(0, 0.02, 0), Vector3(12, 0.04, 180))
	for x in [-60.0, -30.0, 30.0, 60.0]:
		_add_road(Vector3(x, 0.025, 0), Vector3(7, 0.05, 180))
	for z in [-60.0, -30.0, 30.0, 60.0]:
		_add_road(Vector3(0, 0.03, z), Vector3(180, 0.06, 7))
	_add_road_markings()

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

func _create_player() -> void:
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 0.2, 9)
	add_child(player)
	GameState.set_player(player)

func _create_npcs() -> void:
	_add_npc("maya", "Maya", Vector3(5, 0, 9), Color(0.82, 0.36, 0.52))
	_add_npc("stranger_1", "Daniel", Vector3(-8, 0, 7), Color(0.25, 0.58, 0.82))
	_add_npc("stranger_2", "Amina", Vector3(9, 0, -8), Color(0.72, 0.62, 0.28))
	_add_npc("stranger_3", "David", Vector3(-12, 0, -9), Color(0.36, 0.72, 0.48))

func _add_npc(npc_id: String, npc_name: String, npc_position: Vector3, _color: Color) -> void:
	var npc := StaticBody3D.new()
	npc.set_script(NPC_SCRIPT)
	npc.set("npc_id", npc_id)
	npc.set("npc_name", npc_name)
	npc.position = npc_position
	add_child(npc)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.88
	npc.add_child(collision)

	var model_path := "res://assets/characters/young_black_woman.glb"
	match npc_id:
		"stranger_1":
			model_path = "res://assets/characters/realistic_human_male.glb"
		"stranger_2":
			model_path = "res://assets/characters/young_black_woman.glb"
		"stranger_3":
			model_path = "res://assets/characters/young_black_man.glb"
	var packed := load(model_path) as PackedScene if ResourceLoader.exists(model_path) else null
	if packed != null:
		var character := packed.instantiate()
		character.name = "HumanCharacter"
		character.scale = Vector3.ONE * 0.94
		npc.add_child(character)
	else:
		push_warning("Missing human model: " + model_path + ". Run tools/download_character_assets.sh.")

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
	tag.text = "LOST PARCEL"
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
	heading.text = "INFINITY CITY  •  CENTRAL DISTRICT"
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
	var phone_button := Button.new()
	phone_button.text = "PHONE"
	phone_button.position = Vector2(1080, 18)
	phone_button.custom_minimum_size = Vector2(170, 54)
	phone_button.pressed.connect(_toggle_phone)
	layer.add_child(phone_button)
	var map_button := Button.new()
	map_button.text = "MAP"
	map_button.position = Vector2(1080, 82)
	map_button.custom_minimum_size = Vector2(170, 54)
	map_button.pressed.connect(_toggle_map)
	layer.add_child(map_button)
	map_panel = PanelContainer.new()
	map_panel.position = Vector2(300, 90)
	map_panel.custom_minimum_size = Vector2(720, 540)
	map_panel.visible = false
	layer.add_child(map_panel)
	var map_column := VBoxContainer.new()
	map_panel.add_child(map_column)
	var map_heading := Label.new()
	map_heading.text = "CITY MAP  •  EXPLORE DISTRICTS & SET DESTINATION"
	map_heading.add_theme_font_size_override("font_size", 20)
	map_column.add_child(map_heading)
	map_view = Control.new()
	map_view.set_script(load("res://scripts/map_view.gd"))
	var map_content := HBoxContainer.new()
	map_column.add_child(map_content)
	map_view = Control.new()
	map_view.set_script(load("res://scripts/map_view.gd"))
	map_view.custom_minimum_size = Vector2(430, 430)
	map_content.add_child(map_view)
	map_view.destination_selected.connect(_set_navigation_destination)
	var places_column := VBoxContainer.new()
	places_column.custom_minimum_size = Vector2(220, 0)
	map_content.add_child(places_column)
	var places_heading := Label.new()
	places_heading.text = "DISCOVER PLACES"
	places_column.add_child(places_heading)
	for location in MAP_SCRIPT.LOCATIONS:
		var place_button := Button.new()
		place_button.text = "%s  ·  %s" % [location.name, location.district]
		place_button.custom_minimum_size.y = 38
		place_button.pressed.connect(_set_navigation_destination.bind(location))
		places_column.add_child(place_button)
	var map_close := Button.new()
	map_close.text = "CLOSE MAP"
	map_close.pressed.connect(_toggle_map)
	map_column.add_child(map_close)
	phone_panel = PanelContainer.new()
	phone_panel.position = Vector2(870, 82)
	phone_panel.custom_minimum_size = Vector2(380, 440)
	phone_panel.visible = false
	layer.add_child(phone_panel)
	var phone_column := VBoxContainer.new()
	phone_panel.add_child(phone_column)
	var phone_title := Label.new()
	phone_title.text = "MY PHONE"
	phone_title.add_theme_font_size_override("font_size", 24)
	phone_column.add_child(phone_title)
	phone_details = Label.new()
	phone_details.text = "INFINITY MOBILE\nWallet\nMessages\nContacts\nJobs\nMap\n\nMore apps will unlock as the city grows."
	phone_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_column.add_child(phone_details)
	var jobs_button := Button.new()
	jobs_button.text = "JOBS — QUICK DELIVERY ($75)"
	jobs_button.pressed.connect(GameState.accept_delivery_job)
	phone_column.add_child(jobs_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(_toggle_phone)
	phone_column.add_child(close_button)

func _refresh_hud() -> void:
	if is_instance_valid(mission_label):
		mission_label.text = GameState.get_mission_text()
		notice_label.text = GameState.notice
	if is_instance_valid(phone_details):
		phone_details.text = "INFINITY MOBILE\nWallet: $%d\nLevel: %d  |  XP: %d\nContacts: %d acquaintances\nJobs: Delivery board\n\nTap JOBS to take a starter delivery.\nMap: Central District" % [GameState.wallet, GameState.player_level, GameState.experience, GameState.relationships.size()]

func _interact_with_nearest_npc() -> void:
	var nearest: Node3D
	var nearest_distance := 3.5
	for candidate in get_tree().get_nodes_in_group("talkable_npcs"):
		if not is_instance_valid(candidate):
			continue
		var distance: float = candidate.global_position.distance_to(GameState.player.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	if nearest:
		GameState.talk_to_npc(nearest)
	else:
		GameState.set_notice("Move closer to someone to start a conversation.")


func _set_navigation_destination(location: Dictionary) -> void:
	navigation_destination = location
	if is_instance_valid(map_view):
		map_view.set_destination(location)
	GameState.set_notice("GPS destination set: %s, %s." % [location.name, location.district])
	_toggle_map()

func _update_navigation_guidance() -> void:
	if not is_instance_valid(navigation_label):
		return
	if navigation_destination.is_empty() or not is_instance_valid(GameState.player):
		navigation_label.text = "GPS  •  No destination selected. Open MAP to discover places."
		return
	var target: Vector2 = navigation_destination.position
	var current := Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var delta := target - current
	var distance := delta.length()
	var bearing := "N"
	if absf(delta.x) > absf(delta.y):
		bearing = "E" if delta.x > 0.0 else "W"
	else:
		bearing = "S" if delta.y > 0.0 else "N"
	if absf(delta.x) > 5.0 and absf(delta.y) > 5.0:
		bearing = ("S" if delta.y > 0.0 else "N") + ("E" if delta.x > 0.0 else "W")
	var district := str(navigation_destination.district)
	navigation_label.text = "GPS  •  %s  •  %dm  •  %s" % [navigation_destination.name, roundi(distance), bearing]
	if distance < 3.0:
		navigation_label.text = "ARRIVED  •  %s (%s)" % [navigation_destination.name, district]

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
