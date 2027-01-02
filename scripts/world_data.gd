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

# [name, kind, control points]. Kinds: "road", "street", "dirt". The highway is
# separate. Roads curve smoothly through their points, so every junction has to
# be one of the points of the road it joins.
const ROADS := [
	["Eastern Avenue", "road", [[176, 0], [205, 0], [260, 24], [310, 8], [360, 0], [415, -16], [470, 0]]],
	["Western Avenue", "road", [[-176, 0], [-205, 0], [-262, -22], [-320, 0], [-330, 0], [-378, 16], [-428, -8], [-470, 0]]],
	["North Road", "road", [[0, -176], [0, -205], [-30, -262], [0, -320], [32, -392], [0, -470]]],
	["South Road", "road", [[100, 176], [100, 205], [130, 265], [100, 330], [70, 402], [100, 470]]],
	["Millbrook Road", "road", [[0, -320], [70, -344], [140, -304], [215, -318], [265, -322], [300, -320], [340, -320], [380, -320], [425, -340], [470, -320]]],
	["Summit Road", "road", [[-470, -320], [-430, -304], [-390, -320], [-320, -320], [-250, -320], [-170, -354], [-85, -298], [0, -320]]],
	["Aurora Road", "road", [[100, 330], [160, 304], [215, 344], [250, 330], [325, 330], [400, 330], [455, 316], [515, 330]]],
	["Greenfield Lane", "dirt", [[-320, 0], [-306, 58], [-334, 115], [-320, 170], [-308, 218], [-320, 260]]],
	["Farm Track", "dirt", [[-470, 170], [-420, 158], [-370, 184], [-320, 170], [-278, 156], [-240, 170]]],
	["Oko Village Road", "dirt", [[-320, 260], [-336, 318], [-320, 370], [-285, 372], [-210, 370], [-135, 370], [-100, 370], [-120, 422], [-100, 470]]],
	# Maple Heights, the suburb.
	["Maple Drive", "street", [[-330, 0], [-321, -30], [-330, -60], [-339, -100], [-327, -134]]],
	["Maple Crescent", "street", [[-330, -60], [-358, -51], [-385, -70], [-393, -100], [-378, -125], [-327, -134], [-280, -124], [-268, -92], [-280, -62], [-305, -52], [-330, -60]]],
	# Ironside Works, the industrial estate.
	["Foundry Road", "street", [[360, 0], [350, -42], [360, -90], [370, -122], [360, -152]]],
	["Works Street", "street", [[298, -88], [328, -99], [360, -90], [396, -80], [430, -92]]],
	# Port Aurora, the harbour city.
	["Harbour Parade", "street", [[250, 330], [246, 300], [270, 279], [325, 272], [384, 281], [405, 304], [400, 330]]],
	["Lighthouse Street", "street", [[250, 330], [247, 368], [272, 391], [325, 385], [380, 393], [403, 366], [400, 330]]],
	["Sailors Row", "street", [[325, 272], [334, 300], [325, 330], [317, 358], [325, 385]]],
	# Highridge, the mountain city.
	["Cedar Rise", "street", [[-390, -320], [-399, -350], [-374, -374], [-320, -366], [-268, -377], [-245, -350], [-250, -320]]],
	["Observatory Way", "street", [[-390, -320], [-388, -290], [-374, -262], [-320, -268], [-262, -255], [-244, -290], [-250, -320]]],
	["Quarry Street", "street", [[-320, -366], [-311, -344], [-320, -320], [-329, -292], [-320, -268]]],
	# Millbrook, the river town.
	["Mill Lane", "street", [[300, -320], [295, -347], [310, -373], [340, -366], [372, -375], [385, -347], [380, -320]]],
	# Every far corner has a place to go, and a way to get there.
	["Infinity Stadium Road", "road", [[140, -304], [126, -278], [120, -261]]],
	["Sunridge Solar Farm Road", "dirt", [[70, -344], [84, -374], [93, -385]]],
	["Pinewood Camp Road", "dirt", [[-170, -354], [-182, -376], [-188, -382]]],
	["Blue Lake Road", "dirt", [[-85, -298], [-102, -266], [-114, -256]]],
	["Golden Orchard Road", "dirt", [[360, -152], [346, -188], [335, -199]]],
	["Riverside Sports Ground Road", "road", [[360, 0], [374, 38], [373, 54]]],
	["Sunrise Market Road", "dirt", [[-308, 218], [-240, 246], [-196, 240], [-173, 245]]],
	["Westside Scrapyard Road", "dirt", [[-262, -22], [-240, 24], [-228, 52], [-226, 59]]],
	["Breezy Wind Farm Road", "dirt", [[70, 402], [44, 412], [23, 405]]],
	["Eastfield Ranch Road", "dirt", [[470, -320], [512, -318], [529, -324]]],
	["King's Ruins Road", "dirt", [[470, 0], [512, 14], [534, 40]]],
	["Stonegate Quarry Road", "dirt", [[-100, 470], [-118, 494], [-196, 506], [-251, 535]]],
	["Fisherman's Cove Road", "dirt", [[100, 470], [116, 508], [146, 530], [156, 534]]],
	["Eagle Lookout Road", "dirt", [[-470, -320], [-504, -300], [-513, -276]]],
	["Ironwood Timber Yard Road", "dirt", [[-470, 170], [-506, 182], [-515, 198]]],
	["North Forest Lodge Road", "dirt", [[0, -470], [14, -508], [31, -529]]],
	["Commons Lane", "road", [[100, 205], [42, 195], [-40, 204], [-118, 208], [-174, 220], [-196, 240]]],
	["River Walk", "dirt", [[205, 0], [209, 56], [215, 120], [212, 186], [228, 250], [246, 300]]],
	["North River Walk", "dirt", [[205, 0], [201, -58], [196, -118], [201, -172], [181, -236], [165, -290], [140, -304]]],
]
# Gentle swings in the highway: [point on the plain loop, push, half length].
# They keep clear of exits, service areas and the tunnel.
const BENDS := [
	[Vector2(90, -470), Vector2(0, 30), 60.0], [Vector2(300, -470), Vector2(0, -16), 80.0],
	[Vector2(-270, -470), Vector2(0, 34), 68.0],
	[Vector2(470, -245), Vector2(-30, 0), 52.0], [Vector2(470, -85), Vector2(22, 0), 68.0],
	[Vector2(470, 165), Vector2(-40, 0), 130.0], [Vector2(470, 405), Vector2(14, 0), 45.0],
	[Vector2(230, 470), Vector2(0, 30), 100.0], [Vector2(40, 470), Vector2(0, -24), 45.0],
	[Vector2(-230, 470), Vector2(0, -42), 90.0],
	[Vector2(-470, 325), Vector2(36, 0), 115.0], [Vector2(-470, 85), Vector2(-20, 0), 68.0],
	[Vector2(-470, -215), Vector2(40, 0), 85.0],
]
const SETTLEMENTS := [
	{"id": "aurora", "name": "PORT AURORA", "kind": "city", "centre": [325, 335], "half": [95, 75], "people": 20},
	{"id": "highridge", "name": "HIGHRIDGE", "kind": "city", "centre": [-320, -315], "half": [90, 75], "people": 20},
	{"id": "maple", "name": "MAPLE HEIGHTS", "kind": "suburb", "centre": [-327, -90], "half": [85, 62], "people": 13},
	{"id": "ironside", "name": "IRONSIDE WORKS", "kind": "industry", "centre": [360, -95], "half": [80, 68], "people": 11},
	{"id": "millbrook", "name": "MILLBROOK", "kind": "town", "centre": [340, -345], "half": [70, 50], "people": 13},
	{"id": "greenfield", "name": "GREENFIELD FARMS", "kind": "farm", "centre": [-355, 130], "half": [105, 110], "people": 9},
	{"id": "oko", "name": "OKO VILLAGE", "kind": "village", "centre": [-210, 370], "half": [95, 40], "people": 11},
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


## A smooth road through these points. Handles are a third of each gap, so the
## curve never loops back on itself.
static func points_of(road: Array) -> PackedVector2Array:
	var control := PackedVector2Array()
	for pair in road:
		control.append(v(pair))
	var last := control.size() - 1
	var closed := control[0].distance_to(control[last]) < 0.1
	var tangents := PackedVector2Array()
	for index in control.size():
		var before := control[maxi(index - 1, 0)]
		var after := control[mini(index + 1, last)]
		if closed and (index == 0 or index == last):
			before = control[last - 1]
			after = control[1]
		tangents.append((after - before).normalized())
	var result := PackedVector2Array([control[0]])
	for index in last:
		var a := control[index]
		var b := control[index + 1]
		var reach := a.distance_to(b) / 3.0
		var steps := maxi(1, ceili(a.distance_to(b) / 9.0))
		for step in range(1, steps + 1):
			result.append(a.bezier_interpolate(a + tangents[index] * reach, b - tangents[index + 1] * reach, b, float(step) / steps))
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
	var curved := PackedVector2Array()
	for index in points.size() - 1:
		var steps := maxi(1, ceili(points[index].distance_to(points[index + 1]) / 12.0))
		for step in steps:
			var at := points[index].lerp(points[index + 1], float(step) / steps)
			var moved := at
			for bend in BENDS:
				var away: float = at.distance_to(bend[0])
				if away < float(bend[2]):
					moved += (bend[1] as Vector2) * pow(cos(PI * 0.5 * away / float(bend[2])), 2.0)
			curved.append(moved)
	curved.append(curved[0])
	_loop = curved
	return curved


## Where on the loop is nearest this spot, as [distance along it, direction there].
static func along_highway(point: Vector2) -> Array:
	var loop := highway()
	var best := INF
	var result: Array = [0.0, Vector2.RIGHT]
	var travelled := 0.0
	for index in loop.size() - 1:
		var at := Geometry2D.get_closest_point_to_segment(point, loop[index], loop[index + 1])
		if point.distance_to(at) < best:
			best = point.distance_to(at)
			result = [travelled + loop[index].distance_to(at), (loop[index + 1] - loop[index]).normalized()]
		travelled += loop[index].distance_to(loop[index + 1])
	return result


## The point this far round the loop, as [position, direction].
static func on_loop(distance: float) -> Array:
	var loop := highway()
	var total := 0.0
	for index in loop.size() - 1:
		total += loop[index].distance_to(loop[index + 1])
	var left := fposmod(distance, total)
	for index in loop.size() - 1:
		var length := loop[index].distance_to(loop[index + 1])
		if left <= length:
			var along := (loop[index + 1] - loop[index]).normalized()
			return [loop[index] + along * left, along]
		left -= length
	return [loop[0], Vector2.RIGHT]


## The ragged outline of a mountain; `scale` 1 is its foot.
static func mountain_factor(index: int, angle: float) -> float:
	return 1.0 + 0.13 * sin(angle * 3.0 + index * 1.7) + 0.08 * sin(angle * 5.0 + index * 2.9) + 0.05 * sin(angle * 9.0 + index)


static func mountain_outline(index: int, scale: float = 1.0, steps: int = 28) -> PackedVector2Array:
	var mountain: Array = MOUNTAINS[index]
	var points := PackedVector2Array()
	for step in steps:
		var angle := TAU * step / steps
		points.append(Vector2(mountain[0], mountain[1]) + Vector2.from_angle(angle) * float(mountain[2]) * scale * mountain_factor(index, angle))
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
