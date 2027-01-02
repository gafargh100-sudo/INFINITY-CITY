extends Node
## The wider world: roads that join up and stay clear, places you can reach,
## people who appear when you arrive, and traffic on the highway.

var city: Node
var failures := 0

func _ready() -> void:
	var existed := FileAccess.file_exists(GameState.SAVE_PATH)
	var backup := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if existed else PackedByteArray()
	GameState.story_flags["intro_seen"] = true
	city = load("res://scenes/main.tscn").instantiate()
	add_child(city)
	for i in 1800:
		await get_tree().physics_frame
		if city.navigation_ready:
			break
	StoryCinematicDirector.set_process(false)
	await _frames(30)
	await _run()
	city.queue_free()
	await _frames(2)
	if existed:
		var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("INFINITY_CITY_WORLD_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

const MAP = preload("res://scripts/map_view.gd")

func _blocked(point: Vector2) -> String:
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.0, 2.4)
	query.shape = box
	query.transform = Transform3D(Basis(), Vector3(point.x, 1.2, point.y))
	for hit in city.get_world_3d().direct_space_state.intersect_shape(query, 4):
		var body: Node = hit.collider
		if body is StaticBody3D and not body is AnimatableBody3D:
			return str(body.get_path())
	return ""

func _run() -> void:
	if is_instance_valid(city.controls_help):
		city.controls_help._close()
	city.combat.mugging_enabled = false
	var player := GameState.player as CharacterBody3D
	var world := city.find_child("World", true, false)
	var traffic := city.find_child("HighwayTraffic", true, false)
	await _frames(30)

	var loop := WorldData.highway()
	_check(loop[0].distance_to(loop[loop.size() - 1]) < 0.1, "the highway is one closed loop")
	var around := 0.0
	for index in loop.size() - 1:
		around += loop[index].distance_to(loop[index + 1])
	_check(around > 3200.0, "it runs right round the world (%.0f m)" % around)

	# Every road, street and ramp is clear of walls, mountains and buildings.
	var obstructed: Array = []
	for segment in WorldData.segments():
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		var along := (b - a).normalized()
		var right := Vector2(-along.y, along.x)
		var lane := 4.5 if segment[3] == "highway" else 1.6
		var step := 0.0
		while step <= a.distance_to(b):
			for offset in [-lane, lane]:
				var point: Vector2 = a + along * step + right * float(offset)
				# The first city's own furniture was there before.
				if absf(point.x) < 180.0 and absf(point.y) < 180.0:
					continue
				var what := _blocked(point)
				if what != "" and obstructed.size() < 6:
					obstructed.append("%s %s" % [point.round(), what])
			step += 3.0
	_check(obstructed.is_empty(), "nothing stands in any road %s" % [obstructed])

	# GPS reaches everything, by road.
	var start := Vector2(3, 14)
	var missing: Array = []
	for location in MAP.LOCATIONS:
		var goal: Vector2 = location.position
		var path := RoadRouter.route(start, goal)
		var end_gap := path[path.size() - 2].distance_to(goal) if path.size() > 1 else 999.0
		if end_gap > 45.0:
			missing.append("%s %.0f" % [location.id, end_gap])
	_check(missing.is_empty(), "the GPS finds a road to every place %s" % [missing])
	for exit in WorldData.EXITS:
		var goal := WorldData.v(exit.at)
		var path := RoadRouter.drive(start, goal)
		var length := RoadRouter.length(path)
		if path[path.size() - 1].distance_to(goal) > 2.0 or length > start.distance_to(goal) * 2.2 + 120.0:
			missing.append("%s %.0f" % [exit.name, length])
	_check(missing.is_empty(), "every highway exit is reachable directly %s" % [missing])
	var cross := RoadRouter.drive(Vector2(325, 330), Vector2(-320, -320))
	_check(cross[cross.size() - 1].distance_to(Vector2(-320, -320)) < 2.0, "there is a road from Port Aurora to Highridge (%.0f m)" % RoadRouter.length(cross))

	# Ground under your feet far away, and a way in and out of the new venues.
	var doors: Array = []
	for location in MAP.LOCATIONS:
		var at: Vector2 = location.position
		if maxf(absf(at.x), absf(at.y)) > 200.0 and (WorldData.near_road(at, 0.3) or WorldData.near_river(at, 1.0) or _blocked(at) != ""):
			doors.append(location.id)
	_check(doors.is_empty(), "new doorways are clear of roads and water %s" % [doors])
	player.global_position = Vector3(-200, 3.0, 250)
	await _frames(90)
	_check(player.global_position.y > -0.5 and player.global_position.y < 0.6, "the countryside holds you up (y %.2f)" % player.global_position.y)

	# Towns fill when you arrive and empty when you leave.
	_check(not world.residents.has("aurora"), "a distant city is not peopled")
	GameState.game_hour = 12
	player.global_position = Vector3(300, 0.2, 338)
	await _frames(240)
	_check(world.residents.has("aurora") and world.residents.aurora.size() >= 10, "Port Aurora has residents when you are there")
	var region: NavigationRegion3D = world.settlements.aurora
	_check(region.visible and region.navigation_mesh.get_polygon_count() > 0, "and streets they can walk")
	var moved := 0
	var starts: Array = world.residents.aurora.map(func(n): return n.global_position)
	await _frames(600)
	for index in starts.size():
		if world.residents.aurora[index].global_position.distance_to(starts[index]) > 1.0:
			moved += 1
	_check(moved >= 3, "they walk about (%d moved)" % moved)
	var fallen: int = world.residents.aurora.filter(func(n): return n.global_position.y < -0.5 or n.global_position.y > 3.0).size()
	_check(fallen == 0, "nobody falls through or floats")
	player.global_position = Vector3(-300, 0.2, -300)
	await _frames(90)
	_check(not world.residents.has("aurora") and not world.settlements.aurora.visible, "and it is put away when you leave")

	# Each body drives differently.
	var sports := VehicleStyle.handling_of("performance_coupe")
	var van := VehicleStyle.handling_of("delivery_van")
	_check(sports[0] > van[0] and sports[2] > van[2] and sports[3] > van[3], "a coupe is quicker, stops harder and turns faster than a van")
	var bodies: Dictionary = {}
	for id in GameState.VEHICLE_CATALOG:
		bodies[VehicleStyle.owned_style(id)] = true
	_check(bodies.size() >= 7, "the showroom has at least seven different bodies (%d)" % bodies.size())

	# Paid work out in the new places.
	var jobs := city.find_child("WorldJobs", true, false)
	var shut: Array = []
	for id in jobs.JOBS:
		for pair in [jobs.JOBS[id].board] + jobs.JOBS[id].points:
			var at := Vector2(pair[0], pair[1])
			if not _blocked(at).is_empty():
				shut.append("%s %s by %s" % [id, at, _blocked(at)])
	_check(shut.is_empty(), "every job marker can be walked to %s" % str(shut))
	GameState.jobs_done.clear()
	GameState.energy = 100
	var board: Vector2 = jobs.board_of("job_docks")
	player.global_position = Vector3(board.x, 0.2, board.y)
	await _frames(20)
	var offered: Array = city._available_interactions().map(func(a): return a.id)
	_check(offered.has("job_docks") and not offered.any(func(id): return str(id).begins_with("place_job")), "the harbour board offers work")
	var money: int = GameState.wallet
	jobs.start("job_docks")
	var stack: Vector2 = jobs.stack_of("job_docks")
	var drop: Array = jobs.JOBS.job_docks.points[0]
	player.global_position = Vector3(drop[0], 0.2, drop[1])
	await _frames(6)
	_check(jobs.remaining.size() == 5 and not jobs.put_down(), "walking to a marker empty-handed delivers nothing")
	for pair in jobs.JOBS.job_docks.points:
		player.global_position = Vector3(stack.x, 0.2, stack.y)
		await _frames(6)
		_check(city._available_interactions().any(func(a): return a.id == "pick_up") and jobs.pick_up(), "a crate is picked up at the stack")
		player.global_position = Vector3(pair[0], 0.2, pair[1])
		await _frames(6)
		_check(jobs.put_down() and GameState.held_item.is_empty(), "and put down at the marker")
	_check(jobs.active.is_empty() and GameState.wallet == money + 110, "finishing the job pays $110")
	_check(not jobs.start("job_docks"), "and it cannot be repeated the same day")
	_check(not jobs.start("job_solar"), "a job that is not built yet is not offered")
	for id in jobs.JOBS:
		if jobs.is_ready(id):
			var at: Vector2 = jobs.stack_of(id)
			_check(_blocked(at).is_empty() and not WorldData.near_river(at, 1.0), "the stack for %s can be reached" % id)
	var tractor: Node3D = world.tractors[0].body
	player.global_position = Vector3(-355, 0.2, 90)
	await _frames(40)
	var stood: Vector3 = tractor.global_position
	await _frames(120)
	_check(tractor.global_position.distance_to(stood) > 3.0, "tractors work the fields")
	_check(WorldData.SETTLEMENTS.any(func(p): return p.id == "maple") and world.settlements.has("ironside"), "there is a suburb and an industrial estate")

	# Getting out of your own car locks it, even if you were still rolling.
	GameState.owned_vehicles.append("used_sedan")
	GameState.active_vehicle_id = "used_sedan"
	GameState.car_is_locked = true
	await _frames(20)
	var car: CharacterBody3D = city.owned_vehicle
	car.global_position = Vector3(-60, 0.2, -320)
	car.rotation.y = PI / 2.0
	player.global_position = car.global_position + Vector3(0, 0, 2.0)
	await _frames(10)
	city._toggle_vehicle_entry()
	_check(is_instance_valid(car.driver) and not GameState.car_is_locked, "DRIVE unlocks and gets you in")
	car.current_speed = 18.0
	city._exit_owned_vehicle()
	_check(is_instance_valid(car.driver) and car.exit_requested, "EXIT on the move starts braking")
	await _frames(180)
	_check(not is_instance_valid(car.driver) and player.get_parent() != car, "and lets you out once stopped")
	_check(GameState.car_is_locked and car.locked, "leaving the car locks it without the phone")
	GameState.active_vehicle_id = ""
	GameState.owned_vehicles.erase("used_sedan")
	await _frames(10)

	# Cars stay out of buildings; drive targets sit outside them.
	var hospital := Vector2(-75, -45)
	_check(BuildingBlocks.rects.size() >= 30, "every enterable building keeps cars out (%d)" % BuildingBlocks.rects.size())
	var buried: Array = []
	for point in [Vector2(61, -15), Vector2(-62, 42), Vector2(-62, -45)]:
		if BuildingBlocks.inside(point, 1.0):
			buried.append(point)
	_check(buried.is_empty(), "drive mission targets are outside %s" % str(buried))
	var pull_up := BuildingBlocks.outside(Vector2(-70, -45))
	_check(not BuildingBlocks.inside(pull_up, 2.0) and pull_up.distance_to(Vector2(-70, -45)) < 12.0, "an old target inside the hospital moves to the street %s" % pull_up)
	GameState.owned_vehicles.append("used_sedan")
	GameState.active_vehicle_id = "used_sedan"
	await _frames(20)
	car = city.owned_vehicle
	for door in [[Vector3(-58, 0.2, -45), -PI / 2.0, hospital], [Vector3(-45, 0.2, -105), PI, Vector2(-45, -120)]]:
		car.global_position = door[0]
		car.rotation.y = door[1]
		car.current_speed = 0.0
		player.global_position = car.global_position + Vector3(0, 0, 2.0)
		await _frames(10)
		city._toggle_vehicle_entry()
		# Held at speed by hand: the touch controls release simulated presses.
		for i in 180:
			car.current_speed = 8.0
			await get_tree().physics_frame
		var at := Vector2(car.global_position.x, car.global_position.z)
		_check(at.distance_to(door[2]) < (door[0] as Vector3).distance_to(Vector3(door[2].x, 0.2, door[2].y)) - 1.0 and not BuildingBlocks.inside(at), "a car stops at the doorway and stays outside %s" % at)
		car.current_speed = 0.0
		car.exit_vehicle()
		await _frames(10)
	city._enter_destination_building(MAP.LOCATIONS.filter(func(l): return l.id == "old_town_hospital")[0])
	_check(BuildingBlocks.inside(Vector2(player.global_position.x, player.global_position.z)), "people still walk into buildings")
	city._exit_destination_building()
	GameState.active_vehicle_id = ""
	GameState.owned_vehicles.erase("used_sedan")
	await _frames(10)

	# The map curves like a real one.
	var bends := 0.0
	for index in range(1, loop.size() - 1):
		bends += absf((loop[index] - loop[index - 1]).angle_to(loop[index + 1] - loop[index]))
	_check(bends > TAU * 2.0, "the highway winds rather than running straight (%.1f turns)" % (bends / TAU))
	var east := WorldData.points_of(WorldData.ROADS[0][2])
	_check(east.size() > 20 and Array(east).any(func(p): return absf(p.y) > 12.0), "country roads curve")

	# A called car arrives right in front of you.
	GameState.owned_vehicles.append("used_sedan")
	for spot in [Vector3(-200, 0.2, 250), Vector3(0, 0.2, 9), Vector3(-56, 0.2, -45), Vector3(300, 0.2, 338)]:
		player.global_position = spot
		player.face_direction(Vector3(-1, 0, 0))
		await _frames(10)
		_check(city.call_vehicle("used_sedan"), "the car can be called at %s" % spot)
		await _frames(5)
		var car_at: Vector3 = city.owned_vehicle.global_position
		var gap := Vector2(car_at.x - player.global_position.x, car_at.z - player.global_position.z)
		_check(gap.length() <= 4.5 and city.drive_button.visible and not BuildingBlocks.inside(Vector2(car_at.x, car_at.z)), "it is within reach (%.1f m)" % gap.length())
		if spot.x < -100:
			_check(gap.normalized().dot(Vector2(-1, 0)) > 0.95, "and straight ahead on open ground")
	GameState.active_vehicle_id = ""
	GameState.owned_vehicles.erase("used_sedan")
	await _frames(10)

	# No far corner is left empty or cut off.
	var lonely: Array = []
	for place in WorldPlaces.PLACES:
		var entrance := WorldPlaces.spot(place, 0.0, 24.0)
		var route := RoadRouter.drive(Vector2(0, 9), entrance)
		var job: String = "job_" + str(place.id)
		if route[route.size() - 1].distance_to(entrance) > 3.0 or not WorldJobs.JOBS.has(job):
			lonely.append(place.id)
		else:
			for pair in [WorldJobs.JOBS[job].board] + WorldJobs.JOBS[job].points:
				if _blocked(WorldData.v(pair)) != "" or WorldData.near_river(WorldData.v(pair), 1.0):
					lonely.append("%s %s" % [place.id, pair])
	_check(lonely.is_empty(), "every new place has a road and reachable work %s" % [lonely])
	var bare := 0.0
	var worst := Vector2.ZERO
	for x in range(-440, 441, 40):
		for z in range(-440, 441, 40):
			var point := Vector2(x, z)
			if absf(point.x) < 200.0 and absf(point.y) < 200.0:
				continue
			var gap := INF
			for segment in WorldData.segments():
				gap = minf(gap, WorldData.distance_to_segment(point, segment[0], segment[1]))
			if gap > bare:
				bare = gap
				worst = point
	_check(bare < 110.0, "no ground inside the highway is far from a road (%.0f m at %s)" % [bare, worst])

	# Highway traffic.
	_check(traffic.vehicles.size() >= 20, "the highway is busy (%d vehicles)" % traffic.vehicles.size())
	var kinds: Dictionary = {}
	for record in traffic.vehicles:
		kinds[record.kind] = true
	_check(kinds.size() == 6, "tankers, coaches, trucks, vans and cars")
	var first: Dictionary = traffic.vehicles[0]
	var was: float = first.s
	await _frames(120)
	_check(fposmod(first.s - was, traffic.total) > 15.0, "traffic moves at highway speed")
	var off: Array = traffic.vehicles.filter(func(r): return not WorldData.on_highway(Vector2(r.body.global_position.x, r.body.global_position.z)))
	_check(off.is_empty(), "and stays on the highway")
	var ahead: Transform3D = traffic.pose(first.s + 30.0 * first.direction, first.direction)
	player.global_position = ahead.origin + Vector3(0, 0.2, 0)
	var closest := 999.0
	for i in 240:
		player.global_position = ahead.origin + Vector3(0, 0.2, 0)
		await get_tree().physics_frame
		closest = minf(closest, first.body.global_position.distance_to(player.global_position))
	_check(closest > first.half + 0.8 and first.now < 2.0, "it stops rather than run you over (%.1f m, %.1f m/s)" % [closest, first.now])

	await _stations_uniforms_and_roofs(player)

func _stations_uniforms_and_roofs(player: CharacterBody3D) -> void:
	# Filling stations: five in the city, and they repair and respray for money.
	var bays := get_tree().get_nodes_in_group("gas_station_bays")
	var in_city := bays.filter(func(b): return absf(b.global_position.x) < 180.0 and absf(b.global_position.z) < 180.0)
	_check(in_city.size() == 5, "five filling stations in the city (%d)" % in_city.size())
	_check(bays.size() > in_city.size(), "and working bays on the highway (%d in all)" % bays.size())
	var walled: Array = []
	for bay in in_city:
		var at := Vector2(bay.global_position.x, bay.global_position.z)
		if _blocked(at) != "":
			walled.append("%s %s" % [at.round(), _blocked(at)])
	_check(walled.is_empty(), "every city bay can be driven into %s" % [walled])
	var car = load("res://scripts/owned_vehicle.gd").new()
	car.vehicle_id = "test_saloon"
	car.position = Vector3(-200, 0.5, 250)
	city.add_child(car)
	await _frames(5)
	var wallet_was := GameState.wallet
	GameState.wallet = 5000
	GameState.free_respray = ""
	car.vehicle_condition = 40.0
	var cost := GasStation.repair_cost(40.0)
	_check(GameState.station_repair(car) and car.vehicle_condition > 99.0 and GameState.wallet == 5000 - cost, "a repair costs $%d and restores the car" % cost)
	var money := GameState.wallet
	_check(GameState.station_respray(car) and GameState.wallet == money, "the respray after a repair is free")
	var colour := str(GameState.vehicle_paint.get(car.vehicle_id, ""))
	_check(GameState.station_respray(car) and GameState.wallet == money - GasStation.RESPRAY_COST, "a respray on its own is charged")
	_check(str(GameState.vehicle_paint.get(car.vehicle_id, "")) != colour, "and changes the colour")
	GameState.wallet = 10
	car.vehicle_condition = 40.0
	_check(not GameState.station_repair(car) and car.vehicle_condition == 40.0 and GameState.wallet == 10, "no money, no repair")
	car.vehicle_condition = 100.0
	GameState.wallet = wallet_was
	GameState.vehicle_paint.erase("test_saloon")
	car.queue_free()

	# Prisoners and officers are dressed differently.
	var wardrobe = load("res://scripts/character_wardrobe.gd")
	_check(wardrobe.uniform_of("inmate_3") == "prisoner" and wardrobe.uniform_of("prisoner_player") == "prisoner", "inmates and a jailed player wear the prisoner uniform")
	_check(wardrobe.uniform_of("guard_1") == "officer" and wardrobe.uniform_of("attendant_prison") == "officer", "prison staff wear the officer uniform")
	_check(wardrobe.uniform_of("resident_1") == "", "nobody else is in uniform")

	var stand_in := Node3D.new()
	for part in 3:
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		stand_in.add_child(mesh)
	wardrobe.apply(stand_in, "inmate_14", "casual-man")
	var numbers := stand_in.find_children("*", "Label3D", true, false)
	_check(numbers.size() == 1 and str(numbers[0].text) == "IC-2014", "a prisoner's number is on the uniform")
	stand_in.free()

	# Traffic drives the city roads and keeps out of the walls.
	player.global_position = Vector3(-8, 0.2, 60)
	await _frames(600)
	var flow := get_tree().get_nodes_in_group("road_vehicles").filter(func(c): return c.visible and c.global_position.distance_to(player.global_position) < 150.0)
	_check(flow.size() >= 6, "there is traffic around you (%d)" % flow.size())
