extends CharacterBody3D

@export var npc_id: String = "stranger"
@export var npc_name: String = "Stranger"
@export var character_asset_id: String = "casual-woman"
@export var wander_radius: float = 7.0
@export var wander_speed: float = 1.15

var home_position: Vector3
var destination: Vector3
var wait_time: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var rng := RandomNumberGenerator.new()
var animation_player: AnimationPlayer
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

func _ready() -> void:
	add_to_group("talkable_npcs")
	home_position = global_position
	destination = home_position
	rng.randomize()
	wait_time = rng.randf_range(0.5, 3.0)
	crime_event_timer = rng.randf_range(100.0, 180.0)
	_find_animations(self)
	CharacterAssets.assets_updated.connect(_load_character_model)
	_load_character_model()

func _load_character_model() -> void:
	if get_node_or_null("HumanCharacter") != null:
		return
	var character: Node3D = CharacterAssets.get_character_model(character_asset_id)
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
	character.name = "HumanCharacter"
	character.scale = Vector3.ONE * 0.94
	# Match the player rig orientation so NPCs face the direction they walk.
	character.rotation.y = PI
	add_child(character)
	_find_animations(character)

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
	for child in node.get_children():
		_find_animations(child)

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
			_play_animation(true, true)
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
			_play_animation(true, true)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
			move_and_slide()
			_play_animation(false)
		return
	crime_event_timer -= delta
	if crime_event_timer <= 0.0 and not defeated and not GameState.is_in_prison:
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

func _play_animation(walking: bool, running: bool = false) -> void:
	if not is_instance_valid(animation_player):
		return
	var clip := idle_animation
	if walking and walk_animation != "":
		clip = walk_animation
	if running and run_animation != "":
		clip = run_animation
	if clip != "" and animation_player.current_animation != clip:
		animation_player.play(clip)
