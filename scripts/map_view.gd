extends Control

signal destination_selected(location: Dictionary)

# Every destination has a real 3D building location and a reachable entrance.
# "position" is the GPS target at the entrance; "building_position" is the structure centre.
const LOCATIONS := [
	{"id":"central_plaza","name":"Central Plaza","district":"Central District","category":"Landmark","position":Vector2(0, 0),"building_position":Vector2(0,0),"building_type":"plaza"},
	{"id":"maya_home","name":"Maya's Street","district":"Central District","category":"People","position":Vector2(70, -75),"building_position":Vector2(75,-75),"building_type":"home"},
	{"id":"player_home","name":"Your Home","district":"Residential District","category":"Home","position":Vector2(63.5, 75),"building_position":Vector2(75,75),"building_type":"player_home"},
	{"id":"city_bank","name":"Infinity City Bank","district":"Financial Quarter","category":"Bank","position":Vector2(70, -45),"building_position":Vector2(75,-45),"building_type":"bank"},
	{"id":"city_atm","name":"Infinity Bank ATM","district":"Financial Quarter","category":"ATM","position":Vector2(84, -45),"building_position":Vector2(84,-45),"building_type":"atm"},
	{"id":"hospital_atm","name":"Old Town Hospital ATM","district":"Old Town","category":"ATM","position":Vector2(-84, -45),"building_position":Vector2(-84,-45),"building_type":"atm"},
	{"id":"market_atm","name":"Riverside Market ATM","district":"Riverside District","category":"ATM","position":Vector2(84, 45),"building_position":Vector2(84,45),"building_type":"atm"},
	{"id":"metro_office","name":"Metro Careers Office","district":"Financial Quarter","category":"Jobs","position":Vector2(70, 15),"building_position":Vector2(75,15),"building_type":"office"},
	{"id":"university","name":"City University","district":"University District","category":"Education","position":Vector2(-70, 45),"building_position":Vector2(-75,45),"building_type":"university"},
	{"id":"student_square","name":"Student Square","district":"University District","category":"Landmark","position":Vector2(-45, 64),"building_position":Vector2(-45,75),"building_type":"plaza"},
	{"id":"riverside_market","name":"Riverside Market","district":"Riverside District","category":"Shopping","position":Vector2(70, 45),"building_position":Vector2(75,45),"building_type":"market"},
	{"id":"riverside_park","name":"Riverside Park","district":"Riverside District","category":"Park","position":Vector2(45, 64),"building_position":Vector2(45,75),"building_type":"park"},
	{"id":"old_town_hospital","name":"Old Town Hospital","district":"Old Town","category":"Hospital","position":Vector2(-70, -45),"building_position":Vector2(-75,-45),"building_type":"hospital"},
	{"id":"old_town_cafe","name":"Old Town Café","district":"Old Town","category":"Food","position":Vector2(-70, -75),"building_position":Vector2(-75,-75),"building_type":"cafe"},
	{"id":"weapons_store","name":"INFINITY ARMORY","district":"West Market District","category":"Weapons Shop","position":Vector2(-66.5, -15),"building_position":Vector2(-75,-15),"building_type":"weapons"},
	{"id":"car_dealership","name":"INFINITY MOTORS","district":"Financial Quarter","category":"Car Dealership","position":Vector2(63.5, -15),"building_position":Vector2(75,-15),"building_type":"dealership"},
	{"id":"city_prison","name":"City Correctional Facility","district":"Correctional District","category":"Justice","position":Vector2(-80, 102.6),"building_position":Vector2(-80,120),"building_type":"prison"},
	{"id":"home_west_market","name":"West Market Apartments","district":"West Market District","category":"Resident Home","position":Vector2(-78, 17),"building_position":Vector2(-78,12),"building_type":"home"},
	{"id":"home_financial_quarter","name":"Financial Quarter Flats","district":"Financial Quarter","category":"Resident Home","position":Vector2(78, -7),"building_position":Vector2(78,-12),"building_type":"home"},
	{"id":"home_riverside","name":"Riverside Family House","district":"Riverside District","category":"Resident Home","position":Vector2(48, 83),"building_position":Vector2(48,78),"building_type":"home"},
	{"id":"home_old_town","name":"Old Town Terrace","district":"Old Town","category":"Resident Home","position":Vector2(-12, -73),"building_position":Vector2(-12,-78),"building_type":"home"},
	{"id":"home_central","name":"Central District Apartments","district":"Central District","category":"Resident Home","position":Vector2(78, 47),"building_position":Vector2(78,42),"building_type":"home"},
	{"id":"home_university","name":"University Staff Housing","district":"University District","category":"Resident Home","position":Vector2(-78, 47),"building_position":Vector2(-78,42),"building_type":"home"},
	{"id":"taxi_rank_central","name":"Central Taxi Rank","district":"Central District","category":"Transport","position":Vector2(3, 14),"building_position":Vector2(3,14),"building_type":"taxi"},
	{"id":"taxi_rank_west","name":"West Market Taxi Rank","district":"West Market District","category":"Transport","position":Vector2(-58, 9),"building_position":Vector2(-58,9),"building_type":"taxi"},
	{"id":"taxi_rank_financial","name":"Financial Quarter Taxi Rank","district":"Financial Quarter","category":"Transport","position":Vector2(58, -9),"building_position":Vector2(58,-9),"building_type":"taxi"},
	{"id":"infinity_mall","name":"Infinity Mall","district":"Innovation Park","category":"Shopping","position":Vector2(-45, -111),"building_position":Vector2(-45,-120),"building_type":"mall","venue":true,"color":Color(0.20, 0.45, 0.70)},
	{"id":"city_library","name":"City Library","district":"Innovation Park","category":"Education","position":Vector2(45, -111),"building_position":Vector2(45,-120),"building_type":"library","venue":true,"color":Color(0.45, 0.32, 0.20)},
	{"id":"star_cinema","name":"Starlight Cinema","district":"Innovation Park","category":"Leisure","position":Vector2(80, -111),"building_position":Vector2(80,-120),"building_type":"cinema","venue":true,"color":Color(0.55, 0.16, 0.22)},
	{"id":"harbor_grill","name":"Harbor Grill","district":"Harbor District","category":"Food","position":Vector2(120, -36),"building_position":Vector2(120,-45),"building_type":"restaurant","venue":true,"color":Color(0.70, 0.34, 0.16)},
	{"id":"bayview_hotel","name":"Bayview Hotel","district":"Harbor District","category":"Hotel","position":Vector2(120, 54),"building_position":Vector2(120,45),"building_type":"hotel","venue":true,"color":Color(0.14, 0.40, 0.45)},
	{"id":"iron_gym","name":"Iron Temple Gym","district":"Sunset Heights","category":"Fitness","position":Vector2(-120, -36),"building_position":Vector2(-120,-45),"building_type":"gym","venue":true,"color":Color(0.60, 0.18, 0.14)},
	{"id":"neon_club","name":"Neon Lounge","district":"Sunset Heights","category":"Leisure","position":Vector2(-120, 54),"building_position":Vector2(-120,45),"building_type":"club","venue":true,"color":Color(0.42, 0.14, 0.58)},
	{"id":"pixel_arcade","name":"Pixel Arcade","district":"Garden Estates","category":"Leisure","position":Vector2(-45, 129),"building_position":Vector2(-45,120),"building_type":"arcade","venue":true,"color":Color(0.12, 0.45, 0.40)},
	{"id":"fire_station","name":"Central Fire Station","district":"Garden Estates","category":"Services","position":Vector2(45, 129),"building_position":Vector2(45,120),"building_type":"fire","venue":true,"color":Color(0.72, 0.12, 0.08)},
	{"id":"police_hq","name":"Police Headquarters","district":"Garden Estates","category":"Services","position":Vector2(80, 129),"building_position":Vector2(80,120),"building_type":"police","venue":true,"color":Color(0.12, 0.22, 0.52)}
]

const ROAD_GRID := [-140.0, -100.0, -60.0, -30.0, 0.0, 30.0, 60.0, 100.0, 140.0]

var zoom: float = 2.6
var pan := Vector2.ZERO
var dragging := false
var last_pointer := Vector2.ZERO
var destination: Dictionary = {}
var mini_mode: bool = false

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
	if not mini_mode:
		_draw_districts(world_center, center)

	# Match the actual 3D road widths: the central avenues are 12 m,
	# while the four parallel streets in each direction are 7 m wide.
	for road_x in ROAD_GRID:
		var road_width := 12.0 if is_zero_approx(road_x) else 7.0
		_draw_world_rect(Vector2(road_x, 0), Vector2(road_width, 356), world_center, center, Color(0.17,0.23,0.27))
	for road_z in ROAD_GRID:
		var road_width := 12.0 if is_zero_approx(road_z) else 7.0
		_draw_world_rect(Vector2(0, road_z), Vector2(356, road_width), world_center, center, Color(0.17,0.23,0.27))
	if not mini_mode:
		for x in range(-180, 181, 30):
			var p := _world_to_map(Vector2(x, -180), world_center, center)
			draw_line(p, _world_to_map(Vector2(x, 180), world_center, center), Color(0.09,0.15,0.18), 1.0)
		for z in range(-180, 181, 30):
			var p := _world_to_map(Vector2(-180, z), world_center, center)
			draw_line(p, _world_to_map(Vector2(180, z), world_center, center), Color(0.09,0.15,0.18), 1.0)

	# Existing generic building footprints.
	for lot in [Vector2(-22,-22),Vector2(22,-22),Vector2(-22,22),Vector2(22,22),Vector2(-48,-18),Vector2(48,-18),Vector2(-48,18),Vector2(48,18),Vector2(-18,-48),Vector2(18,-48),Vector2(-18,48),Vector2(18,48)]:
		var p := _world_to_map(lot, world_center, center)
		draw_rect(Rect2(p - Vector2(4,4) * zoom, Vector2(8,8) * zoom), Color(0.35,0.43,0.47), true)

	# Physical landmark footprints match the buildings created in the 3D world.
	for location in LOCATIONS:
		var kind := str(location.get("building_type", ""))
		if kind == "plaza" or kind == "park":
			continue
		var building_position: Vector2 = location.building_position
		var footprint_center := _world_to_map(building_position, world_center, center)
		var footprint_size := Vector2(14.0,12.0)
		if kind == "atm" or kind == "taxi":
			footprint_size = Vector2(4.0,3.0)
		elif kind == "home":
			footprint_size = Vector2(9.0,7.5)
		elif kind == "weapons":
			footprint_size = Vector2(17.0,14.0)
		elif kind == "dealership":
			footprint_size = Vector2(23.0,19.0)
		elif kind == "prison":
			footprint_size = Vector2(32.0,32.0)
		draw_rect(Rect2(footprint_center - footprint_size * 0.5 * zoom, footprint_size * zoom), Color(0.43,0.49,0.52), true)

	# Route follows the connected street grid, with short walking connectors at both ends.
	if not destination.is_empty():
		var target: Vector2 = destination.position
		var route_points := _build_road_route(player_pos, target)
		for i in range(route_points.size() - 1):
			var a := _world_to_map(route_points[i], world_center, center)
			var b := _world_to_map(route_points[i + 1], world_center, center)
			draw_line(a, b, Color(0.035,0.045,0.05), 8.0, true)
			draw_line(a, b, Color(1.0,0.68,0.16), 4.0, true)
		if route_points.size() > 1:
			var first_a := _world_to_map(route_points[0], world_center, center)
			var first_b := _world_to_map(route_points[1], world_center, center)
			var route_direction := (first_b - first_a).normalized()
			var arrow_tip := first_a + route_direction * 24.0
			draw_colored_polygon(PackedVector2Array([arrow_tip, arrow_tip - route_direction.rotated(0.58) * 13.0, arrow_tip - route_direction.rotated(-0.58) * 13.0]), Color(1.0,0.82,0.28))
		var target_map := _world_to_map(target, world_center, center)
		draw_circle(target_map, 8.0, Color(1.0,0.68,0.16))
		draw_circle(target_map, 3.0, Color(0.06,0.08,0.09))
		if not mini_mode:
			draw_string(ThemeDB.fallback_font, target_map + Vector2(10, 16), str(destination.get("name", "Dropped Pin")), HORIZONTAL_ALIGNMENT_LEFT, 190, 13, Color(1.0,0.82,0.35))

	for location in LOCATIONS:
		var p := _world_to_map(location.position, world_center, center)
		var is_target: bool = not destination.is_empty() and str(location.get("id", "")) == str(destination.get("id", ""))
		draw_circle(p, 6.0 if is_target else 4.5, Color(1.0,0.68,0.16) if is_target else Color(0.35,0.82,0.76))
		if not mini_mode and zoom >= 2.0:
			draw_string(ThemeDB.fallback_font, p + Vector2(8,-7), location.name, HORIZONTAL_ALIGNMENT_LEFT, 180, 12, Color(0.9,0.95,0.94))

	if not mini_mode:
		for npc in get_tree().get_nodes_in_group("talkable_npcs"):
			if is_instance_valid(npc):
				draw_circle(_world_to_map(Vector2(npc.global_position.x,npc.global_position.z),world_center,center),3.5,Color(0.45,0.75,1.0))
	draw_circle(center, 8.0, Color(0.18,0.65,1.0))
	if is_instance_valid(GameState.player):
		# The CharacterBody stays world-aligned; HumanVisual is what actually
		# turns as the player changes facing direction.
		var facing_root := GameState.player.get_node_or_null("HumanVisual") as Node3D
		var facing_basis := facing_root.global_transform.basis if is_instance_valid(facing_root) else GameState.player.global_transform.basis
		var forward := -facing_basis.z
		var heading := Vector2(forward.x, forward.z).normalized()
		if heading.length_squared() > 0.001:
			draw_colored_polygon(PackedVector2Array([center + heading * 15.0, center + heading.rotated(2.45) * 10.0, center + heading.rotated(-2.45) * 10.0]), Color.WHITE)
	if not mini_mode:
		draw_string(ThemeDB.fallback_font, Vector2(10,20), "CITY NAVIGATION  •  ROAD ROUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9,0.96,0.96))
		draw_string(ThemeDB.fallback_font, Vector2(10,size.y-12), "YOU  •  PLACES  •  DESTINATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.82,0.9,0.9))

func _build_road_route(start: Vector2, target: Vector2) -> PackedVector2Array:
	var start_road := Vector2(_nearest_road(start.x), _nearest_road(start.y))
	var target_road := Vector2(_nearest_road(target.x), _nearest_road(target.y))
	var points := PackedVector2Array()
	points.append(start)
	var start_approach := Vector2(start_road.x, start.y)
	if points[points.size()-1].distance_to(start_approach) > 0.5:
		points.append(start_approach)
	if points[points.size()-1].distance_to(start_road) > 0.5:
		points.append(start_road)
	var horizontal_turn := Vector2(target_road.x, start_road.y)
	if points[points.size()-1].distance_to(horizontal_turn) > 0.5:
		points.append(horizontal_turn)
	if points[points.size()-1].distance_to(target_road) > 0.5:
		points.append(target_road)
	var target_approach := Vector2(target_road.x, target.y)
	if points[points.size()-1].distance_to(target_approach) > 0.5:
		points.append(target_approach)
	if points[points.size()-1].distance_to(target) > 0.5:
		points.append(target)
	return points

func _nearest_road(value: float) -> float:
	var selected := ROAD_GRID[0]
	var best_distance := absf(value - selected)
	for road in ROAD_GRID:
		var distance := absf(value - road)
		if distance < best_distance:
			best_distance = distance
			selected = road
	return selected

func _draw_districts(world_center: Vector2, map_center: Vector2) -> void:
	var districts := [
		{"name":"OLD TOWN","pos":Vector2(-60,-48)},
		{"name":"WEST MARKET DISTRICT","pos":Vector2(-84,-4)},
		{"name":"FINANCIAL QUARTER","pos":Vector2(38,-48)},
		{"name":"CENTRAL DISTRICT","pos":Vector2(-15,-15)},
		{"name":"RIVERSIDE DISTRICT","pos":Vector2(42,32)},
		{"name":"RESIDENTIAL DISTRICT","pos":Vector2(58,82)},
		{"name":"UNIVERSITY DISTRICT","pos":Vector2(-35,70)},
		{"name":"CORRECTIONAL DISTRICT","pos":Vector2(-96,140)},
		{"name":"INNOVATION PARK","pos":Vector2(-18,-150)},
		{"name":"HARBOR DISTRICT","pos":Vector2(112,-8)},
		{"name":"SUNSET HEIGHTS","pos":Vector2(-160,-8)},
		{"name":"GARDEN ESTATES","pos":Vector2(8,152)}
	]
	for district in districts:
		draw_string(ThemeDB.fallback_font, _world_to_map(district.pos,world_center,map_center), district.name, HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color(0.45,0.7,0.72,0.9))

func _draw_world_rect(world_pos: Vector2, world_size: Vector2, world_center: Vector2, map_center: Vector2, color: Color) -> void:
	var top_left := _world_to_map(world_pos - world_size * 0.5, world_center, map_center)
	draw_rect(Rect2(top_left, world_size * zoom), color, true)

func _world_to_map(world_pos: Vector2, world_center: Vector2, map_center: Vector2) -> Vector2:
	return map_center + (world_pos - world_center) * zoom

func _gui_input(event: InputEvent) -> void:
	if mini_mode:
		return
	var tapped := false
	var tap_position := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		tapped = true
		var local_touch := make_input_local(event) as InputEventScreenTouch
		tap_position = local_touch.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped = true
		var local_mouse := make_input_local(event) as InputEventMouseButton
		tap_position = local_mouse.position
	if not tapped or size.x <= 0.0 or size.y <= 0.0:
		return
	# Convert the tapped map pixel into the same world X/Z coordinates used by
	# the city. Clamp to the playable city bounds, then retain the exact pin.
	var player_pos := Vector2.ZERO
	if is_instance_valid(GameState.player):
		player_pos = Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var center := size * 0.5 + pan
	var world_center := player_pos - pan / zoom
	var world_target := _map_to_world(tap_position, world_center, center)
	world_target.x = clampf(world_target.x, -176.0, 176.0)
	world_target.y = clampf(world_target.y, -176.0, 176.0)
	var matched_location: Dictionary = {}
	var nearest_pin_distance := 7.0 / maxf(zoom, 0.1)
	for location in LOCATIONS:
		var pin_position: Vector2 = location.position
		var pin_distance := pin_position.distance_to(world_target)
		if pin_distance <= nearest_pin_distance:
			nearest_pin_distance = pin_distance
			matched_location = location
	if matched_location.is_empty():
		matched_location = {
			"id": "custom_pin",
			"name": "Dropped Pin",
			"district": "Custom Destination",
			"category": "Waypoint",
			"position": world_target,
			"building_position": world_target,
			"building_type": "custom"
		}
	destination_selected.emit(matched_location)
	accept_event()

func _map_to_world(map_position: Vector2, world_center: Vector2, map_center: Vector2) -> Vector2:
	return world_center + (map_position - map_center) / zoom
