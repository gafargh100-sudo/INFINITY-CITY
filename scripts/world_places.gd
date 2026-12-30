extends RefCounted
class_name WorldPlaces

# The destinations that fill the open country. Each has its own road, people,
# a board with paid work and a mark on the map. "faces" is the direction (on the
# ground) from the middle of the place to its entrance.

const PLACES := [
	{"id": "stadium", "name": "Infinity Stadium", "kind": "stadium", "centre": [112, -238], "half": [34, 34], "faces": -1.234, "people": 4,
		"jobs": ["Athlete", "Coach"]},
	{"id": "solar", "name": "Sunridge Solar Farm", "kind": "solar", "centre": [108, -404], "half": [34, 34], "faces": 2.246, "people": 4,
		"jobs": ["Electrician", "Engineer"]},
	{"id": "camp", "name": "Pinewood Camp", "kind": "camp", "centre": [-204, -400], "half": [34, 34], "faces": 0.829, "people": 4,
		"jobs": ["Ranger", "Guide"]},
	{"id": "lake", "name": "Blue Lake", "kind": "lake", "centre": [-132, -240], "half": [34, 34], "faces": -0.714, "people": 4,
		"jobs": ["Fisher", "Retiree"]},
	{"id": "orchard", "name": "Golden Orchard", "kind": "orchard", "centre": [318, -216], "half": [34, 34], "faces": 0.785, "people": 4,
		"jobs": ["Farmer", "Farm Hand"]},
	{"id": "sports", "name": "Riverside Sports Ground", "kind": "sports", "centre": [372, 78], "half": [34, 34], "faces": -1.521, "people": 4,
		"jobs": ["Coach", "Student"]},
	{"id": "market", "name": "Sunrise Market", "kind": "market", "centre": [-150, 250], "half": [34, 34], "faces": -2.928, "people": 4,
		"jobs": ["Trader", "Cook"]},
	{"id": "scrap", "name": "Westside Scrapyard", "kind": "scrap", "centre": [-218, 82], "half": [34, 34], "faces": -1.893, "people": 4,
		"jobs": ["Mechanic", "Welder"]},
	{"id": "wind", "name": "Breezy Wind Farm", "kind": "wind", "centre": [0, 398], "half": [34, 34], "faces": 0.308, "people": 4,
		"jobs": ["Engineer", "Technician"]},
	{"id": "ranch", "name": "Eastfield Ranch", "kind": "ranch", "centre": [552, -332], "half": [34, 34], "faces": 2.805, "people": 4,
		"jobs": ["Rancher", "Farm Hand"]},
	{"id": "ruins", "name": "King's Ruins", "kind": "ruins", "centre": [550, 58], "half": [34, 34], "faces": -2.283, "people": 4,
		"jobs": ["Historian", "Guide"]},
	{"id": "quarry", "name": "Stonegate Quarry", "kind": "quarry", "centre": [-272, 546], "half": [34, 34], "faces": -0.484, "people": 4,
		"jobs": ["Miner", "Driver"]},
	{"id": "cove", "name": "Fisherman's Cove", "kind": "cove", "centre": [178, 542], "half": [34, 34], "faces": -2.783, "people": 4,
		"jobs": ["Fisher", "Sailor"]},
	{"id": "shrine", "name": "Eagle Lookout", "kind": "lookout", "centre": [-522, -254], "half": [34, 34], "faces": -1.198, "people": 4,
		"jobs": ["Ranger", "Retiree"]},
	{"id": "timber", "name": "Ironwood Timber Yard", "kind": "timber", "centre": [-528, 218], "half": [34, 34], "faces": -1.022, "people": 4,
		"jobs": ["Carpenter", "Driver"]},
	{"id": "lodge", "name": "North Forest Lodge", "kind": "lodge", "centre": [46, -548], "half": [34, 34], "faces": 2.246, "people": 4,
		"jobs": ["Ranger", "Cook"]},
]
const RADIUS := 34.0


static func at(point: Vector2, margin: float = 0.0) -> Dictionary:
	for place in PLACES:
		if point.distance_to(WorldData.v(place.centre)) < RADIUS + margin:
			return place
	return {}


# A point in a place: `turn` is measured from the entrance.
static func spot(place: Dictionary, turn_degrees: float, reach: float) -> Vector2:
	return WorldData.v(place.centre) + Vector2.from_angle(float(place.faces) + deg_to_rad(turn_degrees)) * reach


static var _paints: Dictionary = {}


# One material per colour, so the phone's graphics chip has less to switch.
static func _paint(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var key := "%s %.2f" % [color.to_html(), rough]
	if not _paints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = rough
		_paints[key] = material
	return _paints[key]


static func _add(parent: Node3D, mesh: Mesh, at_point: Vector3, material: Material, turn: float = 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at_point
	instance.rotation.y = turn
	instance.visibility_range_end = 360.0
	parent.add_child(instance)
	return instance


static func _box(parent: Node3D, size: Vector3, at_point: Vector3, color: Color, turn: float = 0.0, rough: float = 0.9) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, at_point, _paint(color, rough), turn)


static func _round(parent: Node3D, top: float, bottom: float, height: float, at_point: Vector3, color: Color, sides: int = 14) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	return _add(parent, mesh, at_point, _paint(color))


static func _ball(parent: Node3D, radius: float, at_point: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.7
	mesh.radial_segments = 8
	mesh.rings = 4
	return _add(parent, mesh, at_point, _paint(color))


static func _block(parent: Node3D, size: Vector3, at_point: Vector3, turn: float = 0.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at_point
	body.rotation.y = turn
	parent.add_child(body)


# A gabled or flat hut with its door facing the middle of the place.
static func _hut(parent: Node3D, p: Vector2, turn: float, size: Vector3, wall: Color, roof: Color) -> void:
	_box(parent, size, Vector3(p.x, size.y * 0.5, p.y), wall, turn)
	var top := PrismMesh.new()
	top.size = Vector3(size.x + 0.8, size.y * 0.45, size.z + 0.8)
	_add(parent, top, Vector3(p.x, size.y * 1.22, p.y), _paint(roof), turn)
	var front := Vector2(sin(turn), cos(turn)) * (size.z * 0.5 + 0.03)
	_box(parent, Vector3(1.3, 2.1, 0.1), Vector3(p.x + front.x, 1.05, p.y + front.y), Color(0.22, 0.14, 0.09), turn)
	_block(parent, size, Vector3(p.x, size.y * 0.5, p.y), turn)


static func build(parent: Node3D, place: Dictionary) -> void:
	var c := WorldData.v(place.centre)
	var kind: String = place.kind
	var rng := RandomNumberGenerator.new()
	rng.seed = str(place.id).hash()
	var ground: Color = {"stadium": Color(0.55, 0.28, 0.2), "solar": Color(0.5, 0.47, 0.38), "scrap": Color(0.3, 0.27, 0.24),
		"market": Color(0.62, 0.53, 0.4), "quarry": Color(0.55, 0.52, 0.47), "cove": Color(0.82, 0.74, 0.52), "ruins": Color(0.5, 0.47, 0.34),
		"timber": Color(0.45, 0.33, 0.2), "sports": Color(0.2, 0.5, 0.2)}.get(kind, Color(0.31, 0.44, 0.2))
	_round(parent, 31.0, 31.0, 0.05, Vector3(c.x, 0.01, c.y), ground, 24)
	# The landmark in the middle and a ring of features away from the entrance.
	var ring: Array = []
	for turn in [90.0, 135.0, 180.0, -135.0, -90.0]:
		var p := spot(place, turn, 24.0)
		var toward := c - p
		ring.append([p, atan2(toward.x, toward.y)])
	var mid := Vector3(c.x, 0, c.y)
	match kind:
		"stadium":
			_round(parent, 11.0, 11.0, 0.08, mid + Vector3(0, 0.02, 0), Color(0.22, 0.55, 0.2), 28)
			for seat in ring:
				for row in 3:
					var back: Vector2 = seat[0] + (seat[0] - c).normalized() * row * 1.6
					_box(parent, Vector3(13, 0.9 + row * 1.0, 1.6), Vector3(back.x, (0.9 + row) * 0.5, back.y), Color(0.75, 0.76, 0.8) if row % 2 == 0 else Color(0.2, 0.35, 0.7), seat[1])
				_block(parent, Vector3(13, 3.0, 2.0), Vector3(seat[0].x, 1.5, seat[0].y), seat[1])
				var pole: Vector2 = seat[0] + (seat[0] - c).normalized() * 5.5
				_box(parent, Vector3(0.4, 14, 0.4), Vector3(pole.x, 7, pole.y), Color(0.7, 0.7, 0.72))
				_box(parent, Vector3(3.0, 1.2, 0.4), Vector3(pole.x, 14.4, pole.y), Color(1.0, 0.97, 0.82), seat[1])
		"solar":
			for seat in ring:
				for row in [-4.0, 0.0, 4.0]:
					var p: Vector2 = seat[0] + (seat[0] - c).normalized() * row * 0.8
					var panel := _box(parent, Vector3(10, 0.12, 2.2), Vector3(p.x, 1.3, p.y), Color(0.08, 0.14, 0.34), seat[1], 0.2)
					panel.rotation.x = 0.5
					_box(parent, Vector3(0.2, 1.2, 0.2), Vector3(p.x, 0.6, p.y), Color(0.55, 0.56, 0.58))
				_block(parent, Vector3(10, 2.0, 2.0), Vector3(seat[0].x, 1.0, seat[0].y), seat[1])
		"camp":
			_round(parent, 0.1, 0.8, 1.2, mid + Vector3(0, 0.6, 0), Color(0.95, 0.5, 0.1), 8)
			for stone in 8:
				_ball(parent, 0.35, mid + Vector3(cos(stone * TAU / 8) * 1.3, 0.2, sin(stone * TAU / 8) * 1.3), Color(0.4, 0.4, 0.42))
			for seat in ring:
				var tent := PrismMesh.new()
				tent.size = Vector3(4.0, 2.4, 4.5)
				_add(parent, tent, Vector3(seat[0].x, 1.2, seat[0].y), _paint([Color(0.75, 0.25, 0.15), Color(0.15, 0.4, 0.55), Color(0.8, 0.65, 0.2)][rng.randi() % 3]), seat[1])
				_block(parent, Vector3(3.4, 2.0, 4.0), Vector3(seat[0].x, 1.0, seat[0].y), seat[1])
		"lake", "cove":
			_round(parent, 10.5, 10.5, 0.06, mid + Vector3(0, 0.05, 0), Color(0.12, 0.42, 0.62, 1.0), 26).material_override = _paint(Color(0.12, 0.42, 0.62), 0.08)
			_box(parent, Vector3(2.2, 0.25, 8.0), mid + Vector3(0, 0.2, 0) + Vector3(cos(float(place.faces)), 0, sin(float(place.faces))) * 7.5, Color(0.45, 0.31, 0.18), atan2(cos(float(place.faces)), sin(float(place.faces))))
			for boat in 2:
				var p := c + Vector2.from_angle(boat * 2.6 + 1.0) * 5.0
				_box(parent, Vector3(1.6, 0.6, 3.6), Vector3(p.x, 0.35, p.y), Color(0.85, 0.3, 0.2) if boat == 0 else Color(0.9, 0.9, 0.86), boat * 1.3)
			for seat in ring:
				_hut(parent, seat[0], seat[1], Vector3(5.5, 2.8, 4.5), Color(0.8, 0.72, 0.56), Color(0.25, 0.3, 0.4) if kind == "lake" else Color(0.55, 0.4, 0.2))
		"orchard":
			for row in range(-3, 4):
				for col in range(-3, 4):
					var p := c + Vector2(row, col) * 7.5 + Vector2(3.7, 3.7)
					var off := p.distance_to(c)
					if off < 17.0 or off > 30.0 or p.distance_to(spot(place, 0.0, 24.0)) < 12.0 or p.distance_to(spot(place, 29.0, 21.0)) < 4.0:
						continue
					_round(parent, 0.2, 0.3, 1.8, Vector3(p.x, 0.9, p.y), Color(0.33, 0.22, 0.12), 6)
					_ball(parent, 2.0, Vector3(p.x, 3.0, p.y), Color(0.2, 0.45, 0.14))
					for fruit in 5:
						_ball(parent, 0.22, Vector3(p.x + cos(fruit * 1.3) * 1.7, 2.6 + fruit * 0.25, p.y + sin(fruit * 1.3) * 1.7), Color(1.0, 0.62, 0.08))
					_block(parent, Vector3(0.6, 2.0, 0.6), Vector3(p.x, 1.0, p.y))
			_hut(parent, ring[2][0], ring[2][1], Vector3(7, 3.2, 5), Color(0.66, 0.16, 0.12), Color(0.25, 0.27, 0.3))
		"sports":
			for line in [[Vector3(22, 0.06, 0.25), Vector3(0, 0.05, 11)], [Vector3(22, 0.06, 0.25), Vector3(0, 0.05, -11)], [Vector3(0.25, 0.06, 22), Vector3(11, 0.05, 0)], [Vector3(0.25, 0.06, 22), Vector3(-11, 0.05, 0)], [Vector3(22, 0.06, 0.25), Vector3(0, 0.05, 0)]]:
				_box(parent, line[0], mid + line[1], Color(0.95, 0.95, 0.95))
			for end in [-1.0, 1.0]:
				for post in [-3.0, 3.0]:
					_box(parent, Vector3(0.2, 2.4, 0.2), mid + Vector3(post, 1.2, end * 11.0), Color.WHITE)
				_box(parent, Vector3(6.2, 0.2, 0.2), mid + Vector3(0, 2.4, end * 11.0), Color.WHITE)
			_hut(parent, ring[2][0], ring[2][1], Vector3(12, 3.2, 5), Color(0.9, 0.9, 0.86), Color(0.15, 0.35, 0.65))
		"market":
			var cloths := [Color(0.85, 0.2, 0.15), Color(0.95, 0.75, 0.15), Color(0.15, 0.55, 0.35), Color(0.2, 0.35, 0.75), Color(0.75, 0.25, 0.6)]
			for index in ring.size():
				var p: Vector2 = ring[index][0]
				var turn: float = ring[index][1]
				_box(parent, Vector3(5.0, 1.0, 2.0), Vector3(p.x, 0.5, p.y), Color(0.5, 0.36, 0.2), turn)
				var awning := PrismMesh.new()
				awning.size = Vector3(5.6, 1.1, 3.0)
				_add(parent, awning, Vector3(p.x, 3.2, p.y), _paint(cloths[index]), turn)
				for side in [-2.4, 2.4]:
					var q: Vector2 = p + Vector2(cos(turn), -sin(turn)) * side
					_box(parent, Vector3(0.18, 2.8, 0.18), Vector3(q.x, 1.4, q.y), Color(0.35, 0.25, 0.15))
				for item in 7:
					var g: Vector2 = p + Vector2(cos(turn), -sin(turn)) * (item - 3) * 0.6
					_ball(parent, 0.26, Vector3(g.x, 1.2, g.y), cloths[(index + item) % cloths.size()])
				_block(parent, Vector3(5.0, 1.2, 2.0), Vector3(p.x, 0.6, p.y), turn)
			_round(parent, 1.6, 1.9, 0.8, mid + Vector3(0, 0.4, 0), Color(0.6, 0.58, 0.55))
			_block(parent, Vector3(3.2, 0.8, 3.2), mid + Vector3(0, 0.4, 0))
		"scrap":
			for seat in ring:
				for wreck in 6:
					var p: Vector2 = seat[0] + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
					var body := _box(parent, Vector3(2.0, 0.9, 4.0), Vector3(p.x, 0.5 + (wreck % 3) * 0.9, p.y), Color.from_hsv(rng.randf(), 0.55, 0.45), rng.randf() * TAU)
					body.rotation.z = rng.randf_range(-0.2, 0.2)
				_block(parent, Vector3(6.0, 3.0, 6.0), Vector3(seat[0].x, 1.5, seat[0].y))
			_box(parent, Vector3(0.9, 12, 0.9), mid + Vector3(0, 6, 0), Color(0.9, 0.65, 0.1))
			_box(parent, Vector3(11, 0.7, 0.7), mid + Vector3(4.5, 12, 0), Color(0.9, 0.65, 0.1))
			_block(parent, Vector3(0.9, 12, 0.9), mid + Vector3(0, 6, 0))
		"wind":
			for seat in ring:
				var p: Vector2 = seat[0]
				_round(parent, 0.45, 0.9, 22.0, Vector3(p.x, 11, p.y), Color(0.93, 0.94, 0.95), 10)
				for blade in 3:
					var arm := _box(parent, Vector3(0.7, 10.0, 0.2), Vector3(p.x, 22, p.y), Color(0.96, 0.96, 0.97), seat[1])
					arm.rotation.z = blade * TAU / 3.0 + 0.3
					arm.position += arm.transform.basis.y * 5.0 + arm.transform.basis.z * 0.8
				_block(parent, Vector3(1.6, 22, 1.6), Vector3(p.x, 11, p.y))
		"ranch":
			_hut(parent, ring[2][0], ring[2][1], Vector3(10, 4.5, 7), Color(0.66, 0.16, 0.12), Color(0.9, 0.88, 0.8))
			for animal in 9:
				var p := c + Vector2.from_angle(animal * 2.2) * rng.randf_range(4.0, 9.0)
				var turn := rng.randf() * TAU
				var coat := Color(0.92, 0.9, 0.85) if animal % 2 == 0 else Color(0.35, 0.22, 0.14)
				_box(parent, Vector3(0.9, 0.9, 1.8), Vector3(p.x, 1.0, p.y), coat, turn)
				_box(parent, Vector3(0.5, 0.55, 0.6), Vector3(p.x + sin(turn) * 1.1, 1.5, p.y + cos(turn) * 1.1), coat, turn)
				_box(parent, Vector3(0.7, 0.6, 1.3), Vector3(p.x, 0.3, p.y), coat.darkened(0.4), turn)
			for post in 28:
				var turn := 40.0 + post * 280.0 / 27.0
				var p := spot(place, turn, 29.0)
				_box(parent, Vector3(0.25, 1.3, 0.25), Vector3(p.x, 0.65, p.y), Color(0.45, 0.3, 0.18))
		"ruins":
			for column in 14:
				var p := c + Vector2.from_angle(column * TAU / 14.0) * 8.5
				var tall := rng.randf_range(1.2, 6.0)
				_round(parent, 0.55, 0.65, tall, Vector3(p.x, tall * 0.5, p.y), Color(0.76, 0.7, 0.55), 8)
				_block(parent, Vector3(1.1, tall, 1.1), Vector3(p.x, tall * 0.5, p.y))
			for seat in ring:
				_box(parent, Vector3(8, rng.randf_range(1.5, 3.5), 1.2), Vector3(seat[0].x, 1.2, seat[0].y), Color(0.68, 0.62, 0.5), seat[1])
				_block(parent, Vector3(8, 2.4, 1.2), Vector3(seat[0].x, 1.2, seat[0].y), seat[1])
		"quarry":
			for seat in ring:
				for step in 3:
					var p: Vector2 = seat[0] + (seat[0] - c).normalized() * step * 3.0
					_box(parent, Vector3(12, 2.0 + step * 2.2, 3.4), Vector3(p.x, 1.0 + step * 1.1, p.y), Color(0.6, 0.57, 0.52).darkened(step * 0.12), seat[1])
				_block(parent, Vector3(12, 4.0, 3.4), Vector3(seat[0].x, 2.0, seat[0].y), seat[1])
			for rock in 12:
				var p := c + Vector2.from_angle(rock * 1.9) * rng.randf_range(2.0, 8.0)
				_ball(parent, rng.randf_range(0.4, 1.2), Vector3(p.x, 0.3, p.y), Color(0.5, 0.49, 0.46))
		"lookout":
			_round(parent, 5.0, 7.5, 1.0, mid + Vector3(0, 0.5, 0), Color(0.55, 0.52, 0.47))
			_box(parent, Vector3(2.0, 9.0, 2.0), mid + Vector3(0, 4.5, 0), Color(0.45, 0.32, 0.2))
			_box(parent, Vector3(6.0, 0.4, 6.0), mid + Vector3(0, 9.0, 0), Color(0.36, 0.25, 0.15))
			_round(parent, 0.1, 4.5, 2.4, mid + Vector3(0, 11.6, 0), Color(0.5, 0.2, 0.15), 8)
			_block(parent, Vector3(3.0, 9.0, 3.0), mid + Vector3(0, 4.5, 0))
			for seat in ring:
				_ball(parent, rng.randf_range(1.5, 2.8), Vector3(seat[0].x, 0.8, seat[0].y), Color(0.46, 0.44, 0.4))
				_block(parent, Vector3(3.0, 2.0, 3.0), Vector3(seat[0].x, 1.0, seat[0].y))
		"timber":
			_hut(parent, ring[2][0], ring[2][1], Vector3(11, 4.0, 7), Color(0.5, 0.36, 0.22), Color(0.3, 0.32, 0.34))
			for seat in [ring[0], ring[1], ring[3], ring[4]]:
				for log_index in 9:
					var row := 0 if log_index < 4 else (1 if log_index < 7 else 2)
					var slot: float = log_index - [0, 4, 7][row] - [1.5, 1.0, 0.5][row]
					var p: Vector2 = seat[0] + (seat[0] - c).normalized() * slot * 0.95
					var trunk := _round(parent, 0.45, 0.45, 6.0, Vector3(p.x, 0.45 + row * 0.8, p.y), Color(0.55, 0.37, 0.2), 8)
					trunk.rotation = Vector3(0, seat[1], PI / 2.0)
				_block(parent, Vector3(6.0, 2.2, 4.0), Vector3(seat[0].x, 1.1, seat[0].y), seat[1])
		"lodge":
			_hut(parent, ring[2][0], ring[2][1], Vector3(12, 4.5, 8), Color(0.45, 0.3, 0.18), Color(0.2, 0.35, 0.22))
			for seat in [ring[0], ring[4]]:
				_hut(parent, seat[0], seat[1], Vector3(5, 2.8, 4), Color(0.55, 0.4, 0.25), Color(0.2, 0.35, 0.22))
			_round(parent, 0.1, 0.7, 1.0, mid + Vector3(0, 0.5, 0), Color(0.95, 0.5, 0.1), 8)
	var sign_at := spot(place, -32.0, 23.0)
	_box(parent, Vector3(0.3, 3.2, 0.3), Vector3(sign_at.x, 1.6, sign_at.y), Color(0.35, 0.25, 0.15))
	var label := Label3D.new()
	label.text = str(place.name).to_upper()
	label.font_size = 80
	label.outline_size = 16
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(sign_at.x, 4.0, sign_at.y)
	label.visibility_range_end = 140.0
	parent.add_child(label)
