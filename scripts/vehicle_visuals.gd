extends RefCounted
class_name VehicleVisuals

static func add_exterior_details(root: Node3D, width: float = 2.0, length: float = 4.2) -> void:
	var dark := _material(Color(0.025, 0.035, 0.045), 0.35, 0.42)
	var chrome := _material(Color(0.48, 0.53, 0.57), 0.72, 0.24)
	var headlamp := _material(Color(0.92, 0.96, 1.0), 0.12, 0.18, Color(0.65, 0.72, 0.85))
	var tail_lamp := _material(Color(0.72, 0.025, 0.018), 0.08, 0.2, Color(0.8, 0.015, 0.008))
	var rubber := _material(Color(0.018, 0.02, 0.024), 0.0, 0.9)
	var wheel_metal := _material(Color(0.34, 0.38, 0.42), 0.82, 0.22)
	var glass := _material(Color(0.07, 0.16, 0.21, 0.58), 0.35, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var trim := _material(Color(0.035, 0.045, 0.055), 0.5, 0.32)
	var upholstery := _material(Color(0.055, 0.065, 0.075), 0.0, 0.84)
	_add_box(root, "FrontBumper", Vector3(width + 0.12, 0.18, 0.16), Vector3(0, 0.48, length * 0.5), chrome)
	_add_box(root, "RearBumper", Vector3(width + 0.12, 0.18, 0.16), Vector3(0, 0.48, -length * 0.5), chrome)
	_add_box(root, "FrontGrille", Vector3(width * 0.34, 0.22, 0.035), Vector3(0, 0.76, length * 0.5 + 0.085), dark)
	_add_box(root, "LowerAirIntake", Vector3(width * 0.55, 0.09, 0.035), Vector3(0, 0.59, length * 0.5 + 0.09), dark)
	_add_box(root, "HoodPanel", Vector3(width * 0.86, 0.10, length * 0.27), Vector3(0, 1.08, length * 0.30), dark)
	_add_box(root, "RoofPanel", Vector3(width * 0.72, 0.10, length * 0.32), Vector3(0, 1.82, -0.05), dark)
	_add_box(root, "Dashboard", Vector3(width * 0.82, 0.18, 0.34), Vector3(0, 1.28, 0.62), upholstery)
	for seat_x in [-width * 0.23, width * 0.23]:
		_add_box(root, "SeatBase", Vector3(0.55, 0.16, 0.58), Vector3(seat_x, 0.94, -0.12), upholstery)
		_add_box(root, "SeatBack", Vector3(0.55, 0.62, 0.16), Vector3(seat_x, 1.28, -0.42), upholstery)
	var wheel_ring := TorusMesh.new()
	wheel_ring.inner_radius = 0.16
	wheel_ring.outer_radius = 0.21
	var steering := MeshInstance3D.new()
	steering.name = "SteeringWheel"
	steering.mesh = wheel_ring
	steering.material_override = dark
	steering.position = Vector3(-width * 0.24, 1.31, 0.68)
	steering.rotation.x = 0.18
	root.add_child(steering)
	for side in [-1.0, 1.0]:
		_add_box(root, "SideWindow", Vector3(0.055, 0.48, length * 0.28), Vector3(side * (width * 0.5 - 0.08), 1.48, -0.10), glass)
		_add_box(root, "FrontWindshield", Vector3(width * 0.74, 0.52, 0.06), Vector3(0, 1.50, length * 0.22), glass)
		_add_box(root, "RearWindshield", Vector3(width * 0.68, 0.45, 0.06), Vector3(0, 1.49, -length * 0.35), glass)
		_add_box(root, "DoorHandle", Vector3(0.18, 0.045, 0.035), Vector3(side * (width * 0.5 + 0.015), 1.02, -0.18), chrome)
		_add_box(root, "SideSkirt", Vector3(0.10, 0.16, length * 0.48), Vector3(side * (width * 0.5 + 0.015), 0.52, 0), trim)
		_add_box(root, "Headlamp", Vector3(0.42, 0.16, 0.055), Vector3(side * width * 0.34, 0.88, length * 0.5 + 0.09), headlamp)
		_add_box(root, "TailLamp", Vector3(0.38, 0.17, 0.055), Vector3(side * width * 0.35, 0.86, -length * 0.5 - 0.08), tail_lamp)
		_add_box(root, "SideMirror", Vector3(0.18, 0.14, 0.24), Vector3(side * (width * 0.5 + 0.08), 1.35, 0.78), dark)
		for axle in [-length * 0.32, length * 0.32]:
			var rim := MeshInstance3D.new()
			rim.name = "AlloyWheel"
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.22
			rim_mesh.bottom_radius = 0.22
			rim_mesh.height = 0.045
			rim.mesh = rim_mesh
			rim.material_override = wheel_metal
			rim.rotation.z = PI * 0.5
			rim.position = Vector3(side * (width * 0.5 + 0.012), 0.43, axle)
			root.add_child(rim)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.075
			hub_mesh.bottom_radius = 0.075
			hub_mesh.height = 0.055
			hub.mesh = hub_mesh
			hub.material_override = chrome
			hub.rotation.z = PI * 0.5
			hub.position = Vector3(side * (width * 0.5 + 0.04), 0.43, axle)
			root.add_child(hub)
	_add_box(root, "RearRegistrationPlate", Vector3(0.48, 0.14, 0.035), Vector3(0, 0.67, -length * 0.5 - 0.09), chrome)
	_add_box(root, "FrontRegistrationPlate", Vector3(0.48, 0.14, 0.035), Vector3(0, 0.67, length * 0.5 + 0.1), chrome)

static func _add_box(root: Node3D, label: String, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var item := MeshInstance3D.new()
	item.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.material_override = material
	item.position = at
	root.add_child(item)

static func _material(color: Color, metallic: float, roughness: float, emission: Color = Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
	return material
