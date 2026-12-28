extends Node
## Plays the prison problems reported from the phone.

const PEOPLE = preload("res://scripts/people.gd")
const DATA = preload("res://scripts/prison_data.gd")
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
	return city.prison_director.prisoners

func _away_from_cell() -> Array:
	var away: Array = []
	for index in _inmates().size():
		var inmate: Node3D = _inmates()[index]
		if not PrisonComplex.in_cell(inmate.global_position, DATA.cell_of(index)):
			away.append("%s %s" % [inmate.npc_name, str((inmate.global_position - PrisonComplex.ORIGIN).snapped(Vector3.ONE * 0.1))])
	return away

## Hold the clock at one hour while people walk (a game hour lasts one real minute).
func _hold(frames: int) -> void:
	for i in frames:
		GameState.game_minute = 0
		await get_tree().physics_frame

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

	await _run_prison()

	# Arrested: the director wakes and everyone is there to be checked.
	# Men look like men and women like women.
	var wrong: Array = []
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		var female: Variant = PEOPLE.is_female(str(npc.npc_name))
		var looks: Variant = PEOPLE.model_is_female(str(npc.character_asset_id))
		if female == null or looks == null or female != looks:
			wrong.append("%s=%s" % [npc.npc_name, npc.character_asset_id])
	_check(wrong.is_empty(), "%d people: every name matches its character model %s" % [get_tree().get_nodes_in_group("talkable_npcs").size(), str(wrong.slice(0, 12))])

func _run_prison() -> void:
	var director: Node3D = city.prison_director
	var player := GameState.player as CharacterBody3D
	Engine.time_scale = 1.0
	_check(director.awake and _inmates().size() == 49 and director.guards.size() == 20, "49 prisoners and 20 officers live inside (%d, %d)" % [_inmates().size(), director.guards.size()])
	var per_cell := {}
	for index in 49:
		per_cell[DATA.cell_of(index)] = int(per_cell.get(DATA.cell_of(index), 0)) + 1
	var beds := {}
	for index in 49:
		beds["%d:%d" % [DATA.cell_of(index), DATA.bed_of(index)]] = true
	var crowded: int = per_cell.values().count(4)
	_check(beds.size() == 49 and crowded == 5 and per_cell.values().max() == 4 and per_cell[DATA.PLAYER_CELL] == 1, "everyone has his own bed: five cells of four, the rest two or fewer (%d crowded)" % crowded)
	var stories := {}
	for record in DATA.PRISONERS:
		stories[record[1]] = true
	_check(stories.size() == 49, "every prisoner has a story of his own")
	var day: Array = director.guards.filter(func(g): return str(g.guard_shift) == "day")
	_set_hour(12)
	await _frames(40)
	var on_day: int = director.guards.filter(director.on_duty).size()
	_set_hour(22)
	await _frames(40)
	var on_night: int = director.guards.filter(director.on_duty).size()
	_check(on_day == day.size() and on_night == 20 - day.size(), "officers change shift (%d by day, %d by night)" % [on_day, on_night])

	# No random quarrels while the timetable and walking are being measured.
	director._quarrel_wait = 1.0e9
	director._provoke_cooldown = 1.0e9
	# The whole timetable: everyone reaches where they are sent, and comes home.
	var places := {7: "breakfast", 8: "showers", 9: "work", 13: "recreation", 18: "dinner"}
	for hour in places:
		_set_hour(hour)
		await _hold(3600)
		var late: int = _inmates().filter(func(n): return not n.arrived()).size()
		_check(late == 0, "%02d:00 %s: all 49 get there (%d still walking)" % [hour, places[hour], late])
		_set_hour(19)
		await _hold(3600)
		_check(_away_from_cell().is_empty(), "lock-up after %s: everyone is back in their cell %s" % [places[hour], str(_away_from_cell().slice(0, 6))])
	# A change of orders half way through a walk must not strand anyone.
	_set_hour(7)
	await _frames(500)
	_set_hour(8)
	await _frames(700)
	_set_hour(19)
	await _hold(4200)
	_check(_away_from_cell().is_empty(), "orders changed mid-walk: everyone still gets home %s" % str(_away_from_cell().slice(0, 6)))

	# You: free by day, escorted back if still out after lock-up.
	_set_hour(14)
	await _frames(60)
	var yard := PrisonComplex.ORIGIN + Vector3(0, 0.2, -20)
	player.global_position = yard
	await _frames(120)
	_check(player.global_position.distance_to(yard) < 1.5, "free time: you may stay in the yard")
	_set_hour(19)
	await _hold(60 * 60)
	_check(PrisonComplex.in_cell(player.global_position, DATA.PLAYER_CELL), "lock-up: you are in your cell")

	# You can walk to your cell on your own feet, up the stairs.
	_set_hour(14)
	await _frames(30)
	var route := PrisonComplex.path_to_cell(DATA.PLAYER_CELL, 1)
	player.global_position = route[0] + Vector3(0, 0.2, 0)
	var reached := true
	for officer in director.guards: # A patrolling officer is not what is tested here.
		(officer.get_child(0) as CollisionShape3D).disabled = true
	for point in route.slice(1):
		var tries := 0
		while Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length() > 0.35 and tries < 600:
			var direction: Vector3 = point - player.global_position
			direction.y = 0.0
			player.set_physics_process(false)
			player.velocity = direction.normalized() * 4.0 + Vector3(0, -0.2 if player.is_on_floor() else -4.0, 0)
			player.move_and_slide()
			await get_tree().physics_frame
			tries += 1
		reached = reached and tries < 600
	player.set_physics_process(true)
	for officer in director.guards:
		(officer.get_child(0) as CollisionShape3D).disabled = false
	_check(reached and PrisonComplex.in_cell(player.global_position, DATA.PLAYER_CELL), "you can walk from the courtyard up to cell 18 (ended %s)" % str((player.global_position - PrisonComplex.ORIGIN).snapped(Vector3.ONE * 0.1)))

	# Officers and prisoners talk.
	director.order("test")
	var guard: Node3D = director.nearest_guard(player.global_position)
	GameState.talk_to_npc(guard)
	_check(GameState.dialogue_choices.any(func(c): return c.id == "ask_schedule"), "you can ask an officer what happens next")
	GameState.dialogue_active = false
	var inmate: Node3D = _inmates()[6]
	GameState.talk_to_npc(inmate)
	var story_at := -1
	for i in GameState.dialogue_choices.size():
		if GameState.dialogue_choices[i].id == "ask_story":
			story_at = i
	GameState.respond_to_dialogue(story_at)
	_check(GameState.dialogue_text.ends_with(DATA.PRISONERS[6][1]), "a prisoner tells his own story")
	GameState.dialogue_active = false

	# Fighting costs five minutes, and nobody dies or disappears.
	var before := GameState.prison_seconds_left
	for i in 40:
		inmate.take_melee_hit(25, player)
	_check(is_equal_approx(GameState.prison_seconds_left, before + 300.0), "a fight adds five minutes once (%.0f)" % (GameState.prison_seconds_left - before))
	await _frames(300)
	_check(is_instance_valid(inmate) and not inmate.defeated, "a beaten prisoner stays in the prison")

	# Only the one who starts a fight pays for it.
	var bully: Node3D = _inmates()[12]
	GameState._fight_penalty_ready_at = 0
	bully.attack_player()
	before = GameState.prison_seconds_left
	bully.take_melee_hit(10, player)
	_check(GameState.prison_seconds_left <= before, "hitting back at the man who swung first adds no time")
	director.punish(bully)
	_check(bully.is_punished() and not bully.arrived() or PrisonComplex.in_cell(bully.global_position, DATA.cell_of(12)), "the man who started it is sent to his cell")

	# Prisoners fall out with each other; only the starter is confined.
	_set_hour(14)
	await _hold(60)
	var one: Node3D = _inmates()[25]
	var two: Node3D = _inmates()[26]
	one.place(PrisonComplex.path_to_yard(25))
	two.place(PrisonComplex.path_to_yard(26))
	before = GameState.prison_seconds_left
	director.start_quarrel(one, two)
	await _hold(400)
	_check(one.swinging and two.swinging, "an argument can turn into blows")
	await _hold(420)
	_check(one.is_punished() and not two.is_punished() and two.rival == null, "officers punish the starter, not the other man")
	_check(GameState.prison_seconds_left > before - 20.0 and GameState.prison_seconds_left <= before, "their fight does not touch your sentence")

	# The sentence is 20 real minutes.
	GameState.is_in_prison = false
	GameState.arrest_player()
	_check(is_equal_approx(GameState.prison_seconds_left, 1200.0), "an arrest means 20 minutes")
	GameState.prison_seconds_left = 1.0
	await _frames(90)
	_check(not GameState.is_in_prison and player.global_position.distance_to(PrisonComplex.RELEASE_POINT) < 2.0, "time served: you walk out at the city gate")
	await _frames(60)
	_check(not director.awake, "back in the city the prison stops using the phone's power")
