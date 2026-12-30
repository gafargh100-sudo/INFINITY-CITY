extends Node

const MAP_VIEW_SCRIPT = preload("res://scripts/map_view.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const TAXI_SCRIPT = preload("res://scripts/taxi_vehicle.gd")
const OWNED_VEHICLE_SCRIPT = preload("res://scripts/owned_vehicle.gd")
const TRAFFIC_SCRIPT = preload("res://scripts/traffic_vehicle.gd")
const TRAFFIC_SIGNAL_SCRIPT = preload("res://scripts/traffic_signal.gd")
const CITY_LIFE_SCRIPT = preload("res://scripts/city_life_director.gd")
const CONVERSATION_PERFORMANCE = preload("res://scripts/conversation_performance.gd")

func _ready() -> void:
	var save_existed := FileAccess.file_exists(GameState.SAVE_PATH)
	var save_backup := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if save_existed else PackedByteArray()
	var failures: Array[String] = []
	_test_game_clock(failures)
	_test_temperaments(failures)
	_test_prison_sentence_clock(failures)
	_test_protagonist_switching(failures)
	_test_dialogue_response(failures)
	_test_friend_network_mission(failures)
	_test_broken_promise_behaviour(failures)
	_test_patient_transport_referral(failures)
	await _test_patient_transport_requires_passenger(failures)
	_test_patient_transport_resume(failures)
	_test_brad_network_job(failures)
	_test_vehicle_presentation(failures)
	_test_free_destination_route(failures)
	_test_resident_life_and_taxi(failures)
	_test_deeper_city_life(failures)
	_test_conversation_performance(failures)
	await _test_vehicle_panel_deformation(failures)
	_test_story_cinematic_director(failures)
	_restore_save_file(save_existed, save_backup)
	if failures.is_empty():
		print("INFINITY_CITY_CORE_TESTS: PASS")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error("INFINITY_CITY_CORE_TESTS: FAIL: " + failure)
		get_tree().quit(1)

func _expect(condition: bool, description: String, failures: Array[String]) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures.append(description)

func _test_game_clock(failures: Array[String]) -> void:
	var previous_hour: int = GameState.game_hour
	var previous_minute: int = GameState.game_minute
	var previous_accumulator: float = GameState.game_minute_accumulator
	var previous_day: int = GameState.world_day
	GameState.game_hour = 8
	GameState.game_minute = 0
	GameState.game_minute_accumulator = 0.0
	GameState._update_game_clock(60.0)
	_expect(GameState.game_hour == 9 and GameState.game_minute == 0, "60 real seconds advance one in-game hour", failures)
	GameState.game_hour = previous_hour
	GameState.game_minute = previous_minute
	GameState.game_minute_accumulator = previous_accumulator
	GameState.world_day = previous_day

func _test_temperaments(failures: Array[String]) -> void:
	var personality = load("res://scripts/personality.gd")
	var seen := {}
	for index in 120:
		seen[personality.type_of("citizen_%03d" % index)] = true
	_expect(seen.size() == 10, "the crowd has all ten temperaments (%d)" % seen.size(), failures)
	_expect(personality.greeting("citizen_001", "hurt", 9) != personality.greeting("citizen_001", "", 0), "people remember being hit", failures)

func _test_prison_sentence_clock(failures: Array[String]) -> void:
	var previous_prison_state: bool = GameState.is_in_prison
	var previous_sentence: float = GameState.prison_seconds_left
	GameState.is_in_prison = true
	GameState.prison_seconds_left = GameState.PRISON_SENTENCE
	GameState._update_sentence(60.0)
	_expect(is_equal_approx(GameState.prison_seconds_left, 1140.0), "a 20 minute prison sentence counts down in real seconds", failures)
	GameState.is_in_prison = previous_prison_state
	GameState.prison_seconds_left = previous_sentence

func _test_protagonist_switching(failures: Array[String]) -> void:
	var previous_id: String = GameState.active_protagonist_id
	var previous_prison_state: bool = GameState.is_in_prison
	var previous_hospital_timer: float = GameState.hospital_recovery_timer
	GameState.is_in_prison = false
	GameState.hospital_recovery_timer = 0.0
	if GameState.active_protagonist_id != "franklin":
		GameState.switch_protagonist("franklin")
	GameState.switch_protagonist("brad")
	_expect(GameState.active_protagonist_id == "brad", "switching from Musty to Brad updates the active protagonist", failures)
	GameState.switch_protagonist("franklin")
	_expect(GameState.active_protagonist_id == "franklin", "switching from Brad back to Musty updates the active protagonist", failures)
	if previous_id == "brad":
		GameState.switch_protagonist("brad")
	GameState.is_in_prison = previous_prison_state
	GameState.hospital_recovery_timer = previous_hospital_timer

func _test_dialogue_response(failures: Array[String]) -> void:
	var previous_active: bool = GameState.dialogue_active
	var previous_player_text: String = GameState.dialogue_player_text
	var previous_dialogue_text: String = GameState.dialogue_text
	var previous_npc_id: String = GameState.dialogue_npc_id
	var previous_npc_name: String = GameState.dialogue_npc_name
	var previous_npc_role: String = GameState.dialogue_npc_role
	var previous_npc_life: Dictionary = GameState.dialogue_npc_life.duplicate(true)
	var previous_choices: Array[Dictionary] = GameState.dialogue_choices.duplicate(true)
	var previous_mission_stage: int = GameState.mission_stage
	var previous_mission_timer: float = GameState.mission_time_remaining
	var previous_relationships: Dictionary = GameState.relationships.duplicate(true)
	var previous_status: Dictionary = GameState.relationship_status.duplicate(true)
	var previous_promises: Dictionary = GameState.npc_promises.duplicate(true)
	var previous_memories: Dictionary = GameState.social_memories.duplicate(true)
	GameState.dialogue_active = true
	GameState.dialogue_npc_id = "maya"
	GameState.dialogue_npc_name = "Maya"
	GameState.dialogue_choices = [{"id":"accept_help","label":"I'LL HELP","player_line":"I'll help you find it."}]
	GameState.mission_stage = 0
	GameState.respond_to_dialogue(0)
	_expect(GameState.dialogue_player_text == "I'll help you find it.", "the selected player response is displayed in the conversation", failures)
	_expect(GameState.dialogue_text.contains("eastern plaza"), "the NPC replies to the selected response with a useful clue", failures)
	_expect(GameState.mission_stage == 1 and is_equal_approx(GameState.mission_time_remaining, 180.0), "accepting a stranger's request starts the mission timer", failures)
	var maya_promise: Dictionary = GameState.npc_promises.get("maya", {})
	_expect(str(maya_promise.get("status", "")) == "active", "accepting help records an active promise to the NPC", failures)
	_expect(GameState.dialogue_choices.size() >= 4, "NPC conversations provide multiple follow-up choices", failures)
	var memory_choice_index := -1
	for index in range(GameState.dialogue_choices.size()):
		if str(GameState.dialogue_choices[index].get("id", "")) == "ask_memory":
			memory_choice_index = index
			break
	_expect(memory_choice_index >= 0, "NPC conversations offer a memory-based follow-up", failures)
	if memory_choice_index >= 0:
		GameState.respond_to_dialogue(memory_choice_index)
		_expect(GameState.dialogue_text.contains("unfinished promise"), "NPC memory recalls the player's unfinished promise", failures)
	GameState.mission_stage = 0
	GameState.mission_time_remaining = 0.0
	GameState.dialogue_choices = [{"id":"goodbye","label":"NOT RIGHT NOW","player_line":"I can't help right now."}]
	GameState.respond_to_dialogue(0)
	_expect(GameState.mission_stage == 0 and is_zero_approx(GameState.mission_time_remaining), "declining a request does not silently start its mission timer", failures)
	GameState.dialogue_active = previous_active
	GameState.dialogue_player_text = previous_player_text
	GameState.dialogue_text = previous_dialogue_text
	GameState.dialogue_npc_id = previous_npc_id
	GameState.dialogue_npc_name = previous_npc_name
	GameState.dialogue_npc_role = previous_npc_role
	GameState.dialogue_npc_life = previous_npc_life
	GameState.dialogue_choices = previous_choices
	GameState.mission_stage = previous_mission_stage
	GameState.mission_time_remaining = previous_mission_timer
	GameState.relationships = previous_relationships
	GameState.relationship_status = previous_status
	GameState.npc_promises = previous_promises
	GameState.social_memories = previous_memories


func _test_friend_network_mission(failures: Array[String]) -> void:
	var previous_active: bool = GameState.dialogue_active
	var previous_player_text: String = GameState.dialogue_player_text
	var previous_dialogue_text: String = GameState.dialogue_text
	var previous_npc_id: String = GameState.dialogue_npc_id
	var previous_npc_name: String = GameState.dialogue_npc_name
	var previous_npc_life: Dictionary = GameState.dialogue_npc_life.duplicate(true)
	var previous_choices: Array[Dictionary] = GameState.dialogue_choices.duplicate(true)
	var previous_friend_stage: int = GameState.friend_mission_stage
	var previous_friend_target: Vector3 = GameState.friend_mission_target
	var previous_side_stage: int = GameState.side_mission_stage
	var previous_story_stage: int = GameState.story_stage
	var previous_wallet: int = GameState.wallet
	var previous_experience: int = GameState.experience
	var previous_level: int = GameState.player_level
	var previous_notice: String = GameState.notice
	var previous_relationships: Dictionary = GameState.relationships.duplicate(true)
	var previous_status: Dictionary = GameState.relationship_status.duplicate(true)
	var previous_promises: Dictionary = GameState.npc_promises.duplicate(true)
	var previous_memories: Dictionary = GameState.social_memories.duplicate(true)

	GameState.dialogue_active = true
	GameState.story_stage = 0
	GameState.dialogue_npc_id = "stranger_1"
	GameState.dialogue_npc_name = "Daniel"
	GameState.dialogue_npc_life = {}
	GameState.dialogue_choices = [{"id":"friend_delivery_offer","label":"HELP","player_line":"I can deliver the documents."}]
	GameState.friend_mission_stage = 0
	GameState.side_mission_stage = 4
	GameState.friend_mission_target = Vector3.ZERO
	GameState.relationships = previous_relationships.duplicate(true)
	GameState.relationships["stranger_1"] = 1
	GameState.relationship_status = previous_status.duplicate(true)
	GameState.npc_promises = previous_promises.duplicate(true)
	GameState.social_memories = previous_memories.duplicate(true)
	GameState.wallet = 1000
	GameState.experience = 0
	GameState.player_level = 1

	GameState.respond_to_dialogue(0)
	_expect(GameState.friend_mission_stage == 1, "Daniel's remembered relationship unlocks his delivery opportunity", failures)
	_expect(GameState.friend_mission_target == Vector3(-70.0, 0.0, -45.0), "the delivery GPS target matches Amina's workplace", failures)
	_expect(str(GameState.npc_promises.get("stranger_1", {}).get("status", "")) == "active", "accepting the delivery records a new promise to Daniel", failures)

	GameState.friend_mission_stage = 2
	GameState.dialogue_npc_id = "stranger_2"
	GameState.dialogue_npc_name = "Amina"
	GameState.dialogue_choices = [{"id":"friend_delivery_receive","label":"HAND OVER","player_line":"Here are Daniel's documents."}]
	GameState.respond_to_dialogue(0)
	_expect(GameState.friend_mission_stage == 3, "Amina's handover advances the mission to its report-back stage", failures)
	_expect(not GameState.social_memories.get("stranger_2", []).is_empty(), "Amina remembers the introduction and successful handover", failures)

	GameState.dialogue_npc_id = "stranger_1"
	GameState.dialogue_npc_name = "Daniel"
	GameState.dialogue_choices = [{"id":"friend_delivery_report","label":"REPORT BACK","player_line":"Amina received the documents."}]
	GameState.respond_to_dialogue(0)
	_expect(GameState.friend_mission_stage == 4, "reporting back to Daniel completes the friend-driven mission", failures)
	_expect(GameState.wallet == 1450, "the completed delivery pays the promised $450", failures)
	_expect(str(GameState.npc_promises.get("stranger_1", {}).get("status", "")) == "completed", "the completed delivery closes Daniel's promise", failures)

	GameState.dialogue_npc_id = "maya"
	GameState.dialogue_npc_name = "Maya"
	GameState.npc_promises["maya"] = {"status":"broken","type":"mission","day":1,"detail":"You missed the parcel deadline."}
	GameState.social_memories["maya"] = []
	_expect(GameState.get_social_memory_summary("maya").contains("broken promise"), "contact summaries surface a broken promise even without earlier dialogue history", failures)
	GameState.dialogue_choices = [{"id":"check_promise","label":"CHECK","player_line":"I know I let you down."}]
	GameState.respond_to_dialogue(0)
	_expect(GameState.dialogue_text.contains("did not come through"), "NPCs explicitly confront the player about broken promises", failures)

	GameState.dialogue_active = previous_active
	GameState.dialogue_player_text = previous_player_text
	GameState.dialogue_text = previous_dialogue_text
	GameState.dialogue_npc_id = previous_npc_id
	GameState.dialogue_npc_name = previous_npc_name
	GameState.dialogue_npc_life = previous_npc_life
	GameState.dialogue_choices = previous_choices
	GameState.friend_mission_stage = previous_friend_stage
	GameState.friend_mission_target = previous_friend_target
	GameState.side_mission_stage = previous_side_stage
	GameState.story_stage = previous_story_stage
	GameState.wallet = previous_wallet
	GameState.experience = previous_experience
	GameState.player_level = previous_level
	GameState.notice = previous_notice
	GameState.relationships = previous_relationships
	GameState.relationship_status = previous_status
	GameState.npc_promises = previous_promises
	GameState.social_memories = previous_memories


func _test_broken_promise_behaviour(failures: Array[String]) -> void:
	var previous_promises: Dictionary = GameState.npc_promises.duplicate(true)
	var previous_relationships: Dictionary = GameState.relationships.duplicate(true)
	var npc = NPC_SCRIPT.new()
	npc.npc_id = "stranger_6"
	GameState.npc_promises["stranger_6"] = {"status":"broken","detail":"You left Grace waiting."}
	GameState.relationships["stranger_6"] = 0
	_expect(npc.should_avoid_player_after_broken_promise(), "a resident with a broken promise and no trust avoids the player", failures)
	GameState.relationships["stranger_6"] = 1
	_expect(not npc.should_avoid_player_after_broken_promise(), "rebuilding trust ends the resident's avoidance response", failures)
	GameState.npc_promises = previous_promises
	GameState.relationships = previous_relationships
	npc.free()


func _test_patient_transport_referral(failures: Array[String]) -> void:
	var previous_friend_stage: int = GameState.friend_mission_stage
	var previous_transport_stage: int = GameState.patient_transport_stage
	var previous_transport_timer: float = GameState.patient_transport_time_remaining
	var previous_notice: String = GameState.notice
	var previous_promises: Dictionary = GameState.npc_promises.duplicate(true)
	var previous_relationships: Dictionary = GameState.relationships.duplicate(true)
	var previous_runs: int = GameState.patient_transport_runs_completed
	GameState.patient_transport_stage = 0
	GameState.friend_mission_stage = 3
	GameState.start_patient_transport_run()
	_expect(GameState.patient_transport_stage == 0 and GameState.notice.contains("has not referred"), "Amina's patient transport work stays locked until the friend mission is complete", failures)
	GameState.friend_mission_stage = 4
	GameState.npc_promises["stranger_6"] = {"status":"broken","type":"patient_transport","day":1,"detail":"You left Grace waiting."}
	GameState.relationships["stranger_6"] = 0
	GameState.start_patient_transport_run()
	_expect(GameState.patient_transport_stage == 0 and GameState.notice.contains("rebuild trust"), "a broken patient promise blocks repeat work until trust is rebuilt", failures)
	GameState.relationships["stranger_6"] = 1
	GameState.start_patient_transport_run()
	_expect(GameState.patient_transport_stage == 1, "Amina's completed referral unlocks a patient pickup job after trust is restored", failures)
	_expect(GameState.get_mission_text().contains("Pick up Grace"), "the active referral displays its pickup objective", failures)
	_expect(str(GameState.npc_promises.get("stranger_6", {}).get("status", "")) == "active", "accepting a referral records a promise to Grace", failures)
	GameState.friend_mission_stage = previous_friend_stage
	GameState.patient_transport_stage = previous_transport_stage
	GameState.patient_transport_time_remaining = previous_transport_timer
	GameState.notice = previous_notice
	GameState.npc_promises = previous_promises
	GameState.relationships = previous_relationships
	GameState.patient_transport_runs_completed = previous_runs


func _test_patient_transport_requires_passenger(failures: Array[String]) -> void:
	var previous_player: Node3D = GameState.player
	var previous_passenger: Node3D = GameState.patient_passenger_npc
	var previous_stage: int = GameState.patient_transport_stage
	var test_vehicle := Node3D.new()
	var test_player := Node3D.new()
	var test_passenger := Node3D.new()
	get_tree().root.add_child.call_deferred(test_vehicle)
	get_tree().root.add_child.call_deferred(test_player)
	get_tree().root.add_child.call_deferred(test_passenger)
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.player = test_player
	GameState.patient_transport_stage = 3
	test_player.global_position = GameState.patient_transport_destination
	GameState.patient_passenger_npc = null
	_expect(not GameState._is_patient_transport_arrival_valid(), "walking to the hospital cannot complete a passenger transport without Grace", failures)
	GameState.patient_passenger_npc = test_passenger
	test_player.reparent(test_vehicle, true)
	test_passenger.reparent(test_vehicle, true)
	_expect(GameState._is_patient_transport_arrival_valid(), "patient transport completes only when Grace and the player reach the hospital in the same vehicle", failures)
	GameState.player = previous_player
	GameState.patient_passenger_npc = previous_passenger
	GameState.patient_transport_stage = previous_stage
	test_vehicle.queue_free()


func _test_patient_transport_resume(failures: Array[String]) -> void:
	var previous_stage: int = GameState.patient_transport_stage
	var previous_timer: float = GameState.patient_transport_time_remaining
	var previous_passenger: Node3D = GameState.patient_passenger_npc
	var previous_notice: String = GameState.notice
	var previous_promises: Dictionary = GameState.npc_promises.duplicate(true)
	GameState.patient_transport_stage = 3
	GameState.patient_transport_time_remaining = 125.0
	GameState.patient_passenger_npc = null
	GameState.npc_promises["stranger_6"] = {"status":"active","type":"patient_transport","detail":"Drive Grace to the hospital."}
	GameState._restore_interrupted_patient_transport()
	_expect(GameState.patient_transport_stage == 2 and is_zero_approx(GameState.patient_transport_time_remaining), "loading during a hospital trip returns the player to Grace's pickup without consuming the deadline", failures)
	_expect(str(GameState.npc_promises.get("stranger_6", {}).get("status", "")) == "active", "an interrupted save preserves the promise to Grace", failures)
	GameState.patient_transport_stage = previous_stage
	GameState.patient_transport_time_remaining = previous_timer
	GameState.patient_passenger_npc = previous_passenger
	GameState.notice = previous_notice
	GameState.npc_promises = previous_promises



func _test_brad_network_job(failures: Array[String]) -> void:
	var previous_pending: Dictionary = GameState.brad_pending_call.duplicate(true)
	var previous_stage: int = GameState.brad_network_job_stage
	var previous_timer: float = GameState.brad_network_job_time_remaining
	var previous_target: Vector3 = GameState.brad_network_job_target
	var previous_promises: Dictionary = GameState.npc_promises.duplicate(true)
	var previous_memories: Dictionary = GameState.social_memories.duplicate(true)
	var previous_profile: Dictionary = GameState.brad_profile.duplicate(true)
	var previous_notice: String = GameState.notice
	GameState.brad_network_job_stage = 0
	GameState.brad_pending_call = {"type":"network_job","title":"vehicle deal through Amina","reward":5000}
	GameState.accept_brad_call()
	_expect(GameState.brad_network_job_stage == 1, "accepting Brad's network opportunity starts a real multi-stage job", failures)
	_expect(GameState.brad_network_job_target == Vector3(3.0, 0.0, 13.0), "Brad's joint job starts at the agreed meeting point", failures)
	_expect(str(GameState.npc_promises.get("brad", {}).get("status", "")) == "active", "accepting the joint job records a promise to Brad", failures)
	_expect(GameState.get_mission_text().contains("Meet Brad"), "the active joint job exposes its first objective to the mission HUD", failures)
	_expect(GameState.brad_pending_call.is_empty(), "accepting Brad's opportunity clears the incoming call", failures)
	GameState.brad_pending_call = previous_pending
	GameState.brad_network_job_stage = previous_stage
	GameState.brad_network_job_time_remaining = previous_timer
	GameState.brad_network_job_target = previous_target
	GameState.npc_promises = previous_promises
	GameState.social_memories = previous_memories
	GameState.brad_profile = previous_profile
	GameState.notice = previous_notice

func _test_vehicle_presentation(failures: Array[String]) -> void:
	var vehicle = OWNED_VEHICLE_SCRIPT.new()
	vehicle.vehicle_id = "used_sedan"
	_expect(vehicle._select_vehicle_asset() == "saloon", "owned sedans use the dedicated saloon model", failures)
	vehicle.vehicle_id = "premium_suv"
	_expect(vehicle._select_vehicle_asset() == "suv", "SUV ownership retains the dedicated SUV model", failures)
	vehicle.free()
	_expect(InputMap.has_action("sprint"), "the game exposes a dedicated sprint input for Android and keyboard controls", failures)


func _test_free_destination_route(failures: Array[String]) -> void:
	var map_view = MAP_VIEW_SCRIPT.new()
	var start := Vector2(-73.0, -67.0)
	var target := Vector2(41.5, 28.25)
	var route: PackedVector2Array = map_view._build_road_route(start, target)
	_expect(route.size() >= 2, "GPS creates a route to a custom map pin", failures)
	_expect(route[0].distance_to(start) < 0.01, "custom GPS route begins at the player's position", failures)
	_expect(route[route.size() - 1].distance_to(target) < 0.01, "custom GPS route ends at the exact selected pin", failures)
	var axis_aligned := true
	for index in range(route.size() - 1):
		var segment := route[index + 1] - route[index]
		if absf(segment.x) > 0.01 and absf(segment.y) > 0.01:
			axis_aligned = false
	_expect(axis_aligned, "custom GPS route follows connected horizontal and vertical road segments", failures)
	var map_point := Vector2(137.0, 91.0)
	var world_center := Vector2(12.0, -8.0)
	var map_center := Vector2(240.0, 180.0)
	var restored := map_view._map_to_world(map_view._world_to_map(map_point, world_center, map_center), world_center, map_center)
	_expect(restored.distance_to(map_point) < 0.01, "map tap conversion preserves the selected world location", failures)
	map_view.free()


func _test_resident_life_and_taxi(failures: Array[String]) -> void:
	_expect(NPC_SCRIPT.activity_for_hour(5) == "home", "residents are home overnight", failures)
	_expect(NPC_SCRIPT.activity_for_hour(8) == "working", "residents commute to work during the day", failures)
	_expect(NPC_SCRIPT.activity_for_hour(18) == "leisure", "residents have evening personal time", failures)
	_expect(NPC_SCRIPT.activity_for_hour(22) == "home", "residents return home at night", failures)
	_expect(NPC_SCRIPT.activity_for_hour(6, 8, 16) == "morning errands", "later-shift residents have time for morning errands", failures)
	_expect(NPC_SCRIPT.activity_for_hour(17, 8, 16) == "leisure", "residents with earlier shifts get evening leisure time", failures)
	var resident = NPC_SCRIPT.new()
	resident.configure_daily_life({"home":Vector3(-20,0,10),"work":Vector3(40,0,-10),"home_name":"West Market Apartments","job":"Shop assistant","owns_vehicle":true})
	_expect(resident.life_enabled and resident.home_position == Vector3(-20,0,10), "resident profiles store a home and enable daily life", failures)
	_expect(resident.get_life_summary().contains("Shop assistant") and resident.get_life_summary().contains("Owns a vehicle") and resident.get_life_summary().contains("West Market Apartments"), "resident profile exposes work and vehicle ownership", failures)
	resident.free()
	_expect(TAXI_SCRIPT.calculate_fare_for_distance(0.0) == 20, "taxi fare has a $20 minimum", failures)
	_expect(TAXI_SCRIPT.calculate_fare_for_distance(10.0) == 42, "taxi fare scales predictably with route distance", failures)
	var home_pin_count := 0
	var taxi_rank_count := 0
	for location in MAP_VIEW_SCRIPT.LOCATIONS:
		if str(location.get("id", "")).begins_with("home_"):
			home_pin_count += 1
		if str(location.get("id", "")).begins_with("taxi_rank_"):
			taxi_rank_count += 1
	_expect(home_pin_count == 6, "all six residential buildings are listed as GPS destinations", failures)
	_expect(taxi_rank_count == 3, "all three taxi ranks are listed as GPS destinations", failures)
	var commuter = TRAFFIC_SCRIPT.new()
	_expect(commuter.commuter_enabled == false, "traffic vehicles remain safe before a commuter profile is assigned", failures)
	commuter.free()


func _restore_save_file(save_existed: bool, save_backup: PackedByteArray) -> void:
	if save_existed:
		var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(save_backup)
			file.close()
	else:
		var absolute_path := ProjectSettings.globalize_path(GameState.SAVE_PATH)
		if FileAccess.file_exists(GameState.SAVE_PATH):
			DirAccess.remove_absolute(absolute_path)


func _test_deeper_city_life(failures: Array[String]) -> void:
	_expect(CITY_LIFE_SCRIPT.work_action_for("Hospital nurse").contains("patients"), "hospital residents receive a patient-care work activity", failures)
	_expect(CITY_LIFE_SCRIPT.work_action_for("Bank accountant").contains("customers"), "bank residents receive a customer-service work activity", failures)
	_expect(CITY_LIFE_SCRIPT.work_action_for("Courier driver").contains("parcels"), "delivery residents receive a parcel-handling work activity", failures)
	var signal_node := Node3D.new()
	signal_node.set_script(TRAFFIC_SIGNAL_SCRIPT)
	signal_node.set("cycle_seconds", 18.0)
	signal_node.set("elapsed", 0.0)
	signal_node.set("horizontal_green", true)
	_expect(bool(signal_node.call("is_green_for", Vector3.RIGHT)), "traffic signals allow the active horizontal phase", failures)
	_expect(not bool(signal_node.call("is_green_for", Vector3.FORWARD)), "traffic signals stop crossing traffic during the red phase", failures)
	signal_node.free()

func _test_conversation_performance(failures: Array[String]) -> void:
	_expect(CONVERSATION_PERFORMANCE._expression_weight("mouthSmileLeft", "happy") > 0.5, "happy dialogue drives facial smile blend shapes", failures)
	_expect(CONVERSATION_PERFORMANCE._expression_weight("browDownLeft", "angry") > 0.5, "angry dialogue drives brow expression blend shapes", failures)
	_expect(CONVERSATION_PERFORMANCE._expression_weight("jawOpen", "surprised") > 0.5, "surprised dialogue drives jaw expression blend shapes", failures)
	_expect(CONVERSATION_PERFORMANCE._expression_weight("jawOpen", "neutral", "talking", 0.5) > 0.15, "talking dialogue animates jaw blend shapes", failures)
	_expect(CONVERSATION_PERFORMANCE._expression_weight("eyeBlinkLeft", "neutral", "neutral", 3.64) > 0.5, "facial rigs receive periodic eye blinks", failures)
	var face_mesh := MeshInstance3D.new()
	var face_mesh_data := ArrayMesh.new()
	face_mesh_data.add_blend_shape("mouthSmileLeft")
	face_mesh.mesh = face_mesh_data
	var face_report := CONVERSATION_PERFORMANCE.get_facial_rig_report(face_mesh)
	_expect(bool(face_report.get("has_facial_controls", false)) and int(face_report.get("blend_shapes", 0)) == 1, "facial rig inspection detects imported blend shapes", failures)
	face_mesh.free()
	var facial_skeleton := Skeleton3D.new()
	facial_skeleton.add_bone("Jaw")
	facial_skeleton.add_bone("LeftBrow")
	facial_skeleton.add_bone("UpperEyelid_L")
	var bone_report := CONVERSATION_PERFORMANCE.get_facial_rig_report(facial_skeleton)
	_expect(bool(bone_report.get("has_facial_controls", false)) and (bone_report.get("facial_bones", []) as Array).size() == 3, "facial rig inspection detects jaw, eyebrow and eyelid bones", failures)
	facial_skeleton.free()
	_expect(absf(CONVERSATION_PERFORMANCE._gesture_offset("upperarm_l", "explaining").dot(Quaternion.IDENTITY)) < 0.999, "explaining dialogue produces a distinct arm gesture pose", failures)
	_expect(absf(CONVERSATION_PERFORMANCE._face_bone_offset("jaw", "surprised").dot(Quaternion.IDENTITY)) < 0.999, "facial bone rigs receive a jaw expression when available", failures)
	_expect(absf(CONVERSATION_PERFORMANCE._face_bone_offset("uppereyelid", "neutral", "neutral", 3.64).dot(Quaternion.IDENTITY)) < 0.999, "eyelid bones receive periodic blink animation", failures)
	_expect(absf(CONVERSATION_PERFORMANCE._gesture_offset("head", "listening").dot(Quaternion.IDENTITY)) < 0.9999 or absf(CONVERSATION_PERFORMANCE._gesture_offset("neck", "listening").dot(Quaternion.IDENTITY)) < 0.9999, "listening characters receive a subtle animated head nod", failures)

func _test_vehicle_panel_deformation(failures: Array[String]) -> void:
	var vehicle: Variant = CharacterBody3D.new()
	get_tree().root.add_child.call_deferred(vehicle)
	await get_tree().process_frame
	await get_tree().process_frame
	vehicle.set_script(OWNED_VEHICLE_SCRIPT)
	vehicle.vehicle_id = "test_vehicle"
	vehicle.vehicle_condition = 64.0
	vehicle.visual_root = Node3D.new()
	vehicle.add_child(vehicle.visual_root)
	var panel := MeshInstance3D.new()
	panel.name = "BodyPanel_Test"
	var source_mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(0.1, 0.0, 0.0), Vector3(0.0, 0.0, 0.1)])
	source_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	panel.mesh = source_mesh
	vehicle.visual_root.add_child(panel)
	vehicle._deform_vehicle_panels(Vector3.ZERO, Vector3.UP, 20.0)
	var deformed_mesh := panel.mesh as ArrayMesh
	var deformed_arrays := deformed_mesh.surface_get_arrays(0)
	var deformed_vertices: PackedVector3Array = deformed_arrays[Mesh.ARRAY_VERTEX]
	_expect(panel.mesh != source_mesh and deformed_vertices[0].y < 0.0, "vehicle collision creates a localized vertex dent in compatible body panels", failures)
	var previous_profile: Dictionary = GameState.vehicle_damage_profiles.get("test_vehicle", {}).duplicate(true)
	GameState.set_vehicle_damage_profile("test_vehicle", {"condition": 64.0, "impacts": [{"position": Vector3.ZERO, "normal": Vector3.UP, "damage": 12.0}]})
	var restored_profile := GameState.get_vehicle_damage_profile("test_vehicle")
	_expect(is_equal_approx(float(restored_profile.get("condition", 100.0)), 64.0) and (restored_profile.get("impacts", []) as Array).size() == 1, "vehicle condition and collision records persist in the save profile", failures)
	vehicle.repair_vehicle()
	_expect(is_equal_approx(vehicle.vehicle_condition, 100.0) and panel.mesh == source_mesh and not GameState.vehicle_damage_profiles.has("test_vehicle"), "mechanic repair restores the original body mesh and clears persistent damage", failures)
	if previous_profile.is_empty():
		GameState.vehicle_damage_profiles.erase("test_vehicle")
	else:
		GameState.vehicle_damage_profiles["test_vehicle"] = previous_profile
	vehicle.free()

func _test_story_cinematic_director(failures: Array[String]) -> void:
	_expect(StoryCinematicDirector.has_method("play_mission_intro"), "story cutscene director exposes authored mission introductions", failures)
	_expect(StoryCinematicDirector.has_method("is_playing") and not StoryCinematicDirector.is_playing(), "story cutscene director starts in an idle state", failures)
