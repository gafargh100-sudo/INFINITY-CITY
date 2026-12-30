extends RefCounted
class_name BuildingBlocks

# Cars stay outside buildings. Every building with a doorway registers its
# footprint here: a barrier only vehicles collide with fills it (people still
# walk in), and driving targets inside one are moved out to the street.

const LAYER := 16
const CAR_ROOM := 2.6
const PARKED_REACH := 7.0

static var rects: Array[Rect2] = []


static func add(parent: Node, centre: Vector2, size: Vector2) -> void:
	rects.append(Rect2(centre - size * 0.5, size))
	var body := StaticBody3D.new()
	body.name = "CarBarrier"
	body.collision_layer = LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 3.0, size.y)
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	body.global_position = Vector3(centre.x, 1.5, centre.y)


static func inside(point: Vector2, margin: float = 0.0) -> bool:
	return rects.any(func(rect: Rect2): return rect.grow(margin).has_point(point))


static func _to_road(point: Vector2) -> float:
	var best := INF
	if maxf(absf(point.x), absf(point.y)) <= 190.0:
		best = point.distance_to(RoadRouter.kerb(point))
	for segment in WorldData.segments():
		best = minf(best, WorldData.distance_to_segment(point, segment[0], segment[1]))
	return best


## Where a car should pull up for this spot: the spot itself if it is in the
## open, otherwise just outside the building on the side nearest a road.
static func outside(point: Vector2) -> Vector2:
	for rect in rects:
		var zone := rect.grow(CAR_ROOM)
		if not zone.has_point(point):
			continue
		var best := point
		var score := INF
		for candidate in [Vector2(zone.position.x - 0.2, point.y), Vector2(zone.end.x + 0.2, point.y), Vector2(point.x, zone.position.y - 0.2), Vector2(point.x, zone.end.y + 0.2)]:
			if inside(candidate, 1.0):
				continue
			var value: float = _to_road(candidate) + point.distance_to(candidate) * 0.1
			if value < score:
				score = value
				best = candidate
		return best
	return point


static func is_driving(player: Node) -> bool:
	if not is_instance_valid(player):
		return false
	var parent := player.get_parent()
	return is_instance_valid(parent) and (parent.is_in_group("owned_player_vehicle") or parent.is_in_group("player_transport_vehicle"))


## Arrival at a mission spot: standing on it, or parked right outside it.
static func reached(player: Node3D, target: Vector3) -> bool:
	if not is_instance_valid(player):
		return false
	if player.global_position.distance_to(target) < 4.0:
		return true
	var here := Vector2(player.global_position.x, player.global_position.z)
	return is_driving(player) and here.distance_to(outside(Vector2(target.x, target.z))) < PARKED_REACH
