extends Node

# Populates the whole map with named residents and only simulates those nearby.

const NPC_SCRIPT = preload("res://scripts/citizen_npc.gd")
const ROUTINE = preload("res://scripts/daily_routine.gd")
const PEOPLE = preload("res://scripts/people.gd")
const MAP_SCRIPT = preload("res://scripts/map_view.gd")

const POPULATION := 120
const ACTIVE_RADIUS := 60.0
const MAX_ACTIVE := 28
const FIRST_NAMES := ["Ada", "Bayo", "Chidi", "Dami", "Efe", "Funmi", "Gbenga", "Halima", "Ife", "Jide", "Kemi", "Lanre", "Musa", "Ngozi", "Obinna", "Praise", "Rukayat", "Segun", "Tobi", "Uche", "Victor", "Wale", "Yemi", "Zainab"]
const SURNAMES := ["Adeyemi", "Bello", "Cole", "Danjuma", "Eze"]
const JOBS := ["Trader", "Teacher", "Mechanic", "Tailor", "Engineer", "Chef", "Student", "Driver", "Barber", "Photographer", "Pharmacist", "Designer"]

var city: Node3D
var citizens: Array[CharacterBody3D] = []
var _refresh := 0.0


static func citizen_name(index: int) -> String:
	return "%s %s" % [FIRST_NAMES[index % FIRST_NAMES.size()], SURNAMES[(index / FIRST_NAMES.size()) % SURNAMES.size()]]


static func spawn_point(index: int) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (index + 1)
	var roads: Array = MAP_SCRIPT.ROAD_GRID
	for attempt in range(20):
		var road: float = roads[(index + attempt) % roads.size()]
		var offset := (7.8 if is_zero_approx(road) else 4.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		var along := rng.randf_range(-168.0, 168.0)
		var point := Vector2(road + offset, along) if index % 2 == 0 else Vector2(along, road + offset)
		var on_crossroad := false
		for other in roads:
			var value := point.y if index % 2 == 0 else point.x
			if absf(value - float(other)) < 7.0:
				on_crossroad = true
		if not on_crossroad and not PrisonComplex.GATEHOUSE_RECT.grow(4.0).has_point(point):
			return Vector3(point.x, 0.2, point.y)
	return Vector3(9.0 + float(index % 10), 0.2, 12.0)


func _process(delta: float) -> void:
	if not is_instance_valid(city) or not bool(city.get("navigation_ready")):
		return
	# Spawn a few per frame to avoid a hitch when the city opens.
	var batch := 0
	while citizens.size() < POPULATION and batch < 3:
		_spawn(citizens.size())
		batch += 1
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.6
		_update_activity()


func _spawn(index: int) -> void:
	var npc := CharacterBody3D.new()
	npc.set_script(NPC_SCRIPT)
	npc.set("npc_id", "citizen_%03d" % index)
	npc.set("npc_name", citizen_name(index))
	npc.set("character_asset_id", PEOPLE.model_for(citizen_name(index), index))
	npc.set("is_citizen", true)
	npc.set("citizen_job", JOBS[index % JOBS.size()])
	npc.set("wander_radius", 11.0)
	npc.set("max_visible_distance", ACTIVE_RADIUS)
	npc.position = spawn_point(index)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.88
	npc.add_child(collision)
	var tag := Label3D.new()
	tag.text = citizen_name(index)
	tag.position.y = 2.15
	tag.font_size = 24
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.visibility_range_end = 18.0
	npc.add_child(tag)
	city.add_child(npc)
	citizens.append(npc)
	_set_active(npc, false)
	npc.call_deferred("set_navigation_ready")


func _update_activity() -> void:
	if not is_instance_valid(GameState.player):
		return
	var origin := GameState.player.global_position
	var near: Array = []
	for npc in citizens:
		if not is_instance_valid(npc):
			continue
		if npc.defeated:
			continue
		_keep_timetable(npc, origin)
		if npc.inside:
			_set_active(npc, false)
			continue
		var distance := origin.distance_to(npc.global_position)
		if npc.is_meeting or npc.is_companion:
			_set_active(npc, true)
		elif distance <= ACTIVE_RADIUS:
			near.append([distance, npc])
		else:
			_set_active(npc, false)
	near.sort_custom(func(a, b): return a[0] < b[0])
	for index in range(near.size()):
		_set_active(near[index][1], index < MAX_ACTIVE)


## Send a resident wherever the hour says they should be.
func _keep_timetable(npc: CharacterBody3D, origin: Vector3) -> void:
	var first: bool = npc.routine.is_empty()
	if not first and npc.is_busy():
		if npc.is_meeting or npc.is_companion:
			npc.inside = false
			npc.set_route([] as Array[Vector3])
		return
	var plan: Dictionary = ROUTINE.plan(npc.npc_id, npc.citizen_job, GameState.game_hour, GameState.world_day)
	var changed: bool = first or plan.place != npc.routine.place or plan.indoors != npc.routine.indoors
	npc.routine = plan
	var target: Vector3 = ROUTINE.door(plan.place) if plan.indoors else _clear_spot(npc.npc_id, plan.place)
	if changed:
		if npc.inside and npc.routine.indoors and npc.global_position.distance_to(target) < 0.5:
			return
		if npc.inside:
			# Step out of the door, but never on top of the player.
			if origin.distance_to(npc.global_position) < 1.8:
				npc.routine = {}
				return
			npc.inside = false
		npc.set_route(ROUTINE.route(npc.global_position, target))
	if npc.inside:
		return
	var seen: bool = not first and origin.distance_to(npc.global_position) <= ACTIVE_RADIUS
	if not seen and not npc.route.is_empty():
		_move_out_of_sight(npc, target, origin)
	# They have walked up to the door they were heading for.
	if plan.indoors and npc.route.is_empty():
		if npc.global_position.distance_to(target) <= 3.0:
			_go_inside(npc, target)
		else:
			npc.set_route(ROUTINE.route(npc.global_position, target))


## Nobody is watching, so skip the walk: jump to the destination, or to the
## edge of the player's surroundings and walk in from there.
func _move_out_of_sight(npc: CharacterBody3D, target: Vector3, origin: Vector3) -> void:
	if origin.distance_to(target) > ACTIVE_RADIUS:
		npc.global_position = target
		npc.arrive(target)
		return
	for index in range(npc.route.size() - 1, -1, -1):
		var point: Vector3 = npc.route[index]
		if origin.distance_to(point) > ACTIVE_RADIUS:
			npc.global_position = point
			npc.set_route(npc.route.slice(index + 1))
			return


func _go_inside(npc: CharacterBody3D, door: Vector3) -> void:
	npc.inside = true
	npc.global_position = door
	npc.velocity = Vector3.ZERO
	npc.arrive(door)
	_set_active(npc, false)


func _clear_spot(npc_id: String, place: String) -> Vector3:
	var map: RID = city.get_world_3d().navigation_map
	# Never stand inside a wall or a parked object.
	for attempt in 5:
		var point: Vector3 = ROUTINE.spot(npc_id + str(attempt), place)
		var walkable := NavigationServer3D.map_get_closest_point(map, point)
		if Vector2(walkable.x - point.x, walkable.z - point.z).length() <= 0.6:
			return point
	return ROUTINE.door(place)


func _set_active(npc: Node3D, active: bool) -> void:
	# Nobody appears where the player is standing.
	if active and not npc.visible and is_instance_valid(GameState.player):
		var gap: Vector3 = npc.global_position - GameState.player.global_position
		if Vector2(gap.x, gap.z).length() < 1.3 and absf(gap.y) < 2.0:
			return
	npc.visible = active
	npc.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
