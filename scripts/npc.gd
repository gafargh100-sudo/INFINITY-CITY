extends CharacterBody3D

const HUMANOID_ANIMATION = preload("res://scripts/humanoid_animation.gd")

@export var npc_id: String = "stranger"
@export var npc_name: String = "Stranger"
@export var character_asset_id: String = "casual-woman"
@export var wander_radius: float = 7.0
@export var wander_speed: float = 1.15
@export var max_visible_distance: float = 72.0

var home_position: Vector3
var destination: Vector3
var wait_time: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var rng := RandomNumberGenerator.new()
var animation_player: AnimationPlayer
var loaded_character_asset_id: String = ""
var loaded_character_from_cache: bool = false
var model_load_attempted: bool = false
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var max_health: int = 100
var health: int = 100
var defeated: bool = false
var is_companion: bool = false
var is_meeting: bool = false
var meeting_target: Vector3 = Vector3.ZERO
var hit_damage_received: int = 25
var crime_event_timer: float = 120.0
var is_in_prison: bool = false

func _ready() -> void:
	add_to_group("talkable_npcs")
	home_position = global_position
	destination = home_position
	rng.randomize()
	wait_time = rng.randf_range(0.5, 3.0)
	crime_event_timer = rng.randf_range(100.0, 180.0)
	_find_animations(self)
	CharacterAssets.asset_ready.connect(_on_character_asset_ready)
	if not is_instance_valid(GameState.player) or global_position.distance_to(GameState.player.global_position) <= max_visible_distance:
		_load_character_model()

func _on_character_asset_ready(asset_id: String) -> void:
	if asset_id == character_asset_id:
		_load_character_model()

func _load_character_model() -> void:
	model_load_attempted = true
	CharacterAssets.request_character_model(character_asset_id)
	var existing_character := get_node_or_null("HumanCharacter")
	if is_instance_valid(existing_character) and loaded_character_asset_id == character_asset_id:
		if loaded_character_from_cache or not CharacterAssets.has_character(character_asset_id):
			return
	var character: Node3D = CharacterAssets.get_character_model(character_asset_id)
	var loaded_from_cache := character != null
	if character == null:
		var fallback_id := "young_black_man" if character_asset_id in ["casual-man", "business-man", "construction-worker", "soldier"] else "young_black_woman"
		var fallback := "res://assets/characters/" + character_asset_id + ".glb"
		if not ResourceLoader.exists(fallback):
			fallback = "res://assets/characters/" + fallback_id + ".glb"
		if ResourceLoader.exists(fallback):
			var packed := load(fallback) as PackedScene
			if packed != null:
				character = packed.instantiate()
	if character == null:
		return
	if is_instance_valid(existing_character):
		existing_character.queue_free()
	loaded_character_asset_id = character_asset_id
	loaded_character_from_cache = loaded_from_cache
	character.name = "HumanCharacter"
	character.scale = Vector3.ONE * 0.94
	# Match the player rig orientation so NPCs face the direction they walk.
	character.rotation.y = PI
	add_child(character)
	_find_animations(character)

func _find_animations(node: Node) -> void:
	animation_player = HUMANOID_ANIMATION.find_animation_player(node)
	if not is_instance_valid(animation_player):
		return
	idle_animation = HUMANOID_ANIMATION.find_clip(animation_player, ["idle", "stand"])
	walk_animation = HUMANOID_ANIMATION.find_clip(animation_player, ["walk"])
	run_animation = HUMANOID_ANIMATION.find_clip(animation_player, ["run", "jog", "sprint"])

func take_bullet_hit(damage: int = 25) -> void:
	if defeated:
		return
	health = maxi(0, health - (hit_damage_received if npc_id == "brad" else damage))
	GameState.set_notice("%s hit. Health: %d%%" % [npc_name, health])
	if health <= 0:
		defeated = true
		GameState.set_notice("%s has been defeated." % npc_name)
		GameState.report_crime("serious assault against %s" % npc_name)
		remove_from_group("talkable_npcs")
		queue_free()

func _physics_process(delta: float) -> void:
	if is_instance_valid(GameState.player):
		var player_distance := global_position.distance_to(GameState.player.global_position)
		if player_distance > max_visible_distance:
			visible = false
			velocity = Vector3.ZERO
			return
		visible = true
	if not model_load_attempted:
		_load_character_model()
	if is_meeting:
		var meeting_offset := meeting_target - global_position
		meeting_offset.y = 0.0
		if meeting_offset.length() <= 1.5:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			move_and_slide()
			_play_animation(false)
			is_meeting = false
			GameState.brad_arrived_at_meeting()
		else:
			var meeting_direction := meeting_offset.normalized()
			velocity.x = meeting_direction.x * 4.4
			velocity.z = meeting_direction.z * 4.4
			rotation.y = lerp_angle(rotation.y, atan2(-meeting_direction.x, -meeting_direction.z), 5.0 * delta)
			move_and_slide()
			_play_animation(true)
		return
	if is_companion and is_instance_valid(GameState.player):

		var follow_offset: Vector3 = GameState.player.global_position - global_position
		follow_offset.y = 0.0
		if follow_offset.length() > 3.0:
			var follow_direction: Vector3 = follow_offset.normalized()
			velocity.x = follow_direction.x * 4.8
			velocity.z = follow_direction.z * 4.8
			rotation.y = lerp_angle(rotation.y, atan2(-follow_direction.x, -follow_direction.z), 5.0 * delta)
			move_and_slide()
			_play_animation(true)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
			move_and_slide()
			_play_animation(false)
		return
	crime_event_timer -= delta
	if crime_event_timer <= 0.0 and not defeated and not bool(get("is_in_prison")):
		crime_event_timer = rng.randf_range(150.0, 260.0)
		if rng.randf() < 0.035:
			add_to_group("npc_wanted")
			GameState.set_notice("%s has been reported for a minor offence. Police are searching the area." % npc_name)
	if defeated:
		return
	if not is_instance_valid(animation_player):
		_find_animations(self)
	if is_instance_valid(GameState.player) and global_position.distance_to(GameState.player.global_position) < 3.0:
		var toward_player := GameState.player.global_position - global_position
		toward_player.y = 0.0
		if toward_player.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-toward_player.x, -toward_player.z), 7.0 * delta)
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_play_animation(false)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	if wait_time > 0.0:
		wait_time -= delta
		velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
		move_and_slide()
		_play_animation(false)
		return
	var offset := destination - global_position
	offset.y = 0.0
	if offset.length() < 0.45:
		destination = home_position + Vector3(rng.randf_range(-wander_radius, wander_radius), 0.0, rng.randf_range(-wander_radius, wander_radius))
		wait_time = rng.randf_range(1.0, 4.0)
		velocity.x = 0.0
		velocity.z = 0.0
		_play_animation(false)
		return
	var direction := offset.normalized()
	velocity.x = direction.x * wander_speed
	velocity.z = direction.z * wander_speed
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 5.0 * delta)
	move_and_slide()
	_play_animation(true)

func _play_animation(walking: bool) -> void:
	var speed_ratio := velocity.length() / 5.0 if walking else 0.0
	HUMANOID_ANIMATION.play_locomotion(animation_player, idle_animation, walk_animation, run_animation, speed_ratio)
