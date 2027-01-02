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
	# Left-handed layout, a moved stick, notches and reset.
	GameState.set_setting("left_handed", true)
	await _frames(5)
	var jump_rect: Rect2 = stick.jump_button.get_global_rect()
	_check(stick._get_default_center().x > view.x * 0.7 and jump_rect.position.x < 40.0 and stick._in_stick_zone(Vector2(view.x - 60, view.y - 60)) and not stick._in_stick_zone(Vector2(60, view.y - 60)), "left-handed: stick on the right, buttons on the left")
	var mirrored: Array = [city.sit_button, city.lie_button, city.leave_button].map(func(b: Button) -> Rect2: return b.get_global_rect())
	_check(mirrored.all(func(r: Rect2) -> bool: return not stick._in_stick_zone(r.position) and not stick._in_stick_zone(r.end) and r.end.x <= view.x and r.position.x >= 0.0), "left-handed: the stick covers none of the centre buttons")
	GameState.set_setting("left_handed", false)
	await _frames(5)
	stick.safe_override = Vector4(60, 0, 44, 20)
	await _frames(5)
	jump_rect = stick.jump_button.get_global_rect()
	_check(jump_rect.end.x <= view.x - 44.0 and stick._get_default_center().x - stick.radius >= 60.0 and stick._get_default_center().y + stick.radius <= view.y - 20.0, "controls keep clear of notches and corners")
	stick.safe_override = Vector4(0, 0, 0, 0)
	stick.begin_placing()
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = Vector2(200, view.y - 260)
	touch.pressed = true
	stick._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(215, view.y - 250)
	stick._input(drag)
	_check(stick.get_move_vector() == Vector2.ZERO, "placing the stick does not walk you")
	stick.finish_placing()
	await _frames(5)
	_check(stick._get_default_center().distance_to(Vector2(215, view.y - 250)) < 1.0 and GameState.settings.stick_spot == Vector2(215, 250), "the stick stays where you drag it")
	touch.position = Vector2(20, 100)
	stick.begin_placing()
	stick._input(touch)
	stick.finish_placing()
	var held: Vector2 = stick._get_default_center()
	_check(held.x - stick.radius >= 0.0 and held.y >= view.y * 0.45, "it cannot be dragged off screen or over the panel")
	GameState.set_setting("stick_spot", Vector2.ZERO)
	GameState.set_setting("dead_zone", 0.25)
	stick._stick_center = Vector2(150, 500)
	stick._active = true
	stick._update_stick(Vector2(150, 500 - stick.radius * 0.22))
	_check(stick.get_move_vector() == Vector2.ZERO, "a larger dead zone ignores a larger wobble")
	stick._release_stick()
	GameState.set_setting("dead_zone", 0.16)
	var pushes: Array = [0.93, 0.95, 0.88, 0.83, 0.8, 0.93].map(func(v: float) -> bool: return player.steady_push(v) == 1.0)
	_check(pushes == [false, true, true, true, false, false], "running does not flutter at its edge %s" % [pushes])
	city._toggle_phone()
	city.phone_panel._open_page("settings")
	await _frames(3)
	var names: Array = city.phone_panel.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	_check("MOVE THE JOYSTICK" in names and "RESET CONTROLS TO USUAL" in names, "the phone offers the joystick settings")
	city._toggle_phone()
	await _frames(3)

	# Conversations leave the world in view.
	var choices: Array[Dictionary] = []
	for i in 8:
		choices.append({"id": "c%d" % i, "label": "TELL ME MORE ABOUT THE WORK HERE %d" % i, "player_line": "Tell me."})
	GameState.dialogue_active = true
	GameState.dialogue_npc_id = ""
	GameState.dialogue_speaker = "Brad"
	GameState.dialogue_text = "This city never sleeps, and neither does the market. Come early if you want the good work, and keep your promises, because people here remember. Now listen, there is one more thing you should know."
	GameState.dialogue_player_text = "Tell me about it."
	for size in [1.0, 1.25]:
		for count in [8, 3]:
			GameState.set_setting("text_size", size)
			GameState.dialogue_choices = choices.slice(0, count)
			GameState.hud_updated.emit()
			await _frames(8)
			var box: Rect2 = city.dialogue_panel.get_global_rect()
			var inside: bool = city.dialogue_choice_buttons.slice(0, count).all(func(b: Button) -> bool: return box.encloses(b.get_global_rect()))
			_check(inside and box.end.y <= view.y and box.position.y >= view.y * (0.36 if count == 8 else 0.55), "%d answers at text size %.2f: the sheet starts %d%% down the screen" % [count, size, int(box.position.y / view.y * 100)])
	_check(not city.mobile_controls.visible and not city.sit_button.visible and city._hud_top.modulate.a == 0.0, "the joystick and panels step back while you talk")
	city._go_back()
	await _frames(5)
	_check(not GameState.dialogue_active and city.mobile_controls.visible and city._hud_top.modulate.a == 1.0, "back ends the conversation and the controls return")
	city._toggle_phone()
	city._go_back()
	_check(not city.phone_panel.visible and not get_tree().quit_on_go_back, "back closes the phone, not the game")
	GameState.set_setting("text_size", 1.0)

	# People feel things about you, for reasons they can tell you.
	var who := "citizen_test_friendly"
	var shy := who
	for i in 200:
		var temper: String = preload("res://scripts/personality.gd").type_of("citizen_%d" % i)
		if temper == "friendly": who = "citizen_%d" % i
		if temper == "cautious": shy = "citizen_%d" % i
	GameState.npc_feelings.clear()
	_check(Feelings.mood(who) == "" and Feelings.greeting(who) == "", "a stranger has no strong feelings")
	for i in 20:
		Feelings.feel(who, "kind_words")
	_check(int(Feelings.of(who).warmth) == 55, "repeating a compliment does not farm affection")
	Feelings.feel(who, "drink")
	Feelings.feel(who, "kept_promise")
	_check(Feelings.mood(who) == "fond" and "kept your word" in Feelings.opinion(who), "keeping your word makes them fond, and they say why: %s" % Feelings.opinion(who))
	Feelings.feel(shy, "hit")
	_check(Feelings.mood(shy) == "afraid" and "you hit me" in Feelings.opinion(shy) and Feelings.greeting(shy) != "", "hitting someone frightens them")
	Feelings.feel(who, "hit")
	_check(int(Feelings.of(shy).fear) > int(Feelings.of(who).fear), "a cautious person scares more easily than a friendly one")
	var day: int = GameState.world_day
	GameState.world_day += 10
	_check(Feelings.mood(shy) != "afraid" and int(Feelings.of(shy).fear) < 10, "fear fades with the days")
	GameState.world_day = day
	GameState.npc_feelings.clear()
	GameState.npc_promises[who] = {"status": "broken", "type": "help", "day": day, "detail": "x"}
	GameState._feel_promise(who)
	GameState._feel_promise(who)
	_check(int(Feelings.of(who).trust) == 22 and Feelings.mood(who) != "", "a broken promise is felt once, not every visit")
	GameState.npc_promises.erase(who)
	Feelings.feel(who, "hit")
	GameState.save_game()
	var felt: Dictionary = GameState.npc_feelings[who].duplicate(true)
	GameState.npc_feelings = {}
	GameState.load_game()
	_check(GameState.npc_feelings.get(who, {}).get("trust", -1) == felt.trust, "feelings survive saving and loading")
	GameState.npc_feelings.clear()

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

	# The market hands you the meal; it can be packed away.
	GameState.wallet = 100
	GameState.inventory.erase("meal")
	GameState._market_service()
	var price := int(GameState.SHOP_ITEMS["meal"].price)
	_check(str(GameState.held_item.get("name")) == "Hot Meal" and not GameState.inventory.has("meal") and GameState.wallet == 100 - price, "a bought meal is in your hands")
	GameState._market_service()
	_check(GameState.wallet == 100 - price, "full hands are not charged at the market")
	_check(_ids().has("pack_held"), "packing it is offered")
	_check(GameState.pack_held() and GameState.held_item.is_empty() and int(GameState.inventory.get("meal", 0)) == 1, "it goes into the bag")

	# Home cooking: at the stove, takes time, paid when ready.
	GameState.wallet = 100
	GameState.inventory.erase("home_cooked_meal")
	player.global_position = Vector3(40, 0.2, 40)
	await _frames(5)
	GameState.home_action("cook")
	_check(GameState.cooking_time == 0.0 and GameState.wallet == 100 and not GameState.inventory.has("home_cooked_meal"), "no cooking away from the kitchen")
	for location in city.MAP_SCRIPT.LOCATIONS:
		if str(location.id) == "player_home":
			city._enter_destination_building(location)
	await _frames(20)
	_check(not _ids().has("cook_meal"), "no cook action at the door")
	player.global_position = city.current_home_interior.to_global(city.STOVE_SPOT) + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	await _frames(10)
	_check(_ids().has("cook_meal"), "the stove offers cooking")
	GameState.start_cooking()
	await _frames(30)
	player.global_position += Vector3(-4, 0, 0)
	await _frames(10)
	_check(GameState.cooking_time == 0.0 and GameState.wallet == 100 and GameState.held_item.is_empty(), "walking away cancels without charge")
	player.global_position = city.current_home_interior.to_global(city.STOVE_SPOT) + Vector3(0, 0.2, 0)
	await _frames(10)
	GameState.start_cooking()
	await _frames(30)
	_check(GameState.held_item.is_empty(), "the food is not ready at once")
	await _frames(int(GameState.COOK_SECONDS * 60) + 20)
	_check(str(GameState.held_item.get("name")) == "Home-Cooked Meal" and GameState.wallet == 85, "the finished meal is in your hands")
	GameState.pack_held()
	GameState.energy = 40
	GameState.hunger = 20
	GameState.eat_food("home_cooked_meal")
	await _frames(int(GameState.EAT_SECONDS * 60) + 30)
	_check(GameState.hunger == 75 and GameState.energy == 55 and GameState.held_item.is_empty(), "eating it from the bag feeds you (%d, %d)" % [GameState.hunger, GameState.energy])
	city._exit_destination_building()
	await _frames(10)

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

	await _deliveries()

func _put_at(point: Vector2) -> void:
	GameState.player.global_position = Vector3(point.x, 0.2, point.y)
	await _frames(20)

func _deliveries() -> void:
	# A delivery is collected, carried and handed over; walking there is not enough.
	GameState.is_in_prison = false
	GameState.held_item = {}
	GameState.courier_stage = 0
	GameState.shift_active = false
	GameState.hospital_service_stage = 0
	_check(GameState.start_courier_gig(), "a courier gig starts")
	var places := GameState.parcel_places("courier")
	var wallet := GameState.wallet
	await _put_at(places[0])
	_check(GameState.courier_stage == 1 and GameState.held_item.is_empty(), "standing at the pick-up collects nothing")
	_check("collect_courier" in _ids(), "there is a button to collect the parcel %s" % [_ids()])
	GameState.held_item = {"name": "Coffee", "kind": "drink"}
	_check(not GameState.collect_parcel("courier") and GameState.courier_stage == 1, "full hands cannot take it")
	GameState.held_item = {}
	_check(GameState.collect_parcel("courier") and str(GameState.held_item.get("name")) == "Courier Parcel", "it goes into your hands")
	await _put_at(places[1])
	_check(GameState.courier_stage == 2 and GameState.holding_parcel("courier"), "arriving does not deliver it")
	_check("hand_over_courier" in _ids(), "there is a button to hand it over %s" % [_ids()])
	var pay := GameState.courier_pay
	wallet = GameState.wallet
	_check(GameState.hand_over_parcel("courier") and GameState.held_item.is_empty() and GameState.wallet == wallet + pay, "handing it over pays $%d" % pay)
	_check(not GameState.hand_over_parcel("courier") and GameState.wallet == wallet + pay, "and only once")

	GameState.employer_id = "metro"
	GameState.daily_salary = 120
	GameState.active_job_target = Vector3(-200, 0.2, 250)
	GameState._career_service("metro")
	_check(GameState.shift_active and GameState.holding_parcel("shift"), "starting a shift hands you the work package")
	await _put_at(Vector2(-200, 250))
	_check(GameState.job_delivery_stage == 1, "reaching the marker alone does not finish the shift")
	_check("hand_over_shift" in _ids() and GameState.hand_over_parcel("shift") and GameState.job_delivery_stage == 2, "handing it over does")
	GameState._career_service("metro")
	_check(not GameState.shift_active, "and the salary is collected at work")

	GameState.cash_debt = 3000
	GameState.hospital_service_stage = 3
	GameState._hospital_service()
	_check(GameState.cash_debt == 3000 and GameState.hospital_service_stage == 3, "the nurse credits nothing without the supplies")
	_check(GameState.collect_parcel("hospital"), "the supplies can be collected again")
	GameState._hospital_service()
	_check(GameState.cash_debt == 1500 and GameState.held_item.is_empty(), "handing them in pays down the debt")

	GameState.start_courier_gig()
	GameState.collect_parcel("courier")
	GameState.cancel_courier_gig()
	await _frames(5)
	_check(GameState.held_item.is_empty(), "a cancelled gig takes its parcel back")
	GameState.cash_debt = 0
	GameState.employer_id = ""
