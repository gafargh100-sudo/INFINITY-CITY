extends "res://scripts/npc.gd"

# A prisoner or officer. They live by the prison timetable and walk fixed routes
# that are known to be clear, so nobody gets stuck behind a door or a table.

const WALK := 3.0

var story := ""
var term := ""
var aggressive := false
var guard_post := ""
var guard_shift := ""
var greeting := ""
var phase_pose := ""
## The route from the hub to where this person is standing now.
var _here: Array[Vector3] = []
var _todo: Array[Dictionary] = []
var _patrol: Array[Vector3] = []
var _patrol_index := 0
var _patrol_wait := 4.0
var _blocked := 0.0


func prison_context() -> Dictionary:
	return {"story": story, "term": term, "shift": guard_shift, "post": guard_post.replace("_", " ")}

## Appear at the end of a route at once (used when the player arrives).
func place(path: Array[Vector3]) -> void:
	_here = path.duplicate()
	_todo.clear()
	global_position = path.back()
	velocity = Vector3.ZERO

## Walk back to where the old and new routes part, then out to the new spot.
func go(path: Array[Vector3]) -> void:
	if _here.is_empty():
		place(path)
		return
	# Where the walk would end if the current plan finished.
	var chain: Array[Vector3] = _here.duplicate()
	for step in _todo:
		chain = step.chain
	if not _todo.is_empty():
		# Finish the current leg first so no corner is cut.
		var first: Dictionary = _todo[0]
		_todo = [first]
		chain = first.chain
	var common := 0
	while common < mini(chain.size(), path.size()) and chain[common].is_equal_approx(path[common]):
		common += 1
	common = maxi(common, 1)
	var trail: Array[Vector3] = chain.duplicate()
	while trail.size() > common:
		trail.pop_back()
		_todo.append({"at": trail.back(), "chain": trail.duplicate()})
	for i in range(common, path.size()):
		trail.append(path[i])
		_todo.append({"at": path[i], "chain": trail.duplicate()})

func arrived() -> bool:
	return _todo.is_empty()

func destination_point() -> Vector3:
	if not _todo.is_empty():
		return (_todo.back().chain as Array[Vector3]).back()
	return global_position if _here.is_empty() else _here.back()

func set_patrol(points: Array[Vector3]) -> void:
	_patrol = points
	_patrol_index = 0
	global_position = points[0]


func _behave(delta: float) -> void:
	if is_instance_valid(character_model):
		_restore_hit_pose(delta) if hit_reaction_timer <= 0.0 else _update_hit_reaction(delta)
	hit_reaction_timer = maxf(0.0, hit_reaction_timer - delta)
	if story_cinematic_hold or hit_reaction_timer > 0.0:
		velocity = Vector3.ZERO
		return
	var player := GameState.player
	if GameState.dialogue_active and GameState.dialogue_npc_id == npc_id:
		velocity = Vector3.ZERO
		if is_instance_valid(player):
			_face_position(player.global_position, delta)
		_play_animation(false)
		return
	if fight_timer > 0.0 or flee_timer > 0.0:
		velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
		_behave_in_fight(delta)
		return
	if not _todo.is_empty():
		_step(_todo[0].at, delta)
		return
	if _patrol.size() > 1:
		_patrol_wait -= delta
		if _patrol_wait <= 0.0:
			var target := _patrol[_patrol_index]
			if global_position.distance_to(target) < 0.3:
				_patrol_index = (_patrol_index + 1) % _patrol.size()
				_patrol_wait = 6.0
			else:
				_move_towards(target, 1.4, delta)
				return
	velocity = Vector3.ZERO
	_play_animation(false)

func _step(target: Vector3, delta: float) -> void:
	# A short way off the route after a scuffle is walked back in a straight line.
	if _move_towards(target, WALK, delta):
		_here = _todo[0].chain
		_todo.remove_at(0)
		if _todo.is_empty():
			activity_timer = 0.0
			velocity = Vector3.ZERO
			_play_animation(false)

## True once there. Waits a moment for the player to step aside, then squeezes past.
func _move_towards(target: Vector3, speed: float, delta: float) -> bool:
	var offset := target - global_position
	var step := speed * delta
	if offset.length() <= step:
		global_position = target
		return true
	var direction := offset.normalized()
	var player := GameState.player
	if is_instance_valid(player):
		var to_player := player.global_position - global_position
		if absf(to_player.y) < 1.5 and to_player.length() < 0.85 and to_player.normalized().dot(direction) > 0.5 and _blocked < 3.0:
			_blocked += delta
			velocity = Vector3.ZERO
			_play_animation(false)
			return false
	if not is_instance_valid(player) or global_position.distance_to(player.global_position) > 1.2:
		_blocked = 0.0
	global_position += direction * step
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 8.0 * delta)
	velocity = Vector3(direction.x, 0.0, direction.z) * speed
	_play_animation(true)
	return false


func _pick_activity() -> void:
	activity_timer = rng.randf_range(6.0, 14.0)
	var options: Array = ["fold_arms", "stretch", "talk"]
	if guard_post != "":
		options = ["fold_arms", "fold_arms", "stretch", "text"]
	else:
		match phase_pose:
			"eat":
				options = ["sit_eat"]
			"shower":
				options = ["stretch", "fold_arms", "talk"]
			"work":
				options = ["type", "serve", "sweep"]
			"yard":
				options = ["curls", "squats", "jacks", "stretch", "talk", "sit_talk", "hoops", "fold_arms"]
			"cell":
				options = ["sit", "sit_read", "sit", "squats", "fold_arms"]
	activity_pose = str(options[rng.randi() % options.size()])

func describe_activity() -> String:
	if guard_post != "":
		return "on duty at the %s post" % guard_post.replace("_", " ")
	return super.describe_activity()


# Nobody dies in custody and nobody vanishes: a beaten man flinches and recovers.
func _apply_damage(damage: int, melee: bool, attacker: Node3D = null, _impact_force: float = -1.0) -> void:
	health = maxi(10, health - damage)
	hit_reaction_timer = 0.38 if melee else 0.30
	knockback_velocity = Vector3.ZERO
	if is_instance_valid(body_animator):
		body_animator.call("flinch")
	if is_instance_valid(attacker) and attacker == GameState.player:
		GameState.punish_prison_fight(npc_name)
		if guard_post == "":
			fight_timer = 12.0 if health > 30 else 0.0
	if health <= 30:
		fight_timer = 0.0
		GameState.set_notice("%s backs off." % npc_name)

func _process(delta: float) -> void:
	super._process(delta)
	if health < max_health and fight_timer <= 0.0:
		health = mini(max_health, health + int(Engine.get_process_frames() % 30 == 0))
