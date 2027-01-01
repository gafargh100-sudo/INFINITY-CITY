extends Node

# Sitting and lying down only happen on real furniture.

var _failures := 0
var city: Node


func _ready() -> void:
	_run.call_deferred()


func _check(passed: bool, label: String) -> void:
	print(("PASS: " if passed else "FAIL: ") + label)
	if not passed:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _put(at: Vector3) -> void:
	GameState.player.call("stand_up")
	GameState.player.global_position = at
	GameState.player.velocity = Vector3.ZERO
	await _frames(20)


func _body() -> Node3D:
	return GameState.player.get("visual_root")


func _run() -> void:
	city = load("res://scenes/main.tscn").instantiate()
	GameState.story_flags["intro_seen"] = true
	add_child(city)
	await _frames(90)
	var player := GameState.player

	_check(_body().get_child_count() > 0, "you have a body even before your model has downloaded")

	await _put(Vector3(0, 0.2, 9))
	_check(not city.sit_button.visible and not city.lie_button.visible, "no SIT or LIE DOWN in the open street")
	player.call("toggle_sit")
	_check(not player.sitting, "you cannot sit on nothing")

	await _put(Vector3(-36, 0.2, -8.6))
	_check(city.sit_button.visible and not city.lie_button.visible, "a street bench offers SIT only")
	player.call("toggle_sit")
	await _frames(20)
	_check(player.sitting and absf(_body().global_position.z - -9.4) < 0.4 and not is_instance_valid(player.seat) and city.sit_button.text == "STAND", "you sit on the bench itself, with no chair appearing")
	Input.action_press("move_back")
	await _frames(20)
	Input.action_release("move_back")
	_check(not player.sitting and _body().position.length() < 0.3, "walking off gets you up")

	var room: Vector3 = city._create_home_interior("Test Home")
	var base: Vector3 = city.current_home_interior.global_position
	await _put(base + Vector3(1.4, 0.2, -2.5))
	_check(city.lie_button.visible and city.sit_button.visible, "a bed at home offers SIT and LIE DOWN")
	player.call("toggle_lie")
	await _frames(20)
	_check(player.lying and absf(_body().global_position.y - (base.y + 0.93)) < 0.1 and _body().global_basis.y.z < -0.9 and city.lie_button.text == "GET UP", "you lie on the mattress, head at the pillow end")
	GameState.game_hour = 14
	await _frames(3)
	_check(city.sleep_button.visible, "lying in your bed offers SLEEP")
	var box: Rect2 = city.sleep_button.get_global_rect()
	_check(not box.intersects(city.lie_button.get_global_rect()) and not box.intersects(city.sit_button.get_global_rect()), "SLEEP does not cover GET UP or SIT")
	city._sleep()
	_check(GameState.game_hour == 14, "you cannot sleep away the afternoon")
	GameState.game_hour = 23
	var day: int = GameState.world_day
	GameState.energy = 10
	city._sleep()
	_check(GameState.game_hour == 7 and GameState.game_minute <= 1 and GameState.world_day == day + 1 and GameState.energy == 100 and player.lying, "sleeping at night wakes you at 07:00 the next day, rested")
	var energy: int = GameState.energy
	GameState.energy = 40
	await _frames(400)
	_check(GameState.energy > 40, "lying down brings energy back")
	GameState.energy = energy
	player.call("toggle_lie")
	await _frames(5)
	_check(not player.lying and _body().global_basis.y.y > 0.99, "getting up stands you upright")
	player.call("toggle_sit")
	await _frames(20)
	_check(player.sitting and _body().global_position.y < base.y + 0.4, "you can sit on the edge of the bed")
	await _put(base + Vector3(-2.6, 0.2, -1.0))
	_check(city.sit_button.visible and not city.lie_button.visible, "the sofa offers SIT")

	GameState.game_hour = 22.0
	GameState.arrest_player()
	await _frames(60)
	var cell := PrisonManager.player_cell
	await _put(PrisonComplex.ORIGIN + Vector3(PrisonComplex.cell_side(cell) * 14.8, PrisonComplex.cell_height(cell) + 0.1, PrisonComplex.cell_z(cell) + 0.7))
	_check(city.lie_button.visible and city.sit_button.visible, "beside your bunk you can sit or lie (cell %d)" % (cell + 1))
	player.call("toggle_lie")
	await _frames(20)
	var cell_floor: float = PrisonComplex.ORIGIN.y + PrisonComplex.cell_height(cell)
	_check(player.lying and _body().global_position.y > cell_floor + 0.4 and _body().global_position.y < cell_floor + 1.2, "you lie on the lower bunk")

	var left: float = GameState.prison_seconds_left
	GameState.game_hour = 22
	await _frames(3)
	city._sleep()
	_check(GameState.game_hour == 7 and GameState.prison_seconds_left > left - 2.0, "sleeping in your cell passes the night but not your sentence")

	# The cellmate shares the benches with you.
	var director: Node = city.prison_director
	var mate: Node = null
	for index in director.prisoners.size():
		if director.is_cellmate(index):
			mate = director.prisoners[index]
	_check(mate != null, "you have a cellmate")
	if mate != null:
		var side := PrisonComplex.cell_side(cell)
		var home := PrisonComplex.ORIGIN + Vector3(side * 14.3, PrisonComplex.cell_height(cell), PrisonComplex.cell_z(cell))
		GameState.game_hour = 14
		await _frames(10) # Let the prison take up the new part of the day first.
		var route: Array[Vector3] = director.route_for(director.prisoners.find(mate), "lockup")[0]
		mate.set("phase_pose", "cell")
		mate.call("place", route)
		var across := -signf(route.back().z - home.z) # The bench he is not at.
		await _put(home + Vector3(0, 0.1, across * 1.35))
		player.call("toggle_sit")
		await _frames(150)
		var theirs: Node3D = mate.get("rest_spot")
		var mine: Node3D = player.rest_spot
		_check(player.sitting and theirs != null and theirs != mine and str(mate.get("activity_pose")) == "sit_talk", "your cellmate sits on the bench facing you")
		var them: Node3D = mate.get("character_model")
		_check(absf(them.global_position.z - _body().global_position.z) > 2.5, "you are across the cell from each other")
		player.call("stand_up")
		var there: Vector3 = mate.global_position
		await _put(there + Vector3(-side * 0.8, 0.1, 0))
		player.call("toggle_sit")
		await _frames(30)
		if player.rest_spot == theirs:
			_check(_body().global_position.distance_to(them.global_position) > 0.55, "beside each other, not inside each other")
		else:
			_check(false, "you can sit beside your cellmate")
		player.call("stand_up")
		GameState.game_hour = 23
		await _frames(10)
		mate.call("place", route)
		await _frames(90)
		var cell_bed: Node3D = mate.get("rest_spot")
		_check(cell_bed != null and bool(cell_bed.get_meta("upper", false)) and them.global_position.y > home.y + 1.5 and them.global_basis.y.normalized().z > 0.9, "at night your cellmate sleeps on the top bunk")
		GameState.game_hour = 14
		await _frames(10)
		mate.call("place", route)
		await _frames(60)
		_check(them.global_position.y < home.y + 1.0, "and gets down in the day")

	# Residents use real benches too, and never sit on thin air.
	GameState.release_from_prison()
	await _put(Vector3(-36, 0.2, -8.2))
	var resident: Node3D = null
	for person in get_tree().get_nodes_in_group("talkable_npcs"):
		if str(person.get("npc_id")).begins_with("citizen_"):
			resident = person
			break
	_check(resident != null, "found a resident")
	if resident != null:
		resident.process_mode = Node.PROCESS_MODE_INHERIT
		resident.set("inside", false)
		resident.visible = true
		(resident.get("route") as Array).clear()
		resident.global_position = Vector3(-37.2, 0.1, -8.6)
		resident.set("home_position", resident.global_position)
		for i in 240:
			resident.set("activity_pose", "sit")
			resident.set("activity_timer", 5.0)
			resident.set("greet_cooldown", 20.0)
			resident.set("wait_time", 5.0)
			await get_tree().process_frame
		var bench: Node3D = resident.get("rest_spot")
		var figure: Node3D = resident.get("character_model")
		_check(bench != null and figure != null and figure.global_position.distance_to(bench.global_position) < 1.5, "a resident walks to a bench and sits on it")

	print("INFINITY_CITY_REST_TESTS: " + ("PASS" if _failures == 0 else "FAIL"))
	get_tree().quit(0 if _failures == 0 else 1)
