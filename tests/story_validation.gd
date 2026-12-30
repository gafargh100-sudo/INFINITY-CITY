extends Node
## Plays story mode from a new game to the end of Chapter 4 with the real
## interaction button, then checks saving and older saves.

var city: Node
var failures := 0

func _ready() -> void:
	var existed := FileAccess.file_exists(GameState.SAVE_PATH)
	var backup := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if existed else PackedByteArray()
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
	print("INFINITY_CITY_STORY_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

func _skip_cinematic() -> void:
	await _frames(3)
	if city.story_movie.playing:
		city.story_movie.close()
	if StoryCinematicDirector.is_playing():
		StoryCinematicDirector._finish(GameState.player)

func _npc(id: String) -> Node3D:
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if str(npc.get("npc_id")) == id:
			return npc
	return null

func _go(at: Vector3) -> void:
	GameState.player.global_position = at
	await _frames(4)
	await _skip_cinematic()

func _ids() -> Array:
	return city._available_interactions().map(func(a): return a.id)

## Presses the interaction button and, if a menu opens, picks the action.
func _do(action_id: String) -> bool:
	await _skip_cinematic()
	if not _ids().has(action_id):
		_check(false, "action %s is offered (got %s, step %s)" % [action_id, str(_ids()), GameState.STORY.step(GameState)])
		return false
	city._update_interaction_prompt()
	city.interaction_button.pressed.emit()
	await _frames(2)
	if city.interaction_menu.visible:
		for button in city.interaction_menu._list.get_children():
			if str(button.get_meta("action_id")) == action_id:
				button.pressed.emit()
				break
	await _frames(3)
	return true

func _talk(id: String, choice_id: String = "") -> bool:
	var npc := _npc(id)
	npc.set_physics_process(false)
	await _go(npc.global_position + Vector3(0, 0, 1.4))
	if not await _do("talk_" + id):
		return false
	var found := choice_id.is_empty()
	for index in GameState.dialogue_choices.size():
		if str(GameState.dialogue_choices[index].id) == choice_id:
			GameState.respond_to_dialogue(index)
			found = true
			break
	if not found:
		_check(false, "%s offers %s (got %s)" % [id, choice_id, str(GameState.dialogue_choices.map(func(c): return c.id))])
	_close()
	await _frames(3)
	return found

func _close() -> void:
	GameState.dialogue_active = false
	GameState.dialogue_choices.clear()

func _choices(id: String) -> Array:
	var npc := _npc(id)
	GameState.talk_to_npc(npc)
	var ids: Array = GameState.dialogue_choices.map(func(c): return c.id)
	_close()
	return ids

func _objective() -> String:
	var list: Array = city.OBJECTIVES.list(GameState)
	return str(list[0].id) if not list.is_empty() else ""

func _run() -> void:
	var story: GDScript = GameState.STORY
	GameState.hunger = 100
	_check(GameState.chapter == 1 and story.step(GameState) == "story_brad", "a new game starts at chapter 1, finding Brad")
	if is_instance_valid(city.controls_help):
		city.controls_help._close()
	await _frames(6)
	var movie: CanvasLayer = city.story_movie
	_check(movie.playing and movie._prompt.visible and get_tree().paused, "chapter 1 offers WATCH or SKIP and pauses the city")
	for chapter in [1, 2, 3, 4]:
		var seconds: float = movie.running_time(chapter)
		_check(seconds >= 60.0 and seconds <= 130.0, "chapter %d movie runs %d seconds" % [chapter, int(seconds)])
	_check(not city.hud_layer.visible and not city.mobile_controls.visible, "no game buttons sit on top of the movie")
	movie._prompt.find_child("Watch", true, false).pressed.emit()
	await _frames(40)
	_check(not city.hud_layer.visible and not city.mobile_controls.visible, "the screen stays clean while it plays")
	_check(movie.lines.size() > 10 and movie.line_index == 0 and get_viewport().get_camera_3d() == movie._camera, "the movie takes over the camera")
	movie._screen.get_node("Tap").pressed.emit()
	await _frames(2)
	_check(movie.line_index == 1, "a tap moves to the next line")
	var seen := 0.0
	for i in 8000:
		if not movie.playing:
			break
		movie._process(0.5)
		seen += 0.5
	_check(not movie.playing and not get_tree().paused and get_viewport().get_camera_3d() != null, "the movie ends by itself and hands the city back")
	await _frames(5)
	city.replay_chapter_movie()
	movie.watch()
	await _frames(5)
	movie._screen.get_node("SkipMovie").pressed.emit()
	await _frames(3)
	_check(not movie.playing and not get_tree().paused and GameState.player.visible, "SKIP MOVIE returns straight to the mission")
	_check(_objective() == "story_brad", "GPS starts on Brad: " + _objective())
	_check(not _choices("maya").has("accept_help"), "Maya's job waits until you have met Brad")

	# Chapter 1
	await _talk("brad", "story_start")
	_check(story.step(GameState) == "meet_maya" and _objective() == "meet_maya", "Brad leads to Maya")
	_check(not _choices("stranger_1").has("accept_help"), "Daniel's job is not offered early")
	await _talk("maya", "accept_help")
	_check(story.step(GameState) == "clue_cafe", "accepting starts the trail at the cafe")
	await _go(GameState.objective_position)
	_check(GameState.mission_stage == 1 and not _ids().has("parcel_sealed"), "the parcel cannot be found before following the clues")
	await _go(Vector3(story.CAFE_DOOR.x, 0.2, story.CAFE_DOOR.y))
	await _do("clue_cafe")
	_check(GameState.dialogue_active and GameState.dialogue_choices.size() == 1, "the clue is shown with a continue button")
	await _frames(120)
	_check(GameState.dialogue_active and city.dialogue_panel.visible, "the clue stays on screen until you continue")
	GameState.respond_to_dialogue(0)
	_check(not GameState.dialogue_active and story.step(GameState) == "clue_market", "continue closes it and points to the market")
	await _go(Vector3(story.MARKET_DOOR.x, 0.2, story.MARKET_DOOR.y))
	await _do("clue_market")
	_close()
	await _frames(200)
	_check(GameState.mission_stage == 1, "the first mission has no countdown that can fail you")
	await _go(GameState.objective_position)
	_check(_ids().has("parcel_sealed") and _ids().has("parcel_cash"), "the parcel gives a real choice: " + str(_ids()))
	var cash: int = GameState.wallet
	await _do("parcel_sealed")
	_close()
	_check(GameState.mission_stage == 2 and GameState.wallet == cash and GameState.story_flags.has("honest"), "keeping it sealed is remembered")
	await _talk("maya")
	_check(GameState.mission_stage == 3 and GameState.wallet == cash + 150, "Maya pays for the honest return")
	_check(GameState.chapter == 1 and story.step(GameState) == "story_report", "the chapter ends by telling Brad")
	await _talk("brad", "story_report")
	await _frames(4)
	_check(GameState.chapter == 2 and GameState.owned_vehicles.has("used_sedan"), "chapter 1 completes and Brad's sedan is yours")
	await _skip_cinematic()

	# Chapter 2
	_check(story.step(GameState) == "talk_daniel" and _objective() == "talk_daniel", "chapter 2 points to Daniel")
	await _talk("stranger_1", "accept_help")
	await _go(GameState.side_mission_target)
	await _frames(10)
	_check(GameState.side_mission_stage == 2, "Daniel's phone is found")
	await _talk("stranger_1")
	await _frames(4)
	_check(GameState.chapter == 3, "chapter 2 completes")

	# Chapter 3
	_check(story.step(GameState) == "friend_start", "chapter 3 sends you back to Daniel")
	await _talk("stranger_1", "friend_delivery_offer")
	var amina := _npc("stranger_2")
	amina.set_physics_process(false)
	await _go(amina.global_position + Vector3(0, 0, 1.5))
	await _frames(10)
	await _talk("stranger_2", "friend_delivery_receive")
	await _talk("stranger_1", "friend_delivery_report")
	_check(GameState.friend_mission_stage == 4 and story.step(GameState) == "referral", "the delivery leads to the patient referral")
	GameState.start_patient_transport_run()
	var grace := _npc("stranger_6")
	grace.set_physics_process(false)
	await _go(grace.global_position + Vector3(0, 0, 2.5))
	await _frames(10)
	_check(city.call_vehicle("used_sedan"), "the story car can be called by phone")
	await _frames(10)
	city.owned_vehicle.global_position = grace.global_position + Vector3(4.0, 0.0, 0.0)
	await _talk("stranger_6", "patient_transport_pickup")
	_check(GameState.patient_transport_stage == 3, "Grace gets into your car")
	await _go(city.owned_vehicle.global_position + Vector3(2.0, 0.0, 0.0))
	city._toggle_vehicle_entry()
	await _frames(5)
	var hospital: Vector3 = GameState.patient_transport_destination
	for i in 20:
		city.owned_vehicle.global_position = Vector3(hospital.x, city.owned_vehicle.global_position.y, hospital.z)
		await get_tree().physics_frame
		if GameState.patient_transport_stage == 4:
			break
	_check(GameState.patient_transport_stage == 4, "Grace arrives at the hospital")
	city._exit_owned_vehicle()
	GameState.collect_patient_transport_payment()
	await _frames(4)
	_check(GameState.chapter == 4, "chapter 3 completes")
	await _skip_cinematic()

	# Chapter 4
	_check(story.step(GameState) == "story_deal" and _objective() == "story_deal", "chapter 4 points to Brad's deal: " + _objective())
	await _talk("brad", "story_deal")
	_check(GameState.brad_network_job_stage == 2 and _objective() == "brad_job_2", "the deal starts and points to the broker")
	await _go(GameState.brad_network_job_target)
	await _frames(10)
	_check(GameState.brad_network_job_stage == 3, "the papers are collected")
	await _go(city.owned_vehicle.global_position + Vector3(2.0, 0.0, 0.0))
	city._toggle_vehicle_entry()
	await _frames(5)
	var client: Vector3 = GameState.brad_network_job_target
	for i in 20:
		city.owned_vehicle.global_position = Vector3(client.x, city.owned_vehicle.global_position.y, client.z)
		await get_tree().physics_frame
		if GameState.brad_network_job_stage == 4:
			break
	await _frames(5)
	_check(GameState.brad_network_job_stage == 4 and GameState.chapter == 5, "chapter 4 completes and the story waits for chapter 5")
	_check(GameState.get_mission_text().contains("next update"), "the screen says what comes next: " + GameState.get_mission_text())

	# Saving
	GameState.chapter = 1
	GameState.story_flags = {}
	GameState.load_game()
	_check(GameState.chapter == 5 and GameState.story_flags.has("honest"), "progress and choices are saved")
	var config := ConfigFile.new()
	config.load(GameState.SAVE_PATH)
	config.erase_section("story")
	config.save(GameState.SAVE_PATH)
	GameState.load_game()
	_check(GameState.chapter == 5, "a save from before story mode keeps its progress")
