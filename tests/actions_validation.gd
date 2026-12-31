extends Node

# Actions must do what their names say: collecting is not eating, buying is not
# eating, and nothing is rewarded before the action happens.

var city: Node
var failures := 0


func _ready() -> void:
	var existed := FileAccess.file_exists(GameState.SAVE_PATH)
	var backup := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if existed else PackedByteArray()
	await _run()
	for extra in [GameState.SAVE_BACKUP, GameState.SAVE_OLD]:
		if FileAccess.file_exists(extra):
			DirAccess.remove_absolute(extra)
	if existed:
		var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(GameState.SAVE_PATH)
	print("INFINITY_CITY_ACTION_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _ids() -> Array:
	return city._available_interactions().map(func(a): return a.id)


func _run() -> void:
	city = load("res://scenes/main.tscn").instantiate()
	add_child(city)
	await _frames(90)
	var player: CharacterBody3D = GameState.player
	# Story scenes pause the player; skip them, as the other suites do.
	StoryCinematicDirector.set_process(false)
	if is_instance_valid(city.controls_help):
		city.controls_help._close()
	await _frames(30)
	if city.story_movie.playing:
		city.story_movie.close()
	if StoryCinematicDirector.is_playing():
		StoryCinematicDirector._finish(player)
	await _frames(30)

	# People dress only near you, so starting the game stays light on a phone.
	var people := city.find_children("*", "CharacterBody3D", true, false).filter(func(n): return "model_load_attempted" in n)
	var far := people.filter(func(n): return n.global_position.distance_to(player.global_position) > 100.0)
	var wrong := far.filter(func(n): return n.model_load_attempted).size()
	_check(far.size() > 20 and wrong == 0, "people far away have not loaded a model (%d of %d did)" % [wrong, far.size()])
	var near := people.filter(func(n): return n.visible and n.global_position.distance_to(player.global_position) < 40.0)
	_check(near.all(func(n): return n.model_load_attempted), "people close by have (%d)" % near.size())

	# The stick: nothing under a resting thumb, then walk, jog and run.
	var stick: Node = city.mobile_controls
	var home: Vector2 = stick._get_default_center()
	stick._stick_center = home + Vector2(30, -20)
	stick._active = true
	stick._update_stick(home + Vector2(30, -20))
	_check(stick.get_move_vector() == Vector2.ZERO, "touching the stick off centre does not move you")
	stick._update_stick(home + Vector2(30, -28))
	_check(stick.get_move_vector() == Vector2.ZERO, "a small wobble does not move you")
	stick._update_stick(home + Vector2(30, -20 - stick.JOYSTICK_RADIUS * 0.5))
	var walk: float = player.stick_speed(stick.get_move_vector().length(), 5.5)
	stick._update_stick(home + Vector2(30, -20 - stick.JOYSTICK_RADIUS * 0.8))
	var jog: float = player.stick_speed(stick.get_move_vector().length(), 5.5)
	stick._update_stick(home + Vector2(30, -20 - stick.JOYSTICK_RADIUS - 12))
	var run: float = player.stick_speed(stick.get_move_vector().length(), 5.5)
	_check(walk > 1.0 and walk <= 2.0 and jog > 3.0 and jog < 4.0 and is_equal_approx(run, 5.5), "walk %.1f, jog %.1f, run %.1f m/s" % [walk, jog, run])
	stick._release_stick()
	_check(stick.get_move_vector() == Vector2.ZERO, "letting go stops you")

	# Joined scenery stays with the village it belongs to, so it hides with it.
	var world := city.find_child("World", true, false)
	var emptied: Array = world.settlements.keys().filter(func(id): return world.settlements[id].find_children("*", "MeshInstance3D", true, false).is_empty())
	var total := city.find_children("*", "MeshInstance3D", true, false).size()
	_check(emptied.is_empty() and total < 8000, "scenery is joined up (%d shapes) and villages keep theirs %s" % [total, emptied])

	# The stick is large, and the panel follows the game even when nothing says so.
	var view: Vector2 = city.get_viewport().get_visible_rect().size
	_check(stick.JOYSTICK_RADIUS >= 100.0 and stick._in_stick_zone(Vector2(60, view.y - 60)) and stick._in_stick_zone(Vector2(290, view.y * 0.6)) and not stick._in_stick_zone(Vector2(view.x - 60, view.y - 60)) and not stick._in_stick_zone(Vector2(60, 60)), "the joystick is big and takes a thumb anywhere lower left")
	var sit_rect: Rect2 = city.sit_button.get_global_rect()
	_check(not stick._in_stick_zone(sit_rect.position) and not stick._in_stick_zone(Vector2(sit_rect.position.x, sit_rect.end.y)), "the stick leaves the SIT button alone")
	for chosen in [1.2, 0.8, 1.0]:
		GameState.set_setting("control_size", chosen)
		await get_tree().process_frame
		await get_tree().process_frame
		var tops: Array = [city.mobile_controls.jump_button.get_global_rect(), city.mobile_controls.combat_extras["kick"].get_global_rect()]
		_check(is_equal_approx(stick.radius, stick.JOYSTICK_RADIUS * chosen) and not tops[0].intersects(tops[1]) and stick._in_stick_zone(stick._get_default_center()) and not stick._in_stick_zone(city.sit_button.global_position), "controls resize to %.1f without overlapping" % chosen)
	GameState.notice = "QUIET CHANGE"
	city.mission_label.text = "stale"
	await _frames(30)
	_check(city.notice_label.text == "QUIET CHANGE" and city.mission_label.text == GameState.get_mission_text(), "the objective panel catches up by itself")

	# Buying food puts it in your hands. It does not feed you.
	GameState.drop_held()
	GameState.wallet = 500
	GameState.hunger = 20
	_check(GameState.use_venue("millbrook_bakery"), "bread can be bought")
	_check(GameState.hunger == 20 and GameState.wallet == 488 and str(GameState.held_item.name) == "Fresh Bread", "buying bread costs money and feeds nobody")
	_check(not GameState.use_venue("oko_shop") and GameState.wallet == 488, "with full hands nothing else is sold")
	await _frames(5)
	_check(player.visual_root.has_node("Held"), "the bread is seen in your hands")
	_check(_ids().has("eat_held"), "eating is offered as its own action")

	# Walking off mid-meal does not count.
	GameState.start_eating()
	await _frames(20)
	player.velocity = Vector3(3, 0, 0)
	city._update_eating(0.1)
	_check(GameState.eating_time == 0.0 and GameState.hunger == 20 and not GameState.held_item.is_empty(), "an interrupted meal stays in your hands")
	player.velocity = Vector3.ZERO
	GameState.start_eating()
	await _frames(int(GameState.EAT_SECONDS * 60) + 20)
	_check(GameState.hunger == 55 and GameState.held_item.is_empty(), "finishing the meal feeds you (%d)" % GameState.hunger)
	await _frames(5)
	_check(not is_instance_valid(player.visual_root.get_node_or_null("Held")) or player.visual_root.get_node("Held").is_queued_for_deletion(), "and your hands are empty")

	# Coffee is drunk, not collected for ever.
	GameState._cafe_service()
	_check(str(GameState.held_item.get("kind")) == "drink", "the café hands you a coffee")
	var energy := GameState.energy
	GameState.energy = 50
	GameState.start_eating()
	await _frames(int(GameState.EAT_SECONDS * 60) + 20)
	_check(GameState.energy == 62 and GameState.held_item.is_empty(), "drinking it gives energy")

	# The save keeps what you hold, and survives a damaged file.
	GameState.use_venue("millbrook_bakery")
	GameState.save_game()
	GameState.save_game()
	GameState.held_item = {}
	GameState.load_game()
	_check(str(GameState.held_item.get("name")) == "Fresh Bread", "held food is saved")
	var money := GameState.wallet
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string("[player\nbroken=")
	file.close()
	GameState.wallet = 1
	GameState.load_game()
	_check(GameState.wallet == money, "a damaged save falls back to the backup")
	GameState.drop_held()

	# Prison: collect the tray, carry it to a table, sit and eat.
	GameState.arrest_player()
	await _frames(30)
	GameState.game_hour = 12
	GameState.hunger = 30
	var counter: Vector3 = PrisonComplex.ORIGIN + Vector3(-38.0, 0.2, 18.0)
	player.global_position = counter
	await _frames(10)
	_check(_ids().has("prison_canteen"), "the counter offers the meal")
	city._do_prison_activity("canteen")
	_check(GameState.hunger == 30 and str(GameState.held_item.get("name")) == "Meal Tray", "collecting the meal does not eat it")
	_check(not GameState.prison_activity("canteen"), "one tray per meal")
	_check(not _ids().has("eat_held"), "you cannot eat it standing at the counter")
	player.global_position = PrisonComplex.ORIGIN + Vector3(-33.0, 0.2, 16.5)
	await _frames(10)
	_check(_ids().has("eat_held"), "at a table you can sit and eat")
	city._eat_held()
	await _frames(int(GameState.EAT_SECONDS * 60) + 30)
	_check(GameState.hunger == 100 and GameState.held_item.is_empty(), "the meal is eaten at the table (%d)" % GameState.hunger)
	GameState.game_hour = 18
	city._do_prison_activity("canteen")
	GameState.game_hour = 20
	await _frames(5)
	_check(GameState.held_item.is_empty(), "an uneaten tray is taken when the meal ends")
	GameState.is_in_prison = false
