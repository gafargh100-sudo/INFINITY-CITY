class_name GasStation
extends RefCounted

# Filling stations with a working repair and respray bay: five in the city and
# the four highway service areas.

const CITY := [
	# [position, which way the front faces (towards its road)]
	[Vector2(-13.6, 71.0), Vector2(1, 0)],
	[Vector2(48.9, 47.0), Vector2(1, 0)],
	[Vector2(48.9, -77.0), Vector2(1, 0)],
	[Vector2(-129.0, -88.9), Vector2(0, -1)],
	[Vector2(-89.0, 151.1), Vector2(0, -1)],
]
const MaterialLibrary = preload("res://scripts/material_library.gd")
const REACH := 8.0
const RESPRAY_COST := 150
const COLOURS := [
	["RED", Color(0.86, 0.09, 0.08)], ["BLUE", Color(0.08, 0.28, 0.85)], ["BLACK", Color(0.07, 0.07, 0.09)],
	["WHITE", Color(0.96, 0.96, 0.96)], ["YELLOW", Color(0.98, 0.76, 0.05)], ["GREEN", Color(0.05, 0.5, 0.22)],
	["PURPLE", Color(0.4, 0.12, 0.6)], ["SILVER", Color(0.6, 0.63, 0.68)],
]


static func repair_cost(condition: float) -> int:
	return 0 if condition >= 99.5 else maxi(75, roundi((100.0 - condition) * 12.0))


## The bay a car standing here can be served at, or null.
static func bay_near(tree: SceneTree, at: Vector3) -> Node3D:
	for bay in tree.get_nodes_in_group("gas_station_bays"):
		if Vector2(at.x - bay.global_position.x, at.z - bay.global_position.z).length() <= REACH:
			return bay
	return null


static func add_bay(parent: Node3D, at: Vector3) -> void:
	var bay := Marker3D.new()
	bay.name = "ServiceBay"
	bay.position = at
	bay.add_to_group("gas_station_bays")
	parent.add_child(bay)


## A compact city station, 14 by 11 metres; local +z is the road side.
static func build(at: Vector2, facing: Vector2, number: int) -> Node3D:
	var root := Node3D.new()
	root.name = "GasStation_%d" % number
	root.position = Vector3(at.x, 0.0, at.y)
	root.rotation.y = atan2(facing.x, facing.y)
	var white := MaterialLibrary.flat(Color(0.93, 0.94, 0.95))
	var red := MaterialLibrary.flat(Color(0.82, 0.11, 0.09))
	var dark := MaterialLibrary.flat(Color(0.1, 0.11, 0.13), 0.3)
	var asphalt := MaterialLibrary.flat(Color(0.19, 0.2, 0.22), 0.95)
	var blue := MaterialLibrary.flat(Color(0.05, 0.2, 0.46))
	var yellow := MaterialLibrary.flat(Color(0.96, 0.75, 0.08))
	_box(root, Vector3(14.0, 0.06, 11.0), Vector3(0, 0.035, 0), asphalt)
	_box(root, Vector3(9.0, 0.05, 2.4), Vector3(0, 0.03, 6.6), asphalt)
	# Painted bay where the car stands.
	for x in [-1.8, 1.8]:
		_box(root, Vector3(0.14, 0.02, 4.6), Vector3(x, 0.08, 0.4), yellow)
	# Canopy on two columns, with a pump at the foot of each.
	_box(root, Vector3(9.2, 0.45, 5.4), Vector3(0, 4.35, 0.2), white)
	_box(root, Vector3(9.4, 0.18, 5.6), Vector3(0, 4.16, 0.2), red)
	for x in [-3.5, 3.5]:
		_box(root, Vector3(0.34, 4.2, 0.34), Vector3(x, 2.1, -0.8), white)
		_box(root, Vector3(0.75, 1.6, 0.55), Vector3(x, 0.8, 0.3), red)
		_box(root, Vector3(0.5, 0.4, 0.58), Vector3(x, 1.28, 0.3), dark)
		_solid(root, Vector3(0.8, 2.0, 1.6), Vector3(x, 1.0, -0.25))
	# Attendant's kiosk and workshop at the back.
	_box(root, Vector3(4.2, 2.9, 2.6), Vector3(-4.4, 1.45, -3.9), white)
	_box(root, Vector3(4.5, 0.25, 2.9), Vector3(-4.4, 3.0, -3.9), red)
	_box(root, Vector3(2.4, 1.2, 0.08), Vector3(-4.4, 1.7, -2.57), dark)
	_solid(root, Vector3(4.2, 2.9, 2.6), Vector3(-4.4, 1.45, -3.9))
	_box(root, Vector3(0.24, 5.6, 0.24), Vector3(6.4, 2.8, 4.4), white)
	_box(root, Vector3(2.9, 1.5, 0.22), Vector3(6.0, 5.6, 4.4), blue)
	_solid(root, Vector3(0.4, 3.0, 0.4), Vector3(6.4, 1.5, 4.4))
	for turn in [0.0, PI]:
		var label := Label3D.new()
		label.text = "INFINITY FUEL\nREPAIR  •  RESPRAY"
		label.font_size = 44
		label.pixel_size = 0.006
		label.position = Vector3(6.0, 5.6, 4.4 + (0.13 if turn == 0.0 else -0.13))
		label.rotation.y = turn
		label.visibility_range_end = 90.0
		root.add_child(label)
	add_bay(root, Vector3(0, 0, 0.6))
	return root


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = Shapes.box(size)
	part.material_override = material
	part.position = at
	part.visibility_range_end = 150.0
	parent.add_child(part)


static func _solid(parent: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	body.add_child(shape_node)
	parent.add_child(body)
