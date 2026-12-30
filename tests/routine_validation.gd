extends Node
## Residents keep a day: home, work, lunch, leisure and sleep.

const ROUTINE = preload("res://scripts/daily_routine.gd")
const CITIZENS = preload("res://scripts/citizen_director.gd")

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
		# The baked map also has to reach the server before it can be asked.
		if city.navigation_ready and NavigationServer3D.map_get_closest_point(city.get_world_3d().navigation_map, Vector3(5, 0, 9)) != Vector3.ZERO:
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
	print("INFINITY_CITY_ROUTINE_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

func _ids() -> Array:
	var ids: Array = []
	for i in CITIZENS.POPULATION:
		ids.append(["citizen_%03d" % i, CITIZENS.JOBS[i % CITIZENS.JOBS.size()]])
	return ids

func _count(hour: int, key: String, value: Variant) -> int:
	var total := 0
	for person in _ids():
		if ROUTINE.plan(person[0], person[1], hour, 1)[key] == value:
			total += 1
	return total

func _set_hour(hour: int) -> void:
	GameState.game_hour = hour
	GameState.game_minute = 0

func _hold(count: int) -> void:
	for i in count:
		GameState.game_minute = 0
		await get_tree().physics_frame

func _run() -> void:
	if is_instance_valid(city.controls_help):
		city.controls_help._close()
	var director := city.get_node("CitizenDirector")
	var player := GameState.player as CharacterBody3D

	_check(_count(3, "indoors", true) >= 80, "most people are indoors at 3 am (%d)" % _count(3, "indoors", true))
	_check(_count(10, "activity", "working") >= 45, "many are working mid-morning (%d)" % _count(10, "activity", "working"))
	_check(_count(12, "activity", "out for lunch") >= 20, "lunchtime brings people out (%d)" % _count(12, "activity", "out for lunch"))
	_check(_count(10, "indoors", false) > _count(3, "indoors", false), "the day is busier than the night")

	var map: RID = city.get_world_3d().navigation_map
	var bad := []
	var places := ROUTINE.HOMES + ROUTINE.LUNCH + ROUTINE.ERRANDS
	for job in ROUTINE.WORK:
		places.append(ROUTINE.WORK[job][0])
	for haunts in ROUTINE.LEISURE.values():
		places.append_array(haunts)
	for place in places:
		if ROUTINE.location(place).is_empty():
			bad.append(place + " (unknown)")
			continue
		var door: Vector3 = ROUTINE.door(place)
		var walk := NavigationServer3D.map_get_closest_point(map, door)
		if Vector2(walk.x - door.x, walk.z - door.z).length() > 2.0:
			bad.append(place)
	_check(bad.is_empty(), "every routine destination can be walked to %s" % [bad])
	var in_road := 0
	for person in _ids():
		for place in places:
			var spot: Vector3 = ROUTINE.spot(person[0], place)
			if ROUTINE.on_road(spot) and spot != ROUTINE.door(place):
				in_road += 1
	_check(in_road == 0, "nobody's waiting spot is in the road")
	var path := ROUTINE.route(ROUTINE.door("home_riverside"), ROUTINE.door("iron_gym"))
	var on_road := path.filter(func(p): return ROUTINE.on_road(p)).size()
	_check(path.size() > 6 and on_road * 3 < path.size(), "long walks keep to the pavements (%d of %d points on a road)" % [on_road, path.size()])

	# The living city. The player stands far from everyone's business first.
	player.global_position = Vector3(160, 0.2, 160)
	_set_hour(3)
	await _hold(400)
	var night: int = director.citizens.filter(func(n): return n.inside).size()
	_check(night >= 80, "at night the residents have gone home to bed (%d inside)" % night)
	_set_hour(12)
	await _hold(200)
	var noon: int = director.citizens.filter(func(n): return not n.inside).size()
	_check(noon >= 60, "at noon they are out again (%d outside)" % noon)

	# Watch one person walk to a door and go in.
	var walker: CharacterBody3D = director.citizens[0]
	var door: Vector3 = ROUTINE.door("riverside_market")
	player.global_position = door + Vector3(-8, 0, 9)
	director.set_process(false)
	walker.inside = false
	walker.routine = {"activity": "walking", "place": "riverside_market", "indoors": true}
	walker.global_position = door + Vector3(-12, 0, 0)
	director._set_active(walker, true)
	walker.set_route(ROUTINE.route(walker.global_position, door))
	var started: float = walker.global_position.distance_to(door)
	for i in 900:
		await get_tree().physics_frame
		if walker.route.is_empty():
			break
	_check(walker.route.is_empty() and walker.global_position.distance_to(door) < 3.0, "a resident walks to the door (%.1f m from %.1f m)" % [walker.global_position.distance_to(door), started])
	director._go_inside(walker, door)
	_check(walker.inside and not walker.visible, "and goes inside")

	# Arriving where someone is standing never sends anybody into the sky.
	var sleeper: CharacterBody3D = director.citizens[2]
	sleeper.inside = false
	sleeper.routine = {"activity": "waiting", "place": "riverside_market", "indoors": false}
	director._set_active(sleeper, false)
	player.velocity = Vector3.ZERO
	player.global_position = door + Vector3(0, 0.2, 3)
	sleeper.global_position = player.global_position
	director._set_active(sleeper, true)
	_check(not sleeper.visible, "a resident is not switched on inside the player")
	sleeper.visible = true
	sleeper.process_mode = Node.PROCESS_MODE_INHERIT
	var highest := 0.0
	for i in 240:
		await get_tree().physics_frame
		highest = maxf(highest, player.global_position.y)
	_check(highest < 3.0, "overlapping a resident never launches the player (highest %.1f m)" % highest)

	# Buying a drink is remembered.
	var friend: CharacterBody3D = director.citizens[1]
	friend.inside = false
	director._set_active(friend, true)
	GameState.wallet = 100
	GameState.treated_on.erase(friend.npc_id)
	GameState.npc_memory.erase(friend.npc_id)
	GameState.talk_to_npc(friend)
	var index := -1
	for i in GameState.dialogue_choices.size():
		if GameState.dialogue_choices[i].id == "treat":
			index = i
	_check(index >= 0, "you can buy a resident a drink")
	if index >= 0:
		GameState.respond_to_dialogue(index)
		_check(GameState.wallet == 85 and GameState.npc_memory.get(friend.npc_id) == "kind", "it costs money and they remember it")
		_check(not GameState.dialogue_choices.any(func(c): return c.id == "treat"), "only once a day")
