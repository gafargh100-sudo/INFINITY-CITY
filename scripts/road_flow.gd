extends Node3D

# Everyday traffic on whatever road you are near, in the city or out of it.
# A small pool of cars is placed ahead, drives on the right, and is moved again
# once it is far behind, so no road is empty and the cost never grows.

const COUNT := 14
const NEAR := 45.0
const FAR := 150.0
const GONE := 200.0

var cars: Array = []
var _rng := RandomNumberGenerator.new()
var _edges_near: Array = []
var _edges_at := Vector2(INF, INF)
var _refresh := 0.0


func _ready() -> void:
	_rng.randomize()
	if RoadRouter._graph == null:
		RoadRouter._build_graph()
	for index in COUNT:
		var car := _build(index)
		add_child(car)
		_park(car)
		cars.append(car)
	GameZoneAssets.assets_updated.connect(_apply_styles)
	_apply_styles()


func _apply_styles() -> void:
	for car in cars:
		if car.has_meta("styled"):
			continue
		var visual: Node3D = car.get_node("Visual")
		if VehicleStyle.apply(visual, car.get_meta("style")):
			car.set_meta("styled", true)
			for item in visual.find_children("*", "GeometryInstance3D", true, false):
				(item as GeometryInstance3D).visibility_range_end = 220.0


func _build(index: int) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = "Flow_%02d" % index
	body.sync_to_physics = false
	var style: String = VehicleStyle.TRAFFIC_STYLES[(index * 3 + 1) % VehicleStyle.TRAFFIC_STYLES.size()]
	var length := VehicleStyle.length_of(style)
	body.set_meta("style", style)
	body.set_meta("half_length", length * 0.5)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color.from_hsv(fmod(index * 0.217, 1.0), 0.65, 0.75)
	paint.metallic = 0.3
	paint.roughness = 0.35
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.09, 0.18, 0.24)
	glass.roughness = 0.2
	VehicleVisuals.add_vehicle_shell(visual, paint, glass, 2.0, length, "sedan")
	SceneryBatcher.bake_body.bind(visual).call_deferred()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.5, length - 0.3)
	shape.shape = box
	shape.position.y = 0.85
	body.add_child(shape)
	return body


func _park(car: AnimatableBody3D) -> void:
	car.set_meta("on_road", false)
	car.visible = false
	car.process_mode = Node.PROCESS_MODE_DISABLED
	car.position = Vector3(0, -60, 0)
	car.remove_from_group("road_vehicles")


static func _point(id: int) -> Vector2:
	return RoadRouter._graph.get_point_position(id)


# Ordinary roads only: the highway has its own traffic.
static func _usable(a: int, b: int) -> bool:
	return not WorldData.on_highway((_point(a) + _point(b)) * 0.5)


static func lane_of(at: Vector2) -> float:
	if absf(at.x) <= RoadRouter.LIMIT and absf(at.y) <= RoadRouter.LIMIT:
		return 2.5 if absf(at.x) < 1.0 or absf(at.y) < 1.0 else 1.8
	for segment in WorldData.segments():
		if segment[3] == "dirt" and WorldData.distance_to_segment(at, segment[0], segment[1]) < 0.6:
			return 1.4
	return 2.1


# The next junction or bend to head for, never doubling back unless it must.
func _onwards(from: int, at: int) -> int:
	var choices: Array = []
	var heading := (_point(at) - _point(from)).normalized()
	for id in RoadRouter._graph.get_point_connections(at):
		if id != from and _usable(at, id) and heading.dot((_point(id) - _point(at)).normalized()) > -0.35:
			choices.append(id)
	return from if choices.is_empty() else choices[_rng.randi() % choices.size()]


# The spot in the right-hand lane beside a road point, turning from one stretch
# into the next.
func _lane_point(before: int, node: int, after: int) -> Vector2:
	var incoming := (_point(node) - _point(before)).normalized()
	var outgoing := (_point(after) - _point(node)).normalized()
	var right_in := Vector2(-incoming.y, incoming.x)
	var right_out := Vector2(-outgoing.y, outgoing.x)
	var shift := right_in
	if right_in.dot(right_out) > -0.5:
		shift = (right_in + right_out) / (1.0 + right_in.dot(right_out))
	return _point(node) + shift * lane_of(_point(node))


func _nearby_edges(here: Vector2) -> Array:
	if here.distance_to(_edges_at) < 20.0:
		return _edges_near
	_edges_at = here
	_edges_near = []
	for edge in RoadRouter._edges:
		var distance := here.distance_to((_point(edge[0]) + _point(edge[1])) * 0.5)
		if distance < FAR + 10.0 and distance > NEAR - 10.0 and _usable(edge[0], edge[1]):
			_edges_near.append(edge)
	return _edges_near


func _place(car: AnimatableBody3D, here: Vector2, nearest: float) -> bool:
	var edges := _nearby_edges(here)
	if edges.is_empty():
		return false
	for attempt in 8:
		var edge: Array = edges[_rng.randi() % edges.size()]
		var from: int = edge[_rng.randi() % 2]
		var to: int = edge[0] if from == edge[1] else edge[1]
		var along := (_point(to) - _point(from)).normalized()
		var at := _point(from).lerp(_point(to), _rng.randf()) + Vector2(-along.y, along.x) * lane_of(_point(from))
		if here.distance_to(at) < nearest or here.distance_to(at) > FAR:
			continue
		var taken := false
		for other in get_tree().get_nodes_in_group("road_vehicles"):
			if Vector2(other.global_position.x, other.global_position.z).distance_to(at) < 14.0:
				taken = true
				break
		if taken:
			continue
		var next := _onwards(from, to)
		car.position = Vector3(at.x, 0.0, at.y)
		car.rotation.y = atan2(along.x, along.y)
		car.set_meta("from", from)
		car.set_meta("to", to)
		car.set_meta("next", next)
		car.set_meta("goal", _lane_point(from, to, next))
		car.set_meta("speed", 0.0)
		car.set_meta("cruise", 6.5 + _rng.randf() * 3.0)
		car.set_meta("blocked", 0.0)
		car.set_meta("turning", false)
		car.set_meta("on_road", true)
		car.visible = true
		car.process_mode = Node.PROCESS_MODE_INHERIT
		RoadTraffic.register(car, float(car.get_meta("half_length")))
		return true
	return false


func _held_at_signal(car: Node3D, direction: Vector3) -> bool:
	for signal_node in get_tree().get_nodes_in_group("city_traffic_signals"):
		if bool(signal_node.call("holds", car.position, direction)):
			return true
	return false


func _physics_process(delta: float) -> void:
	var player := GameState.player
	if not is_instance_valid(player):
		return
	var here := Vector2(player.global_position.x, player.global_position.z)
	var away := GameState.is_in_prison or GameState.player_inside_home or absf(here.x) > WorldData.HALF or absf(here.y) > WorldData.HALF
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.4
		for car in cars:
			var on_road: bool = car.get_meta("on_road")
			if on_road and (away or here.distance_to(Vector2(car.position.x, car.position.z)) > GONE):
				_park(car)
			elif not on_road and not away:
				_place(car, here, NEAR)
	for car in cars:
		if car.get_meta("on_road"):
			_drive(car, delta)
	_untangle(here)


# Two cars that meet in the same spot would sit there for ever: one is moved on,
# out of the player's sight.
func _untangle(here: Vector2) -> void:
	for car in cars:
		if not car.get_meta("on_road") or here.distance_to(Vector2(car.position.x, car.position.z)) < 35.0:
			continue
		for other in get_tree().get_nodes_in_group("road_vehicles"):
			if other != car and car.position.distance_to(other.global_position) < 2.2:
				_park(car)
				break


func _drive(car: AnimatableBody3D, delta: float) -> void:
	var goal: Vector2 = car.get_meta("goal")
	var offset := Vector3(goal.x - car.position.x, 0.0, goal.y - car.position.z)
	if offset.length() < 0.6:
		if car.get_meta("turning"):
			car.set_meta("turning", false)
			car.set_meta("goal", _lane_point(car.get_meta("from"), car.get_meta("to"), car.get_meta("next")))
			return
		if car.get_meta("next") == car.get_meta("from"):
			# Dead end: swing across to the other lane before driving back.
			var end: int = car.get_meta("to")
			var back: int = car.get_meta("from")
			var ahead := (_point(back) - _point(end)).normalized()
			car.set_meta("from", end)
			car.set_meta("to", back)
			car.set_meta("next", _onwards(end, back))
			car.set_meta("goal", _point(end) + Vector2(-ahead.y, ahead.x) * lane_of(_point(end)))
			car.set_meta("turning", true)
			return
		var from: int = car.get_meta("to")
		var to: int = car.get_meta("next")
		var next := _onwards(car.get_meta("from"), from) if from == to else _onwards(from, to)
		car.set_meta("from", from)
		car.set_meta("to", to)
		car.set_meta("next", next)
		car.set_meta("goal", _lane_point(from, to, next))
		return
	var direction := offset.normalized()
	var clear := 0.0 if _held_at_signal(car, direction) else RoadTraffic.speed_factor(car, direction)
	# If two have met in one spot, one drives out and the other waits.
	for other in get_tree().get_nodes_in_group("road_vehicles"):
		if other != car and car.position.distance_to(other.global_position) < 2.2:
			clear = 0.6 if car.get_instance_id() < other.get_instance_id() else 0.0
	var blocked: float = float(car.get_meta("blocked")) + delta if clear < 0.05 else 0.0
	# A car that can never move again is taken off the road out of sight.
	if blocked > 25.0 and is_instance_valid(GameState.player) and car.position.distance_to(GameState.player.global_position) > 40.0:
		_park(car)
		return
	car.set_meta("blocked", blocked)
	var wanted: float = float(car.get_meta("cruise")) * clear
	var speed: float = move_toward(float(car.get_meta("speed")), wanted, (16.0 if wanted < float(car.get_meta("speed")) else 4.0) * delta)
	car.set_meta("speed", speed)
	car.position += direction * minf(speed * delta, offset.length())
	car.rotation.y = lerp_angle(car.rotation.y, atan2(direction.x, direction.z), minf(1.0, 6.0 * delta))
