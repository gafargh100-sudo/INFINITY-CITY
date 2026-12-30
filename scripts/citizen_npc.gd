extends "res://scripts/npc.gd"

# A resident with somewhere to be. The director decides where; this walks there.

const BRISK := 1.9

var routine: Dictionary = {}
var route: Array[Vector3] = []
var inside := false
var _leg := Vector3(INF, INF, INF)
var _stall := 0.0
var _closest := INF


func set_route(points: Array[Vector3]) -> void:
	route = points.duplicate()
	_leg = Vector3(INF, INF, INF)


## Walked to the end: settle in this patch of pavement.
func arrive(at: Vector3) -> void:
	route.clear()
	home_position = at
	wander_radius = 2.5
	wait_time = 1.0


## Something more urgent than the timetable is going on.
func is_busy() -> bool:
	return defeated or hit_reaction_timer > 0.0 or fight_timer > 0.0 or flee_timer > 0.0 \
		or is_meeting or is_companion or building_visit_active or story_cinematic_hold \
		or (GameState.dialogue_active and GameState.dialogue_npc_id == npc_id)


func _behave(delta: float) -> void:
	if route.is_empty() or is_busy() or not navigation_ready:
		super._behave(delta)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	_restore_hit_pose(delta)
	var next := navigation_agent.get_next_path_position()
	var target := route[0]
	var flat := Vector2(global_position.x - target.x, global_position.z - target.z).length()
	if _leg != target:
		_leg = target
		_stall = 0.0
		_closest = INF
		if not _set_navigation_target(target):
			_next_leg()
			return
		next = navigation_agent.get_next_path_position()
	_stall += delta
	if flat < _closest - 0.3:
		_closest = flat
		_stall = 0.0
	# Close enough, or blocked for a while: carry on to the next corner.
	if flat < 1.3 or _stall > 5.0:
		_next_leg()
		return
	_follow_navigation_path(BRISK, delta, next)


func _next_leg() -> void:
	var reached: Vector3 = route.pop_front()
	_leg = Vector3(INF, INF, INF)
	if route.is_empty():
		arrive(reached if global_position.distance_to(reached) < 4.0 else global_position)


func describe_activity() -> String:
	return str(routine.get("activity", super.describe_activity()))


func _load_character_model() -> void:
	super._load_character_model()
	if is_instance_valid(character_model):
		# Short, tall and everything between.
		var height := 0.88 + float(absi(npc_id.hash()) % 12) * 0.01
		character_model.scale = Vector3.ONE * height
