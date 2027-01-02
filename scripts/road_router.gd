extends RefCounted
class_name RoadRouter

# Routes over the street grid. Both ends are first projected onto the closest
# street, so vehicles stop at the kerb instead of driving into buildings.

const ROADS := [-140.0, -100.0, -60.0, -30.0, 0.0, 30.0, 60.0, 100.0, 140.0]
const LIMIT := 176.0


## Half the width of a first-city street.
static func city_half_width(road: float) -> float:
	return 6.0 if is_zero_approx(road) else 3.5


## The stretches of a strip running the length of the city, broken at every
## crossing street, so kerbs and pavements never lie across a road.
## Each is [from, to] along the strip.
static func between_crossings(from: float, to: float, margin: float = 0.0) -> Array:
	var pieces: Array = []
	var start := from
	for road in ROADS:
		var gap := city_half_width(road) + margin
		if road + gap <= start or road - gap >= to:
			continue
		if road - gap - start > 0.4:
			pieces.append([start, road - gap])
		start = road + gap
	if to - start > 0.4:
		pieces.append([start, to])
	return pieces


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


static func _in_first_city(point: Vector2) -> bool:
	return absf(point.x) <= LIMIT and absf(point.y) <= LIMIT


# The whole road network as a graph: the city grid plus everything beyond it.
static var _graph: AStar2D
static var _edges: Array = []


static func _build_graph() -> void:
	var lines: Array = []
	for road in ROADS:
		lines.append([Vector2(road, -LIMIT), Vector2(road, LIMIT)])
		lines.append([Vector2(-LIMIT, road), Vector2(LIMIT, road)])
	for segment in WorldData.segments():
		lines.append([segment[0], segment[1]])
	_graph = AStar2D.new()
	_edges = []
	var ids: Dictionary = {}
	for index in lines.size():
		var a: Vector2 = lines[index][0]
		var b: Vector2 = lines[index][1]
		# Split each road wherever another one touches or crosses it.
		var cuts: Array = [a, b]
		for other in lines.size():
			if other == index:
				continue
			var c: Vector2 = lines[other][0]
			var d: Vector2 = lines[other][1]
			if maxf(c.x, d.x) < minf(a.x, b.x) - 1.0 or minf(c.x, d.x) > maxf(a.x, b.x) + 1.0 or maxf(c.y, d.y) < minf(a.y, b.y) - 1.0 or minf(c.y, d.y) > maxf(a.y, b.y) + 1.0:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
			if hit != null:
				cuts.append(hit)
			for end in [c, d]:
				if WorldData.distance_to_segment(end, a, b) < 0.6:
					cuts.append(Geometry2D.get_closest_point_to_segment(end, a, b))
		cuts.sort_custom(func(x, y): return a.distance_squared_to(x) < a.distance_squared_to(y))
		var previous := -1
		for cut in cuts:
			var key := Vector2i((cut * 2.0).round())
			if not ids.has(key):
				ids[key] = ids.size()
				_graph.add_point(ids[key], cut)
			var id: int = ids[key]
			if previous >= 0 and previous != id and not _graph.are_points_connected(previous, id):
				_graph.connect_points(previous, id)
				_edges.append([previous, id])
			previous = id


## The nearest spot on any road, and the edge it sits on.
static func _snap(point: Vector2) -> Array:
	var best := point
	var best_edge: Array = []
	var best_distance := INF
	for edge in _edges:
		var at := Geometry2D.get_closest_point_to_segment(point, _graph.get_point_position(edge[0]), _graph.get_point_position(edge[1]))
		if point.distance_squared_to(at) < best_distance:
			best_distance = point.distance_squared_to(at)
			best = at
			best_edge = edge
	return [best, best_edge]


static func _drive_world(start: Vector2, target: Vector2) -> PackedVector2Array:
	if _graph == null:
		_build_graph()
	var from := _snap(start)
	var to := _snap(target)
	var first := _graph.get_available_point_id()
	_graph.add_point(first, from[0])
	var last := _graph.get_available_point_id()
	_graph.add_point(last, to[0])
	for end in from[1]:
		_graph.connect_points(first, end)
	for end in to[1]:
		_graph.connect_points(last, end)
	if from[1] == to[1]:
		_graph.connect_points(first, last)
	var found := _graph.get_point_path(first, last)
	_graph.remove_point(first)
	_graph.remove_point(last)
	var points := PackedVector2Array([from[0]])
	for point in found:
		_add(points, point)
	return points


# Kerb to kerb, following streets only.
static func drive(start: Vector2, target: Vector2) -> PackedVector2Array:
	if not _in_first_city(start) or not _in_first_city(target):
		return _drive_world(start, target)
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
