extends Node3D

# Heavy and light traffic going round the highway loop in both directions.

const LANE := 4.5
# Bodies from the car pack, used once downloaded. Tankers keep their own shape.
const STYLES := {"coach": ["city-bus-01"], "truck": ["box-truck-01"], "van": ["delivery-van-01"],
	"car": ["sedan-01", "sports-car-01", "hatchback-01", "rally-car-01"], "suv": ["suv-01", "pickup-truck-01", "black-suv-cab"]}
const COUNT := 24
# [kind, length, width, height, speed m/s]
const KINDS := [
	["tanker", 11.0, 2.6, 3.0, 15.0], ["coach", 11.5, 2.6, 3.2, 19.0], ["truck", 9.5, 2.6, 3.3, 15.0],
	["van", 5.2, 2.1, 2.4, 21.0], ["car", 4.3, 1.9, 1.4, 24.0], ["suv", 4.6, 2.0, 1.8, 22.0],
]

var vehicles: Array = []
var total := 0.0
var _lengths := PackedFloat32Array()
var _materials: Dictionary = {}


func _ready() -> void:
	var loop := WorldData.highway()
	for index in loop.size() - 1:
		_lengths.append(total)
		total += loop[index].distance_to(loop[index + 1])
	for index in COUNT:
		var kind: Array = KINDS[index % KINDS.size()]
		var direction := 1.0 if index % 2 == 0 else -1.0
		var body := _build(kind, index)
		add_child(body)
		var record := {"body": body, "s": total * float(index / 2) / float(COUNT / 2) + (30.0 if direction < 0 else 0.0), "direction": direction, "speed": float(kind[4]), "now": float(kind[4]), "half": float(kind[1]) * 0.5, "kind": kind[0]}
		if STYLES.has(kind[0]):
			var options: Array = STYLES[kind[0]]
			record["style"] = options[(index / KINDS.size()) % options.size()]
		vehicles.append(record)
		_place(record)
	GameZoneAssets.assets_updated.connect(apply_styles)
	apply_styles()


## Swaps the simple bodies for car pack models as they arrive.
func apply_styles() -> void:
	for record in vehicles:
		if not record.has("style") or record.get("styled", false):
			continue
		var visual: Node3D = record.body.get_node("Visual")
		if VehicleStyle.apply(visual, record.style):
			record.styled = true
			for item in visual.find_children("*", "GeometryInstance3D", true, false):
				(item as GeometryInstance3D).visibility_range_end = 260.0


func _paint(color: Color, roughness := 0.4) -> StandardMaterial3D:
	var key := color.to_html() + str(roughness)
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		material.metallic = 0.25
		_materials[key] = material
	return _materials[key]


func _part(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, roughness := 0.4) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _paint(color, roughness)
	instance.position = at
	instance.visibility_range_end = 260.0
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color, roughness := 0.4) -> void:
	var box := BoxMesh.new()
	box.size = size
	_part(parent, box, at, color, roughness)


func _wheel(parent: Node3D, at: Vector3, radius: float) -> void:
	var tyre := CylinderMesh.new()
	tyre.top_radius = radius
	tyre.bottom_radius = radius
	tyre.height = 0.35
	tyre.radial_segments = 10
	_part(parent, tyre, at, Color(0.05, 0.05, 0.06), 0.9).rotation.z = PI / 2.0


## Vehicles face their own +Z.
func _build(kind: Array, index: int) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = "Highway_%02d_%s" % [index, kind[0]]
	body.sync_to_physics = false
	var length := float(kind[1])
	var width := float(kind[2])
	var height := float(kind[3])
	var color := Color.from_hsv(fmod(index * 0.137, 1.0), 0.6, 0.8)
	var glass := Color(0.12, 0.2, 0.28)
	var front := length * 0.5
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	match str(kind[0]):
		"tanker":
			_box(visual, Vector3(width, 2.4, 2.6), Vector3(0, 1.9, front - 1.3), color)
			_box(visual, Vector3(width - 0.2, 0.8, 0.1), Vector3(0, 2.5, front + 0.02), glass, 0.1)
			var tank := CylinderMesh.new()
			tank.top_radius = 1.25
			tank.bottom_radius = 1.25
			tank.height = length - 3.4
			_part(visual, tank, Vector3(0, 2.05, -1.6), Color(0.82, 0.84, 0.86), 0.2).rotation.x = PI / 2.0
			_box(visual, Vector3(2.56, 0.5, 0.2), Vector3(0, 2.05, -1.6), Color(0.85, 0.12, 0.08))
			_box(visual, Vector3(1.4, 0.35, length - 0.6), Vector3(0, 0.8, 0), Color(0.1, 0.1, 0.11))
		"coach":
			_box(visual, Vector3(width, 2.5, length), Vector3(0, 1.95, 0), color)
			_box(visual, Vector3(width + 0.02, 0.9, length - 1.0), Vector3(0, 2.4, 0), glass, 0.1)
			_box(visual, Vector3(width + 0.03, 0.18, length), Vector3(0, 1.35, 0), Color(0.95, 0.95, 0.95))
		"truck":
			_box(visual, Vector3(width, 2.4, 2.4), Vector3(0, 1.9, front - 1.2), color)
			_box(visual, Vector3(width - 0.2, 0.8, 0.1), Vector3(0, 2.5, front + 0.02), glass, 0.1)
			_box(visual, Vector3(width, 2.6, length - 2.9), Vector3(0, 2.15, -1.45), Color(0.88, 0.88, 0.9))
			_box(visual, Vector3(1.4, 0.35, length - 0.6), Vector3(0, 0.75, 0), Color(0.1, 0.1, 0.11))
		"van":
			_box(visual, Vector3(width, 1.8, length - 1.2), Vector3(0, 1.4, -0.6), color)
			_box(visual, Vector3(width, 1.0, 1.2), Vector3(0, 1.0, front - 0.6), color)
			_box(visual, Vector3(width - 0.2, 0.7, 0.1), Vector3(0, 1.85, front - 1.18), glass, 0.1)
		_:
			var tall: float = height - 0.9
			_box(visual, Vector3(width, 0.62, length), Vector3(0, 0.7, 0), color)
			_box(visual, Vector3(width - 0.2, tall, length * (0.5 if kind[0] == "car" else 0.66)), Vector3(0, 1.0 + tall * 0.5, -0.3), glass, 0.1)
			_box(visual, Vector3(width - 0.18, 0.1, length * (0.42 if kind[0] == "car" else 0.6)), Vector3(0, 1.02 + tall, -0.35), color)
	var radius := 0.36 if length < 6.0 else 0.55
	var axles: Array = [front - 1.0, -front + 1.0]
	if length > 8.0:
		axles.append(-front + 2.4)
	for z in axles:
		for x in [-width * 0.5, width * 0.5]:
			_wheel(visual, Vector3(x, radius, z), radius)
	for x in [-width * 0.32, width * 0.32]:
		_box(visual, Vector3(0.35, 0.18, 0.06), Vector3(x, 0.85, front + 0.04), Color(1.0, 0.97, 0.8), 0.1)
		_box(visual, Vector3(0.35, 0.18, 0.06), Vector3(x, 0.85, -front - 0.04), Color(0.9, 0.08, 0.05), 0.2)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, length)
	shape.shape = box
	shape.position.y = height * 0.5 + 0.2
	body.add_child(shape)
	SceneryBatcher.bake_body(visual)
	return body


## Where a vehicle this far round the loop sits, and which way it points.
func pose(s: float, direction: float) -> Transform3D:
	var loop := WorldData.highway()
	s = fposmod(s, total)
	var index := _lengths.size() - 1
	while _lengths[index] > s:
		index -= 1
	var along := (loop[index + 1] - loop[index]).normalized()
	var at := loop[index] + along * (s - _lengths[index])
	var heading := along * direction
	# Keep to the right-hand side.
	at += Vector2(-heading.y, heading.x) * LANE
	return Transform3D(Basis(Vector3.UP, atan2(heading.x, heading.y)), Vector3(at.x, 0.0, at.y))


func _place(record: Dictionary) -> void:
	(record.body as Node3D).transform = pose(record.s, record.direction)


## Metres of clear road in front of a vehicle before the next thing.
func _room(record: Dictionary) -> float:
	var room := 1000.0
	for other in vehicles:
		if other == record or other.direction != record.direction:
			continue
		var gap: float = fposmod((other.s - record.s) * record.direction, total) - record.half - other.half
		room = minf(room, gap)
	var body: Node3D = record.body
	var forward := body.transform.basis.z
	var blockers: Array = get_tree().get_nodes_in_group("owned_player_vehicle")
	if is_instance_valid(GameState.player):
		blockers.append(GameState.player)
	for blocker in blockers:
		var offset: Vector3 = (blocker as Node3D).global_position - body.global_position
		var ahead := offset.dot(forward)
		if ahead > 0.0 and ahead < 60.0 and (offset - forward * ahead).length() < 2.6:
			room = minf(room, ahead - record.half - 2.0)
	return room


func _physics_process(delta: float) -> void:
	for record in vehicles:
		var room := _room(record)
		var wanted: float = record.speed * clampf((room - 3.0) / 25.0, 0.0, 1.0)
		# Brake hard, pull away gently.
		record.now = move_toward(record.now, wanted, (14.0 if wanted < record.now else 3.0) * delta)
		record.s = fposmod(record.s + record.now * record.direction * delta, total)
		_place(record)
