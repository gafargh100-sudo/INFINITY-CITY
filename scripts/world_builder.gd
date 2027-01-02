extends Node3D

# Builds everything beyond the first city from WorldData: countryside, river,
# mountains, roads, the highway with its signs and service areas, and the new
# settlements. Settlements are only drawn, and only peopled, when you are near.

const MATERIALS = preload("res://scripts/material_library.gd")
const DECOR = preload("res://scripts/interior_decor.gd")
const MAP_SCRIPT = preload("res://scripts/map_view.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const PEOPLE = preload("res://scripts/people.gd")
const DRAW_RANGE := 420.0
const PEOPLE_IN := 170.0
const PEOPLE_OUT := 240.0
const CHIMNEYS: Array[Vector2] = [Vector2(402, -140), Vector2(418, -140)]
const TANKS: Array[Vector2] = [Vector2(312, -135), Vector2(328, -135)]

signal built

var is_built := false
var settlements: Dictionary = {}
var residents: Dictionary = {}
var building_spots: Array[Vector2] = []
var tractors: Array = []
var _rng := RandomNumberGenerator.new()
var _materials: Dictionary = {}
var _refresh := 0.0


func _ready() -> void:
	_rng.seed = 20261229
	await Breather.rest(self)
	_build_land()
	await Breather.rest(self)
	_build_roads()
	await Breather.rest(self)
	_build_river()
	await Breather.rest(self)
	_build_sea()
	await Breather.rest(self)
	await _build_mountains()
	await Breather.rest(self)
	_build_tunnel()
	await Breather.rest(self)
	_build_exits()
	for stop in WorldData.REST_STOPS:
		await Breather.rest(self)
		_build_rest_stop(stop)
	for place in WorldData.SETTLEMENTS:
		await Breather.rest(self)
		BootLog.mark("village " + str(place.id))
		_build_settlement(place)
	for place in WorldPlaces.PLACES:
		await Breather.rest(self)
		BootLog.mark("place " + str(place.id))
		var region := Node3D.new()
		region.name = str(place.id).to_pascal_case()
		add_child(region)
		settlements[place.id] = region
		WorldPlaces.build(region, place)
	await Breather.rest(self)
	await _build_countryside()
	await Breather.rest(self)
	await _build_scenery()
	is_built = true
	built.emit()


func _flat(color: Color, roughness := 0.85) -> StandardMaterial3D:
	var key := "%s:%.2f" % [color.to_html(), roughness]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		_materials[key] = material
	return _materials[key]


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material, turn := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation.y = turn
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, turn := 0.0) -> MeshInstance3D:
	var box := Shapes.box(size)
	return _mesh(parent, box, at, material, turn)


func _solid(parent: Node3D, size: Vector3, at: Vector3, turn := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation.y = turn
	parent.add_child(body)
	return body


func _many(parent: Node3D, mesh: Mesh, transforms: Array, material: Material, range_end := 0.0) -> void:
	if transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	instance.visibility_range_end = range_end
	parent.add_child(instance)


func _text(parent: Node3D, text: String, at: Vector3, turn: float, size := 96, color := Color.WHITE) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.012
	label.modulate = color
	label.position = at
	label.rotation.y = turn
	label.double_sided = false
	label.visibility_range_end = 160.0
	parent.add_child(label)


func _build_land() -> void:
	var half := WorldData.HALF
	# One floor under everything; the first city keeps its own surface on top.
	_solid(self, Vector3(half * 2.0, 0.2, half * 2.0), Vector3(0, -0.1, 0)).name = "Countryside"
	var grass := _flat(Color(0.24, 0.36, 0.18), 1.0)
	var inner := 182.0
	for piece in [[Vector2(-half, -half), Vector2(half, -inner)], [Vector2(-half, inner), Vector2(half, half)], [Vector2(-half, -inner), Vector2(-inner, inner)], [Vector2(inner, -inner), Vector2(half, inner)]]:
		var plane := PlaneMesh.new()
		plane.size = piece[1] - piece[0]
		var centre: Vector2 = (piece[0] + piece[1]) * 0.5
		_mesh(self, plane, Vector3(centre.x, -0.015, centre.y), grass)
	for side in [-1.0, 1.0]:
		_solid(self, Vector3(1.0, 8.0, half * 2.0), Vector3(side * half, 4.0, 0))
		_solid(self, Vector3(half * 2.0, 8.0, 1.0), Vector3(0, 4.0, side * half))


func _strip(a: Vector2, b: Vector2, width: float, height: float, material: Material, parent: Node3D = null) -> void:
	var middle := (a + b) * 0.5
	_box(parent if parent != null else self, Vector3(width, 0.04, a.distance_to(b) + width * 0.3), Vector3(middle.x, height, middle.y), material, atan2(b.x - a.x, b.y - a.y))


func _build_roads() -> void:
	var asphalt := _flat(Color(0.13, 0.14, 0.15), 0.9)
	var dirt := _flat(Color(0.42, 0.32, 0.2), 1.0)
	var paint := _flat(Color(0.92, 0.9, 0.8), 0.7)
	var rail := _flat(Color(0.65, 0.68, 0.7), 0.4)
	var dashes: Array = []
	var posts: Array = []
	var count := 0
	for segment in WorldData.segments():
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		# Slightly different heights stop overlapping roads from flickering.
		count += 1
		_strip(a, b, segment[2], 0.02 + 0.0015 * (count % 7), dirt if segment[3] == "dirt" else asphalt)
		if segment[3] in ["dirt", "ramp"]:
			continue
		var along := (b - a).normalized()
		var right := Vector2(-along.y, along.x)
		var turn := atan2(along.x, along.y)
		var basis := Basis(Vector3.UP, turn)
		var lines: Array = [0.0] if segment[3] != "highway" else [-4.5, 4.5]
		var step := 3.0
		while step < a.distance_to(b):
			for offset in lines:
				var at: Vector2 = a + along * step + right * float(offset)
				dashes.append(Transform3D(basis, Vector3(at.x, 0.05, at.y)))
			if segment[3] == "highway":
				for side in [-1.0, 1.0]:
					var at: Vector2 = a + along * step + right * side * (float(segment[2]) * 0.5 + 0.4)
					# Leave gaps in the barrier where anything joins.
					if not _joins_highway(at):
						posts.append(Transform3D(basis, Vector3(at.x, 0.55, at.y)))
			step += 6.0
		if segment[3] == "highway":
			# Solid central line separating the two directions.
			_strip(a, b, 0.5, 0.045, _flat(Color(0.9, 0.72, 0.2)))
	var dash := Shapes.box(Vector3(0.18, 0.02, 2.4))
	_many(self, dash, dashes, paint)
	var barrier := Shapes.box(Vector3(0.15, 0.5, 4.2))
	_many(self, barrier, posts, rail)


func _joins_highway(point: Vector2) -> bool:
	for exit in WorldData.EXITS:
		if point.distance_to(WorldData.v(exit.at)) < 48.0:
			return true
	for stop in WorldData.REST_STOPS:
		if point.distance_to(WorldData.v(stop.at)) < 48.0:
			return true
	return false


func _build_river() -> void:
	var water := _flat(Color(0.1, 0.34, 0.5, 1.0), 0.1)
	var concrete := _flat(Color(0.6, 0.6, 0.58))
	for index in WorldData.RIVER.size() - 1:
		var a := WorldData.v(WorldData.RIVER[index])
		var b := WorldData.v(WorldData.RIVER[index + 1])
		_strip(a, b, WorldData.RIVER_WIDTH, 0.01, water)
		var along := (b - a).normalized()
		var right := Vector2(-along.y, along.x)
		var turn := atan2(along.x, along.y)
		var step := 2.0
		while step < a.distance_to(b):
			for side in [-1.0, 1.0]:
				var at: Vector2 = a + along * step + right * side * (WorldData.RIVER_WIDTH * 0.5)
				# The bank is fenced everywhere except where a road crosses.
				if not WorldData.near_road(at, 1.8):
					_box(self, Vector3(0.5, 0.6, 4.1), Vector3(at.x, 0.3, at.y), concrete, turn).visibility_range_end = 220.0
					_solid(self, Vector3(0.5, 2.0, 4.1), Vector3(at.x, 1.0, at.y), turn)
			step += 4.0
	# Bridge rails where each road crosses. They follow the road round its bend.
	var segments := WorldData.segments()
	for number in segments.size():
		var segment: Array = segments[number]
		if segment[3] == "ramp":
			continue
		for index in WorldData.RIVER.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(segment[0], segment[1], WorldData.v(WorldData.RIVER[index]), WorldData.v(WorldData.RIVER[index + 1]))
			if hit == null:
				continue
			var reach := WorldData.RIVER_WIDTH * 0.5 + 4.0
			for direction in [-1, 1]:
				_bridge_rails(segments, number, hit, direction, reach, concrete)


# Walks the road from the crossing and rails both edges, piece by piece.
func _bridge_rails(segments: Array, number: int, from: Vector2, direction: int, reach: float, concrete: Material) -> void:
	var left := reach
	var at := from
	var width: float = segments[number][2]
	while left > 0.1 and number >= 0 and number < segments.size():
		var segment: Array = segments[number]
		var end: Vector2 = segment[1] if direction > 0 else segment[0]
		var step := minf(left, at.distance_to(end))
		if step > 0.05:
			var along := (end - at).normalized()
			var right := Vector2(-along.y, along.x)
			var turn := atan2(along.x, along.y)
			var middle := at + along * step * 0.5
			for side in [-1.0, 1.0]:
				var spot: Vector2 = middle + right * side * (width * 0.5 + 0.5)
				_box(self, Vector3(0.35, 1.1, step), Vector3(spot.x, 0.55, spot.y), concrete, turn)
				_solid(self, Vector3(0.35, 1.6, step), Vector3(spot.x, 0.8, spot.y), turn)
				if left - step <= 0.1:
					var pillar: Vector2 = at + along * step + right * side * (width * 0.5 + 0.8)
					_box(self, Vector3(0.9, 2.4, 0.9), Vector3(pillar.x, 1.2, pillar.y), concrete, turn)
		left -= step
		at = end
		number += direction
		if number < 0 or number >= segments.size():
			break
		var next: Vector2 = segments[number][0] if direction > 0 else segments[number][1]
		if next.distance_to(at) > 0.2:
			break


func _build_sea() -> void:
	var water := _flat(Color(0.08, 0.3, 0.46), 0.08)
	_box(self, Vector3(100.0, 0.04, 420.0), Vector3(572, 0.012, 330), water)
	var timber := _flat(Color(0.45, 0.32, 0.2))
	for z in [150.0, 300.0, 362.0, 500.0]:
		# Piers with room to walk out over the water.
		_box(self, Vector3(34.0, 0.2, 5.0), Vector3(539, 0.1, z), timber)
	# A fence along the shore, open at the piers. Swimming comes later.
	var z := 122.0
	while z < 540.0:
		if absf(z - 150.0) > 3.0 and absf(z - 300.0) > 3.0 and absf(z - 362.0) > 3.0 and absf(z - 500.0) > 3.0:
			_solid(self, Vector3(0.6, 2.0, 4.0), Vector3(522, 1.0, z))
			_box(self, Vector3(0.5, 0.5, 4.0), Vector3(522, 0.25, z), _flat(Color(0.6, 0.6, 0.58))).visibility_range_end = 200.0
		z += 4.0
	for z_pier in [150.0, 300.0, 362.0, 500.0]:
		for side in [-2.7, 2.7]:
			_solid(self, Vector3(34.0, 1.2, 0.3), Vector3(539, 0.6, z_pier + side))
		_solid(self, Vector3(0.3, 1.2, 5.6), Vector3(556.2, 0.6, z_pier))
	# Lighthouse, cranes and stacked containers make the harbour.
	var white := _flat(Color(0.95, 0.95, 0.92))
	var red := _flat(Color(0.75, 0.15, 0.12))
	for level in 6:
		var ring := CylinderMesh.new()
		ring.top_radius = 3.2 - level * 0.3
		ring.bottom_radius = 3.5 - level * 0.3
		ring.height = 4.0
		_mesh(self, ring, Vector3(510, 2.0 + level * 4.0, 430), white if level % 2 == 0 else red)
	_solid(self, Vector3(6, 24, 6), Vector3(510, 12, 430))
	var lamp := _flat(Color(1.0, 0.95, 0.6))
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.85, 0.4)
	_box(self, Vector3(2.4, 2.0, 2.4), Vector3(510, 25.0, 430), lamp)
	for z_crane in [270.0, 390.0]:
		var yellow := _flat(Color(0.95, 0.7, 0.1))
		_box(self, Vector3(1.6, 26.0, 1.6), Vector3(514, 13.0, z_crane), yellow)
		_box(self, Vector3(28.0, 1.2, 1.2), Vector3(524, 26.0, z_crane), yellow)
		_solid(self, Vector3(1.6, 26.0, 1.6), Vector3(514, 13.0, z_crane))
	for index in 36:
		var at := Vector3(493.0 + (index % 3) * 3.2, 1.3 + (index / 18) * 2.6, 240.0 + (index % 18 / 3) * 7.0)
		_box(self, Vector3(2.8, 2.5, 6.4), at, _flat(Color.from_hsv(fmod(index * 0.17, 1.0), 0.65, 0.65)))
		_solid(self, Vector3(2.8, 2.5, 6.4), at)


# Ragged, ridged peaks: each is a ring mesh with an uneven foot, a second
# shoulder to one side, and rock or snow coloured by height.
func _build_mountains() -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	for index in WorldData.MOUNTAINS.size():
		await Breather.rest(self)
		var mountain: Array = WorldData.MOUNTAINS[index]
		var radius := float(mountain[2])
		var height := float(mountain[3])
		var at := Vector3(mountain[0], 0, mountain[1])
		_mesh(self, _peak(index, radius, height, height), at, material)
		var shoulder := Vector2.from_angle(index * 2.4) * radius * 0.38
		_mesh(self, _peak(index + 5, radius * 0.55, height * 0.68, height), at + Vector3(shoulder.x, 0, shoulder.y), material)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius * 0.8
		cylinder.height = 12.0
		shape.shape = cylinder
		body.add_child(shape)
		body.position = Vector3(at.x, 6.0, at.z)
		add_child(body)


func _peak(seed_index: int, radius: float, height: float, tallest: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 28
	const RINGS := 7
	var grid: Array = []
	for ring in RINGS + 1:
		var t := float(ring) / RINGS
		var row: Array = []
		for side in SIDES:
			var angle := TAU * side / SIDES
			var spread := radius * pow(1.0 - t, 1.15) * WorldData.mountain_factor(seed_index + ring / 3, angle)
			var lift := height * t * (1.0 + 0.12 * sin(angle * 4.0 + seed_index + ring * 2.0) * sin(t * PI))
			row.append(Vector3(cos(angle) * spread, lift, sin(angle) * spread))
		grid.append(row)
	for ring in RINGS:
		for side in SIDES:
			var next := (side + 1) % SIDES
			for corner in [[ring, side], [ring, next], [ring + 1, next], [ring, side], [ring + 1, next], [ring + 1, side]]:
				var point: Vector3 = grid[corner[0]][corner[1]]
				var colour := Color(0.2, 0.31, 0.17).lerp(Color(0.38, 0.34, 0.29), clampf(point.y / 34.0, 0.0, 1.0))
				if tallest > 60.0 and point.y > tallest * 0.68:
					colour = Color(0.94, 0.95, 0.98)
				surface.set_color(colour)
				surface.set_smooth_group(-1)
				surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()


func _build_tunnel() -> void:
	var a := WorldData.v(WorldData.TUNNEL[0])
	var b := WorldData.v(WorldData.TUNNEL[1])
	var middle := (a + b) * 0.5
	var length := a.distance_to(b)
	var stone := _flat(Color(0.4, 0.39, 0.37))
	var green := _flat(Color(0.2, 0.3, 0.17), 1.0)
	var lamp := _flat(Color(1.0, 0.85, 0.55))
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.75, 0.35)
	var wall := WorldData.HIGHWAY_WIDTH * 0.5 + 1.5
	for side in [-1.0, 1.0]:
		var z: float = middle.y + side * wall
		_box(self, Vector3(length, 8.0, 1.0), Vector3(middle.x, 4.0, z), stone)
		_solid(self, Vector3(length, 8.0, 1.0), Vector3(middle.x, 4.0, z))
		# The hillside leaning against each wall.
		var slope := _box(self, Vector3(length, 1.0, 15.0), Vector3(middle.x, 4.6, z + side * 5.8), green)
		slope.rotation.x = side * 0.75
		_solid(self, Vector3(length, 8.0, 9.0), Vector3(middle.x, 4.0, z + side * 5.0))
	_box(self, Vector3(length, 1.0, wall * 2.0 + 1.0), Vector3(middle.x, 8.5, middle.y), stone)
	_box(self, Vector3(length - 4.0, 3.0, wall * 2.0 - 2.0), Vector3(middle.x, 10.3, middle.y), green)
	var step := 8.0
	while step < length:
		_box(self, Vector3(1.6, 0.15, 0.6), Vector3(a.x + step, 7.9, middle.y), lamp)
		step += 12.0
	_text(self, "RIDGE TUNNEL", Vector3(a.x - 0.3, 9.3, middle.y), -PI / 2.0, 140)
	_text(self, "RIDGE TUNNEL", Vector3(b.x + 0.3, 9.3, middle.y), PI / 2.0, 140)


func _build_exits() -> void:
	var metal := _flat(Color(0.35, 0.38, 0.42), 0.4)
	var panel := _flat(Color(0.03, 0.3, 0.17), 0.6)
	for index in WorldData.EXITS.size():
		var exit: Dictionary = WorldData.EXITS[index]
		var node := WorldData.v(exit.at)
		var here: float = WorldData.along_highway(node)[0]
		for direction in [-1.0, 1.0]:
			# A gantry a little before the exit, facing the traffic coming to it.
			var spot := WorldData.on_loop(here - direction * 62.0)
			var at: Vector2 = spot[0]
			var along: Vector2 = spot[1]
			var right := Vector2(-along.y, along.x)
			var turn := atan2(-along.x * direction, -along.y * direction)
			for side in [-1.0, 1.0]:
				var post: Vector2 = at + right * side * (WorldData.HIGHWAY_WIDTH * 0.5 + 1.2)
				_box(self, Vector3(0.45, 8.0, 0.45), Vector3(post.x, 4.0, post.y), metal)
				_solid(self, Vector3(0.45, 8.0, 0.45), Vector3(post.x, 4.0, post.y))
			_box(self, Vector3(WorldData.HIGHWAY_WIDTH + 2.4, 0.3, 0.3), Vector3(at.x, 8.0, at.y), metal, turn)
			_box(self, Vector3(9.5, 2.4, 0.2), Vector3(at.x, 7.0, at.y), panel, turn)
			var front: Vector2 = at - along * direction * 0.15
			_text(self, "EXIT %d\n%s" % [index + 1, exit.name], Vector3(front.x, 7.0, front.y), turn, 80)


func _build_rest_stop(stop: Dictionary) -> void:
	var root := Node3D.new()
	root.name = str(stop.name).to_pascal_case()
	var at := WorldData.v(stop.at)
	root.position = Vector3(at.x, 0, at.y)
	# Local +z faces away from the highway.
	root.rotation.y = deg_to_rad(float(stop.faces)) + PI
	add_child(root)
	_box(root, Vector3(58, 0.04, 34), Vector3(0, 0.03, 4), _flat(Color(0.2, 0.21, 0.23)))
	var white := _flat(Color(0.92, 0.93, 0.95))
	var red := _flat(Color(0.8, 0.12, 0.1))
	_box(root, Vector3(20, 0.6, 10), Vector3(-12, 5.2, -1), white)
	_box(root, Vector3(20.4, 0.25, 10.4), Vector3(-12, 4.85, -1), red)
	for x in [-20.0, -12.0, -4.0]:
		_box(root, Vector3(0.45, 5.0, 0.45), Vector3(x, 2.5, -1), white)
		_box(root, Vector3(1.0, 1.7, 0.7), Vector3(x + 1.5, 0.85, -1), red)
		_box(root, Vector3(0.7, 0.45, 0.72), Vector3(x + 1.5, 1.35, -1), _flat(Color(0.1, 0.12, 0.14), 0.2))
		_solid(root, Vector3(2.4, 2.4, 0.9), Vector3(x + 0.7, 1.2, -1))
	_box(root, Vector3(16, 4.2, 9), Vector3(14, 2.1, 9), _flat(Color(0.75, 0.62, 0.45)))
	_box(root, Vector3(16.6, 0.4, 9.6), Vector3(14, 4.4, 9), _flat(Color(0.25, 0.2, 0.18)))
	_box(root, Vector3(10, 2.4, 0.12), Vector3(14, 1.5, 4.45), _flat(Color(0.35, 0.55, 0.7), 0.1))
	_solid(root, Vector3(16, 4.4, 9), Vector3(14, 2.2, 9))
	_box(root, Vector3(0.5, 9.0, 0.5), Vector3(26, 4.5, -10), white)
	_box(root, Vector3(7.0, 3.0, 0.4), Vector3(26, 9.5, -10), _flat(Color(0.05, 0.2, 0.45)))
	_text(root, "%s\nFUEL  •  REPAIR  •  RESPRAY" % stop.name, Vector3(26, 9.5, -10.3), PI, 64)
	# The forecourt under the canopy is the repair and respray bay.
	GasStation.add_bay(root, Vector3(-16, 0, 3))
	GasStation.add_bay(root, Vector3(-6, 0, 3))


# --- Settlements ---

const STYLES := {
	"aurora": {"walls": [Color(0.94, 0.93, 0.88), Color(0.55, 0.78, 0.8), Color(0.93, 0.8, 0.6), Color(0.9, 0.62, 0.5)], "roof": Color(0.15, 0.42, 0.48), "shape": "flat", "floors": [2, 4]},
	"highridge": {"walls": [Color(0.5, 0.49, 0.46), Color(0.45, 0.32, 0.22), Color(0.6, 0.57, 0.5)], "roof": Color(0.2, 0.22, 0.28), "shape": "gable", "floors": [2, 3]},
	"millbrook": {"walls": [Color(0.65, 0.3, 0.22), Color(0.72, 0.45, 0.3), Color(0.85, 0.78, 0.65)], "roof": Color(0.35, 0.14, 0.1), "shape": "gable", "floors": [1, 2]},
	"maple": {"walls": [Color(0.96, 0.82, 0.62), Color(0.7, 0.84, 0.72), Color(0.86, 0.72, 0.84), Color(0.94, 0.94, 0.9)], "roof": Color(0.5, 0.22, 0.18), "shape": "gable", "floors": [1, 2]},
	"ironside": {"walls": [Color(0.55, 0.57, 0.6), Color(0.62, 0.38, 0.25), Color(0.35, 0.45, 0.55)], "roof": Color(0.25, 0.26, 0.28), "shape": "flat", "floors": [2, 2]},
	"greenfield": {"walls": [Color(0.66, 0.16, 0.12), Color(0.9, 0.88, 0.8)], "roof": Color(0.25, 0.27, 0.3), "shape": "gable", "floors": [1, 1]},
	"oko": {"walls": [Color(0.72, 0.52, 0.34), Color(0.82, 0.68, 0.45), Color(0.55, 0.7, 0.6)], "roof": Color(0.56, 0.42, 0.18), "shape": "cone", "floors": [1, 1]},
}


func _clear_for_building(point: Vector2, radius: float) -> bool:
	if WorldData.near_road(point, radius) or WorldData.near_river(point, radius):
		return false
	for other in building_spots:
		if point.distance_to(other) < radius * 2.0 + 2.0:
			return false
	for location in MAP_SCRIPT.LOCATIONS:
		if bool(location.get("venue", false)) and point.distance_to(location.building_position) < radius + 12.0:
			return false
		if point.distance_to(location.position) < radius + 3.0:
			return false
	for job in WorldJobs.JOBS.values():
		for pair in job.points:
			if point.distance_to(WorldData.v(pair)) < radius + 2.5:
				return false
	for mountain in WorldData.MOUNTAINS:
		if point.distance_to(Vector2(mountain[0], mountain[1])) < float(mountain[2]) + radius:
			return false
	return true


func _house(parent: Node3D, at: Vector2, face: float, style: Dictionary, windows: Array) -> void:
	var floors := _rng.randi_range(style.floors[0], style.floors[1])
	var width := _rng.randf_range(7.5, 9.0)
	var height := floors * 3.0
	var basis := Basis(Vector3.UP, face)
	var centre := Vector3(at.x, 0, at.y)
	var wall: Color = style.walls[_rng.randi() % style.walls.size()]
	_box(parent, Vector3(width, height, 7.5), centre + Vector3(0, height * 0.5, 0), _flat(wall), face)
	_solid(parent, Vector3(width, height, 7.5), centre + Vector3(0, height * 0.5, 0), face)
	var roof := _flat(style.roof)
	match str(style.shape):
		"flat":
			_box(parent, Vector3(width + 0.5, 0.45, 8.0), centre + Vector3(0, height + 0.2, 0), roof, face)
		"gable":
			var prism := PrismMesh.new()
			prism.size = Vector3(width + 0.8, 2.6, 8.2)
			_mesh(parent, prism, centre + Vector3(0, height + 1.3, 0), roof, face)
		"cone":
			var cone := CylinderMesh.new()
			cone.bottom_radius = width * 0.72
			cone.top_radius = 0.1
			cone.height = 2.8
			cone.radial_segments = 10
			_mesh(parent, cone, centre + Vector3(0, height + 1.4, 0), roof)
	# A door on the street side, windows either side of it and above.
	_box(parent, Vector3(1.3, 2.2, 0.12), centre + basis * Vector3(0, 1.1, 3.78), _flat(Color(0.25, 0.15, 0.09)), face)
	for level in floors:
		for x in [-2.6, 0.0, 2.6]:
			if level == 0 and is_zero_approx(x):
				continue
			windows.append(Transform3D(basis, centre + basis * Vector3(x, 1.7 + level * 3.0, 3.78)))


func _build_settlement(place: Dictionary) -> void:
	var region := NavigationRegion3D.new()
	region.name = "Settlement_" + str(place.id)
	add_child(region)
	settlements[place.id] = region
	var centre := WorldData.v(place.centre)
	var half := WorldData.v(place.half)
	# A floor of its own, so the walkable area can be worked out for this place only.
	_solid(region, Vector3(half.x * 2.0, 0.2, half.y * 2.0), Vector3(centre.x, -0.1, centre.y))
	var style: Dictionary = STYLES[place.id]
	var windows: Array = []
	# Keep buildings off the chimneys and tanks.
	if place.id == "ironside":
		building_spots.append_array(CHIMNEYS + TANKS)
	if place.id == "maple":
		for x in [-9.0, 9.0]:
			for z in [-9.0, 9.0]:
				building_spots.append(Vector2(-300 + x, -95 + z))
	for road in WorldData.ROADS:
		var points := WorldData.points_of(road[2])
		var width := WorldData.ROAD_WIDTH if road[1] != "dirt" else 6.0
		var step := 9.0
		var travelled := 0.0
		for index in points.size() - 1:
			var length := points[index].distance_to(points[index + 1])
			var along := (points[index + 1] - points[index]).normalized()
			var right := Vector2(-along.y, along.x)
			while step < travelled + length:
				for side in [-1.0, 1.0]:
					var at: Vector2 = points[index] + along * (step - travelled) + right * side * (width * 0.5 + _rng.randf_range(8.5, 11.0))
					if absf(at.x - centre.x) < half.x and absf(at.y - centre.y) < half.y and _clear_for_building(at, 5.6):
						building_spots.append(at)
						var toward: Vector2 = -right * side
						_house(region, at, atan2(toward.x, toward.y), style, windows)
				step += 12.0
			travelled += length
	var pane := Shapes.box(Vector3(1.2, 1.3, 0.08))
	_many(region, pane, windows, _flat(Color(0.16, 0.3, 0.42), 0.12))
	_landmarks(region, str(place.id))
	_text(region, "WELCOME TO\n%s" % place.name, Vector3(centre.x, 6.0, centre.y - half.y - 2.0), PI, 120, Color(1.0, 0.9, 0.6))
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# Car barriers are not walls to people on foot.
	nav.geometry_collision_mask = 0xFFFFFFFF & ~BuildingBlocks.LAYER
	nav.agent_radius = 0.5
	nav.agent_height = 2.0
	nav.cell_size = 0.5
	nav.cell_height = 0.25
	nav.filter_baking_aabb = AABB(Vector3(centre.x - half.x, -1, centre.y - half.y), Vector3(half.x * 2.0, 2.5, half.y * 2.0))
	region.navigation_mesh = nav
	region.bake_navigation_mesh(true)


func _landmarks(parent: Node3D, id: String) -> void:
	match id:
		"highridge":
			var drum := CylinderMesh.new()
			drum.top_radius = 7.0
			drum.bottom_radius = 7.0
			drum.height = 8.0
			_mesh(parent, drum, Vector3(-412, 4, -292), _flat(Color(0.82, 0.83, 0.85)))
			var dome := SphereMesh.new()
			dome.radius = 7.2
			dome.height = 14.4
			_mesh(parent, dome, Vector3(-412, 8, -292), _flat(Color(0.7, 0.74, 0.8), 0.25))
			_box(parent, Vector3(1.6, 1.6, 9.0), Vector3(-412, 14, -288), _flat(Color(0.2, 0.22, 0.25))).rotation.x = -0.6
			_solid(parent, Vector3(13, 10, 13), Vector3(-412, 5, -292))
		"millbrook":
			var tower := CylinderMesh.new()
			tower.top_radius = 2.4
			tower.bottom_radius = 3.6
			tower.height = 12.0
			_mesh(parent, tower, Vector3(397, 6, -345), _flat(Color(0.88, 0.84, 0.74)))
			_solid(parent, Vector3(6, 12, 6), Vector3(397, 6, -345))
			for blade in 4:
				var arm := _box(parent, Vector3(0.9, 8.0, 0.15), Vector3(397, 11, -341.2), _flat(Color(0.45, 0.3, 0.2)))
				arm.rotation.z = blade * PI / 2.0 + 0.4
				arm.position += Vector3(-sin(arm.rotation.z), cos(arm.rotation.z), 0) * 4.0
		"greenfield":
			_farm(parent)
		"ironside":
			_works(parent)
		"maple":
			_park(parent, Vector2(-300, -95))
		"oko":
			_box(parent, Vector3(2.2, 0.9, 2.2), Vector3(-165, 0.45, 348), _flat(Color(0.5, 0.48, 0.45)))
			_solid(parent, Vector3(2.2, 0.9, 2.2), Vector3(-165, 0.45, 348))
			_box(parent, Vector3(0.9, 5.0, 0.9), Vector3(-262, 2.5, 352), _flat(Color(0.35, 0.24, 0.15)))
			_solid(parent, Vector3(0.9, 5.0, 0.9), Vector3(-262, 2.5, 352))
			var crown := SphereMesh.new()
			crown.radius = 4.5
			crown.height = 6.0
			_mesh(parent, crown, Vector3(-262, 6.5, 352), _flat(Color(0.18, 0.4, 0.16)))


func _farm(parent: Node3D) -> void:
	var soil := _flat(Color(0.36, 0.25, 0.14), 1.0)
	var crops: Array = []
	for field in [[-440.0, 40.0], [-390.0, 40.0], [-285.0, 45.0], [-440.0, 200.0], [-390.0, 205.0], [-285.0, 205.0]]:
		var at := Vector2(field[0], field[1])
		if WorldData.near_road(at, 16.0):
			continue
		_box(parent, Vector3(36, 0.03, 30), Vector3(at.x, 0.02, at.y), soil)
		for row in 9:
			for plant in 17:
				crops.append(Transform3D(Basis(), Vector3(at.x - 16.0 + plant * 2.0, 0.35, at.y - 13.0 + row * 3.2)))
	var tuft := CylinderMesh.new()
	tuft.top_radius = 0.05
	tuft.bottom_radius = 0.38
	tuft.height = 0.7
	tuft.radial_segments = 6
	_many(parent, tuft, crops, _flat(Color(0.45, 0.62, 0.18)), 200.0)
	for silo in [Vector2(-395, 105), Vector2(-385, 105)]:
		var tube := CylinderMesh.new()
		tube.top_radius = 3.4
		tube.bottom_radius = 3.4
		tube.height = 13.0
		_mesh(parent, tube, Vector3(silo.x, 6.5, silo.y), _flat(Color(0.7, 0.72, 0.75), 0.35))
		_solid(parent, Vector3(6, 13, 6), Vector3(silo.x, 6.5, silo.y))
	for field in [Vector2(-390, 40), Vector2(-390, 205)]:
		_tractor(parent, field)


# A tractor working its way round a field, inside the crops.
func _tractor(parent: Node3D, field: Vector2) -> void:
	var body := AnimatableBody3D.new()
	body.name = "Tractor"
	body.sync_to_physics = false
	parent.add_child(body)
	var green := _flat(Color(0.15, 0.45, 0.15))
	_box(body, Vector3(1.8, 1.0, 3.4), Vector3(0, 1.3, 0), green)
	_box(body, Vector3(1.6, 1.4, 1.4), Vector3(0, 2.4, -0.7), _flat(Color(0.3, 0.45, 0.55), 0.15))
	for wheel in [Vector3(-1.1, 0.9, -1.0), Vector3(1.1, 0.9, -1.0), Vector3(-1.0, 0.55, 1.3), Vector3(1.0, 0.55, 1.3)]:
		var tyre := CylinderMesh.new()
		tyre.top_radius = wheel.y
		tyre.bottom_radius = wheel.y
		tyre.height = 0.45
		_mesh(body, tyre, wheel, _flat(Color(0.06, 0.06, 0.07))).rotation.z = PI / 2.0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 3.0, 3.6)
	shape.shape = box
	shape.position.y = 1.6
	body.add_child(shape)
	var path := [field + Vector2(-15, -11), field + Vector2(15, -11), field + Vector2(15, 11), field + Vector2(-15, 11)]
	body.position = Vector3(path[0].x, 0, path[0].y)
	tractors.append({"body": body, "path": path, "next": 1})


func _physics_process(delta: float) -> void:
	for tractor in tractors:
		var body: Node3D = tractor.body
		if not (body.get_parent() as Node3D).visible:
			continue
		var here := Vector2(body.position.x, body.position.z)
		var target: Vector2 = tractor.path[tractor.next]
		var heading := (target - here).normalized()
		# Wait for anyone standing in the way.
		if is_instance_valid(GameState.player):
			var offset := Vector2(GameState.player.global_position.x, GameState.player.global_position.z) - here
			if offset.length() < 5.0 and offset.dot(heading) > 0.0:
				continue
		here = here.move_toward(target, 2.6 * delta)
		body.position = Vector3(here.x, 0, here.y)
		body.rotation.y = lerp_angle(body.rotation.y, atan2(heading.x, heading.y), minf(1.0, delta * 4.0))
		if here.distance_to(target) < 0.05:
			tractor.next = (tractor.next + 1) % tractor.path.size()


func _works(parent: Node3D) -> void:
	var brick := _flat(Color(0.55, 0.28, 0.2))
	var steel := _flat(Color(0.7, 0.72, 0.75), 0.3)
	var smoke := _flat(Color(0.75, 0.75, 0.77, 0.5), 1.0)
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for at in CHIMNEYS:
		var stack := CylinderMesh.new()
		stack.top_radius = 1.3
		stack.bottom_radius = 2.0
		stack.height = 24.0
		_mesh(parent, stack, Vector3(at.x, 12, at.y), brick)
		_solid(parent, Vector3(4, 24, 4), Vector3(at.x, 12, at.y))
		for puff in 4:
			var cloud := SphereMesh.new()
			cloud.radius = 1.6 + puff * 0.7
			cloud.height = cloud.radius * 1.6
			_mesh(parent, cloud, Vector3(at.x + puff * 2.2, 26.0 + puff * 3.0, at.y), smoke)
	for at in TANKS:
		var tank := CylinderMesh.new()
		tank.top_radius = 5.0
		tank.bottom_radius = 5.0
		tank.height = 7.0
		_mesh(parent, tank, Vector3(at.x, 3.5, at.y), steel)
		_solid(parent, Vector3(9, 7, 9), Vector3(at.x, 3.5, at.y))


# A small green with benches in the middle of the suburb.
func _park(parent: Node3D, centre: Vector2) -> void:
	_box(parent, Vector3(30, 0.03, 30), Vector3(centre.x, 0.015, centre.y), _flat(Color(0.3, 0.52, 0.2), 1.0))
	var wood := _flat(Color(0.45, 0.3, 0.18))
	for side in [-1.0, 1.0]:
		var at := Vector3(centre.x + side * 6.0, 0.45, centre.y)
		_box(parent, Vector3(0.6, 0.12, 2.4), at, wood)
		_box(parent, Vector3(0.12, 0.6, 2.4), at + Vector3(side * 0.3, 0.3, 0), wood)
		_solid(parent, Vector3(0.7, 0.9, 2.4), at)
		Seating.add(parent, at + Vector3(0, 0.06, 0), Vector3(-side, 0, 0), 2.4, 0.6)
	for corner in [Vector2(-11, -11), Vector2(11, -11), Vector2(-11, 11), Vector2(11, 11)]:
		var at: Vector2 = centre + corner
		_box(parent, Vector3(0.5, 2.4, 0.5), Vector3(at.x, 1.2, at.y), wood)
		_solid(parent, Vector3(0.5, 2.4, 0.5), Vector3(at.x, 1.2, at.y))
		var crown := SphereMesh.new()
		crown.radius = 2.2
		crown.height = 3.4
		_mesh(parent, crown, Vector3(at.x, 3.6, at.y), _flat(Color(0.18, 0.42, 0.18), 1.0))


func _build_scenery() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.32
	trunk.height = 2.6
	trunk.radial_segments = 6
	var crown := CylinderMesh.new()
	crown.top_radius = 0.05
	crown.bottom_radius = 2.0
	crown.height = 4.6
	crown.radial_segments = 8
	var bark := _flat(Color(0.3, 0.2, 0.12))
	var leaves := _flat(Color(0.14, 0.34, 0.16), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	# Grouped into squares so only the woods around you are drawn.
	var cell := 155.0
	for cx in range(-4, 4):
		await Breather.rest(self)
		for cz in range(-4, 4):
			await Breather.rest(self)
			var group := Node3D.new()
			group.position = Vector3((cx + 0.5) * cell, 0, (cz + 0.5) * cell)
			add_child(group)
			var trunks: Array = []
			var crowns: Array = []
			var round_crowns: Array = []
			for attempt in 95:
				var point := Vector2(group.position.x, group.position.z) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * cell
				if not _clear_for_tree(point):
					continue
				var size := rng.randf_range(0.7, 1.5)
				var local := Vector3(point.x, 0, point.y) - group.position
				trunks.append(Transform3D(Basis.from_scale(Vector3.ONE * size), local + Vector3(0, 1.3 * size, 0)))
				var crown_at := Transform3D(Basis.from_scale(Vector3.ONE * size), local + Vector3(0, 4.3 * size, 0))
				if rng.randf() < 0.45:
					round_crowns.append(crown_at)
				else:
					crowns.append(crown_at)
			_many(group, trunk, trunks, bark, 190.0)
			_many(group, crown, crowns, leaves, 330.0)
			var ball := SphereMesh.new()
			ball.radius = 2.1
			ball.height = 3.6
			ball.radial_segments = 8
			ball.rings = 4
			_many(group, ball, round_crowns, _flat(Color(0.24, 0.43, 0.15), 1.0), 330.0)


func _clear_for_tree(point: Vector2) -> bool:
	if absf(point.x) < 195.0 and absf(point.y) < 195.0:
		return false
	if absf(point.x) > WorldData.HALF - 4.0 or absf(point.y) > WorldData.HALF - 4.0 or point.x > 485.0 and point.y > 100.0 and point.y < 560.0:
		return false
	if PrisonComplex.FULL_RECT.grow(8.0).has_point(point) or not WorldData.settlement_at(point).is_empty():
		return false
	if WorldData.near_road(point, 6.0) or WorldData.near_river(point, 3.0) or not WorldPlaces.at(point, 2.0).is_empty():
		return false
	for stop in WorldData.REST_STOPS:
		if point.distance_to(WorldData.v(stop.at)) < 42.0:
			return false
	return true


# Fields, meadows, hay and boulders, so no stretch of country is bare.
func _build_countryside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var patch := Shapes.box(Vector3.ONE)
	var bale := CylinderMesh.new()
	bale.top_radius = 0.8
	bale.bottom_radius = 0.8
	bale.height = 1.3
	bale.radial_segments = 8
	var stone := SphereMesh.new()
	stone.radius = 0.9
	stone.height = 1.1
	stone.radial_segments = 7
	stone.rings = 3
	var bloom := SphereMesh.new()
	bloom.radius = 0.28
	bloom.height = 0.4
	bloom.radial_segments = 6
	bloom.rings = 3
	var colours := [Color(0.62, 0.55, 0.2), Color(0.38, 0.26, 0.15), Color(0.34, 0.5, 0.16), Color(0.5, 0.56, 0.24)]
	const CELL := 155.0
	for cx in range(-4, 4):
		await Breather.rest(self)
		for cz in range(-4, 4):
			await Breather.rest(self)
			var group := Node3D.new()
			add_child(group)
			var centre := Vector2((cx + 0.5) * CELL, (cz + 0.5) * CELL)
			group.position = Vector3(centre.x, 0, centre.y)
			var fields: Array = [[], [], [], []]
			var bales: Array = []
			var stones: Array = []
			var flowers: Array = []
			for gx in 4:
				for gz in 4:
					var at := centre + Vector2(gx - 1.5, gz - 1.5) * (CELL / 4.0) + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5))
					var choice := rng.randi_range(0, 6)
					var turn := rng.randf_range(-0.5, 0.5)
					if not _clear_for_tree(at) or WorldData.near_road(at, 17.0) or WorldData.near_river(at, 14.0) or not WorldPlaces.at(at, 16.0).is_empty():
						continue
					var local := Vector3(at.x - centre.x, 0, at.y - centre.y)
					if choice < 4:
						var size := Vector3(rng.randf_range(18, 27), 0.03, rng.randf_range(16, 24))
						fields[choice].append(Transform3D(Basis(Vector3.UP, turn).scaled_local(size), local + Vector3(0, 0.005 + choice * 0.002, 0)))
						if choice == 0:
							for index in 5:
								bales.append(Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), local + Vector3(rng.randf_range(-7, 7), 0.8, rng.randf_range(-6, 6))))
					elif choice == 4:
						for index in 6:
							stones.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.4, 1.6)), local + Vector3(rng.randf_range(-8, 8), 0.2, rng.randf_range(-8, 8))))
					else:
						for index in 40:
							flowers.append(Transform3D(Basis(), local + Vector3(rng.randf_range(-9, 9), 0.2, rng.randf_range(-9, 9))))
			for index in 4:
				_many(group, patch, fields[index], _flat(colours[index], 1.0), 420.0)
			_many(group, bale, bales, _flat(Color(0.78, 0.66, 0.28), 1.0), 210.0)
			_many(group, stone, stones, _flat(Color(0.48, 0.47, 0.44), 1.0), 210.0)
			_many(group, bloom, flowers, _flat(Color(0.95, 0.75, 0.2) if (cx + cz) % 2 == 0 else Color(0.85, 0.4, 0.55), 1.0), 130.0)


# --- Loading and unloading around the player ---

func _process(delta: float) -> void:
	_refresh -= delta
	if _refresh > 0.0 or not is_instance_valid(GameState.player):
		return
	_refresh = 0.5
	var here := Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	for place in WorldData.SETTLEMENTS + WorldPlaces.PLACES:
		var offset := (here - WorldData.v(place.centre)).abs() - WorldData.v(place.half)
		var distance := Vector2(maxf(offset.x, 0.0), maxf(offset.y, 0.0)).length()
		(settlements[place.id] as Node3D).visible = distance < DRAW_RANGE
		if distance < PEOPLE_IN and not residents.has(place.id):
			_populate(place)
		elif distance > PEOPLE_OUT and residents.has(place.id):
			_depopulate(place.id)


func _populate(place: Dictionary) -> void:
	var list: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = str(place.id).hash()
	var streets: Array = []
	for segment in WorldData.segments():
		var middle: Vector2 = (segment[0] + segment[1]) * 0.5
		if segment[3] in ["street", "dirt", "road"] and WorldData.settlement_at(middle).get("id", "") == place.id:
			streets.append(segment)
	var jobs: Array = place.jobs if place.has("jobs") else {"aurora": ["Sailor", "Fisher", "Dock Worker", "Trader"], "highridge": ["Scientist", "Guide", "Carpenter", "Student"], "millbrook": ["Baker", "Miller", "Teacher"], "greenfield": ["Farmer", "Farm Hand"], "maple": ["Nurse", "Teacher", "Retiree", "Student"], "ironside": ["Welder", "Machinist", "Driver"], "oko": ["Farmer", "Weaver", "Trader"]}[place.id]
	var names := preload("res://scripts/citizen_director.gd")
	# Fewer people are out late at night.
	var count := int(place.people) if GameState.game_hour >= 6 and GameState.game_hour < 22 else int(place.people) / 4
	for index in mini(count, int(place.people)):
		var at := Vector2.ZERO
		if place.has("faces"):
			at = WorldPlaces.spot(place, 70.0 + index * 74.0, 18.5)
		elif streets.is_empty():
			break
		else:
			var segment: Array = streets[(index * 7) % streets.size()]
			var along: Vector2 = (segment[1] - segment[0]).normalized()
			at = segment[0].lerp(segment[1], rng.randf_range(0.15, 0.85)) + Vector2(-along.y, along.x) * (1.0 if index % 2 == 0 else -1.0) * (float(segment[2]) * 0.5 + 1.6)
		var npc := CharacterBody3D.new()
		npc.set_script(NPC_SCRIPT)
		var who: String = names.citizen_name(200 + str(place.id).hash() % 40 + index * 7)
		npc.set("npc_id", "local_%s_%02d" % [place.id, index])
		npc.set("npc_name", who)
		npc.set("character_asset_id", PEOPLE.model_for(who, index))
		npc.set("is_citizen", true)
		npc.set("citizen_job", jobs[index % jobs.size()])
		npc.set("wander_radius", 9.0)
		npc.position = Vector3(at.x, 0.2, at.y)
		var collision := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.32
		capsule.height = 1.75
		collision.shape = capsule
		collision.position.y = 0.88
		npc.add_child(collision)
		var tag := Label3D.new()
		tag.text = who
		tag.position.y = 2.15
		tag.font_size = 24
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.visibility_range_end = 18.0
		npc.add_child(tag)
		add_child(npc)
		npc.call_deferred("set_navigation_ready")
		list.append(npc)
	residents[place.id] = list


func _depopulate(id: String) -> void:
	for npc in residents[id]:
		# Anyone you are still dealing with stays.
		if is_instance_valid(npc) and not npc.is_companion and not npc.is_meeting and not npc.defeated:
			npc.queue_free()
	residents.erase(id)
