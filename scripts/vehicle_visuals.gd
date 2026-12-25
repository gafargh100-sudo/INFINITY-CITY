extends RefCounted
class_name VehicleVisuals

# Shared mobile-friendly procedural vehicle kit. The shell uses tapered, bevelled
# loft sections instead of the old pair of rectangular boxes.
static func add_vehicle_shell(root: Node3D, paint: Material, _glass: Material, width: float = 2.05, length: float = 4.25, style: String = "sedan") -> void:
	var half := width * 0.5
	var rear := length * 0.5
	var body_sections: Array = [
		[-rear, half * 0.82, 0.50, 0.91],
		[-rear * 0.88, half * 0.94, 0.43, 1.02],
		[-rear * 0.58, half, 0.43, 1.13],
		[rear * 0.34, half, 0.43, 1.13],
		[rear * 0.72, half * 0.94, 0.46, 1.04],
		[rear, half * 0.82, 0.52, 0.92]
	]
	_add_loft(root, "PaintedBodyShell", body_sections, paint)
	var cabin_half := half * 0.75
	if style == "suv" or style == "offroad" or style == "van":
		cabin_half = half * 0.79
	if style == "coupe":
		cabin_half = half * 0.70
	if style == "micro":
		cabin_half = half * 0.74
	# Keep the roof as solid painted bodywork, but leave the cabin sides and ends
	# open. The window panes and A/B/C pillars are added by add_exterior_details().
	# A closed loft here would put opaque triangles directly behind the glass and
	# block the driver's view from the cockpit camera.
	_add_box(root, "PaintedCabinRoof", Vector3(cabin_half * 1.96, 0.12, rear * 0.76), Vector3(0.0, 1.82, 0.12), paint)


static func _add_loft(root: Node3D, label: String, sections: Array, material: Material) -> void:
	var rings: Array = []
	for section in sections:
		var z := float(section[0])
		var half_width := float(section[1])
		var low := float(section[2])
		var high := float(section[3])
		rings.append([
			Vector3(-half_width, low, z),
			Vector3(-half_width, high, z),
			Vector3(half_width, high, z),
			Vector3(half_width, low, z)
		])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for ring_index in range(rings.size() - 1):
		var a: Array = rings[ring_index]
		var b: Array = rings[ring_index + 1]
		for edge in range(4):
			var next_edge := (edge + 1) % 4
			surface.add_vertex(a[edge])
			surface.add_vertex(b[next_edge])
			surface.add_vertex(a[next_edge])
			surface.add_vertex(a[edge])
			surface.add_vertex(b[edge])
			surface.add_vertex(b[next_edge])
	var first: Array = rings[0]
	var last: Array = rings[rings.size() - 1]
	surface.add_vertex(first[0])
	surface.add_vertex(first[1])
	surface.add_vertex(first[2])
	surface.add_vertex(first[0])
	surface.add_vertex(first[2])
	surface.add_vertex(first[3])
	surface.add_vertex(last[0])
	surface.add_vertex(last[2])
	surface.add_vertex(last[1])
	surface.add_vertex(last[0])
	surface.add_vertex(last[3])
	surface.add_vertex(last[2])
	surface.generate_normals()
	var mesh := surface.commit()
	var shell := MeshInstance3D.new()
	shell.name = label
	shell.mesh = mesh
	root.add_child(shell)


static func add_exterior_details(root: Node3D, width: float = 2.0, length: float = 4.2, add_tires: bool = false) -> void:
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
	var half := width * 0.5
	var rear := length * 0.5

	_add_box(root, "FrontBumper", Vector3(width + 0.10, 0.16, 0.15), Vector3(0, 0.49, rear), chrome)
	_add_box(root, "RearBumper", Vector3(width + 0.10, 0.16, 0.15), Vector3(0, 0.49, -rear), chrome)
	_add_box(root, "FrontGrille", Vector3(width * 0.34, 0.22, 0.035), Vector3(0, 0.76, rear + 0.075), dark)
	# Three narrow grille bars give the front fascia depth without adding lights or shaders.
	for grille_index in range(3):
		_add_box(root, "GrilleBar", Vector3(width * 0.30, 0.018, 0.025), Vector3(0, 0.70 + float(grille_index) * 0.055, rear + 0.098), chrome)
	_add_box(root, "LowerAirIntake", Vector3(width * 0.55, 0.08, 0.035), Vector3(0, 0.59, rear + 0.08), dark)
	_add_box(root, "HoodHighlight", Vector3(width * 0.68, 0.025, length * 0.20), Vector3(0, 1.125, length * 0.30), chrome)
	_add_box(root, "HoodCharacterLineLeft", Vector3(0.018, 0.012, length * 0.25), Vector3(-width * 0.31, 1.14, length * 0.30), chrome)
	_add_box(root, "HoodCharacterLineRight", Vector3(0.018, 0.012, length * 0.25), Vector3(width * 0.31, 1.14, length * 0.30), chrome)
	_add_box(root, "RoofTrim", Vector3(width * 0.68, 0.035, length * 0.23), Vector3(0, 1.90, -0.03), trim)
	_add_box(root, "LeftRockerPanel", Vector3(0.10, 0.16, length * 0.48), Vector3(-half - 0.015, 0.55, 0), trim)
	_add_box(root, "RightRockerPanel", Vector3(0.10, 0.16, length * 0.48), Vector3(half + 0.015, 0.55, 0), trim)
	_add_box(root, "Dashboard", Vector3(width * 0.82, 0.18, 0.42), Vector3(0, 1.27, 0.62), upholstery)
	var display_material := _material(Color(0.025, 0.12, 0.16), 0.22, 0.18, Color(0.02, 0.20, 0.24))
	_add_box(root, "InstrumentCluster", Vector3(0.66, 0.27, 0.055), Vector3(-width * 0.22, 1.43, 0.79), display_material)
	_add_box(root, "InfotainmentScreen", Vector3(0.56, 0.38, 0.06), Vector3(0.0, 1.43, 0.80), display_material)
	# Small illuminated analogue-style dials make the driver's cockpit read through the glass.
	var dial_material := _material(Color(0.018, 0.045, 0.052), 0.12, 0.28, Color(0.04, 0.32, 0.38))
	var dial_ring_material := _material(Color(0.42, 0.48, 0.48), 0.72, 0.25)
	for dial_x in [-width * 0.34, -width * 0.12]:
		var dial := MeshInstance3D.new()
		var dial_mesh := CylinderMesh.new()
		dial_mesh.top_radius = 0.082
		dial_mesh.bottom_radius = 0.082
		dial_mesh.height = 0.018
		dial.mesh = dial_mesh
		dial.material_override = dial_material
		dial.rotation.x = PI * 0.5
		dial.position = Vector3(dial_x, 1.44, 0.835)
		root.add_child(dial)
		var dial_ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.078
		ring_mesh.outer_radius = 0.092
		dial_ring.mesh = ring_mesh
		dial_ring.material_override = dial_ring_material
		dial_ring.rotation.x = PI * 0.5
		dial_ring.position = Vector3(dial_x, 1.44, 0.85)
		root.add_child(dial_ring)
		_add_box(root, "GaugeNeedle", Vector3(0.012, 0.052, 0.012), Vector3(dial_x + 0.012, 1.45, 0.862), chrome)
	for vent_x in [-0.62, 0.62]:
		_add_box(root, "AirVent", Vector3(0.30, 0.10, 0.045), Vector3(vent_x, 1.31, 0.83), chrome)
		for vent_slit in range(3):
			_add_box(root, "VentSlat", Vector3(0.22, 0.012, 0.018), Vector3(vent_x, 1.31 + (float(vent_slit) - 1.0) * 0.026, 0.858), dark)
	_add_box(root, "Glovebox", Vector3(0.68, 0.16, 0.035), Vector3(width * 0.25, 1.12, 0.83), upholstery)
	_add_box(root, "RearViewMirrorStem", Vector3(0.045, 0.20, 0.045), Vector3(0.0, 1.78, 0.76), trim)
	_add_box(root, "RearViewMirror", Vector3(0.32, 0.10, 0.07), Vector3(0.0, 1.88, 0.76), dark)
	for visor_x in [-0.58, 0.58]:
		_add_box(root, "SunVisor", Vector3(0.42, 0.07, 0.18), Vector3(visor_x, 1.82, 0.68), upholstery)
	_add_box(root, "CentreConsole", Vector3(0.48, 0.22, 0.92), Vector3(0.0, 0.82, 0.03), dark)
	_add_box(root, "GearSelector", Vector3(0.12, 0.28, 0.12), Vector3(0.0, 1.02, 0.28), chrome)
	for seat_x in [-width * 0.22, width * 0.22]:
		_add_box(root, "SeatBase", Vector3(0.55, 0.16, 0.62), Vector3(seat_x, 0.96, -0.12), upholstery)
		_add_box(root, "SeatBack", Vector3(0.55, 0.62, 0.17), Vector3(seat_x, 1.29, -0.42), upholstery)
		_add_box(root, "SeatHeadrest", Vector3(0.34, 0.26, 0.20), Vector3(seat_x, 1.72, -0.40), upholstery)
		_add_box(root, "DoorInteriorTrim", Vector3(0.10, 0.46, length * 0.38), Vector3(seat_x * 2.0, 1.08, -0.05), upholstery)
	var steering := Node3D.new()
	steering.name = "SteeringWheel"
	steering.position = Vector3(-width * 0.22, 1.31, 0.66)
	steering.rotation.x = 0.18
	root.add_child(steering)
	var wheel_ring := MeshInstance3D.new()
	var wheel_ring_mesh := TorusMesh.new()
	wheel_ring_mesh.inner_radius = 0.14
	wheel_ring_mesh.outer_radius = 0.18
	wheel_ring.mesh = wheel_ring_mesh
	wheel_ring.material_override = dark
	steering.add_child(wheel_ring)
	var wheel_hub := MeshInstance3D.new()
	var wheel_hub_mesh := CylinderMesh.new()
	wheel_hub_mesh.top_radius = 0.085
	wheel_hub_mesh.bottom_radius = 0.085
	wheel_hub_mesh.height = 0.10
	wheel_hub.mesh = wheel_hub_mesh
	wheel_hub.material_override = chrome
	wheel_hub.rotation.x = -PI * 0.5
	wheel_hub.position.z = -0.015
	steering.add_child(wheel_hub)
	for spoke_angle in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
		var spoke := MeshInstance3D.new()
		var spoke_mesh := BoxMesh.new()
		spoke_mesh.size = Vector3(0.055, 0.19, 0.045)
		spoke.mesh = spoke_mesh
		spoke.material_override = dark
		spoke.position = Vector3(0.0, 0.095, 0.0)
		spoke.rotation.z = spoke_angle
		steering.add_child(spoke)
	for side in [-1.0, 1.0]:
		_add_box(root, "SideWindow", Vector3(0.045, 0.66, length * 0.24), Vector3(side * (half * 0.76), 1.48, -0.08), glass)
		# A restrained shoulder crease and lower sill break up the otherwise flat door slab.
		_add_box(root, "DoorShoulderCrease", Vector3(0.035, 0.035, length * 0.40), Vector3(side * (half + 0.018), 0.91, -0.04), chrome)
		_add_box(root, "DoorLowerContour", Vector3(0.025, 0.025, length * 0.34), Vector3(side * (half + 0.018), 0.69, -0.05), trim)
		_add_box(root, "A_Pillar", Vector3(0.12, 0.82, 0.14), Vector3(side * (half * 0.73), 1.50, 0.72), dark)
		_add_box(root, "B_Pillar", Vector3(0.12, 0.78, 0.14), Vector3(side * (half * 0.73), 1.48, -0.22), dark)
		_add_box(root, "C_Pillar", Vector3(0.12, 0.76, 0.14), Vector3(side * (half * 0.73), 1.46, -0.82), dark)
		_add_box(root, "DoorHandle", Vector3(0.17, 0.035, 0.035), Vector3(side * (half + 0.012), 0.99, -0.18), chrome)
		_add_box(root, "DoorSill", Vector3(0.09, 0.14, length * 0.45), Vector3(side * (half + 0.012), 0.54, 0), trim)
	# Sloped glazing reads more like a real vehicle and keeps the driver's sightline clear.
	_add_box(root, "FrontWindshield", Vector3(width * 0.69, 0.78, 0.045), Vector3(0, 1.47, length * 0.22), glass, Vector3(-0.28, 0.0, 0.0))
	_add_box(root, "RearWindshield", Vector3(width * 0.63, 0.62, 0.045), Vector3(0, 1.47, -length * 0.34), glass, Vector3(0.24, 0.0, 0.0))
	_add_box(root, "DriverBrakePedal", Vector3(0.14, 0.20, 0.08), Vector3(-width * 0.22, 0.63, 0.92), chrome)
	_add_box(root, "DriverAcceleratorPedal", Vector3(0.12, 0.20, 0.08), Vector3(-width * 0.08, 0.63, 0.92), chrome)
	for side in [-1.0, 1.0]:
		_add_box(root, "Headlamp", Vector3(0.40, 0.15, 0.055), Vector3(side * width * 0.33, 0.87, rear + 0.085), headlamp)
		_add_box(root, "TailLamp", Vector3(0.36, 0.16, 0.055), Vector3(side * width * 0.34, 0.84, -rear - 0.08), tail_lamp)
		_add_box(root, "SideMirror", Vector3(0.17, 0.13, 0.22), Vector3(side * (half + 0.09), 1.34, 0.78), dark)
		for axle in [-length * 0.32, length * 0.32]:
			if add_tires:
				var tyre := MeshInstance3D.new()
				tyre.name = ("FrontTyre_" if axle > 0.0 else "RearTyre_") + ("Left" if side < 0.0 else "Right")
				var tyre_mesh := CylinderMesh.new()
				tyre_mesh.top_radius = 0.40
				tyre_mesh.bottom_radius = 0.40
				tyre_mesh.height = 0.24
				tyre.mesh = tyre_mesh
				tyre.material_override = rubber
				tyre.rotation.z = PI * 0.5
				tyre.position = Vector3(side * (half + 0.012), 0.43, axle)
				root.add_child(tyre)
			var brake_disc := MeshInstance3D.new()
			brake_disc.name = "BrakeDisc"
			var disc_mesh := CylinderMesh.new()
			disc_mesh.top_radius = 0.31
			disc_mesh.bottom_radius = 0.31
			disc_mesh.height = 0.035
			brake_disc.mesh = disc_mesh
			brake_disc.material_override = chrome
			brake_disc.rotation.z = PI * 0.5
			brake_disc.position = Vector3(side * (half + 0.025), 0.43, axle)
			root.add_child(brake_disc)
			var wheel_rim := MeshInstance3D.new()
			wheel_rim.name = "AlloyWheel"
			var rim_mesh := TorusMesh.new()
			rim_mesh.inner_radius = 0.17
			rim_mesh.outer_radius = 0.205
			wheel_rim.mesh = rim_mesh
			wheel_rim.material_override = wheel_metal
			wheel_rim.rotation.y = PI * 0.5
			wheel_rim.position = Vector3(side * (half + 0.052), 0.43, axle)
			root.add_child(wheel_rim)
			for spoke_index in range(5):
				var spoke := MeshInstance3D.new()
				spoke.name = "AlloySpoke"
				var spoke_mesh := BoxMesh.new()
				spoke_mesh.size = Vector3(0.045, 0.20, 0.052)
				spoke.mesh = spoke_mesh
				spoke.material_override = wheel_metal
				var spoke_angle := TAU * float(spoke_index) / 5.0
				spoke.position = Vector3(side * (half + 0.054), 0.43 + cos(spoke_angle) * 0.105, axle + sin(spoke_angle) * 0.105)
				spoke.rotation.x = spoke_angle
				root.add_child(spoke)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.078
			hub_mesh.bottom_radius = 0.078
			hub_mesh.height = 0.065
			hub.mesh = hub_mesh
			hub.material_override = chrome
			hub.rotation.z = PI * 0.5
			hub.position = Vector3(side * (half + 0.075), 0.43, axle)
			root.add_child(hub)
			for lug_index in range(5):
				var lug := MeshInstance3D.new()
				var lug_mesh := SphereMesh.new()
				lug_mesh.radius = 0.018
				lug_mesh.height = 0.036
				lug.mesh = lug_mesh
				lug.material_override = dark
				var lug_angle := TAU * float(lug_index) / 5.0
				lug.position = Vector3(side * (half + 0.078), 0.43 + cos(lug_angle) * 0.052, axle + sin(lug_angle) * 0.052)
				root.add_child(lug)
			var arch := MeshInstance3D.new()
			var arch_mesh := TorusMesh.new()
			arch_mesh.inner_radius = 0.44
			arch_mesh.outer_radius = 0.52
			arch.mesh = arch_mesh
			arch.material_override = trim
			arch.rotation.z = PI * 0.5
			arch.position = Vector3(side * (half - 0.06), 0.44, axle)
			root.add_child(arch)
	_add_box(root, "RearRegistrationPlate", Vector3(0.46, 0.13, 0.035), Vector3(0, 0.66, -rear - 0.085), chrome)
	_add_box(root, "FrontRegistrationPlate", Vector3(0.46, 0.13, 0.035), Vector3(0, 0.66, rear + 0.09), chrome)
	_add_box(root, "RearDiffuser", Vector3(width * 0.62, 0.12, 0.22), Vector3(0, 0.43, -rear + 0.06), dark)
	_add_box(root, "ExhaustTipLeft", Vector3(0.10, 0.08, 0.18), Vector3(-width * 0.28, 0.40, -rear - 0.06), chrome)
	_add_box(root, "ExhaustTipRight", Vector3(0.10, 0.08, 0.18), Vector3(width * 0.28, 0.40, -rear - 0.06), chrome)


static func add_vehicle_identity_details(root: Node3D, vehicle_id: String, width: float = 2.05, length: float = 4.25) -> void:
	var dark := _material(Color(0.025, 0.032, 0.038), 0.28, 0.52)
	var trim := _material(Color(0.32, 0.36, 0.39), 0.68, 0.32)
	var paint_accent := _material(Color(0.68, 0.70, 0.72), 0.62, 0.28)
	var half := width * 0.5
	var rear := length * 0.5
	if vehicle_id in ["premium_suv", "luxury_suv"]:
		for side in [-1.0, 1.0]:
			_add_box(root, "SUV_RoofRail", Vector3(0.075, 0.07, length * 0.62), Vector3(side * width * 0.34, 1.98, -0.02), trim)
			_add_box(root, "SUV_WheelArchAccent", Vector3(0.10, 0.16, 0.96), Vector3(side * (half + 0.035), 0.79, 0.0), dark)
	elif vehicle_id == "offroad_4x4":
		var spare := MeshInstance3D.new()
		spare.name = "Offroad_RearSpareWheel"
		var spare_mesh := CylinderMesh.new()
		spare_mesh.top_radius = 0.39
		spare_mesh.bottom_radius = 0.39
		spare_mesh.height = 0.19
		spare.mesh = spare_mesh
		spare.material_override = dark
		spare.rotation.x = PI * 0.5
		spare.position = Vector3(0.0, 1.05, -rear - 0.20)
		root.add_child(spare)
		for side in [-1.0, 1.0]:
			_add_box(root, "Offroad_FenderFlare", Vector3(0.12, 0.16, 0.96), Vector3(side * (half + 0.045), 0.79, 0.0), dark)
			_add_box(root, "Offroad_SideStep", Vector3(0.16, 0.11, length * 0.48), Vector3(side * (half + 0.08), 0.48, 0.0), trim)
	elif vehicle_id in ["sport_coupe", "performance_coupe", "grand_tourer", "hypercar", "ultra_luxury_gt"]:
		_add_box(root, "Sport_RearDiffuser", Vector3(width * 0.72, 0.10, 0.24), Vector3(0.0, 0.43, -rear - 0.05), dark)
		_add_box(root, "Sport_RearWing", Vector3(width * 0.72, 0.055, 0.20), Vector3(0.0, 1.47, -rear * 0.76), paint_accent)
		for side in [-1.0, 1.0]:
			_add_box(root, "Sport_WingSupport", Vector3(0.055, 0.20, 0.06), Vector3(side * width * 0.26, 1.36, -rear * 0.76), dark)
	elif vehicle_id == "delivery_van":
		for side in [-1.0, 1.0]:
			_add_box(root, "Van_SlidingDoorSeam", Vector3(0.025, 0.76, length * 0.38), Vector3(side * (half + 0.015), 1.0, -0.12), trim)
			_add_box(root, "Van_CargoProtection", Vector3(0.035, 0.12, length * 0.34), Vector3(side * (half + 0.025), 0.58, -0.12), dark)
		_add_box(root, "Van_RearStep", Vector3(width * 0.64, 0.12, 0.28), Vector3(0.0, 0.42, -rear - 0.12), dark)
	elif vehicle_id in ["city_micro", "economy_hatch"]:
		_add_box(root, "Micro_FrontProtection", Vector3(width * 0.82, 0.13, 0.13), Vector3(0.0, 0.48, rear + 0.08), dark)
		_add_box(root, "Micro_RearRoofSpoiler", Vector3(width * 0.48, 0.055, 0.18), Vector3(0.0, 1.88, -rear * 0.54), trim)


static func _add_box(root: Node3D, label: String, dimensions: Vector3, at: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> void:
	var item := MeshInstance3D.new()
	item.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.material_override = material
	item.position = at
	item.rotation = rotation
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
