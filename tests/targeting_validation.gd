extends Node
## Tap-to-target rules, driven by real screen touches.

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
	print("INFINITY_CITY_TARGETING_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

func _npc(id: String) -> Node3D:
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if str(npc.get("npc_id")) == id:
			return npc
	return null

func _place(node: Node3D, at: Vector3) -> void:
	node.global_position = at
	node.set_physics_process(false)

## A finger down and up, delivered the same way the phone delivers it.
func _tap(at: Vector2, drag := Vector2.ZERO) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 3
	down.position = at
	down.pressed = true
	get_viewport().push_input(down, true)
	if drag != Vector2.ZERO:
		var move := InputEventScreenDrag.new()
		move.index = 3
		move.position = at + drag
		move.relative = drag
		get_viewport().push_input(move, true)
	var up := InputEventScreenTouch.new()
	up.index = 3
	up.position = at + drag
	up.pressed = false
	get_viewport().push_input(up, true)
	await _frames(2)

func _screen(person: Node3D) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(person.global_position + Vector3(0, 1.0, 0))

func _run() -> void:
	if is_instance_valid(city.controls_help):
		city.controls_help._close()
	var player := GameState.player as CharacterBody3D
	# An open spot high above the streets, so nothing else is in the way.
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 0.4, 120)
	shape.shape = box
	floor_body.add_child(shape)
	city.add_child(floor_body)
	floor_body.global_position = Vector3(0, 79.8, 0)
	player.global_position = Vector3(0, 80.05, 0)
	player.call("face_direction", Vector3(0, 0, -1))
	var people: Array = get_tree().get_nodes_in_group("talkable_npcs").filter(func(n): return str(n.npc_id).begins_with("citizen_")).slice(0, 2)
	var a: Node3D = people[0]
	var b: Node3D = people[1]
	city.get_node("CitizenDirector").set_process(false)
	for person in people:
		person.process_mode = Node.PROCESS_MODE_INHERIT
		person.visible = true
		person.set_physics_process(false)
	a.global_position = Vector3(-1.8, 80.0, -6)
	b.global_position = Vector3(1.8, 80.0, -6)
	await _frames(30)
	var empty := Vector2(get_viewport().get_visible_rect().size.x * 0.5, 40.0)

	await _tap(_screen(a))
	_check(city.aimed_target == a, "tap a person: you aim at them")
	_check(not GameState.dialogue_active, "aiming does not start a conversation")
	await _tap(_screen(a))
	_check(city.aimed_target == null, "tap them again: you stop aiming")
	await _tap(_screen(a))
	await _tap(_screen(b))
	_check(city.aimed_target == b, "tap someone else: the aim switches at once")
	await _tap(empty)
	_check(city.aimed_target == null, "tap empty space: the aim is cleared")
	_check(not GameState.dialogue_active and not city.phone_panel.visible and not city.map_panel.visible, "an empty tap opens nothing")

	await _tap(_screen(b))
	await _tap(empty, Vector2(140, 0))
	_check(city.aimed_target == b, "swiping the camera keeps your target")
	await _frames(20)
	await _tap(city.mobile_controls.call("_get_default_center"))
	_check(city.aimed_target == b, "touching the joystick keeps your target")
	var button := city.interaction_button as Button
	button.visible = true
	await _tap(button.get_global_rect().get_center())
	_check(city.aimed_target == b, "touching a button keeps your target")

	b.global_position = Vector3(0, 80.0, -70)
	await _frames(3)
	_check(city.aimed_target == null, "the target is dropped when they get too far")
	b.global_position = Vector3(1.8, 80.0, -6)
	await _frames(20)
	await _tap(_screen(b))
	b.visible = false
	await _frames(3)
	_check(city.aimed_target == null, "the target is dropped when they are gone")
	b.visible = true

	# Melee and firearm both use the chosen person.
	GameState.equipped_weapon_id = ""
	a.global_position = Vector3(0, 80.0, -1.6)
	b.global_position = Vector3(1.4, 80.0, -1.2)
	await _frames(20)
	city.targeting.tap(_screen(a))
	var before_a := int(a.health)
	var before_b := int(b.health)
	city._perform_melee_attack()
	await _frames(40)
	_check(int(a.health) < before_a and int(b.health) == before_b, "a punch lands on the chosen person only")
	GameState.weapon_inventory["pistol_test"] = 1
	GameState.equipped_weapon_id = "pistol_test"
	before_a = int(a.health)
	city.combat.cooldown = 0.0
	city._fire_at_aimed_target()
	_check(int(a.health) < before_a, "a shot goes to the chosen person")
	city.targeting.clear()
	before_a = int(a.health)
	city.combat.cooldown = 0.0
	city._fire_at_aimed_target()
	_check(int(a.health) == before_a, "no target: a gun does not fire at anyone")
	GameState.weapon_inventory.erase("pistol_test")
	GameState.equipped_weapon_id = ""

	# Violence has witnesses, and the victim remembers.
	var personality = load("res://scripts/personality.gd")
	_check(GameState.npc_memory.get(a.npc_id, "") == "hurt", "the person you hit remembers it")
	b.fight_timer = 0.0
	b.flee_timer = 0.0
	b.activity_pose = ""
	a.take_melee_hit(5, player)
	var expected := str(personality.of(b.npc_id).witness)
	var did: bool = {"flee": b.flee_timer > 0.0, "report": b.flee_timer > 0.0, "intervene": b.fight_timer > 0.0, "watch": b.activity_pose == "text"}[expected]
	_check(did, "a bystander reacts as their temperament says (%s)" % expected)
