extends RefCounted
class_name RoadRouter

# Routes over the street grid. Both ends are first projected onto the closest
# street, so vehicles stop at the kerb instead of driving into buildings.

const ROADS := [-140.0, -100.0, -60.0, -30.0, 0.0, 30.0, 60.0, 100.0, 140.0]
const LIMIT := 176.0


static func nearest_road(value: float) -> float:
	var best: float = ROADS[0]
	for road in ROADS:
		if absf(value - float(road)) < absf(value - best):
			best = float(road)
	return best


static func kerb(point: Vector2) -> Vector2:
	var at := point.clamp(Vector2(-LIMIT, -LIMIT), Vector2(LIMIT, LIMIT))
	var on_vertical := Vector2(nearest_road(at.x), at.y)
	var on_horizontal := Vector2(at.x, nearest_road(at.y))
	return on_vertical if at.distance_to(on_vertical) <= at.distance_to(on_horizontal) else on_horizontal


static func _on_vertical(point: Vector2) -> bool:
	return is_equal_approx(point.x, nearest_road(point.x))


# Kerb to kerb, following streets only.
static func drive(start: Vector2, target: Vector2) -> PackedVector2Array:
	var a := kerb(start)
	var b := kerb(target)
	var a_vertical := _on_vertical(a)
	var b_vertical := _on_vertical(b)
	var points := PackedVector2Array([a])
	if a_vertical and b_vertical:
		if not is_equal_approx(a.x, b.x):
			var cross := _best_cross(a.y, b.y)
			_add(points, Vector2(a.x, cross))
			_add(points, Vector2(b.x, cross))
	elif not a_vertical and not b_vertical:
		if not is_equal_approx(a.y, b.y):
			var cross := _best_cross(a.x, b.x)
			_add(points, Vector2(cross, a.y))
			_add(points, Vector2(cross, b.y))
	elif a_vertical:
		_add(points, Vector2(a.x, b.y))
	else:
		_add(points, Vector2(b.x, a.y))
	_add(points, b)
	return points


# The same route including the walk to and from the exact points.
static func route(start: Vector2, target: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array([start])
	for point in drive(start, target):
		_add(points, point)
	_add(points, target)
	if points.size() == 1:
		points.append(target)
	return points


static func length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total


static func _best_cross(from: float, to: float) -> float:
	var best: float = ROADS[0]
	for road in ROADS:
		if absf(from - float(road)) + absf(to - float(road)) < absf(from - best) + absf(to - best):
			best = float(road)
	return best


static func _add(points: PackedVector2Array, point: Vector2) -> void:
	if points[points.size() - 1].distance_to(point) > 0.5:
		points.append(point)
