extends Node

func _ready() -> void:
	var save_existed := FileAccess.file_exists(GameState.SAVE_PATH)
	var save_backup := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if save_existed else PackedByteArray()
	var failures: Array[String] = []
	_test_game_clock(failures)
	_test_prison_sentence_clock(failures)
	_test_protagonist_switching(failures)
	_test_dialogue_response(failures)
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

func _test_prison_sentence_clock(failures: Array[String]) -> void:
	var previous_prison_state: bool = GameState.is_in_prison
	var previous_sentence: int = GameState.prison_days_remaining
	var previous_day: int = GameState.world_day
	GameState.is_in_prison = true
	GameState.prison_days_remaining = 7
	GameState.advance_world_day()
	_expect(GameState.prison_days_remaining == 6, "a prison sentence loses exactly one day at an in-game day boundary", failures)
	GameState.is_in_prison = previous_prison_state
	GameState.prison_days_remaining = previous_sentence
	GameState.world_day = previous_day

func _test_protagonist_switching(failures: Array[String]) -> void:
	var previous_id: String = GameState.active_protagonist_id
	var previous_prison_state: bool = GameState.is_in_prison
	var previous_hospital_timer: float = GameState.hospital_recovery_timer
	GameState.is_in_prison = false
	GameState.hospital_recovery_timer = 0.0
	if GameState.active_protagonist_id != "franklin":
		GameState.switch_protagonist("franklin")
	GameState.switch_protagonist("brad")
	_expect(GameState.active_protagonist_id == "brad", "switching from Franklin to Brad updates the active protagonist", failures)
	GameState.switch_protagonist("franklin")
	_expect(GameState.active_protagonist_id == "franklin", "switching from Brad back to Franklin updates the active protagonist", failures)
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
	var previous_choices: Array[Dictionary] = GameState.dialogue_choices.duplicate(true)
	var previous_mission_stage: int = GameState.mission_stage
	var previous_mission_timer: float = GameState.mission_time_remaining
	var previous_relationships: Dictionary = GameState.relationships.duplicate(true)
	var previous_status: Dictionary = GameState.relationship_status.duplicate(true)
	GameState.dialogue_active = true
	GameState.dialogue_npc_id = "maya"
	GameState.dialogue_npc_name = "Maya"
	GameState.dialogue_choices = [{"id":"accept_help","label":"I'LL HELP","player_line":"I'll help you find it."}]
	GameState.mission_stage = 0
	GameState.respond_to_dialogue(0)
	_expect(GameState.dialogue_player_text == "I'll help you find it.", "the selected player response is displayed in the conversation", failures)
	_expect(GameState.dialogue_text.contains("eastern plaza"), "the NPC replies to the selected response with a useful clue", failures)
	_expect(GameState.mission_stage == 1 and is_equal_approx(GameState.mission_time_remaining, 180.0), "accepting a stranger's request starts the mission timer", failures)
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
	GameState.dialogue_choices = previous_choices
	GameState.mission_stage = previous_mission_stage
	GameState.mission_time_remaining = previous_mission_timer
	GameState.relationships = previous_relationships
	GameState.relationship_status = previous_status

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
