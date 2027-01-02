extends CharacterBody3D

const WARDROBE_SCRIPT = preload("res://scripts/character_wardrobe.gd")
const HUMANOID_ANIMATION = preload("res://scripts/humanoid_animation.gd")
const CITY_LIFE_DIRECTOR = preload("res://scripts/city_life_director.gd")
const CONVERSATION_PERFORMANCE = preload("res://scripts/conversation_performance.gd")
const BODY_ANIMATOR = preload("res://scripts/body_animator.gd")

@export var npc_id: String = "stranger"
@export var npc_name: String = "Stranger"
@export var character_asset_id: String = "casual-woman"
@export var wander_radius: float = 7.0
@export var wander_speed: float = 1.15
@export var is_attendant: bool = false
@export var attendant_role: String = ""
@export var is_inmate: bool = false
var is_citizen: bool = false
var citizen_job: String = ""
var is_guard: bool = false
const PERSONALITY = preload("res://scripts/personality.gd")
const WITNESS_RADIUS := 12.0
const ARSENAL = preload("res://scripts/arsenal.gd")

var aggressor_until := 0
var weapon_id := ""
var rounds := 0
var spare_rounds := 0
var reload_timer := 0.0
var shoot_timer := 1.0
var cover_spot := Vector3.INF
var down_timer := 0.0
var ambulance_called := false
var in_hospital := false
var _held: Node3D
var _blow_timer := 0.0

var home_position: Vector3
var destination: Vector3
var wait_time: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var rng := RandomNumberGenerator.new()
var animation_player: AnimationPlayer
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var hit_animation := ""
var death_animation := ""
var character_model: Node3D
var character_rest_rotation := Vector3.ZERO
var hit_reaction_timer: float = 0.0
var death_reaction_timer: float = 0.0
var knockback_velocity := Vector3.ZERO
var navigation_agent: NavigationAgent3D
var navigation_ready: bool = false
var target_refresh_timer: float = 0.0
var last_requested_target: Vector3 = Vector3(INF, INF, INF)
var avoidance_velocity: Vector3 = Vector3.ZERO
var avoidance_velocity_ready: bool = false
var max_health: int = 100
var health: int = 100
var defeated: bool = false
var is_companion: bool = false
var is_meeting: bool = false
var meeting_target: Vector3 = Vector3.ZERO
var meeting_entrance: Vector3 = Vector3.ZERO
var meeting_inside: bool = false
var meeting_elapsed: float = 0.0
var hit_damage_received: int = 25
var assault_reported: bool = false
var crime_event_timer: float = 120.0
var building_visit_active: bool = false
var building_visit_inside: bool = false
var building_visit_exit: Vector3 = Vector3.ZERO
var building_visit_interior: Vector3 = Vector3.ZERO
var building_visit_timer: float = 0.0
var life_profile: Dictionary = {}
var life_enabled: bool = false
var life_last_hour: int = -1
var life_activity: String = "idle"
var life_target: Vector3 = Vector3.ZERO
var life_arrived: bool = false
var life_activity_label: Label3D
@export var max_visible_distance: float = 72.0
var model_load_attempted: bool = false
var loaded_character_asset_id: String = ""
var conversation_emotion: String = "neutral"
var conversation_gesture: String = "talking"
var dialogue_performance_active: bool = false
var story_performance_active: bool = false
var story_cinematic_hold: bool = false
var body_animator: Node
var activity_pose: String = ""
var activity_timer: float = 0.0
var greet_timer: float = 0.0
var greet_cooldown: float = 0.0
var fight_timer: float = 0.0
var flee_timer: float = 0.0
var punch_cooldown: float = 0.8
## The furniture this person is on, and the seat they are walking over to.
var rest_spot: Node3D
var _seat_target: Node3D
var _seek_time := 0.0
var _model_home := Vector3.ZERO
var _resting_model: Node3D

func _process(delta: float) -> void:
	var active_speaker := GameState.dialogue_active and GameState.dialogue_npc_id == npc_id
	var use_performance := active_speaker or story_performance_active
	if is_instance_valid(character_model) and (use_performance or dialogue_performance_active):
		CONVERSATION_PERFORMANCE.apply(character_model, conversation_emotion if use_performance else "neutral", conversation_gesture if use_performance else "neutral", delta)
	dialogue_performance_active = active_speaker

func set_conversation_performance(emotion: String, gesture: String) -> void:
	conversation_emotion = emotion
	conversation_gesture = gesture

func set_story_cinematic_hold(active: bool) -> void:
	story_cinematic_hold = active
	if active:
		velocity = Vector3.ZERO

func set_story_performance_active(active: bool) -> void:
	story_performance_active = active
	if not active and is_instance_valid(character_model):
		CONVERSATION_PERFORMANCE.apply(character_model, "neutral", "neutral", 0.15)

func set_story_look_target(target: Vector3) -> void:
	if not is_instance_valid(character_model):
		return
	var direction := target - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		character_model.rotation.y = atan2(-direction.x, -direction.z)

func _ready() -> void:
	add_to_group("talkable_npcs")
	# Standing on someone must never carry either of them away.
	platform_floor_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	home_position = global_position
	destination = home_position
	rng.randomize()
	# About one resident in eight carries a pistol. Carrying is not attacking.
	if npc_id.begins_with("citizen_") and absi((npc_id + ":armed").hash()) % 8 == 0:
		arm("basic_pistol")
	wait_time = rng.randf_range(0.5, 3.0)
	crime_event_timer = rng.randf_range(100.0, 180.0)
	navigation_agent = NavigationAgent3D.new()
	navigation_agent.name = "NavigationAgent3D"
	navigation_agent.radius = 0.38
	navigation_agent.height = 1.75
	# The baked mesh sits about 0.4 m above the walking surface. Without this
	# correction an agent never "reaches" its first waypoint and stands still.
	navigation_agent.path_height_offset = 0.4
	navigation_agent.path_desired_distance = 0.65
	navigation_agent.target_desired_distance = 0.75
	navigation_agent.avoidance_enabled = true
	navigation_agent.max_speed = 5.0
	navigation_agent.neighbor_distance = 3.0
	navigation_agent.max_neighbors = 6
	navigation_agent.velocity_computed.connect(_on_velocity_computed)
	add_child(navigation_agent)
	_find_animations(self)
	# The model is not loaded here: it arrives when the player comes near.
	CharacterAssets.asset_ready.connect(_on_character_asset_ready)

func set_navigation_ready() -> void:
	if navigation_ready or not is_instance_valid(navigation_agent):
		return
	navigation_ready = true
	if is_meeting:
		_set_navigation_target(meeting_entrance if not meeting_inside else meeting_target)
	elif life_enabled:
		_update_life_schedule(true)
	else:
		_choose_wander_destination()

func _on_velocity_computed(safe_velocity: Vector3) -> void:
	avoidance_velocity = safe_velocity
	avoidance_velocity_ready = true

func _on_character_asset_ready(asset_id: String) -> void:
	if asset_id == character_asset_id and _player_near():
		_load_character_model()
	elif asset_id == character_asset_id:
		model_load_attempted = false

func _player_near() -> bool:
	return is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) <= max_visible_distance


# Only a few people dress in any one frame, so walking into a crowd stays smooth.
static var _load_frame := -1
static var _loads_this_frame := 0


func _may_load_now() -> bool:
	var frame := Engine.get_physics_frames()
	if frame != _load_frame:
		_load_frame = frame
		_loads_this_frame = 0
	if _loads_this_frame >= 2:
		return false
	_loads_this_frame += 1
	return true


func _load_character_model() -> void:
	model_load_attempted = true
	CharacterAssets.request_character_model(character_asset_id)
	var existing_character := get_node_or_null("HumanCharacter")
	if is_instance_valid(existing_character) and loaded_character_asset_id == character_asset_id and not CharacterAssets.has_character(character_asset_id):
		return
	var character: Node3D = CharacterAssets.get_character_model(character_asset_id)
	if character == null:
		if is_instance_valid(existing_character):
			return
		var fallback_id := "young_black_man" if character_asset_id in ["casual-man", "business-man", "construction-worker", "soldier", "man-hoodie", "man-shorts-cap", "man-flannel-shirt", "older-man-cardigan", "man-with-backpack", "man-polo-shirt"] else "young_black_woman"
		var fallback := "res://assets/characters/" + character_asset_id + ".glb"
		if not ResourceLoader.exists(fallback):
			fallback = "res://assets/characters/" + fallback_id + ".glb"
		if ResourceLoader.exists(fallback):
			var packed := load(fallback) as PackedScene
			if packed != null:
				character = packed.instantiate()
	if character == null:
		# Still downloading, or no connection: a plain figure stands in, so
		# nobody is an empty name tag. The real model replaces it on arrival.
		character = LightFigure.make(character_asset_id)
	if is_instance_valid(existing_character):
		existing_character.queue_free()
	loaded_character_asset_id = character_asset_id
	character.name = "HumanCharacter"
	character_model = character
	character.scale = Vector3.ONE * 0.94
	character.rotation.y = PI
	_apply_character_material_quality(character)
	WARDROBE_SCRIPT.apply(character, npc_id, character_asset_id)
	add_child(character)
	_find_animations(character)
	character_rest_rotation = character.rotation
	body_animator = BODY_ANIMATOR.attach(character)

func _set_character_model_visible(root: Node, visibility_state: bool) -> void:
	if root is VisualInstance3D:
		var visual := root as VisualInstance3D
		visual.visible = visibility_state
	for child in root.get_children():
		_set_character_model_visible(child, visibility_state)

func _find_animations(node: Node) -> void:
	if node is AnimationPlayer:
		animation_player = node
		for animation_name in animation_player.get_animation_list():
			var lower := str(animation_name).to_lower()
			if idle_animation == "" and (lower.contains("idle") or lower.contains("stand")):
				idle_animation = str(animation_name)
			if walk_animation == "" and lower.contains("walk"):
				walk_animation = str(animation_name)
			if run_animation == "" and (lower.contains("run") or lower.contains("jog")):
				run_animation = str(animation_name)
			if hit_animation == "" and (lower.contains("hit") or lower.contains("hurt") or lower.contains("stagger") or lower.contains("react")):
				hit_animation = str(animation_name)
			if death_animation == "" and (lower.contains("death") or lower.contains("die") or lower.contains("fall")):
				death_animation = str(animation_name)
	for child in node.get_children():
		_find_animations(child)

func take_bullet_hit(damage: int = 25, attacker: Node3D = null) -> void:
	if defeated:
		return
	_apply_damage(hit_damage_received if npc_id == "brad" else damage, false, attacker)


func take_vehicle_hit(vehicle_speed: float, attacker: Node3D = null) -> void:
	if defeated or vehicle_speed < 2.5:
		return
	var impact_damage := 8
	if vehicle_speed >= 7.0:
		impact_damage = 18
	if vehicle_speed >= 13.0:
		impact_damage = 35
	_apply_damage(impact_damage, false, attacker, clampf(vehicle_speed * 0.48, 2.5, 8.5))


func take_melee_hit(bullet_damage: int = 25, attacker: Node3D = null) -> void:
	if defeated:
		return
	# One unarmed strike deals exactly one third of the equivalent bullet hit.
	var equivalent_bullet_damage := hit_damage_received if npc_id == "brad" else bullet_damage
	var melee_damage := maxi(1, roundi(float(equivalent_bullet_damage) / 3.0))
	_apply_damage(melee_damage, true, attacker)


func _apply_damage(damage: int, melee: bool, attacker: Node3D = null, impact_force: float = -1.0) -> void:
	health = maxi(0, health - damage)
	hit_reaction_timer = 0.38 if melee else 0.30
	var away := -global_transform.basis.z
	if is_instance_valid(attacker):
		away = global_position - attacker.global_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -global_transform.basis.z
	var force := impact_force if impact_force >= 0.0 else (4.2 if melee else 2.1)
	knockback_velocity = away.normalized() * force
	if is_instance_valid(navigation_agent):
		navigation_agent.velocity = Vector3.ZERO
	if is_instance_valid(animation_player) and hit_animation != "":
		animation_player.play(hit_animation, 0.06)
	GameState.set_notice("%s %s. Health: %d%%" % [npc_name, "struck" if melee else "hit", health])
	if is_instance_valid(body_animator):
		body_animator.call("flinch")
	var by_player := is_instance_valid(attacker) and attacker == GameState.player
	var innocent := not is_aggressor()
	if by_player and innocent and not is_inmate and not is_guard:
		GameState.npc_memory[npc_id] = "hurt"
		Feelings.feel(npc_id, "hit")
		_alert_witnesses()
	if by_player and not is_attendant and not is_companion and not is_meeting and health > 0:
		# Their temperament decides; the badly hurt always run.
		var reaction := str(PERSONALITY.of(npc_id).hit)
		if health > 30 and (is_inmate or reaction == "fight" or not innocent):
			fight_timer = 14.0
			flee_timer = 0.0
		else:
			fight_timer = 0.0
			flee_timer = 7.0
	if by_player and innocent and not assault_reported:
		assault_reported = true
		GameState.report_crime("%s against %s" % ["assault" if melee else "a shooting", npc_name])
	if health <= 0:
		defeated = true
		death_reaction_timer = 1.8
		hit_reaction_timer = 0.0
		GameState.set_notice("%s has been knocked down." % npc_name)
		if innocent and by_player and not assault_reported:
			GameState.report_crime("serious assault against %s" % npc_name)
		fight_timer = 0.0
		flee_timer = 0.0
		_put_away()
		remove_from_group("talkable_npcs")
		add_to_group("injured_npcs")
		get_tree().call_group("combat_director", "care_for", self)
		if is_instance_valid(animation_player) and death_animation != "":
			animation_player.play(death_animation, 0.08)


func arm(id: String) -> void:
	weapon_id = id
	rounds = int(ARSENAL.stats(id).magazine)
	spare_rounds = rounds

func _put_away() -> void:
	cover_spot = Vector3.INF
	if is_instance_valid(_held):
		_held.queue_free()
		_held = null

## They swing or draw first: hitting back is self-defence.
func attack_player() -> void:
	aggressor_until = Time.get_ticks_msec() + 30000
	fight_timer = 12.0
	flee_timer = 0.0

func is_aggressor() -> bool:
	return Time.get_ticks_msec() < aggressor_until

## Someone already squaring up sometimes gets a guard up in time.
func blocks_blow() -> bool:
	return fight_timer > 0.0 and weapon_id == "" and down_timer <= 0.0 and rng.randf() < 0.2

## A heavy blow can put a person on the floor for a moment.
func knock_down() -> void:
	if not defeated and health <= 60:
		down_timer = 1.8
		_blow_timer = 0.0

func _lie_down(delta: float) -> void:
	down_timer -= delta
	_stop_and_slide(delta)
	_play_animation(false)
	if is_instance_valid(character_model):
		var fallen := down_timer > 0.5
		character_model.rotation.x = lerpf(character_model.rotation.x, character_rest_rotation.x - (1.45 if fallen else 0.0), minf(1.0, delta * 8.0))

func _walk(direction: Vector3, speed: float) -> void:
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()
	_play_animation(true)

func _find_cover() -> Vector3:
	var player := GameState.player as Node3D
	var space := get_world_3d().direct_space_state
	var best := Vector3.INF
	for step in 16:
		var angle := TAU * step / 16.0
		for reach in [3.0, 6.0]:
			var point: Vector3 = global_position + Vector3(cos(angle), 0.0, sin(angle)) * float(reach)
			# It has to be reachable in a straight line and hidden from the shooter.
			var path := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.9, 0), point + Vector3(0, 0.9, 0), 0xffffffff & ~BuildingBlocks.LAYER, [get_rid()])
			var view := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 1.3, 0), point + Vector3(0, 1.1, 0), 0xffffffff & ~BuildingBlocks.LAYER, [get_rid()])
			var hidden := space.intersect_ray(view)
			if space.intersect_ray(path).is_empty() and not hidden.is_empty() and hidden.collider != player:
				if not best.is_finite() or global_position.distance_to(point) < global_position.distance_to(best):
					best = point
	return best

func _gunfight(delta: float, offset: Vector3, distance: float) -> void:
	if distance > 35.0 or GameState.hospital_recovery_timer > 0.0 or GameState.is_in_prison:
		fight_timer = 0.0
		_put_away()
		return
	# The fight goes on while the two can still reach each other.
	if distance < 25.0:
		fight_timer = maxf(fight_timer, 4.0)
	if not is_instance_valid(_held):
		_held = ARSENAL.put_in_hand(character_model if is_instance_valid(character_model) else self, weapon_id)
		GameState.set_notice("%s has drawn a gun!" % npc_name)
	var player := GameState.player as Node3D
	var toward := offset.normalized()
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			var moved := mini(int(ARSENAL.stats(weapon_id).magazine) - rounds, spare_rounds)
			rounds += moved
			spare_rounds -= moved
	elif rounds <= 0 and spare_rounds > 0:
		reload_timer = 2.0
		cover_spot = _find_cover()
	if health < 45 and not cover_spot.is_finite() and reload_timer <= 0.0 and rng.randf() < delta:
		cover_spot = _find_cover()
	if cover_spot.is_finite():
		var to_cover := cover_spot - global_position
		to_cover.y = 0.0
		if to_cover.length() > 0.5:
			_walk(to_cover.normalized(), 3.2)
			return
		if reload_timer <= 0.0 and rounds > 0:
			cover_spot = Vector3.INF
		_stop_and_slide(delta)
		_play_animation(false)
		return
	_face_position(player.global_position, delta)
	var blocker := ARSENAL.sight(self, player)
	if not blocker.is_empty() and reload_timer <= 0.0:
		# No clear line: step round rather than shoot through things or people.
		_walk((toward + toward.cross(Vector3.UP)).normalized(), 2.4)
		return
	if distance < 5.0:
		_walk(-toward, 2.0)
	elif distance > 18.0:
		_walk(toward, 2.6)
	else:
		_stop_and_slide(delta)
		_play_animation(false)
	shoot_timer -= delta
	if shoot_timer > 0.0 or reload_timer > 0.0 or rounds <= 0 or not blocker.is_empty():
		return
	shoot_timer = rng.randf_range(1.0, 1.7)
	rounds -= 1
	if rounds + spare_rounds <= 0:
		GameState.set_notice("%s is out of ammunition." % npc_name)
		if str(PERSONALITY.of(npc_id).hit) != "fight":
			fight_timer = 0.0
			flee_timer = 8.0
	var muzzle := global_position + Vector3(0, 1.3, 0) + toward * 0.55
	var chest := player.global_position + Vector3(0, 1.1, 0)
	ARSENAL.flash(get_parent(), muzzle, Color(1.0, 0.85, 0.4), 0.1, 0.06)
	AudioManager.play_gunshot()
	if rng.randf() < clampf(0.75 - distance * 0.02, 0.25, 0.7):
		ARSENAL.tracer(get_parent(), muzzle, chest)
		get_tree().call_group("combat_director", "hurt_player", 8, self, true)
	else:
		ARSENAL.tracer(get_parent(), muzzle, chest + toward * 4.0 + Vector3(rng.randf_range(-1.0, 1.0), 0.4, rng.randf_range(-1.0, 1.0)))

func leave_for_hospital() -> void:
	in_hospital = true
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED

func recover_from_hospital() -> void:
	in_hospital = false
	defeated = false
	ambulance_called = false
	assault_reported = false
	health = max_health
	down_timer = 0.0
	remove_from_group("injured_npcs")
	add_to_group("talkable_npcs")
	if is_instance_valid(character_model):
		character_model.rotation = character_rest_rotation
	if weapon_id != "":
		arm(weapon_id)
	global_position = home_position
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT

# People who see it happen react in their own way.
func _alert_witnesses() -> void:
	for other in get_tree().get_nodes_in_group("talkable_npcs"):
		if other != self and other.has_method("witness_violence") and other.can_process() \
				and (other as Node3D).global_position.distance_to(global_position) < WITNESS_RADIUS:
			other.call("witness_violence", self)

func witness_violence(victim: Node3D) -> void:
	if defeated or is_inmate or is_guard or is_attendant or is_companion or is_meeting or fight_timer > 0.0 or flee_timer > 0.0:
		return
	Feelings.feel(npc_id, "saw_violence", str(victim.get("npc_name")))
	match str(PERSONALITY.of(npc_id).witness):
		"flee":
			flee_timer = 6.0
		"report":
			flee_timer = 3.0
			# One call is enough to bring the police.
			if GameState.wanted_level == 0:
				GameState.report_crime("assault seen by %s" % npc_name)
			GameState.set_notice("%s is calling the police." % npc_name)
		"intervene":
			fight_timer = 8.0
			GameState.set_notice("%s: Hey! Leave %s alone!" % [npc_name, victim.get("npc_name")])
		_:
			greet_timer = 0.0
			activity_timer = 5.0
			activity_pose = "text" # Stands and films it.
			_face_position(victim.global_position, 1.0)

func _update_hit_reaction(delta: float) -> void:
	if is_instance_valid(character_model):
		var intensity := clampf(hit_reaction_timer / 0.38, 0.0, 1.0)
		character_model.rotation.x = lerpf(character_model.rotation.x, character_rest_rotation.x - 0.20 * intensity, minf(1.0, delta * 12.0))
		character_model.rotation.z = lerpf(character_model.rotation.z, character_rest_rotation.z + clampf(knockback_velocity.x * 0.035, -0.18, 0.18) * intensity, minf(1.0, delta * 12.0))


func _restore_hit_pose(delta: float) -> void:
	if is_instance_valid(character_model):
		character_model.rotation = character_model.rotation.lerp(character_rest_rotation, minf(1.0, delta * 8.0))

## Keeps their distance: badly frightened, or let down and no longer a friend.
func should_avoid_player_after_broken_promise() -> bool:
	if int(Feelings.of(npc_id).fear) >= 60:
		return true
	var promise: Dictionary = GameState.npc_promises.get(npc_id, {})
	return str(promise.get("status", "")) == "broken" and int(GameState.relationships.get(npc_id, 0)) <= 0


var _passing_through := false

## Two bodies in the same spot would otherwise shove each other skyward, so
## let them pass and step the resident out to the side.
func _untangle(delta: float) -> void:
	if not is_instance_valid(GameState.player):
		return
	var player: PhysicsBody3D = GameState.player
	var gap := global_position - player.global_position
	var flat := Vector2(gap.x, gap.z)
	var overlapping := flat.length() < (0.75 if _passing_through else 0.5) and absf(gap.y) < 1.9
	if overlapping != _passing_through:
		_passing_through = overlapping
		if overlapping:
			add_collision_exception_with(player)
			player.add_collision_exception_with(self)
		else:
			remove_collision_exception_with(player)
			player.remove_collision_exception_with(self)
	if overlapping:
		var aside := Vector3(flat.x, 0.0, flat.y).normalized() if flat.length() > 0.05 else Vector3.RIGHT
		global_position += aside * 1.6 * delta

# Here rather than in _behave, which prisoners and walking citizens replace.
func _dress_when_near() -> void:
	if not is_instance_valid(GameState.player):
		return
	var near := _player_near()
	if is_instance_valid(character_model):
		_set_character_model_visible(character_model, near)
	if near and not model_load_attempted and _may_load_now():
		_load_character_model()


func _physics_process(delta: float) -> void:
	_untangle(delta)
	_dress_when_near()
	if not _walk_to_seat(delta):
		_behave(delta)
	_update_pose(delta)


func _behave(delta: float) -> void:
	if story_cinematic_hold:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		_play_animation(false)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	if defeated:
		death_reaction_timer = maxf(0.0, death_reaction_timer - delta)
		velocity.x = move_toward(velocity.x, 0.0, 1.2 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 1.2 * delta)
		if is_on_floor():
			velocity.y = 0.0
		if is_instance_valid(character_model):
			character_model.rotation.z = move_toward(character_model.rotation.z, character_rest_rotation.z + 1.15, delta * 1.8)
			character_model.rotation.x = move_toward(character_model.rotation.x, character_rest_rotation.x - 0.32, delta * 1.4)
		move_and_slide()
		return

	if hit_reaction_timer > 0.0:
		hit_reaction_timer = maxf(0.0, hit_reaction_timer - delta)
		velocity.x = knockback_velocity.x
		velocity.z = knockback_velocity.z
		knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, 8.5 * delta)
		move_and_slide()
		_update_hit_reaction(delta)
		if hit_reaction_timer <= 0.0:
			_restore_hit_pose(delta)
			_play_animation(false)
		return
	else:
		_restore_hit_pose(delta)

	if GameState.dialogue_active and GameState.dialogue_npc_id == npc_id:
		_stop_and_slide(delta)
		if is_instance_valid(GameState.player):
			_face_position(GameState.player.global_position, delta)
		_play_animation(false)
		return

	if down_timer > 0.0:
		_lie_down(delta)
		return

	if fight_timer > 0.0 or flee_timer > 0.0:
		_behave_in_fight(delta)
		return
	_put_away()

	crime_event_timer -= delta
	if crime_event_timer <= 0.0 and not GameState.is_in_prison and not is_attendant and not is_inmate and not is_citizen:
		crime_event_timer = rng.randf_range(150.0, 260.0)
		if rng.randf() < 0.035:
			add_to_group("npc_wanted")
			GameState.set_notice("%s has been reported for a minor offence. Police are searching the area." % npc_name)

	if not navigation_ready or not is_instance_valid(navigation_agent):
		_stop_and_slide(delta)
		_play_animation(false)
		return

	# The agent must advance its internal path state once on every physics frame,
	# including frames where this pedestrian is waiting or facing the player.
	var next_path_position := navigation_agent.get_next_path_position()
	target_refresh_timer = maxf(0.0, target_refresh_timer - delta)
	if is_attendant:
		_stop_and_slide(delta)
		if is_instance_valid(GameState.player):
			_face_position(GameState.player.global_position, delta)
		_play_animation(false)
		return

	if building_visit_active:
		if not building_visit_inside:
			if navigation_agent.is_navigation_finished():
				_stop_and_slide(delta)
				if navigation_agent.is_target_reachable() and global_position.distance_to(building_visit_exit) <= 2.0:
					global_position = building_visit_interior
					velocity = Vector3.ZERO
					building_visit_inside = true
					building_visit_timer = 10.0
					_play_animation(false)
				return
			_follow_navigation_path(2.2, delta, next_path_position)
			return
		building_visit_timer -= delta
		_stop_and_slide(delta)
		_play_animation(false)
		if building_visit_timer <= 0.0:
			global_position = building_visit_exit
			velocity = Vector3.ZERO
			building_visit_active = false
			building_visit_inside = false
			_choose_wander_destination()
		return

	if is_meeting:
		# Never leave the player waiting on a blocked route.
		meeting_elapsed += delta
		if meeting_elapsed > 60.0:
			global_position = meeting_target
			velocity = Vector3.ZERO
			meeting_inside = true
			is_meeting = false
			GameState.brad_arrived_at_meeting()
			return
		if navigation_agent.is_navigation_finished():
			_stop_and_slide(delta)
			_play_animation(false)
			if navigation_agent.is_target_reachable() and global_position.distance_to(destination) <= 2.2:
				if not meeting_inside:
					# Brad reaches the real street entrance first, then enters the
					# agreed venue instead of stopping against its exterior wall.
					global_position = meeting_target
					velocity = Vector3.ZERO
					meeting_inside = true
				is_meeting = false
				GameState.brad_arrived_at_meeting()
			elif target_refresh_timer <= 0.0:
				_set_navigation_target(meeting_entrance if not meeting_inside else meeting_target)
				target_refresh_timer = 1.0
			return
		if target_refresh_timer <= 0.0 and not navigation_agent.is_target_reachable():
			_set_navigation_target(meeting_entrance if not meeting_inside else meeting_target)
			target_refresh_timer = 1.0
		_follow_navigation_path(5.0, delta, next_path_position)
		return

	# Brad stays at the agreed spot until the player has met him.
	if npc_id == "brad" and GameState.brad_meeting_arrived:
		_stop_and_slide(delta)
		if is_instance_valid(GameState.player):
			_face_position(GameState.player.global_position, delta)
		_play_animation(false)
		return

	# A resident who remembers a broken promise keeps their distance until the
	# player approaches carefully. They remain reachable for an apology or repair.
	if is_instance_valid(GameState.player) and not is_companion and not is_meeting and should_avoid_player_after_broken_promise():
		var distance_to_player := global_position.distance_to(GameState.player.global_position)
		if distance_to_player > 2.3 and navigation_ready:
			if target_refresh_timer <= 0.0:
				var away_direction := global_position - GameState.player.global_position
				away_direction.y = 0.0
				if away_direction.length_squared() < 0.01:
					away_direction = Vector3.RIGHT
				_set_navigation_target(global_position + away_direction.normalized() * 6.0)
				target_refresh_timer = 1.1
			next_path_position = navigation_agent.get_next_path_position()
			_follow_navigation_path(2.6, delta, next_path_position)
			return
		if distance_to_player <= 2.3:
			_stop_and_slide(delta)
			_face_position(GameState.player.global_position, delta)
			_play_animation(false)
			return

	# Friends recognise the player and pause their routine for a brief greeting.
	# Companions are excluded so an invited friend continues following instead.
	if is_instance_valid(GameState.player) and not is_companion and not is_meeting and int(GameState.relationships.get(npc_id, 0)) >= 3:
		if global_position.distance_to(GameState.player.global_position) <= 4.6:
			_stop_and_slide(delta)
			_face_position(GameState.player.global_position, delta)
			_play_animation(false)
			return

	if life_enabled and not is_companion:
		_update_life_schedule(false)
		if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 3.0:
			_stop_and_slide(delta)
			_face_position(GameState.player.global_position, delta)
			_play_animation(false)
			return
		if life_arrived:
			_stop_and_slide(delta)
			_play_animation(false)
			return
		if navigation_agent.is_navigation_finished():
			if global_position.distance_to(life_target) <= 2.5:
				life_arrived = true
				_stop_and_slide(delta)
				_play_animation(false)
				return
			_set_navigation_target(life_target)
			next_path_position = navigation_agent.get_next_path_position()
		_follow_navigation_path(wander_speed * 1.25, delta, next_path_position)
		return

	if is_companion and is_instance_valid(GameState.player):
		var follow_offset := GameState.player.global_position - global_position
		follow_offset.y = 0.0
		if follow_offset.length() > 3.0:
			if target_refresh_timer <= 0.0 or last_requested_target.distance_to(GameState.player.global_position) > 2.5:
				_set_navigation_target(GameState.player.global_position)
				target_refresh_timer = 0.8
			_follow_navigation_path(4.2, delta, next_path_position)
		else:
			_stop_and_slide(delta)
			_face_position(GameState.player.global_position, delta)
			_play_animation(false)
		return

	var notice_radius := 3.0
	if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < notice_radius:
		_stop_and_slide(delta)
		_face_position(GameState.player.global_position, delta)
		_play_animation(false)
		return

	if wait_time > 0.0:
		wait_time -= delta
		_stop_and_slide(delta)
		_play_animation(false)
		return

	if navigation_agent.is_navigation_finished():
		_stop_and_slide(delta)
		_play_animation(false)
		_choose_wander_destination()
		# Stay long enough to actually do something before moving on.
		wait_time = rng.randf_range(5.0, 13.0)
		activity_timer = 0.0
		return

	_follow_navigation_path(wander_speed * float(PERSONALITY.of(npc_id).walk), delta, next_path_position)

func set_meeting_route(entrance: Vector3, final_target: Vector3) -> bool:
	is_meeting = true
	meeting_elapsed = 0.0
	building_visit_active = false
	is_companion = false
	meeting_entrance = entrance
	meeting_target = final_target
	meeting_inside = entrance.distance_to(final_target) <= 0.25
	target_refresh_timer = 0.0
	if not navigation_ready:
		return true
	return _set_navigation_target(meeting_entrance if not meeting_inside else meeting_target)


func _set_navigation_target(raw_target: Vector3) -> bool:
	if not is_instance_valid(navigation_agent):
		return false
	var map := navigation_agent.get_navigation_map()
	if not map.is_valid():
		return false
	var safe_target := NavigationServer3D.map_get_closest_point(map, raw_target)
	# Reject a snapped point deep inside another structure; callers can retry
	# the entrance waypoint rather than silently retaining an old wander target.
	if safe_target.distance_to(raw_target) > 3.5:
		return false
	destination = safe_target
	last_requested_target = raw_target
	navigation_agent.target_position = safe_target
	avoidance_velocity_ready = false
	return true

func _choose_wander_destination() -> void:
	if not navigation_ready:
		return
	for attempt in range(8):
		var candidate := home_position + Vector3(
			rng.randf_range(-wander_radius, wander_radius),
			0.0,
			rng.randf_range(-wander_radius, wander_radius)
		)
		var map := navigation_agent.get_navigation_map()
		if not map.is_valid():
			return
		var safe_candidate := NavigationServer3D.map_get_closest_point(map, candidate)
		if safe_candidate.distance_to(candidate) <= 1.75 and safe_candidate.distance_to(global_position) >= 2.0:
			_set_navigation_target(safe_candidate)
			return
	wait_time = 1.0

func _follow_navigation_path(speed: float, delta: float, next_position: Vector3) -> void:
	var offset := next_position - global_position
	offset.y = 0.0
	if offset.length() <= 0.12:
		_stop_and_slide(delta)
		_play_animation(false)
		return
	var desired_velocity := offset.normalized() * speed
	navigation_agent.velocity = desired_velocity
	var movement_velocity := desired_velocity
	if avoidance_velocity_ready:
		movement_velocity = avoidance_velocity
	velocity.x = move_toward(velocity.x, movement_velocity.x, 9.0 * delta)
	velocity.z = move_toward(velocity.z, movement_velocity.z, 9.0 * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-offset.normalized().x, -offset.normalized().z), 7.0 * delta)
	move_and_slide()
	var moving := Vector2(velocity.x, velocity.z).length() > 0.25
	_play_animation(moving)

func _stop_and_slide(delta: float) -> void:
	if is_instance_valid(navigation_agent):
		navigation_agent.velocity = Vector3.ZERO
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	move_and_slide()

func _face_position(target: Vector3, delta: float) -> void:
	var direction := target - global_position
	direction.y = 0.0
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 7.0 * delta)

func _play_animation(walking: bool) -> void:
	var speed_ratio := Vector2(velocity.x, velocity.z).length() / 5.0 if walking else 0.0
	HUMANOID_ANIMATION.play_locomotion(animation_player, idle_animation, walk_animation, run_animation, speed_ratio, 0.72, 0.18)


func start_building_visit(entrance: Vector3, interior: Vector3) -> bool:
	if is_attendant or building_visit_active or is_meeting or is_companion or not navigation_ready:
		return false
	building_visit_exit = entrance
	building_visit_interior = interior
	building_visit_inside = false
	if not _set_navigation_target(entrance):
		return false
	building_visit_active = true
	return true

static func activity_for_hour(hour: int, work_start: int = 7, work_end: int = 17) -> String:
	var normalized_hour := posmod(hour, 24)
	var shift_start := clampi(work_start, 6, 12)
	var shift_end := clampi(work_end, shift_start + 1, 22)
	if normalized_hour >= shift_start and normalized_hour < shift_end:
		return "working"
	if normalized_hour >= shift_end and normalized_hour < 21:
		return "leisure"
	if normalized_hour >= 6 and normalized_hour < shift_start:
		return "morning errands"
	return "home"

func configure_daily_life(profile: Dictionary) -> void:
	life_profile = profile.duplicate(true)
	life_profile["work_action"] = str(life_profile.get("work_action", CITY_LIFE_DIRECTOR.work_action_for(str(life_profile.get("job", "")))))
	life_enabled = true
	if not is_instance_valid(life_activity_label):
		life_activity_label = Label3D.new()
		life_activity_label.name = "DailyActivityLabel"
		life_activity_label.position.y = 2.25
		life_activity_label.font_size = 15
		life_activity_label.modulate = Color(0.82, 0.91, 0.96)
		life_activity_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(life_activity_label)
	add_to_group("resident_life_npcs")
	life_last_hour = -1
	life_arrived = false
	wander_speed = 1.55
	var fallback_home := global_position if is_inside_tree() else position
	var home: Vector3 = life_profile.get("home", fallback_home)
	home_position = home
	if is_instance_valid(navigation_agent) and navigation_ready:
		_update_life_schedule(true)

func _update_life_schedule(force: bool = false) -> void:
	if not life_enabled or not navigation_ready or not is_instance_valid(navigation_agent):
		return
	var hour := GameState.game_hour
	if not force and hour == life_last_hour:
		return
	life_last_hour = hour
	var activity := activity_for_hour(hour, int(life_profile.get("work_start", 7)), int(life_profile.get("work_end", 17)))
	# Residents with a car stay home until their vehicle's shift departure;
	# non-drivers use the morning errands window on foot.
	if activity == "morning errands" and bool(life_profile.get("owns_vehicle", false)):
		activity = "home"
	var family_context := str(life_profile.get("family", "")).to_lower()
	var has_family := family_context.contains("spouse") or family_context.contains("children")
	if hour >= 19 and hour < 21 and has_family:
		activity = "family time"
	elif hour >= 19 and hour < 21 and bool(life_profile.get("owns_vehicle", false)):
		activity = "home"
	var target: Vector3 = life_profile.get("home", home_position)
	if activity == "working":
		target = life_profile.get("work", home_position)
	elif activity == "leisure" or activity == "morning errands":
		target = life_profile.get("leisure", life_profile.get("home", home_position))
	life_activity = activity
	if is_instance_valid(life_activity_label):
		life_activity_label.visible = activity == "working" or activity == "leisure" or activity == "family time"
		if activity == "working":
			life_activity_label.text = str(life_profile.get("work_action", "Working")).to_upper()
		elif activity == "leisure":
			life_activity_label.text = "PERSONAL TIME"
		elif activity == "family time":
			life_activity_label.text = "FAMILY TIME"
	life_target = target
	life_arrived = false
	if not _set_navigation_target(target):
		life_arrived = true
		wait_time = 0.0

func get_life_summary() -> String:
	if not life_enabled:
		return "No daily schedule"
	return "%s • %s • %s • %s" % [str(life_profile.get("job", "Resident")), str(life_profile.get("home_name", "Local home")), str(life_profile.get("work_action", life_activity.capitalize())) if life_activity == "working" else life_activity.capitalize(), "Owns a vehicle" if bool(life_profile.get("owns_vehicle", false)) else "Uses public transport"]

func _apply_character_material_quality(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source := mesh_instance.get_active_material(surface_index)
				if source is StandardMaterial3D:
					var material := source.duplicate() as StandardMaterial3D
					material.roughness = clampf(material.roughness, 0.42, 0.88)
					material.metallic = minf(material.metallic, 0.22)
					mesh_instance.set_surface_override_material(surface_index, material)
	for child in node.get_children():
		_apply_character_material_quality(child)


func _behave_in_fight(delta: float) -> void:
	var player := GameState.player
	if not is_instance_valid(player):
		fight_timer = 0.0
		flee_timer = 0.0
		return
	var offset := player.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if flee_timer > 0.0:
		flee_timer -= delta
		if distance < 14.0 and offset.length_squared() > 0.01:
			var away := -offset.normalized()
			velocity.x = away.x * 3.6
			velocity.z = away.z * 3.6
			rotation.y = lerp_angle(rotation.y, atan2(-away.x, -away.z), 8.0 * delta)
			move_and_slide()
			_play_animation(true)
		else:
			_stop_and_slide(delta)
			_play_animation(false)
		return
	fight_timer -= delta
	if _blow_timer > 0.0:
		_blow_timer -= delta
		# The punch counts only if the player is still there when it arrives.
		if _blow_timer <= 0.0 and distance <= 1.7:
			get_tree().call_group("combat_director", "hurt_player", 4, self, false)
	if weapon_id != "" and rounds + spare_rounds > 0:
		_gunfight(delta, offset, distance)
		return
	_put_away()
	if distance > 12.0 or GameState.health <= 20:
		fight_timer = 0.0
		return
	_face_position(player.global_position, delta)
	if distance > 1.25:
		var toward := offset.normalized()
		velocity.x = toward.x * 2.6
		velocity.z = toward.z * 2.6
		move_and_slide()
		_play_animation(true)
		return
	_stop_and_slide(delta)
	punch_cooldown -= delta
	if punch_cooldown <= 0.0:
		punch_cooldown = rng.randf_range(0.9, 1.6)
		if is_instance_valid(body_animator):
			body_animator.call("punch")
		AudioManager.play_melee_swing()
		_blow_timer = 0.18


func _update_pose(delta: float) -> void:
	if not is_instance_valid(body_animator):
		return
	greet_timer = maxf(0.0, greet_timer - delta)
	greet_cooldown = maxf(0.0, greet_cooldown - delta)
	activity_timer -= delta
	var next := ""
	var moving := Vector2(velocity.x, velocity.z).length() > 0.25
	if defeated or moving or hit_reaction_timer > 0.0:
		next = ""
		if moving:
			activity_timer = 0.0
	elif fight_timer > 0.0:
		next = "shoot" if is_instance_valid(_held) else "fight"
	elif GameState.dialogue_active and GameState.dialogue_npc_id == npc_id:
		next = "talk" if GameState.dialogue_player_text.is_empty() or fposmod(Time.get_ticks_msec() * 0.001, 6.0) < 3.5 else "listen"
	elif story_cinematic_hold or story_performance_active:
		next = "talk"
	else:
		var player_near := is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 3.2
		if player_near and greet_cooldown <= 0.0:
			greet_cooldown = 40.0
			greet_timer = 1.8
		if greet_timer > 0.0 and not is_instance_valid(rest_spot):
			next = "wave"
		else:
			if activity_timer <= 0.0:
				_pick_activity()
			next = activity_pose
			# Someone standing next to the player turns their attention to them.
			if player_near and greet_cooldown > 34.0 and not next in BODY_ANIMATOR.SEATED and not is_instance_valid(rest_spot):
				next = "listen"
	if not moving and not defeated and fight_timer <= 0.0:
		var bed := _bed_spot()
		if bed != null and next != "talk" and next != "listen":
			next = "lie"
			if rest_spot != bed:
				_stand_up()
				rest_spot = bed
		elif next == "lie":
			next = ""
	if is_instance_valid(rest_spot) and next == "talk" and rest_spot.get_meta("bed") == false:
		next = "sit_talk"
	next = _use_furniture(next)
	body_animator.call("set_pose", next)


## A bed this person should be asleep in now; prisoners have one at night.
func _bed_spot() -> Node3D:
	return null


func _may_seek_seat() -> bool:
	return not (is_attendant or is_companion or is_meeting or story_cinematic_hold or story_performance_active or (npc_id == "brad" and GameState.brad_meeting_arrived))


# Sitting and lying happen on real furniture only. Without any in reach, a free
# seat nearby is walked over to; failing that the person stays standing.
func _use_furniture(next: String) -> String:
	var lie := next == "lie"
	if not lie and not next in BODY_ANIMATOR.SEATED:
		_stand_up()
		return next
	# Nobody sits up on a top bunk: climb down and find a seat.
	if not lie and is_instance_valid(rest_spot) and bool(rest_spot.get_meta("upper", false)):
		_stand_up()
	if not is_instance_valid(rest_spot):
		rest_spot = Seating.nearest(get_tree(), global_position, false, self)
	if not is_instance_valid(rest_spot):
		if _may_seek_seat() and not is_instance_valid(_seat_target):
			var found := Seating.nearest(get_tree(), global_position, false, self, 6.0)
			if found != null and _can_reach(found):
				_seat_target = found
				_seek_time = 0.0
				return ""
		activity_pose = "fold_arms"
		return activity_pose
	_seat_target = null
	_settle(lie)
	return next


func _can_reach(spot: Node3D) -> bool:
	var from := global_position + Vector3(0, 0.9, 0)
	var to := Vector3(spot.global_position.x, from.y, spot.global_position.z)
	var ray := PhysicsRayQueryParameters3D.create(from, to, 0xffffffff & ~BuildingBlocks.LAYER, [get_rid()])
	return absf(spot.global_position.y - global_position.y) < 1.3 and get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# True while walking over to a seat, which takes the place of the usual routine.
func _walk_to_seat(delta: float) -> bool:
	if not is_instance_valid(_seat_target):
		return false
	_seek_time += delta
	if _seek_time > 6.0 or defeated or fight_timer > 0.0 or flee_timer > 0.0 or hit_reaction_timer > 0.0 \
			or (GameState.dialogue_active and GameState.dialogue_npc_id == npc_id) or not _may_seek_seat():
		_seat_target = null
		return false
	if Seating.nearest(get_tree(), global_position, false, self, 0.5) != null:
		rest_spot = Seating.nearest(get_tree(), global_position, false, self, 0.5)
		_seat_target = null
		velocity = Vector3.ZERO
		wait_time = maxf(wait_time, 10.0)
		activity_timer = 10.0
		return false
	var offset := _seat_target.global_position - global_position
	offset.y = 0.0
	_face_position(_seat_target.global_position, delta)
	velocity = offset.normalized() * 1.3
	move_and_slide()
	_play_animation(true)
	return true


# Puts the body on the furniture; the person's collision stays on the floor.
func _settle(lie: bool) -> void:
	if not is_instance_valid(character_model):
		return
	if _resting_model != character_model:
		_resting_model = character_model
		_model_home = character_model.position
	var placed := Seating.lying(rest_spot, global_position, self) if lie else Seating.sitting(rest_spot, global_position, self)
	var at: Vector3 = placed[0]
	var forward: Vector3 = placed[1]
	var turned := Basis(Vector3.UP, atan2(forward.x, forward.z))
	if lie:
		turned = turned * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI)
		at += Vector3(0, 0.15, 0)
	else:
		var rigged := is_instance_valid(body_animator) and is_instance_valid(body_animator.get("skeleton"))
		at -= Vector3(0, 0.46 if rigged else 0.79, 0)
	var size := character_model.scale
	character_model.global_basis = turned.scaled_local(size)
	character_model.global_position = at


func _stand_up() -> void:
	Seating.release(rest_spot, self)
	rest_spot = null
	if is_instance_valid(_resting_model):
		_resting_model.position = _model_home
		_resting_model.rotation = character_rest_rotation
	_resting_model = null


func _pick_activity() -> void:
	activity_timer = rng.randf_range(6.0, 14.0)
	var options: Array = ["phone", "text", "sit", "fold_arms", "stretch"]
	if is_attendant:
		options = ["type", "serve", "serve", "fold_arms", "text"]
	elif life_enabled and life_activity == "working":
		var action := str(life_profile.get("work_action", "")).to_lower()
		if action.contains("clean") or action.contains("sweep"):
			options = ["sweep"]
		elif action.contains("serv") or action.contains("cook") or action.contains("sell") or action.contains("stock") or action.contains("repair"):
			options = ["serve", "serve", "talk"]
		else:
			options = ["type", "type", "sit_read", "phone"]
	elif life_enabled:
		options = ["sit", "sit_eat", "phone", "dance", "stretch", "sit_talk"]
	if not is_attendant and not is_inmate and not is_guard and _has_company():
		options = ["talk", "listen"]
	activity_pose = str(options[rng.randi() % options.size()])


func _has_company() -> bool:
	for other in get_tree().get_nodes_in_group("talkable_npcs"):
		if other == self or not (other is Node3D):
			continue
		var offset: Vector3 = (other as Node3D).global_position - global_position
		if offset.length() < 2.4 and (other as Node3D).visible:
			rotation.y = atan2(-offset.x, -offset.z)
			return true
	return false


func describe_activity() -> String:
	var names := {"sit": "taking a break", "sit_talk": "sitting and chatting", "sit_eat": "having a meal", "sit_read": "reading", "talk": "catching up with someone", "listen": "catching up with someone", "phone": "on a call", "text": "answering messages", "type": "working", "serve": "serving people", "sweep": "cleaning up", "curls": "lifting weights", "squats": "working out", "jacks": "exercising", "hoops": "shooting hoops", "fight": "practising some boxing", "dance": "dancing", "stretch": "stretching my legs", "fold_arms": "watching the street"}
	if is_instance_valid(body_animator) and names.has(activity_pose):
		return names[activity_pose]
	if life_enabled:
		return life_activity
	return "walking around"
