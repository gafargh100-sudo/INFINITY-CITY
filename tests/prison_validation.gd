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

func _held() -> Array:
	return range(49).filter(func(i): return PrisonManager.inmates[i].cell >= 0).map(func(i): return _inmates()[i])

# Both sides occupied, nobody over capacity, one man to a bed.
func _check_block(label: String) -> void:
	var west := 0
	var east := 0
	var beds := {}
	var over := 0
	var held := 0
	for cell in PrisonManager.CELL_COUNT:
		var people := PrisonManager.occupants(cell)
		var side := PrisonComplex.cell_side(cell)
		if not people.is_empty() or PrisonManager.player_cell == cell:
			west += int(side < 0.0)
			east += int(side > 0.0)
		over += int(PrisonManager.free_beds(cell) < 0)
		for man in people:
			held += 1
			beds["%d:%d" % [cell, man.bed]] = true
		if PrisonManager.player_cell == cell:
			beds["%d:%d" % [cell, PrisonManager.player_bed]] = true
	var mine := 1 if PrisonManager.player_cell >= 0 and PrisonManager.player_cell < 25 else 0
	_check(over == 0 and beds.size() == held + mine, "%s: one man to a bed, no cell over capacity (%d held)" % [label, held])
	_check(west >= 12 and east >= 9, "%s: both sides are occupied (%d west, %d east)" % [label, west, east])

func _away_from_cell() -> Array:
	var away: Array = []
	for index in _inmates().size():
		var inmate: Node3D = _inmates()[index]
		var cell := PrisonManager.inmates[index].cell
		if cell >= 0 and not PrisonComplex.in_cell(inmate.global_position, cell):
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
	await _run_turnover()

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
	_check_block("after arrest")
	# Sentences are frozen while walking is measured; turnover is tested below.
	PrisonManager.process_mode = Node.PROCESS_MODE_DISABLED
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
		var late: int = _held().filter(func(n): return not n.arrived()).size()
		_check(late == 0, "%02d:00 %s: all of them get there (%d still walking)" % [hour, places[hour], late])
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
	_check(PrisonComplex.in_cell(player.global_position, PrisonManager.player_cell), "lock-up: you are in your cell")

	# You can walk to your cell on your own feet, up the stairs.
	_set_hour(14)
	await _frames(30)
	var route := PrisonComplex.path_to_cell(PrisonManager.player_cell, 1)
	player.global_position = route[0] + Vector3(0, 0.2, 0)
	var reached := true
	for officer in director.guards + director.prisoners: # People in the way are not what is tested here.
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
	for officer in director.guards + director.prisoners:
		(officer.get_child(0) as CollisionShape3D).disabled = false
	_check(reached and PrisonComplex.in_cell(player.global_position, PrisonManager.player_cell), "you can walk from the courtyard to your cell, %d (ended %s)" % [PrisonManager.player_cell + 1, str((player.global_position - PrisonComplex.ORIGIN).snapped(Vector3.ONE * 0.1))])

	# Officers and prisoners talk.
	director.order("test")
	var guard: Node3D = director.nearest_guard(player.global_position)
	GameState.talk_to_npc(guard)
	_check(GameState.dialogue_choices.any(func(c): return c.id == "ask_schedule"), "you can ask an officer what happens next")
	GameState.dialogue_active = false
	var inmate: Node3D = _held()[6]
	GameState.talk_to_npc(inmate)
	var story_at := -1
	for i in GameState.dialogue_choices.size():
		if GameState.dialogue_choices[i].id == "ask_story":
			story_at = i
	GameState.respond_to_dialogue(story_at)
	_check(GameState.dialogue_text.ends_with(str(inmate.story)), "a prisoner tells his own story")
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
	_check(bully.is_punished() and not bully.arrived() or PrisonComplex.in_cell(bully.global_position, PrisonManager.inmates[_inmates().find(bully)].cell), "the man who started it is sent to his cell")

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


func _run_turnover() -> void:
	var manager := PrisonManager
	var director: Node3D = city.prison_director
	manager.process_mode = Node.PROCESS_MODE_DISABLED
	manager.rng.seed = 7
	manager.reset()
	var lifers := manager.inmates.filter(func(m): return m.is_lifer)
	var kinds := {}
	for man in manager.inmates:
		if man.cell >= 0:
			kinds[man.category] = true
	_check(kinds.size() == 4 and lifers.all(func(m): return m.cell >= 0), "short, medium, long and life sentences are all inside")

	# Arrests land in different cells, always one with a free bed.
	var seen := {}
	var all_free := true
	for attempt in 40:
		manager.release_player()
		var free := manager.valid_cells()
		var cell := manager.assign_player()
		all_free = all_free and cell in free
		seen[cell] = true
	_check(all_free and seen.size() > 8, "each arrest picks a free cell at random (%d different in 40)" % seen.size())

	# A short sentence ends: released, door held open, then somebody new.
	var man: InmateData = manager.inmates.filter(func(m): return m.cell >= 0 and not m.is_lifer and m.cell != manager.player_cell)[0]
	var cell := man.cell
	var released: Array = []
	var arrived: Array = []
	var on_release := func(who, where): released.append([who, where])
	var on_intake := func(who, where): arrived.append([who, where])
	manager.inmate_released.connect(on_release)
	manager.intake_assigned.connect(on_intake)
	man.seconds_left = 0.5
	manager.tick(1.0)
	_check(man.cell < 0 and released.any(func(r): return r[0] == man and r[1] == cell), "a finished sentence releases the man")
	_check(city.prison_complex.door_open(cell) and manager.cells[cell].transfer_left > 0.0, "his cell stays open while he is processed out")
	for second in 200:
		manager.tick(1.0)
	_check(arrived.any(func(a): return a[1] == cell), "a newly caught man takes the place")
	var newcomer: Array = arrived.filter(func(a): return a[1] == cell)[0]
	_check(newcomer[0] != man, "and it is somebody else")

	# Hours of turnover keep the block sound.
	for second in 7200:
		manager.tick(1.0)
	_check(released.size() > 30 and arrived.size() > 30, "two hours: %d released, %d brought in" % [released.size(), arrived.size()])
	_check(manager.inmates.filter(func(m): return m.is_lifer).all(func(m): return m.cell >= 0), "lifers never leave")
	_check_block("after two hours of turnover")
	await _frames(40)
	var visible_wrong := range(49).filter(func(i): return manager.inmates[i].cell < 0 and not director.is_present(i) and director.prisoners[i].visible)
	_check(visible_wrong.is_empty(), "released men are no longer drawn")

	# Your cellmate is released and you are told you are alone.
	manager.reset()
	manager.release_player()
	var pair := 0
	for candidate in range(5, 25):
		var men := manager.occupants(candidate)
		if men.size() == 1 and not men[0].is_lifer:
			pair = candidate
			break
	manager.player_cell = pair
	manager.player_bed = 1
	var mate := manager.cellmates()[0]
	mate.seconds_left = 0.5
	manager.tick(1.0)
	_check(manager.cellmates().is_empty() and "to yourself" in manager.activity_log[0], "your cellmate goes home and you have the cell alone")
	var joined := arrived.size()
	for second in 200:
		manager.tick(1.0)
	_check(arrived.slice(joined).any(func(a): return a[1] == pair), "until a new one is brought in")

	# Every bed taken: the holding cell, then a real cell when one frees up.
	manager.release_player()
	for candidate in 25:
		while manager.free_beds(candidate) > 0:
			var spare: InmateData = manager.inmates.filter(func(m): return m.cell < 0)[0] if manager.inmates.any(func(m): return m.cell < 0) else null
			if spare == null:
				break
			manager._house(spare, candidate)
	var names_ran_out := range(25).any(func(c): return manager.free_beds(c) > 0)
	if names_ran_out:
		# 49 names cannot fill 60 beds, so add strangers for the test.
		for candidate in 25:
			while manager.free_beds(candidate) > 0:
				var extra := InmateData.new()
				extra.cell = candidate
				extra.is_lifer = true
				manager.inmates.append(extra)
	_check(manager.assign_player() == manager.HOLDING, "with every cell full you go to the holding cell")
	var leaver: InmateData = manager.occupants(8)[0]
	manager.inmates = manager.inmates.slice(0, 49)
	leaver = manager.occupants(8)[0]
	leaver.is_lifer = false
	leaver.seconds_left = 0.5
	manager.tick(1.0)
	_check(manager.player_cell >= 0 and manager.player_cell < 25, "and move to a cell as soon as a bed frees")

	# Saved and loaded: the same men, the same time left, the same cell.
	manager.reset()
	GameState.is_in_prison = true
	manager.assign_player()
	var before := manager.to_dict()
	GameState.save_game()
	manager.reset()
	GameState.load_game()
	var after := manager.to_dict()
	var changed: Array = []
	for index in 49:
		for key in before.inmates[index]:
			var was: Variant = before.inmates[index][key]
			var now: Variant = after.inmates[index][key]
			if (was is float and absf(was - now) > 0.01) or (not was is float and was != now):
				changed.append("%d %s %s>%s" % [index, key, was, now])
	_check(changed.is_empty() and before.player_cell == after.player_cell, "sentences, lifers and cells survive a save and load %s cell %d>%d" % [str(changed.slice(0, 5)), before.player_cell, after.player_cell])
	manager.inmate_released.disconnect(on_release)
	manager.intake_assigned.disconnect(on_intake)
	manager.process_mode = Node.PROCESS_MODE_INHERIT
