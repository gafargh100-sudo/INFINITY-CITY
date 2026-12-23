extends Control

signal destination_selected(location: Dictionary)

const LOCATIONS := [
	{"id":"central_plaza","name":"Central Plaza","district":"Central District","category":"Landmark","position":Vector2(0, 0)},
	{"id":"maya_home","name":"Maya's Street","district":"Central District","category":"People","position":Vector2(5, 9)},
	{"id":"city_bank","name":"Infinity City Bank","district":"Financial Quarter","category":"Bank","position":Vector2(48, -42)},
	{"id":"metro_office","name":"Metro Careers Office","district":"Financial Quarter","category":"Jobs","position":Vector2(30, -54)},
	{"id":"university","name":"City University","district":"University District","category":"Education","position":Vector2(-18, 62)},
	{"id":"student_square","name":"Student Square","district":"University District","category":"Landmark","position":Vector2(18, 48)},
	{"id":"riverside_market","name":"Riverside Market","district":"Riverside District","category":"Shopping","position":Vector2(62, 18)},
	{"id":"riverside_park","name":"Riverside Park","district":"Riverside District","category":"Park","position":Vector2(72, 48)},
	{"id":"old_town_hospital","name":"Old Town Hospital","district":"Old Town","category":"Hospital","position":Vector2(-62, -18)},
	{"id":"old_town_cafe","name":"Old Town Café","district":"Old Town","category":"Food","position":Vector2(-48, 18)}
]

var zoom: float = 2.6
var pan := Vector2.ZERO
var dragging := false
var last_pointer := Vector2.ZERO
var destination: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_destination(location: Dictionary) -> void:
	destination = location
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.055, 0.075, 0.98), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.65, 0.68), false, 2.0)
	var center := size * 0.5 + pan
	var player_pos := Vector2.ZERO
	if is_instance_valid(GameState.player):
		player_pos = Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var world_center := player_pos - pan / zoom
	_draw_districts(world_center, center)
	for road_x in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		_draw_world_rect(Vector2(road_x, 0), Vector2(5.5, 180), world_center, center, Color(0.17,0.23,0.27))
	for road_z in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		_draw_world_rect(Vector2(0, road_z), Vector2(180, 5.5), world_center, center, Color(0.17,0.23,0.27))
	for x in range(-90, 91, 15):
		var p := _world_to_map(Vector2(x, -90), world_center, center)
		draw_line(p, _world_to_map(Vector2(x, 90), world_center, center), Color(0.09,0.15,0.18), 1.0)
	for z in range(-90, 91, 15):
		var p := _world_to_map(Vector2(-90, z), world_center, center)
		draw_line(p, _world_to_map(Vector2(90, z), world_center, center), Color(0.09,0.15,0.18), 1.0)
	# Existing city buildings.
	for lot in [Vector2(-22,-22),Vector2(22,-22),Vector2(-22,22),Vector2(22,22),Vector2(-48,-18),Vector2(48,-18),Vector2(-48,18),Vector2(48,18),Vector2(-18,-48),Vector2(18,-48),Vector2(-18,48),Vector2(18,48)]:
		var p := _world_to_map(lot, world_center, center)
		draw_rect(Rect2(p - Vector2(4,4) * zoom, Vector2(8,8) * zoom), Color(0.35,0.43,0.47), true)
	# GPS route: direct guidance line until road-network routing is implemented.
	if not destination.is_empty():
		var target: Vector2 = destination.position
		draw_line(_world_to_map(player_pos, world_center, center), _world_to_map(target, world_center, center), Color(1.0,0.68,0.16), 4.0)
	for location in LOCATIONS:
		var p := _world_to_map(location.position, world_center, center)
		var is_target := not destination.is_empty() and location.id == destination.id
		draw_circle(p, 6.0 if is_target else 4.5, Color(1.0,0.68,0.16) if is_target else Color(0.35,0.82,0.76))
		if zoom >= 2.0:
			draw_string(ThemeDB.fallback_font, p + Vector2(8,-7), location.name, HORIZONTAL_ALIGNMENT_LEFT, 180, 12, Color(0.9,0.95,0.94))
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if is_instance_valid(npc):
			draw_circle(_world_to_map(Vector2(npc.global_position.x,npc.global_position.z),world_center,center),3.5,Color(0.45,0.75,1.0))
	draw_circle(center, 8.0, Color(0.18,0.65,1.0))
	draw_line(center, center + Vector2(0,-16), Color.WHITE, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(10,20), "CITY NAVIGATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9,0.96,0.96))
	draw_string(ThemeDB.fallback_font, Vector2(10,size.y-12), "YOU  •  PLACES  •  DESTINATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.82,0.9,0.9))

func _draw_districts(world_center: Vector2, map_center: Vector2) -> void:
	var districts := [
		{"name":"OLD TOWN","pos":Vector2(-60,-48)},
		{"name":"FINANCIAL QUARTER","pos":Vector2(38,-48)},
		{"name":"CENTRAL DISTRICT","pos":Vector2(-15,-15)},
		{"name":"RIVERSIDE DISTRICT","pos":Vector2(42,32)},
		{"name":"UNIVERSITY DISTRICT","pos":Vector2(-35,70)}
	]
	for district in districts:
		draw_string(ThemeDB.fallback_font, _world_to_map(district.pos,world_center,map_center), district.name, HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color(0.45,0.7,0.72,0.9))

func _draw_world_rect(world_pos: Vector2, world_size: Vector2, world_center: Vector2, map_center: Vector2, color: Color) -> void:
	var top_left := _world_to_map(world_pos - world_size * 0.5, world_center, map_center)
	draw_rect(Rect2(top_left, world_size * zoom), color, true)

func _world_to_map(world_pos: Vector2, world_center: Vector2, map_center: Vector2) -> Vector2:
	return map_center + (world_pos - world_center) * zoom

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			last_pointer = event.position
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = minf(zoom * 1.15, 5.5)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = maxf(zoom / 1.15, 0.8)
	elif event is InputEventMouseMotion and dragging:
		pan += event.position - last_pointer
		last_pointer = event.position
	elif event is InputEventScreenTouch:
		dragging = event.pressed
		last_pointer = event.position
	elif event is InputEventScreenDrag and dragging:
		pan += event.position - last_pointer
		last_pointer = event.position
	queue_redraw()
