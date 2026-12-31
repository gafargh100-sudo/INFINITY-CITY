extends Node

# Saving, loading, deleting and starting again, through the phone, with the city
# really rebuilt each time.

var _failures := 0
var _kept := {}


func _ready() -> void:
	_run.call_deferred()


func _check(passed: bool, label: String) -> void:
	print(("PASS: " if passed else "FAIL: ") + label)
	if not passed:
		_failures += 1


func _files() -> Array:
	var paths: Array = [GameState.SAVE_PATH, GameState.SAVE_BACKUP, "user://boot.cfg"]
	for slot in range(1, GameState.SLOT_COUNT + 1):
		paths.append(GameState.SLOT_PATH % slot)
	return paths


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _city() -> Node:
	for i in 4000:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and "phone_panel" in scene:
			await _frames(40)
			return scene
	return null


func _saves(city: Node) -> Node:
	if not city.phone_panel.visible:
		city._toggle_phone()
	city.phone_panel._open_page("saves")
	return city.phone_panel


func _press(phone: Node, button_name: String) -> void:
	var button := phone.page_root.find_child(button_name, true, false) as Button
	if button == null or button.disabled:
		_check(false, "button %s can be pressed" % button_name)
		return
	button.pressed.emit()


func _answer(phone: Node, start: String) -> void:
	for child in phone.page_root.get_children():
		if child is Button and child.text.begins_with(start):
			child.pressed.emit()
			return
	_check(false, "the question offers %s" % start)


func _run() -> void:
	for path in _files():
		if FileAccess.file_exists(path):
			_kept[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(path)
	GameState._start_over()
	GameState.light_mode = true
	get_tree().current_scene = null
	var boot: Node = load("res://scenes/boot.tscn").instantiate()
	boot.restart = true
	get_tree().root.add_child(boot)
	var city := await _city()
	_check(city != null, "the city starts")

	GameState.wallet = 4321
	GameState.owned_vehicles.append("test_car")
	GameState.story_flags["intro_seen"] = true
	GameState.settings.volume = 0.4
	GameState.player.global_position = Vector3(12, 0.2, 30)
	GameState.active_vehicle_id = "test_car"
	await _frames(5)
	city.owned_vehicle.global_position = Vector3(30, 0, 6)
	city.owned_vehicle.rotation.y = 1.0
	var phone := _saves(city)
	_press(phone, "save_1")
	var info: Dictionary = GameState.slot_info(1)
	_check(int(info.get("money", 0)) == 4321, "an empty slot saves at once")

	GameState.wallet = 999
	phone = _saves(city)
	_press(phone, "save_1")
	_answer(phone, "NO")
	_check(int(GameState.slot_info(1).money) == 4321, "replacing a save asks first, and no means no")
	_press(phone, "save_2")
	_check(int(GameState.slot_info(2).money) == 999, "a second slot is kept separately")

	phone._ask("new", 0)
	_answer(phone, "YES")
	await _frames(5)
	city = await _city()
	_check(city != null and GameState.wallet == 250 and GameState.chapter == 1 and GameState.owned_vehicles.is_empty() and GameState.player.global_position.distance_to(Vector3(0, 0.2, 9)) < 1.0, "a new game starts from the beginning")
	_check(int(GameState.slot_info(1).get("money", 0)) == 4321 and int(GameState.slot_info(2).get("money", 0)) == 999, "a new game keeps the saved slots")
	_check(is_equal_approx(float(GameState.settings.volume), 0.4), "phone settings stay with the player")

	phone = _saves(city)
	_press(phone, "load_1")
	_answer(phone, "YES")
	await _frames(5)
	city = await _city()
	var here: Vector3 = GameState.player.global_position
	_check(GameState.wallet == 4321 and GameState.owned_vehicles.has("test_car"), "loading brings the progress back")
	_check(Vector2(here.x, here.z).distance_to(Vector2(12, 30)) < 1.0, "loading puts you where you saved")
	await _frames(5)
	_check(is_instance_valid(city.owned_vehicle) and city.owned_vehicle.global_position.distance_to(Vector3(30, 0, 6)) < 1.0 and absf(city.owned_vehicle.rotation.y - 1.0) < 0.05, "the car is where it was left")
	_check(get_tree().get_nodes_in_group("talkable_npcs").size() > 20 and city.mission_label.text == GameState.get_mission_text(), "the rebuilt city has its people and panel")

	# A save made in prison comes back in prison.
	GameState.owned_vehicles.clear()
	GameState.is_in_prison = true
	GameState.prison_seconds_left = 600.0
	GameState.save_slot(3, Vector3(1, 0.2, 1))
	GameState.new_game()
	_check(not GameState.is_in_prison, "a new game is out of prison")
	_check(GameState.load_slot(3) and GameState.is_in_prison and GameState.resume_position == null, "a prison save stays a prison save")
	GameState.restart_city()
	await _frames(5)
	city = await _city()
	_check(city != null and GameState.is_in_prison, "the city rebuilds into the prison")

	phone = _saves(city)
	_press(phone, "delete_1")
	_answer(phone, "NO")
	_check(not GameState.slot_info(1).is_empty(), "deleting asks first")
	_press(phone, "delete_1")
	_answer(phone, "YES")
	_check(GameState.slot_info(1).is_empty() and not GameState.slot_info(2).is_empty(), "delete removes that slot only")

	FileAccess.open(GameState.SLOT_PATH % 4, FileAccess.WRITE).store_string("[[[ broken")
	var wallet := GameState.wallet
	_check(GameState.slot_info(4).has("damaged") and not GameState.load_slot(4) and GameState.wallet == wallet, "a damaged slot is refused and nothing changes")

	for path in _files():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		if _kept.has(path):
			FileAccess.open(path, FileAccess.WRITE).store_buffer(_kept[path])
	print("INFINITY_CITY_SAVE_TESTS: " + ("PASS" if _failures == 0 else "FAIL"))
	get_tree().quit(0 if _failures == 0 else 1)
