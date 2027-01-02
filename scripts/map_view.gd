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
	{"id":"car_dealership","name":"INFINITY MOTORS","district":"Financial Quarter","category":"Car Dealership","position":Vector2(63.5, -17),"building_position":Vector2(75,-17),"building_type":"dealership"},
	{"id":"city_prison","name":"City Correctional Facility","district":"Correctional District","category":"Justice","position":Vector2(-80, 102.6),"building_position":Vector2(-80,120),"building_type":"prison"},
	{"id":"home_west_market","name":"West Market Apartments","district":"West Market District","category":"Resident Home","position":Vector2(-78, 17),"building_position":Vector2(-78,12),"building_type":"home"},
	{"id":"home_financial_quarter","name":"Financial Quarter Flats","district":"Financial Quarter","category":"Resident Home","position":Vector2(78, -7),"building_position":Vector2(78,-12),"building_type":"home"},
	{"id":"home_riverside","name":"Riverside Family House","district":"Riverside District","category":"Resident Home","position":Vector2(48, 83),"building_position":Vector2(48,78),"building_type":"home"},
	{"id":"home_old_town","name":"Old Town Terrace","district":"Old Town","category":"Resident Home","position":Vector2(-12, -73),"building_position":Vector2(-12,-78),"building_type":"home"},
	{"id":"home_central","name":"Central District Apartments","district":"Central District","category":"Resident Home","position":Vector2(78, 47),"building_position":Vector2(78,42),"building_type":"home"},
	{"id":"home_university","name":"University Staff Housing","district":"University District","category":"Resident Home","position":Vector2(-78, 47),"building_position":Vector2(-78,42),"building_type":"home"},
	{"id":"taxi_rank_central","name":"Central Taxi Rank","district":"Central District","category":"Transport","position":Vector2(9, 14),"building_position":Vector2(9,14),"building_type":"taxi"},
	{"id":"taxi_rank_west","name":"West Market Taxi Rank","district":"West Market District","category":"Transport","position":Vector2(-53.6, 12),"building_position":Vector2(-53.6,12),"building_type":"taxi"},
	{"id":"taxi_rank_financial","name":"Financial Quarter Taxi Rank","district":"Financial Quarter","category":"Transport","position":Vector2(53.6, -12),"building_position":Vector2(53.6,-12),"building_type":"taxi"},
	{"id":"fuel_1","name":"Central Fuel & Repair","district":"Central District","category":"Gas Station","position":Vector2(-9.1, 71.0),"building_position":Vector2(-9.1, 71.0),"building_type":"gas"},
	{"id":"fuel_2","name":"Riverside Fuel & Repair","district":"Riverside District","category":"Gas Station","position":Vector2(53.4, 47.0),"building_position":Vector2(53.4, 47.0),"building_type":"gas"},
	{"id":"fuel_3","name":"Financial Fuel & Repair","district":"Financial Quarter","category":"Gas Station","position":Vector2(53.4, -77.0),"building_position":Vector2(53.4, -77.0),"building_type":"gas"},
	{"id":"fuel_4","name":"Old Town Fuel & Repair","district":"Old Town","category":"Gas Station","position":Vector2(-129.0, -93.4),"building_position":Vector2(-129.0, -93.4),"building_type":"gas"},
	{"id":"fuel_5","name":"South West Fuel & Repair","district":"Correctional District","category":"Gas Station","position":Vector2(-89.0, 146.6),"building_position":Vector2(-89.0, 146.6),"building_type":"gas"},
	{"id":"infinity_mall","name":"Infinity Mall","district":"Innovation Park","category":"Shopping","position":Vector2(-45, -111),"building_position":Vector2(-45,-120),"building_type":"mall","venue":true,"color":Color(0.20, 0.45, 0.70)},
	{"id":"city_library","name":"City Library","district":"Innovation Park","category":"Education","position":Vector2(45, -111),"building_position":Vector2(45,-120),"building_type":"library","venue":true,"color":Color(0.45, 0.32, 0.20)},
	{"id":"star_cinema","name":"Starlight Cinema","district":"Innovation Park","category":"Leisure","position":Vector2(80, -111),"building_position":Vector2(80,-120),"building_type":"cinema","venue":true,"color":Color(0.55, 0.16, 0.22)},
	{"id":"harbor_grill","name":"Harbor Grill","district":"Harbor District","category":"Food","position":Vector2(120, -36),"building_position":Vector2(120,-45),"building_type":"restaurant","venue":true,"color":Color(0.70, 0.34, 0.16)},
	{"id":"bayview_hotel","name":"Bayview Hotel","district":"Harbor District","category":"Hotel","position":Vector2(120, 54),"building_position":Vector2(120,45),"building_type":"hotel","venue":true,"color":Color(0.14, 0.40, 0.45)},
	{"id":"iron_gym","name":"Iron Temple Gym","district":"Sunset Heights","category":"Fitness","position":Vector2(-120, -36),"building_position":Vector2(-120,-45),"building_type":"gym","venue":true,"color":Color(0.60, 0.18, 0.14)},
	{"id":"neon_club","name":"Neon Lounge","district":"Sunset Heights","category":"Leisure","position":Vector2(-120, 54),"building_position":Vector2(-120,45),"building_type":"club","venue":true,"color":Color(0.42, 0.14, 0.58)},
	{"id":"pixel_arcade","name":"Pixel Arcade","district":"Garden Estates","category":"Leisure","position":Vector2(-45, 129),"building_position":Vector2(-45,120),"building_type":"arcade","venue":true,"color":Color(0.12, 0.45, 0.40)},
	{"id":"fire_station","name":"Central Fire Station","district":"Garden Estates","category":"Services","position":Vector2(45, 129),"building_position":Vector2(45,120),"building_type":"fire","venue":true,"color":Color(0.72, 0.12, 0.08)},
	{"id":"police_hq","name":"Police Headquarters","district":"Garden Estates","category":"Services","position":Vector2(80, 129),"building_position":Vector2(80,120),"building_type":"police","venue":true,"color":Color(0.12, 0.22, 0.52)},
	{"id":"aurora_grill","name":"Tidewater Kitchen","district":"Port Aurora","category":"Food","position":Vector2(287, 309),"building_position":Vector2(287,300),"building_type":"restaurant","venue":true,"color":Color(0.12, 0.5, 0.55)},
	{"id":"aurora_hotel","name":"Aurora Grand Hotel","district":"Port Aurora","category":"Hotel","position":Vector2(362, 309),"building_position":Vector2(362,300),"building_type":"hotel","venue":true,"color":Color(0.2, 0.35, 0.6)},
	{"id":"aurora_market","name":"Harbour Market Hall","district":"Port Aurora","category":"Shopping","position":Vector2(287, 363),"building_position":Vector2(287,354),"building_type":"mall","venue":true,"color":Color(0.75, 0.5, 0.2)},
	{"id":"aurora_club","name":"Lighthouse Club","district":"Port Aurora","category":"Leisure","position":Vector2(362, 363),"building_position":Vector2(362,354),"building_type":"club","venue":true,"color":Color(0.55, 0.2, 0.5)},
	{"id":"highridge_library","name":"Highridge Science Library","district":"Highridge","category":"Education","position":Vector2(-355, -337),"building_position":Vector2(-355,-346),"building_type":"library","venue":true,"color":Color(0.35, 0.3, 0.25)},
	{"id":"highridge_gym","name":"Summit Climbing Gym","district":"Highridge","category":"Fitness","position":Vector2(-285, -337),"building_position":Vector2(-285,-346),"building_type":"gym","venue":true,"color":Color(0.25, 0.45, 0.3)},
	{"id":"highridge_lodge","name":"Alpine Lodge","district":"Highridge","category":"Hotel","position":Vector2(-355, -283),"building_position":Vector2(-355,-292),"building_type":"hotel","venue":true,"color":Color(0.45, 0.28, 0.18)},
	{"id":"highridge_diner","name":"Stonefire Diner","district":"Highridge","category":"Food","position":Vector2(-285, -283),"building_position":Vector2(-285,-292),"building_type":"restaurant","venue":true,"color":Color(0.6, 0.25, 0.12)},
	{"id":"millbrook_bakery","name":"Millbrook Bakery","district":"Millbrook","category":"Food","position":Vector2(340, -339),"building_position":Vector2(340,-348),"building_type":"restaurant","venue":true,"color":Color(0.7, 0.4, 0.25)},
	{"id":"farm_store","name":"Greenfield Farm Store","district":"Greenfield Farms","category":"Shopping","position":Vector2(-355, 154),"building_position":Vector2(-355,145),"building_type":"mall","venue":true,"color":Color(0.25, 0.5, 0.2)},
	{"id":"oko_shop","name":"Oko Village Shop","district":"Oko Village","category":"Shopping","position":Vector2(-220, 354),"building_position":Vector2(-220,345),"building_type":"mall","venue":true,"color":Color(0.65, 0.45, 0.2)},
	{"id":"job_docks","name":"Harbour Dock Work","district":"Port Aurora","category":"Work","position":Vector2(430, 345),"building_position":Vector2(430,345),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_weather","name":"Highridge Weather Work","district":"Highridge","category":"Places","position":Vector2(-405, -275),"building_position":Vector2(-405,-275),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_harvest","name":"Greenfield Harvest Work","district":"Greenfield Farms","category":"Places","position":Vector2(-390, 30),"building_position":Vector2(-390,30),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_water","name":"Oko Water Round","district":"Oko Village","category":"Work","position":Vector2(-165, 353),"building_position":Vector2(-165,353),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_bread","name":"Millbrook Bread Round","district":"Millbrook","category":"Work","position":Vector2(325, -333),"building_position":Vector2(325,-333),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_factory","name":"Ironside Factory Shift","district":"Ironside Works","category":"Places","position":Vector2(372, -60),"building_position":Vector2(372,-60),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_stadium","name":"Infinity Stadium","district":"Countryside","category":"Places","position":Vector2(128, -252),"building_position":Vector2(128, -252),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_solar","name":"Sunridge Solar Farm","district":"Countryside","category":"Places","position":Vector2(89, -396),"building_position":Vector2(89, -396),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_camp","name":"Pinewood Camp","district":"Countryside","category":"Places","position":Vector2(-199, -380),"building_position":Vector2(-199, -380),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_lake","name":"Blue Lake","district":"Countryside","category":"Places","position":Vector2(-111, -244),"building_position":Vector2(-111, -244),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_orchard","name":"Golden Orchard","district":"Countryside","category":"Places","position":Vector2(324, -196),"building_position":Vector2(324, -196),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_sports","name":"Riverside Sports Ground","district":"Countryside","category":"Places","position":Vector2(383, 60),"building_position":Vector2(383, 60),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_market","name":"Sunrise Market","district":"Countryside","category":"Work","position":Vector2(-166, 236),"building_position":Vector2(-166, 236),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_scrap","name":"Westside Scrapyard","district":"Countryside","category":"Places","position":Vector2(-214, 61),"building_position":Vector2(-214, 61),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_wind","name":"Breezy Wind Farm","district":"Countryside","category":"Places","position":Vector2(15, 413),"building_position":Vector2(15, 413),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_ranch","name":"Eastfield Ranch","district":"Countryside","category":"Places","position":Vector2(531, -335),"building_position":Vector2(531, -335),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_ruins","name":"King's Ruins","district":"Countryside","category":"Places","position":Vector2(546, 37),"building_position":Vector2(546, 37),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_quarry","name":"Stonegate Quarry","district":"Countryside","category":"Places","position":Vector2(-251, 546),"building_position":Vector2(-251, 546),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_cove","name":"Fisherman's Cove","district":"Countryside","category":"Places","position":Vector2(164, 526),"building_position":Vector2(164, 526),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_shrine","name":"Eagle Lookout","district":"Countryside","category":"Places","position":Vector2(-506, -267),"building_position":Vector2(-506, -267),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_timber","name":"Ironwood Timber Yard","district":"Countryside","category":"Work","position":Vector2(-510, 208),"building_position":Vector2(-510, 208),"building_type":"job","color":Color(0.3, 0.75, 1.0)},
	{"id":"job_lodge","name":"North Forest Lodge","district":"Countryside","category":"Places","position":Vector2(27, -540),"building_position":Vector2(27, -540),"building_type":"job","color":Color(0.3, 0.75, 1.0)}
]

const ROAD_GRID := [-140.0, -100.0, -60.0, -30.0, 0.0, 30.0, 60.0, 100.0, 140.0]

var zoom: float = 2.6
var pan := Vector2.ZERO
var dragging := false
var last_pointer := Vector2.ZERO
var destination: Dictionary = {}
var mini_mode: bool = false
# The tracked mission spot, drawn as a gold star even when the GPS points elsewhere.
var objective_point: Variant = null
var _touches: Dictionary = {}
var _press_position := Vector2.ZERO
var _moved := false
const MIN_ZOOM := 0.3
const MAX_ZOOM := 6.0
const DRAG_SLOP := 16.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_destination(location: Dictionary) -> void:
	destination = location
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.055, 0.075, 0.98), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.65, 0.68), false, 2.0)
	var center := size * 0.5
	var player_pos := Vector2.ZERO
	if is_instance_valid(GameState.player):
		player_pos = Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var world_center := player_pos - pan / zoom
	if not mini_mode:
		_draw_districts(world_center, center)

	_draw_world(world_center, center)

	# Match the actual 3D road widths: the central avenues are 12 m,
	# while the four parallel streets in each direction are 7 m wide.
	for road_x in ROAD_GRID:
		var road_width := 12.0 if is_zero_approx(road_x) else 7.0
		_draw_world_rect(Vector2(road_x, 0), Vector2(road_width, 356), world_center, center, Color(0.17,0.23,0.27))
	for road_z in ROAD_GRID:
		var road_width := 12.0 if is_zero_approx(road_z) else 7.0
		_draw_world_rect(Vector2(0, road_z), Vector2(356, road_width), world_center, center, Color(0.17,0.23,0.27))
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
		# Names only when zoomed in enough for them not to pile up.
		if not mini_mode and (zoom >= 2.6 or (is_target and zoom >= 0.3)):
			draw_string(ThemeDB.fallback_font, p + Vector2(8,-7), location.name, HORIZONTAL_ALIGNMENT_LEFT, 180, 12, Color(0.9,0.95,0.94))
	if objective_point != null:
		var star := _world_to_map(objective_point, world_center, center)
		if mini_mode:
			# Keep the mission on the minimap edge when it is out of range.
			star = star.clamp(Vector2(9, 9), size - Vector2(9, 9))
		var points := PackedVector2Array()
		for index in range(10):
			points.append(star + Vector2(0, -(11.0 if index % 2 == 0 else 4.5)).rotated(TAU * float(index) / 10.0))
		draw_colored_polygon(points, Color(1.0, 0.86, 0.2))

	if not mini_mode:
		for npc in get_tree().get_nodes_in_group("talkable_npcs"):
			if is_instance_valid(npc):
				draw_circle(_world_to_map(Vector2(npc.global_position.x,npc.global_position.z),world_center,center),3.5,Color(0.45,0.75,1.0))
	var here := _world_to_map(player_pos, world_center, center)
	draw_circle(here, 8.0, Color(0.18,0.65,1.0))
	if is_instance_valid(GameState.player):
		# The CharacterBody stays world-aligned; HumanVisual is what actually
		# turns as the player changes facing direction.
		var heading := player_heading()
		if heading.length_squared() > 0.001:
			draw_colored_polygon(PackedVector2Array([here + heading * 15.0, here + heading.rotated(2.45) * 10.0, here + heading.rotated(-2.45) * 10.0]), Color.WHITE)
	if not mini_mode:
		draw_string(ThemeDB.fallback_font, Vector2(10,20), "CITY NAVIGATION  •  ROAD ROUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9,0.96,0.96))
		draw_string(ThemeDB.fallback_font, Vector2(10,size.y-12), "DRAG to move  •  PINCH or +/- to zoom  •  TAP to choose", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.82,0.9,0.9))

func _draw_world(world_center: Vector2, map_center: Vector2) -> void:
	for index in WorldData.MOUNTAINS.size():
		# Contour rings, like the hills on a paper map.
		for ring in [[1.0, Color(0.17, 0.23, 0.17)], [0.66, Color(0.26, 0.29, 0.21)], [0.32, Color(0.38, 0.37, 0.3)]]:
			_draw_clipped_shape(WorldData.mountain_outline(index, ring[0]), world_center, map_center, ring[1])
	var river := PackedVector2Array()
	for pair in WorldData.RIVER:
		river.append(_world_to_map(WorldData.v(pair), world_center, map_center))
	draw_polyline(river, Color(0.12, 0.35, 0.55), maxf(2.0, WorldData.RIVER_WIDTH * zoom))
	for index in WorldData.SETTLEMENTS.size():
		var place: Dictionary = WorldData.SETTLEMENTS[index]
		var outline := PackedVector2Array()
		for step in 22:
			var angle := TAU * step / 22.0
			var reach := 1.0 + 0.1 * sin(angle * 3.0 + index) + 0.07 * sin(angle * 5.0 + index * 2.0)
			outline.append(WorldData.v(place.centre) + Vector2(cos(angle) * place.half[0], sin(angle) * place.half[1]) * reach)
		_draw_clipped_shape(outline, world_center, map_center, Color(0.1, 0.16, 0.19))
	for place in WorldPlaces.PLACES:
		var tint := Color(0.09, 0.3, 0.45) if place.kind in ["lake", "cove"] else Color(0.14, 0.24, 0.17)
		var outline := PackedVector2Array()
		for step in 16:
			outline.append(WorldData.v(place.centre) + Vector2.from_angle(TAU * step / 16.0) * 30.0)
		_draw_clipped_shape(outline, world_center, map_center, tint)
		var title := _world_to_map(WorldData.v(place.centre), world_center, map_center)
		if not mini_mode and zoom >= 0.9 and Rect2(Vector2.ZERO, size).has_point(title):
			draw_string(ThemeDB.fallback_font, title + Vector2(-60, -10), str(place.name), HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(0.75, 0.9, 0.7))
	for segment in WorldData.segments():
		var color := Color(0.3, 0.36, 0.4)
		if segment[3] == "highway":
			color = Color(0.72, 0.55, 0.22)
		elif segment[3] == "dirt":
			color = Color(0.42, 0.33, 0.22)
		var from := _world_to_map(segment[0], world_center, map_center)
		var to := _world_to_map(segment[1], world_center, map_center)
		var width := maxf(1.5, float(segment[2]) * zoom)
		draw_line(from, to, color, width)
		# Round off the joints so curves read as one road.
		# Compared by hand: a shrunken Rect2 goes negative on a tiny view and errors.
		var edge := width * 0.5
		if width > 3.0 and to.x >= edge and to.y >= edge and to.x < size.x - edge and to.y < size.y - edge:
			draw_circle(to, width * 0.5, color)
	if mini_mode:
		return
	for place in WorldData.SETTLEMENTS:
		draw_string(ThemeDB.fallback_font, _world_to_map(WorldData.v(place.centre) - Vector2(0, place.half[1]), world_center, map_center), place.name, HORIZONTAL_ALIGNMENT_LEFT, 220, 14, Color(0.95, 0.85, 0.55))
	if zoom >= 0.8:
		for index in WorldData.EXITS.size():
			draw_string(ThemeDB.fallback_font, _world_to_map(WorldData.v(WorldData.EXITS[index].at), world_center, map_center) + Vector2(6, 4), "EXIT %d" % (index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.9, 0.75, 0.4))

func _build_road_route(start: Vector2, target: Vector2) -> PackedVector2Array:
	return RoadRouter.route(start, target)

func _nearest_road(value: float) -> float:
	return RoadRouter.nearest_road(value)

# Which way the player, or the car they are sitting in, is facing.
static func player_heading() -> Vector2:
	var player: Node3D = GameState.player
	if not is_instance_valid(player):
		return Vector2.UP
	var forward: Vector3
	var vehicle := player.get_parent() as CharacterBody3D
	if vehicle != null:
		forward = vehicle.global_transform.basis.z
	else:
		var visual := player.get_node_or_null("HumanVisual") as Node3D
		forward = -(visual if is_instance_valid(visual) else player).global_transform.basis.z
	return Vector2(forward.x, forward.z).normalized()

func zoom_by(factor: float, anchor: Vector2 = Vector2.INF) -> void:
	var old := zoom
	zoom = clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)
	# Keep the spot under the fingers where it is.
	var offset := Vector2.ZERO if anchor == Vector2.INF else anchor - size * 0.5
	pan = offset - (offset - pan) * (zoom / old)
	queue_redraw()

func recentre() -> void:
	pan = Vector2.ZERO
	queue_redraw()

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
	if zoom < 1.1:
		draw_string(ThemeDB.fallback_font, _world_to_map(Vector2(-60, 0), world_center, map_center), "INFINITY CITY", HORIZONTAL_ALIGNMENT_LEFT, 220, 15, Color(0.95, 0.85, 0.55))
		return
	for district in districts:
		draw_string(ThemeDB.fallback_font, _world_to_map(district.pos,world_center,map_center), district.name, HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color(0.45,0.7,0.72,0.9))

# Large shapes near the edge must not spill outside the map panel.
func _draw_clipped_shape(outline: PackedVector2Array, world_center: Vector2, map_center: Vector2, color: Color) -> void:
	var shape := PackedVector2Array()
	for point in outline:
		shape.append(_world_to_map(point, world_center, map_center))
	var frame := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	for part in Geometry2D.intersect_polygons(shape, frame):
		draw_colored_polygon(part, color)

func _draw_world_rect(world_pos: Vector2, world_size: Vector2, world_center: Vector2, map_center: Vector2, color: Color) -> void:
	var top_left := _world_to_map(world_pos - world_size * 0.5, world_center, map_center)
	draw_rect(Rect2(top_left, world_size * zoom), color, true)

func _world_to_map(world_pos: Vector2, world_center: Vector2, map_center: Vector2) -> Vector2:
	return map_center + (world_pos - world_center) * zoom

func _gui_input(event: InputEvent) -> void:
	if mini_mode:
		return
	# Android also sends a fake mouse event for every touch; counting both made
	# each tap fire twice.
	if (event is InputEventMouse) and event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		return
	# Positions inside _gui_input are already local to the map.
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_press_position = event.position
				_moved = false
			else:
				_moved = true
		else:
			_touches.erase(event.index)
			if _touches.is_empty() and not _moved:
				choose_at(event.position)
		accept_event()
	elif event is InputEventScreenDrag:
		if _touches.size() >= 2:
			var others := _touches.keys().filter(func(key): return key != event.index)
			var other: Vector2 = _touches[others[0]]
			var before: Variant = (event.position - event.relative).distance_to(other)
			if before > 8.0:
				zoom_by(event.position.distance_to(other) / before, (event.position + other) * 0.5)
		else:
			if event.position.distance_to(_press_position) > DRAG_SLOP:
				_moved = true
			if _moved:
				pan += event.relative
				queue_redraw()
		_touches[event.index] = event.position
		accept_event()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom_by(1.15, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom_by(1.0 / 1.15, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press_position = event.position
				_moved = false
				dragging = true
			else:
				dragging = false
				if not _moved:
					choose_at(event.position)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		if event.position.distance_to(_press_position) > DRAG_SLOP:
			_moved = true
		if _moved:
			pan += event.relative
			queue_redraw()
		accept_event()

# Turns a tap on the map into a named place or a dropped pin.
func choose_at(tap_position: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var player_pos := Vector2.ZERO
	if is_instance_valid(GameState.player):
		player_pos = Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var world_target := _map_to_world(tap_position, player_pos - pan / zoom, size * 0.5)
	world_target.x = clampf(world_target.x, -WorldData.HALF, WorldData.HALF)
	world_target.y = clampf(world_target.y, -WorldData.HALF, WorldData.HALF)
	var matched_location: Dictionary = {}
	# A fingertip is wide: accept anything within about 28 screen pixels.
	var nearest_pin_distance := 28.0 / maxf(zoom, 0.1)
	for location in LOCATIONS:
		var pin_distance: float = (location.position as Vector2).distance_to(world_target)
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

func _map_to_world(map_position: Vector2, world_center: Vector2, map_center: Vector2) -> Vector2:
	return world_center + (map_position - map_center) / zoom
