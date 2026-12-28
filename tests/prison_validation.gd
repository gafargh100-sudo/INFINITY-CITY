extends Node
## Plays the prison problems reported from the phone.

const PEOPLE = preload("res://scripts/people.gd")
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
	if is_instance_valid(city.controls_help):
		city.controls_help._close()
	await _frames(400) # Let every resident spawn.
	await _run()
	city.queue_free()
	await _frames(2)
	if existed:
		FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE).store_buffer(backup)
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("INFINITY_CITY_PRISON_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

func _inmates() -> Array:
	return get_tree().get_nodes_in_group("talkable_npcs").filter(func(n): return bool(n.get("is_inmate")))

func _away_from_cell() -> Array:
	var away: Array = []
	for inmate in _inmates():
		var cell: Vector3 = inmate.prison_cell_position
		if Vector2(inmate.global_position.x - cell.x, inmate.global_position.z - cell.z).length() > 1.8:
			away.append("%s %s" % [inmate.npc_name, str(inmate.global_position.snapped(Vector3.ONE))])
	return away

func _set_hour(hour: int) -> void:
	GameState.game_hour = hour
	GameState.game_minute = 0

func _walk_after_arrest(label: String) -> void:
	var player := GameState.player
	await _frames(90)
	var before := player.global_position
	await _frames(150)
	var moved := Vector2(player.global_position.x - before.x, player.global_position.z - before.z).length()
	_check(moved < 0.3, "%s: nobody is touching the controls, so you stand still (moved %.1f m)" % [label, moved])

func _run() -> void:
	var controls: CanvasLayer = city.mobile_controls
	# Arrested while holding the accelerator: the button disappears, so no "release" arrives.
	_set_hour(17)
	controls.vehicle_accelerate_button.button_down.emit()
	GameState.arrest_player()
	await _walk_after_arrest("arrested while pressing GAS")

	# Arrested while the thumb is on the joystick and lifted after the screen changes.
	GameState.is_in_prison = false
	await _frames(30)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = controls._get_default_center() + Vector2(0, -60)
	controls._input(touch)
	controls.visible = false
	touch = touch.duplicate()
	touch.pressed = false
	controls._input(touch)
	controls.visible = true
	GameState.arrest_player()
	await _walk_after_arrest("thumb lifted while the controls were hidden")

	# Cellmates go to the yard and must all come home.
	for round_hour in [[16, 20], [10, 12], [16, 19]]:
		_set_hour(round_hour[0])
		await _frames(1500)
		var out := _away_from_cell().size()
		_set_hour(round_hour[1])
		await _frames(2400)
		_check(out > 0 and _away_from_cell().is_empty(), "%d:00 yard then %d:00: all cellmates come back (%d went out, missing: %s)" % [round_hour[0], round_hour[1], out, str(_away_from_cell())])

	# Men look like men and women like women.
	var wrong: Array = []
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		var female: Variant = PEOPLE.is_female(str(npc.npc_name))
		var looks: Variant = PEOPLE.model_is_female(str(npc.character_asset_id))
		if female == null or looks == null or female != looks:
			wrong.append("%s=%s" % [npc.npc_name, npc.character_asset_id])
	_check(wrong.is_empty(), "%d people: every name matches its character model %s" % [get_tree().get_nodes_in_group("talkable_npcs").size(), str(wrong.slice(0, 12))])
