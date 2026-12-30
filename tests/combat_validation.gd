extends Node
## Weapons, blows, bullets, armed people, injuries and self-defence.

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
	print("INFINITY_CITY_COMBAT_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

var player: CharacterBody3D
var combat: Node

func _reset(person: CharacterBody3D, at: Vector3, weapon := "") -> void:
	person.process_mode = Node.PROCESS_MODE_INHERIT
	person.visible = true
	person.set_physics_process(false)
	person.global_position = at
	person.health = 100
	person.defeated = false
	person.fight_timer = 0.0
	person.flee_timer = 0.0
	person.down_timer = 0.0
	person.hit_reaction_timer = 0.0
	person.aggressor_until = 0
	person.assault_reported = false
	person.weapon_id = weapon
	_stay_free()

## Keep the police out of it until the test wants them.
func _stay_free() -> void:
	GameState.wanted_level = 0
	GameState.police_response_timer = 0.0
	if GameState.is_in_prison:
		GameState.release_from_prison()
	player.global_position = Vector3(0, 80.05, 0)

func _ready_to_strike() -> void:
	combat.cooldown = 0.0
	combat._combo_time = 0.0

func _run() -> void:
	if is_instance_valid(city.controls_help):
		city.controls_help._close()
	player = GameState.player
	combat = city.combat
	combat.mugging_enabled = false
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
	city.get_node("CitizenDirector").set_process(false)
	var people: Array = get_tree().get_nodes_in_group("talkable_npcs").filter(func(n): return str(n.npc_id).begins_with("citizen_"))
	var a: CharacterBody3D = people[0]
	var b: CharacterBody3D = people[1]
	await _frames(30)

	# Weapons and switching.
	GameState.weapon_inventory = {}
	GameState.equipped_weapon_id = ""
	GameState.ammo_loaded = {}
	GameState.ammo_reserve = {"pistol": 10, "rifle": 0}
	GameState.weapon_inventory = {"baseball_bat": 1, "basic_pistol": 1}
	var seen: Array = []
	for i in 3:
		combat.switch_weapon()
		seen.append(combat.weapon())
	_check(seen == ["baseball_bat", "basic_pistol", ""], "swap goes through fists and every weapon owned %s" % [seen])
	combat.switch_weapon()
	combat.switch_weapon()
	await _frames(3)
	var visual := player.get_node("HumanVisual")
	_check(visual.find_child("HeldWeapon", true, false) != null, "the chosen weapon is in the hand")

	# A blow lands when the arm arrives, not when the button is pressed.
	combat.switch_weapon()
	_check(combat.weapon() == "", "back to fists")
	_reset(a, Vector3(0, 80.0, -1.6))
	_reset(b, Vector3(30, 80.0, 30))
	await _frames(5)
	city.aimed_target = a
	_ready_to_strike()
	combat.strike(false)
	_check(a.health == 100, "no damage the instant a punch starts")
	await _frames(20)
	var punch: int = 100 - a.health
	_check(punch > 0, "the punch lands a moment later (%d)" % punch)
	_ready_to_strike()
	a.health = 100
	combat.strike(false)
	a.global_position = Vector3(0, 80.0, -6)
	await _frames(20)
	_check(a.health == 100, "a target who steps away is missed")
	a.global_position = Vector3(0, 80.0, -1.6)
	_ready_to_strike()
	a.health = 100
	a.fight_timer = 0.0
	a.flee_timer = 0.0
	combat.strike(true)
	await _frames(30)
	_check(100 - a.health > punch, "a kick hits harder than a punch (%d)" % (100 - a.health))
	a.health = 100
	a.fight_timer = 0.0
	var dealt: Array = []
	combat._combo = 0
	combat._combo_time = 0.0
	a.down_timer = 0.0
	for i in 3:
		combat.cooldown = 0.0
		var was: int = a.health
		a.fight_timer = 0.0
		a.flee_timer = 0.0
		combat.strike(false)
		await _frames(14)
		dealt.append(was - a.health)
	_check(dealt[2] > dealt[0], "the third quick punch is a heavier finisher %s" % [dealt])

	# Guns: ammunition, reloading, range and line of sight.
	GameState.equipped_weapon_id = "basic_pistol"
	_reset(a, Vector3(0, 80.0, -6))
	city.aimed_target = a
	combat.cooldown = 0.0
	combat.shoot()
	_check(a.health < 100 and combat.loaded("basic_pistol") == 7, "a shot hits and uses one round")
	a.health = 100
	a.defeated = false
	_reset(b, Vector3(0, 80.0, -3))
	await _frames(5)
	combat.cooldown = 0.0
	combat.shoot()
	_check(b.health == 100 and a.health == 100 and combat.loaded("basic_pistol") == 7, "no shot goes through a bystander")
	_reset(b, Vector3(30, 80.0, 30))
	var wall := StaticBody3D.new()
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(4, 4, 0.4)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	city.add_child(wall)
	wall.global_position = Vector3(0, 81.5, -3)
	await _frames(3)
	combat.cooldown = 0.0
	combat.shoot()
	_check(a.health == 100, "a wall stops the bullet")
	wall.queue_free()
	await _frames(3)
	a.global_position = Vector3(0, 80.0, -50)
	combat.cooldown = 0.0
	var rounds: int = combat.loaded("basic_pistol")
	combat.shoot()
	_check(combat.loaded("basic_pistol") == rounds, "nothing is fired out of range")
	GameState.ammo_loaded["basic_pistol"] = 0
	a.global_position = Vector3(0, 80.0, -6)
	combat.cooldown = 0.0
	combat.shoot()
	_check(combat.reload_left > 0.0 and a.health == 100, "an empty gun reloads instead of firing")
	await _frames(100)
	_check(combat.loaded("basic_pistol") == 8 and combat.reserve("basic_pistol") == 2, "reloading moves spare rounds into the gun")

	# Armed people: carrying is not attacking; some shoot back.
	var armed: Array = people.filter(func(n): return n.weapon_id != "")
	_check(armed.size() >= 8 and armed.size() <= 30, "a few residents carry guns (%d of %d)" % [armed.size(), people.size()])
	_check(armed.all(func(n): return n.fight_timer == 0.0), "carrying a gun does not make anyone hostile")
	var personality = load("res://scripts/personality.gd")
	var shooter: CharacterBody3D
	for person in people:
		if str(personality.of(person.npc_id).hit) == "fight":
			shooter = person
			break
	var runner: CharacterBody3D
	for person in people:
		if str(personality.of(person.npc_id).hit) == "flee":
			runner = person
			break
	_reset(a, Vector3(30, 80.0, -30))
	_reset(runner, Vector3(0, 80.0, -8), "basic_pistol")
	runner.take_bullet_hit(10, player)
	_check(runner.flee_timer > 0.0, "some armed people run away instead")
	_reset(runner, Vector3(-30, 80.0, -30))
	_reset(shooter, Vector3(0, 80.0, -8), "basic_pistol")
	shooter.arm("basic_pistol")
	GameState.health = 100
	GameState.equipped_weapon_id = ""
	shooter.set_physics_process(true)
	shooter.take_bullet_hit(10, player)
	_check(shooter.fight_timer > 0.0, "a confident armed person fights back")
	for i in 600:
		GameState.wanted_level = 0
		await get_tree().physics_frame
	_check(GameState.health < 100, "their bullets hurt (health %d)" % GameState.health)
	_check(shooter.rounds + shooter.spare_rounds < 16, "and use up their ammunition")
	shooter.arm("basic_pistol")
	shooter.rounds = 0
	shooter.spare_rounds = 0
	shooter.weapon_id = "basic_pistol"
	shooter.fight_timer = 10.0
	GameState.health = 100
	shooter.global_position = Vector3(0, 80.0, -8)
	_stay_free()
	await _frames(400)
	_check(shooter.global_position.distance_to(player.global_position) < 3.0 and GameState.health < 100, "out of ammunition, they come in with their fists")
	_reset(shooter, Vector3(-30, 80.0, 30))

	# Blocking and dodging.
	GameState.health = 100
	_check(combat.hurt_player(4, a, false) == 4, "an unguarded punch hurts")
	combat.blocking = true
	_check(combat.hurt_player(4, a, false) == 0, "a block stops a punch")
	combat.blocking = false
	combat.dodge()
	_check(combat.hurt_player(8, a, true) == 0, "a dodge avoids the hit")
	await _frames(60)

	# Self-defence against aggression, injuries and help.
	GameState.wanted_level = 0
	_reset(a, Vector3(0, 80.0, -1.6))
	player.global_position = Vector3(0, 80.05, 0)
	a.attack_player()
	a.take_melee_hit(25, player)
	_check(GameState.wanted_level == 0, "hitting back at an attacker is self-defence")
	_reset(a, Vector3(0, 80.0, -1.6))
	a.take_melee_hit(25, player)
	_check(GameState.wanted_level >= 1, "starting it is a crime")
	_reset(a, Vector3(0, 80.0, -1.6))
	a.set_physics_process(true)
	a.take_bullet_hit(100, player)
	await _frames(20)
	_check(is_instance_valid(a) and a.defeated and a.is_in_group("injured_npcs"), "the badly hurt stay down and are not deleted")
	city.aimed_target = null
	var ids: Array = city._available_interactions().map(func(x): return x.id)
	_check(ids.has("ambulance"), "you can call an ambulance")
	combat.call_ambulance(a)
	await _frames(480)
	_check(a.in_hospital and not a.visible, "paramedics take them to hospital")
	a.recover_from_hospital()
	_check(not a.defeated and a.health == 100 and a.is_in_group("talkable_npcs"), "and they recover later")
	GameState.wanted_level = 0
	GameState.weapon_inventory = {}
	GameState.equipped_weapon_id = ""
