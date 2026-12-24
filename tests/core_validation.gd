extends Node

func _ready() -> void:
	var save_existed := FileAccess.file_exists(GameState.SAVE_PATH)
	var save_backup := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if save_existed else PackedByteArray()
	var failures: Array[String] = []
	_test_game_clock(failures)
	_test_prison_sentence_clock(failures)
	_test_protagonist_switching(failures)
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
	var previous_time: float = GameState.game_time_minutes
	var previous_day: int = GameState.world_day
	GameState.game_time_minutes = 8.0 * 60.0
	GameState._advance_game_clock(60.0)
	_expect(is_equal_approx(GameState.game_time_minutes, 9.0 * 60.0), "one real minute advances one in-game hour", failures)
	GameState.game_time_minutes = previous_time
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
