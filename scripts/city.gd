extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const MOBILE_CONTROLS_SCENE: PackedScene = preload("res://scenes/mobile_controls.tscn")

var building_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	_create_lighting()
	_create_materials()
	_create_ground()
	_create_roads()
	_create_buildings()
	_create_player()
	_create_mobile_controls()
	_create_title_marker()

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
	var colors := [
		Color(0.16, 0.24, 0.34),
		Color(0.23, 0.31, 0.42),
		Color(0.34, 0.38, 0.46),
		Color(0.18, 0.34, 0.38),
		Color(0.39, 0.30, 0.24)
	]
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
	var lots := [
		Vector3(-22, 0, -22), Vector3(22, 0, -22),
		Vector3(-22, 0, 22), Vector3(22, 0, 22),
		Vector3(-48, 0, -18), Vector3(48, 0, -18),
		Vector3(-48, 0, 18), Vector3(48, 0, 18),
		Vector3(-18, 0, -48), Vector3(18, 0, -48),
		Vector3(-18, 0, 48), Vector3(18, 0, 48)
	]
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

	_add_windows(building, size, index)

func _add_windows(parent: Node3D, size: Vector3, seed_value: int) -> void:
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
