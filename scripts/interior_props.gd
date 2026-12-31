extends RefCounted
## Box-built furniture and signs shared by the building interiors.

static func add_desk(parent: Node3D, origin: Vector3, width: float, top_material: Material, frame_material: Material) -> void:
	add_piece(parent, Vector3(width, 0.14, 0.82), origin + Vector3(0, 0.92, 0), top_material, true)
	for x in [-width * 0.43, width * 0.43]:
		add_piece(parent, Vector3(0.12, 0.9, 0.68), origin + Vector3(x, 0.45, 0), frame_material, true)
	add_piece(parent, Vector3(width * 0.32, 0.34, 0.68), origin + Vector3(0, 0.64, -0.04), frame_material, false)


static func add_chair(parent: Node3D, origin: Vector3, seat_material: Material, frame_material: Material) -> void:
	Seating.add(parent, origin + Vector3(0, 0.63, 0), Vector3(0, 0, 1), 0.62, 0.62)
	add_piece(parent, Vector3(0.62, 0.14, 0.62), origin + Vector3(0, 0.56, 0), seat_material, true)
	add_piece(parent, Vector3(0.62, 0.72, 0.12), origin + Vector3(0, 0.94, -0.25), seat_material, true)
	for x in [-0.24, 0.24]:
		for z in [-0.23, 0.23]:
			add_piece(parent, Vector3(0.07, 0.54, 0.07), origin + Vector3(x, 0.27, z), frame_material, true)


static func add_monitor(parent: Node3D, origin: Vector3, screen_material: Material, frame_material: Material) -> void:
	add_piece(parent, Vector3(0.08, 0.38, 0.08), origin + Vector3(0, 0.2, 0), frame_material, false)
	add_piece(parent, Vector3(0.78, 0.52, 0.08), origin + Vector3(0, 0.53, 0), screen_material, false)
	add_piece(parent, Vector3(0.9, 0.06, 0.22), origin + Vector3(0, 0.02, 0), frame_material, false)


static func add_label(parent: Node3D, caption: String, at: Vector3, tint: Color) -> void:
	var sign := Label3D.new()
	sign.text = caption
	sign.font_size = 24
	sign.position = at
	sign.modulate = tint
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(sign)

static func add_piece(parent: Node3D, piece_size: Vector3, piece_position: Vector3, material: Material, solid: bool) -> void:
	var mesh := MeshInstance3D.new()
	var box := Shapes.box(piece_size)
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = piece_position
	parent.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = piece_size
		collision.shape = shape
		collision.position = piece_position
		parent.add_child(collision)
