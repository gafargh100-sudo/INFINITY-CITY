extends RefCounted

# Set dressing shared by destination buildings, venues and homes.
const MATERIALS = preload("res://scripts/material_library.gd")


static func box(parent: Node3D, size: Vector3, at: Vector3, material: Material, solid: bool = false) -> void:
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material
	mesh.position = at
	parent.add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		body.position = at
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		parent.add_child(body)


static func cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 14
	mesh.mesh = shape
	mesh.material_override = material
	mesh.position = at
	parent.add_child(mesh)


static func plant(parent: Node3D, at: Vector3) -> void:
	cylinder(parent, 0.26, 0.45, at + Vector3(0, 0.23, 0), MATERIALS.flat(Color(0.62, 0.32, 0.2), 0.8))
	for index in range(5):
		var leaf := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.62
		sphere.radial_segments = 8
		sphere.rings = 4
		leaf.mesh = sphere
		leaf.material_override = MATERIALS.flat(Color(0.12, 0.34 + 0.04 * index, 0.16), 0.9)
		var angle := TAU * float(index) / 5.0
		leaf.position = at + Vector3(cos(angle) * 0.16, 0.8 + 0.07 * index, sin(angle) * 0.16)
		leaf.rotation = Vector3(sin(angle) * 0.45, 0.0, -cos(angle) * 0.45)
		parent.add_child(leaf)


static func picture(parent: Node3D, at: Vector3, hue: float, facing_x: bool = false) -> void:
	var frame := MATERIALS.wood(Color(0.24, 0.15, 0.09))
	var canvas := MATERIALS.flat(Color.from_hsv(hue, 0.45, 0.72), 0.7)
	var accent := MATERIALS.flat(Color.from_hsv(fmod(hue + 0.4, 1.0), 0.5, 0.85), 0.7)
	var size := Vector3(0.06, 0.9, 1.3) if facing_x else Vector3(1.3, 0.9, 0.06)
	box(parent, size, at, frame)
	box(parent, size * Vector3(1.2 if facing_x else 0.86, 0.82, 0.86 if facing_x else 1.2), at, canvas)
	box(parent, size * Vector3(1.4 if facing_x else 0.3, 0.34, 0.3 if facing_x else 1.4), at + Vector3(0, -0.1, 0), accent)


# Stops drawing small props from far away, which keeps phones fast.
static func cull_small_props(root: Node, distance: float = 70.0) -> void:
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance.mesh != null and mesh_instance.visibility_range_end <= 0.0 and mesh_instance.mesh.get_aabb().get_longest_axis_size() < 3.0:
			mesh_instance.visibility_range_end = distance


# Floor, rug, skirting, art, plants and pendant lamps for a width x depth room.
static func dress_room(parent: Node3D, width: float, depth: float, floor_y: float, accent: Color, timber_floor: bool) -> void:
	var floor_material := MATERIALS.wood(Color(0.66, 0.46, 0.28)) if timber_floor else MATERIALS.tile(Color(0.82, 0.83, 0.82))
	box(parent, Vector3(width - 0.7, 0.04, depth - 0.7), Vector3(0, floor_y + 0.19, 0), floor_material)
	box(parent, Vector3(width * 0.42, 0.02, depth * 0.34), Vector3(0, floor_y + 0.23, 0.8), MATERIALS.fabric(accent))
	box(parent, Vector3(width * 0.36, 0.02, depth * 0.28), Vector3(0, floor_y + 0.245, 0.8), MATERIALS.fabric(accent.lightened(0.25)))
	var skirting := MATERIALS.wood(Color(0.30, 0.20, 0.13))
	box(parent, Vector3(width - 0.8, 0.18, 0.06), Vector3(0, floor_y + 0.3, -depth * 0.5 + 0.42), skirting)
	for side in [-1.0, 1.0]:
		box(parent, Vector3(0.06, 0.18, depth - 0.8), Vector3(side * (width * 0.5 - 0.42), floor_y + 0.3, 0), skirting)
		picture(parent, Vector3(side * (width * 0.5 - 0.42), floor_y + 2.3, -1.2), 0.08 if side < 0.0 else 0.56, true)
		plant(parent, Vector3(side * (width * 0.5 - 1.0), floor_y + 0.2, depth * 0.5 - 1.3))
		var pendant := Vector3(side * width * 0.24, floor_y + 3.7, -0.4)
		box(parent, Vector3(0.03, 0.8, 0.03), pendant + Vector3(0, 0.5, 0), MATERIALS.metal(Color(0.1, 0.1, 0.1)))
		cylinder(parent, 0.34, 0.22, pendant, MATERIALS.glow(Color(1.0, 0.86, 0.6), 1.6))
