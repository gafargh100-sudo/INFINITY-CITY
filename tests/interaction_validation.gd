extends Node
## Scenario tests for the contextual interaction button and its choice menu.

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
	print("INFINITY_CITY_INTERACTION_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

func _npc(id: String) -> Node3D:
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if str(npc.get("npc_id")) == id:
			return npc
	return null

func _place(node: Node3D, at: Vector3) -> void:
	node.global_position = at
	node.set_physics_process(false)

## Moves everyone else away so each scenario only has the people it placed.
func _clear_area(centre: Vector3, keep: Array) -> void:
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if not npc in keep and npc.global_position.distance_to(centre) < 10.0:
			_place(npc, npc.global_position + Vector3(0, 0, 400))

func _ids() -> Array:
	return city._available_interactions().map(func(a): return a.id)

## Story cutscenes pause input in game; skip past them in the test.
func _skip_cinematic() -> void:
	await _frames(3)
	if city.story_movie.playing:
		city.story_movie.close()
	if StoryCinematicDirector.is_playing():
		StoryCinematicDirector._finish(GameState.player)

func _press() -> void:
	await _skip_cinematic()
	city._update_interaction_prompt()
	city.interaction_button.pressed.emit()
	await _frames(2)

func _pick(id: String) -> bool:
	for button in city.interaction_menu._list.get_children():
		if str(button.get_meta("action_id")) == id:
			button.pressed.emit()
			await _frames(3)
			return true
	return false

func _location(id: String) -> Dictionary:
	for location in city.MAP_SCRIPT.LOCATIONS:
		if location.id == id:
			return location
	return {}

func _run() -> void:
	var player: Node3D = GameState.player
	GameState.is_in_prison = false
	GameState.car_is_parked = true
	var maya := _npc("maya")
	var brad := _npc("brad")

	# 1. A person standing in a doorway must not hide the entrance.
	var door: Vector2 = _location("city_bank").position
	var at_door := Vector3(door.x, 0.2, door.y)
	_place(player, at_door)
	player.set_physics_process(false)
	_place(maya, at_door + Vector3(0, 0, 1.2))
	_clear_area(at_door, [maya])
	await _frames(3)
	_check(_ids().has("talk_maya") and _ids().has("place_city_bank"), "blocked entrance offers both talk and enter: %s" % str(_ids()))
	_check(city.interaction_button.text.begins_with("CHOOSE ACTION"), "button reads CHOOSE ACTION")
	await _press()
	_check(city.interaction_menu.visible and not GameState.dialogue_active and city.current_building_id.is_empty(), "pressing opens the menu and does nothing yet")
	await get_tree().process_frame
	var rect: Rect2 = city.interaction_menu.get_global_rect()
	_check(get_viewport().get_visible_rect().encloses(rect), "menu fits on screen: %s" % str(rect))
	_check(await _pick("place_city_bank"), "ENTER can be chosen")
	_check(city.current_building_id == "city_bank" and not city.interaction_menu.visible, "choosing ENTER goes inside")

	# 2. Inside: staff and exit are both offered.
	await _frames(5)
	var nadia: Node3D = null
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if npc.get("is_attendant") and str(npc.get("attendant_role")) == "bank":
			nadia = npc
	_place(player, nadia.global_position + Vector3(0, 0, 1.5))
	await _frames(2)
	_check(_ids().has("talk_" + nadia.npc_id) and _ids().has("exit_building"), "indoors offers staff and exit: %s" % str(_ids()))
	await _press()
	await _pick("exit_building")
	_check(city.current_building_id.is_empty(), "EXIT leaves the building")

	_place(player, at_door)
	await _frames(3)
	_check(not _ids().has("talk_" + nadia.npc_id), "indoor staff are not reachable through the wall: %s" % str(_ids()))

	# 3. Meet Brad inside the bank, the case reported as TALK TO BRAD.
	GameState.call_brad_to_meeting("bank")
	brad.set_physics_process(true)
	brad.meeting_elapsed = 59.9
	await _frames(20)
	_check(GameState.brad_meeting_arrived, "Brad reaches the meeting point")
	var meet_at: Vector3 = brad.global_position
	await _frames(120)
	_check(brad.global_position.distance_to(meet_at) < 0.5, "Brad waits there instead of wandering off")
	city._enter_destination_building(_location("city_bank"))
	_place(player, brad.global_position + Vector3(-1.5, 0, 0))
	await _frames(3)
	_check(_ids().has("meet_brad") and _ids().has("talk_brad") and _ids().has("exit_building"), "indoors with Brad offers meet, talk and exit: %s" % str(_ids()))
	await _press()
	await _pick("meet_brad")
	_check(GameState.brad_crew_ready and GameState.brad_is_companion, "MEET BRAD completes the objective")
	city._exit_destination_building()
	GameState.brad_is_companion = false
	brad.set("is_companion", false)

	# 4. Meeting at the plaza while Brad is still finishing his walk.
	var plaza := Vector3(0, 0.2, 1.5)
	GameState.call_brad_to_meeting("plaza")
	_place(brad, Vector3(0, 0.2, -1.0))
	_place(player, plaza)
	_clear_area(plaza, [brad])
	await _frames(3)
	_check(GameState.brad_meeting_active and _ids().has("meet_brad"), "meeting is recognised before Brad is flagged arrived: %s" % str(_ids()))
	_check(_ids().has("place_central_plaza"), "the plaza itself stays available")
	await _press()
	await _pick("meet_brad")
	_check(GameState.brad_crew_ready and not GameState.brad_meeting_active, "meeting completes")
	_place(brad, Vector3(0, 0.2, 400))
	GameState.dialogue_active = false

	# 5. Vehicle deal objective "Meet Brad".
	_place(maya, Vector3(0, 0.2, 420))
	GameState.brad_network_job_stage = 1
	GameState.brad_network_job_time_remaining = 600.0
	var deal_spot := Vector3(-30, 0.2, 9)
	_place(player, deal_spot)
	_clear_area(deal_spot, [])
	_place(brad, deal_spot + Vector3(1.5, 0, 0))
	await _skip_cinematic()
	await _frames(3)
	_check(_ids().has("brad_deal"), "deal objective offered: %s" % str(_ids()))
	await _press()
	await _pick("brad_deal")
	_check(GameState.brad_network_job_stage == 2, "deal objective advances")
	GameState.brad_network_job_stage = 0
	_place(brad, Vector3(0, 0.2, 400))

	# 6. A single action still runs directly, and mission delivery is recognised.
	var open_spot := Vector3(30, 0.2, 9)
	_place(player, open_spot)
	_place(maya, open_spot + Vector3(1.5, 0, 0))
	_clear_area(open_spot, [maya])
	GameState.mission_stage = 2
	await _frames(3)
	city._update_interaction_prompt()
	_check(city.interaction_button.text == "★ GIVE PARCEL TO MAYA", "single mission action named on button: %s" % city.interaction_button.text)
	await _press()
	_check(GameState.mission_stage == 3 and not city.interaction_menu.visible, "single action runs without a menu")
	GameState.dialogue_active = false

	# 7. Two people, a taxi or car nearby: all listed; cancel and stale choices are safe.
	var daniel := _npc("stranger_1")
	_place(daniel, open_spot + Vector3(-1.5, 0, 0))
	await _frames(2)
	await _press()
	_check(city.interaction_menu.option_ids().size() == 2, "two neighbours are both listed")
	city.interaction_menu.close()
	_check(not GameState.dialogue_active, "cancel does nothing")
	await _press()
	_place(daniel, Vector3(0, 0.2, 400))
	await _pick("talk_stranger_1")
	_check(not GameState.dialogue_active, "a choice that walked away is rejected safely")
	city.call_vehicle(GameState.owned_vehicles[0]) if not GameState.owned_vehicles.is_empty() else null
	if is_instance_valid(city.owned_vehicle):
		_place(player, city.owned_vehicle.global_position + Vector3(2.5, 0.2, 0))
		_place(maya, player.global_position + Vector3(0, 0, 1.5))
		await _frames(3)
		_check(_ids().has("drive_car") and _ids().has("talk_maya"), "own car and person both listed: %s" % str(_ids()))
		await _press()
		await _pick("drive_car")
		_check(_ids() == ["leave_car"], "while driving only EXIT CAR is offered: %s" % str(_ids()))
		city._exit_owned_vehicle()
		await _frames(3)

	# 8. Prison: activity and cellmate are both offered.
	GameState.is_in_prison = true
	GameState.prison_seconds_left = GameState.PRISON_SENTENCE
	await _frames(60)
	await _skip_cinematic()
	PrisonManager.ensure_player_cell()
	var spot: Dictionary = PrisonComplex.activities()[0]
	var held := 0
	while PrisonManager.inmates[held].cell < 0:
		held += 1
	var mate_id := "inmate_%02d" % (held + 1)
	var cellmate := _npc(mate_id)
	_place(player, spot.position)
	_place(cellmate, spot.position + Vector3(1.2, 0, 0))
	await _frames(45) # The prison refreshes who is in view twice a second.
	_check(_ids().has("prison_" + str(spot.id)) and _ids().has("talk_" + mate_id), "prison offers activity and cellmate: %s" % str(_ids()))
	GameState.is_in_prison = false
