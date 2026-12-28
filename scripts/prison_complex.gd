extends Node3D
class_name PrisonComplex

# Walled correctional compound: five cells, a day room and an exercise yard.
# Gates live in a separate node so navigation is baked with every doorway open.

const MATERIALS = preload("res://scripts/material_library.gd")

const CENTRE := Vector3(-80.0, 0.0, 120.0)
const CELL_SPAWN := Vector3(-80.0, 0.2, 131.0)
const RELEASE_POINT := Vector3(-80.0, 0.2, 102.6)
const OFFICER_POSITION := Vector3(-68.0, 0.2, 121.0)
const CELL_WIDTH := 6.4
const CELL_FRONT_Z := 126.0
const YARD_FENCE_Z := 119.0
const PLAYER_CELL_RECT := Rect2(-82.7, 126.4, 5.4, 9.0)
const CELLBLOCK_RECT := Rect2(-95.4, 119.4, 30.8, 16.0)
const FULL_RECT := Rect2(-95.4, 104.6, 30.8, 30.8)
const YARD_WANDER_RECT := Rect2(-94.0, 106.0, 28.0, 11.5)

const ACTIVITIES := [
	{"id": "bunk", "prompt": "REST ON BUNK", "position": Vector3(-81.6, 0.0, 133.8), "radius": 2.0},
	{"id": "canteen", "prompt": "COLLECT MEAL", "position": Vector3(-89.0, 0.0, 122.5), "radius": 2.6},
	{"id": "payphone", "prompt": "CALL HOME", "position": Vector3(-73.0, 0.0, 119.8), "radius": 2.0},
	{"id": "weights", "prompt": "LIFT WEIGHTS", "position": Vector3(-91.0, 0.0, 109.0), "radius": 2.8},
	{"id": "hoops", "prompt": "SHOOT HOOPS", "position": Vector3(-73.0, 0.0, 111.0), "radius": 4.0},
]

var _gates: Array[Dictionary] = []
var _sign: Label3D


static func phase_for_hour(hour: int) -> Dictionary:
	if hour == 7:
		return {"id": "breakfast", "name": "BREAKFAST", "cells_open": true, "yard_open": false}
	if hour == 12:
		return {"id": "lunch", "name": "LUNCH", "cells_open": true, "yard_open": false}
	if (hour >= 10 and hour < 12) or (hour >= 16 and hour < 19):
		return {"id": "recreation", "name": "YARD RECREATION", "cells_open": true, "yard_open": true}
	if hour == 19:
		return {"id": "association", "name": "DAY ROOM ASSOCIATION", "cells_open": true, "yard_open": false}
	return {"id": "lockup", "name": "CELL LOCK-UP", "cells_open": false, "yard_open": false}


static func allowed_rect(phase: Dictionary) -> Rect2:
	if bool(phase.get("yard_open", false)):
		return FULL_RECT
	if bool(phase.get("cells_open", false)):
		return CELLBLOCK_RECT
	return PLAYER_CELL_RECT


## The walk home from wherever an inmate is: through the yard gate, along the
## clear aisles of the day room and in at the cell door.
static func route_home(from: Vector3, cell: Vector3) -> Array[Vector3]:
	var route: Array[Vector3] = []
	var in_same_cell := from.z > CELL_FRONT_Z and absf(from.x - cell.x) < CELL_WIDTH * 0.5
	if not in_same_cell:
		if from.z < YARD_FENCE_Z + 0.5:
			route.append(Vector3(-80.0, cell.y, YARD_FENCE_Z - 1.2))
			route.append(Vector3(-80.0, cell.y, 120.5))
			route.append(Vector3(-80.0, cell.y, 125.2))
		elif from.z > CELL_FRONT_Z:
			route.append(Vector3(from.x, cell.y, CELL_FRONT_Z + 1.2))
			route.append(Vector3(from.x, cell.y, 125.2))
		else:
			route.append(Vector3(from.x, cell.y, 125.2))
		route.append(Vector3(cell.x, cell.y, 125.2))
		route.append(Vector3(cell.x, cell.y, CELL_FRONT_Z + 1.2))
	route.append(cell)
	return route


static func cell_centre(index: int) -> Vector3:
	return Vector3(-96.0 + CELL_WIDTH * (float(index) + 0.5), 0.2, 131.0)


static func nearest_activity(at: Vector3) -> Dictionary:
	for activity in ACTIVITIES:
		var spot: Vector3 = activity.position
		if Vector2(at.x - spot.x, at.z - spot.z).length() <= float(activity.radius):
			return activity
	return {}


func _ready() -> void:
	name = "PrisonComplex"
	_build_shell()
	_build_cells()
	_build_day_room()
	_build_yard()
	preload("res://scripts/interior_decor.gd").cull_small_props(self, 90.0)


func _build_shell() -> void:
	var concrete := MATERIALS.concrete(Color(0.52, 0.55, 0.56))
	var floor_material := MATERIALS.concrete(Color(0.40, 0.42, 0.43))
	var steel := MATERIALS.metal(Color(0.16, 0.19, 0.22))
	_box(self, Vector3(32.0, 0.06, 32.0), Vector3(-80.0, 0.03, 120.0), floor_material, false)
	_box(self, Vector3(32.6, 5.0, 0.6), Vector3(-80.0, 2.5, 136.0), concrete, true)
	_box(self, Vector3(0.6, 5.0, 32.6), Vector3(-96.0, 2.5, 120.0), concrete, true)
	_box(self, Vector3(0.6, 5.0, 32.6), Vector3(-64.0, 2.5, 120.0), concrete, true)
	_box(self, Vector3(13.0, 5.0, 0.6), Vector3(-89.5, 2.5, 104.0), concrete, true)
	_box(self, Vector3(13.0, 5.0, 0.6), Vector3(-70.5, 2.5, 104.0), concrete, true)
	_box(self, Vector3(6.0, 4.6, 0.3), Vector3(-80.0, 2.3, 104.0), steel, true)
	for bar in range(13):
		_box(self, Vector3(0.1, 4.6, 0.1), Vector3(-83.0 + float(bar) * 0.5, 2.3, 103.8), steel, false)
	for x in [-96.0, -64.0]:
		for z in [104.0, 136.0]:
			_box(self, Vector3(1.6, 8.0, 1.6), Vector3(x, 4.0, z), concrete, true)
			_box(self, Vector3(3.0, 0.25, 3.0), Vector3(x, 8.1, z), steel, false)
			_box(self, Vector3(3.2, 0.2, 3.2), Vector3(x, 10.0, z), steel, false)
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, 9.4, z)
			lamp.light_color = Color(0.9, 0.95, 1.0)
			lamp.omni_range = 16.0
			lamp.light_energy = 0.5
			add_child(lamp)
	_label("CITY CORRECTIONAL FACILITY", Vector3(-80.0, 5.6, 103.6), 72, Color(0.86, 0.9, 0.94))
	_sign = _label("", Vector3(-80.0, 4.4, 119.0), 40, Color(1.0, 0.82, 0.35))


func _build_cells() -> void:
	var wall := MATERIALS.brick(Color(0.62, 0.63, 0.60))
	var steel := MATERIALS.metal(Color(0.20, 0.23, 0.26))
	var frame := MATERIALS.metal(Color(0.10, 0.12, 0.14))
	var mattress := MATERIALS.fabric(Color(0.28, 0.34, 0.46))
	var linen := MATERIALS.fabric(Color(0.82, 0.82, 0.78))
	var porcelain := MATERIALS.flat(Color(0.88, 0.90, 0.90), 0.2)
	var timber := MATERIALS.wood(Color(0.45, 0.32, 0.21))
	for index in range(6):
		var edge := -96.0 + CELL_WIDTH * float(index)
		if index > 0 and index < 5:
			_box(self, Vector3(0.25, 3.0, 10.0), Vector3(edge, 1.5, 131.0), wall, true)
	for index in range(5):
		var centre_x := cell_centre(index).x
		# Fixed bars on both sides of the 2.4 m doorway.
		for side in [-1.0, 1.0]:
			_box(self, Vector3(2.0, 0.12, 0.14), Vector3(centre_x + side * 2.2, 2.95, CELL_FRONT_Z), steel, false)
			_collider(self, Vector3(2.0, 3.0, 0.18), Vector3(centre_x + side * 2.2, 1.5, CELL_FRONT_Z))
			for bar in range(7):
				_box(self, Vector3(0.07, 3.0, 0.07), Vector3(centre_x + side * (1.3 + float(bar) * 0.3), 1.5, CELL_FRONT_Z), steel, false)
		# Bunk beds with mattresses and pillows.
		for level in [0.45, 1.65]:
			_box(self, Vector3(1.2, 0.1, 2.5), Vector3(centre_x - 2.3, level, 134.4), frame, level < 1.0)
			_box(self, Vector3(1.1, 0.16, 2.4), Vector3(centre_x - 2.3, level + 0.13, 134.4), mattress, false)
			_box(self, Vector3(0.8, 0.14, 0.45), Vector3(centre_x - 2.3, level + 0.28, 135.2), linen, false)
		for post_z in [133.2, 135.6]:
			_box(self, Vector3(0.08, 2.0, 0.08), Vector3(centre_x - 1.75, 1.0, post_z), frame, false)
		# Toilet, basin, mirror, desk, stool, shelf and barred window.
		_box(self, Vector3(0.55, 0.45, 0.7), Vector3(centre_x + 2.5, 0.22, 135.2), porcelain, true)
		_box(self, Vector3(0.55, 0.6, 0.2), Vector3(centre_x + 2.5, 0.7, 135.55), porcelain, false)
		_box(self, Vector3(0.7, 0.18, 0.5), Vector3(centre_x + 1.4, 0.95, 135.4), porcelain, false)
		_box(self, Vector3(0.6, 0.8, 0.04), Vector3(centre_x + 1.4, 1.7, 135.66), MATERIALS.metal(Color(0.7, 0.78, 0.82)), false)
		_box(self, Vector3(0.8, 0.08, 1.3), Vector3(centre_x + 2.6, 0.85, 131.0), timber, true)
		_box(self, Vector3(0.5, 0.5, 0.5), Vector3(centre_x + 1.8, 0.25, 131.0), timber, true)
		_box(self, Vector3(0.35, 0.05, 1.5), Vector3(centre_x + 2.8, 1.75, 131.0), timber, false)
		for book in range(5):
			_box(self, Vector3(0.22, 0.32, 0.1), Vector3(centre_x + 2.8, 1.94, 130.5 + float(book) * 0.13), MATERIALS.flat(Color.from_hsv(float(book) * 0.19, 0.6, 0.6), 0.7), false)
		_box(self, Vector3(1.4, 0.8, 0.05), Vector3(centre_x, 2.3, 135.66), MATERIALS.glow(Color(0.55, 0.72, 0.92), 0.8), false)
		for bar in range(5):
			_box(self, Vector3(0.05, 0.8, 0.05), Vector3(centre_x - 0.5 + float(bar) * 0.25, 2.3, 135.6), steel, false)
		_label("CELL %d%s" % [index + 1, "  •  YOURS" if index == 2 else ""], Vector3(centre_x, 3.35, CELL_FRONT_Z), 30, Color(0.9, 0.92, 0.95))


func _build_day_room() -> void:
	var steel := MATERIALS.metal(Color(0.34, 0.37, 0.40))
	var table := MATERIALS.wood(Color(0.50, 0.38, 0.26))
	var fence := MATERIALS.metal(Color(0.12, 0.15, 0.17))
	for x in [-86.0, -75.0, -70.0]:  # keep the walk from your cell to the yard gate clear
		_box(self, Vector3(2.4, 0.1, 1.2), Vector3(x, 0.85, 123.0), table, true)
		_box(self, Vector3(0.2, 0.8, 0.2), Vector3(x, 0.4, 123.0), steel, false)
		for bench_z in [121.9, 124.1]:
			_box(self, Vector3(2.4, 0.1, 0.4), Vector3(x, 0.5, bench_z), steel, true)
		_box(self, Vector3(0.5, 0.06, 0.35), Vector3(x - 0.5, 0.94, 123.0), MATERIALS.flat(Color(0.8, 0.5, 0.2), 0.6), false)
	# Serving counter, pay phone and wall television.
	_box(self, Vector3(4.0, 1.1, 1.0), Vector3(-92.0, 0.55, 122.5), steel, true)
	for tray in range(4):
		_box(self, Vector3(0.6, 0.12, 0.5), Vector3(-93.4 + float(tray) * 0.9, 1.17, 122.5), MATERIALS.flat(Color.from_hsv(0.07 + float(tray) * 0.07, 0.65, 0.75), 0.6), false)
	_box(self, Vector3(0.6, 1.0, 0.3), Vector3(-73.0, 1.4, 119.4), MATERIALS.flat(Color(0.08, 0.2, 0.45), 0.4), false)
	_box(self, Vector3(0.12, 3.0, 2.6), Vector3(-95.6, 2.6, 122.5), MATERIALS.glow(Color(0.2, 0.45, 0.65), 0.7), false)
	# Fence between the day room and the yard, with a gate gap at x = -80.
	for segment in [[-96.0, -82.0], [-78.0, -64.0]]:
		var from: float = segment[0]
		var to: float = segment[1]
		var middle := (from + to) * 0.5
		_collider(self, Vector3(to - from, 3.4, 0.2), Vector3(middle, 1.7, YARD_FENCE_Z))
		for rail in [0.3, 3.35]:
			_box(self, Vector3(to - from, 0.1, 0.1), Vector3(middle, rail, YARD_FENCE_Z), fence, false)
		var x := from
		while x <= to:
			_box(self, Vector3(0.06, 3.4, 0.06), Vector3(x, 1.7, YARD_FENCE_Z), fence, false)
			x += 0.5


func _build_yard() -> void:
	var court := MATERIALS.flat(Color(0.55, 0.26, 0.16), 0.9)
	var line := MATERIALS.flat(Color(0.92, 0.92, 0.88), 0.8)
	var steel := MATERIALS.metal(Color(0.22, 0.25, 0.28))
	var black := MATERIALS.flat(Color(0.04, 0.04, 0.05), 0.5)
	var timber := MATERIALS.wood(Color(0.46, 0.33, 0.22))
	_box(self, Vector3(10.0, 0.04, 9.0), Vector3(-73.0, 0.08, 111.0), court, false)
	for offset in [-5.0, 0.0, 5.0]:
		_box(self, Vector3(0.1, 0.02, 9.0), Vector3(-73.0 + offset, 0.11, 111.0), line, false)
	for offset in [-4.5, 4.5]:
		_box(self, Vector3(10.0, 0.02, 0.1), Vector3(-73.0, 0.11, 111.0 + offset), line, false)
	_box(self, Vector3(0.16, 3.2, 0.16), Vector3(-67.6, 1.6, 111.0), steel, true)
	_box(self, Vector3(0.1, 1.1, 1.8), Vector3(-67.8, 3.4, 111.0), line, false)
	var hoop := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.28
	ring.outer_radius = 0.34
	hoop.mesh = ring
	hoop.material_override = MATERIALS.flat(Color(0.95, 0.4, 0.08), 0.4)
	hoop.position = Vector3(-68.2, 3.05, 111.0)
	add_child(hoop)
	for index in range(2):
		var z := 107.5 + float(index) * 3.0
		_box(self, Vector3(1.8, 0.18, 0.5), Vector3(-91.0, 0.5, z), black, true)
		_box(self, Vector3(0.08, 0.08, 2.2), Vector3(-91.7, 1.15, z), steel, false)
		for side in [-1.0, 1.0]:
			_box(self, Vector3(0.14, 0.6, 0.14), Vector3(-91.7, 0.6, z + side * 0.6), steel, false)
			_box(self, Vector3(0.14, 0.55, 0.55), Vector3(-91.7, 1.15, z + side * 1.0), black, false)
	for x in [-88.0, -84.0]:
		_box(self, Vector3(2.6, 0.14, 0.6), Vector3(x, 0.55, 105.4), timber, true)
		_box(self, Vector3(2.6, 0.6, 0.12), Vector3(x, 1.0, 105.05), timber, false)


# Builds the sliding cell doors and yard gate. Call after navigation is baked.
func build_gates(parent: Node3D) -> void:
	var steel := MATERIALS.metal(Color(0.30, 0.34, 0.38))
	for index in range(5):
		_add_gate(parent, Vector3(cell_centre(index).x, 0.0, CELL_FRONT_Z), 2.4, "cell", steel)
	_add_gate(parent, Vector3(-80.0, 0.0, YARD_FENCE_Z), 4.0, "yard", steel)


func _add_gate(parent: Node3D, at: Vector3, width: float, kind: String, material: Material) -> void:
	var gate := StaticBody3D.new()
	gate.name = "Gate_%s_%d" % [kind, _gates.size()]
	gate.position = at
	parent.add_child(gate)
	var shape := _collider(gate, Vector3(width, 3.0, 0.16), Vector3(0.0, 1.5, 0.0))
	var bar := -width * 0.5
	while bar <= width * 0.5 + 0.01:
		_box(gate, Vector3(0.08, 3.0, 0.08), Vector3(bar, 1.5, 0.05), material, false)
		bar += 0.3
	for rail in [0.12, 1.5, 2.94]:
		_box(gate, Vector3(width, 0.1, 0.12), Vector3(0.0, rail, 0.05), material, false)
	_gates.append({"node": gate, "shape": shape, "kind": kind, "closed": at, "width": width})


## Cell doors stay open this long after lock-up so everyone can walk in.
const LOCKUP_GRACE := 30.0
var _phase_serial := 0


func apply_phase(phase: Dictionary) -> void:
	_phase_serial += 1
	if str(phase.get("id", "")) == "lockup" and not _gates.is_empty():
		var serial := _phase_serial
		if is_instance_valid(_sign):
			_sign.text = str(phase.get("name", ""))
		await get_tree().create_timer(LOCKUP_GRACE, false, true).timeout
		if serial != _phase_serial:
			return
	for gate in _gates:
		var open := bool(phase.get("yard_open" if gate.kind == "yard" else "cells_open", false))
		var node: Node3D = gate.node
		var closed: Vector3 = gate.closed
		node.position = closed + (Vector3(float(gate.width), 0.0, 0.12) if open else Vector3.ZERO)
		(gate.shape as CollisionShape3D).set_deferred("disabled", open)
	if is_instance_valid(_sign):
		_sign.text = str(phase.get("name", ""))


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, solid: bool) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	if solid:
		var body := StaticBody3D.new()
		body.position = at
		mesh.position = Vector3.ZERO
		body.add_child(mesh)
		_collider(body, size, Vector3.ZERO)
		body.add_to_group("prison_solids")
		parent.add_child(body)
	else:
		parent.add_child(mesh)


func _collider(parent: Node3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	shape_node.position = at
	if parent is CollisionObject3D:
		parent.add_child(shape_node)
	else:
		var body := StaticBody3D.new()
		body.add_to_group("prison_solids")
		body.add_child(shape_node)
		parent.add_child(body)
	return shape_node


func _label(text: String, at: Vector3, font_size: int, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.font_size = font_size
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(label)
	return label
