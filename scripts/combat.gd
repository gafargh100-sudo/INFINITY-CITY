extends Node

# The player's side of a fight: what is in the hand, punches that land when the
# arm gets there, shots that go where there is a clear line, and taking hits.
# It also looks after the injured and the occasional mugger.

const ARSENAL = preload("res://scripts/arsenal.gd")
const PERSONALITY = preload("res://scripts/personality.gd")
const DODGE_SECONDS := 0.45

var city: Node3D
var cooldown := 0.0
var reload_left := 0.0
var blocking := false
var dodge_left := 0.0
var mugging_enabled := true
var _pending: Array = []
var _combo := 0
var _combo_time := 0.0
var _held: Node3D
var _held_key := ""
var _dodge_cooldown := 0.0
var _mug_check := 8.0
var _mug_after := 0
var _flash: ColorRect


func _ready() -> void:
	add_to_group("combat_director")
	for action in ["kick", "block", "dodge", "switch_weapon", "reload"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	for pair in [["kick", KEY_K], ["block", KEY_B], ["dodge", KEY_X], ["switch_weapon", KEY_Q], ["reload", KEY_R]]:
		var key := InputEventKey.new()
		key.physical_keycode = pair[1]
		InputMap.action_add_event(pair[0], key)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.8, 0.0, 0.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)


func _say(text: String) -> void:
	if is_instance_valid(city.combat_status_label):
		city.combat_status_label.text = text


## Nothing but hands in prison.
func weapon() -> String:
	var id := GameState.equipped_weapon_id
	if GameState.is_in_prison or int(GameState.weapon_inventory.get(id, 0)) <= 0:
		return ""
	return id


func loaded(id: String) -> int:
	if not GameState.ammo_loaded.has(id):
		GameState.ammo_loaded[id] = int(ARSENAL.stats(id).magazine)
	return int(GameState.ammo_loaded[id])


func reserve(id: String) -> int:
	return int(GameState.ammo_reserve.get(str(ARSENAL.stats(id).ammo), 0))


func weapon_text() -> String:
	var id := weapon()
	var stats := ARSENAL.stats(id)
	if stats.kind != "gun":
		return str(stats.name)
	return "%s  %d / %d%s" % [stats.name, loaded(id), reserve(id), "  RELOADING" if reload_left > 0.0 else ""]


## Fists, then everything owned, then round again.
func switch_weapon() -> void:
	if GameState.is_in_prison:
		return
	var ids: Array = [""]
	for id in GameState.WEAPON_CATALOG:
		if int(GameState.weapon_inventory.get(id, 0)) > 0:
			ids.append(id)
	GameState.equipped_weapon_id = ids[(ids.find(weapon()) + 1) % ids.size()]
	reload_left = 0.0
	cooldown = maxf(cooldown, 0.25)
	_say(weapon_text().to_upper())
	if is_instance_valid(GameState.player):
		GameState.player.call("set_combat_stance", "", null)
	GameState.hud_updated.emit()


func reload() -> void:
	var id := weapon()
	if not ARSENAL.is_gun(id) or reload_left > 0.0 or loaded(id) >= int(ARSENAL.stats(id).magazine):
		return
	if reserve(id) <= 0:
		_say("OUT OF AMMO  •  BUY ROUNDS AT THE ARMORY")
		return
	reload_left = float(ARSENAL.stats(id).reload)
	_say("RELOADING…")
	AudioManager.play_reload()


func _finish_reload() -> void:
	var id := weapon()
	if not ARSENAL.is_gun(id):
		return
	var stats := ARSENAL.stats(id)
	var moved := mini(int(stats.magazine) - loaded(id), reserve(id))
	GameState.ammo_loaded[id] = loaded(id) + moved
	GameState.ammo_reserve[str(stats.ammo)] = reserve(id) - moved
	_say(weapon_text().to_upper())


func primary() -> void:
	if ARSENAL.is_gun(weapon()):
		shoot()
	else:
		strike(false)


## A punch, swing or kick. The blow lands after the windup, if they are still there.
func strike(kick: bool) -> void:
	if cooldown > 0.0 or blocking or not is_instance_valid(GameState.player):
		return
	var id := weapon()
	var stats: Dictionary = ARSENAL.KICK if kick else ARSENAL.stats("" if ARSENAL.is_gun(id) else id)
	_combo = _combo + 1 if _combo_time > 0.0 and not kick else 1
	_combo_time = 1.1
	var finisher := _combo >= 3
	if finisher:
		_combo = 0
	cooldown = float(stats.cooldown) * (1.5 if finisher else 1.0)
	AudioManager.play_melee_swing()
	var target: Node3D = city.aimed_target if is_instance_valid(city.aimed_target) else city._find_melee_target()
	GameState.player.call("trigger_combat_attack", "kick" if kick else "melee", target)
	if not is_instance_valid(target):
		_say("MELEE  •  MOVE CLOSE TO A PERSON")
		return
	var power := int(stats.power) * (2 if finisher else 1)
	_pending.append({"wait": float(stats.windup), "target": target, "power": power, "reach": float(stats.reach), "heavy": kick or finisher or stats.kind == "melee"})


func _land(hit: Dictionary) -> void:
	var target: Node3D = hit.target if is_instance_valid(hit.target) else null
	var player := GameState.player
	if target == null or not is_instance_valid(player) or not target.has_method("take_melee_hit"):
		return
	var offset := target.global_position - player.global_position
	if Vector2(offset.x, offset.z).length() > float(hit.reach) or absf(offset.y) > 1.8:
		_say("MISSED  •  %s IS OUT OF REACH" % str(target.get("npc_name")).to_upper())
		return
	var power := int(hit.power)
	var blocked: bool = target.has_method("blocks_blow") and target.call("blocks_blow")
	if blocked:
		power = maxi(3, power / 4)
	target.call("take_melee_hit", power, player)
	AudioManager.play_melee_impact()
	if not blocked and bool(hit.heavy) and target.has_method("knock_down"):
		target.call("knock_down")
	_say("%s  •  %s  •  %d%% HEALTH" % ["BLOCKED" if blocked else "MELEE HIT", str(target.get("npc_name")).to_upper(), int(target.get("health"))])
	ARSENAL.flash(city, target.global_position + Vector3(0, 1.3, 0), Color(1.0, 0.7, 0.25), 0.13, 0.1)


func shoot() -> void:
	var id := weapon()
	if cooldown > 0.0 or reload_left > 0.0 or blocking or not ARSENAL.is_gun(id):
		return
	var stats := ARSENAL.stats(id)
	var target: Node3D = city.aimed_target
	var player := GameState.player
	if not is_instance_valid(target) or not target.has_method("take_bullet_hit"):
		_say("TAP A CHARACTER TO TARGET")
		return
	var distance := player.global_position.distance_to(target.global_position)
	if distance > float(stats.range):
		_say("OUT OF RANGE")
		return
	if loaded(id) <= 0:
		reload()
		return
	var blocker := ARSENAL.sight(player, target)
	if not blocker.is_empty() and blocker.collider.is_in_group("talkable_npcs"):
		# Never put a bullet through a bystander.
		_say("NO CLEAR SHOT  •  SOMEONE IS IN THE WAY")
		return
	cooldown = float(stats.cooldown)
	GameState.ammo_loaded[id] = loaded(id) - 1
	player.call("trigger_combat_attack", "shoot", target)
	AudioManager.play_gunshot()
	var forward := (target.global_position - player.global_position).normalized()
	var muzzle := player.global_position + Vector3(0, 1.35, 0) + forward * 0.6
	ARSENAL.flash(city, muzzle, Color(1.0, 0.85, 0.4), 0.1, 0.06)
	var chest := target.global_position + Vector3(0, 1.1, 0)
	var miss := clampf((distance - 8.0) / float(stats.range) * 0.8, 0.0, 0.55)
	if not blocker.is_empty():
		ARSENAL.tracer(city, muzzle, blocker.position)
		ARSENAL.flash(city, blocker.position, Color(0.8, 0.75, 0.65), 0.09, 0.15)
		_say("THE SHOT HITS COVER")
	elif randf() < miss:
		var wide := chest + Vector3(randf_range(-1.0, 1.0), randf_range(0.1, 0.8), randf_range(-1.0, 1.0))
		ARSENAL.tracer(city, muzzle, wide + forward * 4.0)
		_say("MISSED")
	else:
		ARSENAL.tracer(city, muzzle, chest)
		ARSENAL.flash(city, chest - forward * 0.25, Color(0.85, 0.1, 0.08), 0.1, 0.12)
		target.call("take_bullet_hit", int(stats.damage), player)
		_say("HIT  •  %s  •  %d%% health" % [str(target.get("npc_name")), int(target.get("health"))])
	_alert_to_gunfire(target)
	if loaded(id) <= 0:
		reload()


func _alert_to_gunfire(target: Node3D) -> void:
	for other in get_tree().get_nodes_in_group("talkable_npcs"):
		if other != target and other.has_method("witness_violence") and other.can_process() \
				and (other as Node3D).global_position.distance_to(target.global_position) < 25.0:
			other.call("witness_violence", target)


func dodge() -> void:
	var player := GameState.player
	if _dodge_cooldown > 0.0 or not is_instance_valid(player):
		return
	_dodge_cooldown = 1.0
	dodge_left = DODGE_SECONDS
	var visual := player.get_node_or_null("HumanVisual") as Node3D
	var facing := -(visual.global_transform.basis.z if visual != null else player.global_transform.basis.z)
	# Step back and to the side, away from whoever is in front.
	var side := facing.cross(Vector3.UP).normalized()
	player.call("dodge_step", (-facing + side).normalized() * 6.0, 0.22)
	_say("DODGE")


## Somebody hits or shoots the player. Returns the damage that got through.
func hurt_player(damage: int, attacker: Node3D, bullet: bool) -> int:
	var who := str(attacker.get("npc_name")) if is_instance_valid(attacker) else "Someone"
	if dodge_left > 0.0:
		_say("YOU DODGED %s" % who.to_upper())
		return 0
	if blocking and not bullet:
		damage = maxi(0, damage / 5)
		_say("BLOCKED")
		AudioManager.play_melee_swing()
		if damage == 0:
			return 0
	if bullet:
		GameState.apply_player_bullet_damage(damage)
	else:
		GameState.hurt_player(damage, who)
		AudioManager.play_melee_impact()
	var player := GameState.player
	if is_instance_valid(player):
		player.call("flinch")
	_flash.color.a = 0.45 if bullet else 0.25
	return damage


func _process(delta: float) -> void:
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 1.4)
	cooldown = maxf(0.0, cooldown - delta)
	_combo_time = maxf(0.0, _combo_time - delta)
	dodge_left = maxf(0.0, dodge_left - delta)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			reload_left = 0.0
			_finish_reload()
	for index in range(_pending.size() - 1, -1, -1):
		_pending[index].wait -= delta
		if _pending[index].wait <= 0.0:
			_land(_pending[index])
			_pending.remove_at(index)
	var controllable := not StoryCinematicDirector.is_playing() and not GameState.dialogue_active
	blocking = controllable and Input.is_action_pressed("block")
	if controllable:
		if Input.is_action_just_pressed("kick"):
			strike(true)
		if Input.is_action_just_pressed("dodge"):
			dodge()
		if Input.is_action_just_pressed("switch_weapon"):
			switch_weapon()
		if Input.is_action_just_pressed("reload"):
			reload()
	_show_weapon()
	_mug_check -= delta
	if _mug_check <= 0.0:
		_mug_check = 6.0
		_maybe_mugging()


func _show_weapon() -> void:
	var player := GameState.player
	if not is_instance_valid(player):
		return
	var visual := player.get_node_or_null("HumanVisual") as Node3D
	if visual == null:
		return
	var id := weapon()
	var key := "%s:%d" % [id, visual.get_child_count() + (visual.get_child(0).get_instance_id() if visual.get_child_count() > 0 else 0)]
	if key == _held_key:
		return
	if is_instance_valid(_held):
		_held.queue_free()
	_held = ARSENAL.put_in_hand(visual, id)
	_held_key = "%s:%d" % [id, visual.get_child_count() + (visual.get_child(0).get_instance_id() if visual.get_child_count() > 0 else 0)]
	if is_instance_valid(player) and player.get("body_animator") != null:
		player.body_animator.set("blocking", false)


## Is anyone trying to hurt the player right now?
func in_danger() -> bool:
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if float(npc.get("fight_timer")) > 0.0 and npc.can_process() \
				and (npc as Node3D).global_position.distance_to(GameState.player.global_position) < 30.0:
			return true
	return false


## Late at night a troublemaker may try their luck. Hitting back is self-defence.
func _maybe_mugging() -> void:
	var hour := GameState.game_hour
	if not mugging_enabled or (hour < 22 and hour >= 5) or Time.get_ticks_msec() < _mug_after:
		return
	var player := GameState.player
	if not is_instance_valid(player) or GameState.is_in_prison or GameState.dialogue_active or GameState.story_flags.get("intro_seen", false) == false:
		return
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if not str(npc.npc_id).begins_with("citizen_") or not npc.can_process() or not npc.visible:
			continue
		var distance: float = npc.global_position.distance_to(player.global_position)
		if distance > 3.0 and distance < 14.0 and PERSONALITY.type_of(npc.npc_id) == "troublemaker" and randf() < 0.3:
			_mug_after = Time.get_ticks_msec() + 240000
			npc.attack_player()
			GameState.set_notice("%s: Drop your money! (They started it: you may defend yourself.)" % npc.npc_name)
			return


## A knocked-down person waits for help, goes to hospital and comes back later.
func care_for(npc: Node3D) -> void:
	get_tree().create_timer(40.0, false).timeout.connect(_take_to_hospital.bind(npc.get_instance_id()))


func call_ambulance(npc: Node3D) -> void:
	npc.set("ambulance_called", true)
	GameState.set_notice("Ambulance called for %s. They are a few seconds away." % npc.npc_name)
	get_tree().create_timer(7.0, false).timeout.connect(_take_to_hospital.bind(npc.get_instance_id()))


func _take_to_hospital(id: int) -> void:
	var npc := instance_from_id(id) as Node3D
	if npc == null or not npc.get("defeated") or npc.get("in_hospital"):
		return
	npc.call("leave_for_hospital")
	GameState.set_notice("Paramedics have taken %s to Old Town Hospital." % npc.npc_name)
	get_tree().create_timer(120.0, false).timeout.connect(_discharge.bind(id))


func _discharge(id: int) -> void:
	var npc := instance_from_id(id) as Node3D
	if npc != null:
		npc.call("recover_from_hospital")
