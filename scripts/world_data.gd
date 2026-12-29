extends RefCounted
class_name WorldData

# The single plan of the world beyond the first city. The builder, the maps, the
# GPS and the traffic all read from here. Metres; +x is east, +z is south.

const HALF := 620.0
const HIGHWAY_HALF := 470.0
const HIGHWAY_CORNER := 130.0
const HIGHWAY_WIDTH := 18.0
const ROAD_WIDTH := 9.0
const HIGHWAY_BOOST := 1.7

static var _loop := PackedVector2Array()
static var _segments: Array = []

# [name, kind, points]. Kinds: "road", "street", "dirt". The highway is separate.
const ROADS := [
	["Eastern Avenue", "road", [[176, 0], [470, 0]]],
	["Western Avenue", "road", [[-176, 0], [-470, 0]]],
	["North Road", "road", [[0, -176], [0, -470]]],
	["South Road", "road", [[100, 176], [100, 470]]],
	["Millbrook Road", "road", [[0, -320], [470, -320]]],
	["Summit Road", "road", [[-470, -320], [0, -320]]],
	["Aurora Road", "road", [[100, 330], [515, 330]]],
	["Greenfield Lane", "dirt", [[-320, 0], [-320, 260]]],
	["Farm Track", "dirt", [[-470, 170], [-240, 170]]],
	["Oko Village Road", "dirt", [[-320, 260], [-320, 370], [-100, 370], [-100, 470]]],
	# Maple Heights, the suburb.
	["Maple Drive", "street", [[-330, 0], [-330, -140]]],
	["Maple Crescent", "street", [[-330, -60], [-385, -60], [-385, -125], [-270, -125], [-270, -60], [-330, -60]]],
	# Ironside Works, the industrial estate.
	["Foundry Road", "street", [[360, 0], [360, -150]]],
	["Works Street", "street", [[300, -90], [430, -90]]],
	# Port Aurora, the harbour city.
	["Harbour Parade", "street", [[250, 330], [250, 280], [400, 280], [400, 330]]],
	["Lighthouse Street", "street", [[250, 330], [250, 390], [400, 390], [400, 330]]],
	["Sailors Row", "street", [[325, 280], [325, 390]]],
	# Highridge, the mountain city.
	["Cedar Rise", "street", [[-390, -320], [-390, -370], [-250, -370], [-250, -320]]],
	["Observatory Way", "street", [[-390, -320], [-390, -260], [-250, -260], [-250, -320]]],
	["Quarry Street", "street", [[-320, -370], [-320, -260]]],
	# Millbrook, the river town.
	["Mill Lane", "street", [[300, -320], [300, -370], [380, -370], [380, -320]]],
]
const SETTLEMENTS := [
	{"id": "aurora", "name": "PORT AURORA", "kind": "city", "centre": [325, 335], "half": [95, 75], "people": 14},
	{"id": "highridge", "name": "HIGHRIDGE", "kind": "city", "centre": [-320, -315], "half": [90, 75], "people": 14},
	{"id": "maple", "name": "MAPLE HEIGHTS", "kind": "suburb", "centre": [-327, -90], "half": [85, 62], "people": 8},
	{"id": "ironside", "name": "IRONSIDE WORKS", "kind": "industry", "centre": [360, -95], "half": [80, 68], "people": 6},
	{"id": "millbrook", "name": "MILLBROOK", "kind": "town", "centre": [340, -345], "half": [70, 50], "people": 8},
	{"id": "greenfield", "name": "GREENFIELD FARMS", "kind": "farm", "centre": [-355, 130], "half": [105, 110], "people": 5},
	{"id": "oko", "name": "OKO VILLAGE", "kind": "village", "centre": [-210, 370], "half": [95, 40], "people": 7},
]
# The river runs from the northern mountains to the sea in the east.
const RIVER := [[60, -620], [130, -520], [200, -420], [228, -260], [230, -90], [235, 90], [250, 170], [345, 225], [500, 235], [620, 235]]
const RIVER_WIDTH := 16.0
# [x, z, radius, height]
const MOUNTAINS := [
	[-570, -560, 95, 120], [-420, -570, 70, 75], [-285, -555, 62, 58], [-140, -535, 40, 40],
	[-580, -380, 80, 95], [-575, -200, 72, 60], [-565, 60, 60, 40], [-560, 320, 72, 55],
	[-520, 550, 60, 45], [-140, 560, 58, 34], [-140, -412, 44, 34], [-410, -400, 24, 26],
	[350, -560, 70, 55], [560, -540, 90, 80],
]
# The highway runs through the ridge on its northern side.
const TUNNEL := [[-190, -470], [-90, -470]]
const REST_STOPS := [
	{"name": "NORTH SERVICES", "at": [180, -504], "faces": 0.0},
	{"name": "EAST SERVICES", "at": [504, -170], "faces": -90.0},
	{"name": "SOUTH SERVICES", "at": [-20, 504], "faces": 180.0},
	{"name": "WEST SERVICES", "at": [-504, -110], "faces": 90.0},
]
# Numbered clockwise from the north.
const EXITS := [
	{"at": [0, -470], "name": "City Centre North"},
	{"at": [470, -320], "name": "Millbrook"},
	{"at": [470, 0], "name": "City Centre East"},
	{"at": [470, 330], "name": "Port Aurora"},
	{"at": [100, 470], "name": "City Centre South  •  Oko"},
	{"at": [-470, 170], "name": "Greenfield Farms"},
	{"at": [-470, 0], "name": "City Centre West"},
	{"at": [-470, -320], "name": "Highridge"},
]


static func v(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


static func points_of(road: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for pair in road:
		result.append(v(pair))
	return result


## The closed loop, clockwise, starting at the middle of the northern side.
static func highway() -> PackedVector2Array:
	if not _loop.is_empty():
		return _loop
	var points := PackedVector2Array([Vector2(0, -HIGHWAY_HALF)])
	var inner := HIGHWAY_HALF - HIGHWAY_CORNER
	var corners := [Vector2(inner, -inner), Vector2(inner, inner), Vector2(-inner, inner), Vector2(-inner, -inner)]
	for index in 4:
		var start := -PI / 2.0 + index * PI / 2.0
		for step in 9:
			points.append(corners[index] + Vector2.from_angle(start + step * PI / 16.0) * HIGHWAY_CORNER)
	points.append(Vector2(0, -HIGHWAY_HALF))
	_loop = points
	return points


## Every road segment as [a, b, width, kind], highway first.
static func segments() -> Array:
	if not _segments.is_empty():
		return _segments
	var result: Array = []
	var loop := highway()
	for index in loop.size() - 1:
		result.append([loop[index], loop[index + 1], HIGHWAY_WIDTH, "highway"])
	for road in ROADS:
		var points := points_of(road[2])
		var width := ROAD_WIDTH if road[1] != "dirt" else 6.0
		for index in points.size() - 1:
			result.append([points[index], points[index + 1], width, road[1]])
	# Slip roads so vehicles can join and leave the highway at an angle.
	for exit in EXITS:
		var node := v(exit.at)
		var inward := Vector2(-signf(node.x), 0) if absf(node.x) >= HIGHWAY_HALF else Vector2(0, -signf(node.y))
		var along := Vector2(inward.y, inward.x).abs()
		for side in [-1.0, 1.0]:
			result.append([node + inward * 34.0, node + along * side * 38.0, 6.0, "ramp"])
	_segments = result
	return result


static func distance_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b))


## True when a circle would cover any road, including the first city's streets.
static func near_road(point: Vector2, margin: float) -> bool:
	for segment in segments():
		if distance_to_segment(point, segment[0], segment[1]) < float(segment[2]) * 0.5 + margin:
			return true
	return false


static func near_river(point: Vector2, margin: float) -> bool:
	for index in RIVER.size() - 1:
		if distance_to_segment(point, v(RIVER[index]), v(RIVER[index + 1])) < RIVER_WIDTH * 0.5 + margin:
			return true
	return false


static func on_highway(point: Vector2) -> bool:
	var loop := highway()
	for index in loop.size() - 1:
		if distance_to_segment(point, loop[index], loop[index + 1]) < HIGHWAY_WIDTH * 0.5 + 1.0:
			return true
	return false


static func settlement_at(point: Vector2) -> Dictionary:
	for place in SETTLEMENTS:
		if absf(point.x - place.centre[0]) <= place.half[0] and absf(point.y - place.centre[1]) <= place.half[1]:
			return place
	return {}
